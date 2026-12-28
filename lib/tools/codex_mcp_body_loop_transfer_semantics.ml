(* Completeness deepening round 34 (2026-12-25, tools
   line): body-level loop-transfer keywords
   [break]/[continue] (439 occurrences over the 18
   owning crates; see codex_body_loop_transfer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp + rmcp-client share: 104
   occurrences (break 30, continue 74; test-file 14)
   semantic 1:1, each occurrence a record of source,
   line, kind and transfer text verbatim with whitespace
   collapsed (terminator [;]/[,] not part of the text),
   in source order.  ococ overlap: none (OCaml has no
   Rust [break]/[continue] surface); registered only,
   no replacement. *)

open Codex_body_loop_transfer_semantics

let bodied_occurrences = 104

let all_occurrences : loop_transfer list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 389; kind = "break"; text = "break" };
  { source = "codex-mcp/src/auth_changes.rs"; line = 38; kind = "break"; text = "break" };
  { source = "codex-mcp/src/catalog.rs"; line = 480; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/catalog.rs"; line = 488; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/catalog.rs"; line = 579; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/catalog.rs"; line = 615; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/catalog.rs"; line = 622; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 235; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 105; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 127; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 135; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 182; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 560; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 865; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 872; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 876; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 884; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 929; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1049; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1347; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1364; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1774; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 27; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 32; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 58; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 104; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 205; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 265; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 272; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 668; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 679; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 758; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 432; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 277; kind = "break"; text = "break" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 114; kind = "break"; text = "break" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 320; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 924; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 164; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1083; kind = "break"; text = "break" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 106; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 114; kind = "continue"; text = "continue" };
  { source = "codex-mcp/src/tools.rs"; line = 202; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/auth_status.rs"; line = 297; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 89; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 366; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 158; kind = "break"; text = "break \
      listener" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 154; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 160; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 179; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 183; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 212; kind = "break"; text = "break" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 224; kind = "break"; text = "break" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 221; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 171; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 174; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 369; kind = "break"; text = "break" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 205; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 215; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 225; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 781; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 784; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 787; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1501; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 593; kind = "break"; text = "break streams" };
  { source = "rmcp-client/src/http_headers.rs"; line = 205; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 141; kind = "break"; text = "break \
      pid.trim().parse::<libc::pid_t>().expect(\"helper PID\")" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 168; kind = "break"; text = "break" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 291; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/oauth.rs"; line = 1110; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 195; kind = "break"; text = "break Ok(Self { _file: \
      file, _hold: (!acquire_timeout.is_zero()).then(|| LockHoldTelemetry { acquired_at: Instant::now(), tags, \
      }), })" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 205; kind = "break"; text = "break \
      Err(OAuthStoreLockFailure::Timeout { store, path, acquire_timeout, })" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 224; kind = "break"; text = "break \
      Err(OAuthStoreLockFailure::Lock { store, path, source: io::Error::from(error), })" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 466; kind = "break"; text = "break \
      requests" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 603; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 324; kind = "break"; text = "break (response, \
      body)" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 334; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 346; kind = "break"; text = "break (response, \
      body)" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 355; kind = "break"; text = "break (response, \
      body)" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 167; kind = "break"; text = "break result?" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 404; kind = "break"; text = "break" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 414; kind = "break"; text = "break" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 472; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 475; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 760; kind = "break"; text = "break \
      Arc::new(server)" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 114; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/request_input.rs"; line = 131; kind = "break"; text = "break" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 378; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 599; kind = "break"; text = "break" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 615; kind = "break"; text = "break" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 618; kind = "break"; text = "break" };
  { source = "rmcp-client/src/tool_task.rs"; line = 326; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 97; kind = "break"; text = "break" };
  { source = "rmcp-client/src/utils.rs"; line = 29; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/utils.rs"; line = 32; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/utils.rs"; line = 116; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/utils.rs"; line = 123; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/utils.rs"; line = 134; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/utils.rs"; line = 141; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/utils.rs"; line = 151; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 167; kind = "continue"; text = "continue" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 237; kind = "continue"; text = "continue" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 52; kind = "continue"; text = "continue" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 187; kind = "break"; text = "break" };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 202; kind = "break"; text = "break" };
]
