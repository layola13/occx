(* Cli completeness deepening round 16: doctor /
   integration / exec live-test configuration
   surface (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5-10, 14 and 15 pinned what the 424 live cases
   (doctor 18 + integration 270 + exec 136) feed the
   binary, the output and exit status they expect,
   the on-disk state they seed, the JSON they
   navigate, how they launch/await/tear down
   processes, the network peer they stand up and
   the environment they hand the child, but not
   the configuration each case installs or selects:
   the -c/--config overrides it passes, the
   --enable/--disable feature toggles and --profile
   it selects, the TOML sections and keys it seeds
   or demands in config / managed / requirements
   text, the config-file paths it writes or reads,
   and the config-carrying builder methods it
   chains.  Round 5 pinned override literals only
   as undifferentiated argv, round 8 the config.toml
   joins only as path segments; this module
   transcribes the configuration surface 1:1 per
   case, in body order, re-extracted independently
   from the upstream bodies anchored by the round-2
   registry spans (string/comment/raw-string
   aware; the extracted (file, name) set equals the
   round-2 registry exactly, 424 cases, no
   duplicates): 607 entries in 144 cases (doctor
   49 in 14, integration 362 in 91, exec 196 in
   39; max 36 in worktree_start_and_fork_use_host_
   pool_and_preserve_legacy_resume); the other 280
   cases configure wholly through shared helpers.
   The bool is "long --config form" for overrides,
   "enable rather than disable" for feature
   toggles, always true for a literal profile name,
   "array-of-tables" for TOML sections, "quoted
   key" for TOML keys, "write context" for config
   paths, and false for builder methods.  Keys and
   section names are transcribed verbatim; values
   never are, only their form (bool / string /
   number / array / table / dynamic format capture
   / bare), so no fixture credential wording
   enters.

   - Override_arg 116 in 65 cases (53 distinct
     keys; only 4 long-form, 2 of them inline
     --config=key=value): default_permissions:
     string 7, model_provider:string 6, daybreak:
     bool 6, log_dir:bare 5, mcp_oauth_credentials_
     store:string 5.  Value forms: bool 44, string
     37, bare 17, dynamic 9, table 5, number 3,
     array 1; one key is itself dynamic
     (plugins.{PLUGIN_KEY}.enabled).  Excluded and
     counted: 6 git -c user.name/user.email pairs
     and 34 -c/--config literals whose next literal
     is not key=value (shell/python -c, plugin/fork
     subcommands, configOverrides JSON field, the
     deliberate missing-equals rejection case).
   - Feature_toggle_arg 7 in 3 cases (enable 4,
     disable 3; api_key_model_discovery and
     statsig_gates toggled both ways) and
     Profile_arg 6 in 6 cases (work 3, bot/queue/
     demo 1; 1 dynamic profile name excluded).
     Every feature-toggle case also passes an
     override.
   - Toml_section 105 in 60 cases from 90 TOML-
     shaped literals (a section header or at least
     two key=value lines; 3 array-of-tables, all
     [[environments]]): [features] 18,
     [projects.{}] 7 (dynamic project path),
     [application.network.domains] 5, [otel] and
     [analytics] 4.  Toml_key 243 in 70 cases (89
     distinct keys, 13 quoted incl. domain keys
     and the deliberate empty key): cli_auth_
     credentials_store:string 18, chatgpt_base_url
     and url string 11, enabled:bool 10, name/
     base_url/trust_level/extends string 8.
     Value forms: string 153, bool 60, dynamic
     12, table 7, array 6, number 5.  Excluded
     and counted: 9 TOML-shaped literals that are
     not configuration (2 execpolicy prefix_rule
     bodies, git-credential protocol/host, env
     assignments, a python script, and the
     [PID]/[HOME] x2/[thread-id] snapshot
     placeholders).  Inline-table inner keys are
     not separate entries; the outer key carries
     form table.
   - Config_path 117 in 85 cases: config.toml
     106, .codex/config.toml 9 (project layer),
     managed_config.toml 2; 74 in write context
     (fs::write in the same statement), 43 read /
     asserted / bound to a path variable first.
     56 cases both name a config path and seed
     TOML keys; 18 both pass an override and name
     a config path; 16 both override and seed.
   - Builder_config 13 in 5 cases: with_root_
     config 6, with_approval_policy 3, with_extra_
     config 2, with_provider_config and with_model
     1.  Zero census in case bodies: with_config,
     write_config, requirements.toml literal.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split, the
   override/seed/path overlaps and detail shapes.
   Nothing here reads or writes a config file;
   live replay of the 424 stays with the
   differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (configuration-surface data is upstream
   semantics copied 1:1; values deliberately not
   copied, only keys, sections and value forms). *)

type configuration_kind =
  | Override_arg
  | Feature_toggle_arg
  | Profile_arg
  | Toml_section
  | Toml_key
  | Config_path
  | Builder_config

type live_configuration_case = {
  lc_file : string;
  lc_name : string;
  lc_entries : (configuration_kind * bool * string) list;
      (* kind, long-form / enable / literal-profile /
         array-of-tables / quoted-key / write-context
         flag, detail (key:value-form / feature /
         profile / section / path / builder method),
         in body order *)
}

let lc file name entries =
  { lc_file = file; lc_name = name; lc_entries = entries }

let live_configuration_cases =
  [


    (* cli/tests/app_server.rs *)
    lc "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json"
      [(Override_arg, false, "features.future_toggle:bool")];
    lc "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand"
      [(Override_arg, false, "model:bare")];
    lc "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides"
      [(Override_arg, false, "features.multi_agent_mode:bool");
       (Feature_toggle_arg, true, "multi_agent_mode")];
    lc "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied"
      [(Override_arg, false, "sandbox_workspace_write.writable_roots:array")];
    lc "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings"
      [(Override_arg, false, "log_dir:bare")];
    lc "cli/tests/app_server.rs" "app_server_emits_json_info_events" [];
    lc "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [];
    lc "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [];
    lc "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider"
      [(Config_path, true, "config.toml"); (Toml_key, false, "model_provider:string");
       (Toml_section, false, "[model_providers.\"123\"]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string")];
    lc "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config"
      [(Override_arg, false, "cli_auth_credentials_store:bare")];
    lc "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory"
      [(Override_arg, false, "log_dir:bare")];
    lc "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [];
    lc "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart"
      [(Config_path, true, "config.toml"); (Toml_key, false, "oss_provider:string");
       (Toml_section, false, "[model_providers.custom]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Override_arg, false, "log_dir:bare")];
    lc "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning"
      [(Override_arg, true, "model:bare"); (Override_arg, false, "log_dir:bare");
       (Override_arg, false, "model_catalog_json:bare")];
    lc "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths"
      [(Override_arg, true, "log_dir:bare"); (Override_arg, false, "model_catalog_json:bare")];
    lc "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "plugins:bool"); (Config_path, false, "managed_config.toml")];
    lc "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "plugins:bool"); (Config_path, false, "managed_config.toml")];
    lc "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions"
      [(Config_path, true, "config.toml"); (Config_path, true, ".codex/config.toml")];
    lc "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [];
    lc "cli/tests/app_server.rs" "print_startup_config_validates_configuration"
      [(Config_path, false, "config.toml")];
    lc "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [];

    (* cli/tests/app_server_daemon.rs *)
    lc "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [];
    lc "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [];
    lc "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [];
    lc "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching"
      [(Override_arg, false, "features.prefer_mxc:dynamic")];
    lc "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings"
      [(Feature_toggle_arg, true, "api_key_model_discovery");
       (Feature_toggle_arg, false, "connectors");
       (Override_arg, false, "features.network_proxy.enabled:bool");
       (Override_arg, false, "features.send_message_to_user_async.root_agent:bool");
       (Feature_toggle_arg, false, "api_key_model_discovery");
       (Override_arg, false, "features.api_key_model_discovery:bool");
       (Feature_toggle_arg, true, "tool_registry")];
    lc "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [];
    lc "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [];
    lc "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [];
    lc "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [];
    lc "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [];
    lc "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [];
    lc "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [];
    lc "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [];
    lc "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [];
    lc "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [];

    (* cli/tests/app_server_daemon/package.rs *)
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    lc "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];

    (* cli/tests/app_server_daemon_windows.rs *)
    lc "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [];

    (* cli/tests/app_server_proxy.rs *)
    lc "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [];

    (* cli/tests/arg0_dispatch.rs *)
    lc "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [];

    (* cli/tests/cloud_config.rs *)
    lc "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [];
    lc "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [];
    lc "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [];
    lc "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection"
      [(Toml_section, false, "[application.network.domains]");
       (Toml_key, true, "'example.com':string")];
    lc "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure"
      [(Toml_section, false, "[application.network.domains]");
       (Toml_key, true, "'127.0.0.1':string"); (Toml_key, true, "'example.com':string")];
    lc "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "enforce_residency:string");
       (Toml_section, false, "[application.network.domains]");
       (Toml_key, true, "'127.0.0.1':string"); (Toml_section, false, "[windows]");
       (Toml_key, false, "require_mxc:bool"); (Config_path, true, "config.toml");
       (Config_path, false, "config.toml")];
    lc "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [];
    lc "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth"
      [(Toml_key, false, "forced_login_method:string");
       (Toml_key, false, "model_provider:string");
       (Toml_section, false, "[model_providers.cloud-provider]");
       (Toml_key, false, "name:string"); (Toml_key, false, "wire_api:string")];
    lc "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [];
    lc "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration"
      [(Toml_section, false, "[application.network]"); (Toml_key, false, "enabled:bool");
       (Toml_section, false, "[application.network.domains]");
       (Toml_key, true, "'gateway.example.com':string")];

    (* cli/tests/daemon_startup.rs *)
    lc "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [];
    lc "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [];
    lc "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [];
    lc "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [];
    lc "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [];
    lc "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [];
    lc "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [];
    lc "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [];
    lc "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [];
    lc "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [];
    lc "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [];
    lc "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [];
    lc "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [];
    lc "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [];
    lc "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [];
    lc "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [];
    lc "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [];
    lc "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [];
    lc "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [];
    lc "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [];
    lc "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [];
    lc "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [];
    lc "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [];
    lc "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [];
    lc "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [];

    (* cli/tests/daemon_telemetry.rs *)
    lc "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string"); (Toml_section, false, "[otel]");
       (Toml_key, false, "metrics_exporter:table");
       (Override_arg, false, "otel.metrics_exporter:string")];

    (* cli/tests/debug_clear_memories.rs *)
    lc "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [];
    lc "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [];

    (* cli/tests/debug_models.rs *)
    lc "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [];
    lc "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [];

    (* cli/tests/delete.rs *)
    lc "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [];

    (* cli/tests/doctor_enterprise_network.rs *)
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans"
      [(Override_arg, false, "mcp_servers.unrelated.url:dynamic")];
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config"
      [(Config_path, false, "config.toml"); (Toml_section, false, "[otel.span_attributes]");
       (Toml_key, true, "\"\":string")];
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [];
    lc "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements"
      [(Toml_section, false, "[permissions.filesystem]"); (Toml_key, false, "deny_read:array");
       (Toml_section, false, "[permissions.filesystem]"); (Toml_key, false, "deny_read:bool");
       (Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string"); (Toml_key, false, "model_provider:string");
       (Toml_section, false, "[model_providers.local]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Toml_key, false, "wire_api:string");
       (Toml_section, false, "[windows]"); (Toml_key, false, "sandbox:string");
       (Toml_key, false, "trust_level:string"); (Config_path, true, ".codex/config.toml")];
    lc "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots"
      [(Config_path, true, "config.toml"); (Toml_key, false, "model_provider:string");
       (Toml_section, false, "[model_providers.local]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Toml_key, false, "wire_api:string")];
    lc "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "respect_system_proxy:bool")];

    (* cli/tests/doctor_path_safety.rs *)
    lc "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [];
    lc "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [];
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths"
      [(Config_path, false, "config.toml"); (Toml_key, false, "sqlite_home:dynamic");
       (Toml_key, false, "log_dir:dynamic")];
    lc "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json"
      [(Config_path, false, "config.toml"); (Toml_key, false, "sqlite_home:dynamic");
       (Toml_key, false, "log_dir:dynamic")];
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata"
      [(Config_path, false, "config.toml"); (Config_path, false, "config.toml");
       (Toml_key, false, "wire_api:string"); (Toml_key, false, "http_headers:string")];
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode"
      [(Override_arg, false, "tui.fullscreen_transcript:dynamic")];
    lc "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths"
      [(Config_path, false, "config.toml"); (Toml_key, false, "default_permissions:string");
       (Toml_section, false, "[permissions.diagnostic]"); (Toml_key, false, "extends:string");
       (Toml_section, false, "[permissions.diagnostic.filesystem]")];
    lc "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [];
    lc "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers"
      [(Override_arg, false, "features.plugins:bool")];

    (* cli/tests/exec_mcp_shutdown.rs *)
    lc "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren"
      [(Builder_config, false, "with_extra_config");
       (Toml_section, false, "[mcp_servers.wrapped]"); (Toml_key, false, "command:string");
       (Toml_key, false, "args:array"); (Toml_key, false, "required:bool")];

    (* cli/tests/exec_server.rs *)
    lc "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference"
      [(Override_arg, false, "features.prefer_mxc:bool"); (Override_arg, false, "model:string")];
    lc "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [];
    lc "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_section, false, "[analytics]"); (Toml_key, false, "enabled:bool");
       (Toml_section, false, "[otel]"); (Toml_key, false, "environment:string");
       (Toml_key, false, "metrics_exporter:table")];
    lc "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [];
    lc "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[analytics]");
       (Toml_key, false, "enabled:bool"); (Toml_section, false, "[otel]");
       (Toml_key, false, "metrics_exporter:table")];
    lc "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [];
    lc "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[analytics]");
       (Toml_key, false, "enabled:bool"); (Toml_section, false, "[otel]");
       (Toml_key, false, "environment:string"); (Toml_key, false, "metrics_exporter:table")];
    lc "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [];

    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    lc "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials"
      [(Config_path, true, "config.toml")];

    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    lc "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers"
      [(Config_path, true, "config.toml")];

    (* cli/tests/exec_server_websocket_auth.rs *)
    lc "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [];
    lc "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [];
    lc "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [];
    lc "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration"
      [(Override_arg, false, "features.plugins:bool"); (Toml_section, true, "[[environments]]");
       (Toml_key, false, "id:string"); (Toml_key, false, "url:dynamic")];

    (* cli/tests/execpolicy.rs *)
    lc "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [];
    lc "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [];

    (* cli/tests/features.rs *)
    lc "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec"
      [(Override_arg, false, "approvals_reviewer:bare")];
    lc "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config"
      [(Override_arg, true, "model:bare")];
    lc "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[tui.keymap.editor]");
       (Toml_key, false, "insert_newline:dynamic")];
    lc "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal"
      [(Config_path, false, "config.toml"); (Config_path, false, "config.toml");
       (Config_path, false, "config.toml"); (Toml_section, false, "[tui]");
       (Toml_key, false, "bogus_key_xyz:number"); (Override_arg, false, "foo:bare");
       (Config_path, false, "config.toml");
       (Override_arg, false, "tui.status_line_provider:number");
       (Config_path, false, "config.toml"); (Profile_arg, true, "work");
       (Override_arg, false, "model_provider:string"); (Config_path, false, "config.toml");
       (Config_path, false, "config.toml")];
    lc "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal"
      [(Config_path, true, "config.toml"); (Toml_key, false, "default:string");
       (Toml_key, false, "include_local:bool"); (Toml_section, true, "[[environments]]");
       (Toml_key, false, "id:string"); (Toml_key, false, "url:string")];
    lc "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config"
      [(Config_path, false, "config.toml"); (Toml_section, false, "[features]")];
    lc "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config"
      [(Config_path, false, "config.toml"); (Toml_section, false, "[features]")];
    lc "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [];
    lc "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [];
    lc "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements"
      [(Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string"); (Toml_section, false, "[features]");
       (Toml_key, false, "fast_mode:bool"); (Toml_key, false, "in_app_voice:bool");
       (Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "fast_mode:bool"); (Toml_key, false, "in_app_voice:bool");
       (Config_path, false, "config.toml")];
    lc "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "forced_login_method:string")];
    lc "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [];
    lc "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread"
      [(Override_arg, false, "model:bare")];
    lc "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [];
    lc "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting"
      [(Override_arg, false, "sandbox_mode:bare")];
    lc "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [];
    lc "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [];
    lc "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [];
    lc "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [];

    (* cli/tests/login.rs *)
    lc "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [];
    lc "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [];
    lc "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [];
    lc "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json"
      [(Override_arg, false, "forced_login_method:string");
       (Override_arg, false, "forced_login_method:string")];
    lc "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "log_dir:dynamic")];
    lc "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [];
    lc "cli/tests/login.rs" "login_status_validates_configured_workload_identity"
      [(Override_arg, false, "forced_login_method:string")];
    lc "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing"
      [(Override_arg, false, "chatgpt_base_url:string")];
    lc "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider"
      [(Config_path, false, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "model_provider:string"); (Toml_key, false, "model:string");
       (Toml_key, false, "model_reasoning_effort:string");
       (Toml_section, false, "[model_providers.amazon-bedrock]");
       (Toml_key, false, "base_url:string");
       (Toml_section, false, "[model_providers.amazon-bedrock.aws]");
       (Toml_key, false, "profile:string"); (Toml_key, false, "region:string");
       (Toml_key, false, "auth_refresh:table");
       (Toml_section, false, "[model_providers.amazon-bedrock-runtime]");
       (Toml_key, false, "base_url:string");
       (Toml_section, false, "[model_providers.amazon-bedrock-runtime.aws]");
       (Toml_key, false, "profile:string"); (Toml_key, false, "region:string");
       (Toml_key, false, "auth_refresh:table")];
    lc "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string");
       (Toml_section, false, "[mcp_enterprise_managed_auth.idp]");
       (Toml_key, false, "issuer:string"); (Toml_key, false, "client_id:string")];
    lc "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled"
      [(Toml_section, false, "[mcp_enterprise_managed_auth.idp]");
       (Toml_key, false, "issuer:string"); (Toml_key, false, "client_id:string");
       (Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string"); (Toml_section, false, "[features]");
       (Toml_key, false, "use_xaa:bool");
       (Toml_section, false, "[mcp_enterprise_managed_auth.idp]");
       (Toml_key, false, "issuer:string"); (Toml_key, false, "client_id:string");
       (Toml_section, false, "[mcp_servers.enterprise]"); (Toml_key, false, "url:string");
       (Toml_key, false, "auth:string"); (Toml_key, false, "bearer_token_env_var:string");
       (Override_arg, false, "features.use_xaa:dynamic"); (Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string"); (Toml_section, false, "[features]");
       (Toml_key, false, "use_xaa:bool")];
    lc "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [];
    lc "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string")];
    lc "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [];

    (* cli/tests/marketplace_add.rs *)
    lc "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures"
      [(Override_arg, false, "commit.gpgsign:bool")];
    lc "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [];
    lc "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [];
    lc "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [];
    lc "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [];

    (* cli/tests/marketplace_remove.rs *)
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root"
      [(Config_path, false, "config.toml"); (Toml_section, false, "[marketplaces.debug]")];
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [];
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [];
    lc "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config"
      [(Config_path, false, "config.toml");
       (Override_arg, false, "marketplaces.debug.source_type:string")];

    (* cli/tests/marketplace_upgrade.rs *)
    lc "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [];
    lc "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome"
      [(Config_path, false, "config.toml")];
    lc "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [];

    (* cli/tests/mcp_add_remove.rs *)
    lc "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [];
    lc "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli"
      [(Config_path, false, "config.toml")];
    lc "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy"
      [(Override_arg, false, "mcp_oauth_credentials_store:string");
       (Config_path, false, "config.toml");
       (Override_arg, false, "mcp_oauth_credentials_store:string")];
    lc "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[profiles.work]");
       (Toml_key, false, "model:string"); (Profile_arg, true, "work");
       (Toml_section, false, "[profiles.work]")];
    lc "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [];
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token"
      [(Config_path, false, "config.toml"); (Toml_section, false, "[mcp_servers.github.oauth]")];
    lc "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [];
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [];
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options"
      [(Override_arg, false, "mcp_oauth_callback_port:number")];
    lc "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth"
      [(Toml_key, false, "command:string"); (Toml_key, false, "args:array")];
    lc "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [];
    lc "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [];

    (* cli/tests/mcp_list.rs *)
    lc "cli/tests/mcp_list.rs" "list_shows_empty_state" [];
    lc "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "plugins:bool"); (Toml_key, false, "remote_plugin:bool");
       (Toml_key, false, "enabled:bool")];
    lc "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy"
      [(Override_arg, false, "mcp_oauth_credentials_store:string")];
    lc "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited"
      [(Override_arg, false, "mcp_oauth_credentials_store:string")];
    lc "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic"
      [(Override_arg, false, "mcp_oauth_credentials_store:string")];
    lc "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [];
    lc "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[mcp_servers.shadowed]");
       (Toml_key, false, "command:string"); (Toml_section, false, "[mcp_servers.inherited]");
       (Toml_key, false, "command:string"); (Toml_section, false, "[mcp_servers.shadowed]");
       (Toml_key, false, "command:string"); (Toml_section, false, "[mcp_servers.profile_only]");
       (Toml_key, false, "command:string")];
    lc "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[mcp_servers.docs]");
       (Toml_key, false, "url:string"); (Toml_key, false, "http_headers_helper:dynamic");
       (Toml_section, false, "[mcp_servers.authenticated]"); (Toml_key, false, "url:string");
       (Toml_key, false, "http_headers:table");
       (Toml_key, false, "http_headers_helper:dynamic");
       (Toml_key, false, "http_headers_helper_env_vars:array")];
    lc "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [];

    (* cli/tests/mcp_login.rs *)
    lc "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [];
    lc "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [];
    lc "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [];
    lc "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [];
    lc "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [];
    lc "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [];
    lc "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [];

    (* cli/tests/migrate_nfs_db.rs *)
    lc "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [];

    (* cli/tests/plugin_cli.rs *)
    lc "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [];
    lc "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [];
    lc "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [];
    lc "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [];
    lc "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [];
    lc "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [];
    lc "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [];
    lc "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lc "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [];
    lc "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [];
    lc "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory"
      [(Override_arg, false, "plugins.{PLUGIN_KEY}.enabled:bool")];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove"
      [(Override_arg, false, "features.remote_plugin:bool")];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [];
    lc "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled"
      [(Override_arg, false, "features.remote_plugin:bool");
       (Override_arg, false, "features.plugins:bool")];

    (* cli/tests/queue.rs *)
    lc "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [];
    lc "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [];
    lc "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [];
    lc "cli/tests/queue.rs" "queue_rejects_empty_message" [];
    lc "cli/tests/queue.rs" "queue_rejects_unsupported_options" [];
    lc "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote"
      [(Builder_config, false, "with_root_config"); (Toml_key, false, "features.plugins:bool");
       (Toml_key, false, "analytics.enabled:bool"); (Builder_config, false, "with_root_config");
       (Builder_config, false, "with_approval_policy"); (Profile_arg, true, "bot");
       (Builder_config, false, "with_root_config");
       (Builder_config, false, "with_approval_policy");
       (Builder_config, false, "with_approval_policy");
       (Builder_config, false, "with_root_config")];
    lc "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth"
      [(Builder_config, false, "with_provider_config"); (Config_path, true, "config.toml")];
    lc "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [];
    lc "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [];
    lc "cli/tests/queue.rs" "remote_session_commands_validate_config"
      [(Config_path, false, "config.toml"); (Config_path, false, "config.toml");
       (Config_path, false, "config.toml"); (Config_path, false, "config.toml");
       (Toml_section, false, "[tui.presets.work]"); (Toml_key, false, "input:string");
       (Profile_arg, true, "queue"); (Config_path, false, "config.toml")];
    lc "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing"
      [(Config_path, true, "config.toml")];
    lc "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon"
      [(Override_arg, false, "analytics.enabled:bool")];
    lc "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [];

    (* cli/tests/remote_exec.rs *)
    lc "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings"
      [(Builder_config, false, "with_model"); (Builder_config, false, "with_root_config");
       (Builder_config, false, "with_root_config"); (Config_path, true, "config.toml");
       (Toml_key, false, "model:string"); (Toml_key, false, "model_reasoning_effort:string");
       (Override_arg, false, "model_reasoning_effort:bare");
       (Override_arg, false, "model_reasoning_effort:number");
       (Override_arg, false, "model:string"); (Override_arg, false, "model:string");
       (Override_arg, false, "model_reasoning_effort:bare");
       (Override_arg, false, "model_reasoning_effort:string")];
    lc "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [];

    (* cli/tests/rollout_trace.rs *)
    lc "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start"
      [(Builder_config, false, "with_extra_config"); (Toml_section, false, "[rollout_trace]");
       (Toml_key, false, "max_payload_bytes:number")];
    lc "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [];
    lc "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [];

    (* cli/tests/sandbox_cloud_config.rs *)
    lc "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [];
    lc "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation"
      [(Override_arg, false, "model_provider:string");
       (Override_arg, false, "default_permissions:string");
       (Override_arg, false, "permissions.cua:dynamic");
       (Override_arg, false, "approval_policy:string");
       (Toml_section, false, "[model_providers.cloud-provider]");
       (Toml_key, false, "name:string"); (Toml_key, false, "wire_api:string")];
    lc "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in"
      [(Toml_section, false, "[features]"); (Toml_key, false, "network_proxy:bool");
       (Toml_key, false, "credential_masking:bool")];
    lc "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin"
      [(Toml_section, false, "[features]"); (Toml_key, false, "credential_masking:bool");
       (Toml_key, false, "network_proxy:bool"); (Toml_section, false, "[permissions.base]");
       (Toml_key, false, "extends:string"); (Toml_section, false, "[permissions.base.network]");
       (Toml_key, false, "enabled:bool");
       (Toml_section, false, "[permissions.base.credentials]");
       (Toml_key, false, "mask_files:bool"); (Toml_key, false, "files:array");
       (Toml_section, false, "[permissions.build]"); (Toml_key, false, "extends:string")];
    lc "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "credential_masking:bool");
       (Toml_section, false, "[permissions.build]"); (Toml_key, false, "extends:string");
       (Toml_section, false, "[permissions.build.credentials]");
       (Toml_key, false, "mask_files:bool"); (Toml_key, false, "files:array")];

    (* cli/tests/sandbox_network_proxy.rs *)
    lc "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access"
      [(Config_path, true, "config.toml"); (Toml_key, false, "default_permissions:string");
       (Toml_section, false, "[features]"); (Toml_key, false, "network_proxy:bool");
       (Toml_key, false, "use_legacy_landlock:bool");
       (Toml_section, false, "[permissions.network-test]"); (Toml_key, false, "extends:string");
       (Toml_section, false, "[permissions.network-test.network]");
       (Toml_key, false, "enabled:bool"); (Toml_key, false, "mode:string")];
    lc "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access"
      [(Config_path, true, "config.toml"); (Toml_key, false, "default_permissions:string");
       (Toml_section, false, "[features]"); (Toml_key, false, "network_proxy:bool");
       (Toml_key, false, "use_legacy_landlock:bool");
       (Toml_section, false, "[permissions.network-test]"); (Toml_key, false, "extends:string");
       (Toml_section, false, "[permissions.network-test.network]");
       (Toml_key, false, "enabled:bool"); (Toml_key, false, "mode:string");
       (Toml_key, false, "allow_local_binding:bool");
       (Toml_section, false, "[permissions.network-test.network.domains]");
       (Toml_key, true, "\"{LOOPBACK}\":string")];

    (* cli/tests/sandbox_tty.rs *)
    lc "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [];

    (* cli/tests/sandbox_uninstall.rs *)
    lc "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data"
      [(Config_path, true, "config.toml"); (Config_path, false, "config.toml")];

    (* cli/tests/shared_sandbox_launcher.rs *)
    lc "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config"
      [(Config_path, true, ".codex/config.toml"); (Config_path, false, "config.toml");
       (Toml_section, false, "[projects.{}]"); (Toml_key, false, "trust_level:string");
       (Config_path, false, "config.toml")];
    lc "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [];
    lc "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [];

    (* cli/tests/statsig_startup.rs *)
    lc "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "check_for_update_on_startup:bool");
       (Toml_section, false, "[analytics]"); (Toml_key, false, "enabled:bool");
       (Toml_section, false, "[projects.{}]"); (Toml_key, false, "trust_level:string");
       (Override_arg, false, "default_permissions:string");
       (Feature_toggle_arg, true, "statsig_gates");
       (Feature_toggle_arg, false, "statsig_gates")];

    (* cli/tests/update.rs *)
    lc "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [];

    (* cli/tests/worktree.rs *)
    lc "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    lc "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [];
    lc "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [];

    (* exec/tests/event_processor_with_json_output.rs *)
    lc "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [];
    lc "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    lc "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    lc "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    lc "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    lc "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    lc "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    lc "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    lc "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [];
    lc "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [];
    lc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [];
    lc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [];
    lc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [];
    lc "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [];
    lc "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [];
    lc "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    lc "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [];
    lc "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    lc "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    lc "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    lc "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    lc "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    lc "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [];
    lc "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    lc "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    lc "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [];

    (* exec/tests/suite/add_dir.rs *)
    lc "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [];
    lc "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [];

    (* exec/tests/suite/agents_md.rs *)
    lc "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [];
    lc "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [];

    (* exec/tests/suite/apply_patch.rs *)
    lc "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [];
    lc "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [];
    lc "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once"
      [(Override_arg, false, "features.hooks:bool");
       (Override_arg, false, "features.shell_snapshot:bool");
       (Override_arg, false, "features.shell_snapshot_v2:bool")];
    lc "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads"
      [(Config_path, true, "config.toml"); (Toml_key, false, "default_permissions:string");
       (Toml_key, false, "approval_policy:string"); (Toml_section, false, "[features]");
       (Toml_key, false, "shell_snapshot:bool"); (Toml_key, false, "shell_snapshot_v2:bool");
       (Toml_section, false, "[permissions.aliases.filesystem]");
       (Toml_key, true, "\":minimal\":string"); (Toml_key, true, "\":project_roots\":string");
       (Override_arg, false, "default_permissions:string");
       (Override_arg, false, "approvals_reviewer:string");
       (Override_arg, false, "model_provider:string");
       (Override_arg, false, "model_providers.test:table")];
    lc "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [];
    lc "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff"
      [(Override_arg, false, "model_provider:string");
       (Override_arg, false, "model_providers.test:table");
       (Override_arg, false, "analytics.enabled:bool");
       (Override_arg, false, "chatgpt_base_url:dynamic")];

    (* exec/tests/suite/approval_policy.rs *)
    lc "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [];
    lc "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [];
    lc "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [];
    lc "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [];
    lc "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [];
    lc "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [];

    (* exec/tests/suite/auth_env.rs *)
    lc "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [];
    lc "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [];
    lc "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy"
      [(Config_path, true, "config.toml"); (Toml_key, false, "chatgpt_base_url:string");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_section, false, "[application.network]"); (Toml_key, false, "enabled:bool")];
    lc "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy"
      [(Config_path, true, "config.toml"); (Toml_key, false, "chatgpt_base_url:string");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_section, false, "[application.network.domains]");
       (Toml_key, true, "'foreign.example':string")];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    lc "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn"
      [(Override_arg, false, "model_provider:string");
       (Override_arg, false, "features.multi_agent:bool");
       (Override_arg, false, "features.multi_agent_v2:bool");
       (Override_arg, false, "features.enable_request_compression:bool")];
    lc "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error"
      [(Override_arg, false, "features.api_key_model_discovery:bool")];
    lc "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [];
    lc "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer"
      [(Override_arg, false, "features.goals:bool")];

    (* exec/tests/suite/cyber_access_program_tests.rs *)
    lc "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[features]");
       (Toml_key, false, "api_key_cyber_access_programs:bool");
       (Toml_key, false, "api_key_model_discovery:bool")];
    lc "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [];

    (* exec/tests/suite/daybreak.rs *)
    lc "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override"
      [(Override_arg, false, "daybreak:bool"); (Override_arg, false, "daybreak:bool");
       (Override_arg, false, "features.api_key_cyber_access_programs:bool");
       (Override_arg, false, "features.api_key_cyber_access_programs:bool")];
    lc "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider"
      [(Config_path, true, "config.toml"); (Toml_key, false, "daybreak:bool");
       (Toml_key, false, "features.cli_daybreak:bool")];
    lc "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability"
      [(Config_path, false, "config.toml"); (Toml_key, false, "model_provider:string");
       (Toml_section, false, "[model_providers.proxy]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Toml_key, false, "wire_api:string");
       (Toml_key, false, "requires_openai_auth:bool");
       (Override_arg, false, "daybreak:dynamic")];
    lc "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in"
      [(Config_path, false, "config.toml"); (Toml_key, false, "model_provider:string");
       (Toml_section, false, "[model_providers.proxy]"); (Toml_key, false, "name:string");
       (Toml_key, false, "base_url:string"); (Toml_key, false, "wire_api:string");
       (Toml_key, false, "capabilities.cyber_access_programs:bool");
       (Override_arg, false, "daybreak:dynamic"); (Config_path, true, ".codex/config.toml")];
    lc "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string");
       (Toml_key, false, "model_catalog_json:string"); (Toml_key, false, "model:string");
       (Toml_key, false, "features.cli_daybreak:bool"); (Override_arg, false, "daybreak:bool");
       (Override_arg, false, "features.cli_daybreak:bool");
       (Override_arg, false, "daybreak:bool")];
    lc "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn"
      [(Override_arg, false, "features.cli_daybreak:bool")];
    lc "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread"
      [(Override_arg, false, "features.cli_daybreak:bool");
       (Override_arg, false, "daybreak:bool"); (Override_arg, false, "daybreak:bool")];

    (* exec/tests/suite/ephemeral.rs *)
    lc "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [];
    lc "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [];

    (* exec/tests/suite/hooks.rs *)
    lc "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [];

    (* exec/tests/suite/mcp_required_exit.rs *)
    lc "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "mcp_optional_startup_grace_ms:number");
       (Toml_section, false, "[mcp_servers.deadhttp]"); (Toml_key, false, "url:string");
       (Toml_section, false, "[mcp_servers.notification]"); (Toml_key, false, "url:string");
       (Toml_section, false, "[mcp_servers.status]"); (Toml_key, false, "url:string")];
    lc "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "mcp_optional_startup_grace_ms:number");
       (Toml_section, false, "[features]"); (Toml_key, false, "mcp_2026_07_28:bool");
       (Toml_section, false, "[mcp_servers.status]"); (Toml_key, false, "url:string")];
    lc "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported"
      [(Config_path, true, "config.toml");
       (Toml_key, false, "mcp_optional_startup_grace_ms:number");
       (Toml_section, false, "[mcp_servers.deadhttp]"); (Toml_key, false, "url:string")];
    lc "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[mcp_servers.deadhttp]");
       (Toml_key, false, "url:string")];
    lc "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize"
      [(Toml_section, false, "[mcp_servers.required_broken]");
       (Toml_key, false, "command:string"); (Toml_key, false, "required:bool");
       (Config_path, false, "config.toml"); (Config_path, false, ".codex/config.toml")];

    (* exec/tests/suite/memories.rs *)
    lc "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt"
      [(Toml_key, false, "features.memories:bool");
       (Toml_key, false, "memories.use_memories:dynamic");
       (Toml_key, false, "memories.generate_memories:bool")];

    (* exec/tests/suite/originator.rs *)
    lc "exec/tests/suite/originator.rs" "send_codex_exec_originator" [];
    lc "exec/tests/suite/originator.rs" "supports_originator_override" [];

    (* exec/tests/suite/output_last_message.rs *)
    lc "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [];
    lc "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation"
      [(Override_arg, false, "approval_policy:string");
       (Override_arg, false, "sandbox_workspace_write.exclude_slash_tmp:bool");
       (Override_arg, false, "sandbox_workspace_write.exclude_tmpdir_env_var:bool")];
    lc "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [];

    (* exec/tests/suite/output_schema.rs *)
    lc "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [];
    lc "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [];

    (* exec/tests/suite/prompt_stdin.rs *)
    lc "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [];
    lc "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [];
    lc "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [];
    lc "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [];
    lc "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [];
    lc "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [];

    (* exec/tests/suite/resume.rs *)
    lc "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate"
      [(Override_arg, false, "experimental_thread_store:table")];
    lc "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file"
      [(Config_path, true, "config.toml");
       (Override_arg, false, "model_reasoning_effort:string");
       (Override_arg, false, "model_reasoning_effort:string")];
    lc "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [];
    lc "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file"
      [(Config_path, true, "config.toml"); (Toml_key, false, "default_permissions:string");
       (Toml_key, false, "model:string"); (Toml_key, false, "model_reasoning_effort:string");
       (Override_arg, false, "default_permissions:string");
       (Override_arg, false, "model_reasoning_effort:string")];
    lc "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested"
      [(Profile_arg, true, "work")];
    lc "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call"
      [(Config_path, true, "config.toml"); (Override_arg, false, "default_permissions:string")];
    lc "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace"
      [(Override_arg, false, "default_permissions:string")];
    lc "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history"
      [(Config_path, true, "config.toml")];
    lc "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings"
      [(Config_path, true, "config.toml"); (Toml_key, false, "sandbox_mode:string");
       (Toml_section, false, "[permissions.partial]"); (Toml_key, false, "extends:string");
       (Toml_key, false, "scratch:string"); (Override_arg, false, "default_permissions:string");
       (Override_arg, false, "sandbox_workspace_write.exclude_tmpdir_env_var:bool")];
    lc "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides"
      [(Override_arg, false, "agents.enabled:bool");
       (Override_arg, true, "agents.enabled:bool");
       (Override_arg, false, "agents.enabled:bool")];
    lc "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [];
    lc "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [];
    lc "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt"
      [(Override_arg, false, "approval_policy:string");
       (Override_arg, false, "approvals_reviewer:string")];

    (* exec/tests/suite/sandbox.rs *)
    lc "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [];
    lc "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [];
    lc "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [];
    lc "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation"
      [(Config_path, false, "config.toml")];
    lc "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [];

    (* exec/tests/suite/seatbelt.rs *)
    lc "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config"
      [(Config_path, true, "config.toml"); (Config_path, true, "config.toml");
       (Override_arg, false, "approvals_reviewer:string");
       (Override_arg, false, "features.shell_snapshot_v2:bool");
       (Override_arg, false, "allow_symlinked_codex_home:bool");
       (Override_arg, false, "model_provider:string");
       (Override_arg, false, "model_providers.test:table")];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs"
      [(Toml_key, false, "default_permissions:string");
       (Toml_section, false, "[permissions.test]"); (Toml_key, false, "extends:string");
       (Toml_section, false, "[permissions.test.filesystem]");
       (Toml_key, true, "\"{workspace}\":string");
       (Toml_key, true, "\"{workspace}/{{.env,secrets.yml}}*\":string");
       (Toml_key, true, "'{workspace}/config\\?.env':string");
       (Config_path, true, "config.toml")];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [];
    lc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [];

    (* exec/tests/suite/server_error_exit.rs *)
    lc "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [];
    lc "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [];
    lc "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [];
    lc "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [];
    lc "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [];

    (* exec/tests/suite/worktree.rs *)
    lc "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume"
      [(Config_path, true, "config.toml"); (Toml_key, false, "sandbox_mode:string");
       (Toml_key, false, "features.worktrees:bool"); (Toml_section, false, "[desktop]");
       (Toml_key, false, "git-worktree-root:dynamic"); (Toml_section, false, "[projects.{}]");
       (Toml_key, false, "trust_level:string"); (Toml_key, false, "features.worktrees:bool");
       (Toml_section, false, "[desktop]"); (Toml_key, false, "git-worktree-root:dynamic");
       (Config_path, true, ".codex/config.toml"); (Profile_arg, true, "demo");
       (Override_arg, false, "features.worktrees:bool");
       (Override_arg, false, "desktop.git-worktree-root:dynamic");
       (Override_arg, false, "desktop:table"); (Config_path, true, "config.toml");
       (Toml_key, false, "features.worktrees:bool"); (Toml_section, false, "[projects.{}]");
       (Toml_key, false, "trust_level:string"); (Config_path, true, "config.toml");
       (Toml_key, false, "features.worktrees:bool");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string"); (Toml_section, false, "[projects.{}]");
       (Toml_key, false, "trust_level:string"); (Toml_section, false, "[projects.{}]");
       (Toml_key, false, "trust_level:string"); (Config_path, false, ".codex/config.toml");
       (Config_path, true, ".codex/config.toml"); (Config_path, false, ".codex/config.toml");
       (Config_path, true, "config.toml"); (Toml_key, false, "features.worktrees:bool");
       (Toml_key, false, "cli_auth_credentials_store:string");
       (Toml_key, false, "chatgpt_base_url:string"); (Toml_section, false, "[projects.{}]");
       (Toml_key, false, "trust_level:string")];
    lc "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout"
      [(Config_path, false, "config.toml"); (Toml_key, false, "features.worktrees:bool");
       (Toml_key, false, "features.memories:bool")];
    lc "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation"
      [(Toml_key, false, "default:string"); (Toml_section, true, "[[environments]]");
       (Toml_key, false, "id:string"); (Toml_key, false, "url:string");
       (Override_arg, false, "features.worktrees:bool")];
    lc "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [];
  ]


