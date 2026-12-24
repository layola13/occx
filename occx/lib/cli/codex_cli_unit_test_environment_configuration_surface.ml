(* Cli completeness deepening round 17: unit-test
   environment + configuration surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; the
   447 unit cases (cli/src 357 + exec/src 76 +
   arg0/src 14, 49 files) were pinned by assertion
   arms, outcome ontology, failure channels,
   filesystem fixture, process lifecycle and JSON
   surface, and the 424 live cases by environment
   (round 15) and configuration (round 16), but
   not by the environment and configuration the
   unit cases themselves read, hand a child, seed
   or demand.  This module transcribes that
   surface 1:1 per case, in body order
   (string/comment/raw-string aware; the
   extracted (file, name) set equals the assertion
   registry exactly, 447 cases, no duplicates):
   242 entries in 77 cases (cli 204 in 58, exec
   33 in 15, arg0 5 in 4; max 20 in attributes_
   paths_inherited_through_managed_profiles_to_
   their_config_layer); the other 370 cases take
   environment and configuration wholly through
   helpers/fixtures.  The bool is "var_os rather
   than var" for Env_read, always true (std::
   qualified) for Env_probe, "literal key" for
   command env set/remove, "long --config form"
   for overrides, "quoted-string value" for
   expected overrides, "enable rather than
   disable" for feature toggles, always true for
   a literal profile name, "array-of-tables" for
   TOML sections, "quoted key" for TOML keys,
   "write context" for config paths, "turbofish
   target" for TOML parses, and false for
   Env_clear / Builder_config.  Keys, sections
   and env names are transcribed verbatim; values
   never are, only their form, so no fixture
   credential wording enters.

   - Environment reads are the re-exec child gate,
     not ambient probing: Env_read 5 in 5 cases,
     every one var_os -- dynamic:CHILD 3 (the
     daemon-update and two exec human-output cases
     re-exec themselves under a CHILD env flag)
     and SystemRoot 2 (windows batch-alias /
     dev-drive).  Env_probe 13 in 10, always
     std::env::-qualified: current_exe 5 (the
     re-exec target), split_paths 3 (arg0 PATH
     handling), current_dir 2, join_paths 2,
     consts::OS 1.  Zero census in the 447
     bodies: set_var, remove_var, vars, vars_os,
     env!, option_env!, .envs(, temp_env,
     with_var(s), env::home_dir -- no unit case
     mutates its own process environment.
   - Command environment is one case plus the
     re-exec pair: Command_env_set 8 in 3
     (dynamic:CHILD:literal 3, CODEX_HOME:path 2,
     TMPDIR:path and PATH:path 1, dynamic:key:
     ident 1 in the credential-removal loop),
     Command_env_remove 1 (dynamic:key, same
     loop) and the sole Env_clear 1, all in
     package_update_runs_outside_the_project
     apart from the two exec CHILD sets.  3 cases
     both read CHILD and set it on the child.
   - Override_arg 9 in 5 (model:bare 3,
     features.unified_exec:bool 2, model_
     reasoning_effort:bare 2, features.retired_
     toggle:bool and future:bool 1; only 2
     long-form, 1 inline --config= and 4 inline
     -ckey=value).  Excluded and counted: 3 -c
     literals whose next literal is not key=value
     (2 forwarded program payloads, 1 bash -c)
     and the "-c model=" snapshot help text.
     Expected_override 35 in 15 is the demanded
     side of the same surface -- standalone
     key=value literals in raw_overrides /
     generated-override expectations:
     features.unified_exec:bool 8, approvals_
     reviewer / approval_policy / sandbox_mode
     string 5 each (the approve-for-me quintet),
     model:bare and model_reasoning_effort:bare
     3, 1 dynamic agents.enabled template;
     forms string 15, bool 13, bare 6, dynamic 1.
     3 cases both pass and expect an override.
   - Feature_toggle_arg 5 in 5 (enable 2,
     disable 3; unified_exec and does_not_exist
     toggled both ways, 1 compound multi_agent_
     v2.subagent_usage_hint_text enable -- the
     strict-config rejection surface) and
     Profile_arg 8 in 5 (work 6, nested/work and
     uninstall 1: the profile-v2 plain-name and
     sandbox separator probes).  2 cases both
     override and toggle.
   - Toml_section 29 in 17 and Toml_key 73 in 21
     from TOML-shaped literals (a section header,
     at least two key=value lines, or the single
     key of a toml::from_str argument):
     [application.network] and [application.
     network.domains] 5 each, [permissions.
     diagnostic] and [windows] 3; required:bool
     8, command:string and extends:string 5,
     enabled / environment_id / default_
     permissions 4, env_vars:array 3 (the remote
     stdio env-var declarations, names inside the
     value not copied); 15 quoted keys (".",
     ".git", domain keys), forms string 51, bool
     12, dynamic 5, array 5, no array-of-tables
     section.  Excluded and counted: 5 TOML-
     shaped literals that are not configuration
     ([SECRETS_PATH] / [OS_ERROR] snapshot
     placeholders x2 each, the [possible values:
     ...] help line); single-key literals outside
     a parse argument (the malformed model = [
     seed, log-field and message key=value text)
     are not TOML entries.  13 cases seed both
     section and key.
   - Config_path 20 in 17: config.toml 12,
     requirements.toml 7, work.config.toml 1
     (the named-profile file); 7 in write context
     (fs::write in the same statement), the rest
     bound to a path variable, read back or
     asserted in a message.  No managed_config
     .toml literal occurs.  11 cases both name a
     config path and seed TOML keys.
   - Toml_parse 13 in 12, all cli: McpServer
     Config 8 (the doctor MCP-server fixtures),
     ConfigRequirementsToml 2 (both turbofish,
     the cloud-managed profile), toml::Table,
     toml::Value and 1 inferred; 9 cases both
     parse and seed keys.  Builder_config 22 in
     22 (ConfigBuilder::default() chained into
     codex_home 20, loader_overrides 2 -- the
     exec thread-params cases); zero census
     with_config / with_root_config.  10 cases
     both build config and name a config path.

   Goldens cross-check the row set against the
   assertion registry (exact set equality), pin
   every aggregate and per-area split, the
   re-exec / override / seed overlaps and detail
   shapes.  Nothing here reads an environment
   variable or a config file; correctness replay
   of the 447 stays with the differential loop.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (environment/configuration-surface
   data is upstream semantics copied 1:1; values
   deliberately not copied, only keys, sections,
   env names and value forms). *)

type environment_configuration_kind =
  | Env_read
  | Env_probe
  | Command_env_set
  | Command_env_remove
  | Env_clear
  | Override_arg
  | Expected_override
  | Feature_toggle_arg
  | Profile_arg
  | Toml_section
  | Toml_key
  | Config_path
  | Toml_parse
  | Builder_config

type unit_environment_configuration_case = {
  uec_file : string;
  uec_name : string;
  uec_entries :
    (environment_configuration_kind * bool * string) list;
      (* kind, var_os / std-qualified / literal-key /
         long-form / quoted-string / enable /
         literal-profile / array-of-tables /
         quoted-key / write-context / turbofish
         flag, detail (env name / probe / key:form /
         feature / profile / section / path / parse
         target / builder method), in body order *)
}

let uec file name entries =
  { uec_file = file; uec_name = name; uec_entries = entries }

let unit_environment_configuration_cases =
  [

    (* cli/src/config_override_args_tests.rs *)
    uec "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" [];
    uec "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments"
      [(Override_arg, true, "features.unified_exec:bool"); (Feature_toggle_arg, false, "unified_exec"); (Override_arg, false, "model:bare"); (Override_arg, false, "features.unified_exec:bool"); (Expected_override, false, "features.unified_exec:bool"); (Expected_override, false, "model:bare"); (Expected_override, false, "features.unified_exec:bool"); (Expected_override, false, "features.unified_exec:bool"); (Expected_override, false, "model:bare"); (Expected_override, false, "features.unified_exec:bool"); (Expected_override, false, "features.unified_exec:bool"); (Expected_override, false, "features.unified_exec:bool")];
    uec "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting"
      [(Feature_toggle_arg, false, "unified_exec"); (Override_arg, false, "model:bare"); (Expected_override, false, "model:bare"); (Expected_override, false, "features.unified_exec:bool")];
    uec "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup"
      [(Builder_config, false, "codex_home")];
    uec "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket"
      [(Override_arg, false, "features.retired_toggle:bool")];
    uec "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" [];

    (* cli/src/daemon_install_tests.rs *)
    uec "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" [];

    (* cli/src/daemon_update_tests.rs *)
    uec "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project"
      [(Env_read, true, "dynamic:CHILD"); (Env_probe, true, "current_exe"); (Env_clear, false, "env_clear"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, true, "TMPDIR:path"); (Command_env_set, true, "PATH:path"); (Command_env_set, false, "dynamic:CHILD:literal"); (Command_env_set, true, "CODEX_HOME:path"); (Command_env_set, false, "dynamic:key:ident"); (Command_env_remove, false, "dynamic:key"); (Config_path, true, "config.toml")];
    uec "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" [];

    (* cli/src/debug_sandbox.rs *)
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" [];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides"
      [(Config_path, false, "work.config.toml")];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" [];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" [];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" [];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile"
      [(Toml_parse, true, "ConfigRequirementsToml")];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" [];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" [];
    uec "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" [];

    (* cli/src/doctor.rs *)
    uec "cli/src/doctor.rs" "overall_status_prefers_fail" [];
    uec "cli/src/doctor.rs" "websocket_probe_human_output" [];
    uec "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" [];
    uec "cli/src/doctor.rs" "run_sync_check_notifies_progress" [];
    uec "cli/src/doctor.rs" "run_async_check_notifies_progress" [];
    uec "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" [];
    uec "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" [];
    uec "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" [];
    uec "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers"
      [(Toml_parse, false, "McpServerConfig"); (Toml_key, false, "url:string"); (Toml_key, false, "enabled:bool"); (Toml_key, false, "required:bool"); (Toml_key, false, "bearer_token_env_var:string")];
    uec "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability"
      [(Toml_parse, false, "McpServerConfig"); (Toml_key, false, "url:string")];
    uec "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url"
      [(Toml_parse, false, "inferred"); (Toml_key, false, "url:string"); (Toml_key, false, "bearer_token_env_var:string"); (Toml_key, false, "required:bool")];
    uec "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var"
      [(Env_probe, true, "current_exe"); (Toml_parse, false, "McpServerConfig"); (Toml_key, false, "command:dynamic"); (Toml_key, false, "required:bool"); (Toml_key, false, "env_vars:array")];
    uec "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host"
      [(Toml_parse, false, "McpServerConfig"); (Toml_key, false, "command:string"); (Toml_key, false, "environment_id:string"); (Toml_key, false, "cwd:string"); (Toml_key, false, "required:bool"); (Toml_key, false, "env_vars:array")];
    uec "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" [];
    uec "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" [];
    uec "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" [];
    uec "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" [];
    uec "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" [];
    uec "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" [];
    uec "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" [];
    uec "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" [];
    uec "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" [];
    uec "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" [];
    uec "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" [];
    uec "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" [];
    uec "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" [];
    uec "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" [];
    uec "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" [];
    uec "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" [];
    uec "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" [];
    uec "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command"
      [(Toml_parse, false, "McpServerConfig"); (Toml_key, false, "command:string"); (Toml_key, false, "required:bool")];
    uec "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio"
      [(Toml_parse, false, "McpServerConfig"); (Toml_key, false, "command:string"); (Toml_key, false, "environment_id:string"); (Toml_key, false, "cwd:dynamic"); (Toml_key, false, "required:bool"); (Toml_key, false, "env_vars:array")];
    uec "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd"
      [(Toml_parse, false, "McpServerConfig"); (Toml_key, false, "command:string"); (Toml_key, false, "environment_id:string"); (Toml_key, false, "required:bool"); (Toml_parse, false, "McpServerConfig"); (Toml_key, false, "command:string"); (Toml_key, false, "environment_id:string"); (Toml_key, false, "cwd:string"); (Toml_key, false, "required:bool")];
    uec "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" [];
    uec "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" [];
    uec "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" [];
    uec "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" [];
    uec "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" [];
    uec "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" [];
    uec "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" [];
    uec "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" [];
    uec "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" [];
    uec "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" [];
    uec "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" [];
    uec "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" [];

    (* cli/src/exec_args_tests.rs *)
    uec "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" [];

    (* cli/src/exec_server_args_tests.rs *)
    uec "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" [];

    (* cli/src/login.rs *)
    uec "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" [];
    uec "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login"
      [(Config_path, false, "requirements.toml"); (Toml_section, false, "[config_server]"); (Toml_key, false, "base_url:string"); (Toml_section, false, "[config_server.oauth]"); (Toml_key, false, "authorization_url:string"); (Toml_key, false, "token_url:string"); (Toml_key, false, "client_id:string"); (Builder_config, false, "codex_home")];
    uec "cli/src/login.rs" "logout_config_server_respects_local_network_policy"
      [(Config_path, false, "requirements.toml"); (Toml_section, false, "[config_server]"); (Toml_key, false, "base_url:dynamic"); (Toml_section, false, "[application.network.domains]"); (Toml_key, true, "\"127.0.0.1\":string"); (Builder_config, false, "codex_home")];
    uec "cli/src/login.rs" "clears_existing_auth_before_login" [];
    uec "cli/src/login.rs" "formats_long_key" [];
    uec "cli/src/login.rs" "short_key_returns_stars" [];

    (* cli/src/login_status_tests.rs *)
    uec "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" [];
    uec "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" [];
    uec "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" [];

    (* cli/src/login_storage_tests.rs *)
    uec "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" [];
    uec "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" [];

    (* cli/src/main.rs *)
    uec "cli/src/main.rs" "interactive_tui_future_stays_bounded" [];
    uec "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries"
      [(Env_probe, true, "current_dir"); (Env_probe, true, "join_paths"); (Env_probe, true, "join_paths")];
    uec "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy"
      [(Builder_config, false, "codex_home")];
    uec "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" [];
    uec "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements"
      [(Config_path, false, "requirements.toml"); (Toml_section, false, "[application.network]"); (Toml_key, false, "enabled:bool"); (Toml_section, false, "[application.network.domains]"); (Toml_key, true, "\"bedrock-mantle.us-gov-west-1.api.aws\":string"); (Toml_key, true, "\"chatgpt.com\":string"); (Toml_key, true, "\"releases.openai.com\":string"); (Builder_config, false, "codex_home")];
    uec "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" [];
    uec "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands"
      [(Profile_arg, true, "work")];
    uec "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands"
      [(Profile_arg, true, "work"); (Profile_arg, true, "work"); (Profile_arg, true, "work"); (Profile_arg, true, "work")];
    uec "cli/src/main.rs" "import_remains_an_interactive_prompt" [];
    uec "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time"
      [(Profile_arg, true, "nested/work")];
    uec "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" [];
    uec "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" [];
    uec "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" [];
    uec "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" [];
    uec "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" [];
    uec "cli/src/main.rs" "approve_for_me_configures_interactive_mode"
      [(Expected_override, true, "approvals_reviewer:string"); (Expected_override, true, "approval_policy:string"); (Expected_override, true, "sandbox_mode:string")];
    uec "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" [];
    uec "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec"
      [(Expected_override, true, "approvals_reviewer:string"); (Expected_override, true, "approval_policy:string"); (Expected_override, true, "sandbox_mode:string")];
    uec "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me"
      [(Expected_override, true, "approvals_reviewer:string"); (Expected_override, true, "approval_policy:string"); (Expected_override, true, "sandbox_mode:string")];
    uec "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox"
      [(Expected_override, true, "approvals_reviewer:string"); (Expected_override, true, "approval_policy:string"); (Expected_override, true, "sandbox_mode:string")];
    uec "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me"
      [(Expected_override, true, "approvals_reviewer:string"); (Expected_override, true, "approval_policy:string"); (Expected_override, true, "sandbox_mode:string")];
    uec "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" [];
    uec "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" [];
    uec "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" [];
    uec "cli/src/main.rs" "debug_models_parses_bundled_flag" [];
    uec "cli/src/main.rs" "responses_subcommand_is_not_registered" [];
    uec "cli/src/main.rs" "queue_help_lists_supported_options" [];
    uec "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" [];
    uec "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" [];
    uec "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" [];
    uec "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" [];
    uec "cli/src/main.rs" "plugin_add_parses_under_plugin" [];
    uec "cli/src/main.rs" "plugin_list_parses_under_plugin" [];
    uec "cli/src/main.rs" "plugin_remove_parses_under_plugin" [];
    uec "cli/src/main.rs" "update_parses_as_update_subcommand" [];
    uec "cli/src/main.rs" "archive_merges_scoped_tui_flags" [];
    uec "cli/src/main.rs" "delete_force_requires_uuid" [];
    uec "cli/src/main.rs" "sandbox_runs_launcher_executable" [];
    uec "cli/src/main.rs" "sandbox_uninstall_respects_command_separator"
      [(Profile_arg, true, "uninstall")];
    uec "cli/src/main.rs" "sandbox_parses_permission_profile" [];
    uec "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" [];
    uec "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" [];
    uec "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" [];
    uec "cli/src/main.rs" "sandbox_parses_config_profile"
      [(Profile_arg, true, "work")];
    uec "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" [];
    uec "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" [];
    uec "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" [];
    uec "cli/src/main.rs" "format_exit_messages_skips_zero_usage" [];
    uec "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" [];
    uec "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" [];
    uec "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" [];
    uec "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" [];
    uec "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" [];
    uec "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" [];
    uec "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" [];
    uec "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" [];
    uec "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" [];
    uec "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" [];
    uec "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" [];
    uec "cli/src/main.rs" "resume_picker_logic_none_and_not_last" [];
    uec "cli/src/main.rs" "resume_picker_logic_last" [];
    uec "cli/src/main.rs" "resume_last_accepts_prompt_positional" [];
    uec "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" [];
    uec "cli/src/main.rs" "resume_picker_logic_with_session_id" [];
    uec "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" [];
    uec "cli/src/main.rs" "resume_all_flag_sets_show_all" [];
    uec "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" [];
    uec "cli/src/main.rs" "resume_merges_option_flags" [];
    uec "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" [];
    uec "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" [];
    uec "cli/src/main.rs" "fork_picker_logic_none_and_not_last" [];
    uec "cli/src/main.rs" "fork_picker_logic_last" [];
    uec "cli/src/main.rs" "fork_last_accepts_prompt_positional" [];
    uec "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" [];
    uec "cli/src/main.rs" "fork_picker_logic_with_session_id" [];
    uec "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" [];
    uec "cli/src/main.rs" "fork_all_flag_sets_show_all" [];
    uec "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" [];
    uec "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" [];
    uec "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" [];
    uec "cli/src/main.rs" "strict_config_parses_for_supported_commands" [];
    uec "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" [];
    uec "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" [];
    uec "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" [];
    uec "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" [];
    uec "cli/src/main.rs" "app_server_subcommands_reject_strict_config" [];
    uec "cli/src/main.rs" "reject_remote_flag_for_remote_control" [];
    uec "cli/src/main.rs" "remote_control_pair_parses" [];
    uec "cli/src/main.rs" "remote_flag_parses_for_interactive_root" [];
    uec "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" [];
    uec "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" [];
    uec "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" [];
    uec "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" [];
    uec "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" [];
    uec "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" [];
    uec "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" [];
    uec "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" [];
    uec "cli/src/main.rs" "app_server_listen_websocket_url_parses" [];
    uec "cli/src/main.rs" "app_server_listen_stdio_url_parses" [];
    uec "cli/src/main.rs" "app_server_stdio_flag_parses" [];
    uec "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" [];
    uec "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" [];
    uec "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" [];
    uec "cli/src/main.rs" "app_server_listen_off_parses" [];
    uec "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" [];
    uec "cli/src/main.rs" "app_server_proxy_subcommand_parses" [];
    uec "cli/src/main.rs" "app_server_daemon_subcommands_parse" [];
    uec "cli/src/main.rs" "app_server_proxy_sock_path_parses" [];
    uec "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" [];
    uec "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" [];
    uec "cli/src/main.rs" "app_server_capability_token_flags_parse" [];
    uec "cli/src/main.rs" "app_server_signed_bearer_flags_parse" [];
    uec "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" [];
    uec "cli/src/main.rs" "features_enable_parses_feature_name" [];
    uec "cli/src/main.rs" "features_disable_parses_feature_name" [];
    uec "cli/src/main.rs" "feature_toggles_known_features_generate_overrides"
      [(Expected_override, false, "features.web_search_request:bool"); (Expected_override, false, "features.unified_exec:bool")];
    uec "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag"
      [(Expected_override, false, "features.use_linux_sandbox_bwrap:bool")];
    uec "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag"
      [(Expected_override, false, "features.image_detail_original:bool")];
    uec "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag"
      [(Expected_override, false, "features.enable_fanout:bool")];
    uec "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag"
      [(Expected_override, false, "features.item_ids:bool")];
    uec "cli/src/main.rs" "feature_toggles_unknown_feature_errors" [];
    uec "cli/src/main.rs" "strict_config_with_unknown_enable_errors"
      [(Feature_toggle_arg, true, "does_not_exist")];
    uec "cli/src/main.rs" "strict_config_with_unknown_disable_errors"
      [(Feature_toggle_arg, false, "does_not_exist")];
    uec "cli/src/main.rs" "strict_config_with_compound_enable_errors"
      [(Feature_toggle_arg, true, "multi_agent_v2.subagent_usage_hint_text")];

    (* cli/src/marketplace_cmd.rs *)
    uec "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" [];
    uec "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" [];
    uec "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" [];

    (* cli/src/mcp_cmd_tests.rs *)
    uec "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" [];
    uec "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" [];
    uec "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config"
      [(Config_path, false, "config.toml"); (Toml_parse, false, "toml::Table")];
    uec "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect"
      [(Toml_section, false, "[application.network]"); (Toml_parse, false, "toml::Value"); (Config_path, false, "config.toml")];
    uec "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled"
      [(Toml_section, false, "[application.network]"); (Toml_key, false, "enabled:bool")];
    uec "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server"
      [(Toml_section, false, "[application.network]"); (Toml_section, false, "[mcp_servers.policy-probe.identity]"); (Toml_key, false, "url:dynamic"); (Toml_section, false, "[mcp_servers.policy-probe]"); (Toml_key, false, "url:dynamic")];
    uec "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect"
      [(Toml_section, false, "[application.network.domains]")];
    uec "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect"
      [(Toml_section, false, "[application.network.domains]")];
    uec "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy"
      [(Toml_section, false, "[application.network.domains]"); (Config_path, false, "requirements.toml")];

    (* cli/src/mcp_login_tests.rs *)
    uec "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" [];
    uec "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" [];

    (* cli/src/plugin_cmd_tests.rs *)
    uec "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" [];
    uec "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" [];

    (* cli/src/remote_control_cmd.rs *)
    uec "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" [];
    uec "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" [];
    uec "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" [];
    uec "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" [];
    uec "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" [];
    uec "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" [];
    uec "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" [];
    uec "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" [];
    uec "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" [];
    uec "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" [];
    uec "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" [];

    (* cli/src/sandbox_setup.rs *)
    uec "cli/src/sandbox_setup.rs" "parses_managed_user_identity" [];
    uec "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" [];
    uec "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" [];
    uec "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" [];
    uec "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" [];

    (* cli/src/wsl_paths.rs *)
    uec "cli/src/wsl_paths.rs" "win_to_wsl_basic" [];
    uec "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" [];

    (* cli/src/bin/logs_client.rs *)
    uec "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" [];
    uec "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" [];
    uec "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" [];
    uec "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config"
      [(Config_path, true, "config.toml")];
    uec "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" [];

    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    uec "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend"
      [(Config_path, true, "config.toml"); (Toml_key, false, "cli_auth_credentials_store:string"); (Toml_key, false, "chatgpt_base_url:string"); (Config_path, false, "requirements.toml"); (Toml_section, false, "[application.network]"); (Toml_key, false, "enabled:bool"); (Toml_parse, true, "ConfigRequirementsToml")];
    uec "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" [];

    (* cli/src/debug_sandbox/pid_tracker.rs *)
    uec "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" [];
    uec "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" [];
    uec "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" [];
    uec "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" [];

    (* cli/src/desktop_app/mac.rs *)
    uec "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" [];
    uec "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" [];
    uec "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" [];
    uec "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" [];
    uec "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" [];
    uec "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" [];
    uec "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" [];
    uec "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" [];

    (* cli/src/desktop_app/windows.rs *)
    uec "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" [];
    uec "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" [];
    uec "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" [];
    uec "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" [];
    uec "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" [];

    (* cli/src/doctor/auth_tests.rs *)
    uec "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials"
      [(Builder_config, false, "codex_home")];

    (* cli/src/doctor/background.rs *)
    uec "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" [];
    uec "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" [];
    uec "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" [];
    uec "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" [];
    uec "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" [];

    (* cli/src/doctor/desktop_tests.rs *)
    uec "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" [];
    uec "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" [];
    uec "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" [];
    uec "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" [];

    (* cli/src/doctor/disk_tests.rs *)
    uec "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" [];
    uec "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" [];
    uec "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" [];
    uec "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity"
      [(Env_probe, true, "current_dir")];

    (* cli/src/doctor/filesystem_paths_tests.rs *)
    uec "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" [];
    uec "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer"
      [(Config_path, false, "config.toml"); (Toml_key, false, "default_permissions:string"); (Toml_section, false, "[permissions.diagnostic]"); (Toml_key, false, "extends:string"); (Toml_section, false, "[permissions.diagnostic.filesystem.{}]"); (Toml_key, true, "\".\":string"); (Toml_section, false, "[permissions.base]"); (Toml_key, false, "extends:string"); (Toml_section, false, "[permissions.base.filesystem.{}]"); (Toml_key, true, "\".\":string"); (Toml_key, true, "\".git\":string"); (Toml_key, true, "\"subtree/**\":string"); (Toml_key, true, "\"overridden\":string"); (Config_path, false, "requirements.toml"); (Toml_section, false, "[permissions.middle]"); (Toml_key, false, "extends:string"); (Toml_section, false, "[permissions.middle.filesystem.{}]"); (Toml_key, true, "\".git/**\":string"); (Toml_key, true, "\"overridden\":string"); (Builder_config, false, "codex_home")];
    uec "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit"
      [(Env_probe, true, "current_exe")];
    uec "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" [];
    uec "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer"
      [(Config_path, false, "config.toml"); (Toml_key, false, "default_permissions:string"); (Toml_section, false, "[permissions.diagnostic]"); (Toml_key, false, "extends:string"); (Toml_section, false, "[permissions.diagnostic.filesystem]"); (Toml_key, true, "\"~/doctor-provenance/**\":string"); (Builder_config, false, "codex_home")];
    uec "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant"
      [(Config_path, true, "config.toml"); (Toml_key, false, "default_permissions:string"); (Toml_section, false, "[permissions.diagnostic]"); (Toml_key, false, "extends:string"); (Toml_section, false, "[permissions.diagnostic.filesystem.{}]"); (Toml_key, true, "\".\":string"); (Builder_config, false, "codex_home")];

    (* cli/src/doctor/git.rs *)
    uec "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" [];
    uec "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" [];

    (* cli/src/doctor/network_tests.rs *)
    uec "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" [];

    (* cli/src/doctor/output.rs *)
    uec "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" [];
    uec "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" [];
    uec "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" [];
    uec "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" [];
    uec "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" [];
    uec "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" [];
    uec "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" [];
    uec "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" [];
    uec "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" [];
    uec "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" [];
    uec "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" [];
    uec "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" [];
    uec "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" [];
    uec "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" [];
    uec "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" [];
    uec "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" [];
    uec "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" [];
    uec "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" [];
    uec "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" [];
    uec "cli/src/doctor/output.rs" "render_human_report_can_emit_color" [];
    uec "cli/src/doctor/output.rs" "copyable_items_use_check_status" [];

    (* cli/src/doctor/progress.rs *)
    uec "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" [];
    uec "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" [];
    uec "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" [];
    uec "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" [];

    (* cli/src/doctor/sandbox_tests.rs *)
    uec "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper"
      [(Builder_config, false, "codex_home")];
    uec "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[windows]"); (Toml_key, false, "sandbox:string"); (Builder_config, false, "codex_home")];
    uec "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[windows]"); (Toml_key, false, "sandbox:string"); (Builder_config, false, "codex_home")];
    uec "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports"
      [(Config_path, true, "config.toml"); (Toml_section, false, "[windows]"); (Toml_key, false, "sandbox:string"); (Builder_config, false, "codex_home")];

    (* cli/src/doctor/security_tests.rs *)
    uec "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" [];
    uec "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" [];
    uec "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" [];
    uec "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" [];
    uec "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" [];
    uec "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" [];

    (* cli/src/doctor/system.rs *)
    uec "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" [];
    uec "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" [];

    (* cli/src/doctor/thread_inventory.rs *)
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" [];
    uec "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" [];
    uec "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" [];
    uec "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" [];

    (* cli/src/doctor/title.rs *)
    uec "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" [];
    uec "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" [];
    uec "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" [];
    uec "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" [];
    uec "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" [];
    uec "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" [];
    uec "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" [];
    uec "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" [];

    (* cli/src/doctor/updates.rs *)
    uec "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" [];
    uec "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" [];
    uec "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" [];
    uec "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" [];
    uec "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" [];
    uec "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" [];

    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    uec "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive"
      [(Env_read, true, "SystemRoot")];

    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    uec "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" [];
    uec "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" [];
    uec "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" [];

    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    uec "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" [];
    uec "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" [];
    uec "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" [];
    uec "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" [];
    uec "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" [];

    (* exec/src/cli_tests.rs *)
    uec "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" [];
    uec "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides"
      [(Expected_override, false, "model_reasoning_effort:bare")];
    uec "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" [];
    uec "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" [];
    uec "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" [];
    uec "exec/src/cli_tests.rs" "parses_config_isolation_flags" [];
    uec "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" [];
    uec "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" [];
    uec "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" [];
    uec "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" [];
    uec "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" [];
    uec "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" [];
    uec "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts"
      [(Expected_override, false, "agents.enabled:dynamic")];
    uec "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" [];

    (* exec/src/event_processor_with_human_output_tests.rs *)
    uec "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls"
      [(Env_read, true, "dynamic:CHILD"); (Env_probe, true, "current_exe"); (Command_env_set, false, "dynamic:CHILD:literal")];
    uec "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes"
      [(Env_read, true, "dynamic:CHILD"); (Env_probe, true, "current_exe"); (Command_env_set, false, "dynamic:CHILD:literal")];
    uec "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots"
      [(Builder_config, false, "codex_home")];
    uec "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" [];
    uec "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" [];

    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    uec "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" [];
    uec "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" [];
    uec "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" [];
    uec "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" [];

    (* exec/src/lib_tests.rs *)
    uec "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" [];
    uec "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" [];
    uec "exec/src/lib_tests.rs" "builds_uncommitted_review_request" [];
    uec "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" [];
    uec "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" [];
    uec "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" [];
    uec "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" [];
    uec "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" [];
    uec "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" [];
    uec "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" [];
    uec "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" [];
    uec "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" [];
    uec "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" [];
    uec "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" [];
    uec "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" [];
    uec "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" [];
    uec "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" [];
    uec "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" [];
    uec "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup"
      [(Builder_config, false, "codex_home")];
    uec "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" [];
    uec "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" [];
    uec "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" [];
    uec "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only"
      [(Builder_config, false, "loader_overrides")];
    uec "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled"
      [(Builder_config, false, "codex_home")];
    uec "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides"
      [(Builder_config, false, "codex_home")];
    uec "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks"
      [(Config_path, false, "config.toml"); (Toml_key, false, "default_permissions:string"); (Toml_key, false, "approval_policy:string"); (Toml_key, false, "approvals_reviewer:string"); (Toml_section, false, "[permissions.dev.filesystem]"); (Toml_key, true, "\":root\":string"); (Toml_key, true, "\":workspace_roots\":string"); (Config_path, false, "requirements.toml"); (Toml_key, false, "allowed_approval_policies:array"); (Toml_key, false, "allowed_sandbox_modes:array"); (Builder_config, false, "codex_home")];
    uec "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence"
      [(Builder_config, false, "codex_home")];
    uec "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass"
      [(Builder_config, false, "codex_home")];
    uec "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" [];
    uec "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile"
      [(Builder_config, false, "loader_overrides")];
    uec "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" [];
    uec "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" [];
    uec "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" [];

    (* exec/src/main_tests.rs *)
    uec "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag"
      [(Override_arg, false, "model_reasoning_effort:bare"); (Override_arg, true, "model_reasoning_effort:bare"); (Expected_override, false, "model_reasoning_effort:bare"); (Expected_override, false, "model_reasoning_effort:bare")];
    uec "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides"
      [(Override_arg, false, "future:bool"); (Override_arg, false, "model:bare")];

    (* exec/src/remote_tests.rs *)
    uec "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" [];

    (* arg0/src/janitor_tests.rs *)
    uec "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" [];
    uec "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" [];
    uec "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" [];

    (* arg0/src/lib.rs *)
    uec "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths"
      [(Env_read, true, "SystemRoot")];
    uec "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" [];
    uec "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" [];
    uec "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir"
      [(Env_probe, true, "split_paths")];
    uec "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" [];
    uec "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure"
      [(Env_probe, true, "split_paths"); (Env_probe, true, "split_paths")];
    uec "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" [];
    uec "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients"
      [(Env_probe, true, "consts::OS")];
    uec "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" [];
    uec "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" [];
    uec "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" [];
  ]

