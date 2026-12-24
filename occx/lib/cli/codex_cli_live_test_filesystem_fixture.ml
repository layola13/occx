(* Cli completeness deepening round 8: doctor /
   integration / exec live-test filesystem-fixture
   surface (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5-7 pinned what the 424 live cases (doctor 18 +
   integration 270 + exec 136) feed the binary, the
   literal output they expect and the exit status
   they demand, but not the on-disk state each case
   seeds, reads back or demands absent.  This module
   transcribes that surface 1:1 per case, in body
   order, re-extracted independently from the
   upstream bodies anchored by the round-2 registry
   spans (string/comment/raw-string aware; the
   extracted (file, name) set equals the round-2
   registry exactly, 424 cases, no duplicates):
   every tempdir creation, path join, fs mutation /
   read and existence probe spelled in a case body.
   1,240 entries in 276 cases (doctor 67 in 15,
   integration 757 in 192, exec 416 in 69; max 53
   in seatbelt_blocks_protected_reads_and_writes_
   through_symlink_aliases); the other 148 cases
   seed state wholly through shared helpers/fixtures.

   - Tempdir_new 195 in 168 cases, detail = spelling
     (TempDir::new 176, tempfile::tempdir 17,
     tempfile::Builder::new 1 with its deep-codex-
     home- prefix, bare tempdir 1).
   - Join_segment 503 in 201 cases, detail = the
     literal path segment verbatim (202 distinct,
     longest 58, none empty/non-ASCII; config.toml
     93 in 83 cases, auth.json 22, sessions 15,
     .codex and secret.env 12 each).  The 11 string
     joins (.join("\n") x9, ", " and " " once each,
     collect/errors/warnings receivers) and the one
     tokio task .join() are excluded, counted here.
   - Join_dynamic 30 in 23 cases, detail = argument
     head (CONFIG_TOML_FILE 8, name 5, MARKETPLACE
     3, config_file 2, 7 format! templates kept as
     format!:<template>, 4 other identifiers).
   - Mutations, detail = fs prefix spelling
     (std::fs vs imported fs): Write_file 212 in
     141 cases (157/55), Create_dir 39/26,
     Create_dir_all 22/21, Remove_file 16/15 (no
     remove_dir spelling occurs), Rename_path 4/4,
     Set_permissions 2 in 1 case; Symlink_create
     14 in 6 (bare symlink 10, std::os::unix::fs::
     symlink 4); File_create 4/4 and File_open 5/5
     (File::open 4, one std::fs::OpenOptions append
     open).  No fs::copy occurs.
   - Reads: Read_to_string 60/47, Read_bytes 36/20
     (no doctor case), Read_dir 10/9 (integration
     only), Read_link 3/3, Metadata_probe 4/4
     (std::fs::metadata 3, tokio::fs::symlink_
     metadata 1), Canonicalize_path 3/3.
   - Existence probes, negated = [!] in the same
     statement arm: Exists_probe 69 in 51 cases
     (exists 64, try_exists 2, tokio::fs::try_
     exists 3 assigned to a variable and not
     syntactically negated), 56 negated in 45 cases
     against 13 asserted -- the must-not-exist
     surface (no auth.json / credentials / marker /
     pid file left behind); Is_file_probe 8/7, all
     asserted, integration only; Is_dir_probe 1,
     negated (the .codex that must not be created).
     No other kind is negated.  77 cases both create
     a tempdir and write a file; 25 both write a
     file and demand some path absent.  Helper-body
     filesystem work outside the 424 case spans is
     not counted, matching rounds 2/4/5/6/7; seeded
     file contents are not copied, only the path
     segments and operations.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split above, and
   bound detail shapes (join segments non-empty
   ASCII, fs prefixes from the closed spelling set,
   negation only on probes), so the transcription
   cannot drift.  Nothing here touches a disk; live
   replay of the 424 stays with the differential
   loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (filesystem-fixture data is upstream
   semantics copied 1:1). *)

type fs_kind =
  | Tempdir_new
  | Join_segment
  | Join_dynamic
  | Write_file
  | Create_dir
  | Create_dir_all
  | Remove_file
  | Rename_path
  | Set_permissions
  | Symlink_create
  | File_create
  | File_open
  | Read_to_string
  | Read_bytes
  | Read_dir
  | Read_link
  | Metadata_probe
  | Canonicalize_path
  | Exists_probe
  | Is_file_probe
  | Is_dir_probe

type live_fs_case = {
  lf_file : string;
  lf_name : string;
  lf_entries : (fs_kind * bool * string) list;
      (* kind, negated, detail (spelling / path
         segment / dynamic argument head), in body
         order *)
}

let lf file name entries =
  { lf_file = file; lf_name = name; lf_entries = entries }

let live_fs_cases =
  [
    lf "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "app_server_emits_json_info_events" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "empty catalog.json")];
    lf "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" [];
    lf "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "server's logs/logs_2.sqlite"); (Is_file_probe, false, "is_file")];
    lf "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "blocked"); (Write_file, false, "std::fs")];
    lf "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "models.json")];
    lf "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "managed_config.toml"); (Join_segment, false, "state_5.sqlite"); (Is_file_probe, false, "is_file"); (Metadata_probe, false, "std::fs::metadata"); (Join_segment, false, "logs_2.sqlite"); (Join_segment, false, "logs_2.sqlite"); (Exists_probe, true, "exists"); (Join_segment, false, "log/logs_2.sqlite"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "logs_2.sqlite"); (Join_segment, false, "logs_2.sqlite"); (Symlink_create, false, "std::os::unix::fs::symlink"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "managed_config.toml"); (Read_link, false, "std::fs"); (Metadata_probe, false, "std::fs::metadata"); (Join_segment, false, "state_5.sqlite"); (Is_file_probe, false, "is_file"); (Join_segment, false, "log/logs_2.sqlite"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Create_dir, false, "std::fs"); (Join_segment, false, ".git"); (Create_dir, false, "std::fs"); (Join_segment, false, ".codex"); (Write_file, false, "std::fs"); (Join_segment, false, ".codex/config.toml")];
    lf "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/app_server.rs" "print_startup_config_validates_configuration" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs")];
    lf "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "state_5.sqlite"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [(Join_segment, false, "project"); (Create_dir, false, "std::fs"); (Join_segment, false, "app-server-daemon/app-server-updater.sock")];
    lf "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [(Tempdir_new, false, "tempfile::Builder::new"); (Rename_path, false, "std::fs"); (Join_dynamic, false, "name"); (Join_dynamic, false, "name"); (Join_segment, false, "app-server-daemon"); (Write_file, false, "std::fs"); (Join_segment, false, "settings.json"); (Join_segment, false, "app-server-updater.sock")];
    lf "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [(Join_segment, false, "app-server-daemon"); (Write_file, false, "std::fs"); (Join_segment, false, "settings.json"); (Join_segment, false, "app-server-updater.sock"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" [(Join_segment, false, "app-server-daemon/settings.json"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" [(Join_segment, false, "app-server-daemon/settings.json"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [(Join_segment, false, "app-server-daemon/app-server.pid"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs"); (Join_segment, false, "app-server-daemon/app-server-updater.sock"); (Exists_probe, true, "exists"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs"); (Write_file, false, "std::fs"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [(Join_segment, false, "app-server-daemon"); (Join_segment, false, "app-server-updater.pid"); (Exists_probe, true, "exists"); (Join_segment, false, "daemon-updater.pid"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [(Join_segment, false, "app-server-daemon/app-server.pid"); (Read_bytes, false, "std::fs"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs"); (Join_segment, false, "app-server-daemon/app-server.pid"); (Exists_probe, true, "exists"); (Join_segment, false, "packages/app-server-daemon"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [(Join_segment, false, "app-server-daemon"); (Create_dir_all, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "app-server-updater.pid")];
    lf "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [(Join_segment, false, "app-server-daemon"); (Join_dynamic, false, "name"); (Read_bytes, false, "std::fs"); (Write_file, false, "std::fs"); (Rename_path, false, "std::fs")];
    lf "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [(Symlink_create, false, "std::os::unix::fs::symlink"); (Join_segment, false, "ps"); (Read_bytes, false, "std::fs"); (Join_segment, false, "app-server-daemon"); (Join_dynamic, false, "name")];
    lf "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [(Join_segment, false, "packages/standalone/auto-update-version"); (Write_file, false, "std::fs"); (Remove_file, false, "std::fs"); (Join_segment, false, "app-server-daemon/app-server-updater.pid"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [(Join_segment, false, "app-server-daemon/settings.json"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [(Join_segment, false, "app-server-daemon/app-server-updater.pid"); (Exists_probe, true, "exists")];
    lf "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [(Remove_file, false, "std::fs"); (Join_segment, false, "packages/standalone/current/bin/codex")];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    lf "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];
    lf "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [(Tempdir_new, false, "tempfile::tempdir"); (Join_segment, false, "home"); (Join_segment, false, "WinGet/Packages/OpenAI.Codex"); (Join_dynamic, false, "entrypoint"); (Create_dir_all, false, "std::fs"); (Join_dynamic, false, "directory"); (Write_file, false, "std::fs"); (Join_dynamic, false, "helper"); (Write_file, false, "std::fs"); (Join_segment, false, "codex-package.json"); (Read_bytes, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "codex-resources/voice/manifest.json"); (Join_segment, false, "packages/app-server-daemon/current"); (Read_bytes, false, "std::fs"); (Join_segment, false, "codex-package.json"); (Read_bytes, false, "std::fs"); (Join_segment, false, "codex-resources/voice/manifest.json"); (Read_bytes, false, "std::fs"); (Join_segment, false, "bin/codex-code-mode-host.exe"); (Remove_file, false, "std::fs"); (Join_segment, false, "codex-code-mode-host.exe"); (Read_bytes, false, "std::fs"); (Join_segment, false, "codex-package.json"); (Read_bytes, false, "std::fs"); (Join_segment, false, "codex-resources/voice/manifest.json")];
    lf "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "socket"); (Join_segment, false, "request.txt"); (Write_file, false, "std::fs"); (File_open, false, "File::open")];
    lf "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [];
    lf "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [(Join_segment, false, "cloud-config-bundle-cache.json"); (Exists_probe, false, "exists")];
    lf "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [(Join_segment, false, ".credentials.json"); (Read_bytes, false, "std::fs"); (Exists_probe, true, "exists")];
    lf "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [(Join_segment, false, "managed"); (Create_dir_all, false, "std::fs"); (Join_segment, false, "marker.txt"); (Write_file, false, "std::fs"); (Read_to_string, false, "std::fs")];
    lf "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" [];
    lf "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "state_5.sqlite"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs"); (Read_dir, false, "std::fs")];
    lf "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Tempdir_new, false, "TempDir::new"); (Read_dir, false, "std::fs"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" [];
    lf "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [];
    lf "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" [];
    lf "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [];
    lf "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [];
    lf "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [];
    lf "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [];
    lf "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [];
    lf "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [];
    lf "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [];
    lf "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [];
    lf "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [];
    lf "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [];
    lf "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [];
    lf "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [];
    lf "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [];
    lf "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [];
    lf "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [];
    lf "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [];
    lf "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [];
    lf "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [];
    lf "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [];
    lf "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [];
    lf "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [];
    lf "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [];
    lf "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [(Tempdir_new, false, "tempfile::tempdir"); (Join_segment, false, "app-server-daemon"); (Exists_probe, true, "exists")];
    lf "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [];
    lf "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [];
    lf "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" [(Tempdir_new, false, "tempfile::tempdir"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "session.jsonl"); (Join_segment, false, "memories"); (Create_dir_all, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "memory_summary.md"); (Exists_probe, false, "exists"); (Read_dir, false, "std::fs")];
    lf "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [(Tempdir_new, false, "TempDir::new"); (Remove_file, false, "std::fs"); (Exists_probe, true, "exists")];
    lf "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [(Tempdir_new, false, "tempfile::tempdir")];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" [(Write_file, false, "std::fs"); (Read_to_string, false, "std::fs")];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" [(Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [];
    lf "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "private-doctor-control"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Create_dir, false, "std::fs"); (Join_segment, false, ".codex"); (Write_file, false, "std::fs"); (Join_segment, false, ".codex/config.toml")];
    lf "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "invalid-ca.pem"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [(Exists_probe, true, "exists"); (Join_segment, false, "node_modules/.bin"); (Join_dynamic, false, "format!:rg{}"); (Exists_probe, true, "exists")];
    lf "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" [(Join_segment, false, "sqlite"); (Create_dir, false, "std::fs"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Read_to_string, false, "std::fs")];
    lf "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" [(Join_segment, false, "doctor-secret-sqlite"); (Create_dir, false, "std::fs"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" [(Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Join_segment, false, ".codex"); (Create_dir, false, "std::fs"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Remove_file, false, "std::fs")];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" [];
    lf "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" [(Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Join_segment, false, "probe-existing"); (Join_segment, false, "probe-missing"); (Create_dir, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "missing")];
    lf "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [(Create_dir, false, "std::fs"); (Join_segment, false, ".codex"); (Exists_probe, true, "exists")];
    lf "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" [(Join_segment, false, "node_modules/@openai/codex"); (Exists_probe, true, "exists")];
    lf "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" [(Tempdir_new, false, "tempfile::tempdir")];
    lf "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [];
    lf "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "bin"); (Create_dir, false, "std::fs"); (Join_dynamic, false, "format!:codex{}"); (Join_segment, false, "codex-path"); (Create_dir, false, "std::fs"); (Join_segment, false, "codex-package.json"); (Write_file, false, "std::fs"); (Join_segment, false, "executor-stderr.log"); (File_create, false, "File::create"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs"); (Canonicalize_path, false, "std::fs"); (Remove_file, false, "std::fs")];
    lf "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "bwrap"); (Symlink_create, false, "std::os::unix::fs::symlink"); (Join_segment, false, "real-bwrap"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "readable"); (Write_file, false, "std::fs"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "secret"); (Write_file, false, "std::fs")];
    lf "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "environments.toml")];
    lf "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "rules"); (Join_segment, false, "policy.rules"); (Create_dir_all, false, "fs"); (Write_file, false, "fs")];
    lf "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "rules"); (Join_segment, false, "policy.rules"); (Create_dir_all, false, "fs"); (Write_file, false, "fs")];
    lf "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_dynamic, false, "config_file")];
    lf "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs"); (Join_segment, false, "environments.toml"); (Join_segment, false, "remote-only-working-directory")];
    lf "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" [(Tempdir_new, false, "TempDir::new"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" [(Tempdir_new, false, "TempDir::new"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "auth.json"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "app-server-daemon"); (Exists_probe, true, "exists")];
    lf "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "unavailable-logs"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "auth.json"); (Exists_probe, true, "exists")];
    lf "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "cli/tests/login.rs" "login_status_validates_configured_workload_identity" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "missing-identity-token")];
    lf "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "identity-token")];
    lf "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs"); (Read_to_string, false, "std::fs"); (Join_segment, false, "auth.json"); (Exists_probe, true, "exists"); (Read_to_string, false, "std::fs")];
    lf "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs"); (Join_segment, false, "mcp-oauth-locks"); (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Exists_probe, true, "exists")];
    lf "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "mcp-oauth-locks"); (Join_segment, false, "auth.json"); (Exists_probe, false, "exists"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "auth.json"); (Exists_probe, true, "exists")];
    lf "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".staging"); (Join_dynamic, false, "format!:marketplace-{}-abandoned"); (Create_dir_all, false, "std::fs"); (Join_segment, false, "checkout"); (Write_file, false, "std::fs"); (Join_segment, false, ".lock"); (Write_file, false, "std::fs"); (Join_segment, false, "checkout/payload"); (Read_dir, false, "std::fs"); (Join_segment, false, "debug"); (Exists_probe, true, "exists"); (Join_dynamic, false, "CONFIG_TOML_FILE"); (Exists_probe, true, "exists"); (Read_to_string, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE"); (Read_dir, false, "std::fs"); (Read_to_string, false, "std::fs"); (Join_segment, false, "debug/plugins/sample/marker.txt"); (Read_to_string, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "debug"); (Exists_probe, true, "exists"); (Read_to_string, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".agents/plugins/marketplace.json")];
    lf "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Join_segment, false, "debug"); (Exists_probe, true, "exists")];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "debug")];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Read_to_string, false, "std::fs"); (Read_to_string, false, "std::fs"); (Join_segment, false, "debug/marker.txt")];
    lf "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".staging"); (Join_dynamic, false, "format!:marketplace-{}-abandoned"); (Create_dir_all, false, "std::fs"); (Join_segment, false, "checkout"); (Write_file, false, "std::fs"); (Join_segment, false, ".lock"); (Write_file, false, "std::fs"); (Join_segment, false, "checkout/payload"); (Exists_probe, true, "exists")];
    lf "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Create_dir_all, false, "std::fs"); (Join_segment, false, ".agents/plugins"); (Write_file, false, "std::fs"); (Join_segment, false, ".agents/plugins/marketplace.json"); (Join_segment, false, "debug"); (Read_to_string, false, "std::fs"); (Join_segment, false, ".agents/plugins/marketplace.json"); (Join_segment, false, "config.toml"); (Exists_probe, true, "exists"); (Read_dir, false, "std::fs"); (Join_segment, false, ".staging")];
    lf "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" [(Tempdir_new, false, "TempDir::new"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "environments.toml")];
    lf "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".credentials.json"); (Exists_probe, true, "exists"); (Join_segment, false, ".env"); (Exists_probe, true, "exists"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_list.rs" "list_shows_empty_state" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "plugins/cache/openai-api-curated/api-docs/local"); (Create_dir_all, false, "std::fs"); (Join_segment, false, ".codex-plugin"); (Write_file, false, "std::fs"); (Join_segment, false, ".codex-plugin/plugin.json"); (Write_file, false, "std::fs"); (Join_segment, false, ".mcp.json")];
    lf "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "environments.toml")];
    lf "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "work.config.toml"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs")];
    lf "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "helper-ran"); (Join_segment, false, "private-helper.exe"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Exists_probe, true, "exists"); (Exists_probe, true, "exists")];
    lf "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [];
    lf "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [];
    lf "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [];
    lf "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [(Join_segment, false, ".credentials.json"); (Exists_probe, true, "exists")];
    lf "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [(Join_segment, false, ".credentials.json"); (Exists_probe, false, "exists")];
    lf "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [];
    lf "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [(Join_segment, false, ".credentials.json"); (Exists_probe, true, "exists")];
    lf "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [(Tempdir_new, false, "tempfile::tempdir"); (Set_permissions, false, "std::fs"); (Set_permissions, false, "std::fs"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs"); (Write_file, false, "std::fs"); (Read_bytes, false, "std::fs"); (Remove_file, false, "std::fs"); (Metadata_probe, false, "std::fs::metadata")];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".tmp"); (Join_segment, false, "marketplaces"); (Join_segment, false, "debug")];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".tmp"); (Join_segment, false, "marketplaces"); (Join_segment, false, "debug")];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Create_dir_all, false, "std::fs"); (Join_segment, false, ".agents/plugins"); (Join_segment, false, ".agents"); (Join_segment, false, "plugins"); (Join_segment, false, "marketplace.json"); (Write_file, false, "std::fs")];
    lf "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [(Join_segment, false, ".agents"); (Join_segment, false, "plugins"); (Join_segment, false, "marketplace.json"); (Join_segment, false, "plugins"); (Join_segment, false, "sample")];
    lf "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [(Join_segment, false, "plugins"); (Join_segment, false, "sample")];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, ".tmp"); (Join_segment, false, "marketplaces"); (Join_segment, false, "debug"); (Join_segment, false, "plugins"); (Join_segment, false, "sample")];
    lf "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [(Join_segment, false, "plugins"); (Join_segment, false, "sample")];
    lf "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [(Join_segment, false, ".agents"); (Join_segment, false, "plugins"); (Join_segment, false, "marketplace.json")];
    lf "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [];
    lf "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [(Read_to_string, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE"); (Read_to_string, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    lf "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [(Join_segment, false, "plugins/cache/debug/sample/1.2.3")];
    lf "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lf "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [(Join_segment, false, "plugins/cache/debug/sample/1.2.3/.codex-plugin/plugin.json"); (Is_file_probe, false, "is_file")];
    lf "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [(Read_to_string, false, "std::fs"); (Join_dynamic, false, "CONFIG_TOML_FILE")];
    lf "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [(Join_segment, false, "plugins/cache/debug/sample/1.2.3/.codex-plugin/plugin.json"); (Is_file_probe, false, "is_file")];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [(Join_dynamic, false, "CONFIG_TOML_FILE"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" [(Join_segment, false, "plugins"); (Join_segment, false, "cache"); (Join_dynamic, false, "MARKETPLACE"); (Join_segment, false, "sample"); (Join_segment, false, "1.2.3"); (Join_segment, false, ".codex-plugin/plugin.json"); (Is_file_probe, false, "is_file"); (Join_segment, false, "skills/sample/SKILL.md"); (Is_file_probe, false, "is_file"); (Exists_probe, true, "exists")];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [(Join_segment, false, "plugins"); (Join_segment, false, "cache"); (Join_dynamic, false, "MARKETPLACE"); (Join_segment, false, "sample"); (Join_segment, false, "1.2.3"); (Join_segment, false, "skills"); (Join_segment, false, "sample"); (Join_segment, false, "SKILL.md"); (Is_file_probe, false, "is_file")];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [(Read_dir, false, "std::fs"); (Join_segment, false, "cache"); (Join_segment, false, "remote_plugin_catalog"); (Read_bytes, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "plugins"); (Join_segment, false, "cache"); (Join_dynamic, false, "MARKETPLACE"); (Exists_probe, true, "exists")];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [];
    lf "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" [(Remove_file, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [];
    lf "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [];
    lf "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [];
    lf "cli/tests/queue.rs" "queue_rejects_empty_message" [];
    lf "cli/tests/queue.rs" "queue_rejects_unsupported_options" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" [(Write_file, false, "std::fs"); (Join_segment, false, "bot.config.toml")];
    lf "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" [(Join_segment, false, "missing-identity-token"); (Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "missing-identity-token")];
    lf "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [];
    lf "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [];
    lf "cli/tests/queue.rs" "remote_session_commands_validate_config" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_dynamic, false, "config_file")];
    lf "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Create_dir_all, false, "std::fs"); (Join_segment, false, "executor-only"); (Join_segment, false, "queue_1.sqlite"); (Exists_probe, true, "exists")];
    lf "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" [];
    lf "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [];
    lf "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" [(Join_segment, false, "models.json"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs")];
    lf "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "traces"); (Write_file, false, "std::fs"); (Remove_file, false, "std::fs"); (Create_dir, false, "std::fs"); (Read_dir, false, "std::fs")];
    lf "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Read_dir, false, "std::fs")];
    lf "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Read_dir, false, "std::fs")];
    lf "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [(Read_bytes, false, "std::fs"); (Join_segment, false, "cloud-config-bundle-cache.json")];
    lf "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" [];
    lf "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "token"); (Write_file, false, "std::fs")];
    lf "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "token"); (Write_file, false, "std::fs"); (File_open, false, "File::open"); (Join_segment, false, "output.log"); (File_create, false, "File::create"); (Join_dynamic, false, "name"); (Join_segment, false, "codex"); (Read_bytes, false, "std::fs"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "token"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (File_open, false, "std::fs::OpenOptions::append"); (Read_bytes, false, "std::fs")];
    lf "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Write_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Read_to_string, false, "std::fs"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [(Tempdir_new, false, "TempDir::new"); (Write_file, false, "std::fs"); (Join_segment, false, ".env")];
    lf "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" [(Tempdir_new, false, "TempDir::new"); (Canonicalize_path, false, "std::fs"); (Join_segment, false, "project"); (Create_dir_all, false, "std::fs"); (Join_segment, false, "nested"); (Create_dir, false, "std::fs"); (Join_segment, false, ".codex"); (Write_file, false, "std::fs"); (Join_segment, false, ".codex/config.toml"); (Join_segment, false, "alias"); (Symlink_create, false, "std::os::unix::fs::symlink"); (Join_segment, false, "nested"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "a"); (Join_segment, false, "b"); (Create_dir, false, "std::fs"); (Create_dir, false, "std::fs"); (Join_segment, false, "allowed"); (Join_dynamic, false, "format!:forbidden-{id}"); (Join_segment, false, "allowed"); (Exists_probe, false, "exists"); (Join_segment, false, "allowed"); (Exists_probe, false, "exists"); (Join_segment, false, "forbidden-b"); (Exists_probe, true, "exists"); (Join_segment, false, "forbidden-a"); (Exists_probe, true, "exists")];
    lf "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "sent"); (Exists_probe, true, "exists")];
    lf "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [(Tempdir_new, false, "TempDir::new"); (Join_segment, false, "second"); (Create_dir, false, "std::fs"); (Join_segment, false, "started"); (Exists_probe, true, "exists")];
    lf "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" [(Tempdir_new, false, "tempfile::tempdir"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Exists_probe, true, "try_exists")];
    lf "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [(Tempdir_new, false, "TempDir::new")];
    lf "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    lf "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [];
    lf "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [];
    lf "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [];
    lf "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    lf "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    lf "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    lf "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    lf "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    lf "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    lf "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    lf "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [];
    lf "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [];
    lf "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [];
    lf "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [];
    lf "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [];
    lf "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [];
    lf "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [];
    lf "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    lf "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [];
    lf "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    lf "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    lf "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    lf "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    lf "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    lf "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [];
    lf "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    lf "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    lf "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [];
    lf "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [(Tempdir_new, false, "tempfile::tempdir"); (Tempdir_new, false, "tempfile::tempdir")];
    lf "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [(Tempdir_new, false, "tempfile::tempdir"); (Tempdir_new, false, "tempfile::tempdir"); (Tempdir_new, false, "tempfile::tempdir")];
    lf "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [(Write_file, false, "std::fs"); (Join_segment, false, "AGENTS.md")];
    lf "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [(Write_file, false, "std::fs"); (Join_segment, false, "AGENTS.md"); (Write_file, false, "std::fs"); (Join_segment, false, "AGENTS.override.md")];
    lf "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [(Tempdir_new, false, "tempdir"); (Join_dynamic, false, "relative_path"); (Write_file, false, "fs"); (Read_to_string, false, "fs")];
    lf "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [(Join_segment, false, "test.md"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" [(Write_file, false, "fs"); (Join_segment, false, "probe.txt"); (Read_to_string, false, "fs"); (Join_segment, false, "probe.txt")];
    lf "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" [(Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Write_file, false, "fs"); (Join_segment, false, "outside-workspace.txt"); (Write_file, false, "fs"); (Join_segment, false, "patch.sh"); (Read_to_string, false, "fs"); (Join_segment, false, "patched.txt")];
    lf "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [(Join_segment, false, "app.py"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" [(Read_to_string, false, "std::fs"); (Join_segment, false, "flushed.md")];
    lf "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [];
    lf "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [];
    lf "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [];
    lf "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [];
    lf "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [];
    lf "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [];
    lf "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [];
    lf "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [];
    lf "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" [(Write_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" [(Write_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" [];
    lf "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" [(Join_segment, false, "missing")];
    lf "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [(Join_segment, false, "last-message"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" [(Read_to_string, false, "std::fs"); (Join_segment, false, "answer")];
    lf "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [];
    lf "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" [(Remove_file, false, "std::fs"); (Join_segment, false, "auth.json")];
    lf "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" [(Remove_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" [(Remove_file, false, "std::fs"); (Join_segment, false, "auth.json"); (Join_segment, false, "config.toml"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs"); (Create_dir, false, "std::fs"); (Join_segment, false, ".git"); (Create_dir, false, "std::fs"); (Join_segment, false, ".codex"); (Write_file, false, "std::fs"); (Join_segment, false, ".codex/config.toml"); (Tempdir_new, false, "tempfile::tempdir")];
    lf "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "catalog.json")];
    lf "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" [];
    lf "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" [];
    lf "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [];
    lf "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [];
    lf "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [(Write_file, false, "std::fs"); (Join_segment, false, "hooks.json"); (Join_segment, false, "session-start-ran"); (Exists_probe, false, "exists"); (Join_segment, false, "session-end-ran"); (Exists_probe, false, "exists")];
    lf "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" [(Write_file, false, "fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" [(Write_file, false, "fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" [(Write_file, false, "fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" [(Write_file, false, "fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" [(Join_segment, false, "config.toml"); (Write_file, false, "fs"); (Join_segment, false, "repo"); (Join_segment, false, "subdir"); (Create_dir_all, false, "fs"); (Create_dir, false, "fs"); (Join_segment, false, ".codex"); (Create_dir, false, "fs"); (Join_segment, false, ".git"); (Write_file, false, "fs"); (Join_segment, false, ".git/HEAD"); (Rename_path, false, "fs"); (Join_segment, false, ".codex/config.toml"); (Read_to_string, false, "fs"); (Read_to_string, false, "fs")];
    lf "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" [(Join_segment, false, "memories"); (Create_dir_all, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "memory_summary.md"); (Write_file, false, "std::fs"); (Join_dynamic, false, "format!:{profile}.config.toml")];
    lf "exec/tests/suite/originator.rs" "send_codex_exec_originator" [];
    lf "exec/tests/suite/originator.rs" "supports_originator_override" [];
    lf "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [(Join_segment, false, "stdout"); (File_create, false, "File::create"); (Read_bytes, false, "std::fs")];
    lf "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" [(Tempdir_new, false, "tempfile::tempdir"); (Join_segment, false, "victim.txt"); (Join_segment, false, "codex-output.md"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (File_open, false, "File::open"); (Read_to_string, false, "std::fs"); (Read_link, false, "std::fs"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [];
    lf "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [];
    lf "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [(Join_segment, false, "schema.json"); (Write_file, false, "std::fs")];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [];
    lf "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [];
    lf "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" [];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "sessions"); (Read_to_string, false, "std::fs"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [(Join_segment, false, "sessions")];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [(Join_segment, false, "sessions")];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [(Join_segment, false, "sessions")];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [(Join_segment, false, "sessions"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [(Tempdir_new, false, "TempDir::new"); (Tempdir_new, false, "TempDir::new"); (Join_segment, false, "sessions"); (File_open, false, "File::open"); (File_create, false, "File::create"); (Remove_file, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [];
    lf "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [(Join_segment, false, "schema.json"); (Write_file, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [(Join_segment, false, "sessions")];
    lf "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "sessions"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" [(Write_file, false, "std::fs"); (Join_segment, false, "work.config.toml")];
    lf "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "sessions"); (Join_segment, false, "resume-write.txt"); (Exists_probe, true, "try_exists")];
    lf "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" [(Join_segment, false, "scratch"); (Join_segment, false, "extra"); (Create_dir, false, "std::fs"); (Create_dir, false, "std::fs"); (Join_segment, false, "sessions"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" [(Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "sessions"); (Read_to_string, false, "std::fs"); (Write_file, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" [(Create_dir, false, "std::fs"); (Join_segment, false, "scratch"); (Write_file, false, "std::fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "sessions"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" [(Join_segment, false, "sessions"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [(Join_segment, false, "resume_image.png"); (Join_segment, false, "resume_image_2.png"); (Write_file, false, "std::fs"); (Write_file, false, "std::fs"); (Join_segment, false, "sessions")];
    lf "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [];
    lf "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" [(Join_segment, false, "sessions"); (Read_to_string, false, "std::fs"); (Read_to_string, false, "std::fs"); (Read_to_string, false, "std::fs")];
    lf "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [];
    lf "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [];
    lf "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [(Tempdir_new, false, "tempfile::tempdir"); (Join_segment, false, "sandbox"); (Join_segment, false, "command"); (Canonicalize_path, false, "tokio::fs"); (Join_segment, false, "allowed.txt"); (Join_segment, false, "forbidden.txt"); (Exists_probe, false, "tokio::fs::try_exists"); (Exists_probe, false, "tokio::fs::try_exists")];
    lf "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" [(Tempdir_new, false, "tempfile::tempdir"); (Join_segment, false, "repo"); (Join_segment, false, ".codex"); (Join_segment, false, "config.toml"); (Metadata_probe, false, "tokio::fs::symlink_metadata"); (Is_dir_probe, true, "is_dir"); (Exists_probe, false, "tokio::fs::try_exists")];
    lf "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [];
    lf "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" [(Join_segment, false, ".codex"); (Join_segment, false, ".codex"); (Join_segment, false, "child"); (Create_dir, false, "fs"); (Symlink_create, false, "symlink"); (Join_segment, false, "user-home"); (Symlink_create, false, "symlink"); (Join_segment, false, "home-link"); (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Tempdir_new, false, "TempDir::new"); (Symlink_create, false, "symlink"); (Join_segment, false, "visualizations"); (Join_dynamic, false, "alias"); (Join_segment, false, "visualizations"); (Read_bytes, false, "fs"); (Join_segment, false, "shell.txt"); (Read_bytes, false, "fs"); (Join_segment, false, "patch.txt"); (Join_segment, false, "shell.txt"); (Exists_probe, true, "exists"); (Join_segment, false, "patch.txt"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" [(Join_segment, false, ".env"); (Join_segment, false, "secrets.yml"); (Join_segment, false, "config?.env"); (Join_segment, false, "notes.txt"); (Write_file, false, "fs"); (Write_file, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, "config.toml")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [(Join_segment, false, "private"); (Join_segment, false, "secret.env"); (Join_segment, false, "exposed"); (Create_dir, false, "fs"); (Write_file, false, "fs"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [(Join_segment, false, ".github"); (Join_segment, false, "workflows"); (Join_segment, false, "release.yml"); (Join_segment, false, "exposed"); (Create_dir_all, false, "fs"); (Write_file, false, "fs")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [(Join_segment, false, "destination"); (Join_segment, false, "moved"); (Join_segment, false, "secret.env"); (Create_dir, false, "fs"); (Write_file, false, "fs"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [(Join_segment, false, "regular-file"); (Join_segment, false, "secret.env"); (Write_file, false, "fs"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [(Join_segment, false, "secret.env"); (Join_segment, false, "notes.txt"); (Write_file, false, "fs"); (Join_dynamic, false, "format!:late-{operation}.env"); (Write_file, false, "fs")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [(Join_segment, false, "notes.txt"); (Join_segment, false, "outside.txt"); (Write_file, false, "fs"); (Exists_probe, true, "exists"); (Join_segment, false, "readable.txt"); (Write_file, false, "fs")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [(Join_segment, false, "private"); (Join_segment, false, "alias"); (Join_segment, false, "secret.env"); (Join_segment, false, "secret.env"); (Create_dir, false, "fs"); (Write_file, false, "fs"); (Symlink_create, false, "symlink"); (Join_segment, false, "denied-dir"); (Join_segment, false, "links"); (Create_dir, false, "fs"); (Join_segment, false, "current"); (Join_segment, false, "sibling"); (Symlink_create, false, "symlink"); (Symlink_create, false, "symlink"); (Symlink_create, false, "symlink"); (Read_link, false, "fs"); (Join_segment, false, "secret.env"); (Join_segment, false, "denied-name"); (Join_segment, false, "denied-name"); (Join_segment, false, "./~"); (Join_segment, false, "secret"); (Symlink_create, false, "symlink"); (Join_segment, false, "pending"); (Join_segment, false, "future/config"); (Join_segment, false, "blocker"); (Write_file, false, "fs"); (Symlink_create, false, "symlink"); (Join_segment, false, "blocked"); (Join_segment, false, "separate-root"); (Create_dir, false, "fs"); (Join_segment, false, "original"); (Write_file, false, "fs"); (Join_segment, false, "replacement"); (Join_segment, false, "allowed.txt"); (Symlink_create, false, "symlink"); (Write_file, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, "./~/secret"); (Join_segment, false, "pending/key"); (Join_segment, false, "blocked/key"); (Rename_path, false, "fs"); (Create_dir, false, "fs"); (Write_file, false, "fs"); (Create_dir_all, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, "key"); (Write_file, false, "fs"); (Join_segment, false, "public"); (Remove_file, false, "fs"); (Create_dir_all, false, "fs"); (Join_segment, false, "config"); (Write_file, false, "fs"); (Join_segment, false, "config/key")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [(Join_segment, false, "first"); (Join_segment, false, "second"); (Create_dir_all, false, "fs"); (Join_segment, false, "root.env"); (Join_segment, false, "first.env"); (Join_segment, false, "second.env"); (Write_file, false, "fs")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [(Join_segment, false, "private/nested"); (Join_segment, false, "other"); (Join_segment, false, "notes.txt"); (Create_dir_all, false, "fs"); (Create_dir, false, "fs"); (Join_segment, false, "secret.env"); (Join_segment, false, "secret.env"); (Write_file, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, "private")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [(Join_segment, false, "late/deep"); (Join_segment, false, "secret.env"); (Join_segment, false, "exposed"); (Join_segment, false, "late"); (Create_dir_all, false, "fs"); (Write_file, false, "fs")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [(Join_segment, false, "private"); (Join_segment, false, "destination"); (Join_segment, false, "secret.env"); (Create_dir, false, "fs"); (Create_dir, false, "fs"); (Write_file, false, "fs")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [(Join_segment, false, "private"); (Join_segment, false, "secret.env"); (Join_segment, false, "destination"); (Join_segment, false, "destination"); (Join_segment, false, "moved"); (Create_dir, false, "fs"); (Create_dir, false, "fs"); (Write_file, false, "fs"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [(Join_segment, false, "nested"); (Create_dir, false, "fs"); (Join_segment, false, "created.env"); (Join_segment, false, "created.env"); (Exists_probe, true, "exists"); (Join_segment, false, "created.txt"); (Exists_probe, false, "exists")];
    lf "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [];
    lf "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [];
    lf "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [];
    lf "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [];
    lf "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [];
    lf "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" [(Join_segment, false, "extra"); (Create_dir, false, "fs"); (Write_file, false, "fs"); (Join_segment, false, "tracked.txt"); (Write_file, false, "fs"); (Join_segment, false, "AGENTS.md"); (Join_segment, false, "shared-worktrees"); (Join_segment, false, "session-only-pool"); (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Write_file, false, "fs"); (Join_segment, false, "demo.config.toml"); (Join_segment, false, "worktrees-cli"); (Join_segment, false, "extra"); (Write_file, false, "fs"); (Join_segment, false, "AGENTS.md"); (Create_dir, false, "fs"); (Join_segment, false, ".codex"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml"); (Tempdir_new, false, "tempfile::tempdir"); (Create_dir, false, "fs"); (Join_segment, false, "extra"); (Join_segment, false, "extra"); (Join_segment, false, "extra"); (Join_segment, false, "extra"); (Join_segment, false, "extra"); (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "worktrees"); (Exists_probe, true, "exists"); (Write_file, false, "fs"); (Join_segment, false, "auth.json"); (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "extra"); (Remove_file, false, "fs"); (Join_segment, false, ".codex/config.toml"); (Create_dir_all, false, "fs"); (Join_segment, false, ".codex"); (Write_file, false, "fs"); (Join_segment, false, ".codex/config.toml"); (Write_file, false, "fs"); (Join_segment, false, "config.toml"); (Join_segment, false, "cloud-config-bundle-cache.json"); (Exists_probe, false, "exists"); (Remove_file, false, "fs"); (Join_segment, false, "worktrees"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" [(Join_segment, false, "config.toml"); (Write_file, false, "fs"); (Write_file, false, "fs")];
    lf "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" [(Write_file, false, "fs"); (Join_segment, false, "environments.toml"); (Join_segment, false, "worktrees"); (Exists_probe, true, "exists")];
    lf "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [(Join_segment, false, "worktrees"); (Exists_probe, true, "exists")];
  ]

let live_fs_case_count = List.length live_fs_cases

let key file name = file ^ "\000" ^ name

let live_fs_keys =
  List.sort String.compare
    (List.map (fun c -> key c.lf_file c.lf_name) live_fs_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.lf_file c.lf_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then List.length c.lf_entries else 0)
    0 live_fs_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c -> domain_of c = Some domain && c.lf_entries <> [])
       live_fs_cases)

let all_entries = List.concat_map (fun c -> c.lf_entries) live_fs_cases

let kind_count kind =
  List.length (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _, _) -> k = kind) c.lf_entries)
       live_fs_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, _, d) -> k = kind && d = detail) all_entries)

let negated_count kind =
  List.length
    (List.filter (fun (k, neg, _) -> k = kind && neg) all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind -> List.exists (fun (k, _, _) -> k = kind) c.lf_entries)
           kinds)
       live_fs_cases)

let live_fs_goldens_check () =
  [
    ("424 live filesystem-fixture cases", live_fs_case_count = 424);
    ( "filesystem set equals round-2 live registry exactly",
      live_fs_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "1240 entries in 276 cases, 148 without",
      List.length all_entries = 1240
      && List.length
           (List.filter (fun c -> c.lf_entries <> []) live_fs_cases)
         = 276
      && List.length
           (List.filter (fun c -> c.lf_entries = []) live_fs_cases)
         = 148 );
    ( "67 doctor, 757 integration, 416 exec entries",
      domain_entries Outcomes.Doctor_case = 67
      && domain_entries Outcomes.Integration_case = 757
      && domain_entries Outcomes.Exec_case = 416 );
    ( "15 doctor, 192 integration, 69 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 15
      && domain_cases Outcomes.Integration_case = 192
      && domain_cases Outcomes.Exec_case = 69 );
    ( "max 53 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.lf_entries))
        0 live_fs_cases
      = 53 );
    ( "195 tempdir in 168 cases by spelling",
      kind_count Tempdir_new = 195 && kind_cases Tempdir_new = 168
      && detail_count Tempdir_new "TempDir::new" = 176
      && detail_count Tempdir_new "tempfile::tempdir" = 17
      && detail_count Tempdir_new "tempfile::Builder::new" = 1
      && detail_count Tempdir_new "tempdir" = 1 );
    ( "503 join segments in 201 cases, config.toml 93 in 83",
      kind_count Join_segment = 503 && kind_cases Join_segment = 201
      && detail_count Join_segment "config.toml" = 93
      && List.length
           (List.filter
              (fun c ->
                List.exists
                  (fun (k, _, d) -> k = Join_segment && d = "config.toml")
                  c.lf_entries)
              live_fs_cases)
         = 83
      && detail_count Join_segment "auth.json" = 22
      && detail_count Join_segment "sessions" = 15
      && detail_count Join_segment ".codex" = 12
      && detail_count Join_segment "secret.env" = 12 );
    ( "30 dynamic joins in 23 cases, 7 format templates",
      kind_count Join_dynamic = 30 && kind_cases Join_dynamic = 23
      && detail_count Join_dynamic "CONFIG_TOML_FILE" = 8
      && detail_count Join_dynamic "name" = 5
      && detail_count Join_dynamic "MARKETPLACE" = 3
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Join_dynamic
                && String.length d > 8
                && String.sub d 0 8 = "format!:")
              all_entries)
         = 7 );
    ( "212 writes in 141 cases, std::fs 157 fs 55",
      kind_count Write_file = 212 && kind_cases Write_file = 141
      && detail_count Write_file "std::fs" = 157
      && detail_count Write_file "fs" = 55 );
    ( "61 create-dir, 16 remove, 4 rename, 2 set-permissions",
      kind_count Create_dir = 39 && kind_cases Create_dir = 26
      && kind_count Create_dir_all = 22
      && kind_cases Create_dir_all = 21
      && kind_count Remove_file = 16 && kind_cases Remove_file = 15
      && kind_count Rename_path = 4
      && kind_count Set_permissions = 2
      && kind_cases Set_permissions = 1 );
    ( "14 symlinks in 6 cases, 4 file-create, 5 file-open",
      kind_count Symlink_create = 14 && kind_cases Symlink_create = 6
      && detail_count Symlink_create "symlink" = 10
      && detail_count Symlink_create "std::os::unix::fs::symlink" = 4
      && kind_count File_create = 4 && kind_count File_open = 5
      && detail_count File_open "std::fs::OpenOptions::append" = 1 );
    ( "60 read-to-string, 36 read-bytes, 10 read-dir, 3 read-link",
      kind_count Read_to_string = 60 && kind_cases Read_to_string = 47
      && kind_count Read_bytes = 36 && kind_cases Read_bytes = 20
      && kind_count Read_dir = 10 && kind_cases Read_dir = 9
      && kind_count Read_link = 3
      && kind_count Metadata_probe = 4
      && kind_count Canonicalize_path = 3 );
    ( "69 exists probes in 51 cases, 56 negated, 13 asserted",
      kind_count Exists_probe = 69 && kind_cases Exists_probe = 51
      && detail_count Exists_probe "exists" = 64
      && detail_count Exists_probe "try_exists" = 2
      && detail_count Exists_probe "tokio::fs::try_exists" = 3
      && negated_count Exists_probe = 56
      && List.length
           (List.filter
              (fun c ->
                List.exists
                  (fun (k, neg, _) -> k = Exists_probe && neg)
                  c.lf_entries)
              live_fs_cases)
         = 45 );
    ( "8 is-file asserted, 1 is-dir negated, negation only on probes",
      kind_count Is_file_probe = 8 && kind_cases Is_file_probe = 7
      && negated_count Is_file_probe = 0
      && kind_count Is_dir_probe = 1 && negated_count Is_dir_probe = 1
      && List.for_all
           (fun (k, neg, _) ->
             (not neg)
             || k = Exists_probe || k = Is_file_probe || k = Is_dir_probe)
           all_entries );
    ( "77 tempdir+write cases, 25 write+must-not-exist cases",
      cases_with [ Tempdir_new; Write_file ] = 77
      && List.length
           (List.filter
              (fun c ->
                List.exists (fun (k, _, _) -> k = Write_file) c.lf_entries
                && List.exists
                     (fun (k, neg, _) -> k = Exists_probe && neg)
                     c.lf_entries)
              live_fs_cases)
         = 25 );
    ( "detail shapes bounded per kind",
      List.for_all
        (fun (k, _, d) ->
          match k with
          | Join_segment ->
              d <> "" && String.length d <= 58
              && String.for_all (fun ch -> ch >= ' ' && ch <= '~') d
              && d <> "\\n" && d <> ", " && d <> " "
          | Write_file | Create_dir | Create_dir_all | Remove_file
          | Rename_path | Set_permissions | Read_to_string | Read_bytes
          | Read_dir | Read_link ->
              d = "std::fs" || d = "fs"
          | Canonicalize_path -> d = "std::fs" || d = "tokio::fs"
          | Tempdir_new | Join_dynamic | Symlink_create | File_create
          | File_open | Metadata_probe | Exists_probe | Is_file_probe
          | Is_dir_probe ->
              d <> "")
        all_entries );
  ]
