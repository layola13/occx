(*
   Completeness deepening round 67 (2026-12-26, tools line): body-level
   fallible non-method call let bindings
   [let x = f(<args>)?;] / [let x = Path::f(<args>)?;] /
   [let x = <chain>.collect::<Result<..>>()?;] /
   [let x = value?;]
   (191 of 469 occurrences; see
   codex_body_let_fallible_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies rmcp-client 191
   occurrences semantic 1:1 (rmcp-client 191), each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct]), call_kind ([plain-call] /
   [path-call] / [turbofish-call] / [macro-call] / [place] /
   [block]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml [let x = f ()] binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [?] propagation operator that exits
   the enclosing function before the name binds; registered
   only, no replacement.
*)


open Codex_body_let_fallible_call_semantics

let bodied_occurrences = 191

let all_occurrences : fallible_call_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 162; end_line = 162;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let default_headers = build_default_headers(http_headers, \
      env_http_headers)?;"; };
  { source = "rmcp-client/src/auth_status.rs"; line = 212; end_line = 212;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_headers = build_default_headers(http_headers, \
      env_http_headers)?;"; };
  { source = "rmcp-client/src/auth_status.rs"; line = 494; end_line = 502;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let status = \
      determine_streamable_http_auth_status_from_credentials( \
      \"server\", \"https://example.invalid/mcp\", env_var, headers, \
      None, OAuthCredentialsStoreMode::Disabled, \
      AuthKeyringBackendKind::default(), )?;"; };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 798; end_line = 798;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let args = Self::parse_call_args::<JsArgs>(&request, \"js\")?;"; };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 953; end_line = 953;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let args = Self::parse_call_args::<ImageScenarioArgs>(&request, \
      \"image_scenario\")?;"; };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 957; end_line = 957;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let args = Self::parse_call_args::<SyncArgs>(&request, \
      \"sync\")?;"; };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 961; end_line = 961;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let args = Self::parse_call_args::<SyncArgs>(&request, \
      \"sync_readonly\")?;"; };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 515; end_line = 519;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let www_authenticate_headers = request .www_authenticate_headers \
      .into_iter() .map(|value| \
      HeaderValue::from_str(&value).map_err(|_| \
      StatusCode::BAD_REQUEST)) .collect::<Result<Vec<_>, _>>()?;"; };
  { source = "rmcp-client/src/ema_auth.rs"; line = 199; end_line = 205;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let profile = advertised_capability( metadata .additional_fields \
      .get(\"authorization_grant_profiles_supported\"), \
      ID_JAG_GRANT_PROFILE, \"MCP authorization grant profiles\", )?;"; };
  { source = "rmcp-client/src/ema_auth.rs"; line = 206; end_line = 210;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grant = advertised_capability( \
      metadata.additional_fields.get(\"grant_types_supported\"), \
      JWT_BEARER_GRANT_TYPE, \"MCP authorization grant types\", )?;"; };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 368; end_line = 368;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resource = Url::parse(\"https://mcp.example/mcp\")?;"; };
  { source = "rmcp-client/src/ema_claims.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let claims = oidc_identity(assertion, expected_issuer, \
      expected_audience)?;"; };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 75; end_line = 81;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let idp_http = OAuthHttpClientAdapter::new_with_redirect_mode( \
      request.idp_http_client, build_default_headers( None, None)?, \
      request.idp_token_endpoint, false, \
      StreamableHttpRedirectMode::Legacy, )?;"; };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 82; end_line = 88;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_http = \
      OAuthHttpClientAdapter::new_with_redirect_mode( \
      request.resource_http_client, build_default_headers( None, \
      None)?, request.authorization_server_token_endpoint, false, \
      StreamableHttpRedirectMode::Legacy, )?;"; };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 223; end_line = 223;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let token = result?;"; };
  { source = "rmcp-client/src/ema_identity.rs"; line = 168; end_line = 175;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authentication = resolve_ema_client_auth( metadata \
      .additional_fields \
      .get(\"token_endpoint_auth_methods_supported\"), client_secret, \
      token_endpoint_auth_method, \"enterprise IdP\", )?;"; };
  { source = "rmcp-client/src/ema_identity.rs"; line = 249; end_line = 255;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = OAuthHttpClientAdapter::new_with_redirect_mode( \
      http_client, build_default_headers( None, None)?, issuer, false, \
      redirect_mode, )?;"; };
  { source = "rmcp-client/src/ema_resource.rs"; line = 103; end_line = 103;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut url = Url::parse(&parts.uri.to_string())?;"; };
  { source = "rmcp-client/src/ema_resource.rs"; line = 249; end_line = 249;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = Url::parse(request.server_url)?;"; };
  { source = "rmcp-client/src/ema_resource.rs"; line = 250; end_line = 250;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = \
      Url::parse(request.resource.unwrap_or(request.server_url))?;"; };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 337; end_line = 337;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback = Url::parse(callback_url)?;"; };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 404; end_line = 404;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut url = Url::parse(auth_url)?;"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 117; end_line = 117;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut callback = Url::parse(&query[\"redirect_uri\"])?;"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 313; end_line = 313;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = Url::parse(&authorization_url)?;"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 242; end_line = 242;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let before = stored(&issuer)?;"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 305; end_line = 305;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let before = stored(&issuer)?;"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 307; end_line = 307;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let version = fs::read(&version_path)?;"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 602; end_line = 606;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let reply = legacy_discovery_fallback_response( &message, reply, \
      allow_uncorrelated_http_rejection, )?;"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 759; end_line = 762;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reply = classify( JsonRpcMessage::Error(error), \
      initial_discovery && discovery_bad_request, )?;"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 792; end_line = 793;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = classify(response, false)?;"; };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 821; end_line = 821;
    pattern_kind = "tuple"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut event_stream, mut cancelled, cancellation) = state?;"; };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 317; end_line = 322;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let helper = with_http_headers_helper( \
      Environment::default_for_tests().get_http_client(), &url, \
      &codex_config::McpHttpHeadersHelper::new(PROXY_HEADERS_HELPER), \
      directory.path().to_path_buf(), )?;"; };
  { source = "rmcp-client/src/local_stdio_io/mod.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pipes = windows::Stdio::configure(&mut command)?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 45; end_line = 45;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (stdin, child_stdin) = connected_pipe(Direction::ChildReads, \
      &security)?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 46; end_line = 46;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (stdout, child_stdout) = \
      connected_pipe(Direction::ChildWrites, &security)?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 47; end_line = 47;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (stderr, child_stderr) = \
      connected_pipe(Direction::ChildWrites, &security)?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 112; end_line = 112;
    pattern_kind = "ident"; call_kind = "block";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = unsafe { \
      NamedPipeServer::from_raw_handle(server.into_raw_handle()) }?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 32; end_line = 32;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut stdout, mut child_stdout) = \
      connected_pipe(Direction::ChildWrites, &security)?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 38; end_line = 38;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut stdin, mut child_stdin) = \
      connected_pipe(Direction::ChildReads, &security)?;"; };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_server, child) = connected_pipe(Direction::ChildWrites, \
      &PipeSecurity::new()?)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 329; end_line = 335;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let resolved = resolve_oauth_tokens_from_store_policy( \
      &DefaultKeyringStore, server_name, url, store_mode, \
      keyring_backend_kind, )?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = \
      OAuthStoreLock::acquire_for_read(OAuthStore::Secrets)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 467; end_line = 467;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let key = compute_store_key(server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 501; end_line = 501;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secret_name = compute_secret_name(server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 533; end_line = 533;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let store_mode = EnabledStoreMode::require(store_mode)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 603; end_line = 603;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 641; end_line = 641;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secret_name = compute_secret_name(server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 656; end_line = 656;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 761; end_line = 761;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_removed = delete_oauth_tokens_from_file(server_name, \
      url, &key)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 779; end_line = 780;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let direct_removed = \
      delete_oauth_tokens_from_direct_keyring(keyring_store, \
      server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 781; end_line = 782;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secrets_removed = \
      delete_oauth_tokens_from_secrets_keyring(keyring_store, \
      server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 793; end_line = 793;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let key = compute_store_key(server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 813; end_line = 813;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secret_name = compute_secret_name(server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1096; end_line = 1096;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(server_name, url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1154; end_line = 1154;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1293; end_line = 1293;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let truncated = sha_256_prefix(&payload)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1305; end_line = 1305;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let key = compute_store_key(server_name, server_url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1378; end_line = 1378;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(store)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1379; end_line = 1379;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut file = open_fallback_file_for_write(&path)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1467; end_line = 1467;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(&tokens)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1468; end_line = 1468;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1515; end_line = 1515;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1546; end_line = 1546;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback_before = fs::read(&fallback_path)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1567; end_line = 1567;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1590; end_line = 1590;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1603; end_line = 1603;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1639; end_line = 1639;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file = open_fallback_file_for_write(&path)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1661; end_line = 1661;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = serde_json::to_vec(&store)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1706; end_line = 1706;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1707; end_line = 1707;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(&tokens)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1724; end_line = 1724;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secret_name = \
      super::compute_secret_name(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1766; end_line = 1766;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1767; end_line = 1767;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(&tokens)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1770; end_line = 1775;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let loaded = super::load_oauth_tokens_from_keyring( &store, \
      AuthKeyringBackendKind::Secrets, &tokens.server_name, \
      &tokens.url, )?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1800; end_line = 1800;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1810; end_line = 1810;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(&tokens)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1811; end_line = 1811;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1822; end_line = 1828;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = super::delete_oauth_tokens_from_keyring_and_file( \
      &store, EnabledStoreMode::Auto, AuthKeyringBackendKind::Secrets, \
      &tokens.server_name, &tokens.url, )?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1836; end_line = 1836;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secret_name = \
      super::compute_secret_name(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1849; end_line = 1849;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(&tokens)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1850; end_line = 1850;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1862; end_line = 1862;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_key = compute_store_key(&other.server_name, \
      &other.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1866; end_line = 1872;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = super::delete_oauth_tokens_from_keyring_and_file( \
      &store, EnabledStoreMode::Auto, AuthKeyringBackendKind::Direct, \
      &tokens.server_name, &tokens.url, )?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1885; end_line = 1885;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1886; end_line = 1886;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_key = compute_store_key(\"local:ema-idp:demo\", \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1908; end_line = 1908;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::to_string(&tokens)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1909; end_line = 1909;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1913; end_line = 1919;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = super::delete_oauth_tokens_from_keyring_and_file( \
      &store, EnabledStoreMode::Auto, AuthKeyringBackendKind::Direct, \
      &tokens.server_name, &tokens.url, )?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1931; end_line = 1931;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = super::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 116; end_line = 121;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let versions = EnterpriseOAuthGenerationFile::open( \
      &self.credentials.server_name, &self.credentials.url, \
      EnterpriseOAuthGenerationKind::Credential, &lock, )?;"; };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 158; end_line = 163;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let versions = EnterpriseOAuthGenerationFile::open( \
      &credentials.server_name, &credentials.url, \
      EnterpriseOAuthGenerationKind::Credential, &credential_lock, )?;"; };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 217; end_line = 222;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let versions = EnterpriseOAuthGenerationFile::open( \
      &previous.server_name, &previous.url, \
      EnterpriseOAuthGenerationKind::Credential, &credential_lock, )?;"; };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 70; end_line = 75;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let versions = EnterpriseOAuthGenerationFile::open( \
      &tokens.server_name, &tokens.url, \
      EnterpriseOAuthGenerationKind::Credential, &writer, )?;"; };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 260; end_line = 260;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 289; end_line = 289;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy_key = compute_store_key(\"ordinary-server\", \
      issuer)?;"; };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let key = super::compute_store_key(credential_name, issuer)?;"; };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let store_key = super::compute_store_key(server_name, url)?;"; };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 354; end_line = 354;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let credentials = \
      OAuthClientCredentials::resolve(oauth_config)?;"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 147; end_line = 147;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = \
      OAuthStoreLock::try_acquire_for_read(OAuthStore::Secrets)?;"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 307; end_line = 307;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = current?;"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 74; end_line = 75;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let aggregate_lock = \
      OAuthStoreLock::acquire_for_write(OAuthStore::File, \
      OAuthStoreWriteOperation::Save)?;"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let durable = load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let key = compute_store_key(&initial.server_name, \
      &initial.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&initial.server_name, \
      &initial.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 315; end_line = 316;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let aggregate_lock = \
      OAuthStoreLock::acquire_for_write(OAuthStore::File, \
      OAuthStoreWriteOperation::Save)?;"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 589; end_line = 594;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disk_credentials = stored_oauth_credentials( \
      &initial.server_name, &initial.url, \
      OAuthCredentialsStoreMode::File, AuthKeyringBackendKind::Direct, \
      )?;"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 617; end_line = 617;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&initial.server_name, \
      &initial.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1414; end_line = 1417;
    pattern_kind = "tuple"; call_kind = "macro-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first, second) = tokio::try_join!( \
      runtime.refresh_access_token(&rejected), \
      runtime.refresh_access_token(&rejected), )?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 175; end_line = 175;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = crate::oauth::compute_store_key(&expected.server_name, \
      &expected.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 449; end_line = 454;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let held_lock = OAuthStoreLock::acquire_in_with_mode( \
      codex_home, store, Duration::from_millis( 100), \
      OAuthStoreLockMode::Exclusive(OAuthStoreWriteOperation::Save), \
      )?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 500; end_line = 509;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let readers = (0..2) .map(|_| { \
      OAuthStoreLock::acquire_in_with_mode( env.path(), store, \
      Duration::from_millis( 100), OAuthStoreLockMode::Shared, ) }) \
      .collect::<Result<Vec<_>, _>>()?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 525; end_line = 530;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let writer = OAuthStoreLock::acquire_in_with_mode( env.path(), \
      store, Duration::from_millis( 100), \
      OAuthStoreLockMode::Exclusive(OAuthStoreWriteOperation::Save), \
      )?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 737; end_line = 742;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file_reader = OAuthStoreLock::acquire_in_with_mode( \
      env.path(), OAuthStore::File, Duration::from_millis( 100), \
      OAuthStoreLockMode::Shared, )?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 748; end_line = 753;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secrets_reader = OAuthStoreLock::acquire_in_with_mode( \
      env.path(), OAuthStore::Secrets, Duration::from_millis( 100), \
      OAuthStoreLockMode::Shared, )?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 809; end_line = 809;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = crate::oauth::compute_store_key(&tokens.server_name, \
      &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 812; end_line = 817;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = complete_after_store_lock_contention( env.path(), \
      OAuthStore::File, || Ok(()), move || \
      crate::oauth::delete_oauth_tokens_from_file(&server_name, &url, \
      &key), )?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 892; end_line = 892;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let first_serialized = serde_json::to_string(&first)?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 963; end_line = 974;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let removed = complete_after_store_lock_contention( env.path(), \
      OAuthStore::Secrets, || Ok(()), move || { \
      crate::oauth::delete_oauth_tokens_from_secrets_keyring( \
      &store_for_delete, &server_name, &url, ) }, )?;"; };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 24; end_line = 24;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 213; end_line = 213;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 317; end_line = 317;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = compute_store_key(&tokens.server_name, &tokens.url)?;"; };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 84; end_line = 84;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let callback_id = callback_id_from_server_url(server_url)?;"; };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let authorization = Url::parse(authorization_url)?;"; };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_mode = callback_mode(&metadata)?;"; };
  { source = "rmcp-client/src/oauth_client_registration.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed_redirect_uri = Url::parse(&redirect_uri)?;"; };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 460; end_line = 469;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_headers = build_default_headers( \
      Some(HashMap::from([ ( \"Authorization\".to_string(), \
      RESOURCE_AUTHORIZATION.to_string(), ), \
      (\"X-Api-Key\".to_string(), RESOURCE_API_KEY.to_string()), ])), \
      None, )?;"; };
  { source = "rmcp-client/src/oauth_discovery.rs"; line = 27; end_line = 33;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let client = OAuthHttpClientAdapter::new_with_redirect_mode( \
      http_client, HeaderMap::new(), url, false, \
      StreamableHttpRedirectMode::Legacy, )?;"; };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 267; end_line = 276;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let headers = headers .iter() .map(|(name, value)| { \
      Ok(HttpHeader { name: name.as_str().to_string(), value: \
      value.to_str().map_err(oauth_http_client_error)?.to_string(), \
      value_env_var: None, }) }) .collect::<Result<Vec<_>, \
      OAuthHttpClientError>>()?;"; };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 356; end_line = 364;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let adapter = OAuthHttpClientAdapter::new_with_redirect_mode( \
      Arc::new(RouteAwareHttpClient::new(HttpClientFactory::new( \
      OutboundProxyPolicy::ReqwestDefault, ))), \
      build_default_headers(Some(configured_headers), None)?, \
      &resource_url, true, redirect_mode, )?;"; };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 20; end_line = 20;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = UnixListener::bind(&path)?;"; };
  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let listener = \
      std::os::unix::net::UnixListener::bind(&socket.path)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 663; end_line = 663;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credentials = \
      OAuthClientCredentials::resolve(oauth_config)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 665; end_line = 665;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_port = resolve_callback_port(callback_port)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 668; end_line = 673;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (ip, port) = enterprise_callback_settings( server_url, \
      oauth_client_id, callback_url, callback_port, )?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 678; end_line = 678;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_id = callback_id_from_server_url(server_url)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 702; end_line = 702;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_headers = build_default_headers(http_headers, \
      env_http_headers)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 779; end_line = 779;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_uri = resolve_redirect_uri(&server, callback_url)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 786; end_line = 786;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut redirect = Url::parse(&redirect_uri)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 836; end_line = 836;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_path = \
      callback_path_from_redirect_uri(&redirect_uri)?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1224; end_line = 1224;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stream = TcpStream::connect((host, port))?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1278; end_line = 1278;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_url = Url::parse(&flow.authorization_url())?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1286; end_line = 1286;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut callback_url = Url::parse(redirect_uri)?;"; };
  { source = "rmcp-client/src/program_resolver.rs"; line = 146; end_line = 146;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = resolve(program, &env.mcp_env, \
      std::env::current_dir()?.as_path())?;"; };
  { source = "rmcp-client/src/program_resolver.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_env = create_env_for_mcp_server(Some(extra_env), &[])?;"; };
  { source = "rmcp-client/src/request_hook.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let turn = serde_json::from_str::<Value>(text)?;"; };
  { source = "rmcp-client/src/request_hook.rs"; line = 170; end_line = 170;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let original = read_only_marker(before)?;"; };
  { source = "rmcp-client/src/request_hook.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let edited = read_only_marker(after)?;"; };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 159; end_line = 161;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let original = \
      serde_json::from_value::<Option<RequestMetaObject>>( \
      json!({(turn):{\"mcp_request_meta\":invalid}}), )?;"; };
  { source = "rmcp-client/src/request_input.rs"; line = 180; end_line = 183;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = requests .into_iter() .map(|(key, value)| \
      parse_input(value).map(|request| (key, request))) \
      .collect::<Result<Vec<_>, _>>()?;"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1812; end_line = 1813;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let default_headers = \
      build_default_headers(http_headers.clone(), \
      env_http_headers.clone())?;"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2346; end_line = 2346;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let attempt_timeout = remaining_operation_timeout(label, \
      timeout, retry_deadline)?;"; };
  { source = "rmcp-client/src/service_error.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let error = error.downcast_ref::<ClientOperationError>()?;"; };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 520; end_line = 520;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stdio = local_stdio_io::spawn(command)?;"; };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 88; end_line = 88;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut attempt_timeout = remaining_initialize_timeout(timeout, \
      retry_deadline)?;"; };
  { source = "rmcp-client/src/tool_task.rs"; line = 368; end_line = 368;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let request = request_input::standard_input(request)?;"; };
  { source = "rmcp-client/src/trace_context_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let params_only = serde_json::to_value(&request)?;"; };
  { source = "rmcp-client/src/trace_context_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let merged = serde_json::to_value(&request)?;"; };
  { source = "rmcp-client/src/utils.rs"; line = 20; end_line = 20;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let additional_env_vars = local_stdio_env_var_names(env_vars)?;"; };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 177; end_line = 177;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (scheme, parameter) = parse_challenge_start(segment)?;"; };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 236; end_line = 236;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_mcp_2026_stdio_server\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 292; end_line = 292;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = result?;"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let body = request.body_json::<Value>()?;"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 839; end_line = 839;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = serde_json::to_value(&expected)?;"; };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_mcp_2026_stdio_server\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 72; end_line = 72;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_stdio_server\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 74; end_line = 74;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_dir = std::env::var(\"CODEX_MCP_TEST_SERVER_CWD\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 150; end_line = 150;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_mcp_2026_discovery_stdio_server\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 216; end_line = 216;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_stdio_server\")?;"; };
  { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let python = which::which(\"python3\")?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_stdio_server\")?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 141; end_line = 141;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_stdio_server\")?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 202; end_line = 202;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let console_state = \
      std::fs::read_to_string(&console_state_file)?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 203; end_line = 205;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_pid = std::fs::read_to_string(&server_pid_file)? \
      .trim() .parse::<u32>()?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_process = open_process_for_wait(server_pid)?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 224; end_line = 224;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \
      codex_utils_cargo_bin::cargo_bin(\"test_stdio_server\")?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 288; end_line = 290;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_pid = std::fs::read_to_string(server_pid_file)? \
      .trim() .parse::<u32>()?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 291; end_line = 293;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let descendant_pid = \
      std::fs::read_to_string(descendant_pid_file)? .trim() \
      .parse::<u32>()?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 294; end_line = 294;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_process = open_process_for_wait(server_pid)?;"; };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 295; end_line = 295;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let descendant_process = open_process_for_wait(descendant_pid)?;"; };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let pid = fs::read_to_string(path)?.trim().parse::<i32>()?;"; };
  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 178; end_line = 178;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_pid = read_pid(&server_pid_file)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 191; end_line = 191;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server_url = std::env::var(CHILD_SERVER_URL_ENV)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 605; end_line = 606;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let persisted_credentials = \
      std::fs::read_to_string(codex_home.path().join(\".credentials.json\"))?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1045; end_line = 1045;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server_url = std::env::var(CHILD_SERVER_URL_ENV)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1167; end_line = 1167;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let client = client?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1180; end_line = 1180;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server_url = std::env::var(CHILD_SERVER_URL_ENV)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1225; end_line = 1225;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let server_url = std::env::var(CHILD_SERVER_URL_ENV)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 272; end_line = 272;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base_url = std::env::var(CHILD_SERVER_URL_ENV)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let scenario = std::env::var(SCENARIO_ENV)?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 435; end_line = 435;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let result = result?;"; };
]
