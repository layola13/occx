(* Completeness deepening round 73 (2026-12-26, tools
   line): body-level patterned plain-identifier call
   let bindings [let mut x = callee(..);] /
   [let (a, b) = callee(..);] with a [mut], tuple or
   slice pattern (466 occurrences; see
   codex_body_let_patterned_plain_call_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies rmcp-client 53 occurrences
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind, context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml plain function application is juxtaposition
   ([callee arg]), with no parenthesised argument
   list to reuse; registered only, no replacement.
   *)

open Codex_body_let_patterned_plain_call_semantics

let bodied_occurrences = 53

let all_occurrences : patterned_plain_call_let list = [
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 125; end_line = 132;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut exchange = request( &resource, Some(if issuer_matches { &issuer } else { \"https://other.example\" }), );"; };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 457; end_line = 457;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut exchange = request(&resource, Some(&issuer));"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 152; end_line = 152;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut jag = jag_response(&claims(&issuer, &audience, &resource));"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 320; end_line = 324;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut assertion = claims( &format!(\"{}/idp\", server.uri()), &format!(\"{}/as\", server.uri()), &format!(\"{}/mcp\", server.uri()), );"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 382; end_line = 382;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut jag = jag_response(&original);"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 96; end_line = 96;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut client, source, params) = fixture(endpoint);"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (client, source, params, mut requests) = controlled_fixture_for_endpoint(endpoint);"; };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 179; end_line = 179;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client, _source, params) = fixture(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 183; end_line = 183;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client, source, params) = fixture(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 213; end_line = 213;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut client, source, params) = fixture(&endpoint);"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 250; end_line = 250;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut client, _source, params) = fixture(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 286; end_line = 286;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client, _source, params) = fixture(&endpoint);"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 326; end_line = 326;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client, source, params) = fixture(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 378; end_line = 378;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client, source, params) = fixture(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 412; end_line = 412;
    pattern_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (client, source, mut params) = fixture(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 283; end_line = 283;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stored = credentials(asserted_issuer, \"user\", expires_at);"; };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 312; end_line = 326;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = retained_read_response( vec![ recovered_output( 5, ExecOutputStream::Stdout, b\"recovered stdout\\n\", ), recovered_output( 6, ExecOutputStream::Stderr, b\"recovered stderr\\n\", ), ], 9, );"; };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 354; end_line = 354;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = retained_read_response(Vec::new(), 5);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 336; end_line = 336;
    pattern_kind = "tuple";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mcp_method, mcp_request_id) = client_jsonrpc_message_fields(&message);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 776; end_line = 776;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut event_stream = sse_stream_from_body(body_stream, maximum_response_bytes);"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 313; end_line = 313;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cross_request = request(\"cross-origin\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 321; end_line = 321;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut redirect_request = request(\"redirect\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 976; end_line = 976;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut new_token_response = WrappedOAuthTokenResponse(credentials.clone());"; };
  { source = "rmcp-client/src/oauth/telemetry.rs"; line = 24; end_line = 24;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cause = Some(error);"; };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 164; end_line = 167;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cancellation = CancelOnDrop(match self { Self::Disabled => None, Self::OnDrop => Some((peer.clone(), handle.id.clone())), });"; };
  { source = "rmcp-client/src/tool_task.rs"; line = 300; end_line = 300;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut ready = try_join_all(prompts.values_mut());"; };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 10; end_line = 10;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (segments, _) = split_unquoted_segments(header);"; };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 156; end_line = 156;
    pattern_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let (segments, complete) = split_unquoted_segments(header);"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 228; end_line = 228;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = modern_discover_result(&body);"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 538; end_line = 538;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut response = modern_discover_result(&body);"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1077; end_line = 1077;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = modern_discover_result(&body);"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 23; end_line = 23;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut request = elicitation_request(\"form\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 136; end_line = 136;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut result = input_required(native_request());"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 105; end_line = 105;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut seed = task_status(\"working\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 141; end_line = 141;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 159; end_line = 159;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 191; end_line = 191;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"working\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 197; end_line = 197;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 203; end_line = 203;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 209; end_line = 209;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 283; end_line = 283;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 313; end_line = 313;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 317; end_line = 317;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 357; end_line = 357;
    pattern_kind = "mut-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 526; end_line = 526;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut seed = task_status(\"working\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 573; end_line = 573;
    pattern_kind = "mut-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 601; end_line = 601;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut seed = task_status(\"working\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 655; end_line = 655;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 842; end_line = 842;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut status = task_status(\"failed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 866; end_line = 866;
    pattern_kind = "mut-ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 918; end_line = 918;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"working\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 922; end_line = 922;
    pattern_kind = "mut-ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut status = task_status(\"completed\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 954; end_line = 954;
    pattern_kind = "mut-ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mut status = task_status(\"input_required\");"; };
]
