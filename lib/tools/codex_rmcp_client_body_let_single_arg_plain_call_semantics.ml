(* Completeness deepening round 72 (2026-12-26, tools
   line): body-level single-argument plain-identifier
   call let bindings [let x = callee(arg);] with
   exactly one argument and a plain identifier pattern
   (456 occurrences; see
   codex_body_let_single_arg_plain_call_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies rmcp-client 26
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, pattern_kind ([ident]
   throughout), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml plain function
   application is juxtaposition ([callee arg]), with
   no parenthesised argument list to reuse; registered
   only, no replacement. *)

open Codex_body_let_single_arg_plain_call_semantics

let bodied_occurrences = 26

let all_occurrences : single_arg_plain_call_let list = [
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 558; end_line = 558;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_method = request_mcp_method(&body_bytes);"; };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 117; end_line = 117;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receipt = finish_idp(credentials);"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 489; end_line = 493;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let jag = jag_response(&claims( &format!(\"{}/idp\", server.uri()), &format!(\"{}/as\", server.uri()), &format!(\"{}/mcp\", server.uri()), ));"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 207; end_line = 207;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client_id = Some(\"enterprise-client\");"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 100; end_line = 100;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keyring = FileKeyring(home.join(\"test-keyring\"));"; };
  { source = "rmcp-client/src/http_headers.rs"; line = 315; end_line = 315;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prevent_proxy_authorization_redirect = needs_redirect_check(&params);"; };
  { source = "rmcp-client/src/http_headers.rs"; line = 326; end_line = 326;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prevent_proxy_authorization_redirect = needs_redirect_check(&retry);"; };
  { source = "rmcp-client/src/oauth.rs"; line = 557; end_line = 557;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = save_oauth_tokens_to_file(tokens);"; };
  { source = "rmcp-client/src/oauth.rs"; line = 698; end_line = 698;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = save_oauth_tokens_to_file(tokens);"; };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 87; end_line = 88;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let generation = EnterpriseOAuthGeneration(Sha256::digest(random.secret().as_bytes()).into());"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1306; end_line = 1306;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = expired_tokens(&format!(\"{}/mcp\", server.uri()));"; };
  { source = "rmcp-client/src/parent_socket.rs"; line = 31; end_line = 31;
    pattern_kind = "ident";
    context = "after-attribute"; terminator = "semicolon";
    text = "let parent = Some(std::os::unix::process::parent_id());"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 938; end_line = 938;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expires_at = compute_expires_at_millis(&credentials);"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1565; end_line = 1565;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let error = login_discovery_error(cause);"; };
  { source = "rmcp-client/src/protocol_mode.rs"; line = 94; end_line = 94;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let modern_version = Some(OsStr::new(\"2026-07-28\"));"; };
  { source = "rmcp-client/src/stdio_handshake.rs"; line = 48; end_line = 48;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let mode = offered_restart_mode(&response.error);"; };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 928; end_line = 928;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_env_vars = remote_mcp_env_var_names(&env_vars);"; };
  { source = "rmcp-client/src/trace_context.rs"; line = 83; end_line = 83;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let meta = with_current_trace(params.as_mut().and_then(|params| params.meta.take()));"; };
  { source = "rmcp-client/src/user_verification_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let content = Some(json!({\"credentialId\": \"credential:用户/1=\", \"signature\": \"BAUG\"}));"; };
  { source = "rmcp-client/src/utils.rs"; line = 306; end_line = 320;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let names = remote_mcp_env_var_names(&[ \"LEGACY\".into(), McpServerEnvVar::Config { name: \"LOCAL\".to_string(), source: Some(\"local\".to_string()), }, McpServerEnvVar::Config { name: \"REMOTE\".to_string(), source: Some(\"remote\".to_string()), }, McpServerEnvVar::Config { name: \"openai_identity_token_file\".to_string(), source: Some(\"remote\".to_string()), }, ]);"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 570; end_line = 570;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = modern_discover_result(&body);"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 595; end_line = 595;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = modern_discover_result(&body);"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 583; end_line = 583;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_call = launch(\"first\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 588; end_line = 588;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_call = launch(\"second\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 955; end_line = 955;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let form = elicitation_request(\"form\");"; };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 179; end_line = 179;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let escaped = EscapedChild(read_pid(&child_pid_file)?);"; };
]
