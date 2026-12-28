(* Cli completeness deepening round 13: unit-test
   JSON structured-data surface (2026-12-24;
   upstream 52baeae).

   Remaining untranscribed cli surface was 0; the
   447 unit cases (cli/src 357 + exec/src 76 +
   arg0/src 14, 49 files) were pinned by assertion
   arms, outcome ontology, failure channels,
   filesystem fixture and (round 12) process
   lifecycle, but not by how each case builds,
   parses and navigates the structured JSON it
   asserts on -- the unit-test analogue of
   live-test round 9.  This module transcribes
   that surface 1:1 per case, in body order
   (string/comment/raw-string aware; the
   extracted (file, name) set is checked below
   against the assertion registry exactly, 447
   cases, no duplicates): 199 entries in 44
   cases (cli 151 in 37, exec 48 in 7, arg0 0;
   max 54 in redacted_json_report_structures_
   and_sanitizes_details); the other 403 cases
   assert only through helpers, snapshots or
   plain values.  The bool is the serde_json::
   qualification where the spelling carries one.
   Constructed/asserted values are not copied,
   only shape, first key and navigation key.

   - Parsing, always serde_json::-qualified
     (the 13 bare-looking from_str in the bodies
     are toml::from_str and excluded): Parse_str
     1 (turbofish serde_json::Value, the remote-
     control pairing output), Parse_slice 1
     (inferred target, the cloud-config bundle
     cache file), Parse_value 6 in 4 exec cases
     (argument is a json! literal 3 / serde_
     json::json! literal 2 / the binding value
     1 -- exec feeds typed notifications from
     constructed JSON, never from text).  The
     one http_get_json::<serde_json::Value>
     helper call is a typed HTTP probe, not a
     serde parse, and is excluded/counted here.
   - Json_macro 56 in 21 cases (cli 25/15, exec
     31/6), 18 spelled serde_json::json! and
     38 bare json!.  Detail is the constructed
     shape: object:<first key> 47 (18 distinct
     first keys; type 10, timestamp 6, id and
     version 4 each, method and raw_messages
     3 each), array 4, object:empty 2, object:
     dynamic:CANCELLATION_REASON_KEY 1 (the
     one computed key), string 1, dynamic:
     events 1, bool/number/null 0 -- unit JSON
     is almost always a whole object fixture.
   - Serialize 11 in 9 cli cases, always
     qualified: to_string 8, to_vec 3 (the
     windows-store manifest round-trips); no
     pretty/writer form occurs.  To_value 9 in
     8 cases (cli 8/7, exec 1/1) is the doctor
     redacted-report / remote-control output
     path.  9 cases both build with json! and
     serialize or to_value.
   - Navigation: Index_key 84 in 11 cases (cli
     78/9, exec 6/2), detail the literal key
     verbatim (36 distinct, longest 18, none
     empty/non-ASCII; checks 14, details 11,
     system.environment and mcp.config 6 each,
     issues 4, mcp_servers/signed_payload/
     status 3 each).  The 23 single-string
     array literals [".."] in the same bodies
     (vec![..], parse_from([..]), &[..] and
     call-argument arrays) are excluded by
     receiver context and counted here,
     reconciling the raw 107 [".."] census.
     Index_position 24 in 18 cases, every one
     "0" (cli 22/17 -- mostly issues[0] check
     rows -- exec 2/1 events[0]).  Get_key 1
     (meta, the exec _meta absence probe; the
     4 other .get( are HTTP/map/bootstrap
     receivers, excluded by receiver shape).
     No contains_key occurs.  Index receivers
     are syntactic, not typed: a minority
     navigate TOML tables (saved/user
     mcp_servers) with the same spelling,
     counted as spelled.  Only 2 cases both
     parse text and index by key; 5 index by
     key with no parse or json! in the body
     (helper-built payloads).
   - Accessor 5 in 3 cli cases, every receiver
     an index result: is_string 2, is_object
     1, as_array 1, as_str 1 (the 3 other
     as_str are String/secret receivers,
     excluded); as_bool/as_f64/as_u64/as_i64/
     as_object/as_number/is_null/is_boolean/
     is_number and .pointer never occur.
     Value_variant 1: serde_json::Value::Bool
     (the 7 toml::Value::/TomlValue:: variants
     and 1 HeaderValue:: are excluded/counted).
   - Zero census in the 447 bodies: to_string_
     pretty, to_vec_pretty, to_writer(_pretty),
     from_reader, serde_json::Map, contains_
     key, .pointer(, and every accessor above
     beyond is_string/is_object/as_array/
     as_str.

   Goldens cross-check the row set against the
   assertion registry (exact set equality), pin
   every aggregate and per-area split above and
   bound detail shapes (keys non-empty ASCII,
   qualification only where the spelling allows
   it, shapes/accessors from the closed sets),
   so the transcription cannot drift.  Nothing
   here parses JSON; correctness replay of the
   447 stays with the differential loop.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (JSON-surface data is upstream
   semantics copied 1:1).  Argument and payload
   values are deliberately not copied. *)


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

type unit_json_case = {
  uj_file : string;
  uj_name : string;
  uj_entries : (json_kind * bool * string) list;
      (* kind, serde_json::-qualified, detail (target
         type / shape / key / accessor), in body
         order *)
}

let uj file name entries =
  { uj_file = file; uj_name = name; uj_entries = entries }

let unit_json_cases =
  [
    uj "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" [];
    uj "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" [];
    uj "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" [];
    uj "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" [];
    uj "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" [];
    uj "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" [];
    uj "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" [];
    uj "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" [];
    uj "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" [];
    uj "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" [];
    uj "cli/src/doctor.rs" "overall_status_prefers_fail" [];
    uj "cli/src/doctor.rs" "websocket_probe_human_output" [];
    uj "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" [];
    uj "cli/src/doctor.rs" "run_sync_check_notifies_progress" [];
    uj "cli/src/doctor.rs" "run_async_check_notifies_progress" [];
    uj "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" [];
    uj "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" [];
    uj "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" [(Serialize, true, "to_string"); (To_value, true, "to_value"); (Index_key, false, "checks"); (Accessor, false, "is_object"); (Index_key, false, "checks"); (Index_key, false, "system.environment"); (Index_key, false, "details"); (Index_key, false, "VISUAL"); (Index_key, false, "checks"); (Index_key, false, "system.environment"); (Index_key, false, "details"); (Index_key, false, "EDITOR"); (Index_key, false, "checks"); (Index_key, false, "system.environment"); (Index_key, false, "details"); (Index_key, false, "PAGER"); (Index_key, false, "checks"); (Index_key, false, "system.environment"); (Index_key, false, "details"); (Index_key, false, "GIT_PAGER"); (Index_key, false, "checks"); (Index_key, false, "system.environment"); (Index_key, false, "details"); (Index_key, false, "GH_PAGER"); (Index_key, false, "checks"); (Index_key, false, "system.environment"); (Index_key, false, "details"); (Index_key, false, "LESS"); (Index_key, false, "checks"); (Index_key, false, "mcp.config"); (Index_key, false, "id"); (Index_key, false, "checks"); (Index_key, false, "mcp.config"); (Index_key, false, "details"); (Index_key, false, "OPENAI_API_KEY"); (Index_key, false, "checks"); (Index_key, false, "mcp.config"); (Index_key, false, "details"); (Index_key, false, "duplicate"); (Json_macro, true, "array"); (Index_key, false, "checks"); (Index_key, false, "mcp.config"); (Index_key, false, "notes"); (Json_macro, true, "array"); (Index_key, false, "checks"); (Index_key, false, "mcp.config"); (Index_key, false, "issues"); (Index_position, false, "0"); (Index_key, false, "measured"); (Index_key, false, "checks"); (Index_key, false, "mcp.config"); (Index_key, false, "issues"); (Index_position, false, "0"); (Index_key, false, "remedy")];
    uj "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" [];
    uj "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" [];
    uj "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" [];
    uj "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" [];
    uj "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" [];
    uj "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" [];
    uj "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" [];
    uj "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" [];
    uj "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" [];
    uj "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" [];
    uj "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" [];
    uj "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" [];
    uj "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" [];
    uj "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" [(Index_position, false, "0")];
    uj "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" [];
    uj "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" [];
    uj "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" [];
    uj "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" [(Index_position, false, "0")];
    uj "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" [];
    uj "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" [];
    uj "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" [];
    uj "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" [];
    uj "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" [];
    uj "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" [];
    uj "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" [];
    uj "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" [];
    uj "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" [];
    uj "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" [];
    uj "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" [(Index_position, false, "0"); (Index_position, false, "0")];
    uj "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" [(Index_position, false, "0"); (Index_position, false, "0")];
    uj "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" [(Index_position, false, "0")];
    uj "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" [(Index_position, false, "0")];
    uj "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" [(Index_position, false, "0")];
    uj "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" [];
    uj "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" [];
    uj "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" [];
    uj "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" [];
    uj "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" [];
    uj "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" [];
    uj "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" [];
    uj "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" [];
    uj "cli/src/login.rs" "logout_config_server_respects_local_network_policy" [];
    uj "cli/src/login.rs" "clears_existing_auth_before_login" [];
    uj "cli/src/login.rs" "formats_long_key" [];
    uj "cli/src/login.rs" "short_key_returns_stars" [];
    uj "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" [];
    uj "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" [];
    uj "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" [];
    uj "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" [];
    uj "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" [];
    uj "cli/src/main.rs" "interactive_tui_future_stays_bounded" [];
    uj "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" [];
    uj "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" [];
    uj "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" [];
    uj "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" [];
    uj "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" [];
    uj "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" [];
    uj "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" [];
    uj "cli/src/main.rs" "import_remains_an_interactive_prompt" [];
    uj "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" [];
    uj "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" [];
    uj "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" [];
    uj "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" [];
    uj "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" [];
    uj "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" [];
    uj "cli/src/main.rs" "approve_for_me_configures_interactive_mode" [];
    uj "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" [];
    uj "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" [];
    uj "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" [];
    uj "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" [];
    uj "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" [];
    uj "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" [];
    uj "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" [];
    uj "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" [];
    uj "cli/src/main.rs" "debug_models_parses_bundled_flag" [];
    uj "cli/src/main.rs" "responses_subcommand_is_not_registered" [];
    uj "cli/src/main.rs" "queue_help_lists_supported_options" [];
    uj "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" [];
    uj "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" [];
    uj "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" [];
    uj "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" [];
    uj "cli/src/main.rs" "plugin_add_parses_under_plugin" [];
    uj "cli/src/main.rs" "plugin_list_parses_under_plugin" [];
    uj "cli/src/main.rs" "plugin_remove_parses_under_plugin" [];
    uj "cli/src/main.rs" "update_parses_as_update_subcommand" [];
    uj "cli/src/main.rs" "archive_merges_scoped_tui_flags" [];
    uj "cli/src/main.rs" "delete_force_requires_uuid" [];
    uj "cli/src/main.rs" "sandbox_runs_launcher_executable" [];
    uj "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" [];
    uj "cli/src/main.rs" "sandbox_parses_permission_profile" [];
    uj "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" [];
    uj "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" [];
    uj "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" [];
    uj "cli/src/main.rs" "sandbox_parses_config_profile" [];
    uj "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" [];
    uj "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" [];
    uj "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" [];
    uj "cli/src/main.rs" "format_exit_messages_skips_zero_usage" [];
    uj "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" [];
    uj "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" [];
    uj "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" [];
    uj "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" [];
    uj "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" [];
    uj "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" [];
    uj "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" [];
    uj "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" [];
    uj "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" [];
    uj "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" [];
    uj "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" [];
    uj "cli/src/main.rs" "resume_picker_logic_none_and_not_last" [];
    uj "cli/src/main.rs" "resume_picker_logic_last" [];
    uj "cli/src/main.rs" "resume_last_accepts_prompt_positional" [];
    uj "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" [];
    uj "cli/src/main.rs" "resume_picker_logic_with_session_id" [];
    uj "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" [];
    uj "cli/src/main.rs" "resume_all_flag_sets_show_all" [];
    uj "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" [];
    uj "cli/src/main.rs" "resume_merges_option_flags" [];
    uj "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" [];
    uj "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" [];
    uj "cli/src/main.rs" "fork_picker_logic_none_and_not_last" [];
    uj "cli/src/main.rs" "fork_picker_logic_last" [];
    uj "cli/src/main.rs" "fork_last_accepts_prompt_positional" [];
    uj "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" [];
    uj "cli/src/main.rs" "fork_picker_logic_with_session_id" [];
    uj "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" [];
    uj "cli/src/main.rs" "fork_all_flag_sets_show_all" [];
    uj "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" [];
    uj "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" [];
    uj "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" [];
    uj "cli/src/main.rs" "strict_config_parses_for_supported_commands" [];
    uj "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" [];
    uj "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" [];
    uj "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" [];
    uj "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" [];
    uj "cli/src/main.rs" "app_server_subcommands_reject_strict_config" [];
    uj "cli/src/main.rs" "reject_remote_flag_for_remote_control" [];
    uj "cli/src/main.rs" "remote_control_pair_parses" [];
    uj "cli/src/main.rs" "remote_flag_parses_for_interactive_root" [];
    uj "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" [];
    uj "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" [];
    uj "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" [];
    uj "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" [];
    uj "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" [];
    uj "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" [];
    uj "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" [];
    uj "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" [];
    uj "cli/src/main.rs" "app_server_listen_websocket_url_parses" [];
    uj "cli/src/main.rs" "app_server_listen_stdio_url_parses" [];
    uj "cli/src/main.rs" "app_server_stdio_flag_parses" [];
    uj "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" [];
    uj "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" [];
    uj "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" [];
    uj "cli/src/main.rs" "app_server_listen_off_parses" [];
    uj "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" [];
    uj "cli/src/main.rs" "app_server_proxy_subcommand_parses" [];
    uj "cli/src/main.rs" "app_server_daemon_subcommands_parse" [];
    uj "cli/src/main.rs" "app_server_proxy_sock_path_parses" [];
    uj "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" [];
    uj "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" [];
    uj "cli/src/main.rs" "app_server_capability_token_flags_parse" [];
    uj "cli/src/main.rs" "app_server_signed_bearer_flags_parse" [];
    uj "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" [];
    uj "cli/src/main.rs" "features_enable_parses_feature_name" [];
    uj "cli/src/main.rs" "features_disable_parses_feature_name" [];
    uj "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" [];
    uj "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" [];
    uj "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" [];
    uj "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" [];
    uj "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" [];
    uj "cli/src/main.rs" "feature_toggles_unknown_feature_errors" [];
    uj "cli/src/main.rs" "strict_config_with_unknown_enable_errors" [];
    uj "cli/src/main.rs" "strict_config_with_unknown_disable_errors" [];
    uj "cli/src/main.rs" "strict_config_with_compound_enable_errors" [];
    uj "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" [];
    uj "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" [];
    uj "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" [];
    uj "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" [];
    uj "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" [];
    uj "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" [(Index_key, false, "mcp_servers"); (Index_key, false, "gateway"); (Index_key, false, "mcp_servers"); (Index_key, false, "gateway")];
    uj "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" [(Index_key, false, "mcp_servers"); (Index_key, false, "policy-probe"); (Index_key, false, "url"); (Accessor, false, "as_str")];
    uj "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" [];
    uj "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" [(Index_key, false, "policy-probe")];
    uj "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" [];
    uj "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" [];
    uj "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" [];
    uj "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" [];
    uj "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" [];
    uj "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" [];
    uj "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" [];
    uj "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" [];
    uj "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" [];
    uj "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" [];
    uj "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" [(To_value, true, "to_value"); (Json_macro, false, "object:mode"); (To_value, true, "to_value"); (Json_macro, false, "object:mode")];
    uj "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" [];
    uj "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" [];
    uj "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" [(Parse_str, true, "serde_json::Value"); (Json_macro, false, "object:pairingCode")];
    uj "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" [];
    uj "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" [];
    uj "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" [];
    uj "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" [];
    uj "cli/src/sandbox_setup.rs" "parses_managed_user_identity" [];
    uj "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" [];
    uj "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" [];
    uj "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" [];
    uj "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" [];
    uj "cli/src/wsl_paths.rs" "win_to_wsl_basic" [];
    uj "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" [];
    uj "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" [];
    uj "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" [];
    uj "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" [];
    uj "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" [];
    uj "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" [];
    uj "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" [(Json_macro, false, "array"); (Json_macro, false, "object:requirements_toml"); (Parse_slice, true, "inferred"); (Json_macro, false, "object:chatgpt_user_id"); (Index_key, false, "signed_payload"); (Index_key, false, "chatgpt_user_id"); (Index_key, false, "signed_payload"); (Index_key, false, "account_id"); (Index_key, false, "signed_payload"); (Index_key, false, "bundle"); (Index_key, false, "requirements_toml"); (Json_macro, false, "object:chatgpt_user_id")];
    uj "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" [];
    uj "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" [];
    uj "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" [];
    uj "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" [];
    uj "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" [];
    uj "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" [];
    uj "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" [];
    uj "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" [];
    uj "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" [];
    uj "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" [];
    uj "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" [];
    uj "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" [];
    uj "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" [];
    uj "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" [];
    uj "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" [];
    uj "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" [];
    uj "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" [];
    uj "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" [];
    uj "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" [(To_value, true, "to_value"); (Index_key, false, "checks"); (Index_key, false, "auth.credentials"); (Index_key, false, "status"); (Index_key, false, "summary")];
    uj "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" [];
    uj "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" [];
    uj "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" [];
    uj "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" [];
    uj "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" [];
    uj "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" [];
    uj "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" [(Serialize, true, "to_string")];
    uj "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" [];
    uj "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" [];
    uj "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" [];
    uj "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" [(Json_macro, false, "object:severity"); (To_value, true, "to_value"); (Json_macro, false, "object:id")];
    uj "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" [(Json_macro, false, "object:severity"); (To_value, true, "to_value"); (Json_macro, false, "object:id")];
    uj "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" [];
    uj "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" [];
    uj "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" [];
    uj "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" [];
    uj "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" [];
    uj "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" [];
    uj "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" [];
    uj "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" [];
    uj "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" [];
    uj "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" [];
    uj "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" [];
    uj "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" [];
    uj "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" [];
    uj "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" [];
    uj "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" [];
    uj "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" [];
    uj "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" [];
    uj "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" [];
    uj "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" [];
    uj "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" [];
    uj "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" [];
    uj "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" [];
    uj "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" [];
    uj "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" [];
    uj "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" [];
    uj "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" [];
    uj "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" [];
    uj "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" [(To_value, true, "to_value"); (Index_key, false, "details"); (Json_macro, true, "object:demo")];
    uj "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" [];
    uj "cli/src/doctor/output.rs" "render_human_report_can_emit_color" [];
    uj "cli/src/doctor/output.rs" "copyable_items_use_check_status" [];
    uj "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" [];
    uj "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" [];
    uj "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" [];
    uj "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" [];
    uj "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" [];
    uj "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" [(Json_macro, true, "object:version"); (Json_macro, true, "object:version"); (Index_position, false, "0")];
    uj "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" [(Index_position, false, "0"); (Index_position, false, "0")];
    uj "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" [(Index_position, false, "0"); (Index_position, false, "0")];
    uj "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" [];
    uj "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" [];
    uj "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" [(Serialize, true, "to_string"); (Index_position, false, "0")];
    uj "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" [];
    uj "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" [(To_value, true, "to_value"); (Index_key, false, "id"); (Index_key, false, "category"); (Index_key, false, "status"); (Index_key, false, "details"); (Index_key, false, "endpoint products"); (Index_key, false, "details"); (Index_key, false, "exclusion targets"); (Accessor, false, "is_string"); (Index_key, false, "issues"); (Accessor, false, "as_array"); (Index_key, false, "issues"); (Index_position, false, "0"); (Index_key, false, "remedy"); (Accessor, false, "is_string")];
    uj "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" [];
    uj "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" [];
    uj "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" [(Serialize, true, "to_string")];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" [(Serialize, true, "to_string")];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" [];
    uj "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" [(Json_macro, true, "object:timestamp")];
    uj "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" [(Json_macro, true, "object:timestamp"); (Serialize, true, "to_string")];
    uj "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" [(Json_macro, true, "object:timestamp"); (Serialize, true, "to_string")];
    uj "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" [(Json_macro, true, "object:timestamp")];
    uj "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" [(Json_macro, true, "object:timestamp"); (Json_macro, true, "object:timestamp")];
    uj "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" [];
    uj "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" [];
    uj "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" [];
    uj "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" [];
    uj "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" [];
    uj "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" [];
    uj "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" [];
    uj "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" [];
    uj "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" [];
    uj "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" [];
    uj "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" [(Json_macro, true, "object:version"); (Json_macro, true, "object:version")];
    uj "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" [];
    uj "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" [];
    uj "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" [(Json_macro, true, "object:schemaVersion"); (Serialize, true, "to_vec"); (Serialize, true, "to_vec"); (Index_key, false, "storeProductId"); (Serialize, true, "to_vec")];
    uj "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" [];
    uj "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" [];
    uj "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" [];
    uj "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" [];
    uj "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" [];
    uj "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" [];
    uj "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" [];
    uj "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" [(Index_position, false, "0")];
    uj "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" [(Index_position, false, "0")];
    uj "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" [(Index_position, false, "0")];
    uj "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" [(Index_position, false, "0"); (Serialize, true, "to_string")];
    uj "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" [];
    uj "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" [];
    uj "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" [];
    uj "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" [];
    uj "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" [];
    uj "exec/src/cli_tests.rs" "parses_config_isolation_flags" [];
    uj "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" [];
    uj "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" [];
    uj "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" [];
    uj "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" [];
    uj "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" [];
    uj "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" [];
    uj "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" [];
    uj "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" [(Json_macro, true, "object:empty")];
    uj "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" [];
    uj "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" [];
    uj "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" [];
    uj "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" [];
    uj "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" [(Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Json_macro, false, "object:type"); (Parse_value, true, "json!"); (Json_macro, false, "object:method"); (Parse_value, true, "json!"); (Json_macro, false, "object:method"); (Json_macro, false, "object:id"); (Json_macro, false, "dynamic:events"); (Json_macro, false, "array")];
    uj "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" [(Json_macro, false, "object:search_query"); (Json_macro, false, "object:type"); (Json_macro, false, "object:raw_messages"); (Index_position, false, "0"); (Json_macro, false, "object:raw_messages"); (To_value, true, "to_value"); (Index_position, false, "0"); (Index_key, false, "item"); (Index_key, false, "result"); (Index_key, false, "_meta"); (Json_macro, false, "object:raw_messages"); (Index_key, false, "item"); (Index_key, false, "result"); (Get_key, false, "meta")];
    uj "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" [];
    uj "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" [];
    uj "exec/src/lib_tests.rs" "builds_uncommitted_review_request" [];
    uj "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" [];
    uj "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" [];
    uj "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" [];
    uj "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" [];
    uj "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" [];
    uj "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" [];
    uj "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" [];
    uj "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" [];
    uj "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" [];
    uj "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" [];
    uj "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" [];
    uj "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" [];
    uj "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" [];
    uj "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" [];
    uj "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" [(Parse_value, true, "serde_json::json!"); (Json_macro, true, "object:method")];
    uj "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" [];
    uj "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" [];
    uj "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" [];
    uj "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" [(Parse_value, true, "serde_json::json!"); (Json_macro, true, "object:mode"); (Parse_value, true, "value"); (Json_macro, true, "object:dynamic:CANCELLATION_REASON_KEY")];
    uj "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" [];
    uj "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" [];
    uj "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" [];
    uj "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" [];
    uj "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" [];
    uj "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" [(Value_variant, true, "Bool")];
    uj "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" [];
    uj "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" [];
    uj "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" [];
    uj "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" [];
    uj "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" [];
    uj "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" [];
    uj "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" [];
    uj "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" [(Json_macro, false, "object:thread"); (Json_macro, false, "object:id"); (Json_macro, false, "object:turn"); (Index_key, false, "status"); (Json_macro, false, "string"); (Parse_value, true, "json!"); (Json_macro, false, "object:method"); (Json_macro, false, "object:data"); (Json_macro, false, "object:status"); (Json_macro, false, "object:empty")];
    uj "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" [];
    uj "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" [];
    uj "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" [];
    uj "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" [];
    uj "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" [];
    uj "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" [];
    uj "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" [];
    uj "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" [];
    uj "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" [];
    uj "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" [];
    uj "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" [];
    uj "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" [];
    uj "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" [];
    uj "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" [];
  ]

let all_entries =
  List.concat_map (fun c -> c.uj_entries) unit_json_cases

let kind_count kind =
  List.length (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _, _) -> k = kind) c.uj_entries)
       unit_json_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, _, d) -> k = kind && d = detail) all_entries)

