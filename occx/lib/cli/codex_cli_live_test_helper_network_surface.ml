(* Cli completeness deepening round 29: live-test
   helper-body network / mock-server surface
   (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; round
   14 transcribed the network surface of the 424 live
   case bodies (1,426 entries) and rounds
   20/22/24/26/27/28 the helper definitions, imports,
   attributes and helper-body async/time, filesystem
   and JSON surfaces, but no round extracted the
   network peer the 141 helper fns themselves stand
   up -- the registry-reload, worktree, OAuth-mount
   and daybreak scenario builders where most mock
   servers are actually mounted.  This module
   transcribes that surface 1:1 per helper, in body
   order, over all 67 live-test .rs files
   (string/comment/raw-string aware, nested fn
   bodies excluded from their parent; the fn census
   reconciles exactly 565 = 424 cases + 141
   helpers, the (file, name, line) row set equals
   the round-20 Helper_fn set and the round-28 rows
   exactly with async agreement, and the same
   extractor over case bodies reproduces round 14
   entry for entry -- all 424 cases, 1,426 entries,
   zero sequence diffs): 319 entries in 31 helpers,
   the other 110 standing up no network peer
   in-body.  Async-led, like the JSON surface: 25 of
   55 async helpers carry entries against 6 of 86
   sync.  Domains: integration 255 entries in 20
   helpers, exec 38/7, doctor 16/3, support 10/1;
   39 files define helpers, 18 carry entries; max
   81 in assert_pat_registry_reload, then
   worktree_start_and_fork 51 and mount_oauth 18 --
   the three mock-mounting builders hold 150 of the
   319.  The bool is the module-qualified spelling
   (responses:: / wiremock:: / tokio::net:: prefix)
   where one exists, 39 qualified in all; detail is
   the spelling, receiver, matcher, header key or
   URL host as written.  Header values, bodies, URL
   paths and query values are not copied.

   - Server_start 13 in 11 helpers: MockServer::start
     9, responses::start_mock_server 4; no
     start_sse_server, MockServer::builder or
     streaming variant in helpers (the SSE servers
     are case-body only).  7 helpers both start a
     server and mount a mock in-body.
   - Raw sockets: Socket_bind 2 (TcpListener on
     literal 127.0.0.1:0, tokio::net::UnixListener
     on socket_path), Socket_accept 3, all on
     listener, Socket_handshake 5 in 2
     (accept_async 2, websocket.send Message::Text
     3, every send in respond_to_queue_request),
     Socket_local_addr 1.  Zero census:
     Socket_connect, Requests_query, Raw_http, and
     reqwest / hyper / UdpSocket / peer_addr /
     TcpStream / UnixStream anywhere in helper
     bodies -- helpers accept and relay, they never
     dial or hand-write HTTP.
   - Wiremock construction: Mock_given 25,
     Respond_with 25 and Mount 25, in the same 12
     helpers and equal in every helper (the
     given/respond/mount identity round 14 found in
     cases, exact here).  Given is wiremock::-qualified
     twice; respond heads are
     ResponseTemplate::new 18 + wiremock:: 2,
     closure:move 3 and 2 bindings (responses,
     response); mounts land on server 12,
     auth_server / self.server 4 each, registry 2,
     fixture.server / config_server 1 and the sole
     mount_as_scoped on model.  Template_new 24 in
     11 (20 feed respond_with directly, 4 are bound
     first).  Matcher 65 in 12: path 25, method 22,
     header:authorization 11,
     header:chatgpt-account-id 5, closure 1 (the
     mount_oauth .and(move |request:
     &wiremock::Request| ..) arm -- the move form
     of round 14's closure matcher),
     query_param:scope 1; 11 wiremock::matchers::-
     qualified (path 7, method 4).  The 65 decompose
     as 25 given heads + 40 .and matchers.  Zero
     census: body_partial_json,
     body_string_contains, header_regex, any,
     path_regex, body_string, header_exists.
   - Response_builder 23 in 11: set_body_json 17,
     set_body_string 2, insert_header
     x-request-id / www-authenticate /
     content-type 1 each, set_delay:
     Duration::from_secs 1; zero set_body_bytes /
     set_body_raw / append_header / set_status_code.
     Mount_helper only 4 in 4 (responses::
     mount_sse_once 2, responses::
     mount_sse_sequence 1, fixture.mount_oauth 1;
     3 of the 4 in exec helpers) -- helpers
     implement mounts directly instead of calling
     the mount helpers cases use.  Mock_expect 10
     in 5 (1 x6, 0, 1.., 2 and expected_requests),
     Mock_priority 10 in 2 (with_priority:1 x4,
     :2 x2, :10 x1, up_to_n_times:1 x2, :2 x1; no
     named), 1 helper carrying both.
   - Server_verify 4 in 2 (registry, auth_server,
     config_server, server), Server_reset 3 in 2,
     every reset on plain server (case resets were
     all fixture.server), Received_requests 12 in 7
     (server 7, registry 2, responses::
     received_responses_requests 1, auth_server 1,
     fixture.server 1); both verify helpers also
     read received requests.  Request_inspect 35 in
     16: uri:server 12, uri:self.server 3,
     uri:model 2, uri:config_server /
     auth_server / registry 1 each, body:request 6,
     url.path:request 5 + url.path:r 2,
     message_input_texts:user 1, body_json:request
     1; zero headers / header / method /
     url.query_pairs on a request / body_json chain
     or turbofish forms.  7 helpers both read
     received requests and inspect them.
   - Sse_event 15 in 4, every one exec and every
     one responses::-qualified: sse 4, ev_completed
     4, ev_response_created 3, ev_assistant_message
     3, ev_function_call 1; 2 of the 4 also call a
     mount helper.  Url_literal 15 in 9, detail
     scheme://host verbatim, 7 distinct: http 9
     (http://127.0.0.1:9 x8, the dead-end proxy
     literal, plus bare http://), https 3
     (github.com 2, chatgpt.com 1), unix 2, ws 1;
     doctor helpers hold 7 of the 15.  Path, query
     and userinfo never copied.
   - Outside the taxonomy, counted here:
     authorization_url.query_pairs() 2 and
     query_pairs_mut() 1 (OAuth callback URL
     handling, not request inspection), Url::parse
     2, url::form_urlencoded::parse 2,
     libc::socketpair 2 (AF_UNIX SOCK_DGRAM /
     SOCK_STREAM in unix_sock_body),
     RemoteAppServerClient::connect 1 (the support
     start helper), websocket.next() 4 (the queue
     relay receives), app_server_control_socket_
     path 2, prepare_private_socket_directory 1,
     socket_test_home 1, wiremock::Request type
     mentions 4 in 3 helpers, and 18 string
     .expect("..") Result expects that are not
     mock call counts.

   Recheck of round 14 against this extractor
   (registered, round 14 not rewritten): its 1,426
   entries reproduce exactly, entry for entry in
   all 424 cases, zero sequence diffs -- no漏登记
   found this round; the one form this round added
   to the extractor, the .and(move |..|) closure
   matcher, occurs only in the mount_oauth helper.
   No production deviation found.  Goldens
   cross-check the row set against the round-20
   Helper_fn registry and the round-28 rows (exact
   set equality on file/name/line, async
   agreement), pin every aggregate and per-domain
   split, the given/respond/mount identity,
   cross-kind overlaps and detail shapes.  Nothing
   here opens a socket or a server; live replay of
   the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper network-surface data is upstream
   semantics copied 1:1; header values, bodies and
   URL paths deliberately not copied). *)

type helper_network_kind =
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

type helper_network_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_network_case = {
  hn_file : string;
  hn_name : string;
  hn_line : int;
  hn_async : bool;
  hn_entries : (helper_network_kind * bool * string) list;
      (* kind, module-qualified spelling, detail
         (spelling / receiver / matcher / key / host),
         in body order *)
}

let hn file name line async_ entries =
  {
    hn_file = file;
    hn_name = name;
    hn_line = line;
    hn_async = async_;
    hn_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_network_cases =
  [

    (* cli/tests/app_server.rs *)
    hn "cli/tests/app_server.rs" "codex_command" 14 false [];

    (* cli/tests/app_server_daemon/package.rs *)
    hn "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false [];

    (* cli/tests/app_server_daemon/support.rs *)
    hn "cli/tests/app_server_daemon/support.rs" "new" 24 false [];
    hn "cli/tests/app_server_daemon/support.rs" "command" 75 false [];
    hn "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false [];
    hn "cli/tests/app_server_daemon/support.rs" "pid" 94 false [];
    hn "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];
    hn "cli/tests/app_server_daemon/support.rs" "signal" 116 false [];
    hn "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false [];

    (* cli/tests/app_server_daemon_windows.rs *)
    hn "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hn "cli/tests/cloud_config.rs" "for_backend" 59 true
      [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server")];
    hn "cli/tests/cloud_config.rs" "new" 105 true
      [(Url_literal, false, "https://github.com"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Matcher, false, "header:chatgpt-account-id");
       (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json");
       (Mock_expect, false, "1"); (Mount, false, "mount:fixture.server")];
    hn "cli/tests/cloud_config.rs" "command" 142 false [];
    hn "cli/tests/cloud_config.rs" "output" 160 true [];
    hn "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];
    hn "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [(Server_reset, false, "server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1..");
       (Mount, false, "mount:server")];
    hn "cli/tests/cloud_config.rs" "successful_json" 535 true [];
    hn "cli/tests/cloud_config.rs" "check_registration" 764 true
      [(Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path");
       (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "set_body_string"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server");
       (Received_requests, false, "server"); (Request_inspect, false, "url.path:request")];

    (* cli/tests/common/remote_exec.rs *)
    hn "cli/tests/common/remote_exec.rs" "start" 38 true
      [(Server_start, true, "responses::start_mock_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Respond_with, false, "responses"); (Mock_expect, false, "expected_requests");
       (Mount, false, "mount_as_scoped:model"); (Request_inspect, false, "uri:model"); (Url_literal, false, "unix://");
       (Url_literal, false, "unix://{}")];
    hn "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hn "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false [];
    hn "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [(Url_literal, false, "http://127.0.0.1:9"); (Request_inspect, false, "uri:model"); (Received_requests, true, "responses::received_responses_requests");
       (Request_inspect, false, "message_input_texts:user"); (Request_inspect, false, "body_json:request")];

    (* cli/tests/debug_clear_memories.rs *)
    hn "cli/tests/debug_clear_memories.rs" "codex_command" 9 false [];

    (* cli/tests/debug_models.rs *)
    hn "cli/tests/debug_models.rs" "codex_command" 6 false [];

    (* cli/tests/doctor_enterprise_network.rs *)
    hn "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "insert_header:x-request-id"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server")];
    hn "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false [];
    hn "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false [];

    (* cli/tests/doctor_path_safety.rs *)
    hn "cli/tests/doctor_path_safety.rs" "new" 36 false
      [(Url_literal, false, "http://127.0.0.1:9")];
    hn "cli/tests/doctor_path_safety.rs" "command" 118 false
      [(Url_literal, false, "http://127.0.0.1:9"); (Url_literal, false, "http://127.0.0.1:9"); (Url_literal, false, "http://127.0.0.1:9");
       (Url_literal, false, "http://127.0.0.1:9"); (Url_literal, false, "http://127.0.0.1:9"); (Url_literal, false, "http://127.0.0.1:9")];

    (* cli/tests/exec_server.rs *)
    hn "cli/tests/exec_server.rs" "codex_command" 64 false [];
    hn "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [(Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mock_expect, false, "1");
       (Mount, false, "mount:config_server"); (Request_inspect, false, "uri:config_server"); (Server_start, false, "MockServer::start");
       (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path");
       (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "set_body_json"); (Mock_priority, false, "with_priority:1"); (Mock_priority, false, "up_to_n_times:2");
       (Mock_expect, false, "2"); (Mount, false, "mount:auth_server"); (Mock_given, false, "Mock::given");
       (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Mock_priority, false, "with_priority:10"); (Mock_expect, false, "0");
       (Mount, false, "mount:auth_server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Matcher, false, "header:authorization"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Mock_priority, false, "with_priority:1"); (Mock_priority, false, "up_to_n_times:1");
       (Mock_expect, false, "1"); (Mount, false, "mount:auth_server"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "set_body_json"); (Response_builder, false, "set_delay:Duration::from_secs"); (Mock_given, false, "Mock::given");
       (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization");
       (Respond_with, false, "response"); (Mock_priority, false, "with_priority:2"); (Mock_expect, false, "1");
       (Mount, false, "mount:auth_server"); (Server_start, false, "MockServer::start"); (Mock_given, false, "Mock::given");
       (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization");
       (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "closure:move"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "set_body_json"); (Mock_priority, false, "with_priority:1"); (Mock_priority, false, "up_to_n_times:1");
       (Mock_expect, false, "1"); (Mount, false, "mount:registry"); (Mock_given, false, "Mock::given");
       (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization");
       (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Mock_priority, false, "with_priority:2"); (Mount, false, "mount:registry"); (Request_inspect, false, "uri:auth_server");
       (Request_inspect, false, "uri:registry"); (Received_requests, false, "auth_server"); (Server_verify, false, "registry");
       (Server_verify, false, "auth_server"); (Server_verify, false, "config_server"); (Received_requests, false, "registry")];
    hn "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [(Socket_accept, false, "listener"); (Socket_handshake, false, "accept_async")];
    hn "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [(Received_requests, false, "registry"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "body:request")];
    hn "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true [];
    hn "cli/tests/exec_server.rs" "send_json_line" 1241 true [];
    hn "cli/tests/exec_server.rs" "wait_for_response" 1300 true [];
    hn "cli/tests/exec_server.rs" "assert_metric_point" 1320 false [];

    (* cli/tests/features.rs *)
    hn "cli/tests/features.rs" "codex_command" 22 false [];

    (* cli/tests/login.rs *)
    hn "cli/tests/login.rs" "codex_command" 33 false [];
    hn "cli/tests/login.rs" "workload_identity_command" 39 false [];
    hn "cli/tests/login.rs" "write_file_auth_config" 51 false [];
    hn "cli/tests/login.rs" "read_auth_json" 59 false [];

    (* cli/tests/marketplace_add.rs *)
    hn "cli/tests/marketplace_add.rs" "codex_command" 11 false [];
    hn "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false [];

    (* cli/tests/marketplace_remove.rs *)
    hn "cli/tests/marketplace_remove.rs" "codex_command" 12 false [];
    hn "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [(Url_literal, false, "https://github.com")];
    hn "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false [];

    (* cli/tests/marketplace_upgrade.rs *)
    hn "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false [];

    (* cli/tests/mcp_add_remove.rs *)
    hn "cli/tests/mcp_add_remove.rs" "codex_command" 17 false [];

    (* cli/tests/mcp_list.rs *)
    hn "cli/tests/mcp_list.rs" "codex_command" 32 false [];
    hn "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true [];

    (* cli/tests/mcp_login.rs *)
    hn "cli/tests/mcp_login.rs" "new" 41 true [];
    hn "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Mount_helper, false, "fixture.mount_oauth")];
    hn "cli/tests/mcp_login.rs" "mount_oauth" 75 true
      [(Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path");
       (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json");
       (Request_inspect, false, "uri:self.server"); (Request_inspect, false, "uri:self.server"); (Mount, false, "mount:self.server");
       (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path");
       (Matcher, false, "closure"); (Request_inspect, false, "body:request"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:self.server")];
    hn "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true
      [(Request_inspect, false, "uri:self.server"); (Mock_given, false, "Mock::given"); (Matcher, false, "method");
       (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "insert_header:www-authenticate"); (Mount, false, "mount:self.server"); (Mock_given, false, "Mock::given");
       (Matcher, false, "method"); (Matcher, false, "path"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:self.server")];
    hn "cli/tests/mcp_login.rs" "start" 136 true [];
    hn "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [(Url_literal, false, "http://")];
    hn "cli/tests/mcp_login.rs" "callback" 201 false [];
    hn "cli/tests/mcp_login.rs" "finish" 212 true [];
    hn "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [(Received_requests, false, "fixture.server"); (Request_inspect, false, "url.path:r")];

    (* cli/tests/plugin_cli.rs *)
    hn "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false [];
    hn "cli/tests/plugin_cli.rs" "codex_command" 46 false [];
    hn "cli/tests/plugin_cli.rs" "codex_command_in" 53 false [];
    hn "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false [];
    hn "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false [];
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false [];
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false [];
    hn "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false [];
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false [];
    hn "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false [];
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false [];
    hn "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false [];
    hn "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false [];
    hn "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false [];
    hn "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false [];
    hn "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false [];
    hn "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false [];
    hn "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true [];
    hn "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false [];
    hn "cli/tests/plugin_cli.rs" "new" 1222 true
      [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server");
       (Mock_given, false, "Mock::given"); (Matcher, false, "method"); (Matcher, false, "path");
       (Matcher, false, "query_param:scope"); (Matcher, false, "header:authorization"); (Matcher, false, "header:chatgpt-account-id");
       (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json");
       (Mount, false, "mount:server")];
    hn "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];
    hn "cli/tests/plugin_cli.rs" "run" 1295 true [];
    hn "cli/tests/plugin_cli.rs" "success" 1309 true [];
    hn "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false [];

    (* cli/tests/queue.rs *)
    hn "cli/tests/queue.rs" "socket_test_home" 31 false [];
    hn "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [(Socket_handshake, false, "accept_async"); (Socket_handshake, false, "websocket.send:Message::Text"); (Socket_handshake, false, "websocket.send:Message::Text");
       (Socket_handshake, false, "websocket.send:Message::Text")];
    hn "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [(Socket_bind, false, "TcpListener:literal:127.0.0.1:0"); (Url_literal, false, "ws://{}"); (Socket_local_addr, false, "listener");
       (Socket_accept, false, "listener")];
    hn "cli/tests/queue.rs" "wait_for_socket" 273 true [];
    hn "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [(Socket_bind, true, "UnixListener:socket_path"); (Socket_accept, false, "listener")];

    (* cli/tests/rollout_trace.rs *)
    hn "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true [];

    (* cli/tests/sandbox_cloud_config.rs *)
    hn "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true [];
    hn "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Mock_given, false, "Mock::given");
       (Matcher, false, "method"); (Matcher, false, "path"); (Matcher, false, "header:authorization");
       (Matcher, false, "header:chatgpt-account-id"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "set_body_json"); (Mock_expect, false, "1"); (Mount, false, "mount:server");
       (Received_requests, false, "server"); (Request_inspect, false, "url.path:request"); (Server_verify, false, "server")];

    (* cli/tests/sandbox_network_proxy.rs *)
    hn "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false [];

    (* cli/tests/sandbox_tty.rs *)
    hn "cli/tests/sandbox_tty.rs" "run_probe" 93 true [];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hn "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false [];
    hn "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false [];
    hn "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false [];
    hn "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true [];
    hn "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true [];
    hn "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true [];

    (* cli/tests/update.rs *)
    hn "cli/tests/update.rs" "codex_command" 6 false [];

    (* cli/tests/worktree.rs *)
    hn "cli/tests/worktree.rs" "git" 20 false [];
    hn "cli/tests/worktree.rs" "feed" 44 false [];
    hn "cli/tests/worktree.rs" "rejected_start" 77 true [];
    hn "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [(Server_start, false, "MockServer::start"); (Request_inspect, false, "uri:server"); (Request_inspect, false, "uri:server");
       (Mock_given, false, "Mock::given"); (Matcher, true, "path"); (Respond_with, false, "closure:move");
       (Request_inspect, false, "body:request"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json");
       (Mount, false, "mount:server"); (Mock_given, false, "Mock::given"); (Matcher, true, "method");
       (Matcher, true, "path"); (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new");
       (Response_builder, false, "set_body_json"); (Mount, false, "mount:server"); (Mock_given, false, "Mock::given");
       (Matcher, true, "method"); (Matcher, true, "path"); (Respond_with, false, "closure:move");
       (Request_inspect, false, "body:request"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "insert_header:content-type");
       (Response_builder, false, "set_body_string"); (Mount, false, "mount:server"); (Request_inspect, false, "uri:server");
       (Received_requests, false, "server"); (Request_inspect, false, "url.path:request"); (Request_inspect, false, "body:request");
       (Received_requests, false, "server"); (Mock_given, false, "Mock::given"); (Matcher, true, "path");
       (Respond_with, false, "ResponseTemplate::new"); (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json");
       (Mock_priority, false, "with_priority:1"); (Mount, false, "mount:server"); (Received_requests, false, "server");
       (Request_inspect, false, "url.path:request"); (Server_reset, false, "server"); (Received_requests, false, "server");
       (Mock_given, false, "Mock::given"); (Matcher, true, "path"); (Respond_with, false, "ResponseTemplate::new");
       (Template_new, false, "ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:server");
       (Received_requests, false, "server"); (Request_inspect, false, "url.path:r"); (Server_reset, false, "server")];
    hn "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hn "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false [];
    hn "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false [];

    (* exec/tests/suite/approval_policy.rs *)
    hn "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [(Server_start, true, "responses::start_mock_server"); (Sse_event, true, "sse"); (Sse_event, true, "ev_response_created");
       (Sse_event, true, "ev_assistant_message"); (Sse_event, true, "ev_completed"); (Mount_helper, true, "mount_sse_once")];
    hn "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true [];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hn "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [(Request_inspect, false, "body:request")];

    (* exec/tests/suite/daybreak.rs *)
    hn "exec/tests/suite/daybreak.rs" "started_thread" 9 false [];
    hn "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [(Server_start, true, "responses::start_mock_server"); (Request_inspect, false, "uri:server"); (Mock_given, true, "wiremock::Mock::given");
       (Matcher, true, "method"); (Matcher, true, "path"); (Respond_with, false, "wiremock::ResponseTemplate::new");
       (Template_new, true, "wiremock::ResponseTemplate::new"); (Response_builder, false, "set_body_json"); (Mount, false, "mount:server");
       (Mock_given, true, "wiremock::Mock::given"); (Matcher, true, "method"); (Matcher, true, "path");
       (Respond_with, false, "wiremock::ResponseTemplate::new"); (Template_new, true, "wiremock::ResponseTemplate::new"); (Response_builder, false, "set_body_json");
       (Url_literal, false, "https://chatgpt.com"); (Mount, false, "mount:server")];

    (* exec/tests/suite/ephemeral.rs *)
    hn "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [(Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message");
       (Sse_event, true, "ev_completed")];
    hn "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false [];

    (* exec/tests/suite/resume.rs *)
    hn "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false [];
    hn "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false [];
    hn "exec/tests/suite/resume.rs" "last_user_image_count" 80 false [];
    hn "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [(Sse_event, true, "sse"); (Sse_event, true, "ev_response_created"); (Sse_event, true, "ev_assistant_message");
       (Sse_event, true, "ev_completed")];
    hn "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [(Mount_helper, true, "mount_sse_sequence")];

    (* exec/tests/suite/sandbox.rs *)
    hn "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true [];
    hn "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true [];
    hn "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true [];
    hn "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false [];
    hn "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true [];

    (* exec/tests/suite/seatbelt.rs *)
    hn "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false [];
    hn "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false [];
    hn "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false [];
    hn "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true [];
    hn "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true [];
    hn "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true [];
    hn "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false [];
    hn "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true [];
    hn "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true [];

    (* exec/tests/suite/server_error_exit.rs *)
    hn "exec/tests/suite/server_error_exit.rs" "command" 33 false [];
    hn "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [(Server_start, true, "responses::start_mock_server"); (Mount_helper, true, "mount_sse_once"); (Sse_event, true, "sse");
       (Sse_event, true, "ev_function_call"); (Sse_event, true, "ev_completed")];

    (* exec/tests/suite/worktree.rs *)
    hn "exec/tests/suite/worktree.rs" "git" 24 false [];
    hn "exec/tests/suite/worktree.rs" "started_thread" 43 false [];
  ]

let live_helper_network_case_count =
  List.length live_helper_network_cases

let key file name line =
  file ^ "\t" ^ name ^ "\t" ^ string_of_int line

let row_keys =
  List.sort String.compare
    (List.map
       (fun c -> key c.hn_file c.hn_name c.hn_line)
       live_helper_network_cases)

let all_entries =
  List.concat_map (fun c -> c.hn_entries)
    live_helper_network_cases

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _) -> k = kind)
           c.hn_entries)
       live_helper_network_cases)

let detail_count kind detail =
  List.length
    (List.filter
       (fun (k, _, d) -> k = kind && d = detail)
       all_entries)

let qual_detail_count kind qual detail =
  List.length
    (List.filter
       (fun (k, q, d) -> k = kind && q = qual && d = detail)
       all_entries)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _, _) -> k = kind)
               c.hn_entries)
           kinds)
       live_helper_network_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hn_file = domain then
          List.length c.hn_entries
        else 0)
    0 live_helper_network_cases

