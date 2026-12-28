(* Completeness deepening round 32 (2026-12-25, tools
   line): body-level panic macros [panic!]/
   [unreachable!] (509 occurrences over the 18 owning
   crates; see codex_body_panic_macro_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp + rmcp-client share: 194
   occurrences (panic 169, unreachable 25, test-file
   169, in 47 files) semantic 1:1, each occurrence a
   record of source, line, kind and invocation text
   verbatim with whitespace outside string literals
   collapsed, in source order; nested invocations are
   separate occurrences.  ococ overlap: none (OCaml
   has no Rust panic macro surface); registered only,
   no replacement. *)

open Codex_body_panic_macro_semantics

let bodied_occurrences = 194

let all_occurrences : panic_macro list = [
  { source = "codex-mcp/src/binding.rs"; line = 332; kind = "unreachable"; text = "unreachable!(\"prepared calls have a permission source\")" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 233; kind = "panic"; text = "panic!(\"expected host-discovered plugin registration\")" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 265; kind = "panic"; text = "panic!(\"expected HTTP server\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1083; kind = "unreachable"; text = "unreachable!(\"Codex Apps fetch ticket requires cache context\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 737; kind = "panic"; text = "panic!( \"expected the early borrow to expire while startup and publication were still pending\" )" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1337; kind = "panic"; text = "panic!(\"elicitation metadata must be an object\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1398; kind = "panic"; text = "panic!(\"elicitation unexpectedly reached the user: {event:?}\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1442; kind = "panic"; text = "panic!(\"user-input form unexpectedly reached the user: {event:?}\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1530; kind = "panic"; text = "panic!(\"expected MCP user-input elicitation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1535; kind = "panic"; text = "panic!(\"user input resolved without reaching the user: {response:?}\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1555; kind = "panic"; text = "panic!(\"expected Codex-owned string request ID\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1823; kind = "panic"; text = "panic!(\"expected elicitation request\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1828; kind = "panic"; text = "panic!(\"expected elicitation request\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1836; kind = "panic"; text = "panic!(\"expected Codex-owned string request IDs\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1924; kind = "panic"; text = "panic!(\"expected elicitation request\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1930; kind = "panic"; text = "panic!(\"expected elicitation request\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1937; kind = "panic"; text = "panic!(\"expected Codex-owned string request IDs\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2941; kind = "panic"; text = "panic!(\"App hook preparation started an unrelated server\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3272; kind = "unreachable"; text = "unreachable!(\"expected HTTP transport\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5617; kind = "panic"; text = "panic!(\"{case}: the unreachable fake executor must not connect\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5621; kind = "panic"; text = "panic!(\"{case}: executor-owned authentication must fail rather than be cancelled\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5791; kind = "panic"; text = "panic!(\"HTTP helper startup should fail without a local runtime\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5805; kind = "panic"; text = "panic!(\"local stdio MCP startup should fail\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5809; kind = "panic"; text = "panic!(\"local stdio MCP startup should fail rather than be cancelled\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6332; kind = "panic"; text = "panic!(\"stale preparation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6375; kind = "panic"; text = "panic!(\"changed preparation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6399; kind = "panic"; text = "panic!(\"refreshed preparation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6550; kind = "panic"; text = "panic!(\"stale call preparation must not run\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7442; kind = "panic"; text = "panic!(\"expected MCP elicitation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7445; kind = "panic"; text = "panic!(\"expected Codex-owned string request ID\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7590; kind = "unreachable"; text = "unreachable!()" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 379; kind = "panic"; text = "panic!(\"call completed without a reply: {result:?}\")" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 383; kind = "panic"; text = "panic!(\"expected shared lease\")" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 430; kind = "panic"; text = "panic!(\"expected lease open to fail\")" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 565; kind = "panic"; text = "panic!(\"resource listings must wait for cancellation\")" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 584; kind = "panic"; text = "panic!(\"released bindings must not perform irreversible preparation\")" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 694; kind = "panic"; text = "panic!(\"the joining chat should still be starting\")" };
  { source = "codex-mcp/src/elicitation.rs"; line = 236; kind = "unreachable"; text = "unreachable!(\"validated unbounded elicitation event channel became full\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 45; kind = "panic"; text = "panic!(\"request must precede abandonment\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 51; kind = "panic"; text = "panic!(\"expected sibling request\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 68; kind = "panic"; text = "panic!(\"expected abandonment\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 79; kind = "panic"; text = "panic!(\"generated token\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 92; kind = "panic"; text = "panic!(\"generated token\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 136; kind = "panic"; text = "panic!(\"bounded request must publish after capacity becomes available\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 139; kind = "panic"; text = "panic!(\"expected generated token\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 209; kind = "panic"; text = "panic!(\"expected published request\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 212; kind = "panic"; text = "panic!(\"expected generated token\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 244; kind = "panic"; text = "panic!(\"close must wait for the winning remover to enqueue abandonment\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 286; kind = "panic"; text = "panic!(\"expected request\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 291; kind = "panic"; text = "panic!(\"close must enqueue abandonment before returning\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 328; kind = "panic"; text = "panic!(\"failed oneshot delivery must abandon the published request\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 548; kind = "panic"; text = "panic!(\"expected MCP elicitation\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 552; kind = "panic"; text = "panic!(\"expected Codex-owned string request ID\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 940; kind = "panic"; text = "panic!(\"expected typed elicitation\")" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 953; kind = "panic"; text = "panic!(\"expected routed request id\")" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 354; kind = "unreachable"; text = "unreachable!(\"each exchange returns or retries once\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 617; kind = "panic"; text = "panic!(\"expected streamable http transport for codex apps\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 646; kind = "panic"; text = "panic!(\"expected streamable http transport, got {other:?}\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 674; kind = "panic"; text = "panic!(\"expected streamable http transport, got {other:?}\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 702; kind = "panic"; text = "panic!(\"expected streamable http transport, got {other:?}\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 911; kind = "panic"; text = "panic!(\"expected streamable http transport, got {other:?}\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 917; kind = "panic"; text = "panic!(\"expected streamable http transport, got {other:?}\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 923; kind = "panic"; text = "panic!(\"expected streamable http transport, got {other:?}\")" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 266; kind = "unreachable"; text = "unreachable!(\"validated env_vars source `{source}`\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 52; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 94; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 120; kind = "panic"; text = "panic!(\"expected HTTP transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 166; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 176; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 188; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 198; kind = "panic"; text = "panic!(\"expected HTTP transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 349; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 391; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 495; kind = "panic"; text = "panic!(\"expected stdio transport\")" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 610; kind = "unreachable"; text = "unreachable!(\"expected HTTP transport\")" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 380; kind = "unreachable"; text = "unreachable!()" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1717; kind = "unreachable"; text = "unreachable!( \"non-local stdio MCP servers resolve an environment before launch\" )" };
  { source = "codex-mcp/src/runtime.rs"; line = 1810; kind = "panic"; text = "panic!(\"local stdio MCP should require a local environment\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1830; kind = "panic"; text = "panic!(\"local HTTP MCP should resolve: {error}\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1912; kind = "panic"; text = "panic!(\"unknown MCP environment should fail\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1936; kind = "unreachable"; text = "unreachable!(\"stdio helper should build stdio transport\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1945; kind = "panic"; text = "panic!(\"remote MCP should resolve: {error}\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1956; kind = "unreachable"; text = "unreachable!(\"HTTP helper should build streamable HTTP transport\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1962; kind = "panic"; text = "panic!(\"remote HTTP helper should be rejected\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1998; kind = "unreachable"; text = "unreachable!(\"stdio helper should build stdio transport\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 2009; kind = "panic"; text = "panic!(\"foreign cwd should resolve: {error}\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 2025; kind = "panic"; text = "panic!(\"local stdio MCP should resolve: {error}\")" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 61; kind = "panic"; text = "panic!(\"refresh completed before tools/list was released\")" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 80; kind = "panic"; text = "panic!(\"refresh completed before tools/list was released\")" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 531; kind = "panic"; text = "panic!(\"legacy elicitation/create must dispatch to the typed handler\")" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 537; kind = "panic"; text = "panic!(\"an omitted legacy elicitation mode must default to form\")" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 583; kind = "panic"; text = "panic!(\"omitted legacy elicitation mode must default to form\")" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 712; kind = "panic"; text = "panic!(\"meta must be an object\")" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 397; kind = "unreachable"; text = "unreachable!()" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 129; kind = "unreachable"; text = "unreachable!()" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 264; kind = "panic"; text = "panic!(\"expected the refresh token to take precedence\")" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 297; kind = "panic"; text = "panic!(\"expected the login's ID token\")" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 357; kind = "panic"; text = "panic!(\"unexpected change\")" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 403; kind = "panic"; text = "panic!(\"unexpected change\")" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 339; kind = "panic"; text = "panic!(\"selected the wrong enterprise exchange subject\")" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 67; kind = "unreachable"; text = "unreachable!()" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 62; kind = "unreachable"; text = "unreachable!(\"send test should not read process output\")" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 118; kind = "unreachable"; text = "unreachable!(\"recovery tests should not write process input\")" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 674; kind = "panic"; text = "panic!(\"expected HTTP {status} despite the truncated response\")" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 735; kind = "panic"; text = "panic!(\"expected a discovery error for rmcp Auto\")" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 338; kind = "panic"; text = "panic!(\"unexpected plaintext proxy-credential redirect behavior\")" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 377; kind = "panic"; text = "panic!(\"cross-origin {method} redirect must fail\")" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 136; kind = "panic"; text = "panic!(\"helper completed before cancellation\")" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 145; kind = "panic"; text = "panic!(\"failed to read helper PID: {error}\")" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 386; kind = "panic"; text = "panic!(\"unexpected test credential: {unexpected}\")" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 618; kind = "panic"; text = "panic!(\"expected exactly two requests\")" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 247; kind = "unreachable"; text = "unreachable!()" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 103; kind = "unreachable"; text = "unreachable!()" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 173; kind = "unreachable"; text = "unreachable!()" };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 136; kind = "panic"; text = "panic!(\"credential reread gate timed out\")" };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 146; kind = "panic"; text = "panic!(\"{REREAD_PANIC_SENTINEL}\")" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 636; kind = "panic"; text = "panic!(\"unexpected metric: {other:?}\")" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 14; kind = "panic"; text = "panic!(\"expected successful callback\")" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 59; kind = "panic"; text = "panic!(\"expected provider error\")" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 255; kind = "panic"; text = "panic!(\"OAuth requests must stream responses\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2207; kind = "unreachable"; text = "unreachable!(\"stdio discovery uses a stdio launch recipe\")" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2379; kind = "unreachable"; text = "unreachable!(\"service operation retry loop should return on success or final error\")" };
  { source = "rmcp-client/src/stdio_handshake.rs"; line = 57; kind = "unreachable"; text = "unreachable!(\"a late discovery reply is a response or error\")" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 199; kind = "panic"; text = "panic!(\"unexpected method: {other}\")" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 221; kind = "panic"; text = "panic!(\"unexpected elicitation\")" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 242; kind = "panic"; text = "panic!(\"modern negotiation must not downgrade\")" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 68; kind = "panic"; text = "panic!(\"tool completed before input: {result:?}\")" };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 91; kind = "panic"; text = "panic!(\"tool completed before prompting: {result:?}\")" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 52; kind = "panic"; text = "panic!(\"unexpected elicitation\")" };
  { source = "rmcp-client/src/tool_task_tests.rs"; line = 83; kind = "panic"; text = "panic!(\"poll finished before the write: {early:?}\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 89; kind = "panic"; text = "panic!(\"client initialized before handshake: {result:?}\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 145; kind = "panic"; text = "panic!(\"tool completed before response: {result:?}\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 178; kind = "panic"; text = "panic!(\"unexpected startup elicitation\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 206; kind = "panic"; text = "panic!(\"unexpected input\")" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 216; kind = "panic"; text = "panic!(\"request completed before a response: {result:?}\")" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 25; kind = "panic"; text = "panic!(\"cancelled or malformed verification must not reach the UI\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 138; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 270; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 326; kind = "panic"; text = "panic!(\"unexpected modern lifecycle request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 415; kind = "panic"; text = "panic!(\"unexpected redirected legacy method: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 478; kind = "panic"; text = "panic!(\"unexpected legacy MCP method: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 780; kind = "panic"; text = "panic!(\"unexpected modern request: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 829; kind = "panic"; text = "panic!(\"legacy mode must not use modern lifecycle: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 892; kind = "panic"; text = "panic!(\"unexpected legacy fallback request: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 932; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 957; kind = "panic"; text = "panic!(\"missing original discovery error: {error:#}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 986; kind = "panic"; text = "panic!(\"unexpected authentication fallback request: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1038; kind = "panic"; text = "panic!(\"unexpected retry fallback request: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1097; kind = "panic"; text = "panic!(\"unexpected {legacy_response} fallback request: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1188; kind = "panic"; text = "panic!(\"unexpected legacy fallback method: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1344; kind = "panic"; text = "panic!(\"unexpected method: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1452; kind = "panic"; text = "panic!(\"unexpected legacy fallback method: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1678; kind = "panic"; text = "panic!(\"unexpected HTTP {status} fallback request: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 24; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 141; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 162; kind = "panic"; text = "panic!(\"unexpected MCP method {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 215; kind = "panic"; text = "panic!(\"unexpected legacy MCP method {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 104; kind = "panic"; text = "panic!(\"unexpected elicitation mode: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 210; kind = "panic"; text = "panic!(\"unexpected MRTR request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 295; kind = "panic"; text = "panic!(\"unexpected MRTR request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 315; kind = "panic"; text = "panic!(\"expected standard MCP input\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 320; kind = "panic"; text = "panic!(\"expected form or URL input\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 486; kind = "panic"; text = "panic!(\"unexpected recovered MRTR attempt: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 489; kind = "panic"; text = "panic!(\"unexpected recovered MRTR request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 583; kind = "panic"; text = "panic!(\"unexpected resource MRTR request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 688; kind = "panic"; text = "panic!(\"unexpected SSE MRTR request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 761; kind = "panic"; text = "panic!(\"unexpected opaque state: {other}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 764; kind = "panic"; text = "panic!(\"unexpected state-only MRTR request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 156; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 249; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 296; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 305; kind = "panic"; text = "panic!(\"must not prompt\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 331; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 340; kind = "panic"; text = "panic!(\"must not prompt\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 389; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 447; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 496; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 550; kind = "panic"; text = "panic!(\"unexpected request: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 560; kind = "panic"; text = "panic!(\"shared input must use the calling chat's callback\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 601; kind = "panic"; text = "panic!(\"slow call must not ask for input\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 164; kind = "panic"; text = "panic!(\"unexpected task RPC or order: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 214; kind = "panic"; text = "panic!(\"unexpected task RPC or order: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 329; kind = "panic"; text = "panic!(\"unexpected task RPC: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 425; kind = "panic"; text = "panic!(\"unexpected RPC: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 523; kind = "panic"; text = "panic!(\"unexpected task RPC: {body}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 605; kind = "panic"; text = "panic!(\"unexpected RPC: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 630; kind = "panic"; text = "panic!(\"unexpected RPC: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 978; kind = "panic"; text = "panic!(\"unexpected task RPC or order: {other:?}\")" };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 150; kind = "panic"; text = "panic!(\"unexpected legacy SSE fallback request: {other}\")" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 152; kind = "panic"; text = "panic!(\"event cancellation should close the local stream without a POST\")" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 154; kind = "panic"; text = "panic!(\"unexpected Plugin Runtime request: {method:?}\")" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 257; kind = "panic"; text = "panic!(\"unexpected Plugin Runtime request: {method:?}\")" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1115; kind = "panic"; text = "panic!(\"expected HTTP headers helper\")" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 439; kind = "unreachable"; text = "unreachable!(\"scenario selected by parent test\")" };
]