let qualified_count kind =
  List.length
    (List.filter (fun (k, q, _) -> k = kind && q) all_entries)

let area_entries prefix =
  List.fold_left
    (fun acc c ->
      if String.starts_with ~prefix c.uj_file then
        acc + List.length c.uj_entries
      else acc)
    0 unit_json_cases

let area_cases_with prefix =
  List.length
    (List.filter
       (fun c ->
         String.starts_with ~prefix c.uj_file && c.uj_entries <> [])
       unit_json_cases)

let area_kind_count prefix kind =
  List.fold_left
    (fun acc c ->
      if String.starts_with ~prefix c.uj_file then
        acc
        + List.length
            (List.filter (fun (k, _, _) -> k = kind) c.uj_entries)
      else acc)
    0 unit_json_cases

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind) c.uj_entries)
           kinds)
       unit_json_cases)

let has_prefix prefix s = String.starts_with ~prefix s

let unit_json_goldens_check () =
  let key file name = file ^ "\x00" ^ name in
  let row_keys =
    List.sort String.compare
      (List.map (fun c -> key c.uj_file c.uj_name) unit_json_cases)
  in
  let registry_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           key
             c.Codex_cli_unit_assertion_surface.ua_file
             c.Codex_cli_unit_assertion_surface.ua_name)
         Codex_cli_unit_assertion_registry.all_assertion_cases)
  in
  [
    ("447 unit json rows, set equals assertion registry",
     List.length unit_json_cases = 447 && row_keys = registry_keys);
    ("199 json entries in 44 cases, max 54",
     List.length all_entries = 199
     && List.length
          (List.filter (fun c -> c.uj_entries <> []) unit_json_cases)
        = 44
     && List.fold_left
          (fun acc c -> max acc (List.length c.uj_entries))
          0 unit_json_cases
        = 54);
    ("per-area splits cli 151/37 exec 48/7 arg0 0/0",
     area_entries "cli/" = 151 && area_cases_with "cli/" = 37
     && area_entries "exec/" = 48 && area_cases_with "exec/" = 7
     && area_entries "arg0/" = 0 && area_cases_with "arg0/" = 0);
    ("parse str 1 slice 1 value 6, all qualified",
     kind_count Parse_str = 1
     && detail_count Parse_str "serde_json::Value" = 1
     && kind_count Parse_slice = 1
     && detail_count Parse_slice "inferred" = 1
     && kind_count Parse_value = 6 && kind_cases Parse_value = 4
     && area_kind_count "exec/" Parse_value = 6
     && detail_count Parse_value "json!" = 3
     && detail_count Parse_value "serde_json::json!" = 2
     && detail_count Parse_value "value" = 1
     && qualified_count Parse_str = 1
     && qualified_count Parse_slice = 1
     && qualified_count Parse_value = 6);
    ("56 json macros in 21 cases, 18 qualified, shapes",
     kind_count Json_macro = 56 && kind_cases Json_macro = 21
     && qualified_count Json_macro = 18
     && area_kind_count "cli/" Json_macro = 25
     && area_kind_count "exec/" Json_macro = 31
     && detail_count Json_macro "object:type" = 10
     && detail_count Json_macro "object:timestamp" = 6
     && detail_count Json_macro "object:id" = 4
     && detail_count Json_macro "object:version" = 4
     && detail_count Json_macro "array" = 4
     && detail_count Json_macro "object:empty" = 2
     && detail_count Json_macro
          "object:dynamic:CANCELLATION_REASON_KEY"
        = 1
     && detail_count Json_macro "string" = 1
     && detail_count Json_macro "dynamic:events" = 1);
    ("11 serialize in 9, 9 to_value in 8, json+serialize 9",
     kind_count Serialize = 11 && kind_cases Serialize = 9
     && detail_count Serialize "to_string" = 8
     && detail_count Serialize "to_vec" = 3
     && qualified_count Serialize = 11
     && kind_count To_value = 9 && kind_cases To_value = 8
     && area_kind_count "cli/" To_value = 8
     && area_kind_count "exec/" To_value = 1
     && List.length
          (List.filter
             (fun c ->
               List.exists (fun (k, _, _) -> k = Json_macro) c.uj_entries
               && List.exists
                    (fun (k, _, _) -> k = Serialize || k = To_value)
                    c.uj_entries)
             unit_json_cases)
        = 9);
    ("84 index keys in 11 cases, per-area 78/6",
     kind_count Index_key = 84 && kind_cases Index_key = 11
     && area_kind_count "cli/" Index_key = 78
     && area_kind_count "exec/" Index_key = 6
     && detail_count Index_key "checks" = 14
     && detail_count Index_key "details" = 11
     && detail_count Index_key "system.environment" = 6
     && detail_count Index_key "mcp.config" = 6
     && detail_count Index_key "issues" = 4
     && List.length
          (List.sort_uniq String.compare
             (List.filter_map
                (fun (k, _, d) -> if k = Index_key then Some d else None)
                all_entries))
        = 36);
    ("24 index positions all 0, get meta 1, no contains",
     kind_count Index_position = 24
     && kind_cases Index_position = 18
     && detail_count Index_position "0" = 24
     && area_kind_count "cli/" Index_position = 22
     && area_kind_count "exec/" Index_position = 2
     && kind_count Get_key = 1 && detail_count Get_key "meta" = 1
     && kind_count Contains_key = 0);
    ("5 accessors in 3, 1 value variant Bool",
     kind_count Accessor = 5 && kind_cases Accessor = 3
     && detail_count Accessor "is_string" = 2
     && detail_count Accessor "is_object" = 1
     && detail_count Accessor "as_array" = 1
     && detail_count Accessor "as_str" = 1
     && kind_count Value_variant = 1
     && detail_count Value_variant "Bool" = 1
     && qualified_count Value_variant = 1);
    ("parse+index 2, index-only 5",
     List.length
       (List.filter
          (fun c ->
            List.exists (fun (k, _, _) -> k = Index_key) c.uj_entries
            && List.exists
                 (fun (k, _, _) ->
                   k = Parse_str || k = Parse_slice || k = Parse_value)
                 c.uj_entries)
          unit_json_cases)
     = 2
     && List.length
          (List.filter
             (fun c ->
               List.exists (fun (k, _, _) -> k = Index_key) c.uj_entries
               && not
                    (List.exists
                       (fun (k, _, _) ->
                         k = Parse_str || k = Parse_slice
                         || k = Parse_value || k = Json_macro)
                       c.uj_entries))
             unit_json_cases)
        = 5
     && cases_with [ Json_macro; Parse_value ] = 4);
    ("detail shapes bounded per kind",
     List.for_all
       (fun (k, q, d) ->
         d <> "" && String.length d <= 48
         && String.for_all (fun ch -> ch >= ' ' && ch < '\x7f') d
         &&
         match k with
         | Parse_str | Parse_slice | Parse_value | To_value | Serialize ->
             q
         | Json_macro ->
             has_prefix "object:" d || has_prefix "dynamic:" d
             || d = "array" || d = "string" || d = "bool"
             || d = "number" || d = "null"
         | Index_position -> d = "0"
         | Accessor ->
             List.mem d
               [ "is_string"; "is_object"; "as_array"; "as_str" ]
         | Value_variant -> q && d = "Bool"
         | Index_key | Get_key | Contains_key -> not q)
       all_entries);
  ]
