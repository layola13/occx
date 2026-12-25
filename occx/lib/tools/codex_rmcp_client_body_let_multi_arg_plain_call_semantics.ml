(* Completeness deepening round 71 (2026-12-26, tools
   line): body-level multi-argument plain-identifier
   call let bindings [let x = callee(<args>);] with at
   least two arguments and a plain identifier pattern
   (508 occurrences; see
   codex_body_let_multi_arg_plain_call_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies rmcp 62 (rmcp-client 62)
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, pattern_kind ([ident]
   throughout), context (what immediately precedes
   the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml plain function
   application is juxtaposition ([callee arg1 arg2]),
   with no parenthesised comma argument list to
   reuse; registered only, no replacement. *)

open Codex_body_let_multi_arg_plain_call_semantics

let bodied_occurrences = 62

let all_occurrences : multi_arg_plain_call_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 95; end_line = 95;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let has_configured_headers = has_configured_headers(&http_headers, &env_http_headers);"; };
  { source = "rmcp-client/src/auth_status.rs"; line = 211; end_line = 211;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let has_configured_headers = has_configured_headers(&http_headers, &env_http_headers);"; };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 78; end_line = 78;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let newline = memchr(b'\\n', bytes);"; };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 155; end_line = 155;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = restore_context_meta(request, meta);"; };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 488; end_line = 494;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let request = restore_context_meta( Elicitation::Mcp(form_request( None)), meta(json!({ \"progressToken\": \"progress-token\", \"persist\": [\"session\", \"always\"], })), );"; };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 213; end_line = 213;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exchange = request(&resource, Some(&issuer));"; };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 353; end_line = 353;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exchange = request(&resource, None);"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 377; end_line = 381;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = claims( &format!(\"{}/idp\", server.uri()), &format!(\"{}/as\", server.uri()), &format!(\"{}/mcp\", server.uri()), );"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 449; end_line = 449;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let original = claims(\"https://idp.example\", \"idp-client\", \"https://mcp.example\");"; };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 184; end_line = 184;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stored = credentials(&issuer, \"user\", 0);"; };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 194; end_line = 194;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = request(&issuer, &snapshot);"; };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 256; end_line = 256;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stored = credentials(&issuer, \"user\", 0);"; };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 321; end_line = 321;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = credentials(&issuer, \"user\", 0);"; };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 390; end_line = 390;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expired = credentials(issuer, \"user\", 0);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 586; end_line = 586;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let content_type = response_header(&response.headers, CONTENT_TYPE);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 587; end_line = 587;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_id = response_header(&response.headers, HEADER_SESSION_ID);"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 661; end_line = 661;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let challenge = response_header(&response.headers, WWW_AUTHENTICATE.as_str());"; };
  { source = "rmcp-client/src/oauth.rs"; line = 562; end_line = 568;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = save_oauth_tokens_with_keyring_and_cleanup_file( &keyring_store, store_mode, keyring_backend_kind, server_name, tokens, );"; };
  { source = "rmcp-client/src/oauth.rs"; line = 658; end_line = 658;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = delete_oauth_tokens_from_file(server_name, &tokens.url, &key);"; };
  { source = "rmcp-client/src/oauth.rs"; line = 678; end_line = 684;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = save_oauth_tokens_with_keyring_and_cleanup_file( keyring_store, EnabledStoreMode::Auto, keyring_backend_kind, server_name, tokens, );"; };
  { source = "rmcp-client/src/oauth.rs"; line = 746; end_line = 747;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let keyring_result = delete_oauth_tokens_from_keyring(keyring_store, keyring_backend_kind, server_name, url);"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1205; end_line = 1205;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let removed = remove_file_credential(&mut store, server_name, url, key);"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1683; end_line = 1683;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let linked = symlink(&target, &path);"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 404; end_line = 409;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = load_oauth_tokens_from_keyring( keyring_store, keyring_backend_kind, server_name, url, );"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 418; end_line = 418;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = load_oauth_tokens_from_file(server_name, url);"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 435; end_line = 435;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = load_oauth_tokens_from_file(server_name, url);"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 450; end_line = 450;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = load_oauth_tokens_from_file(server_name, url);"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 459; end_line = 464;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let result = load_oauth_tokens_from_keyring( keyring_store, keyring_backend_kind, server_name, url, );"; };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 134; end_line = 134;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let path = oauth_store_lock_path(codex_home, store);"; };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 256; end_line = 261;
    pattern_kind = "ident";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let redirect_policy = oauth_redirect_policy( self.redirect_mode, &headers, self.has_configured_headers, redirect_policy, );"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 837; end_line = 841;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_url = append_query_param( &oauth_state.get_authorization_url().await?, \"resource\", oauth_resource, );"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1683; end_line = 1683;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback(\"/callback?code=abc&state=xyz\", \"/callback\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1689; end_line = 1692;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback( \"/callback?code=abc&state=xyz&iss=https%3A%2F%2Fissuer.example\", \"/callback\", );"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1705; end_line = 1705;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback(\"/oauth/callback?code=abc&state=xyz\", \"/oauth/callback\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1711; end_line = 1712;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback(\"/callback/abc123?code=abc&state=xyz\", \"/callback/abc123\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1718; end_line = 1718;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback(\"/callback?code=abc&state=xyz\", \"/callback/abc123\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1724; end_line = 1724;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback(\"/callback?code=abc&state=xyz\", \"/oauth/callback\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1730; end_line = 1733;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_oauth_callback( \"/callback?error=invalid_scope&error_description=scope%20rejected\", \"/callback\", );"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1860; end_line = 1864;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let url = append_query_param( \"https://example.com/authorize?scope=read\", \"resource\", Some(\"https://api.example.com\"), );"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1874; end_line = 1878;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let url = append_query_param( \"https://example.com/authorize?scope=read\", \"resource\", Some(\"   \"), );"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1885; end_line = 1885;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let url = append_query_param(\"not a url\", \"resource\", Some(\"api/resource\"));"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1935; end_line = 1936;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = spawn_http_transport(adapter, http_config, initialize_cancellation);"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1963; end_line = 1964;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = spawn_http_transport(adapter, http_config, initialize_cancellation);"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2610; end_line = 2614;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = spawn_http_transport( OAuthStreamableHttpClient::new(http_client, runtime.clone()), StreamableHttpClientTransportConfig::with_uri(url.to_string()), initialize_cancellation, );"; };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 927; end_line = 927;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let envs = create_env_overlay_for_remote_mcp_server(env, &env_vars);"; };
  { source = "rmcp-client/src/tool_input_tests.rs"; line = 54; end_line = 54;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service, client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 364; end_line = 364;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service, client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 461; end_line = 461;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service, client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 517; end_line = 517;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service, client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 576; end_line = 576;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service, client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service, client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 80; end_line = 80;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service.clone(), client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 135; end_line = 135;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service.clone(), client_transport, None);"; };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 191; end_line = 191;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let client = serve_directly(service(), client_transport, None);"; };
  { source = "rmcp-client/src/utils.rs"; line = 261; end_line = 267;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = create_env_overlay_for_remote_mcp_server( Some(HashMap::from([( OsString::from(\"OpenAI_Federation_Rule_Id\"), OsString::from(\"rule\"), )])), &[custom_var.into()], );"; };
  { source = "rmcp-client/src/utils.rs"; line = 284; end_line = 296;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = create_env_overlay_for_remote_mcp_server( None, &[ McpServerEnvVar::Config { name: remote_var.to_string(), source: Some(\"remote\".to_string()), }, McpServerEnvVar::Config { name: local_var.to_string(), source: Some(\"local\".to_string()), }, ], );"; };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let projected = discovery_challenges(header, &resource);"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 219; end_line = 219;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = response(action.clone(), content.clone());"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 409; end_line = 409;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let response = response(action.clone(), content.clone());"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 274; end_line = 274;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_tokens = stored_tokens(&server_url, FILE_ACCESS_TOKEN);"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 289; end_line = 289;
    pattern_kind = "ident";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keyring_tokens = stored_tokens(&server_url, KEYRING_ACCESS_TOKEN);"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 411; end_line = 411;
    pattern_kind = "ident";
    context = "block-head"; terminator = "semicolon";
    text = "let tokens = stored_tokens(url, token);"; };
]
