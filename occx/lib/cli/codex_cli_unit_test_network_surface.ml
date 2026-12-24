(* Cli completeness deepening round 18: unit-test
   network / mock-server surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; the
   447 unit cases (cli/src 357 + exec/src 76 +
   arg0/src 14, 49 files) were pinned by assertion
   arms, outcome ontology, failure channels,
   filesystem fixture, process lifecycle, JSON
   surface and environment/configuration (round
   17), and the 424 live cases by network surface
   (round 14), but not by the network peer the
   unit cases themselves stand up, connect to or
   merely name.  This module transcribes that
   surface 1:1 per case, in body order
   (string/comment/raw-string aware; the
   extracted (file, name) set equals the assertion
   registry exactly, 447 cases, no duplicates):
   216 entries in 61 cases (cli 213 in 58, exec
   3 in 3, arg0 none; max 20 in version_http_
   probe_decodes_json_and_rejects_invalid_
   responses), the other 386 cases naming no
   in-body network peer.  Only 14 cases stand up
   or talk to a real peer; 47 carry Url_literal
   entries alone, so the unit network surface is
   mostly endpoint spelling, not sockets.  The
   bool is the wiremock::-qualified spelling for
   Server_start / Mock_given / Matcher /
   Respond_with / Template_new, the std::net:: /
   tokio::net:: qualification for Socket_bind,
   always true for Socket_configure
   (set_nonblocking(true)), the error-asserted
   no-connect proof for Socket_accept, write
   rather than read for Socket_io, byte-string
   response rather than request line for
   Raw_http, and userinfo-carrying for
   Url_literal; false for the rest.  Header keys
   and URL hosts are transcribed; header values,
   bodies, paths, query values and userinfo never
   are, so no fixture credential wording enters.

   - Wiremock peer, 4 cases only (against 90
     live server starts): Server_start 4,
     Mock_given 4, Respond_with 4 and Mount 4,
     equal in every case (mount on server 3,
     proxy 1; 1 wiremock::-qualified chain, the
     application-network positive control).
     Matcher 8 in the same 4: method:GET 2,
     method:HEAD 1, any 1 (the given heads),
     path:/backend-api/wham/config/bundle 1,
     path:format 1, header:authorization 1 and
     header:chatgpt-account-id 1 (the .and arms
     of the cloud-config bundle case).
     Template_new 10 in 4 (200 x5, 407 x2, 404 /
     503 / 302 x1; 7 bound in the version-probe
     endpoint table against 3 fed to respond_with
     directly, the fourth respond_with taking the
     bound dynamic:response) and Response_
     builder 6 in 2 (set_body_json 2, set_body_
     string / set_body_bytes / insert_header:
     Location / set_delay:secs:6 x1).  Mock_
     expect 1 (the bundle case demands exactly
     one call), Received_requests 2 and Server_
     verify 1, Server_uri 5 in 4 (server 4,
     proxy 1).  Zero census: mount_as_scoped,
     start_mock_server / start_sse_server,
     path_regex, body_partial_json, with_
     priority, up_to_n_times, server reset.
   - Raw sockets, 9 cases: Socket_bind 9, every
     one TcpListener on literal 127.0.0.1:0
     (bare 5, std: 3, tokio: 1 -- the tokio bind
     is the listed-destination connect proof),
     Socket_local_addr 9 in the same 9, Socket_
     configure 4 (set_nonblocking(true), the
     application-network denial cases),
     Socket_accept 8 in 7, of which 4 are the
     error-asserted WouldBlock no-connect proof
     and 4 accept a real probe.  Respond_once 4
     in 2 doctor cases (the canned-response
     helper) and Socket_io 5 in 2 (read_line 2,
     read 1, write_all 2).  Client_request 2:
     the loader cases build a policy client and
     client.get(..).send() at the listener.
     Zero census: TcpStream, UnixListener,
     UnixStream, UdpSocket, reqwest, hyper,
     connect_async / accept_async.
   - Raw_http 8 in 4: byte-string responses
     404 x3, 405 x2, 401 x1 and the asserted
     request lines request:HEAD / request:GET
     of the MCP probe fallback case; paths not
     copied.  Status_code 3 in 1 (FORBIDDEN /
     UNAUTHORIZED / NOT_FOUND, the doctor
     websocket error-category case).
   - Url_literal 115 in 57, detail scheme://host
     verbatim (39 distinct, longest 47; path,
     query, fragment and userinfo never copied):
     https 65, unix 14, http 12, ws 11, wss 8,
     stdio 2, codex 2, ftp 1; hosts are
     example-shaped 56, loopback 14, empty 11
     (bare scheme prefixes), dynamic {..} 10,
     .sock 7, other 17 (chatgpt.com 7,
     api.openai.com 3, threads 2, five
     singletons).  Unlike the live surface, 11
     literals in 4 cases carry userinfo (the
     redaction fixtures); the flag marks them
     and the userinfo itself is stripped, as are
     the 3 trailing-colon snapshot authorities
     kept verbatim (https://example.com: x2,
     http://localhost:8080: x1).  Occurrences
     inside config-blob and snapshot strings
     count where spelled.  Url::parse (2) and
     http_client_factory() (2) are endpoint
     handling, registered here in prose, not
     peer entries.

   Goldens cross-check the row set against the
   assertion registry (exact set equality), pin
   every aggregate and per-area split, the
   given/respond/mount and bind/local-addr
   identities, cross-kind overlaps and detail
   shapes (no detail carries userinfo).  Nothing
   here opens a socket or a server; correctness
   replay of the 447 stays with the differential
   loop.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (network-surface data is upstream
   semantics copied 1:1; header values, bodies,
   URL paths and userinfo deliberately not
   copied). *)

type network_kind =
  | Server_start
  | Mock_given
  | Matcher
  | Respond_with
  | Template_new
  | Response_builder
  | Mount
  | Mock_expect
  | Received_requests
  | Server_verify
  | Server_uri
  | Socket_bind
  | Socket_configure
  | Socket_accept
  | Socket_local_addr
  | Socket_io
  | Respond_once
  | Client_request
  | Raw_http
  | Status_code
  | Url_literal

type unit_network_case = {
  un_file : string;
  un_name : string;
  un_entries : (network_kind * bool * string) list;
      (* kind, qualified / nonblocking / no-connect
         / write / byte-response / userinfo flag,
         detail (matcher / status / builder /
         receiver / bind address / raw-HTTP form /
         scheme://host), in body order *)
}

let un file name entries =
  { un_file = file; un_name = name; un_entries = entries }

let unit_network_cases =
  [


    (* cli/src/config_override_args_tests.rs *)
    un "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" [];
    un "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" [];
    un "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" [];
    un "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" [];
    un "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket"
      [(Url_literal, false, "unix://"); (Url_literal, false, "unix://other.sock")];
    un "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" [];

    (* cli/src/daemon_install_tests.rs *)
    un "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" [];

    (* cli/src/daemon_update_tests.rs *)
    un "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" [];
    un "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" [];

    (* cli/src/debug_sandbox.rs *)
    un "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" [];
    un "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" [];

    (* cli/src/doctor.rs *)
    un "cli/src/doctor.rs" "overall_status_prefers_fail" [];
    un "cli/src/doctor.rs" "websocket_probe_human_output"
      [(Url_literal, false, "wss://example.com")];
    un "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values"
      [(Status_code, false, "FORBIDDEN"); (Url_literal, false, "https://example.com"); (Status_code, false, "UNAUTHORIZED"); (Status_code, false, "NOT_FOUND")];
    un "cli/src/doctor.rs" "run_sync_check_notifies_progress" [];
    un "cli/src/doctor.rs" "run_async_check_notifies_progress" [];
    un "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" [];
    un "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" [];
    un "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details"
      [(Url_literal, true, "https://example.com"); (Url_literal, true, "https://example.com"); (Url_literal, true, "https://example.com"); (Url_literal, true, "https://example.com"); (Url_literal, true, "https://example.com"); (Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    un "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers"
      [(Url_literal, false, "http://127.0.0.1:9")];
    un "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability"
      [(Url_literal, false, "http://127.0.0.1:9")];
    un "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url"
      [(Url_literal, false, "http://127.0.0.1:9")];
    un "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" [];
    un "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" [];
    un "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" [];
    un "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" [];
    un "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" [];
    un "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" [];
    un "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" [];
    un "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth"
      [(Url_literal, false, "https://custom.example"); (Url_literal, false, "https://custom.example")];
    un "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint"
      [(Url_literal, false, "https://example.openai.azure.com"); (Url_literal, false, "https://chatgpt.com"); (Url_literal, false, "https://example.openai.azure.com")];
    un "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls"
      [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://chatgpt.com"); (Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    un "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock"
      [(Url_literal, false, "https://bedrock-runtime.us-east-1.amazonaws.com"); (Url_literal, false, "https://chatgpt.com")];
    un "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt"
      [(Url_literal, false, "https://chatgpt.com"); (Url_literal, false, "https://api.openai.com"); (Url_literal, false, "https://api.openai.com")];
    un "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint"
      [(Url_literal, false, "https://chatgpt.com")];
    un "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" [];
    un "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path"
      [(Socket_bind, false, "bare:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Respond_once, false, "respond_once"); (Raw_http, true, "response:404"); (Respond_once, false, "respond_once"); (Raw_http, true, "response:404"); (Url_literal, false, "http://{addr}"); (Url_literal, false, "https://chatgpt.com"); (Url_literal, false, "https://api.openai.com")];
    un "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok"
      [(Socket_bind, false, "bare:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Respond_once, false, "respond_once"); (Raw_http, true, "response:404"); (Respond_once, false, "respond_once"); (Raw_http, true, "response:401"); (Url_literal, false, "http://{addr}"); (Url_literal, false, "https://chatgpt.com")];
    un "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" [];
    un "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable"
      [(Socket_bind, false, "bare:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Socket_accept, false, "listener"); (Socket_io, false, "read"); (Socket_io, true, "write_all"); (Raw_http, true, "response:405"); (Url_literal, false, "http://{addr}")];
    un "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out"
      [(Socket_bind, false, "bare:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Socket_accept, false, "listener"); (Socket_io, false, "read_line"); (Raw_http, false, "request:HEAD"); (Socket_accept, false, "listener"); (Socket_io, false, "read_line"); (Raw_http, false, "request:GET"); (Socket_io, true, "write_all"); (Raw_http, true, "response:405"); (Url_literal, false, "http://{addr}")];
    un "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" [];
    un "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" [];
    un "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" [];
    un "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" [];
    un "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" [];
    un "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" [];
    un "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" [];
    un "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" [];
    un "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" [];
    un "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" [];
    un "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" [];
    un "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" [];
    un "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" [];
    un "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" [];
    un "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" [];

    (* cli/src/exec_args_tests.rs *)
    un "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" [];

    (* cli/src/exec_server_args_tests.rs *)
    un "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" [];

    (* cli/src/login.rs *)
    un "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code"
      [(Url_literal, false, "https://login.example"); (Url_literal, false, "https://login.example"); (Url_literal, false, "https://login.example"); (Url_literal, false, "https://login.example")];
    un "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login"
      [(Url_literal, false, "https://config.example.test"); (Url_literal, false, "https://login.example.test"); (Url_literal, false, "https://login.example.test")];
    un "cli/src/login.rs" "logout_config_server_respects_local_network_policy"
      [(Socket_bind, false, "bare:127.0.0.1:0"); (Socket_configure, true, "listener:set_nonblocking"); (Socket_local_addr, false, "listener"); (Url_literal, false, "https://{address}"); (Socket_accept, true, "listener")];
    un "cli/src/login.rs" "clears_existing_auth_before_login" [];
    un "cli/src/login.rs" "formats_long_key" [];
    un "cli/src/login.rs" "short_key_returns_stars" [];

    (* cli/src/login_status_tests.rs *)
    un "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" [];
    un "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" [];
    un "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" [];

    (* cli/src/login_storage_tests.rs *)
    un "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" [];
    un "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" [];

    (* cli/src/main.rs *)
    un "cli/src/main.rs" "interactive_tui_future_stays_bounded" [];
    un "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries"
      [(Url_literal, false, "https://developers.openai.com")];
    un "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" [];
    un "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" [];
    un "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements"
      [(Url_literal, false, "https://{host}"); (Url_literal, false, "https://bedrock-mantle.us-gov-west-1.api.aws")];
    un "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" [];
    un "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" [];
    un "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" [];
    un "cli/src/main.rs" "import_remains_an_interactive_prompt" [];
    un "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" [];
    un "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" [];
    un "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" [];
    un "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" [];
    un "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" [];
    un "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" [];
    un "cli/src/main.rs" "approve_for_me_configures_interactive_mode" [];
    un "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" [];
    un "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" [];
    un "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" [];
    un "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" [];
    un "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" [];
    un "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" [];
    un "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" [];
    un "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" [];
    un "cli/src/main.rs" "debug_models_parses_bundled_flag" [];
    un "cli/src/main.rs" "responses_subcommand_is_not_registered" [];
    un "cli/src/main.rs" "queue_help_lists_supported_options" [];
    un "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" [];
    un "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" [];
    un "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" [];
    un "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" [];
    un "cli/src/main.rs" "plugin_add_parses_under_plugin" [];
    un "cli/src/main.rs" "plugin_list_parses_under_plugin" [];
    un "cli/src/main.rs" "plugin_remove_parses_under_plugin" [];
    un "cli/src/main.rs" "update_parses_as_update_subcommand" [];
    un "cli/src/main.rs" "archive_merges_scoped_tui_flags"
      [(Url_literal, false, "unix://archive.sock"); (Url_literal, false, "unix://archive.sock")];
    un "cli/src/main.rs" "delete_force_requires_uuid" [];
    un "cli/src/main.rs" "sandbox_runs_launcher_executable" [];
    un "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" [];
    un "cli/src/main.rs" "sandbox_parses_permission_profile" [];
    un "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" [];
    un "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" [];
    un "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" [];
    un "cli/src/main.rs" "sandbox_parses_config_profile" [];
    un "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" [];
    un "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" [];
    un "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" [];
    un "cli/src/main.rs" "format_exit_messages_skips_zero_usage" [];
    un "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner"
      [(Url_literal, false, "wss://example.com:443"); (Url_literal, false, "wss://example.com:443"); (Url_literal, false, "wss://example.com:443")];
    un "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" [];
    un "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" [];
    un "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" [];
    un "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" [];
    un "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" [];
    un "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" [];
    un "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" [];
    un "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" [];
    un "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" [];
    un "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" [];
    un "cli/src/main.rs" "resume_picker_logic_none_and_not_last" [];
    un "cli/src/main.rs" "resume_picker_logic_last" [];
    un "cli/src/main.rs" "resume_last_accepts_prompt_positional" [];
    un "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" [];
    un "cli/src/main.rs" "resume_picker_logic_with_session_id" [];
    un "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" [];
    un "cli/src/main.rs" "resume_all_flag_sets_show_all" [];
    un "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" [];
    un "cli/src/main.rs" "resume_merges_option_flags" [];
    un "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" [];
    un "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" [];
    un "cli/src/main.rs" "fork_picker_logic_none_and_not_last" [];
    un "cli/src/main.rs" "fork_picker_logic_last" [];
    un "cli/src/main.rs" "fork_last_accepts_prompt_positional" [];
    un "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" [];
    un "cli/src/main.rs" "fork_picker_logic_with_session_id" [];
    un "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" [];
    un "cli/src/main.rs" "fork_all_flag_sets_show_all" [];
    un "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" [];
    un "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" [];
    un "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" [];
    un "cli/src/main.rs" "strict_config_parses_for_supported_commands" [];
    un "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options"
      [(Url_literal, false, "ws://127.0.0.1:8765"); (Url_literal, false, "https://example.openai.com")];
    un "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination"
      [(Url_literal, false, "ws://127.0.0.1:8765"); (Url_literal, false, "https://example.openai.com"); (Url_literal, false, "ws://127.0.0.1:8765"); (Url_literal, false, "https://example.openai.com")];
    un "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" [];
    un "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" [];
    un "cli/src/main.rs" "app_server_subcommands_reject_strict_config" [];
    un "cli/src/main.rs" "reject_remote_flag_for_remote_control"
      [(Url_literal, false, "unix://")];
    un "cli/src/main.rs" "remote_control_pair_parses" [];
    un "cli/src/main.rs" "remote_flag_parses_for_interactive_root"
      [(Url_literal, false, "unix://codex.sock"); (Url_literal, false, "unix://codex.sock")];
    un "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root"
      [(Url_literal, false, "ws://127.0.0.1:4500")];
    un "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand"
      [(Url_literal, false, "unix://codex.sock"); (Url_literal, false, "unix://codex.sock")];
    un "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options"
      [(Url_literal, false, "ws://127.0.0.1:4500"); (Url_literal, false, "ws://127.0.0.1:4500")];
    un "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" [];
    un "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" [];
    un "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" [];
    un "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport"
      [(Url_literal, false, "https://example.test"); (Url_literal, false, "ws://127.0.0.1:4500"); (Url_literal, false, "https://example.test")];
    un "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls"
      [(Url_literal, false, "ftp://127.0.0.1:8765"); (Url_literal, false, "ws://"); (Url_literal, false, "ws://127.0.0.1:8765"); (Url_literal, false, "wss://example.test"); (Url_literal, true, "ws://example.test"); (Url_literal, true, "wss://example.test"); (Url_literal, false, "wss://example.test"); (Url_literal, false, "http://"); (Url_literal, false, "https://example.test"); (Url_literal, false, "https://example.test"); (Url_literal, true, "http://example.test"); (Url_literal, true, "https://example.test"); (Url_literal, false, "http://example.test")];
    un "cli/src/main.rs" "app_server_listen_websocket_url_parses"
      [(Url_literal, false, "ws://127.0.0.1:4500")];
    un "cli/src/main.rs" "app_server_listen_stdio_url_parses"
      [(Url_literal, false, "stdio://")];
    un "cli/src/main.rs" "app_server_stdio_flag_parses" [];
    un "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen"
      [(Url_literal, false, "stdio://")];
    un "cli/src/main.rs" "app_server_listen_unix_socket_url_parses"
      [(Url_literal, false, "unix://")];
    un "cli/src/main.rs" "app_server_listen_unix_socket_path_parses"
      [(Url_literal, false, "unix://")];
    un "cli/src/main.rs" "app_server_listen_off_parses" [];
    un "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse"
      [(Url_literal, false, "http://foo")];
    un "cli/src/main.rs" "app_server_proxy_subcommand_parses" [];
    un "cli/src/main.rs" "app_server_daemon_subcommands_parse" [];
    un "cli/src/main.rs" "app_server_proxy_sock_path_parses" [];
    un "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" [];
    un "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" [];
    un "cli/src/main.rs" "app_server_capability_token_flags_parse" [];
    un "cli/src/main.rs" "app_server_signed_bearer_flags_parse" [];
    un "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" [];
    un "cli/src/main.rs" "features_enable_parses_feature_name" [];
    un "cli/src/main.rs" "features_disable_parses_feature_name" [];
    un "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" [];
    un "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" [];
    un "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" [];
    un "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" [];
    un "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" [];
    un "cli/src/main.rs" "feature_toggles_unknown_feature_errors" [];
    un "cli/src/main.rs" "strict_config_with_unknown_enable_errors" [];
    un "cli/src/main.rs" "strict_config_with_unknown_disable_errors" [];
    un "cli/src/main.rs" "strict_config_with_compound_enable_errors" [];

    (* cli/src/marketplace_cmd.rs *)
    un "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" [];
    un "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" [];
    un "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" [];

    (* cli/src/mcp_cmd_tests.rs *)
    un "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug"
      [(Url_literal, false, "https://example.com")];
    un "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure"
      [(Url_literal, false, "https://example.com")];
    un "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config"
      [(Url_literal, false, "https://example.com")];
    un "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect"
      [(Socket_bind, true, "std:127.0.0.1:0"); (Socket_configure, true, "listener:set_nonblocking"); (Url_literal, false, "https://{}"); (Socket_local_addr, false, "listener"); (Socket_accept, true, "listener")];
    un "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled"
      [(Server_start, true, "MockServer::start"); (Mock_given, true, "any"); (Matcher, true, "any"); (Respond_with, true, "404"); (Template_new, true, "404"); (Mount, false, "server"); (Server_uri, false, "server"); (Received_requests, false, "server")];
    un "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server"
      [(Socket_bind, true, "std:127.0.0.1:0"); (Socket_configure, true, "listener:set_nonblocking"); (Url_literal, false, "https://{}"); (Socket_local_addr, false, "listener"); (Socket_accept, true, "listener")];
    un "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect"
      [(Socket_bind, true, "std:127.0.0.1:0"); (Socket_configure, true, "listener:set_nonblocking"); (Url_literal, false, "https://{}"); (Socket_local_addr, false, "listener"); (Url_literal, false, "https://allowed.example"); (Client_request, false, "get"); (Socket_accept, true, "listener")];
    un "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect"
      [(Socket_bind, true, "tokio:127.0.0.1:0"); (Url_literal, false, "https://{}"); (Socket_local_addr, false, "listener"); (Client_request, false, "get"); (Socket_accept, false, "listener")];
    un "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" [];

    (* cli/src/mcp_login_tests.rs *)
    un "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input"
      [(Url_literal, false, "https://example.test"); (Url_literal, false, "https://example.test"); (Url_literal, false, "https://example.test")];
    un "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" [];

    (* cli/src/plugin_cmd_tests.rs *)
    un "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" [];
    un "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" [];

    (* cli/src/remote_control_cmd.rs *)
    un "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" [];
    un "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" [];
    un "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" [];
    un "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" [];
    un "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" [];
    un "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" [];
    un "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" [];
    un "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" [];
    un "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" [];
    un "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" [];
    un "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" [];

    (* cli/src/sandbox_setup.rs *)
    un "cli/src/sandbox_setup.rs" "parses_managed_user_identity" [];
    un "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" [];
    un "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" [];
    un "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" [];
    un "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" [];

    (* cli/src/wsl_paths.rs *)
    un "cli/src/wsl_paths.rs" "win_to_wsl_basic" [];
    un "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" [];

    (* cli/src/bin/logs_client.rs *)
    un "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" [];
    un "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" [];
    un "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" [];
    un "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" [];
    un "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" [];

    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    un "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend"
      [(Server_start, false, "MockServer::start"); (Mock_given, false, "method:GET"); (Matcher, false, "method:GET"); (Matcher, false, "path:/backend-api/wham/config/bundle"); (Matcher, false, "header:authorization"); (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "200"); (Template_new, false, "200"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "server"); (Server_uri, false, "server"); (Received_requests, false, "server"); (Server_verify, false, "server")];
    un "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" [];

    (* cli/src/debug_sandbox/pid_tracker.rs *)
    un "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" [];
    un "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" [];
    un "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" [];
    un "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" [];

    (* cli/src/desktop_app/mac.rs *)
    un "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" [];
    un "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" [];
    un "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" [];
    un "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" [];
    un "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" [];
    un "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" [];
    un "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" [];
    un "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" [];

    (* cli/src/desktop_app/windows.rs *)
    un "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" [];
    un "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" [];
    un "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" [];
    un "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path"
      [(Url_literal, false, "codex://threads")];
    un "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path"
      [(Url_literal, false, "codex://threads")];

    (* cli/src/doctor/auth_tests.rs *)
    un "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" [];

    (* cli/src/doctor/background.rs *)
    un "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" [];
    un "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" [];
    un "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" [];
    un "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" [];
    un "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" [];

    (* cli/src/doctor/desktop_tests.rs *)
    un "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" [];
    un "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" [];
    un "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" [];
    un "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" [];

    (* cli/src/doctor/disk_tests.rs *)
    un "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" [];
    un "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" [];
    un "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" [];
    un "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" [];

    (* cli/src/doctor/filesystem_paths_tests.rs *)
    un "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" [];
    un "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" [];
    un "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" [];
    un "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" [];
    un "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" [];
    un "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" [];

    (* cli/src/doctor/git.rs *)
    un "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" [];
    un "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" [];

    (* cli/src/doctor/network_tests.rs *)
    un "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges"
      [(Server_start, false, "MockServer::start"); (Mock_given, false, "method:HEAD"); (Matcher, false, "method:HEAD"); (Respond_with, false, "407"); (Template_new, false, "407"); (Mount, false, "proxy"); (Server_uri, false, "proxy")];

    (* cli/src/doctor/output.rs *)
    un "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" [];
    un "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows"
      [(Url_literal, false, "https://learn.microsoft.com")];
    un "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" [];
    un "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" [];
    un "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" [];
    un "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" [];
    un "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" [];
    un "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" [];
    un "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" [];
    un "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" [];
    un "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" [];
    un "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" [];
    un "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" [];
    un "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls"
      [(Url_literal, true, "https://example.com"); (Url_literal, false, "https://example.com")];
    un "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments"
      [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    un "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" [];
    un "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics"
      [(Url_literal, true, "https://example.com:"); (Url_literal, false, "https://example.com:")];
    un "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" [];
    un "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" [];
    un "cli/src/doctor/output.rs" "render_human_report_can_emit_color" [];
    un "cli/src/doctor/output.rs" "copyable_items_use_check_status"
      [(Url_literal, false, "http://localhost:8080:"); (Url_literal, false, "https://example.com"); (Url_literal, false, "wss://example.com")];

    (* cli/src/doctor/progress.rs *)
    un "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" [];
    un "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" [];
    un "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" [];
    un "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" [];

    (* cli/src/doctor/sandbox_tests.rs *)
    un "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" [];
    un "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" [];
    un "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" [];
    un "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" [];

    (* cli/src/doctor/security_tests.rs *)
    un "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" [];
    un "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" [];
    un "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" [];
    un "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" [];
    un "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" [];
    un "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" [];

    (* cli/src/doctor/system.rs *)
    un "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" [];
    un "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" [];

    (* cli/src/doctor/thread_inventory.rs *)
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" [];
    un "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" [];
    un "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" [];
    un "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" [];

    (* cli/src/doctor/title.rs *)
    un "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" [];
    un "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" [];
    un "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" [];
    un "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" [];
    un "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" [];
    un "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" [];
    un "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" [];
    un "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" [];

    (* cli/src/doctor/updates.rs *)
    un "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses"
      [(Server_start, false, "MockServer::start"); (Template_new, false, "200"); (Response_builder, false, "set_body_json"); (Template_new, false, "200"); (Response_builder, false, "set_body_string"); (Template_new, false, "503"); (Template_new, false, "407"); (Template_new, false, "302"); (Response_builder, false, "insert_header:Location"); (Server_uri, false, "server"); (Template_new, false, "200"); (Response_builder, false, "set_delay:secs:6"); (Template_new, false, "200"); (Response_builder, false, "set_body_bytes"); (Mock_given, false, "method:GET"); (Matcher, false, "method:GET"); (Matcher, false, "path:format"); (Respond_with, false, "dynamic:response"); (Mount, false, "server"); (Server_uri, false, "server")];
    un "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" [];
    un "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" [];
    un "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" [];
    un "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" [];
    un "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" [];

    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    un "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" [];

    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    un "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" [];
    un "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" [];
    un "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" [];

    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    un "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" [];
    un "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" [];
    un "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" [];
    un "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" [];
    un "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" [];

    (* exec/src/cli_tests.rs *)
    un "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread"
      [(Url_literal, false, "unix://")];
    un "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" [];
    un "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" [];
    un "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" [];
    un "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" [];
    un "exec/src/cli_tests.rs" "parses_config_isolation_flags" [];
    un "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" [];
    un "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" [];
    un "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" [];
    un "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" [];
    un "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork"
      [(Url_literal, false, "unix://")];
    un "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" [];
    un "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" [];
    un "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt"
      [(Url_literal, false, "unix://")];

    (* exec/src/event_processor_with_human_output_tests.rs *)
    un "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" [];
    un "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" [];

    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    un "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" [];
    un "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" [];
    un "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" [];
    un "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" [];

    (* exec/src/lib_tests.rs *)
    un "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" [];
    un "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" [];
    un "exec/src/lib_tests.rs" "builds_uncommitted_review_request" [];
    un "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" [];
    un "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" [];
    un "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" [];
    un "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" [];
    un "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" [];
    un "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" [];
    un "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" [];
    un "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" [];
    un "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" [];
    un "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" [];
    un "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" [];
    un "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" [];
    un "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" [];
    un "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" [];
    un "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" [];
    un "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" [];
    un "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" [];
    un "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" [];
    un "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" [];
    un "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" [];
    un "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" [];
    un "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" [];
    un "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" [];
    un "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" [];
    un "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" [];
    un "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" [];
    un "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" [];
    un "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" [];
    un "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" [];
    un "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" [];

    (* exec/src/main_tests.rs *)
    un "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" [];
    un "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" [];

    (* exec/src/remote_tests.rs *)
    un "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" [];

    (* arg0/src/janitor_tests.rs *)
    un "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" [];
    un "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" [];
    un "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" [];

    (* arg0/src/lib.rs *)
    un "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" [];
    un "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" [];
    un "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" [];
    un "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" [];
    un "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" [];
    un "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" [];
    un "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" [];
    un "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" [];
    un "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" [];
    un "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" [];
    un "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" [];
  ]

let unit_network_case_count = List.length unit_network_cases

let key file name = file ^ "\000" ^ name

let row_keys =
  List.sort String.compare
    (List.map (fun c -> key c.un_file c.un_name)
       unit_network_cases)

let all_entries =
  List.concat_map (fun c -> c.un_entries) unit_network_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.un_entries)
       unit_network_cases)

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
               c.un_entries)
           kinds)
       unit_network_cases)

let area_of file =
  match String.split_on_char '/' file with
  | area :: _ -> area
  | [] -> ""

let area_entries area =
  List.fold_left
    (fun acc c ->
      acc
      + if area_of c.un_file = area then
          List.length c.un_entries
        else 0)
    0 unit_network_cases

let area_cases area =
  List.length
    (List.filter
       (fun c ->
         area_of c.un_file = area && c.un_entries <> [])
       unit_network_cases)

let has_prefix prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let scheme_count scheme =
  List.length
    (List.filter
       (fun (k, _, d) ->
         k = Url_literal && has_prefix (scheme ^ "://") d)
       all_entries)

let contains_char ch s = String.exists (fun c -> c = ch) s

let unit_network_goldens_check () =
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
    ( "447 unit network rows, set equals assertion \
       registry",
      unit_network_case_count = 447
      && row_keys = registry_keys );
    ( "216 entries in 61 cases, 386 without",
      List.length all_entries = 216
      && List.length
           (List.filter
              (fun c -> c.un_entries <> [])
              unit_network_cases)
         = 61
      && List.length
           (List.filter
              (fun c -> c.un_entries = [])
              unit_network_cases)
         = 386 );
    ( "213 cli, 3 exec, 0 arg0 entries",
      area_entries "cli" = 213
      && area_entries "exec" = 3
      && area_entries "arg0" = 0 );
    ( "58 cli, 3 exec, 0 arg0 cases with entries",
      area_cases "cli" = 58 && area_cases "exec" = 3
      && area_cases "arg0" = 0 );
    ( "max 20 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.un_entries))
        0 unit_network_cases
      = 20 );
    ( "47 cases carry Url_literal entries alone",
      List.length
        (List.filter
           (fun c ->
             c.un_entries <> []
             && List.for_all
                  (fun (k, _, _) -> k = Url_literal)
                  c.un_entries)
           unit_network_cases)
      = 47 );
    ( "4 server starts, given/respond/mount equal",
      kind_count Server_start = 4
      && kind_cases Server_start = 4
      && flagged_count Server_start = 1
      && kind_count Mock_given = 4
      && kind_count Respond_with = 4
      && kind_count Mount = 4
      && detail_count Mount "server" = 3
      && detail_count Mount "proxy" = 1
      && cases_with [ Mock_given; Respond_with; Mount ]
         = 4 );
    ( "8 matchers in 4 cases, 1 qualified",
      kind_count Matcher = 8 && kind_cases Matcher = 4
      && flagged_count Matcher = 1
      && detail_count Matcher "method:GET" = 2
      && detail_count Matcher "method:HEAD" = 1
      && detail_count Matcher "any" = 1
      && detail_count Matcher "header:authorization" = 1
      && detail_count Matcher "path:format" = 1 );
    ( "10 templates in 4 cases, 200 x5, 407 x2",
      kind_count Template_new = 10
      && kind_cases Template_new = 4
      && flagged_count Template_new = 1
      && detail_count Template_new "200" = 5
      && detail_count Template_new "407" = 2
      && detail_count Respond_with "dynamic:response" = 1 );
    ( "6 response builders in 2 cases",
      kind_count Response_builder = 6
      && kind_cases Response_builder = 2
      && detail_count Response_builder "set_body_json" = 2
      && detail_count Response_builder
           "insert_header:Location"
         = 1
      && detail_count Response_builder "set_delay:secs:6"
         = 1 );
    ( "1 mock expect, 2 received, 1 verify, 5 uri",
      kind_count Mock_expect = 1
      && detail_count Mock_expect "1" = 1
      && kind_count Received_requests = 2
      && kind_count Server_verify = 1
      && kind_count Server_uri = 5
      && kind_cases Server_uri = 4
      && detail_count Server_uri "proxy" = 1 );
    ( "9 binds in 9 cases, all 127.0.0.1:0",
      kind_count Socket_bind = 9
      && kind_cases Socket_bind = 9
      && flagged_count Socket_bind = 4
      && detail_count Socket_bind "bare:127.0.0.1:0" = 5
      && detail_count Socket_bind "std:127.0.0.1:0" = 3
      && detail_count Socket_bind "tokio:127.0.0.1:0" = 1
      && kind_count Socket_local_addr = 9
      && cases_with [ Socket_bind; Socket_local_addr ]
         = 9 );
    ( "8 accepts in 7 cases, 4 no-connect proofs",
      kind_count Socket_accept = 8
      && kind_cases Socket_accept = 7
      && flagged_count Socket_accept = 4
      && kind_count Socket_configure = 4
      && flagged_count Socket_configure = 4
      && cases_with [ Socket_configure; Socket_accept ]
         = 4 );
    ( "4 respond_once, 5 socket io, 2 client requests",
      kind_count Respond_once = 4
      && kind_cases Respond_once = 2
      && kind_count Socket_io = 5
      && kind_cases Socket_io = 2
      && flagged_count Socket_io = 2
      && detail_count Socket_io "read_line" = 2
      && kind_count Client_request = 2
      && cases_with [ Client_request; Socket_accept ] = 2 );
    ( "8 raw HTTP in 4 cases, 6 byte responses",
      kind_count Raw_http = 8 && kind_cases Raw_http = 4
      && flagged_count Raw_http = 6
      && detail_count Raw_http "response:404" = 3
      && detail_count Raw_http "response:405" = 2
      && detail_count Raw_http "request:HEAD" = 1
      && detail_count Raw_http "request:GET" = 1
      && cases_with [ Raw_http; Socket_bind ] = 4 );
    ( "3 status codes in 1 case",
      kind_count Status_code = 3
      && kind_cases Status_code = 1
      && detail_count Status_code "FORBIDDEN" = 1
      && detail_count Status_code "UNAUTHORIZED" = 1
      && detail_count Status_code "NOT_FOUND" = 1 );
    ( "115 URL literals in 57 cases, 11 userinfo",
      kind_count Url_literal = 115
      && kind_cases Url_literal = 57
      && flagged_count Url_literal = 11
      && detail_count Url_literal "https://example.com"
         = 20
      && detail_count Url_literal "unix://" = 7
      && detail_count Url_literal "https://chatgpt.com"
         = 7
      && detail_count Url_literal "http://{addr}" = 4 );
    ( "URL schemes https 65, unix 14, http 12, ws 11",
      scheme_count "https" = 65
      && scheme_count "unix" = 14
      && scheme_count "http" = 12
      && scheme_count "ws" = 11
      && scheme_count "wss" = 8
      && scheme_count "stdio" = 2
      && scheme_count "codex" = 2
      && scheme_count "ftp" = 1 );
    ( "39 distinct URL authorities",
      List.length
        (List.sort_uniq String.compare
           (List.filter_map
              (fun (k, _, d) ->
                if k = Url_literal then Some d else None)
              all_entries))
      = 39 );
    ( "cross-kind overlaps pinned",
      cases_with [ Socket_bind; Url_literal ] = 9
      && cases_with [ Server_start; Server_uri ] = 4
      && cases_with [ Received_requests; Mount ] = 2
      && cases_with [ Status_code; Url_literal ] = 1
      && cases_with [ Client_request; Url_literal ] = 2 );
    ( "detail shapes bounded, no userinfo copied",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 47
          && String.for_all
               (fun ch -> ch >= ' ' && ch <= '~')
               d
          && not (contains_char '@' d))
        all_entries );
  ]