let domain_cases domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hn_file = domain
         && c.hn_entries <> [])
       live_helper_network_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hn_file = domain)
       live_helper_network_cases)

let domain_kind_count domain kind =
  List.fold_left
    (fun acc c ->
      acc
      + if domain_of_file c.hn_file = domain then
          List.length
            (List.filter
               (fun (k, _, _) -> k = kind)
               c.hn_entries)
        else 0)
    0 live_helper_network_cases

let live_helper_network_goldens_check () =
  let registry_keys =
    List.sort String.compare
      (List.filter_map
         (fun i ->
           let open Codex_cli_live_test_fixture_surface in
           if i.lf_kind = Helper_fn then
             Some (key i.lf_file i.lf_name i.lf_line)
           else None)
         Codex_cli_live_test_fixture_surface
         .live_fixture_items)
  in
  let round28_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           let open Codex_cli_live_test_helper_json_surface in
           key c.hj_file c.hj_name c.hj_line)
         Codex_cli_live_test_helper_json_surface
         .live_helper_json_cases)
  in
  [
    ( "141 helper rows, set equals round-20 Helper_fn \
       registry and round-28 rows",
      live_helper_network_case_count = 141
      && row_keys = registry_keys
      && row_keys = round28_keys );
    ( "async flags agree with round 28, 55 async",
      List.length
        (List.filter (fun c -> c.hn_async)
           live_helper_network_cases)
      = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_json_surface
             in
             c.hn_file = d.hj_file && c.hn_name = d.hj_name
             && c.hn_line = d.hj_line
             && c.hn_async = d.hj_async)
           live_helper_network_cases
           Codex_cli_live_test_helper_json_surface
           .live_helper_json_cases );
    ( "319 entries in 31 helpers, 110 without",
      List.length all_entries = 319
      && List.length
           (List.filter
              (fun c -> c.hn_entries <> [])
              live_helper_network_cases)
         = 31
      && List.length
           (List.filter
              (fun c -> c.hn_entries = [])
              live_helper_network_cases)
         = 110 );
    ( "async-led: 25 of 55 async, 6 of 86 sync carry \
       entries",
      List.length
        (List.filter
           (fun c -> c.hn_async && c.hn_entries <> [])
           live_helper_network_cases)
      = 25
      && List.length
           (List.filter
              (fun c ->
                (not c.hn_async) && c.hn_entries <> [])
              live_helper_network_cases)
         = 6 );
    ( "255 integration, 38 exec, 16 doctor, 10 support \
       entries",
      domain_entries Integration_helper = 255
      && domain_entries Exec_helper = 38
      && domain_entries Doctor_helper = 16
      && domain_entries Support_helper = 10 );
    ( "95 integration, 32 exec, 9 support, 5 doctor rows",
      domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Support_helper = 9
      && domain_rows Doctor_helper = 5 );
    ( "20 integration, 7 exec, 3 doctor, 1 support \
       helpers with entries",
      domain_cases Integration_helper = 20
      && domain_cases Exec_helper = 7
      && domain_cases Doctor_helper = 3
      && domain_cases Support_helper = 1 );
    ( "max 81 entries in one helper, three builders \
       hold 150",
      List.fold_left
        (fun acc c -> max acc (List.length c.hn_entries))
        0 live_helper_network_cases
      = 81
      && List.fold_left
           (fun acc c ->
             acc
             + if
                 c.hn_name = "assert_pat_registry_reload"
                 || c.hn_name = "worktree_start_and_fork"
                 || c.hn_name = "mount_oauth"
               then List.length c.hn_entries
               else 0)
           0 live_helper_network_cases
         = 150 );
    ( "13 server starts in 11 helpers, MockServer 9, \
       responses mock 4",
      kind_count Server_start = 13
      && kind_cases Server_start = 11
      && detail_count Server_start "MockServer::start" = 9
      && qual_detail_count Server_start true
           "responses::start_mock_server"
         = 4 );
    ( "sockets: bind 2, accept 3, handshake 5, \
       local-addr 1, connect zero",
      kind_count Socket_bind = 2
      && detail_count Socket_bind
           "TcpListener:literal:127.0.0.1:0"
         = 1
      && qual_detail_count Socket_bind true
           "UnixListener:socket_path"
         = 1
      && kind_count Socket_accept = 3
      && detail_count Socket_accept "listener" = 3
      && kind_count Socket_handshake = 5
      && detail_count Socket_handshake "accept_async" = 2
      && detail_count Socket_handshake
           "websocket.send:Message::Text"
         = 3
      && kind_count Socket_local_addr = 1
      && kind_count Socket_connect = 0 );
    ( "given, respond and mount 25 each in the same 12 \
       helpers, equal per helper",
      kind_count Mock_given = 25
      && kind_count Respond_with = 25
      && kind_count Mount = 25
      && kind_cases Mock_given = 12
      && cases_with [ Mock_given; Respond_with; Mount ]
         = 12
      && List.for_all
           (fun c ->
             let n kind =
               List.length
                 (List.filter
                    (fun (k, _, _) -> k = kind)
                    c.hn_entries)
             in
             n Mock_given = n Respond_with
             && n Mock_given = n Mount)
           live_helper_network_cases );
    ( "respond heads: template 20, closure-move 3, \
       bindings 2; template-new 24 in 11",
      detail_count Respond_with "ResponseTemplate::new"
      = 18
      && detail_count Respond_with
           "wiremock::ResponseTemplate::new"
         = 2
      && detail_count Respond_with "closure:move" = 3
      && detail_count Respond_with "responses" = 1
      && detail_count Respond_with "response" = 1
      && kind_count Template_new = 24
      && kind_cases Template_new = 11 );
    ( "65 matchers in 12 helpers, path 25, method 22, \
       authorization 11, closure 1",
      kind_count Matcher = 65
      && kind_cases Matcher = 12
      && detail_count Matcher "path" = 25
      && detail_count Matcher "method" = 22
      && detail_count Matcher "header:authorization"
         = 11
      && detail_count Matcher
           "header:chatgpt-account-id"
         = 5
      && detail_count Matcher "closure" = 1
      && detail_count Matcher "query_param:scope" = 1
      && qual_detail_count Matcher true "path" = 7
      && qual_detail_count Matcher true "method" = 4 );
    ( "mounts land on server 12, auth and self 4 each, \
       one scoped on model",
      detail_count Mount "mount:server" = 12
      && detail_count Mount "mount:auth_server" = 4
      && detail_count Mount "mount:self.server" = 4
      && detail_count Mount "mount:registry" = 2
      && detail_count Mount "mount_as_scoped:model" = 1 );
    ( "23 response builders in 11 helpers, body-json \
       17, body-string 2, headers 3, delay 1",
      kind_count Response_builder = 23
      && kind_cases Response_builder = 11
      && detail_count Response_builder "set_body_json"
         = 17
      && detail_count Response_builder "set_body_string"
         = 2
      && detail_count Response_builder
           "insert_header:x-request-id"
         = 1
      && detail_count Response_builder
           "insert_header:www-authenticate"
         = 1
      && detail_count Response_builder
           "insert_header:content-type"
         = 1
      && detail_count Response_builder
           "set_delay:Duration::from_secs"
         = 1 );
    ( "only 4 mount helpers in 4 helpers, 3 in exec",
      kind_count Mount_helper = 4
      && kind_cases Mount_helper = 4
      && qual_detail_count Mount_helper true
           "mount_sse_once"
         = 2
      && qual_detail_count Mount_helper true
           "mount_sse_sequence"
         = 1
      && detail_count Mount_helper "fixture.mount_oauth"
         = 1
      && domain_kind_count Exec_helper Mount_helper = 3 );
    ( "10 mock expects in 5 helpers, 10 priorities in \
       2, 1 helper with both",
      kind_count Mock_expect = 10
      && kind_cases Mock_expect = 5
      && detail_count Mock_expect "1" = 6
      && detail_count Mock_expect "expected_requests" = 1
      && kind_count Mock_priority = 10
      && kind_cases Mock_priority = 2
      && detail_count Mock_priority "with_priority:1" = 4
      && detail_count Mock_priority "up_to_n_times:1" = 2
      && cases_with [ Mock_expect; Mock_priority ] = 1 );
    ( "verify 4 in 2, reset 3 all on server, received \
       12 in 7",
      kind_count Server_verify = 4
      && kind_cases Server_verify = 2
      && kind_count Server_reset = 3
      && detail_count Server_reset "server" = 3
      && kind_count Received_requests = 12
      && kind_cases Received_requests = 7
      && detail_count Received_requests "server" = 7
      && qual_detail_count Received_requests true
           "responses::received_responses_requests"
         = 1
      && cases_with [ Server_verify; Received_requests ]
         = 2 );
    ( "35 request inspections in 16 helpers, uri 20, \
       body 6, url-path 7",
      kind_count Request_inspect = 35
      && kind_cases Request_inspect = 16
      && detail_count Request_inspect "uri:server" = 12
      && detail_count Request_inspect "uri:self.server"
         = 3
      && detail_count Request_inspect "uri:model" = 2
      && detail_count Request_inspect "body:request" = 6
      && detail_count Request_inspect "url.path:request"
         = 5
      && detail_count Request_inspect "url.path:r" = 2
      && detail_count Request_inspect
           "message_input_texts:user"
         = 1
      && detail_count Request_inspect "body_json:request"
         = 1
      && cases_with [ Received_requests; Request_inspect ]
         = 7 );
    ( "15 SSE events in 4 exec helpers, all qualified",
      kind_count Sse_event = 15
      && kind_cases Sse_event = 4
      && domain_kind_count Exec_helper Sse_event = 15
      && List.length
           (List.filter
              (fun (k, q, _) -> k = Sse_event && q)
              all_entries)
         = 15
      && detail_count Sse_event "sse" = 4
      && detail_count Sse_event "ev_completed" = 4
      && detail_count Sse_event "ev_response_created" = 3
      && detail_count Sse_event "ev_assistant_message" = 3
      && detail_count Sse_event "ev_function_call" = 1
      && cases_with [ Sse_event; Mount_helper ] = 2 );
    ( "15 URL literals in 9 helpers, 7 distinct, \
       dead-end proxy 8, doctor holds 7",
      kind_count Url_literal = 15
      && kind_cases Url_literal = 9
      && detail_count Url_literal "http://127.0.0.1:9" = 8
      && detail_count Url_literal "https://github.com" = 2
      && List.length
           (List.sort_uniq String.compare
              (List.filter_map
                 (fun (k, _, d) ->
                   if k = Url_literal then Some d else None)
                 all_entries))
         = 7
      && domain_kind_count Doctor_helper Url_literal = 7 );
    ( "zero census: connect, requests-query, raw-http",
      kind_count Socket_connect = 0
      && kind_count Requests_query = 0
      && kind_count Raw_http = 0 );
    ( "39 qualified entries, qualification only on \
       start, bind, given, matcher, template, \
       mount-helper, received, sse",
      List.length
        (List.filter (fun (_, q, _) -> q) all_entries)
      = 39
      && List.for_all
           (fun (k, q, _) ->
             (not q)
             || k = Server_start || k = Socket_bind
                || k = Mock_given || k = Matcher
                || k = Template_new || k = Mount_helper
                || k = Received_requests || k = Sse_event)
           all_entries );
    ( "7 start+given, 1 accept+handshake helpers",
      cases_with [ Server_start; Mock_given ] = 7
      && cases_with [ Socket_accept; Socket_handshake ]
         = 1 );
    ( "39 files define helpers, 18 carry entries",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun c -> c.hn_file)
              live_helper_network_cases))
      = 39
      && List.length
           (List.sort_uniq String.compare
              (List.filter_map
                 (fun c ->
                   if c.hn_entries <> [] then
                     Some c.hn_file
                   else None)
                 live_helper_network_cases))
         = 18 );
  ]