let live_configuration_case_count =
  List.length live_configuration_cases

let key file name = file ^ "\000" ^ name

let live_configuration_keys =
  List.sort String.compare
    (List.map (fun c -> key c.lc_file c.lc_name)
       live_configuration_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.lc_file c.lc_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name,
          o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then
          List.length c.lc_entries
        else 0)
    0 live_configuration_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of c = Some domain && c.lc_entries <> [])
       live_configuration_cases)

let all_entries =
  List.concat_map (fun c -> c.lc_entries)
    live_configuration_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.lc_entries)
       live_configuration_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let flagged_count kind =
  List.length
    (List.filter (fun (k, q, _) -> k = kind && q)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.lc_entries)
           kinds)
       live_configuration_cases)

let has_suffix suffix s =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let form_count kind form =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && has_suffix (":" ^ form) d)
       all_entries)

let live_configuration_goldens_check () =
  [
    ("424 live configuration-surface cases",
     live_configuration_case_count = 424);
    ( "configuration set equals round-2 live registry exactly",
      live_configuration_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "607 entries in 144 cases, 280 without",
      List.length all_entries = 607
      && List.length
           (List.filter
              (fun c -> c.lc_entries <> [])
              live_configuration_cases)
         = 144
      && List.length
           (List.filter
              (fun c -> c.lc_entries = [])
              live_configuration_cases)
         = 280 );
    ( "49 doctor, 362 integration, 196 exec entries",
      domain_entries Outcomes.Doctor_case = 49
      && domain_entries Outcomes.Integration_case = 362
      && domain_entries Outcomes.Exec_case = 196 );
    ( "14 doctor, 91 integration, 39 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 14
      && domain_cases Outcomes.Integration_case = 91
      && domain_cases Outcomes.Exec_case = 39 );
    ( "max 36 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.lc_entries))
        0 live_configuration_cases
      = 36 );
    ( "116 override args in 65 cases, 4 long-form",
      kind_count Override_arg = 116
      && kind_cases Override_arg = 65
      && flagged_count Override_arg = 4
      && detail_count Override_arg
           "default_permissions:string"
         = 7
      && detail_count Override_arg "model_provider:string" = 6
      && detail_count Override_arg "daybreak:bool" = 6
      && detail_count Override_arg "log_dir:bare" = 5
      && detail_count Override_arg
           "plugins.{PLUGIN_KEY}.enabled:bool"
         = 1 );
    ( "override value forms: bool 44, string 37, bare 17",
      form_count Override_arg "bool" = 44
      && form_count Override_arg "string" = 37
      && form_count Override_arg "bare" = 17
      && form_count Override_arg "dynamic" = 9
      && form_count Override_arg "table" = 5
      && form_count Override_arg "number" = 3
      && form_count Override_arg "array" = 1 );
    ( "7 feature toggles in 3 cases, 4 enable",
      kind_count Feature_toggle_arg = 7
      && kind_cases Feature_toggle_arg = 3
      && flagged_count Feature_toggle_arg = 4
      && detail_count Feature_toggle_arg
           "api_key_model_discovery"
         = 2
      && detail_count Feature_toggle_arg "statsig_gates" = 2
      && detail_count Feature_toggle_arg "connectors" = 1 );
    ( "6 profile args in 6 cases, work x3",
      kind_count Profile_arg = 6
      && kind_cases Profile_arg = 6
      && flagged_count Profile_arg = 6
      && detail_count Profile_arg "work" = 3
      && detail_count Profile_arg "demo" = 1 );
    ( "105 TOML sections in 60 cases, 3 array-of-tables",
      kind_count Toml_section = 105
      && kind_cases Toml_section = 60
      && flagged_count Toml_section = 3
      && detail_count Toml_section "[features]" = 18
      && detail_count Toml_section "[projects.{}]" = 7
      && detail_count Toml_section
           "[application.network.domains]"
         = 5
      && detail_count Toml_section "[[environments]]" = 3 );
    ( "243 TOML keys in 70 cases, 13 quoted",
      kind_count Toml_key = 243
      && kind_cases Toml_key = 70
      && flagged_count Toml_key = 13
      && detail_count Toml_key
           "cli_auth_credentials_store:string"
         = 18
      && detail_count Toml_key "chatgpt_base_url:string" = 11
      && detail_count Toml_key "enabled:bool" = 10
      && detail_count Toml_key "\"\":string" = 1 );
    ( "TOML key value forms: string 153, bool 60, dynamic 12",
      form_count Toml_key "string" = 153
      && form_count Toml_key "bool" = 60
      && form_count Toml_key "dynamic" = 12
      && form_count Toml_key "table" = 7
      && form_count Toml_key "array" = 6
      && form_count Toml_key "number" = 5 );
    ( "117 config paths in 85 cases, 74 write-context",
      kind_count Config_path = 117
      && kind_cases Config_path = 85
      && flagged_count Config_path = 74
      && detail_count Config_path "config.toml" = 106
      && detail_count Config_path ".codex/config.toml" = 9
      && detail_count Config_path "managed_config.toml" = 2 );
    ( "13 builder config methods in 5 cases",
      kind_count Builder_config = 13
      && kind_cases Builder_config = 5
      && flagged_count Builder_config = 0
      && detail_count Builder_config "with_root_config" = 6
      && detail_count Builder_config "with_approval_policy" = 3
      && detail_count Builder_config "with_model" = 1 );
    ( "cross-kind overlaps pinned",
      cases_with [ Override_arg; Toml_key ] = 16
      && cases_with [ Override_arg; Config_path ] = 18
      && cases_with [ Toml_section; Toml_key ] = 56
      && cases_with [ Config_path; Toml_key ] = 56
      && cases_with [ Override_arg; Feature_toggle_arg ] = 3 );
    ( "detail shapes bounded: printable ASCII, at most 51 chars",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 51
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d)
        all_entries );
  ]
