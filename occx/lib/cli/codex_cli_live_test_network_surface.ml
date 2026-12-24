(* Cli completeness deepening round 14: doctor /
   integration / exec live-test network / mock-server
   surface (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   5-10 pinned what the 424 live cases (doctor 18 +
   integration 270 + exec 136) feed the binary, the
   output and exit status they expect, the on-disk
   state they seed, the JSON they navigate and how
   they launch/await/tear down processes, but not the
   network peer each case stands up opposite the
   binary: the mock HTTP/SSE server it starts, the
   request matchers and response templates it mounts,
   the call counts it demands, the received requests
   it inspects, the raw sockets it binds/connects,
   and the URL / raw-HTTP literals it embeds.  Round
   5 pinned only the literal method/path/status of
   wiremock stimulus; this module transcribes the
   whole network surface 1:1 per case, in body order,
   re-extracted independently from the upstream
   bodies anchored by the round-2 registry spans
   (string/comment/raw-string aware; the extracted
   (file, name) set equals the round-2 registry
   exactly, 424 cases, no duplicates): 1,426 entries
   in 169 cases (doctor 43 in 5, integration 825 in
   91, exec 558 in 73; max 47 in exec_bootstrap_
   rejects_redirected_oauth_and_cloud_policy); the
   other 255 cases (13/179/63) talk to no in-body
   network peer, driving any server wholly through
   shared helpers/fixtures.  The bool is the module-
   qualified spelling (responses:: / wiremock:: /
   std::os::unix::net:: prefix) where one exists.
   Header/query keys and URL hosts are transcribed;
   header values, bodies, paths and query values are
   not, so no fixture credential wording enters.

   - Server_start 99 in 90 cases (doctor 3,
     integration 26, exec 70): responses::start_
     mock_server 36, MockServer::start 26,
     responses::start_sse_server 23, bare start_
     mock_server 8 / start_sse_server 3, wiremock::
     MockServer::start 1, MockServer::builder 1,
     start_streaming_sse_server 1; 60 qualified.
   - Raw sockets: Socket_bind 13 in 13 (TcpListener
     on literal 127.0.0.1:0 x9, on tuple (LOOPBACK,
     0) x2, UnixListener on socket_path x2),
     Socket_connect 8 in 7 (TcpStream tuple literal
     127.0.0.1 x2, tuple callback_host, connect_
     timeout on listen_addr, UnixStream::connect
     updater_socket/target, UnixStream::pair 2),
     Socket_accept 11 in 7 (listener 10, proxy 1),
     Socket_handshake 8 in 3 (accept_hdr_async 3,
     accept_async 2, connect_async 2, one websocket
     .send(Message::Text)), Socket_local_addr 11 in
     11 (listener 10, proxy 1).  Zero census:
     reqwest, hyper, UdpSocket, peer_addr.
   - Wiremock construction: Mock_given 84 in 43
     (Mock::given 80, wiremock::Mock::given 4) and
     Respond_with 84 in the same 43, equal in every
     case; respond heads are ResponseTemplate::new
     67 + wiremock:: 4, closure:move 9, closure 1
     and 3 bindings.  Mount 85 in 43 (mount 78,
     mount_as_scoped 7 on fixture.server 4 / server
     3; fixture.server 27 and server 24 lead): one
     more than Mock_given because exec_bootstrap_
     rejects_redirected_oauth_and_cloud_policy
     mounts the same mock in both if/else branches.
   - Matcher 170 in 46: path 80, method 53,
     header:<key> 19 (authorization 8, chatgpt-
     account-id 5, Authorization/Originator 2,
     host and x-openai-internal-codex-residency 1),
     body_partial_json 6, query_param:<key> 5
     (scope 3), body_string_contains 3, header_
     regex:authorization 2, any 1, closure 1 (the
     .and(|request: &wiremock::Request| ..) arm);
     9 wiremock::matchers::-qualified (path 5,
     method 2, any/body_string_contains 1).  The
     170 decompose as 84 given heads + 82 .and
     matchers + 4 header matchers handed to
     mount_sse_once_match; the 4 .and(contains(..))
     stdout predicates are not matchers, excluded.
     Zero census: path_regex, body_string,
     header_exists.
   - Template_new 87 in 45 (81 + 6 wiremock::; 71
     feed respond_with directly, 16 are bound
     first) and Response_builder 70 in 36:
     set_body_json 58, set_body_bytes 3, set_body_
     string 3, insert_header:location 3,
     insert_header:WWW-Authenticate 2, set_delay:
     Duration::from_secs 1.  Zero census:
     set_body_raw, append_header, set_status_code.
   - Mount_helper 86 in 73 (exec 78 in 67,
     integration 8 in 6, doctor none; 56 responses::
     qualified): mount_sse_once 39, mount_exec_
     responses 17, mount_sse_sequence 12, mount_
     sse_once_match 9, fixture.mount_resource_
     metadata 3, fixture.mount_oauth 1 and five
     singletons (mount_workspace_routing, mount_
     response_once, mount_response_handler, mount_
     response_sequence, mount_function_call_agent_
     response).
   - Mock_expect 42 in 26, the wiremock call-count
     expectations round 4 corrected out of the
     .expect idiom count, now first-class: 1 x25,
     2 x6, 1.. x5, 0 x4, 3.. x1, catalog_fetches
     x1.  Mock_priority 8 in 6: with_priority:1 x5,
     up_to_n_times:1 x2, named:format! x1.
   - Server_verify 15 in 15 (server 7, fixture.
     server 6, policy_server/origin 1) and Server_
     reset 7 in 7, every reset on fixture.server.
     Received_requests 33 in 27 (fixture.server 9,
     server 8, registry/collector/fixture.requests
     3, proxy 2, responses::received_responses_
     requests 2, 3 singletons); Requests_query 42
     in 32 (exec 40 in 31): single_request 22,
     requests 16, last_request 4, receivers
     response_mock/response/mock-led.
   - Request_inspect 146 in 70: uri:<server> 74
     (server 38, fixture.server 10, proxy 6,
     registry 5, collector/oauth_server 3, origin/
     destination/mcp 2, auth_api/model/policy_
     server 1), url.path:request 19 + url.query_
     pairs 3, body_json 24 (chain 17, request 6,
     child 1), body:request 5, method:request 4,
     headers 9 by access form (index:authorization
     2, get/get_all/contains_key/method and index
     x-codex-turn-metadata / x-codex-inference-
     call-id), header:authorization 1, message_
     input_texts:user 5 / :developer 2.
   - Sse_event 178 in 48 (exec 171 in 46,
     integration 7 in 2, doctor none; 137 responses::
     qualified): sse 46, ev_completed 42, ev_
     assistant_message 25, ev_response_created 23,
     sse_completed 20, ev_apply_patch_custom_tool_
     call 7, ev_function_call and ev_function_call_
     with_namespace 3, ev_exec_command_call_with_
     args and ev_completed_with_tokens 2, 4
     singletons -- the mock Responses-API event
     vocabulary each case scripts.
   - Url_literal 125 in 63, detail scheme://host
     verbatim (43 distinct, longest 36; path, query
     and userinfo never copied, and no literal
     carries userinfo): https 45, ws 34, http 30,
     unix 9, wss 4, env 2, stdio 1; hosts are
     example-shaped 46, loopback 37 (127.0.0.1 /
     localhost, ports 0/1/9/1234/4512/8765/9999),
     empty 14 (bare scheme prefixes), dynamic
     {..} 14, .invalid 10, other 4 (chatgpt.com,
     github.com, env://build x2).  Occurrences
     inside config-blob strings count where spelled.
   - Raw_http 14 in 6: request:GET 7 (hand-written
     request lines over raw sockets) and response
     status lines HTTP/1.1 200 x4, HTTP/1.0 200,
     HTTP/1.1 503, HTTP/1.1 401.  The 3 GET http://
     request-line assertions carry both a Raw_http
     and a Url_literal entry, as spelled.

   Goldens cross-check the row set against the
   round-2 live registry (exact set equality), pin
   every aggregate and per-domain split, the given/
   respond/mount identities, cross-kind overlaps
   and detail shapes.  Nothing here opens a socket
   or a server; live replay of the 424 stays with
   the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (network-surface data is upstream semantics
   copied 1:1; header values, bodies and URL paths
   deliberately not copied). *)

type network_kind =
  | Server_start
  | Socket_bind
  | Socket_connect
  | Socket_accept
  | Socket_handshake
  | Socket_local_addr
  | Mock_given
  | Matcher
  | Respond_with
  | Template_new
  | Response_builder
  | Mount
  | Mount_helper
  | Mock_expect
  | Mock_priority
  | Server_verify
  | Server_reset
  | Received_requests
  | Requests_query
  | Request_inspect
  | Sse_event
  | Url_literal
  | Raw_http

type live_network_case = {
  ln_file : string;
  ln_name : string;
  ln_entries : (network_kind * bool * string) list;
      (* kind, module-qualified spelling, detail
         (spelling / receiver / matcher / key / host),
         in body order *)
}

let ln file name entries =
  { ln_file = file; ln_name = name; ln_entries = entries }

let live_network_cases =
  [
    (* cli/tests/app_server.rs *)
    ln "cli/tests/app_server.rs" "strict_config_rejects_unknown_config_fields_for_app_server" [];
    ln "cli/tests/app_server.rs" "startup_helpers_report_unknown_overrides_as_json" [];
    ln "cli/tests/app_server.rs" "app_server_preserves_config_overrides_across_subcommand" [];
    ln "cli/tests/app_server.rs" "agents_accept_interactive_configuration_overrides" [];
    ln "cli/tests/app_server.rs" "agents_reject_inputs_that_cannot_be_applied" [(Url_literal, false, "ws://127.0.0.1:4512"); (Url_literal, false, "ws://127.0.0.1:4512"); (Url_literal, false, "ws://127.0.0.1:4512")];
    ln "cli/tests/app_server.rs" "app_server_respects_nonempty_log_filters_for_migration_warnings" [];
    ln "cli/tests/app_server.rs" "app_server_emits_json_info_events" [];
    ln "cli/tests/app_server.rs" "managed_daemon_rejects_the_server_login_method" [];
    ln "cli/tests/app_server.rs" "app_server_loads_the_catalog_relative_to_the_launch_directory" [];
    ln "cli/tests/app_server.rs" "app_server_selects_a_configured_model_provider" [(Url_literal, false, "https://example.invalid")];
    ln "cli/tests/app_server.rs" "app_server_uses_the_selected_credential_store_in_startup_config" [];
    ln "cli/tests/app_server.rs" "app_server_log_dir_is_relative_to_the_launch_directory" [];
    ln "cli/tests/app_server.rs" "app_server_warns_when_explicit_log_dir_is_a_file" [];
    ln "cli/tests/app_server.rs" "tui_without_daemon_explains_log_dir_paths_without_a_restart" [(Url_literal, false, "http://127.0.0.1:1")];
    ln "cli/tests/app_server.rs" "tui_groups_model_and_file_guidance_into_one_warning" [];
    ln "cli/tests/app_server.rs" "exec_explains_how_to_keep_the_same_paths" [];
    ln "cli/tests/app_server.rs" "app_server_keeps_sqlite_logs_in_overridden_sqlite_home" [];
    ln "cli/tests/app_server.rs" "app_server_preserves_the_existing_sqlite_logs_symlink" [];
    ln "cli/tests/app_server.rs" "print_startup_config_preserves_project_login_restrictions" [];
    ln "cli/tests/app_server.rs" "print_startup_config_rejects_sign_out_with_environment_access_token" [];
    ln "cli/tests/app_server.rs" "print_startup_config_validates_configuration" [];
    ln "cli/tests/app_server.rs" "print_startup_config_is_independent_of_a_locked_history_database" [];
    (* cli/tests/app_server_daemon.rs *)
    ln "cli/tests/app_server_daemon.rs" "managed_daemon_restarts_from_deleted_working_directory" [(Socket_connect, true, "UnixStream.connect:updater_socket")];
    ln "cli/tests/app_server_daemon.rs" "bootstrap_updater_is_ready_in_deep_codex_home" [(Socket_connect, true, "UnixStream.connect:target")];
    ln "cli/tests/app_server_daemon.rs" "bootstrap_reports_updater_bind_failure" [];
    ln "cli/tests/app_server_daemon.rs" "start_applies_feature_overrides_only_when_launching" [];
    ln "cli/tests/app_server_daemon.rs" "explicit_restart_applies_feature_overrides_and_preserves_saved_settings" [];
    ln "cli/tests/app_server_daemon.rs" "managed_identity_survives_locale_and_timezone_changes" [];
    ln "cli/tests/app_server_daemon.rs" "package_ownership_check_does_not_start_an_updater" [];
    ln "cli/tests/app_server_daemon.rs" "managed_starts_ensure_one_updater_and_recover_a_missing_one" [];
    ln "cli/tests/app_server_daemon.rs" "managed_start_succeeds_when_updater_record_is_invalid" [];
    ln "cli/tests/app_server_daemon.rs" "wall_clock_shift_keeps_server_and_updater_managed" [];
    ln "cli/tests/app_server_daemon.rs" "managed_daemon_and_updater_start_with_busybox_ps" [];
    ln "cli/tests/app_server_daemon.rs" "managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" [];
    ln "cli/tests/app_server_daemon.rs" "restart_applies_saved_updater_preference" [];
    ln "cli/tests/app_server_daemon.rs" "unmanaged_app_server_does_not_launch_updater" [(Url_literal, false, "unix://")];
    ln "cli/tests/app_server_daemon.rs" "manual_update_rejects_an_unowned_installation" [];
    (* cli/tests/app_server_daemon/package.rs *)
    ln "cli/tests/app_server_daemon/package.rs" "packaged_daemon_start_and_explicit_replacement" [];
    ln "cli/tests/app_server_daemon/package.rs" "packaged_daemon_restart_seeds_local_package" [];
    ln "cli/tests/app_server_daemon/package.rs" "packaged_daemon_bootstrap_seeds_local_package" [];
    ln "cli/tests/app_server_daemon/package.rs" "packaged_daemon_explicit_replacement_migrates_running_legacy" [];
    (* cli/tests/app_server_daemon_windows.rs *)
    ln "cli/tests/app_server_daemon_windows.rs" "winget_package_starts_and_reselects_daemon" [];
    (* cli/tests/app_server_proxy.rs *)
    ln "cli/tests/app_server_proxy.rs" "pipes_stdin_and_stdout_through_socket" [(Socket_bind, false, "UnixListener:socket_path"); (Socket_accept, false, "listener")];
    (* cli/tests/arg0_dispatch.rs *)
    ln "cli/tests/arg0_dispatch.rs" "fd_launch_dispatches_to_linux_sandbox" [];
    (* cli/tests/cloud_config.rs *)
    ln "cli/tests/cloud_config.rs" "list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" [(Server_verify, false, "fixture.server")];
    ln "cli/tests/cloud_config.rs" "login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" [(Request_inspect, false, "uri:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "insert_header:WWW-Authenticate"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Request_inspect, false, "uri:fixture.server"); (Mount, false, "mount:fixture.server"); (Request_inspect, false, "uri:fixture.server"); (Request_inspect, false, "uri:fixture.server"); (Request_inspect, false, "uri:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "body_string_contains"); (Matcher, false, "body_string_contains"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Url_literal, false, "http://"); (Url_literal, false, "https://"); (Socket_connect, false, "TcpStream.connect:tuple:callback_host"); (Raw_http, false, "request:GET"); (Raw_http, false, "response:HTTP/1.1 200"); (Raw_http, false, "response:HTTP/1.0 200"); (Server_verify, false, "fixture.server")];
    ln "cli/tests/cloud_config.rs" "add_and_remove_preserve_cloud_managed_resources" [(Server_verify, false, "fixture.server")];
    ln "cli/tests/cloud_config.rs" "tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" [(Server_verify, false, "fixture.server")];
    ln "cli/tests/cloud_config.rs" "startup_config_loads_managed_policy_or_reports_cloud_failure" [(Request_inspect, false, "uri:fixture.server"); (Server_verify, false, "fixture.server")];
    ln "cli/tests/cloud_config.rs" "startup_config_sign_out_reloads_policy_without_starting_runtime" [(Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:x-openai-internal-codex-residency"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Request_inspect, false, "uri:fixture.server"); (Server_verify, false, "fixture.server")];
    ln "cli/tests/cloud_config.rs" "supplied_tokens_fetch_managed_policy_for_consumption_workspaces" [(Url_literal, false, "https://chatgpt.com"); (Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server")];
    ln "cli/tests/cloud_config.rs" "remote_exec_server_loads_cloud_provider_with_chatgpt_auth" [];
    ln "cli/tests/cloud_config.rs" "remote_exec_server_api_key_skips_chatgpt_cloud_config" [];
    ln "cli/tests/cloud_config.rs" "remote_exec_server_cloud_policy_denies_registration" [];
    (* cli/tests/daemon_startup.rs *)
    ln "cli/tests/daemon_startup.rs" "auto_daemon_start_attaches_to_shared_server" [];
    ln "cli/tests/daemon_startup.rs" "terminal_resume_reports_the_native_executable_and_clears_on_quit" [];
    ln "cli/tests/daemon_startup.rs" "agents_can_offer_restart_for_managed_daemon" [];
    ln "cli/tests/daemon_startup.rs" "agents_no_daemon_uses_embedded_even_with_a_running_daemon" [];
    ln "cli/tests/daemon_startup.rs" "signed_out_custom_oss_provider_skips_a_running_daemon" [];
    ln "cli/tests/daemon_startup.rs" "signed_out_configured_oss_provider_skips_daemon_auto_start" [];
    ln "cli/tests/daemon_startup.rs" "agents_defers_launch_directory_trust_until_starting_a_task" [];
    ln "cli/tests/daemon_startup.rs" "agents_cancels_folder_consent_when_daemon_restarts" [];
    ln "cli/tests/daemon_startup.rs" "startup_folder_consent_explains_connection_loss" [];
    ln "cli/tests/daemon_startup.rs" "discovered_managed_daemon_can_restart_with_auto_start_disabled" [];
    ln "cli/tests/daemon_startup.rs" "incompatible_daemon_can_cancel" [];
    ln "cli/tests/daemon_startup.rs" "incompatible_daemon_can_run_embedded" [];
    ln "cli/tests/daemon_startup.rs" "incompatible_daemon_can_restart_with_confirmed_settings" [];
    ln "cli/tests/daemon_startup.rs" "fresh_daemon_requires_confirmation_to_disable_shared_features" [];
    ln "cli/tests/daemon_startup.rs" "stopped_daemon_requires_confirmation_to_disable_persisted_features" [];
    ln "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_resume_picker" [];
    ln "cli/tests/daemon_startup.rs" "missing_resume_prints_the_migration_hint_once_before_the_error" [];
    ln "cli/tests/daemon_startup.rs" "database_recovery_prints_the_migration_hint_once_before_the_error" [];
    ln "cli/tests/daemon_startup.rs" "add_dir_failure_prints_the_migration_hint_once_before_exiting" [];
    ln "cli/tests/daemon_startup.rs" "resume_picker_escape_preserves_approve_for_me" [];
    ln "cli/tests/daemon_startup.rs" "daemon_exclusion_survives_fork_picker" [];
    ln "cli/tests/daemon_startup.rs" "daemon_auto_start_preserves_bedrock_onboarding" [];
    ln "cli/tests/daemon_startup.rs" "elevated_local_tui_uses_embedded_without_starting_daemon" [];
    ln "cli/tests/daemon_startup.rs" "restrictive_launcher_uses_embedded_if_daemon_cannot_start" [];
    ln "cli/tests/daemon_startup.rs" "bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" [];
    (* cli/tests/daemon_telemetry.rs *)
    ln "cli/tests/daemon_telemetry.rs" "foreground_update_honors_metrics_exporter_and_reports_unconfirmed" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, true, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Received_requests, false, "server"); (Request_inspect, false, "body:request")];
    (* cli/tests/debug_clear_memories.rs *)
    ln "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_state_and_removes_memory_dir" [];
    ln "cli/tests/debug_clear_memories.rs" "debug_clear_memories_resets_memories_db_without_state_db" [];
    (* cli/tests/debug_models.rs *)
    ln "cli/tests/debug_models.rs" "debug_models_bundled_prints_json" [];
    ln "cli/tests/debug_models.rs" "debug_models_default_prints_json_without_auth" [];
    (* cli/tests/delete.rs *)
    ln "cli/tests/delete.rs" "missing_session_fails_before_delete_confirmation" [];
    (* cli/tests/doctor_enterprise_network.rs *)
    ln "cli/tests/doctor_enterprise_network.rs" "network_only_selects_checks_without_database_or_mcp_scans" [(Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "0"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Server_verify, false, "server")];
    ln "cli/tests/doctor_enterprise_network.rs" "network_only_reports_recoverable_config_warnings_and_effective_config" [];
    ln "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_does_not_guess_probe_targets" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:proxy"); (Request_inspect, false, "uri:proxy"); (Received_requests, false, "proxy")];
    ln "cli/tests/doctor_enterprise_network.rs" "network_only_human_output" [];
    ln "cli/tests/doctor_enterprise_network.rs" "network_only_config_failure_human_output" [];
    ln "cli/tests/doctor_enterprise_network.rs" "doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Server_verify, false, "server")];
    ln "cli/tests/doctor_enterprise_network.rs" "invalid_custom_ca_falls_back_to_system_roots" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "2"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Url_literal, false, "http://127.0.0.1:1"); (Url_literal, false, "http://127.0.0.1:1"); (Url_literal, false, "http://127.0.0.1:1"); (Url_literal, false, "http://127.0.0.1:1"); (Server_verify, false, "server")];
    ln "cli/tests/doctor_enterprise_network.rs" "doctor_reports_macos_system_proxy_configuration_and_policy" [];
    (* cli/tests/doctor_path_safety.rs *)
    ln "cli/tests/doctor_path_safety.rs" "startup_and_doctor_do_not_execute_path_helpers" [];
    ln "cli/tests/doctor_path_safety.rs" "non_interactive_dumb_terminal_preserves_other_doctor_failures" [];
    ln "cli/tests/doctor_path_safety.rs" "doctor_reports_failed_database_paths" [];
    ln "cli/tests/doctor_path_safety.rs" "doctor_redacts_failed_database_paths_in_json" [];
    ln "cli/tests/doctor_path_safety.rs" "doctor_reports_only_safe_config_error_metadata" [];
    ln "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_tui_mode" [];
    ln "cli/tests/doctor_path_safety.rs" "doctor_reports_configured_filesystem_paths" [];
    ln "cli/tests/doctor_path_safety.rs" "filesystem_probe_does_not_load_configuration" [];
    ln "cli/tests/doctor_path_safety.rs" "interactive_tmux_startup_does_not_execute_workspace_helpers" [];
    ln "cli/tests/doctor_path_safety.rs" "feedback_with_logs_does_not_execute_path_helpers" [(Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Url_literal, false, "http://{}"); (Socket_local_addr, false, "proxy"); (Socket_accept, false, "proxy"); (Raw_http, false, "response:HTTP/1.1 503")];
    (* cli/tests/exec_mcp_shutdown.rs *)
    ln "cli/tests/exec_mcp_shutdown.rs" "exec_cleans_up_stdio_mcp_grandchildren" [(Sse_event, true, "sse_completed"); (Sse_event, true, "sse_failed"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Request_inspect, false, "uri:server"); (Requests_query, false, "requests:mock"); (Requests_query, false, "single_request:mock"); (Socket_accept, false, "listener")];
    (* cli/tests/exec_server.rs *)
    ln "cli/tests/exec_server.rs" "strict_config_rejects_unknown_config_fields_for_exec_server" [(Url_literal, false, "http://127.0.0.1:0")];
    ln "cli/tests/exec_server.rs" "local_exec_server_ignores_invalid_config_without_strict_config" [];
    ln "cli/tests/exec_server.rs" "local_exec_server_projects_global_mxc_preference" [];
    ln "cli/tests/exec_server.rs" "local_exec_server_accepts_concurrent_requests_flag" [];
    ln "cli/tests/exec_server.rs" "local_exec_server_allows_disabled_parent_lifetime_environment_variable" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_pat_follows_stored_rotation" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_pat_rejects_account_switch" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_pat_stops_using_removed_credentials" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_pat_reuses_metadata_during_authapi_outage" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_outage" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_pat_recovers_after_replacement_metadata_timeout" [];
    ln "cli/tests/exec_server.rs" "remote_exec_server_gracefully_stops_when_parent_stdin_closes" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mount, false, "mount:collector"); (Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Url_literal, false, "ws://{}"); (Socket_local_addr, false, "listener"); (Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:registry"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:registry"); (Request_inspect, false, "uri:collector"); (Request_inspect, false, "uri:registry"); (Received_requests, false, "registry"); (Request_inspect, false, "url.path:request"); (Received_requests, false, "collector"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "body:request")];
    ln "cli/tests/exec_server.rs" "forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" [(Url_literal, false, "https://registry.example"); (Url_literal, false, "ws://127.0.0.1:8765")];
    ln "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" [(Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Url_literal, false, "ws://{}"); (Socket_local_addr, false, "listener"); (Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_priority, false, "with_priority:1"); (Mock_priority, false, "up_to_n_times:1"); (Mock_expect, false, "1"); (Mount, false, "mount:registry"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "closure:move"); (Request_inspect, false, "headers:get:authorization"); (Mount, false, "mount:registry"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:registry"); (Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:collector"); (Request_inspect, false, "uri:registry"); (Socket_accept, false, "listener"); (Socket_handshake, false, "accept_hdr_async"); (Request_inspect, false, "headers:method"); (Received_requests, false, "registry"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "headers:index:authorization"); (Request_inspect, false, "headers:get_all:authorization"); (Request_inspect, false, "headers:contains_key:<dynamic>"); (Socket_accept, false, "listener"); (Socket_handshake, false, "accept_hdr_async"); (Received_requests, false, "collector")];
    ln "cli/tests/exec_server.rs" "remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:registry"); (Received_requests, false, "registry")];
    ln "cli/tests/exec_server.rs" "local_exec_server_flushes_telemetry_on_stdio_disconnect" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mount, false, "mount:collector"); (Request_inspect, false, "uri:collector"); (Received_requests, false, "collector"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "body:request")];
    ln "cli/tests/exec_server.rs" "local_exec_server_exits_successfully_on_sigterm" [(Url_literal, false, "ws://127.0.0.1:0"); (Url_literal, false, "ws://127.0.0.1:"); (Url_literal, false, "ws://"); (Url_literal, false, "ws://"); (Socket_connect, false, "TcpStream.connect_timeout:listen_addr"); (Raw_http, false, "request:GET"); (Raw_http, false, "response:HTTP/1.1 200")];
    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    ln "cli/tests/exec_server/auth_refresh_tests.rs" "executor_startup_rejects_agent_identity_before_cloud_config" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, true, "any"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "0"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server"); (Server_verify, false, "server")];
    ln "cli/tests/exec_server/auth_refresh_tests.rs" "noise_executor_refreshes_on_401_and_reloads_rotated_credentials" [(Server_start, false, "MockServer::start"); (Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:registry"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "1"); (Mount, false, "mount:registry"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Url_literal, false, "ws://{}"); (Socket_local_addr, false, "listener"); (Mock_priority, false, "with_priority:1"); (Mock_priority, false, "up_to_n_times:1"); (Mock_expect, false, "1"); (Mount, false, "mount:registry"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "0"); (Mount, false, "mount:registry"); (Request_inspect, false, "uri:registry"); (Request_inspect, false, "uri:registry"); (Socket_accept, false, "listener"); (Socket_handshake, false, "accept_async"); (Socket_accept, false, "listener"); (Socket_handshake, false, "accept_hdr_async"); (Socket_accept, false, "listener"); (Socket_handshake, false, "accept_async")];
    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    ln "cli/tests/exec_server/pid_namespace_tests.rs" "pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" [];
    (* cli/tests/exec_server_websocket_auth.rs *)
    ln "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_gates_rpc_connections" [(Url_literal, false, "ws://127.0.0.1:0"); (Url_literal, false, "ws://"); (Socket_handshake, false, "connect_async"); (Socket_handshake, false, "connect_async"); (Socket_handshake, false, "websocket.send:Message::Text")];
    ln "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_inapplicable_transports" [(Url_literal, false, "stdio://"); (Url_literal, false, "https://registry.example"); (Url_literal, false, "ws://127.0.0.1:1234"); (Url_literal, false, "https://registry.example")];
    ln "cli/tests/exec_server_websocket_auth.rs" "exec_server_websocket_auth_rejects_invalid_configuration" [];
    ln "cli/tests/exec_server_websocket_auth.rs" "app_server_executor_auth_supports_tokens_and_legacy_configuration" [(Url_literal, false, "ws://127.0.0.1:0"); (Url_literal, false, "ws://")];
    (* cli/tests/execpolicy.rs *)
    ln "cli/tests/execpolicy.rs" "execpolicy_check_matches_expected_json" [];
    ln "cli/tests/execpolicy.rs" "execpolicy_check_includes_justification_when_present" [];
    (* cli/tests/features.rs *)
    ln "cli/tests/features.rs" "reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" [];
    ln "cli/tests/features.rs" "config_overrides_reject_new_fields_even_without_strict_config" [];
    ln "cli/tests/features.rs" "mcp_list_reports_invalid_keybinding_reason" [];
    ln "cli/tests/features.rs" "interactive_validates_config_before_requiring_terminal" [];
    ln "cli/tests/features.rs" "interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" [(Url_literal, false, "ws://127.0.0.1:4512")];
    ln "cli/tests/features.rs" "features_enable_writes_feature_flag_to_config" [];
    ln "cli/tests/features.rs" "features_disable_writes_feature_flag_to_config" [];
    ln "cli/tests/features.rs" "features_enable_under_development_feature_prints_warning" [];
    ln "cli/tests/features.rs" "features_list_is_sorted_alphabetically_by_feature_name" [];
    ln "cli/tests/features.rs" "features_list_honors_cloud_managed_feature_requirements" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Server_verify, false, "server")];
    ln "cli/tests/features.rs" "cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" [];
    ln "cli/tests/features.rs" "cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" [];
    ln "cli/tests/features.rs" "cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" [];
    ln "cli/tests/features.rs" "cloud_resume_rejects_include_non_interactive_before_connecting" [];
    ln "cli/tests/features.rs" "cloud_launch_rejects_unsupported_execution_settings_before_connecting" [];
    ln "cli/tests/features.rs" "remote_start_rejects_add_dir_before_connecting" [(Url_literal, false, "ws://127.0.0.1:1")];
    ln "cli/tests/features.rs" "remote_start_rejects_writable_root_overrides_before_connecting" [(Url_literal, false, "ws://127.0.0.1:1")];
    ln "cli/tests/features.rs" "remote_start_allows_network_access_overrides_before_requiring_terminal" [(Url_literal, false, "ws://127.0.0.1:1")];
    ln "cli/tests/features.rs" "no_daemon_rejects_queue_and_explicit_remote_targets" [(Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999"); (Url_literal, false, "ws://localhost:9999")];
    (* cli/tests/login.rs *)
    ln "cli/tests/login.rs" "git_credential_advertises_authtype_before_login" [];
    ln "cli/tests/login.rs" "git_credential_reads_only_the_first_record" [];
    ln "cli/tests/login.rs" "git_credential_declines_personal_access_tokens_without_a_lookup" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:auth_api"); (Received_requests, false, "auth_api")];
    ln "cli/tests/login.rs" "login_with_api_key_reads_stdin_and_writes_auth_json" [];
    ln "cli/tests/login.rs" "api_key_auth_commands_work_when_log_dir_is_unavailable" [];
    ln "cli/tests/login.rs" "login_status_reports_auth_storage_errors" [];
    ln "cli/tests/login.rs" "login_status_validates_configured_workload_identity" [];
    ln "cli/tests/login.rs" "login_status_explains_unsupported_workload_identity_routing" [(Url_literal, false, "https://example.invalid")];
    ln "cli/tests/login.rs" "logout_clears_only_the_selected_bedrock_provider" [(Url_literal, false, "https://mantle.example.com"); (Url_literal, false, "https://runtime.example.com")];
    ln "cli/tests/login.rs" "logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Url_literal, false, "https://idp.example"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server")];
    ln "cli/tests/login.rs" "logout_survives_enterprise_cleanup_failure_with_xaa_disabled" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Url_literal, false, "https://inactive-idp.example"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "2"); (Mount, false, "mount:server"); (Url_literal, false, "https://idp.example"); (Url_literal, false, "https://resource.example"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server")];
    ln "cli/tests/login.rs" "login_with_access_token_rejects_invalid_jwt" [];
    ln "cli/tests/login.rs" "debug_prompt_input_follows_authenticated_attribution_setting" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "2"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Server_verify, false, "server")];
    ln "cli/tests/login.rs" "device_login_revokes_existing_auth_before_requesting_new_tokens" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Received_requests, false, "server"); (Request_inspect, false, "url.path:request")];
    (* cli/tests/marketplace_add.rs *)
    ln "cli/tests/marketplace_add.rs" "marketplace_add_git_source_cleans_staging_after_failures" [(Url_literal, false, "https://example.com")];
    ln "cli/tests/marketplace_add.rs" "marketplace_add_local_directory_source" [];
    ln "cli/tests/marketplace_add.rs" "marketplace_add_json_prints_add_outcome" [];
    ln "cli/tests/marketplace_add.rs" "marketplace_add_rejects_local_manifest_file_source" [];
    ln "cli/tests/marketplace_add.rs" "marketplace_add_rejects_sparse_for_local_directory_source" [];
    (* cli/tests/marketplace_remove.rs *)
    ln "cli/tests/marketplace_remove.rs" "marketplace_remove_deletes_config_and_installed_root" [];
    ln "cli/tests/marketplace_remove.rs" "marketplace_remove_json_prints_remove_outcome" [];
    ln "cli/tests/marketplace_remove.rs" "marketplace_remove_rejects_unknown_marketplace" [];
    ln "cli/tests/marketplace_remove.rs" "marketplace_remove_preserves_marketplace_referenced_by_session_config" [];
    (* cli/tests/marketplace_upgrade.rs *)
    ln "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_runs_under_plugin" [];
    ln "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_json_prints_upgrade_outcome" [];
    ln "cli/tests/marketplace_upgrade.rs" "marketplace_upgrade_no_longer_runs_at_top_level" [];
    (* cli/tests/mcp_add_remove.rs *)
    ln "cli/tests/mcp_add_remove.rs" "add_and_remove_server_updates_global_config" [];
    ln "cli/tests/mcp_add_remove.rs" "npm_server_names_round_trip_through_cli" [];
    ln "cli/tests/mcp_add_remove.rs" "disabled_oauth_store_skips_local_login_and_reports_skipped_logout" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server"); (Mount, false, "mount:server"); (Received_requests, false, "server"); (Url_literal, false, "http://127.0.0.1")];
    ln "cli/tests/mcp_add_remove.rs" "add_and_login_discover_oauth_through_configured_http_proxy" [(Server_start, false, "MockServer::start"); (Url_literal, false, "http://cli-mcp.invalid"); (Url_literal, false, "http://cli-mcp.invalid"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "insert_header:WWW-Authenticate"); (Mount, false, "mount:proxy"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:proxy"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:proxy"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mount, false, "mount:proxy"); (Request_inspect, false, "uri:proxy"); (Request_inspect, false, "uri:proxy"); (Url_literal, false, "http://cli-mcp.invalid"); (Request_inspect, false, "uri:proxy"); (Request_inspect, false, "uri:proxy"); (Received_requests, false, "proxy"); (Request_inspect, false, "method:request"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "headers:get:x-gateway")];
    ln "cli/tests/mcp_add_remove.rs" "profile_mcp_reports_legacy_profile_migration" [];
    ln "cli/tests/mcp_add_remove.rs" "add_with_env_preserves_key_order_and_values" [];
    ln "cli/tests/mcp_add_remove.rs" "add_streamable_http_without_manual_token" [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    ln "cli/tests/mcp_add_remove.rs" "add_rejects_blank_client_credentials_before_saving" [(Url_literal, false, "http://127.0.0.1:9")];
    ln "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_custom_env_var" [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    ln "cli/tests/mcp_add_remove.rs" "add_streamable_http_with_oauth_options" [(Url_literal, false, "http://127.0.0.1"); (Url_literal, false, "https://example.com"); (Url_literal, false, "https://resource.example.com"); (Url_literal, false, "https://resource.example.com")];
    ln "cli/tests/mcp_add_remove.rs" "add_persists_issuer_bound_callback_before_starting_oauth" [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:oauth_server"); (Request_inspect, false, "uri:oauth_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:oauth_server"); (Request_inspect, false, "uri:oauth_server"); (Url_literal, false, "http://127.0.0.1"); (Url_literal, false, "http://127.0.0.1")];
    ln "cli/tests/mcp_add_remove.rs" "add_streamable_http_rejects_removed_flag" [(Url_literal, false, "https://example.com")];
    ln "cli/tests/mcp_add_remove.rs" "add_cant_add_command_and_url" [(Url_literal, false, "https://example.com")];
    (* cli/tests/mcp_list.rs *)
    ln "cli/tests/mcp_list.rs" "list_shows_empty_state" [];
    ln "cli/tests/mcp_list.rs" "api_key_auth_exposes_api_curated_plugin_mcp_servers" [];
    ln "cli/tests/mcp_list.rs" "list_discovers_local_oauth_server_through_environment_proxy" [(Url_literal, false, "http://mcp-proxy.invalid"); (Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Url_literal, false, "http://{}"); (Socket_local_addr, false, "listener"); (Url_literal, false, "http://mcp-proxy.invalid"); (Url_literal, false, "http://mcp-proxy.invalid"); (Url_literal, false, "https://oauth.example"); (Url_literal, false, "https://oauth.example"); (Raw_http, false, "response:HTTP/1.1 401"); (Url_literal, false, "http://mcp-proxy.invalid"); (Raw_http, false, "response:HTTP/1.1 200"); (Raw_http, false, "response:HTTP/1.1 200"); (Socket_accept, false, "listener"); (Raw_http, false, "request:GET"); (Url_literal, false, "http://mcp-proxy.invalid"); (Raw_http, false, "request:GET"); (Url_literal, false, "http://mcp-proxy.invalid"); (Raw_http, false, "request:GET"); (Url_literal, false, "http://mcp-proxy.invalid")];
    ln "cli/tests/mcp_list.rs" "list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" [(Server_start, true, "wiremock::MockServer::start"); (Mock_given, true, "wiremock::Mock::given"); (Matcher, true, "method"); (Matcher, true, "path"); (Respond_with, false, "wiremock::ResponseTemplate::new"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Mock_expect, false, "1"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Server_verify, false, "server")];
    ln "cli/tests/mcp_list.rs" "list_with_macos_proxy_resolution_does_not_panic" [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Url_literal, false, "https://oauth.example"); (Url_literal, false, "https://oauth.example"); (Mock_expect, false, "2"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server")];
    ln "cli/tests/mcp_list.rs" "list_and_get_render_expected_output" [];
    ln "cli/tests/mcp_list.rs" "get_reports_removal_scope_for_profile_servers" [];
    ln "cli/tests/mcp_list.rs" "list_and_get_redact_http_headers_helper" [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    ln "cli/tests/mcp_list.rs" "get_disabled_server_shows_single_line" [];
    (* cli/tests/mcp_login.rs *)
    ln "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_and_saves_credentials" [];
    ln "cli/tests/mcp_login.rs" "no_browser_prefers_challenge_scopes_for_preregistered_client" [(Mount_helper, false, "fixture.mount_resource_metadata"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Request_inspect, false, "uri:fixture.server"); (Request_inspect, false, "uri:fixture.server"); (Mock_priority, false, "with_priority:1"); (Mount, false, "mount:fixture.server")];
    ln "cli/tests/mcp_login.rs" "no_browser_exchanges_pasted_callback_with_client_secret" [];
    ln "cli/tests/mcp_login.rs" "add_persists_client_secret_for_subsequent_login_without_disclosure" [(Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Request_inspect, false, "uri:fixture.server"); (Mock_priority, false, "with_priority:1"); (Mount, false, "mount:fixture.server"); (Server_reset, false, "fixture.server"); (Mount_helper, false, "fixture.mount_oauth"); (Mount_helper, false, "fixture.mount_resource_metadata")];
    ln "cli/tests/mcp_login.rs" "no_browser_rejects_invalid_callbacks_without_exchanging_tokens" [(Url_literal, false, "https://secret-issuer-marker.example"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:request")];
    ln "cli/tests/mcp_login.rs" "no_browser_accepts_http_callback_while_terminal_input_remains_open" [(Socket_connect, false, "TcpStream.connect:tuple:literal:127.0.0.1"); (Raw_http, false, "request:GET")];
    ln "cli/tests/mcp_login.rs" "no_browser_retries_rejected_discovered_scopes_with_pasteback" [(Mount_helper, false, "fixture.mount_resource_metadata"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:request")];
    ln "cli/tests/mcp_login.rs" "no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" [(Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_delay:Duration::from_secs"); (Response_builder, false, "set_body_json"); (Mock_priority, false, "with_priority:1"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Socket_connect, false, "TcpStream.connect:tuple:literal:127.0.0.1"); (Raw_http, false, "request:GET")];
    (* cli/tests/migrate_nfs_db.rs *)
    ln "cli/tests/migrate_nfs_db.rs" "migration_requires_consent_and_preserves_shared_database_mode" [];
    (* cli/tests/plugin_cli.rs *)
    ln "cli/tests/plugin_cli.rs" "marketplace_list_shows_configured_marketplace_names" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_json_prints_configured_marketplaces" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_json_includes_configured_git_marketplace_source" [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_json_keys_configured_source_by_root" [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_includes_home_marketplace_when_present" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_includes_root_when_plugins_are_filtered_out" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_name_is_invalid" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_local_marketplace_source_is_missing" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_home_marketplace_is_malformed" [];
    ln "cli/tests/plugin_cli.rs" "marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_prints_plugins_in_a_table" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_succeeds_when_stdout_closes_early" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_json_succeeds_when_stdout_closes_early" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_json_prints_available_plugins_when_requested" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_json_includes_configured_git_marketplace_source" [(Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com")];
    ln "cli/tests/plugin_cli.rs" "plugin_list_json_prints_installed_plugins" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_available_requires_json" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_shows_installed_version_when_plugin_is_installed" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_excludes_unconfigured_repo_local_marketplaces" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_fails_when_configured_marketplace_snapshot_is_missing" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_fails_for_custom_marketplace_under_system_root" [];
    ln "cli/tests/plugin_cli.rs" "plugin_list_hides_version_for_cached_but_unconfigured_plugin" [];
    ln "cli/tests/plugin_cli.rs" "plugin_add_and_remove_updates_installed_plugin_config" [];
    ln "cli/tests/plugin_cli.rs" "plugin_add_json_prints_install_outcome" [];
    ln "cli/tests/plugin_cli.rs" "plugin_remove_json_prints_remove_outcome" [];
    ln "cli/tests/plugin_cli.rs" "plugin_add_rejects_unconfigured_repo_local_marketplaces" [];
    ln "cli/tests/plugin_cli.rs" "plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" [];
    ln "cli/tests/plugin_cli.rs" "plugin_add_reinstalls_from_configured_marketplace_snapshot" [];
    ln "cli/tests/plugin_cli.rs" "plugin_remove_works_after_marketplace_is_removed" [];
    ln "cli/tests/plugin_cli.rs" "plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" [];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_list_json_reads_only_the_installed_inventory" [(Server_reset, false, "fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "0"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "query_param:scope"); (Matcher, false, "query_param:includeDisplayAssets"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "2"); (Mount, false, "mount:fixture.server")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_list_json_falls_back_to_catalog_for_missing_version" [(Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_listing_replaces_local_curated_catalog" [(Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Server_reset, false, "fixture.server"); (Received_requests, false, "fixture.server")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" [(Server_reset, false, "fixture.server"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "response"); (Mount, false, "mount_as_scoped:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_add_list_and_remove" [(Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_bytes"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "query_param:includeAppsNeedingAuth"); (Matcher, false, "header:authorization"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:request"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount_as_scoped:fixture.server")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_add_refreshes_cached_catalog_on_name_miss" [(Server_reset, false, "fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "query_param:scope"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "2"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_bytes"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "url.query_pairs:request")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_add_limits_catalog_refresh_without_mutation" [(Server_reset, false, "fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "query_param:scope"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "catalog_fetches"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "url.query_pairs:request"); (Request_inspect, false, "method:request"); (Request_inspect, false, "url.path:request")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_install_checks_policy_and_bundle_before_mutation" [(Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount_as_scoped:fixture.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_bytes"); (Mount, false, "mount_as_scoped:fixture.server"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "method:request"); (Request_inspect, false, "url.path:request")];
    ln "cli/tests/plugin_cli.rs" "remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" [(Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:fixture.server"); (Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "url.query_pairs:listing"); (Server_reset, false, "fixture.server"); (Received_requests, false, "fixture.server")];
    (* cli/tests/queue.rs *)
    ln "cli/tests/queue.rs" "queue_submits_message_to_remote_app_server" [];
    ln "cli/tests/queue.rs" "queue_succeeds_when_another_server_owns_the_thread" [];
    ln "cli/tests/queue.rs" "queue_does_not_fallback_from_unsupported_explicit_remote" [];
    ln "cli/tests/queue.rs" "queue_rejects_empty_message" [];
    ln "cli/tests/queue.rs" "queue_rejects_unsupported_options" [(Url_literal, false, "unix://"); (Url_literal, false, "unix://")];
    ln "cli/tests/queue.rs" "exec_keeps_saved_approval_settings_for_local_and_remote" [(Server_start, true, "responses::start_mock_server"); (Request_inspect, false, "uri:model"); (Mount_helper, true, "mount_sse_once"); (Mount_helper, true, "mount_sse_sequence"); (Url_literal, false, "unix://{}"); (Url_literal, false, "unix://")];
    ln "cli/tests/queue.rs" "remote_session_commands_with_workload_identity_use_server_auth" [(Url_literal, false, "unix://"); (Received_requests, false, "fixture.requests"); (Request_inspect, false, "headers:index:authorization"); (Request_inspect, false, "headers:index:x-codex-turn-metadata"); (Received_requests, false, "fixture.requests")];
    ln "cli/tests/queue.rs" "remote_exec_rejects_conflicting_endpoints" [(Url_literal, false, "wss://a.example:443"); (Url_literal, false, "wss://b.example:443")];
    ln "cli/tests/queue.rs" "tui_session_commands_reject_conflicting_remotes_before_token_lookup" [(Url_literal, false, "wss://a.example:443"); (Url_literal, false, "wss://b.example:443")];
    ln "cli/tests/queue.rs" "remote_session_commands_validate_config" [(Url_literal, false, "https://example.com"); (Url_literal, false, "ws://127.0.0.1:1")];
    ln "cli/tests/queue.rs" "queue_rejects_local_daemon_that_does_not_support_queueing" [(Socket_bind, true, "UnixListener:socket_path"); (Socket_accept, false, "listener"); (Socket_accept, false, "listener")];
    ln "cli/tests/queue.rs" "queue_rejects_overrides_that_bypass_local_daemon" [];
    ln "cli/tests/queue.rs" "queue_rejects_fallback_when_daemon_refuses_handshake" [];
    (* cli/tests/remote_exec.rs *)
    ln "cli/tests/remote_exec.rs" "remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" [(Received_requests, false, "fixture.requests"); (Request_inspect, false, "body_json:chain")];
    ln "cli/tests/remote_exec.rs" "remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" [(Url_literal, false, "ws://127.0.0.1:1")];
    (* cli/tests/rollout_trace.rs *)
    ln "cli/tests/rollout_trace.rs" "enabled_recording_cannot_silently_fail_to_start" [(Request_inspect, false, "uri:server")];
    ln "cli/tests/rollout_trace.rs" "accepted_output_survives_success_and_stream_failure" [(Request_inspect, false, "uri:server"); (Received_requests, false, "server"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "body:request"); (Request_inspect, false, "headers:index:x-codex-inference-call-id")];
    ln "cli/tests/rollout_trace.rs" "accepted_output_survives_interruption_and_shutdown" [(Server_start, false, "start_streaming_sse_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_message_item_added"); (Sse_event, true, "ev_output_text_delta"); (Request_inspect, false, "uri:server")];
    (* cli/tests/sandbox_cloud_config.rs *)
    ln "cli/tests/sandbox_cloud_config.rs" "sandbox_fetches_and_enforces_cloud_managed_permission_profile" [];
    ln "cli/tests/sandbox_cloud_config.rs" "sandbox_loads_cloud_provider_for_cua_style_invocation" [];
    ln "cli/tests/sandbox_cloud_config.rs" "credential_masking_keeps_files_unchanged_without_file_opt_in" [];
    ln "cli/tests/sandbox_cloud_config.rs" "sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" [(Url_literal, false, "https://api.example")];
    ln "cli/tests/sandbox_cloud_config.rs" "conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" [(Url_literal, false, "https://one.example"); (Url_literal, false, "https://two.example")];
    (* cli/tests/sandbox_network_proxy.rs *)
    ln "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_blocks_direct_loopback_access" [(Socket_bind, false, "TcpListener:tuple:LOOPBACK"); (Socket_local_addr, false, "listener"); (Url_literal, false, "http://{LOOPBACK}:{port}")];
    ln "cli/tests/sandbox_network_proxy.rs" "sandbox_with_network_proxy_allows_explicit_loopback_access" [(Socket_bind, false, "TcpListener:tuple:LOOPBACK"); (Socket_local_addr, false, "listener"); (Server_start, false, "MockServer::builder"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mount, false, "mount:server"); (Url_literal, false, "http://{LOOPBACK}:{port}"); (Received_requests, false, "server")];
    (* cli/tests/sandbox_tty.rs *)
    ln "cli/tests/sandbox_tty.rs" "sandbox_blocks_terminal_input_injection" [];
    (* cli/tests/sandbox_uninstall.rs *)
    ln "cli/tests/sandbox_uninstall.rs" "uninstall_help_and_invalid_arguments_preserve_user_data" [];
    (* cli/tests/shared_sandbox_launcher.rs *)
    ln "cli/tests/shared_sandbox_launcher.rs" "terminal_resume_credentials_stay_out_of_sandbox_children" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "launcher_accepts_socket_backed_controller_stdio" [(Socket_connect, true, "UnixStream.pair"); (Socket_connect, true, "UnixStream.pair")];
    ln "cli/tests/shared_sandbox_launcher.rs" "helper_cwd_symlinks_do_not_skip_project_config" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "helpers_cannot_write_to_each_others_roots" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "stdin_backpressure_preserves_input" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "exited_ids_can_be_reused_immediately" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "exited_helper_preserves_output_without_waiting_for_its_descendant" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "invalid_request_exits_while_controller_stdin_is_open" [];
    ln "cli/tests/shared_sandbox_launcher.rs" "controller_eof_stops_a_launcher_with_blocked_output" [];
    (* cli/tests/statsig_startup.rs *)
    ln "cli/tests/statsig_startup.rs" "harness_startup_requests_statsig_evaluations" [(Server_start, false, "MockServer::start"); (Mount_helper, false, "mount_workspace_routing"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Request_inspect, false, "uri:server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Url_literal, false, "ws://{}"); (Mount, false, "mount:server"); (Url_literal, false, "unix://{}"); (Url_literal, false, "unix://"); (Url_literal, false, "ws://127.0.0.1:0"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "header:host"); (Matcher, false, "path"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "registration"); (Matcher, false, "header_regex:authorization"); (Mock_given, false, "Mock::given"); (Matcher, false, "path"); (Matcher, false, "header_regex:authorization"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1.."); (Mount, false, "mount_as_scoped:server"); (Mock_expect, false, "1"); (Mount, false, "mount_as_scoped:server"); (Matcher, false, "body_partial_json"); (Matcher, false, "body_partial_json"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "1"); (Mock_priority, false, "named:format!"); (Mount, false, "mount_as_scoped:server"); (Url_literal, false, "unix://")];
    (* cli/tests/update.rs *)
    ln "cli/tests/update.rs" "update_does_not_start_interactive_prompt" [];
    (* cli/tests/worktree.rs *)
    ln "cli/tests/worktree.rs" "terminal_queries_reply_once_across_every_split" [];
    ln "cli/tests/worktree.rs" "interactive_worktree_start_and_fork_bind_owner_before_turn" [];
    ln "cli/tests/worktree.rs" "daemon_worktree_start_and_fork_bind_owner_before_turn" [];
    (* exec/tests/event_processor_with_json_output.rs *)
    ln "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_image_generation_call"); (Sse_event, true, "ev_custom_tool_call_with_namespace"); (Sse_event, true, "ev_function_call"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_sequence"); (Sse_event, true, "sse_completed"); (Requests_query, false, "requests:mock")];
    ln "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" [];
    ln "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" [];
    ln "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" [];
    ln "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" [];
    ln "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" [];
    ln "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" [];
    ln "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" [];
    ln "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" [(Url_literal, false, "https://example.com")];
    ln "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" [];
    ln "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" [];
    ln "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" [];
    ln "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" [];
    ln "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" [];
    ln "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" [(Url_literal, false, "env://build"); (Url_literal, false, "env://build")];
    ln "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" [];
    ln "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" [];
    ln "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" [];
    ln "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" [];
    ln "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" [];
    ln "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" [];
    ln "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" [];
    ln "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" [];
    ln "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" [];
    ln "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" [];
    ln "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" [];
    (* exec/tests/suite/add_dir.rs *)
    ln "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once")];
    ln "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once")];
    (* exec/tests/suite/agents_md.rs *)
    ln "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" [(Server_start, true, "responses::start_sse_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock"); (Request_inspect, false, "message_input_texts:user")];
    ln "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" [(Server_start, true, "responses::start_sse_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock"); (Request_inspect, false, "message_input_texts:user")];
    (* exec/tests/suite/apply_patch.rs *)
    ln "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" [];
    ln "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" [(Sse_event, false, "sse"); (Sse_event, false, "ev_apply_patch_custom_tool_call"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_apply_patch_custom_tool_call"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed"); (Server_start, false, "start_mock_server"); (Mount_helper, false, "mount_sse_sequence")];
    ln "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" [(Server_start, false, "start_mock_server"); (Mount_helper, false, "mount_sse_sequence"); (Sse_event, false, "sse"); (Sse_event, false, "ev_apply_patch_custom_tool_call"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_exec_command_call_with_args"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_assistant_message"); (Sse_event, false, "ev_completed"); (Requests_query, false, "requests:mock")];
    ln "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" [(Server_start, false, "start_mock_server"); (Mount_helper, false, "mount_sse_sequence"); (Sse_event, false, "sse"); (Sse_event, false, "ev_exec_command_call_with_args"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed"); (Request_inspect, false, "uri:server")];
    ln "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" [(Sse_event, false, "sse"); (Sse_event, false, "ev_apply_patch_custom_tool_call"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_apply_patch_custom_tool_call"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed"); (Server_start, false, "start_mock_server"); (Mount_helper, false, "mount_sse_sequence")];
    ln "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" [(Url_literal, false, "https://github.com"); (Server_start, false, "start_mock_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "closure"); (Request_inspect, false, "url.path:request"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new"); (Mock_expect, false, "3.."); (Mount, false, "mount:server"); (Mount_helper, false, "mount_sse_sequence"); (Sse_event, false, "sse"); (Sse_event, false, "ev_apply_patch_custom_tool_call"); (Sse_event, false, "ev_completed"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server"); (Received_requests, false, "server"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "body:request")];
    (* exec/tests/suite/approval_policy.rs *)
    ln "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" [];
    ln "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" [];
    ln "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" [];
    ln "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" [];
    ln "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" [];
    ln "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" [(Requests_query, false, "single_request:mock"); (Request_inspect, false, "message_input_texts:developer")];
    (* exec/tests/suite/auth_env.rs *)
    ln "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" [];
    ln "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" [(Server_start, false, "start_sse_server"); (Mount_helper, false, "mount_sse_once_match"); (Matcher, false, "header:Authorization"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed")];
    ln "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" [(Server_start, false, "start_mock_server"); (Server_start, false, "start_sse_server"); (Request_inspect, false, "uri:policy_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1.."); (Mount, false, "mount:policy_server"); (Mount_helper, false, "mount_sse_once"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed"); (Requests_query, false, "requests:inference"); (Server_verify, false, "policy_server")];
    ln "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" [(Server_start, false, "start_mock_server"); (Server_start, false, "start_mock_server"); (Server_start, false, "start_sse_server"); (Request_inspect, false, "uri:origin"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, true, "body_string_contains"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "insert_header:location"); (Request_inspect, false, "uri:destination"); (Mock_expect, false, "1.."); (Mount, false, "mount:origin"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:destination"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:destination"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "insert_header:location"); (Request_inspect, false, "uri:destination"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "cloud_response"); (Mount, false, "mount:origin"); (Mock_expect, false, "1.."); (Mount, false, "mount:origin"); (Mount_helper, false, "mount_sse_once_match"); (Matcher, false, "header:Authorization"); (Sse_event, false, "sse"); (Sse_event, false, "ev_completed"); (Request_inspect, false, "uri:origin"); (Server_verify, false, "origin"); (Received_requests, false, "destination")];
    (* exec/tests/suite/completion_backfill_tests.rs *)
    ln "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once_match"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_function_call_with_namespace"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once_match"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once_match"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_function_call_with_namespace"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once_match"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Request_inspect, false, "uri:server"); (Requests_query, false, "last_request:child_turn"); (Request_inspect, false, "body_json:child")];
    ln "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" [];
    ln "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount_helper, true, "mount_response_once")];
    ln "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_completed_with_tokens"); (Sse_event, true, "ev_function_call_with_namespace"); (Mount_helper, true, "mount_sse_sequence"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_assistant_message")];
    (* exec/tests/suite/cyber_access_program_tests.rs *)
    ln "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_sequence"); (Sse_event, true, "sse"); (Sse_event, true, "ev_completed"); (Requests_query, false, "requests:response_mock"); (Request_inspect, false, "body_json:request")];
    ln "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" [];
    (* exec/tests/suite/daybreak.rs *)
    ln "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" [(Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "requests:response")];
    ln "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "requests:response")];
    ln "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" [(Request_inspect, false, "uri:server"); (Received_requests, true, "responses::received_responses_requests"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Received_requests, true, "responses::received_responses_requests"); (Requests_query, false, "single_request:chain"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" [(Request_inspect, false, "uri:server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "header:authorization"); (Request_inspect, false, "body_json:request"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:resumed"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" [(Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain"); (Request_inspect, false, "uri:server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" [(Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" [(Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Requests_query, false, "single_request:response"); (Request_inspect, false, "body_json:chain")];
    (* exec/tests/suite/ephemeral.rs *)
    ln "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" [(Server_start, false, "MockServer::start"); (Mount_helper, true, "mount_sse_once")];
    ln "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" [(Server_start, false, "MockServer::start"); (Mount_helper, true, "mount_sse_once")];
    (* exec/tests/suite/hooks.rs *)
    ln "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once")];
    (* exec/tests/suite/mcp_required_exit.rs *)
    ln "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" [(Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Server_start, true, "responses::start_mock_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "body_partial_json"); (Respond_with, false, "closure"); (Request_inspect, false, "body_json:request"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:mcp"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "body_partial_json"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "insert_header:location"); (Url_literal, false, "http://{address}"); (Mock_expect, false, "1.."); (Mount, false, "mount:mcp"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_string"); (Mount, false, "mount:mcp"); (Url_literal, false, "http://{address}"); (Request_inspect, false, "uri:mcp"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed")];
    ln "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" [(Server_start, true, "responses::start_mock_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "body_partial_json"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_string"); (Mount, false, "mount:mcp"); (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "body_partial_json"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_string"); (Mount, false, "mount:mcp"); (Request_inspect, false, "uri:mcp"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed"); (Received_requests, false, "mcp"); (Request_inspect, false, "method:request")];
    ln "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" [(Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Url_literal, false, "http://{address}"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed")];
    ln "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" [(Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Socket_local_addr, false, "listener"); (Url_literal, false, "http://{address}"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed")];
    ln "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse_completed")];
    (* exec/tests/suite/memories.rs *)
    ln "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, true, "mount_response_handler"); (Sse_event, true, "sse_completed"); (Requests_query, false, "requests:response"); (Request_inspect, false, "body_json:request")];
    (* exec/tests/suite/originator.rs *)
    ln "exec/tests/suite/originator.rs" "send_codex_exec_originator" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once_match"); (Matcher, false, "header:Originator")];
    ln "exec/tests/suite/originator.rs" "supports_originator_override" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once_match"); (Matcher, false, "header:Originator")];
    (* exec/tests/suite/output_last_message.rs *)
    ln "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed")];
    ln "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_function_call_agent_response")];
    ln "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed")];
    (* exec/tests/suite/output_schema.rs *)
    ln "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" [];
    ln "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock"); (Request_inspect, false, "body_json:request")];
    (* exec/tests/suite/prompt_stdin.rs *)
    ln "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock")];
    ln "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock")];
    ln "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock")];
    ln "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:response_mock")];
    ln "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" [];
    ln "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" [];
    (* exec/tests/suite/resume.rs *)
    ln "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, true, "mount_sse_sequence"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed_with_tokens"); (Requests_query, false, "requests:response_mock"); (Request_inspect, false, "body_json:request"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses"); (Request_inspect, false, "uri:server"); (Requests_query, false, "requests:response_mock"); (Request_inspect, false, "body_json:chain"); (Requests_query, false, "requests:response_mock"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses"); (Requests_query, false, "requests:response_mock"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses"); (Requests_query, false, "requests:responses"); (Request_inspect, false, "message_input_texts:user")];
    ln "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses"); (Requests_query, false, "last_request:response_mock"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses"); (Mock_given, true, "wiremock::Mock::given"); (Matcher, true, "path"); (Respond_with, false, "wiremock::ResponseTemplate::new"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Mount, false, "mount:server"); (Mock_given, true, "wiremock::Mock::given"); (Matcher, true, "path"); (Respond_with, false, "wiremock::ResponseTemplate::new"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Requests_query, false, "last_request:responses"); (Request_inspect, false, "body_json:chain")];
    ln "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, true, "mount_sse_sequence"); (Sse_event, true, "sse"); (Sse_event, true, "ev_function_call"); (Sse_event, true, "ev_completed"); (Requests_query, false, "last_request:mock")];
    ln "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses")];
    ln "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" [(Server_start, true, "responses::start_sse_server")];
    ln "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" [(Server_start, true, "responses::start_sse_server"); (Mount_helper, false, "mount_exec_responses"); (Requests_query, false, "requests:response_mock"); (Requests_query, false, "requests:response_mock"); (Request_inspect, false, "body_json:chain")];
    (* exec/tests/suite/sandbox.rs *)
    ln "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" [];
    ln "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" [];
    ln "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" [];
    ln "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" [];
    ln "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" [];
    (* exec/tests/suite/seatbelt.rs *)
    ln "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_sequence"); (Sse_event, true, "sse"); (Sse_event, true, "ev_function_call"); (Sse_event, true, "ev_apply_patch_custom_tool_call"); (Sse_event, true, "ev_completed"); (Sse_event, true, "sse"); (Sse_event, true, "ev_completed"); (Request_inspect, false, "uri:server"); (Requests_query, false, "requests:mock")];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" [];
    ln "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" [];
    (* exec/tests/suite/server_error_exit.rs *)
    ln "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" [];
    ln "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" [];
    ln "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed")];
    ln "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Mount_helper, true, "mount_sse_once")];
    ln "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" [(Server_start, true, "responses::start_mock_server"); (Url_literal, false, "https://example.com"); (Url_literal, false, "https://example.com"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount_helper, true, "mount_response_sequence"); (Url_literal, false, "https://example.com")];
    (* exec/tests/suite/worktree.rs *)
    ln "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" [(Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:seed_mock"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once_match"); (Requests_query, false, "single_request:response_mock"); (Request_inspect, false, "message_input_texts:user"); (Request_inspect, false, "message_input_texts:developer"); (Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Requests_query, false, "single_request:resume_mock"); (Request_inspect, false, "message_input_texts:user"); (Request_inspect, false, "uri:server"); (Mock_given, true, "wiremock::Mock::given"); (Matcher, true, "method"); (Matcher, true, "path"); (Respond_with, false, "wiremock::ResponseTemplate::new"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server"); (Received_requests, false, "server"); (Received_requests, false, "server"); (Request_inspect, false, "url.path:request")];
    ln "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" [(Server_start, true, "responses::start_mock_server")];
    ln "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" [(Url_literal, false, "ws://127.0.0.1:9"); (Url_literal, false, "ws://127.0.0.1:9")];
    ln "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" [];
  ]

let live_network_case_count = List.length live_network_cases

let key file name = file ^ "\000" ^ name

let live_network_keys =
  List.sort String.compare
    (List.map (fun c -> key c.ln_file c.ln_name) live_network_cases)

module Outcomes = Codex_cli_doctor_integration_exec_outcomes

let domain_of c =
  List.assoc_opt (key c.ln_file c.ln_name)
    (List.map
       (fun o ->
         (key o.Outcomes.lc_file o.Outcomes.lc_name, o.Outcomes.lc_domain))
       Outcomes.live_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of c = Some domain then List.length c.ln_entries else 0)
    0 live_network_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c -> domain_of c = Some domain && c.ln_entries <> [])
       live_network_cases)

let all_entries = List.concat_map (fun c -> c.ln_entries) live_network_cases

let kind_count kind =
  List.length (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _, _) -> k = kind) c.ln_entries)
       live_network_cases)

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
           (fun kind -> List.exists (fun (k, _, _) -> k = kind) c.ln_entries)
           kinds)
       live_network_cases)

let has_prefix prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let live_network_goldens_check () =
  [
    ("424 live network-surface cases", live_network_case_count = 424);
    ( "network set equals round-2 live registry exactly",
      live_network_keys
      = List.sort String.compare
          (Outcomes.cli_keys @ Outcomes.exec_keys) );
    ( "1426 entries in 169 cases, 255 without",
      List.length all_entries = 1426
      && List.length
           (List.filter (fun c -> c.ln_entries <> []) live_network_cases)
         = 169
      && List.length
           (List.filter (fun c -> c.ln_entries = []) live_network_cases)
         = 255 );
    ( "43 doctor, 825 integration, 558 exec entries",
      domain_entries Outcomes.Doctor_case = 43
      && domain_entries Outcomes.Integration_case = 825
      && domain_entries Outcomes.Exec_case = 558 );
    ( "5 doctor, 91 integration, 73 exec cases with entries",
      domain_cases Outcomes.Doctor_case = 5
      && domain_cases Outcomes.Integration_case = 91
      && domain_cases Outcomes.Exec_case = 73 );
    ( "max 47 entries in one case",
      List.fold_left
        (fun acc c -> max acc (List.length c.ln_entries))
        0 live_network_cases
      = 47 );
    ( "99 server starts in 90 cases, 60 qualified",
      kind_count Server_start = 99 && kind_cases Server_start = 90
      && qualified_count Server_start = 60
      && detail_count Server_start "responses::start_mock_server" = 36
      && detail_count Server_start "MockServer::start" = 26
      && detail_count Server_start "responses::start_sse_server" = 23
      && detail_count Server_start "start_mock_server" = 8
      && detail_count Server_start "MockServer::builder" = 1
      && detail_count Server_start "start_streaming_sse_server" = 1 );
    ( "raw sockets: 13 bind, 8 connect, 11 accept, 8 handshake, 11 addr",
      kind_count Socket_bind = 13 && kind_cases Socket_bind = 13
      && detail_count Socket_bind "TcpListener:literal:127.0.0.1:0" = 9
      && detail_count Socket_bind "TcpListener:tuple:LOOPBACK" = 2
      && detail_count Socket_bind "UnixListener:socket_path" = 2
      && kind_count Socket_connect = 8 && kind_cases Socket_connect = 7
      && detail_count Socket_connect "UnixStream.pair" = 2
      && kind_count Socket_accept = 11 && kind_cases Socket_accept = 7
      && detail_count Socket_accept "listener" = 10
      && kind_count Socket_handshake = 8
      && kind_cases Socket_handshake = 3
      && detail_count Socket_handshake "accept_hdr_async" = 3
      && detail_count Socket_handshake "connect_async" = 2
      && detail_count Socket_handshake "websocket.send:Message::Text" = 1
      && kind_count Socket_local_addr = 11
      && kind_cases Socket_local_addr = 11 );
    ( "84 given = 84 respond in 43 cases, 85 mounts (branch mount)",
      kind_count Mock_given = 84 && kind_cases Mock_given = 43
      && qualified_count Mock_given = 4
      && detail_count Mock_given "Mock::given" = 80
      && kind_count Respond_with = 84 && kind_cases Respond_with = 43
      && detail_count Respond_with "ResponseTemplate::new" = 67
      && detail_count Respond_with "closure:move" = 9
      && detail_count Respond_with "closure" = 1
      && kind_count Mount = 85 && kind_cases Mount = 43
      && detail_count Mount "mount:fixture.server" = 27
      && detail_count Mount "mount:server" = 24
      && detail_count Mount "mount_as_scoped:fixture.server" = 4
      && detail_count Mount "mount_as_scoped:server" = 3
      && List.for_all
           (fun c ->
             let n kind =
               List.length
                 (List.filter (fun (k, _, _) -> k = kind) c.ln_entries)
             in
             n Mock_given = n Respond_with
             && (n Mount = n Mock_given || n Mount = n Mock_given + 1))
           live_network_cases );
    ( "170 matchers in 46 cases, 9 qualified, keys pinned",
      kind_count Matcher = 170 && kind_cases Matcher = 46
      && qualified_count Matcher = 9
      && detail_count Matcher "path" = 80
      && detail_count Matcher "method" = 53
      && detail_count Matcher "header:authorization" = 8
      && detail_count Matcher "header:chatgpt-account-id" = 5
      && detail_count Matcher "body_partial_json" = 6
      && detail_count Matcher "query_param:scope" = 3
      && detail_count Matcher "body_string_contains" = 3
      && detail_count Matcher "header_regex:authorization" = 2
      && detail_count Matcher "any" = 1
      && detail_count Matcher "closure" = 1 );
    ( "87 templates in 45 cases, 70 builders in 36",
      kind_count Template_new = 87 && kind_cases Template_new = 45
      && qualified_count Template_new = 6
      && kind_count Response_builder = 70
      && kind_cases Response_builder = 36
      && detail_count Response_builder "set_body_json" = 58
      && detail_count Response_builder "set_body_bytes" = 3
      && detail_count Response_builder "set_body_string" = 3
      && detail_count Response_builder "insert_header:location" = 3
      && detail_count Response_builder "insert_header:WWW-Authenticate" = 2
      && detail_count Response_builder "set_delay:Duration::from_secs" = 1 );
    ( "86 mount helpers in 73 cases, 56 qualified",
      kind_count Mount_helper = 86 && kind_cases Mount_helper = 73
      && qualified_count Mount_helper = 56
      && detail_count Mount_helper "mount_sse_once" = 39
      && detail_count Mount_helper "mount_exec_responses" = 17
      && detail_count Mount_helper "mount_sse_sequence" = 12
      && detail_count Mount_helper "mount_sse_once_match" = 9
      && detail_count Mount_helper "fixture.mount_resource_metadata" = 3
      && detail_count Mount_helper "fixture.mount_oauth" = 1 );
    ( "42 mock call-count expects in 26, 8 priority arms in 6",
      kind_count Mock_expect = 42 && kind_cases Mock_expect = 26
      && detail_count Mock_expect "1" = 25
      && detail_count Mock_expect "2" = 6
      && detail_count Mock_expect "1.." = 5
      && detail_count Mock_expect "0" = 4
      && detail_count Mock_expect "3.." = 1
      && detail_count Mock_expect "catalog_fetches" = 1
      && kind_count Mock_priority = 8 && kind_cases Mock_priority = 6
      && detail_count Mock_priority "with_priority:1" = 5
      && detail_count Mock_priority "up_to_n_times:1" = 2
      && detail_count Mock_priority "named:format!" = 1 );
    ( "15 verify, 7 reset, 33 received, 42 requests queries",
      kind_count Server_verify = 15 && kind_cases Server_verify = 15
      && detail_count Server_verify "server" = 7
      && detail_count Server_verify "fixture.server" = 6
      && kind_count Server_reset = 7 && kind_cases Server_reset = 7
      && detail_count Server_reset "fixture.server" = 7
      && kind_count Received_requests = 33
      && kind_cases Received_requests = 27
      && qualified_count Received_requests = 2
      && detail_count Received_requests "fixture.server" = 9
      && kind_count Requests_query = 42 && kind_cases Requests_query = 32
      && detail_count Requests_query "single_request:response_mock" = 8
      && detail_count Requests_query "requests:response_mock" = 7 );
    ( "146 request inspections in 70 cases, uri-led",
      kind_count Request_inspect = 146 && kind_cases Request_inspect = 70
      && detail_count Request_inspect "uri:server" = 38
      && detail_count Request_inspect "uri:fixture.server" = 10
      && detail_count Request_inspect "url.path:request" = 19
      && detail_count Request_inspect "body_json:chain" = 17
      && detail_count Request_inspect "body_json:request" = 6
      && detail_count Request_inspect "body:request" = 5
      && detail_count Request_inspect "method:request" = 4
      && detail_count Request_inspect "headers:index:authorization" = 2
      && detail_count Request_inspect "header:authorization" = 1
      && detail_count Request_inspect "message_input_texts:user" = 5
      && detail_count Request_inspect "message_input_texts:developer" = 2
      && List.length
           (List.filter
              (fun (k, _, d) -> k = Request_inspect && has_prefix "uri:" d)
              all_entries)
         = 74
      && List.length
           (List.filter
              (fun (k, _, d) ->
                k = Request_inspect && has_prefix "headers:" d)
              all_entries)
         = 9 );
    ( "178 SSE events in 48 cases, 137 qualified",
      kind_count Sse_event = 178 && kind_cases Sse_event = 48
      && qualified_count Sse_event = 137
      && detail_count Sse_event "sse" = 46
      && detail_count Sse_event "ev_completed" = 42
      && detail_count Sse_event "ev_assistant_message" = 25
      && detail_count Sse_event "ev_response_created" = 23
      && detail_count Sse_event "sse_completed" = 20
      && detail_count Sse_event "ev_apply_patch_custom_tool_call" = 7
      && detail_count Sse_event "sse_failed" = 1 );
    ( "125 URL literals in 63 cases by scheme, 14 raw HTTP in 6",
      kind_count Url_literal = 125 && kind_cases Url_literal = 63
      && detail_count Url_literal "https://example.com" = 21
      && detail_count Url_literal "ws://localhost:9999" = 8
      && detail_count Url_literal "unix://" = 7
      && detail_count Url_literal "http://mcp-proxy.invalid" = 7
      && List.length
           (List.filter
              (fun (k, _, d) -> k = Url_literal && has_prefix "https://" d)
              all_entries)
         = 45
      && List.length
           (List.filter
              (fun (k, _, d) -> k = Url_literal && has_prefix "ws://" d)
              all_entries)
         = 34
      && List.length
           (List.filter
              (fun (k, _, d) -> k = Url_literal && has_prefix "http://" d)
              all_entries)
         = 30
      && kind_count Raw_http = 14 && kind_cases Raw_http = 6
      && detail_count Raw_http "request:GET" = 7
      && detail_count Raw_http "response:HTTP/1.1 200" = 4
      && detail_count Raw_http "response:HTTP/1.0 200" = 1 );
    ( "qualification only where a module prefix is spelled",
      List.for_all
        (fun (k, q, _) ->
          match k with
          | Server_start | Socket_bind | Socket_connect | Mock_given
          | Matcher | Template_new | Mount_helper | Received_requests
          | Sse_event ->
              true
          | Socket_accept | Socket_handshake | Socket_local_addr
          | Respond_with | Response_builder | Mount | Mock_expect
          | Mock_priority | Server_verify | Server_reset | Requests_query
          | Request_inspect | Url_literal | Raw_http ->
              not q)
        all_entries );
    ( "cross-kind overlaps pinned",
      cases_with [ Mock_given; Mount ] = 43
      && cases_with [ Server_start; Mount_helper ] = 64
      && cases_with [ Mount_helper; Sse_event ] = 47
      && cases_with [ Received_requests; Request_inspect ] = 25
      && cases_with [ Mock_expect; Server_verify ] = 11
      && cases_with [ Socket_bind; Socket_accept ] = 7
      && cases_with [ Url_literal; Server_start ] = 19 );
    ( "detail shapes bounded: printable ASCII, at most 41 chars",
      List.for_all
        (fun (_, _, d) ->
          d <> "" && String.length d <= 41
          && String.for_all (fun ch -> ch >= ' ' && ch <= '~') d)
        all_entries );
  ]