let unit_environment_configuration_case_count =
  List.length unit_environment_configuration_cases

let key file name = file ^ "\000" ^ name

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.uec_file c.uec_name)
       unit_environment_configuration_cases)

let all_entries =
  List.concat_map (fun c -> c.uec_entries)
    unit_environment_configuration_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.uec_entries)
       unit_environment_configuration_cases)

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
               c.uec_entries)
           kinds)
       unit_environment_configuration_cases)

let area_of file =
  match String.split_on_char '/' file with
  | area :: _ -> area
  | [] -> ""

let area_entries area =
  List.fold_left
    (fun acc c ->
      acc
      + if area_of c.uec_file = area then
          List.length c.uec_entries
        else 0)
    0 unit_environment_configuration_cases

let area_cases area =
  List.length
    (List.filter
       (fun c ->
         area_of c.uec_file = area && c.uec_entries <> [])
       unit_environment_configuration_cases)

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

let unit_environment_configuration_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           key
             c.Codex_cli_unit_assertion_surface.ua_file
             c.Codex_cli_unit_assertion_surface.ua_name)
         Codex_cli_unit_assertion_registry
         .all_assertion_cases)
  in
  [
    ( "447 unit environment/configuration rows, set equals \
       assertion registry",
      unit_environment_configuration_case_count = 447
      && row_keys = registry_keys );
    ( "242 entries in 77 cases, 370 without",
      List.length all_entries = 242
      && List.length
           (List.filter
              (fun c -> c.uec_entries <> [])
              unit_environment_configuration_cases)
         = 77
      && List.length
           (List.filter
              (fun c -> c.uec_entries = [])
              unit_environment_configuration_cases)
         = 370 );
    ( "204 cli, 33 exec, 5 arg0 entries",
      area_entries "cli" = 204 && area_entries "exec" = 33
      && area_entries "arg0" = 5 );
    ( "58 cli, 15 exec, 4 arg0 cases with entries",
      area_cases "cli" = 58 && area_cases "exec" = 15
      && area_cases "arg0" = 4 );
    ( "max 20 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.uec_entries))
        0 unit_environment_configuration_cases
      = 20 );
    ( "5 env reads in 5 cases, all var_os, CHILD x3",
      kind_count Env_read = 5 && kind_cases Env_read = 5
      && flagged_count Env_read = 5
      && detail_count Env_read "dynamic:CHILD" = 3
      && detail_count Env_read "SystemRoot" = 2 );
    ( "13 env probes in 10 cases, current_exe x5",
      kind_count Env_probe = 13 && kind_cases Env_probe = 10
      && flagged_count Env_probe = 13
      && detail_count Env_probe "current_exe" = 5
      && detail_count Env_probe "split_paths" = 3
      && detail_count Env_probe "consts::OS" = 1 );
    ( "8 command env sets in 3 cases, 4 literal-key",
      kind_count Command_env_set = 8
      && kind_cases Command_env_set = 3
      && flagged_count Command_env_set = 4
      && detail_count Command_env_set
           "dynamic:CHILD:literal"
         = 3
      && detail_count Command_env_set "CODEX_HOME:path" = 2 );
    ( "1 command env remove and 1 env clear, same case",
      kind_count Command_env_remove = 1
      && kind_cases Command_env_remove = 1
      && detail_count Command_env_remove "dynamic:key" = 1
      && kind_count Env_clear = 1
      && cases_with [ Command_env_remove; Env_clear ] = 1 );
    ( "9 override args in 5 cases, 2 long-form",
      kind_count Override_arg = 9
      && kind_cases Override_arg = 5
      && flagged_count Override_arg = 2
      && detail_count Override_arg "model:bare" = 3
      && detail_count Override_arg
           "features.unified_exec:bool"
         = 2
      && form_count Override_arg "bare" = 5
      && form_count Override_arg "bool" = 4 );
    ( "35 expected overrides in 15 cases, 15 quoted-string",
      kind_count Expected_override = 35
      && kind_cases Expected_override = 15
      && flagged_count Expected_override = 15
      && detail_count Expected_override
           "features.unified_exec:bool"
         = 8
      && detail_count Expected_override
           "approvals_reviewer:string"
         = 5
      && form_count Expected_override "string" = 15
      && form_count Expected_override "bool" = 13
      && form_count Expected_override "bare" = 6
      && form_count Expected_override "dynamic" = 1 );
    ( "5 feature toggles in 5 cases, 2 enable",
      kind_count Feature_toggle_arg = 5
      && kind_cases Feature_toggle_arg = 5
      && flagged_count Feature_toggle_arg = 2
      && detail_count Feature_toggle_arg "unified_exec" = 2
      && detail_count Feature_toggle_arg "does_not_exist" = 2 );
    ( "8 profile args in 5 cases, work x6",
      kind_count Profile_arg = 8 && kind_cases Profile_arg = 5
      && flagged_count Profile_arg = 8
      && detail_count Profile_arg "work" = 6
      && detail_count Profile_arg "nested/work" = 1
      && detail_count Profile_arg "uninstall" = 1 );
    ( "29 TOML sections in 17 cases, no array-of-tables",
      kind_count Toml_section = 29
      && kind_cases Toml_section = 17
      && flagged_count Toml_section = 0
      && detail_count Toml_section "[application.network]" = 5
      && detail_count Toml_section
           "[application.network.domains]"
         = 5
      && detail_count Toml_section "[windows]" = 3 );
    ( "73 TOML keys in 21 cases, 15 quoted",
      kind_count Toml_key = 73 && kind_cases Toml_key = 21
      && flagged_count Toml_key = 15
      && detail_count Toml_key "required:bool" = 8
      && detail_count Toml_key "command:string" = 5
      && detail_count Toml_key "env_vars:array" = 3
      && form_count Toml_key "string" = 51
      && form_count Toml_key "bool" = 12
      && form_count Toml_key "dynamic" = 5
      && form_count Toml_key "array" = 5 );
    ( "20 config paths in 17 cases, 7 write-context",
      kind_count Config_path = 20
      && kind_cases Config_path = 17
      && flagged_count Config_path = 7
      && detail_count Config_path "config.toml" = 12
      && detail_count Config_path "requirements.toml" = 7
      && detail_count Config_path "work.config.toml" = 1 );
    ( "13 TOML parses in 12 cases, 2 turbofish",
      kind_count Toml_parse = 13 && kind_cases Toml_parse = 12
      && flagged_count Toml_parse = 2
      && detail_count Toml_parse "McpServerConfig" = 8
      && detail_count Toml_parse "ConfigRequirementsToml" = 2
      && detail_count Toml_parse "inferred" = 1 );
    ( "22 builder config chains in 22 cases",
      kind_count Builder_config = 22
      && kind_cases Builder_config = 22
      && flagged_count Builder_config = 0
      && detail_count Builder_config "codex_home" = 20
      && detail_count Builder_config "loader_overrides" = 2 );
    ( "cross-kind overlaps pinned",
      cases_with [ Env_read; Command_env_set ] = 3
      && cases_with [ Override_arg; Expected_override ] = 3
      && cases_with [ Override_arg; Feature_toggle_arg ] = 2
      && cases_with [ Toml_section; Toml_key ] = 13
      && cases_with [ Config_path; Toml_key ] = 11
      && cases_with [ Toml_parse; Toml_key ] = 9
      && cases_with [ Config_path; Builder_config ] = 10 );
    ( "detail shapes bounded: printable ASCII, at most 45 chars",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 45
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d)
        all_entries );
  ]
