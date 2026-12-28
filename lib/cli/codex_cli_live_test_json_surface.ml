(* Cli completeness deepening round 9: doctor /
   integration / exec live-test JSON structured-data
   surface (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5-8 pinned what the 424 live cases (doctor 18 +
   integration 270 + exec 136) feed the binary, the
   literal output they expect, the exit status they
   demand and the on-disk state they seed, but not
   how each case builds, parses and navigates the
   structured JSON it asserts on -- the doctor
   report checks tree, the exec JSONL event stream
   and the integration RPC/plugin payloads.  This
   module transcribes that surface 1:1 per case, in
   body order, re-extracted independently from the
   upstream bodies anchored by the round-2 registry
   spans (string/comment/raw-string aware; the
   extracted (file, name) set equals the round-2
   registry exactly, 424 cases, no duplicates):
   1,047 entries in 171 cases (doctor 159 in 14,
   integration 632 in 110, exec 256 in 47; max 27
   in network_only_reports_recoverable_config_
   warnings_and_effective_config); the other 253
   cases assert only through helpers, snapshots or
   plain text.  The bool is the serde_json::
   qualification where the spelling carries one.

   - Parsing, always serde_json::-qualified (the 6
     bare from_str in the bodies are toml::from_str
     and excluded): Parse_slice 62 in 49 cases
     (doctor 12, integration 49, exec 1 -- doctor
     and integration parse captured stdout bytes),
     Parse_str 55 in 36 (1/34/20; 11 are function-
     reference .map(serde_json::from_str::<T>)
     over JSONL lines, no call parens), Parse_value
     4 in 3, To_value 2 in 2 (exec only).  Detail
     is the turbofish target where spelled
     (Value 27 + serde_json::Value 1 + ThreadEvent
     2 + codex_rollout::RolloutItem 1 for from_str;
     serde_json::Value 5 + Value 1 for from_slice)
     else "inferred" (24/56/4).
   - Json_macro 256 in 110 cases (7/170/79), 50
     spelled serde_json::json! and 206 bare json!
     (2 further serde_json::json are use imports
     inside bodies, not macro calls).  Detail is
     the constructed shape: object:<first key> 217
     (62 distinct first keys; type 28, method 23,
     id 14, installed/plugins 13 each, cyber 11),
     string 11, bool 10, array 9, dynamic:<head> 8
     (token/value/results/updates/events/
     expected_phase/scratch/expected_roots),
     number 1, null 0.  Constructed values are not
     copied, only shape and first key.
   - Serialize 40 in 28 cases, always qualified:
     to_vec 18, to_string 16, to_string_pretty 3
     (all doctor), to_vec_pretty 3.  No to_writer
     or from_reader occurs.
   - Navigation: Index_key 449 in 100 cases
     (111/252/86; doctor is the densest domain per
     case), detail the literal key verbatim (145
     distinct, longest 29, none empty/non-ASCII;
     status 43, checks 28, method 21, details 19,
     id/params 15 each).  The 51 single-string
     array literals [".."] in the same bodies
     (&[..] 19, json value arrays after ':' 13,
     vec![..] 11, call argument 5, tuple element
     2, comparison 1) are excluded by receiver
     context and counted here, reconciling the raw
     500 [".."] census.  Index_position 35 in 22
     cases ("0" 30, "1" 4, "3" 1; the one vec![42]
     excluded), Get_key 33 in 26 (32 literal keys,
     access_programs 6, plus 1 <dynamic>),
     Contains_key 9 in 5 (5 literal, 4 <dynamic>).
     Index/get receivers are syntactic, not typed:
     a minority navigate TOML tables or maps with
     the same spelling, counted as spelled.
   - Accessor 83 in 45 cases: as_str 53 (51 method
     + 2 Value::as_str path form, 1 of those
     serde_json::-qualified), as_array 11 (1 path
     form, qualified), as_object_mut 5, as_object
     4, as_u64 2, is_object/is_array/is_string 2
     each, as_i64/is_null 1 each; as_bool/as_f64/
     as_number/is_boolean/is_number and .pointer
     never occur.  Value_variant 19 in 11 cases:
     String 11, Null 8 (6 serde_json::-qualified;
     the one Value::Table is toml and excluded).
     61 cases both parse and index by key, 20 both
     build with json! and serialize, 14 index by
     key with no parse or json! in the body
     (helper-parsed payloads).

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split above, and
   bound detail shapes (keys non-empty ASCII,
   qualification only where the spelling allows
   it, shapes/accessors from the closed sets), so
   the transcription cannot drift.  Nothing here
   parses JSON; live replay of the 424 stays with
   the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (JSON-surface data is upstream semantics
   copied 1:1). *)

type json_kind =
  | Parse_str
  | Parse_slice
  | Parse_value
  | To_value
  | Json_macro
  | Serialize
  | Index_key
  | Index_position
  | Get_key
  | Contains_key
  | Accessor
  | Value_variant

type live_json_case = {
  lj_file : string;
  lj_name : string;
  lj_entries : (json_kind * bool * string) list;
      (* kind, serde_json::-qualified, detail (target
         type / shape / key / accessor), in body
         order *)
}

let lj file name entries =
  { lj_file = file; lj_name = name; lj_entries = entries }

let live_json_cases =
  [
    lj "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" [];
    lj "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" [(Parse_slice, true, "inferred"); (Index_key, false, "error"); (Index_key, false, "data"); (Index_key, false, "reason"); (Parse_slice, true, "inferred"); (Index_key, false, "id"); (Index_key, false, "error"); (Index_key, false, "error")];
    lj "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" [];
    lj "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" [];
    lj "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" [];
    lj "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" [];
    lj "cli/tests/app_server.rs" "app_server_emits_json_info_events" [(Json_macro, false, "object:level")];
    lj "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [];
    lj "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [];
    lj "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" [];
    lj "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" [(Get_key, false, "cli_auth_credentials_store"); (Json_macro, false, "string")];
    lj "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" [];
    lj "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [];
    lj "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" [];
    lj "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" [(Serialize, true, "to_vec")];
    lj "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" [];
    lj "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" [];
    lj "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" [];
    lj "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" [(Serialize, true, "to_string"); (Parse_slice, true, "inferred"); (Index_key, false, "configRequirements"); (Index_key, false, "requirements"); (Index_key, false, "allowedLoginMethods"); (Json_macro, false, "array")];
    lj "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [(Parse_slice, true, "inferred"); (Index_key, false, "error"); (Index_key, false, "message")];
    lj "cli/tests/app_server.rs" "print_startup_config_validates_configuration" [(Parse_slice, true, "inferred"); (Index_key, false, "error"); (Index_key, false, "data"); (Index_key, false, "reason"); (Index_key, false, "error"); (Index_key, false, "data"); (Index_key, false, "filePath"); (Accessor, false, "as_str"); (Index_key, false, "error"); (Index_key, false, "data"); (Index_key, false, "line"); (Accessor, false, "as_u64"); (Get_key, false, "configRequirements"); (Index_key, false, "appServerVersion"); (Index_key, false, "configRequirements"); (Get_key, false, "requirements"); (Get_key, false, "config")];
    lj "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [(Parse_slice, true, "serde_json::Value"); (Parse_slice, true, "serde_json::Value")];
    lj "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [(Parse_slice, true, "inferred"); (Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [(Index_key, false, "autoUpdateEnabled"); (Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [(Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" [(Parse_slice, true, "inferred"); (Index_key, false, "status"); (Parse_slice, true, "inferred"); (Index_key, false, "featureOverrides"); (Json_macro, true, "object:prefer_mxc")];
    lj "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" [(Serialize, true, "to_vec"); (Json_macro, true, "object:shutdownGraceSeconds"); (Parse_slice, true, "inferred"); (Index_key, false, "status"); (Index_key, false, "pid"); (Accessor, false, "as_u64"); (Parse_slice, true, "inferred"); (Index_key, false, "featureOverrides"); (Json_macro, true, "object:api_key_model_discovery"); (Index_key, false, "updater"); (Index_key, false, "autoUpdateEnabled"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [(Parse_slice, true, "inferred"); (Index_key, false, "status"); (Parse_slice, true, "inferred"); (Index_key, false, "processIdentity"); (Accessor, false, "is_object"); (Index_key, false, "processStartTime"); (Index_key, false, "backend"); (Parse_slice, true, "inferred"); (Accessor, false, "as_object_mut"); (Serialize, true, "to_vec"); (Index_key, false, "pid")];
    lj "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [];
    lj "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [(Index_key, false, "status"); (Index_key, false, "status"); (Parse_slice, true, "inferred"); (Accessor, false, "as_object_mut"); (Serialize, true, "to_vec"); (Index_key, false, "status"); (Index_key, false, "processIdentity"); (Parse_slice, true, "inferred"); (Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [(Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [(Index_key, false, "status"); (Parse_slice, true, "inferred"); (Index_key, false, "processStartTime"); (Serialize, true, "to_vec"); (Index_key, false, "status"); (Index_key, false, "backend"); (Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [(Parse_slice, true, "inferred"); (Index_key, false, "status"); (Parse_slice, true, "inferred"); (Index_key, false, "processStartTime"); (Index_key, false, "processIdentity"); (Accessor, false, "is_object")];
    lj "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [(Index_key, false, "status"); (Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [(Index_key, false, "status"); (Serialize, true, "to_vec"); (Json_macro, true, "object:updater"); (Index_key, false, "status"); (Index_key, false, "autoUpdateEnabled"); (Serialize, true, "to_vec"); (Json_macro, true, "object:updater"); (Index_key, false, "status"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [(Index_key, false, "status"); (Index_key, false, "backend"); (Value_variant, false, "Null"); (Index_key, false, "status")];
    lj "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [(Index_key, false, "status")];
    lj "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    lj "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    lj "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    lj "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];
    lj "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [(Json_macro, true, "object:layoutVersion"); (Serialize, true, "to_vec"); (Serialize, true, "to_vec"); (Json_macro, true, "object:sha256"); (Parse_slice, true, "inferred"); (Index_key, false, "entrypoint"); (Parse_slice, true, "inferred"); (Json_macro, true, "object:sha256")];
    lj "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [];
    lj "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [];
    lj "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [(Parse_slice, true, "inferred"); (Index_position, false, "0"); (Index_key, false, "name"); (Index_position, false, "0"); (Index_key, false, "transport"); (Index_key, false, "type"); (Index_position, false, "0"); (Index_key, false, "transport"); (Index_key, false, "url"); (Parse_slice, true, "inferred"); (Index_key, false, "name"); (Index_key, false, "transport"); (Index_key, false, "url")];
    lj "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [(Json_macro, false, "object:resource"); (Json_macro, false, "object:issuer"); (Json_macro, false, "object:access_token"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Parse_slice, true, "inferred"); (Accessor, false, "as_object"); (Index_key, false, "server_name"); (Index_key, false, "server_url"); (Index_key, false, "client_id"); (Index_key, false, "access_token"); (Index_key, false, "refresh_token"); (Index_key, false, "scopes"); (Json_macro, false, "array"); (Parse_slice, true, "inferred"); (Index_position, false, "0"); (Index_key, false, "name"); (Index_position, false, "0"); (Index_key, false, "auth_status")];
    lj "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [(Contains_key, false, "local-docs"); (Contains_key, false, "<dynamic>"); (Contains_key, false, "local-docs"); (Contains_key, false, "<dynamic>")];
    lj "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" [];
    lj "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" [(Parse_slice, true, "inferred"); (Index_key, false, "configRequirements"); (Index_key, false, "requirements"); (Index_key, false, "allowedLoginMethods"); (Json_macro, false, "array"); (Index_key, false, "application"); (Index_key, false, "network"); (Index_key, false, "domains"); (Index_key, false, "example.com"); (Index_key, false, "error"); (Index_key, false, "data"); (Index_key, false, "reason"); (Get_key, false, "configRequirements")];
    lj "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" [(Index_key, false, "configRequirements"); (Index_key, false, "configRequirements"); (Get_key, false, "model_provider")];
    lj "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [(Get_key, false, "<dynamic>")];
    lj "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" [];
    lj "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [];
    lj "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" [];
    lj "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [];
    lj "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [];
    lj "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [];
    lj "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [];
    lj "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [];
    lj "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [];
    lj "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [];
    lj "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [];
    lj "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [];
    lj "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [];
    lj "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [];
    lj "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [];
    lj "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [];
    lj "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [];
    lj "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [];
    lj "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [];
    lj "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [];
    lj "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [];
    lj "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [];
    lj "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [];
    lj "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [];
    lj "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [];
    lj "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [];
    lj "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [];
    lj "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [];
    lj "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" [(Parse_slice, true, "Value"); (Index_key, false, "resourceMetrics"); (Accessor, false, "as_array"); (Index_key, false, "scopeMetrics"); (Accessor, false, "as_array"); (Index_key, false, "metrics"); (Accessor, false, "as_array"); (Index_key, false, "name"); (Index_key, false, "sum"); (Index_key, false, "dataPoints"); (Accessor, false, "as_array"); (Index_position, false, "0"); (Index_key, false, "asInt"); (Index_position, false, "0"); (Index_key, false, "attributes"); (Accessor, false, "as_array"); (Index_key, false, "key"); (Index_key, false, "value"); (Index_key, false, "stringValue")];
    lj "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [];
    lj "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [];
    lj "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [(Parse_str, true, "inferred"); (Index_key, false, "models"); (Accessor, false, "is_array"); (Index_key, false, "models"); (Accessor, false, "as_array")];
    lj "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [(Parse_str, true, "inferred"); (Index_key, false, "models"); (Accessor, false, "is_array"); (Index_key, false, "models"); (Accessor, false, "as_array")];
    lj "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [];
    lj "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Accessor, false, "as_object")];
    lj "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "details"); (Index_key, false, "startup warnings"); (Accessor, false, "as_str"); (Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "details"); (Index_key, false, "startup warnings"); (Accessor, false, "as_str"); (Index_key, false, "details"); (Index_key, false, "startup warning"); (Accessor, false, "as_array"); (Accessor, false, "as_str"); (Index_key, false, "checks"); (Accessor, false, "as_object"); (Index_key, false, "status"); (Json_macro, false, "object:overallStatus"); (Index_key, false, "overallStatus"); (Index_key, false, "summary"); (Index_key, false, "details"); (Index_key, false, "configuration scope"); (Index_key, false, "details"); (Index_key, false, "model provider"); (Json_macro, false, "object:overallStatus")];
    lj "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Accessor, false, "as_object"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "status"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "details"); (Index_key, false, "network diagnostics")];
    lj "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [];
    lj "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" [];
    lj "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" [(Serialize, true, "to_string"); (Json_macro, false, "object:requirements_toml"); (Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "checks"); (Index_key, false, "sandbox.helpers"); (Index_key, false, "details"); (Index_key, false, "status"); (Index_key, false, "details"); (Index_key, false, "cwd"); (Serialize, true, "to_string_pretty"); (Json_macro, false, "object:scope"); (Index_key, false, "details"); (Index_key, false, "configuration scope"); (Index_key, false, "details"); (Index_key, false, "active thread overrides"); (Index_key, false, "denied-read rules"); (Index_key, false, "denied-read glob rules"); (Index_key, false, "glob scan max depth"); (Index_key, false, "managed filesystem source"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "status"); (Index_key, false, "checks"); (Get_key, false, "sandbox.helpers")];
    lj "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "network.provider_reachability"); (Index_key, false, "details"); (Index_key, false, "local API inference URL"); (Accessor, false, "as_str")];
    lj "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" [(Index_key, false, "checks"); (Index_key, false, "network.env"); (Index_key, false, "details"); (Index_key, false, "respect system proxy"); (Json_macro, false, "string"); (Index_key, false, "system proxy"); (Accessor, false, "as_str"); (Index_key, false, "checks"); (Index_key, false, "network.env"); (Index_key, false, "details"); (Index_key, false, "respect system proxy"); (Json_macro, false, "string")];
    lj "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "installation"); (Index_key, false, "details"); (Index_key, false, "managed by npm"); (Index_key, false, "checks"); (Index_key, false, "runtime.search"); (Index_key, false, "status"); (Index_key, false, "checks"); (Index_key, false, "runtime.search"); (Index_key, false, "details"); (Index_key, false, "search command path"); (Index_key, false, "checks"); (Index_key, false, "git.environment"); (Index_key, false, "summary")];
    lj "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "terminal.env"); (Index_key, false, "status"); (Index_key, false, "overallStatus")];
    lj "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" [(Value_variant, false, "String"); (Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "state.paths"); (Index_key, false, "status"); (Index_key, false, "checks"); (Index_key, false, "state.paths"); (Index_key, false, "summary"); (Index_key, false, "checks"); (Index_key, false, "state.paths"); (Index_key, false, "issues"); (Index_position, false, "0"); (Index_key, false, "cause")];
    lj "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" [(Value_variant, false, "String"); (Parse_str, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "state.paths"); (Index_key, false, "summary"); (Index_key, false, "checks"); (Index_key, false, "state.paths"); (Index_key, false, "issues"); (Index_position, false, "0"); (Index_key, false, "cause")];
    lj "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" [(Value_variant, false, "String"); (Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Accessor, false, "as_object_mut"); (Index_key, false, "details"); (Index_key, false, "file"); (Accessor, false, "as_str"); (Index_key, false, "details"); (Index_key, false, "file"); (Value_variant, false, "String"); (Serialize, true, "to_string_pretty")];
    lj "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" [(Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "config.load"); (Index_key, false, "details"); (Index_key, false, "configured TUI mode")];
    lj "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" [(Value_variant, false, "String"); (Value_variant, false, "String"); (Parse_slice, true, "inferred"); (Index_key, false, "checks"); (Index_key, false, "sandbox.filesystem_paths"); (Index_key, false, "status"); (Index_key, false, "checks"); (Index_key, false, "sandbox.filesystem_paths"); (Index_key, false, "details"); (Accessor, false, "as_object_mut"); (Accessor, false, "as_object_mut"); (Accessor, false, "as_str"); (Value_variant, false, "String"); (Serialize, true, "to_string_pretty")];
    lj "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" [];
    lj "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [];
    lj "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" [(Json_macro, false, "object:classification")];
    lj "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" [];
    lj "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" [];
    lj "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" [];
    lj "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" [(Json_macro, true, "object:id"); (Json_macro, true, "object:method"); (Json_macro, true, "object:id"); (Index_key, false, "result"); (Index_key, false, "config"); (Index_key, false, "layers"); (Accessor, false, "as_array"); (Index_key, false, "source"); (Index_key, false, "toml"); (Accessor, false, "as_str")];
    lj "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [];
    lj "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" [(Json_macro, true, "object:environment_id"); (Json_macro, true, "object:valid"); (Accessor, false, "as_str"); (Parse_slice, true, "serde_json::Value")];
    lj "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [];
    lj "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" [(Json_macro, true, "object:detail"); (Json_macro, true, "object:environment_id"); (Get_key, false, "authorization"); (Json_macro, true, "object:valid"); (Json_macro, true, "object:version"); (Contains_key, false, "<dynamic>"); (Json_macro, true, "object:version"); (Index_key, false, "authorization"); (Contains_key, false, "<dynamic>")];
    lj "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [(Json_macro, true, "object:version")];
    lj "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" [(Json_macro, true, "object:id"); (Json_macro, true, "object:method"); (Json_macro, true, "object:id"); (Parse_slice, true, "serde_json::Value")];
    lj "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [];
    lj "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" [(Serialize, true, "to_vec"); (Json_macro, true, "object:auth_mode")];
    lj "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" [(Json_macro, true, "object:access_token"); (Json_macro, true, "object:environment_id")];
    lj "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" [(Accessor, false, "as_str"); (Json_macro, true, "object:id"); (Json_macro, true, "object:method"); (Json_macro, true, "object:id"); (Parse_str, true, "inferred"); (Index_key, false, "id"); (Get_key, false, "error"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "exitCode"); (Accessor, false, "as_i64"); (Json_macro, true, "object:id"); (Parse_str, true, "inferred"); (Index_key, false, "id"); (Index_key, false, "result"); (Json_macro, true, "object:dataBase64")];
    lj "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [(Json_macro, false, "object:exp"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Json_macro, false, "object:id"); (Parse_str, true, "inferred"); (Index_key, false, "id"); (Json_macro, false, "number"); (Get_key, false, "error"); (Index_key, false, "result"); (Index_key, false, "sessionId"); (Accessor, false, "is_string")];
    lj "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [];
    lj "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [];
    lj "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" [(Json_macro, false, "object:environmentId"); (Value_variant, true, "Null"); (Json_macro, false, "string"); (Json_macro, false, "dynamic:token"); (Value_variant, true, "Null"); (Json_macro, false, "object:environmentId"); (Index_key, false, "authBearerToken"); (Json_macro, false, "object:environmentId"); (Accessor, true, "as_str"); (Json_macro, false, "object:environmentId")];
    lj "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:decision")];
    lj "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:decision")];
    lj "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" [];
    lj "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" [];
    lj "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" [];
    lj "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" [];
    lj "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" [];
    lj "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" [];
    lj "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" [];
    lj "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [];
    lj "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [];
    lj "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" [(Accessor, false, "as_str"); (Json_macro, false, "object:requirements_toml")];
    lj "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" [];
    lj "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [];
    lj "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" [];
    lj "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [];
    lj "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" [];
    lj "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [];
    lj "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [];
    lj "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [];
    lj "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [];
    lj "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [];
    lj "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [];
    lj "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [];
    lj "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" [(Index_key, false, "OPENAI_API_KEY"); (Get_key, false, "tokens"); (Get_key, false, "agent_identity")];
    lj "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" [(Index_key, false, "OPENAI_API_KEY")];
    lj "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [];
    lj "cli/tests/login.rs" "login_status_validates_configured_workload_identity" [];
    lj "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" [];
    lj "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" [(Index_key, false, "model_providers")];
    lj "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" [(Json_macro, false, "object:chatgpt_user_id"); (Json_macro, false, "object:personal_access_token"); (Json_macro, false, "object:auth_mode"); (Serialize, true, "to_vec")];
    lj "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" [(Index_key, false, "other_sessions"); (Json_macro, false, "array"); (Serialize, true, "to_vec")];
    lj "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [];
    lj "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" [(Json_macro, false, "object:commit_attribution_enabled")];
    lj "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [(Json_macro, false, "object:device_auth_id"); (Json_macro, false, "object:authorization_code"); (Json_macro, false, "object:id_token"); (Serialize, true, "to_vec"); (Json_macro, false, "object:auth_mode"); (Index_position, false, "0"); (Json_macro, false, "object:token"); (Index_key, false, "tokens"); (Index_key, false, "refresh_token")];
    lj "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" [];
    lj "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [(Accessor, false, "as_str"); (Index_key, false, "marketplaces"); (Index_key, false, "debug"); (Index_key, false, "source_type"); (Accessor, false, "as_str"); (Index_key, false, "marketplaces"); (Index_key, false, "debug"); (Index_key, false, "source"); (Accessor, false, "as_str"); (Accessor, false, "as_str")];
    lj "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [(Accessor, false, "as_str"); (Parse_slice, true, "inferred"); (Json_macro, false, "object:marketplaceName")];
    lj "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [];
    lj "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [];
    lj "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" [];
    lj "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:marketplaceName")];
    lj "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [];
    lj "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" [];
    lj "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [];
    lj "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" [(Serialize, true, "to_string"); (Parse_slice, true, "inferred"); (Json_macro, false, "object:selectedMarketplaces")];
    lj "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [];
    lj "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [(Get_key, false, "docs")];
    lj "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" [(Parse_slice, true, "inferred"); (Index_key, false, "name"); (Parse_slice, true, "inferred"); (Index_position, false, "0"); (Index_key, false, "name")];
    lj "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" [(Json_macro, true, "object:issuer"); (Contains_key, false, "hosted"); (Index_key, false, "registered")];
    lj "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" [(Json_macro, true, "object:resource"); (Json_macro, true, "object:authorization_endpoint"); (Contains_key, false, "oauth"); (Value_variant, false, "String"); (Get_key, false, "x-gateway")];
    lj "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" [];
    lj "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [(Get_key, false, "envy"); (Get_key, false, "FOO"); (Get_key, false, "ALPHA")];
    lj "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" [(Get_key, false, "github")];
    lj "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [];
    lj "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [(Get_key, false, "issues")];
    lj "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" [(Get_key, false, "oauth-server")];
    lj "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" [(Json_macro, true, "object:issuer"); (Contains_key, false, "concurrent"); (Index_key, false, "issuer-bound")];
    lj "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [];
    lj "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [];
    lj "cli/tests/mcp_list.rs" "list_shows_empty_state" [];
    lj "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" [];
    lj "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" [(Json_macro, false, "object:resource"); (Json_macro, false, "object:authorization_endpoint"); (Parse_slice, true, "inferred"); (Index_position, false, "0"); (Index_key, false, "name"); (Index_position, false, "0"); (Index_key, false, "auth_status")];
    lj "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" [];
    lj "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" [(Json_macro, false, "object:authorization_endpoint"); (Parse_slice, true, "inferred"); (Index_position, false, "0"); (Index_key, false, "auth_status")];
    lj "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [(Parse_str, true, "inferred"); (Json_macro, false, "array")];
    lj "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" [];
    lj "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" [(Value_variant, false, "String"); (Value_variant, false, "String"); (Parse_str, true, "inferred"); (Index_key, false, "transport"); (Index_key, false, "http_headers_helper_env_vars"); (Json_macro, true, "array"); (Index_key, false, "name"); (Index_key, false, "name"); (Accessor, false, "as_str"); (Index_key, false, "auth_status"); (Accessor, false, "as_str"); (Parse_str, true, "inferred")];
    lj "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [];
    lj "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [];
    lj "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [(Json_macro, false, "object:issuer")];
    lj "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [];
    lj "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" [(Json_macro, false, "object:issuer"); (Index_key, false, "manual")];
    lj "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [];
    lj "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [];
    lj "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [];
    lj "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [(Json_macro, false, "object:access_token")];
    lj "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:marketplaces")];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:marketplaces")];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:marketplaces")];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [];
    lj "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:installed")];
    lj "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:installed")];
    lj "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:installed")];
    lj "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [];
    lj "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [];
    lj "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [];
    lj "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:pluginId")];
    lj "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [(Parse_slice, true, "inferred"); (Json_macro, false, "object:pluginId")];
    lj "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [];
    lj "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [];
    lj "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [];
    lj "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [];
    lj "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" [(Index_key, false, "enabled"); (Json_macro, false, "bool"); (Json_macro, false, "object:plugins"); (Parse_str, true, "Value"); (Parse_str, true, "Value")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [(Index_key, false, "enabled"); (Json_macro, false, "bool"); (Index_key, false, "release"); (Index_key, false, "version"); (Value_variant, false, "Null"); (Json_macro, false, "object:plugins"); (Parse_str, true, "Value")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [(Index_key, false, "installed"); (Json_macro, false, "bool"); (Index_key, false, "enabled"); (Json_macro, false, "bool"); (Index_key, false, "version"); (Json_macro, false, "string"); (Index_key, false, "enabled"); (Json_macro, false, "bool"); (Json_macro, false, "object:plugins"); (Parse_str, true, "Value"); (Parse_str, true, "Value"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [(Json_macro, false, "object:plugins"); (Json_macro, false, "object:plugins"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed"); (Index_key, false, "installed"); (Json_macro, false, "bool"); (Index_key, false, "enabled"); (Json_macro, false, "bool"); (Index_key, false, "version"); (Json_macro, false, "string"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" [(Index_key, false, "enabled"); (Json_macro, false, "bool"); (Json_macro, false, "object:plugins"); (Json_macro, false, "object:id"); (Json_macro, false, "object:id"); (Json_macro, false, "object:pluginId"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed"); (Parse_str, true, "Value"); (Json_macro, false, "object:pluginId"); (Index_key, false, "installed"); (Json_macro, false, "bool"); (Index_key, false, "enabled"); (Json_macro, false, "bool"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed"); (Json_macro, false, "object:plugins"); (Parse_str, true, "Value"); (Json_macro, false, "object:pluginId"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [(Json_macro, false, "object:plugins"); (Json_macro, false, "object:plugins"); (Json_macro, false, "object:id"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed"); (Parse_str, true, "Value"); (Json_macro, false, "object:pluginId")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [(Index_key, false, "id"); (Json_macro, false, "string"); (Json_macro, false, "object:plugins"); (Json_macro, false, "object:plugins"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed"); (Index_position, false, "0"); (Parse_slice, true, "inferred"); (Index_key, false, "fetched_at"); (Json_macro, false, "string"); (Serialize, true, "to_vec")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [(Json_macro, false, "object:plugins"); (Json_macro, false, "dynamic:value")];
    lj "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" [(Json_macro, false, "object:plugins"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed"); (Index_key, false, "pluginId"); (Json_macro, false, "string"); (Index_key, false, "marketplaceName"); (Json_macro, false, "string"); (Parse_str, true, "Value"); (Json_macro, false, "object:installed")];
    lj "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [(Index_key, false, "params"); (Index_key, false, "threadId"); (Index_key, false, "params"); (Index_key, false, "input"); (Index_position, false, "0"); (Index_key, false, "text")];
    lj "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [];
    lj "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [];
    lj "cli/tests/queue.rs" "queue_rejects_empty_message" [];
    lj "cli/tests/queue.rs" "queue_rejects_unsupported_options" [];
    lj "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" [(Parse_str, true, "Value"); (Parse_value, true, "inferred"); (Index_position, false, "0"); (Index_key, false, "thread_id")];
    lj "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" [(Index_key, false, "input"); (Index_key, false, "authorization"); (Parse_str, true, "inferred"); (Index_key, false, "x-codex-turn-metadata"); (Index_key, false, "turn_trigger"); (Parse_str, true, "Value"); (Index_position, false, "0"); (Index_key, false, "thread_id"); (Index_key, false, "type"); (Accessor, false, "as_str"); (Index_position, false, "3"); (Index_key, false, "input")];
    lj "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [];
    lj "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [];
    lj "cli/tests/queue.rs" "remote_session_commands_validate_config" [];
    lj "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" [];
    lj "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" [];
    lj "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [];
    lj "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" [(Serialize, true, "to_vec"); (Serialize, true, "to_string"); (Parse_str, true, "Value"); (Index_position, false, "0"); (Index_key, false, "thread_id"); (Index_position, false, "0"); (Index_key, false, "thread_id"); (Index_position, false, "0"); (Index_key, false, "thread_id"); (Accessor, false, "as_str"); (Parse_str, true, "inferred"); (Index_key, false, "payload"); (Index_key, false, "base_instructions"); (Index_key, false, "text"); (Index_key, false, "type"); (Index_key, false, "item"); (Index_key, false, "text"); (Json_macro, false, "object:model"); (Index_key, false, "model"); (Index_key, false, "reasoning"); (Index_key, false, "effort"); (Json_macro, false, "object:model")];
    lj "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [];
    lj "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" [(Json_macro, false, "object:max_bytes")];
    lj "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [(Json_macro, false, "object:type"); (Json_macro, false, "object:id"); (Index_key, false, "error"); (Json_macro, false, "object:code"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Index_position, false, "0"); (Index_key, false, "base_instructions"); (Index_key, false, "text"); (Accessor, false, "is_string"); (Index_key, false, "input"); (Accessor, false, "as_array"); (Index_key, false, "role"); (Index_key, false, "x-codex-inference-call-id")];
    lj "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [(Index_position, false, "0")];
    lj "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [(Json_macro, false, "object:enterprise_managed"); (Json_macro, false, "object:requirements_toml"); (Parse_slice, true, "inferred"); (Index_key, false, "signed_payload"); (Index_key, false, "chatgpt_user_id"); (Index_key, false, "account_id"); (Index_key, false, "bundle"); (Index_key, false, "requirements_toml")];
    lj "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" [(Json_macro, false, "object:config_toml")];
    lj "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" [(Json_macro, false, "object:requirements_toml")];
    lj "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" [(Json_macro, false, "object:config_toml")];
    lj "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" [];
    lj "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" [(Accessor, false, "as_str")];
    lj "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" [(Accessor, false, "as_str")];
    lj "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [];
    lj "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" [];
    lj "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [];
    lj "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [(Index_key, false, "method"); (Json_macro, false, "object:method"); (Parse_str, true, "inferred"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "message")];
    lj "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" [(Serialize, true, "to_string"); (Json_macro, false, "object:method"); (Parse_str, true, "inferred"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "message"); (Accessor, false, "as_str")];
    lj "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [(Json_macro, false, "object:method"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "status"); (Json_macro, false, "object:type")];
    lj "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [(Json_macro, false, "object:method"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "method"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "data"); (Accessor, false, "as_str"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "method"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "params"); (Index_key, false, "status"); (Json_macro, false, "object:type")];
    lj "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [(Json_macro, false, "object:method"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "status"); (Json_macro, false, "object:type")];
    lj "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [(Json_macro, false, "object:method"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "params"); (Index_key, false, "id"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "stream"); (Index_key, false, "params"); (Index_key, false, "data"); (Accessor, false, "as_str"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "status"); (Json_macro, false, "object:type")];
    lj "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [];
    lj "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [(Json_macro, false, "object:method"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Json_macro, false, "object:method"); (Parse_str, true, "inferred"); (Index_key, false, "method"); (Json_macro, false, "object:method"); (Index_key, false, "params"); (Index_key, false, "id"); (Index_key, false, "method"); (Index_key, false, "params"); (Index_key, false, "id")];
    lj "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" [(Json_macro, false, "object:runtime_agent_instance_id"); (Json_macro, false, "object:environment_id"); (Value_variant, false, "String"); (Json_macro, false, "object:models"); (Json_macro, false, "object:window_type"); (Json_macro, false, "object:user")];
    lj "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [];
    lj "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    lj "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [];
    lj "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [];
    lj "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [(Parse_str, true, "Value"); (Index_key, false, "item"); (Index_key, false, "type"); (Json_macro, false, "object:type"); (Index_key, false, "item"); (Index_key, false, "id"); (Json_macro, false, "object:type"); (Index_key, false, "item"); (Index_key, false, "id"); (Json_macro, false, "object:type"); (Index_key, false, "item"); (Index_key, false, "id"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type")];
    lj "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    lj "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    lj "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    lj "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    lj "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    lj "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    lj "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    lj "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [(Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:url"); (Json_macro, false, "object:url"); (Json_macro, false, "object:id"); (Index_key, false, "results"); (Json_macro, false, "dynamic:results"); (To_value, true, "to_value"); (Json_macro, false, "array")];
    lj "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [(Serialize, true, "to_string"); (Parse_str, true, "ThreadEvent")];
    lj "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [(Json_macro, false, "object:key"); (Json_macro, false, "dynamic:updates"); (Json_macro, false, "array"); (Json_macro, false, "object:key"); (Json_macro, false, "dynamic:events"); (Index_position, false, "0"); (Index_key, false, "item"); (Get_key, false, "progress"); (Json_macro, false, "object:key"); (Json_macro, false, "object:key")];
    lj "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [(Json_macro, false, "object:param"); (Json_macro, false, "object:param")];
    lj "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [(Value_variant, true, "Null"); (Value_variant, true, "Null"); (Json_macro, false, "object:type"); (Json_macro, false, "object:status"); (Value_variant, true, "Null"); (Value_variant, true, "Null"); (Json_macro, false, "object:type"); (Json_macro, false, "object:status")];
    lj "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [(Json_macro, false, "object:type"); (Parse_value, true, "inferred"); (Json_macro, false, "object:threadId"); (Parse_value, true, "inferred"); (Json_macro, false, "object:threadId")];
    lj "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [];
    lj "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    lj "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [(Json_macro, false, "object:id"); (Index_key, false, "phase"); (Json_macro, false, "dynamic:expected_phase"); (To_value, true, "to_value"); (Json_macro, false, "array")];
    lj "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    lj "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    lj "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    lj "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    lj "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    lj "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [(Parse_value, true, "inferred"); (Json_macro, false, "object:type")];
    lj "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    lj "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    lj "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [(Index_position, false, "0")];
    lj "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [];
    lj "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [];
    lj "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [];
    lj "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [];
    lj "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [];
    lj "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [];
    lj "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" [(Json_macro, true, "object:cmd")];
    lj "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" [(Serialize, true, "to_string"); (Serialize, true, "to_string"); (Json_macro, true, "object:cmd")];
    lj "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [];
    lj "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" [(Parse_slice, true, "serde_json::Value"); (Get_key, false, "events"); (Accessor, true, "as_array"); (Index_key, false, "event_type"); (Accessor, false, "as_str")];
    lj "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [];
    lj "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [];
    lj "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [];
    lj "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [];
    lj "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [];
    lj "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [];
    lj "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [];
    lj "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [];
    lj "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" [(Serialize, true, "to_vec"); (Json_macro, false, "object:auth_mode"); (Json_macro, false, "object:requirements_toml")];
    lj "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" [(Serialize, true, "to_vec"); (Json_macro, false, "object:auth_mode"); (Json_macro, false, "object:id_token"); (Json_macro, false, "object:empty-or-dynamic"); (Json_macro, false, "object:requirements_toml")];
    lj "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" [(Json_macro, false, "object:message"); (Index_key, false, "client_metadata"); (Parse_str, true, "inferred"); (Index_key, false, "item"); (Index_key, false, "tool"); (Json_macro, false, "object:type"); (Index_key, false, "item"); (Index_key, false, "id"); (Accessor, false, "as_str"); (Index_key, false, "x-codex-parent-thread-id"); (Index_key, false, "thread_id")];
    lj "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" [(Parse_str, true, "ThreadEvent")];
    lj "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [(Parse_str, true, "inferred"); (Index_key, false, "thread_id"); (Accessor, false, "as_str"); (Json_macro, false, "object:error"); (Parse_str, true, "inferred"); (Json_macro, false, "object:type")];
    lj "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" [(Parse_str, true, "inferred")];
    lj "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" [(Parse_str, true, "Value"); (Index_key, false, "type"); (Index_key, false, "thread_id"); (Accessor, false, "as_str"); (Get_key, false, "access_programs"); (Json_macro, false, "object:cyber"); (Json_macro, false, "object:cyber"); (Json_macro, false, "object:cyber")];
    lj "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [];
    lj "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" [(Get_key, false, "access_programs"); (Json_macro, false, "object:cyber")];
    lj "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" [];
    lj "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" [(Get_key, false, "access_programs"); (Json_macro, false, "object:cyber")];
    lj "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" [(Index_key, false, "access_programs"); (Json_macro, false, "object:cyber"); (Get_key, false, "access_programs")];
    lj "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" [(Index_key, false, "access_programs"); (Json_macro, false, "object:cyber"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Get_key, false, "access_programs"); (Json_macro, false, "object:cyber")];
    lj "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" [(Index_key, false, "access_programs"); (Json_macro, false, "object:cyber"); (Index_key, false, "access_programs"); (Json_macro, false, "object:cyber")];
    lj "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" [(Get_key, false, "access_programs"); (Accessor, false, "as_str"); (Accessor, false, "as_str"); (Index_key, false, "access_programs"); (Json_macro, false, "object:cyber")];
    lj "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [];
    lj "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [];
    lj "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [(Serialize, true, "to_vec_pretty"); (Json_macro, false, "object:hooks")];
    lj "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" [(Json_macro, false, "object:method"); (Json_macro, false, "object:jsonrpc"); (Index_key, false, "id"); (Json_macro, false, "object:method")];
    lj "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" [(Json_macro, false, "object:method"); (Json_macro, false, "object:method"); (Index_key, false, "method")];
    lj "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" [];
    lj "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" [];
    lj "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" [];
    lj "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" [(Index_key, false, "input")];
    lj "exec/tests/suite/originator.rs" "send_codex_exec_originator" [];
    lj "exec/tests/suite/originator.rs" "supports_originator_override" [];
    lj "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [];
    lj "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" [(Json_macro, true, "object:cmd")];
    lj "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [];
    lj "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [];
    lj "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [(Json_macro, true, "object:type"); (Serialize, true, "to_vec_pretty"); (Get_key, false, "text"); (Get_key, false, "format"); (Json_macro, true, "object:name")];
    lj "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [];
    lj "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [];
    lj "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [];
    lj "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [];
    lj "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [];
    lj "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [];
    lj "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" [(Parse_str, true, "inferred"); (Index_key, false, "payload"); (Index_key, false, "history_mode"); (Index_key, false, "payload"); (Index_key, false, "thread_source"); (Parse_str, true, "inferred"); (Index_key, false, "client_metadata"); (Index_key, false, "x-codex-turn-metadata"); (Accessor, false, "as_str"); (Index_key, false, "thread_id"); (Index_key, false, "turn_trigger"); (Index_key, false, "payload"); (Index_key, false, "id"); (Json_macro, true, "string"); (Index_position, false, "1"); (Index_key, false, "reasoning"); (Index_key, false, "effort")];
    lj "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [(Serialize, true, "to_string"); (Index_position, false, "0"); (Index_key, false, "service_tier"); (Index_position, false, "1"); (Index_key, false, "reasoning"); (Index_key, false, "effort"); (Index_key, false, "text"); (Index_key, false, "verbosity"); (Index_key, false, "reasoning"); (Index_key, false, "summary")];
    lj "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [(Json_macro, true, "object:type"); (Serialize, true, "to_vec_pretty"); (Index_position, false, "1"); (Get_key, false, "text"); (Get_key, false, "format"); (Json_macro, true, "object:name")];
    lj "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" [(Index_key, false, "model"); (Index_key, false, "reasoning"); (Index_key, false, "effort"); (Parse_str, true, "Value"); (Index_key, false, "type"); (Index_key, false, "payload"); (Index_key, false, "active_permission_profile"); (Index_key, false, "id")];
    lj "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" [(Json_macro, true, "object:models"); (Index_key, false, "model"); (Index_key, false, "model"); (Index_key, false, "model")];
    lj "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" [(Json_macro, true, "object:cmd")];
    lj "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" [(Parse_str, true, "Value"); (Index_key, false, "payload"); (Index_key, false, "type"); (Index_key, false, "payload"); (Index_key, false, "thread_settings"); (Index_key, false, "cwd"); (Json_macro, true, "dynamic:scratch"); (Index_key, false, "runtime_workspace_roots"); (Json_macro, true, "dynamic:expected_roots")];
    lj "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" [(Parse_str, true, "inferred"); (Index_key, false, "type"); (Index_key, false, "payload"); (Index_key, false, "type"); (Index_key, false, "type"); (Index_key, false, "payload"); (Index_key, false, "active_permission_profile"); (Accessor, false, "is_null")];
    lj "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" [(Parse_str, true, "codex_rollout::RolloutItem"); (Accessor, false, "as_str")];
    lj "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" [];
    lj "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [];
    lj "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [];
    lj "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" [(Parse_str, true, "inferred"); (Index_key, false, "payload"); (Index_key, false, "thread_source"); (Parse_str, true, "Value"); (Index_position, false, "0"); (Index_key, false, "type"); (Index_position, false, "0"); (Index_key, false, "thread_id"); (Accessor, false, "as_str"); (Parse_str, true, "Value"); (Index_position, false, "0"); (Index_key, false, "type"); (Index_position, false, "0"); (Index_key, false, "thread_id"); (Accessor, false, "as_str"); (Parse_str, true, "inferred"); (Index_key, false, "payload"); (Index_key, false, "forked_from_id"); (Index_key, false, "payload"); (Index_key, false, "thread_source"); (Index_key, false, "payload"); (Index_key, false, "history_base"); (Index_key, false, "thread_id"); (Index_position, false, "1")];
    lj "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [];
    lj "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [];
    lj "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [];
    lj "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" [];
    lj "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [];
    lj "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" [(Json_macro, false, "object:cmd")];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [];
    lj "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [];
    lj "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [];
    lj "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [];
    lj "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [(Parse_str, true, "serde_json::Value"); (Index_key, false, "item"); (Index_key, false, "text"); (Accessor, false, "as_str"); (Accessor, false, "as_str")];
    lj "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [(Json_macro, true, "object:type")];
    lj "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [(Json_macro, false, "object:error"); (Parse_str, true, "inferred"); (Json_macro, false, "object:type")];
    lj "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" [(Serialize, true, "to_string"); (Serialize, true, "to_string"); (Serialize, true, "to_string"); (Serialize, true, "to_string"); (Accessor, false, "as_str"); (Serialize, true, "to_vec"); (Json_macro, true, "object:auth_mode"); (Json_macro, true, "object:config_toml"); (Serialize, true, "to_string"); (Serialize, true, "to_string"); (Accessor, false, "as_str"); (Serialize, true, "to_string")];
    lj "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" [];
    lj "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" [];
    lj "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [];
  ]

let live_json_case_count = List.length live_json_cases

let key file name = file ^ "\000" ^ name

let live_json_keys =
  List.sort String.compare
    (List.map (fun c -> key c.lj_file c.lj_name) live_json_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.lj_file c.lj_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then List.length c.lj_entries else 0)
    0 live_json_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c -> domain_of c = Some domain && c.lj_entries <> [])
       live_json_cases)

let all_entries = List.concat_map (fun c -> c.lj_entries) live_json_cases

let kind_count kind =
  List.length (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _, _) -> k = kind) c.lj_entries)
       live_json_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, _, d) -> k = kind && d = detail) all_entries)

let qualified_count kind =
  List.length
    (List.filter (fun (k, q, _) -> k = kind && q) all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind -> List.exists (fun (k, _, _) -> k = kind) c.lj_entries)
           kinds)
       live_json_cases)

let has_prefix prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let live_json_goldens_check () =
  [
    ("424 live JSON-surface cases", live_json_case_count = 424);
    ( "JSON set equals round-2 live registry exactly",
      live_json_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "1047 entries in 171 cases, 253 without",
      List.length all_entries = 1047
      && List.length
           (List.filter (fun c -> c.lj_entries <> []) live_json_cases)
         = 171
      && List.length
           (List.filter (fun c -> c.lj_entries = []) live_json_cases)
         = 253 );
    ( "159 doctor, 632 integration, 256 exec entries",
      domain_entries Outcomes.Doctor_case = 159
      && domain_entries Outcomes.Integration_case = 632
      && domain_entries Outcomes.Exec_case = 256 );
    ( "14 doctor, 110 integration, 47 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 14
      && domain_cases Outcomes.Integration_case = 110
      && domain_cases Outcomes.Exec_case = 47 );
    ( "max 27 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.lj_entries))
        0 live_json_cases
      = 27 );
    ( "62 parse-slice, 55 parse-str, 4 parse-value, 2 to-value",
      kind_count Parse_slice = 62 && kind_cases Parse_slice = 49
      && kind_count Parse_str = 55 && kind_cases Parse_str = 36
      && kind_count Parse_value = 4 && kind_cases Parse_value = 3
      && kind_count To_value = 2 && kind_cases To_value = 2
      && detail_count Parse_str "Value" = 27
      && detail_count Parse_str "inferred" = 24
      && detail_count Parse_str "ThreadEvent" = 2
      && detail_count Parse_slice "inferred" = 56
      && detail_count Parse_slice "serde_json::Value" = 5 );
    ( "256 json macros in 110 cases, 50 qualified, shapes pinned",
      kind_count Json_macro = 256 && kind_cases Json_macro = 110
      && qualified_count Json_macro = 50
      && List.length
           (List.filter
              (fun (k, _, d) -> k = Json_macro && has_prefix "object:" d)
              all_entries)
         = 217
      && detail_count Json_macro "object:type" = 28
      && detail_count Json_macro "object:method" = 23
      && detail_count Json_macro "string" = 11
      && detail_count Json_macro "bool" = 10
      && detail_count Json_macro "array" = 9
      && detail_count Json_macro "number" = 1
      && List.length
           (List.filter
              (fun (k, _, d) -> k = Json_macro && has_prefix "dynamic:" d)
              all_entries)
         = 8 );
    ( "40 serializes in 28 cases by function",
      kind_count Serialize = 40 && kind_cases Serialize = 28
      && detail_count Serialize "to_vec" = 18
      && detail_count Serialize "to_string" = 16
      && detail_count Serialize "to_string_pretty" = 3
      && detail_count Serialize "to_vec_pretty" = 3 );
    ( "449 index keys in 100 cases, status/checks/method pinned",
      kind_count Index_key = 449 && kind_cases Index_key = 100
      && detail_count Index_key "status" = 43
      && detail_count Index_key "checks" = 28
      && detail_count Index_key "method" = 21
      && detail_count Index_key "details" = 19 );
    ( "35 index positions, 33 get-key, 9 contains-key",
      kind_count Index_position = 35 && kind_cases Index_position = 22
      && detail_count Index_position "0" = 30
      && detail_count Index_position "1" = 4
      && detail_count Index_position "3" = 1
      && kind_count Get_key = 33 && kind_cases Get_key = 26
      && detail_count Get_key "access_programs" = 6
      && detail_count Get_key "<dynamic>" = 1
      && kind_count Contains_key = 9 && kind_cases Contains_key = 5
      && detail_count Contains_key "<dynamic>" = 4 );
    ( "83 accessors in 45 cases, 19 value variants in 11",
      kind_count Accessor = 83 && kind_cases Accessor = 45
      && detail_count Accessor "as_str" = 53
      && detail_count Accessor "as_array" = 11
      && detail_count Accessor "as_object_mut" = 5
      && detail_count Accessor "as_object" = 4
      && detail_count Accessor "as_bool" = 0
      && qualified_count Accessor = 2
      && kind_count Value_variant = 19
      && kind_cases Value_variant = 11
      && detail_count Value_variant "String" = 11
      && detail_count Value_variant "Null" = 8
      && qualified_count Value_variant = 6 );
    ( "qualification only where the spelling allows it",
      List.for_all
        (fun (k, q, _) ->
          match k with
          | Parse_str | Parse_slice | Parse_value | To_value | Serialize ->
              q
          | Index_key | Index_position | Get_key | Contains_key -> not q
          | Json_macro | Accessor | Value_variant -> true)
        all_entries );
    ( "61 parse+index cases, 20 json+serialize cases",
      List.length
        (List.filter
           (fun c ->
             List.exists
               (fun (k, _, _) ->
                 k = Parse_str || k = Parse_slice || k = Parse_value)
               c.lj_entries
             && List.exists (fun (k, _, _) -> k = Index_key) c.lj_entries)
           live_json_cases)
      = 61
      && cases_with [ Json_macro; Serialize ] = 20 );
    ( "detail shapes bounded per kind",
      List.for_all
        (fun (k, _, d) ->
          match k with
          | Index_key | Get_key | Contains_key ->
              d <> "" && String.length d <= 29
              && String.for_all (fun ch -> ch >= ' ' && ch <= '~') d
          | Json_macro ->
              has_prefix "object:" d || has_prefix "dynamic:" d
              || d = "string" || d = "bool" || d = "array"
              || d = "number" || d = "null"
          | Accessor ->
              List.mem d
                [
                  "as_str";
                  "as_array";
                  "as_object_mut";
                  "as_object";
                  "as_u64";
                  "as_i64";
                  "is_object";
                  "is_array";
                  "is_string";
                  "is_null";
                ]
          | Value_variant -> d = "String" || d = "Null"
          | Parse_str | Parse_slice | Parse_value | To_value | Serialize
          | Index_position ->
              d <> "")
        all_entries );
  ]
