(*
   Completeness deepening round 66 (2026-12-26, tools line): body-level
   chained-receiver message-annotated extraction let bindings
   [let x = <recv>.method(..).expect(msg);] /
   [let x = <recv>?.context(msg)?;] /
   [let x = <place>.with_context(|| ..)?;]
   (126 of 410 occurrences; see
   codex_body_let_chained_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies rmcp-client 126
   occurrences semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([method-call] / [try] /
   [field] / [place] / [macro-call] / [turbofish-call]), tail_kind
   ([expect] / [context] / [with_context]), context (what
   immediately precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap: OCaml binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [.expect(msg)] / anyhow [context]
   extraction convention; registered only, no replacement.
*)


open Codex_body_let_chained_message_extraction_semantics

let bodied_occurrences = 126

let all_occurrences : chained_message_extraction_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 427; end_line = 427;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let address = \
      listener.local_addr().expect(\"listener should have address\");"; };
  { source = "rmcp-client/src/auth_status.rs"; line = 561; end_line = 561;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let address = \
      listener.local_addr().expect(\"listener should have address\");"; };
  { source = "rmcp-client/src/auth_status.rs"; line = 832; end_line = 837;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let headers = http_client .headers .lock() \
      .expect(\"header recorder lock should not be poisoned\") \
      .clone() .expect(\"discovery should issue an HTTP request\");"; };
  { source = "rmcp-client/src/auth_status.rs"; line = 870; end_line = 870;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let address = \
      listener.local_addr().expect(\"listener should have address\");"; };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 231; end_line = 233;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let id = late_discovery_id .take() \
      .context(\"initialize must follow discover on the same pipe\")?;"; };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 528; end_line = 529;
    pattern_kind = "ident"; receiver_kind = "turbofish-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let request = \
      serde_json::from_value::<ServerRequest>(request) \
      .expect(\"legacy form elicitations must deserialize without a mode\");"; };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 322; end_line = 322;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let body = request.body_json::<Value>().expect(\"probe\");"; };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 271; end_line = 271;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let receiver = \
      receiver.lock().unwrap().take().expect(\"one request\");"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let port = callback.port().expect(\"actual listener port\");"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 326; end_line = 332;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = crate::stored_oauth_credentials( \
      CREDENTIAL_NAME, &issuer, \
      OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::Direct, )? .expect(\"stored grant\");"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 469; end_line = 480;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = tracing::subscriber::with_default( \
      tracing::subscriber::NoSubscriber::default(), || { \
      crate::stored_oauth_credentials( CREDENTIAL_NAME, &issuer, \
      OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::Direct, ) }, )? \
      .expect(\"stored grant\");"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 502; end_line = 508;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let snapshot = crate::stored_oauth_credential_snapshot( \
      &lease_tokens.server_name, &issuer, \
      OAuthCredentialsStoreMode::Keyring, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"keyring-backed snapshot\");"; };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 631; end_line = 633;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let save_error = save_error.context(EmaErrorDetail::new( \
      \"enterprise sign-in credential commit failed\", ));"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let fresh = stored(&issuer)?.expect(\"fresh grant\");"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 276; end_line = 283;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let generation_path = \
      fs::read_dir(home.join(\"mcp-oauth-locks\"))? \
      .filter_map(std::result::Result::ok) .map(|entry| \
      entry.path()) .find(|path| { path.extension() \
      .is_some_and(|ext| ext == \"enterprise-generation\") }) \
      .expect(\"persistent generation\");"; };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 312; end_line = 312;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut replacement = before.clone().expect(\"stored grant\");"; };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let requests = \
      recorder.requests.lock().expect(\"request recorder lock\");"; };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 149; end_line = 149;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let requests = \
      recorder.requests.lock().expect(\"request recorder lock\");"; };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 278; end_line = 278;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let requests = \
      recorder.requests.lock().expect(\"request recorder lock\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 45; end_line = 47;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = \
      HttpHeadersProvider::new(\"https://example.com\", &helper, \
      PathBuf::new()) .err() .expect(\"invalid granted helper\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 57; end_line = 60;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cwd = temp .path() .canonicalize() \
      .expect(\"canonical helper directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 590; end_line = 590;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut requests = requests.lock().expect(\"requests lock\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 616; end_line = 616;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let requests = \
      requests.into_inner().expect(\"recorded requests\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 492; end_line = 494;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let snapshot = backend .read_snapshot() \
      .context(\"failed to load MCP OAuth tokens from encrypted storage\")?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 814; end_line = 816;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let secrets_removed = manager .delete(&SecretScope::Global, \
      &secret_name) \
      .context(\"failed to delete OAuth tokens from encrypted storage\")?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1373; end_line = 1375;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let parent = path .parent() \
      .context(\"credentials file path has no parent directory\")?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1471; end_line = 1478;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved = \
      super::resolve_oauth_tokens_from_store_policy( &store, \
      &tokens.server_name, &tokens.url, \
      OAuthCredentialsStoreMode::Auto, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"tokens should load from keyring\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1496; end_line = 1503;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved = \
      super::resolve_oauth_tokens_from_store_policy( &store, \
      &tokens.server_name, &tokens.url, \
      OAuthCredentialsStoreMode::Auto, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"tokens should load from fallback\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1520; end_line = 1527;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved = \
      super::resolve_oauth_tokens_from_store_policy( &store, \
      &tokens.server_name, &tokens.url, \
      OAuthCredentialsStoreMode::Auto, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"tokens should load from fallback\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1555; end_line = 1557;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded = \
      ResolvedOAuthCredentialStore::keyring(AuthKeyringBackendKind::Direct) .load(&store, &keyring_tokens.server_name, &keyring_tokens.url)? .expect(\"tokens should load from the selected keyring store\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1580; end_line = 1580;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      store.saved_value(&key).expect(\"value saved to keyring\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1602; end_line = 1602;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let saved = \
      super::read_fallback_file_unlocked()?.expect(\"fallback file should load\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1604; end_line = 1604;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let entry = saved.get(&key).expect(\"entry for key\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1657; end_line = 1657;
    pattern_kind = "mut-ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut store = \
      read_fallback_file_unlocked()?.expect(\"saved credentials\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1725; end_line = 1727;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = manager .get(&SecretScope::Global, \
      &secret_name)? \
      .expect(\"tokens should be saved to encrypted storage\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1750; end_line = 1756;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded = super::load_oauth_tokens_from_keyring( &store, \
      AuthKeyringBackendKind::Secrets, &tokens.server_name, \
      &tokens.url, )? \
      .expect(\"tokens should load from encrypted storage\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1799; end_line = 1799;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let saved = \
      super::read_fallback_file_unlocked()?.expect(\"fallback file should load\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1853; end_line = 1853;
    pattern_kind = "mut-ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut entries = \
      read_fallback_file_unlocked()?.expect(\"stored credentials\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1875; end_line = 1875;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let remaining = \
      read_fallback_file_unlocked()?.expect(\"other credential\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1898; end_line = 1898;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let remaining = \
      read_fallback_file_unlocked()?.expect(\"legacy local credential\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1950; end_line = 1950;
    pattern_kind = "ident"; receiver_kind = "field";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expires_at = \
      tokens.expires_at.expect(\"expires_at should be set\");"; };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 155; end_line = 162;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let version_path = \
      std::fs::read_dir(home.path().join(\"mcp-oauth-locks\"))? \
      .filter_map(std::result::Result::ok) .map(|entry| \
      entry.path()) .find(|path| { path.extension() \
      .is_some_and(|ext| ext == \"enterprise-credential-version\") \
      }) .expect(\"credential version\");"; };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 19; end_line = 25;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let issuer = metadata .issuer .as_deref() .filter(|issuer| \
      !issuer.trim().is_empty()) .map(Url::parse) .transpose() \
      .context(\"OAuth authorization server issuer must be a valid URL\")?;"; };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 59; end_line = 65;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "with_context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let file = OpenOptions::new() .read(true) .write(true) \
      .create(true) .truncate(false) .open(&path) .with_context(|| \
      format!(\"failed to open OAuth refresh lock {}\", \
      path.display()))?;"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 216; end_line = 217;
    pattern_kind = "mut-ident"; receiver_kind = "try";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let mut store = \
      read_fallback_file_unlocked()?.context(\"OAuth file disappeared\")?;"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 219; end_line = 221;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let entry = store .get_mut(&key) \
      .context(\"OAuth file entry disappeared\")?;"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 318; end_line = 318;
    pattern_kind = "mut-ident"; receiver_kind = "try";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let mut store = \
      read_fallback_file_unlocked()?.context(\"OAuth file disappeared\")?;"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 320; end_line = 320;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let key = \
      file_key.context(\"missing loaded OAuth file key\")?;"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 121; end_line = 124;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let token_response = credentials .token_response .as_mut() \
      .expect(\"stored token response\");"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 134; end_line = 136;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let durable = authority .load(&keyring, \
      &initial.server_name, &initial.url)? \
      .expect(\"durable keyring credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 278; end_line = 278;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let expires_in = expires_in.expect(\"future token expiry\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 318; end_line = 320;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let saved = \
      load_oauth_tokens_from_file(&durable.server_name, \
      &durable.url) \
      .expect(\"read persisted refresh before retry\") \
      .expect(\"refresh must be persisted before retry\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 582; end_line = 583;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"refreshed credentials should be stored\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 753; end_line = 754;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"rejected refresh must preserve the durable credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 914; end_line = 915;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"a transient refresh failure must preserve durable credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1037; end_line = 1038;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"detached refresh should persist credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1091; end_line = 1092;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? .expect(\"new login must remain stored\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1136; end_line = 1137;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"the replacement must not be deleted or overwritten\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1161; end_line = 1162;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"failed refresh must preserve stored credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1178; end_line = 1179;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"successful retry must persist new credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1211; end_line = 1212;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = \
      load_oauth_tokens_from_file(&initial.server_name, \
      &initial.url)? \
      .expect(\"timed-out refresh must leave durable credentials present\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1600; end_line = 1600;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let entries = \
      read_fallback_file_unlocked()?.expect(\"File credentials\");"; };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1602; end_line = 1602;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let saved = \
      entries.get(&legacy_key).expect(\"original File entry\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 178; end_line = 185;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolved = resolve_oauth_tokens_from_store_policy( \
      &keyring_store, &expected.server_name, &expected.url, \
      OAuthCredentialsStoreMode::Auto, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"OAuth credentials written before the rmcp upgrade should remain readable\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 204; end_line = 211;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut child = Command::new(std::env::current_exe()?) \
      .arg(\"--exact\") .arg(LOCK_HOLDER_CHILD_TEST) \
      .arg(\"--ignored\") .env(\"CODEX_HOME\", env.path()) \
      .env(LOCK_HOLDER_READY_PATH_ENV, &ready_file) .spawn() \
      .context(\"spawn OAuth store lock holder test process\")?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 238; end_line = 240;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let status = child .wait() \
      .context(\"wait for killed OAuth store lock holder process\")?;"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 297; end_line = 298;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded = \
      load_oauth_tokens_from_file(&tokens.server_name, \
      &tokens.url)? \
      .expect(\"fallback File should remain independently writable\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 322; end_line = 323;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded = \
      load_oauth_tokens_from_file(&tokens.server_name, \
      &tokens.url)? \
      .expect(\"fallback File should remain independently readable\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 337; end_line = 339;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let snapshot = \
      stored_oauth_credential_snapshot(&tokens.server_name, \
      &tokens.url, file, direct)? \
      .expect(\"fallback credentials should exist before contention\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 373; end_line = 373;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contended = \
      refresh(&tokens.url)?.expect(\"the previous snapshot should be retained\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 384; end_line = 384;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let refreshed = \
      refresh(&tokens.url)?.expect(\"the unlocked store should still contain tokens\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 743; end_line = 744;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let file_tokens = \
      load_oauth_tokens_from_file(&tokens.server_name, \
      &tokens.url)? \
      .expect(\"a File credential read should coexist with another reader\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 754; end_line = 760;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let secrets_tokens = load_oauth_tokens_from_keyring( \
      &keyring_store, AuthKeyringBackendKind::Secrets, \
      &tokens.server_name, &tokens.url, )? \
      .expect(\"a Secrets credential read should coexist with another reader\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 783; end_line = 784;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded_first = \
      load_oauth_tokens_from_file(&first.server_name, &first.url)? \
      .expect(\"first server tokens should remain stored\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 785; end_line = 786;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded_second = \
      load_oauth_tokens_from_file(&second.server_name, \
      &second.url)? \
      .expect(\"second server tokens should be stored\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 800; end_line = 806;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded = complete_after_store_lock_contention( \
      env.path(), OAuthStore::File, || Ok(()), move || \
      load_oauth_tokens_from_file(&server_name, &url), )? \
      .expect(\"file credentials should remain readable after contention\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 870; end_line = 872;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = store .load(&keyring, &updated.server_name, \
      &updated.url)? .expect(\"updated credential was persisted\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 910; end_line = 916;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded_first = load_oauth_tokens_from_keyring( \
      &keyring_store, AuthKeyringBackendKind::Secrets, \
      &first.server_name, &first.url, )? \
      .expect(\"first server tokens should remain stored\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 917; end_line = 923;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded_second = load_oauth_tokens_from_keyring( \
      &keyring_store, AuthKeyringBackendKind::Secrets, \
      &second.server_name, &second.url, )? \
      .expect(\"second server tokens should be stored\");"; };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 944; end_line = 957;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let loaded = complete_after_store_lock_contention( \
      env.path(), OAuthStore::Secrets, || Ok(()), move || { \
      Ok(load_oauth_tokens_from_keyring( &store_for_load, \
      AuthKeyringBackendKind::Secrets, &server_name, &url, )?) }, \
      )? \
      .expect(\"encrypted credentials should remain readable after contention\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 555; end_line = 558;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let address = server .server_addr() .to_ip() \
      .context(\"unable to determine callback address\")?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1160; end_line = 1160;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let addr = \
      listener.local_addr().expect(\"read metadata listener addr\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1294; end_line = 1300;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let stored = stored_oauth_credentials( \
      \"issuer-persistence-test\", &server_url, \
      OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"OAuth login should persist credentials\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1451; end_line = 1461;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let csrf_state = Url::parse( &state .get_authorization_url() \
      .await .expect(\"retrieve authorization URL\"), ) \
      .expect(\"parse authorization URL\") .query_pairs() \
      .find(|(key, _)| key == \"state\") .map(|(_, value)| \
      value.into_owned()) \
      .expect(\"authorization URL should contain state\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1809; end_line = 1809;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let listener = \
      server.server_addr().to_ip().expect(\"callback address\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1844; end_line = 1844;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let address = \
      server.server_addr().to_ip().expect(\"callback address\");"; };
  { source = "rmcp-client/src/program_resolver.rs"; line = 136; end_line = 139;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path = env .mcp_env \
      .remove(std::ffi::OsStr::new(\"PATH\")) \
      .expect(\"test environment should include PATH\");"; };
  { source = "rmcp-client/src/request_hook.rs"; line = 212; end_line = 215;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let (leaf, parents) = edit .path() .split_last() \
      .context(\"Empty MCP metadata path\")?;"; };
  { source = "rmcp-client/src/request_hook.rs"; line = 263; end_line = 263;
    pattern_kind = "tuple"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (key, rest) = \
      path.split_first().context(\"Empty MCP metadata path\")?;"; };
  { source = "rmcp-client/src/request_hook.rs"; line = 281; end_line = 283;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let field = rest .first() \
      .context(\"Cannot replace or remove the whole MCP turn\")?;"; };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; receiver_kind = "place";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let meta = meta.expect(\"prepared metadata\");"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1395; end_line = 1398;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let info = service .peer() .peer_info() \
      .context(\"MCP session has no negotiated server capabilities\")?;"; };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2209; end_line = 2212;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let slot = self .stdio_process .as_ref() \
      .context(\"missing stdio process\")?;"; };
  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 60; end_line = 65;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let params = backend .params .lock() \
      .expect(\"recorded params lock should not be poisoned\") \
      .take() \
      .expect(\"executor start request should be recorded\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 666; end_line = 666;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut requests = recorded.lock().expect(\"requests lock\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 691; end_line = 691;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let requests = observed.lock().expect(\"requests lock\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 711; end_line = 711;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 821; end_line = 821;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 863; end_line = 863;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 974; end_line = 974;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1018; end_line = 1018;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1020; end_line = 1020;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut requests = recorded.lock().expect(\"requests lock\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1073; end_line = 1073;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1175; end_line = 1175;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1418; end_line = 1418;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1670; end_line = 1670;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 382; end_line = 382;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut sessions = \
      recorded_sessions.lock().expect(\"sessions lock\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 426; end_line = 426;
    pattern_kind = "mut-ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let mut calls = \
      recorded_calls.lock().expect(\"requests lock\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 620; end_line = 620;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let calls = calls.lock().expect(\"requests lock\");"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().context(\"missing JSON-RPC method\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 815; end_line = 815;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let body = \
      request.body_json::<Value>().expect(\"JSON-RPC request\");"; };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 109; end_line = 111;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let error = discovery .err() \
      .context(\"cross-origin OAuth metadata redirects must be rejected\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 234; end_line = 236;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let error = discovery .err() \
      .context(\"a mismatched issuer must not be accepted\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 393; end_line = 395;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = discovery .err() \
      .context(\"OAuth metadata redirect cycles must be rejected\")?;"; };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let method = \
      body[\"method\"].as_str().expect(\"JSON-RPC method\");"; };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 55; end_line = 57;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "with_context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let pid = trimmed .parse::<u32>() .with_context(|| \
      format!(\"failed to parse pid from {}\", path.display()))?;"; };
  { source = "rmcp-client/tests/resources.rs"; line = 79; end_line = 83;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let memo = list .resources .iter() .find(|resource| \
      resource.uri == RESOURCE_URI) \
      .expect(\"memo resource present\");"; };
  { source = "rmcp-client/tests/resources.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let text = \
      read.contents.first().expect(\"resource contents present\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1156; end_line = 1158;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let error = client .err() \
      .expect(\"a different client ID must be rejected\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 282; end_line = 288;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let file_snapshot = stored_oauth_credential_snapshot( \
      SERVER_NAME, &server_url, OAuthCredentialsStoreMode::Auto, \
      AuthKeyringBackendKind::Direct, )? \
      .expect(\"Auto should initially resolve the fallback File\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 413; end_line = 414;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let snapshot = stored_oauth_credential_snapshot(SERVER_NAME, \
      url, mode, backend)? \
      .context(\"expected the seeded credential\")?;"; };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 282; end_line = 288;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let after = stored_oauth_credentials( SERVER_NAME, \
      &server_url, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), )? \
      .expect(\"credentials are not deleted\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 348; end_line = 354;
    pattern_kind = "mut-ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let mut before = stored_oauth_credentials( SERVER_NAME, \
      &server_url, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), )? \
      .expect(\"saved credentials\");"; };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 460; end_line = 466;
    pattern_kind = "ident"; receiver_kind = "try";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let after = stored_oauth_credentials( SERVER_NAME, \
      &server_url, OAuthCredentialsStoreMode::File, \
      AuthKeyringBackendKind::default(), )? \
      .expect(\"credentials are not deleted\");"; };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 376; end_line = 379;
    pattern_kind = "ident"; receiver_kind = "method-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let stdout = child .stdout .take() \
      .context(\"failed to capture exec-server stdout\")?;"; }
]
