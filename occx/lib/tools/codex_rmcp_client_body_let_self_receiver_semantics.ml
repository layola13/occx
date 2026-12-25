(*
   Completeness deepening round 50 (2026-12-25, tools line):
   body-level remaining self-receiver let bindings
   [let <pat> = self.<member>...;] (465 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_self_receiver_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the rmcp-client 140 occurrences (test-file 19) semantic 1:1,
   each occurrence a record of source, line, end_line,
   pattern_kind ([ident] / [mut-ident] / [tuple] / [struct]),
   member_kind ([field] / [method] / [self-clone] /
   [tuple-field]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order. ococ overlap: OCaml records and
   objects spell receiver access without a Rust [self]
   surface; registered only, no replacement.
*)

open Codex_body_let_self_receiver_semantics

let bodied_occurrences = 140

let all_occurrences : self_receiver_let list = [
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = self.tools.clone();" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 587; end_line = 587;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = self.tools.clone();" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 603; end_line = 603;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovered = self.tools_discovered.load(Ordering::Acquire)\
      ;" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 668; end_line = 668;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let resources = self.resources.clone();" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = self.tools.clone();" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 297; end_line = 297;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let resources = self.resources.clone();" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 77; end_line = 77;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "block-head"; terminator = "semicolon";
    text = "let owner = self.clone();" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 123; end_line = 123;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let response = self.responses.clone().read_owned().await;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 186; end_line = 186;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let expected = self.source.endpoint();" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 215; end_line = 223;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let renewed = self.source.access_token().await.map_err(|error|\
       { if let Err(refusal) = self.authority.check_new_request() { \
      return refusal; } if is_authentication_required_error(&error) \
      { self.authority.revoke(); } auth_error(error) })?;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 248; end_line = 248;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut token = self.cached_token();" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 306; end_line = 306;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token = self.authenticate(&mut params).await?;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 311; end_line = 311;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = self.inner.http_request(params).await?;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 335; end_line = 335;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token = self.authenticate(&mut params).await?;" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 340; end_line = 340;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = self.inner.http_request_stream(params).await?;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 85; end_line = 85;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let identity = self.lock_identity.lock().unwrap().clone();" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let gate = self.credential_gate.lock().unwrap().take();" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 101; end_line = 101;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let renewal = self.renewals.fetch_add( 1, Ordering::SeqCst) + \
      1;" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let gate = self.renewal_gate.lock().unwrap().take();" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let send = self.inner.send(message);" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 179; end_line = 179;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let message = self.inner.receive().await?;" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let complete_line_bytes = self.bytes.len().saturating_sub(self\
      .pending_line_bytes);" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 126; end_line = 126;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let newline_index = self.scanned_len + relative_index;" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 127; end_line = 127;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut line = self.bytes.split_to(newline_index + 1);" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 357; end_line = 357;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let expected_seq = self.last_seq.saturating_add(1);" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 371; end_line = 371;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_seq = self.last_seq.saturating_add(1);" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 510; end_line = 510;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let program_name = self.program_name.clone();" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut writes = self.writes.lock().expect(\"writes lock\");" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 260; end_line = 260;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut headers = self.default_headers.clone();" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 277; end_line = 277;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_policy = self.redirect_policy(&headers);" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 391; end_line = 391;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut headers = self.default_headers.clone();" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 898; end_line = 898;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let post = self.post_message_inner(uri, message, session_id, a\
      uth_token, custom_headers);" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 961; end_line = 961;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut headers = self.default_headers.clone();" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 994; end_line = 994;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let redirect_policy = self.redirect_policy(&headers);" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1246; end_line = 1246;
    pattern_kind = "tuple"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let (reply, _) = self.reply.take().expect(\"parent reply is pe\
      nding\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1305; end_line = 1305;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = self.server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1321; end_line = 1321;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = self.server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1333; end_line = 1333;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let requests = self.server.received_requests().await.unwrap();" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 71; end_line = 71;
    pattern_kind = "tuple"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let (response, stream) = self.inner.http_request_stream(params\
      .clone()).await?;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut requests = self.requests.lock().expect(\"request recor\
      der lock\");" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delay = self.delay;" };
  { source = "rmcp-client/src/http_headers.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let cache = self.cache.lock().unwrap_or_else(PoisonError::into\
      _inner);" };
  { source = "rmcp-client/src/http_headers.rs"; line = 118; end_line = 118;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cache = self.cache.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/http_headers.rs"; line = 131; end_line = 131;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cache = self.cache.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/http_headers.rs"; line = 185; end_line = 185;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = self.apply_headers(params, &headers.values, deadl\
      ine)?;" };
  { source = "rmcp-client/src/http_headers.rs"; line = 299; end_line = 299;
    pattern_kind = "tuple"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (params, headers, deadline) = self.prepare_request(params)\
      .await?;" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy = self.initialize_id.is_some();" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matches_probe = self.probe_id.as_ref().is_some_and(matches\
      _id);" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let idless = self.probe_id.is_some() && id.is_none();" };
  { source = "rmcp-client/src/oauth.rs"; line = 287; end_line = 287;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.store.try_load(&DefaultKeyringStore, server_\
      name, url);" };
  { source = "rmcp-client/src/oauth.rs"; line = 866; end_line = 866;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let credentials = self.inner.last_credentials.lock().await;" };
  { source = "rmcp-client/src/oauth.rs"; line = 877; end_line = 877;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let manager = self.inner.authorization_manager.lock().await;" };
  { source = "rmcp-client/src/oauth.rs"; line = 883; end_line = 883;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let credential_guard = self.acquire_persistence_guard().await?\
      ;" };
  { source = "rmcp-client/src/oauth.rs"; line = 884; end_line = 884;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut manager = self.inner.authorization_manager.lock().awai\
      t;" };
  { source = "rmcp-client/src/oauth.rs"; line = 916; end_line = 916;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = self.stored_credentials().await;" };
  { source = "rmcp-client/src/oauth.rs"; line = 939; end_line = 939;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let last_credentials = self.inner.last_credentials.lock().awai\
      t;" };
  { source = "rmcp-client/src/oauth.rs"; line = 955; end_line = 955;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let last_credentials = self.inner.last_credentials.lock().awai\
      t;" };
  { source = "rmcp-client/src/oauth.rs"; line = 975; end_line = 975;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut last_credentials = self.inner.last_credentials.lock().\
      await;" };
  { source = "rmcp-client/src/oauth.rs"; line = 1021; end_line = 1021;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut last_credentials = self.inner.last_credentials.lock().\
      await;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 97; end_line = 97;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (guard, tokens) = self.lock_credentials( None).await?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 137; end_line = 137;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let cache = self.inner.last_credentials.lock().await;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 152; end_line = 152;
    pattern_kind = "tuple"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (guard, tokens) = self.lock_credentials(reuse.as_deref()).\
      await?;" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = self.inner.last_credentials.lock().await.clone(\
      );" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pinned = self.clone();" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 211; end_line = 211;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pinned = self.clone();" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = self.inner.last_credentials.lock().await;" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let persistor = self.clone();" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 118; end_line = 122;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let latest = self.inner.credential_store.load( keyring_store, \
      &self.inner.server_name, &self.inner.url, )?;" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let manager = self.inner.authorization_manager.clone();" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 143; end_line = 143;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = self.inner.authorization_manager.clone();" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 146; end_line = 146;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let previous = self.inner.last_credentials.lock().await;" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 174; end_line = 174;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let manager = self.inner.authorization_manager.clone();" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 256; end_line = 262;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.inner.credential_store.save_with_refresh_tel\
      emetry( keyring_store, &self.inner.server_name, Some(&latest),\
       &refreshed, tokio::task::try_id(), );" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 304; end_line = 308;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let replacement = self.inner.credential_store.load( keyring_st\
      ore, &self.inner.server_name, &self.inner.url, )?;" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 104; end_line = 117;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.originator.sync_scope(|| match self.backend \
      { Backend::File => load_oauth_tokens_from_file(server_name, ur\
      l) .context(\"failed to reread OAuth tokens from resolved file\
       storage\"), Backend::Keyring(keyring_backend_kind) => load_oa\
      uth_tokens_from_keyring( keyring_store, keyring_backend_kind, \
      server_name, url, ) .map_err(anyhow::Error::from) .context( \"\
      failed to reread OAuth tokens from resolved keyring storage; r\
      efusing file fallback\", ), });" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 167; end_line = 175;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.originator.sync_scope(|| match self.backend \
      { Backend::File => save_oauth_tokens_to_file(tokens), Backend:\
      :Keyring(keyring_backend_kind) => save_oauth_tokens_with_keyri\
      ng( keyring_store, keyring_backend_kind, server_name, tokens, \
      ), });" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 202; end_line = 229;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.originator.sync_scope(|| { let _store_lock =\
       OAuthStoreLock::acquire_for_write( OAuthStore::File, OAuthSto\
      reWriteOperation::Save, )?; let (key, current) = load_oauth_to\
      kens_from_file_with_lock_held(server_name, &tokens.url)? .ok_o\
      r(AuthError::AuthorizationRequired)?; if normalized_oauth_cred\
      entials(Some(&current)) != normalized_file_oauth_credentials(e\
      xpected) { return Err(AuthError::AuthorizationRequired.into())\
      ; } let mut store = read_fallback_file_unlocked()?.context(\"O\
      Auth file disappeared\")?; let entry = store .get_mut(&key) .c\
      ontext(\"OAuth file entry disappeared\")?; *entry = FallbackTo\
      kenEntry { server_name: current.server_name, server_url: curre\
      nt.url, executor_owned: entry.executor_owned, ..FallbackTokenE\
      ntry::from(tokens) }; write_fallback_file(&store) });" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 267; end_line = 299;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = self.originator.sync_scope(|| -> Result<_> { mat\
      ch self.backend { Backend::File => { store_lock = Some(OAuthSt\
      oreLock::acquire_for_write( OAuthStore::File, OAuthStoreWriteO\
      peration::RetireRefreshToken, )?); Ok( load_oauth_tokens_from_\
      file_with_lock_held(server_name, url)?.map( |(key, tokens)| { \
      file_key = Some(key); tokens }, ), ) } Backend::Keyring(AuthKe\
      yringBackendKind::Secrets) => { let guard = store_lock.insert(\
      OAuthStoreLock::acquire_for_write( OAuthStore::Secrets, OAuthS\
      toreWriteOperation::RetireRefreshToken, )?); load_oauth_tokens\
      _from_secrets_keyring(keyring_store, server_name, url, guard) \
      .map_err(anyhow::Error::from) } Backend::Keyring(AuthKeyringBa\
      ckendKind::Direct) => load_oauth_tokens_from_keyring( keyring_\
      store, AuthKeyringBackendKind::Direct, server_name, url, ) .ma\
      p_err(anyhow::Error::from), } });" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 358; end_line = 367;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.originator.sync_scope(|| match self.backend \
      { Backend::File => compute_store_key(server_name, url) .and_th\
      en(|key| delete_oauth_tokens_from_file(server_name, url, &key)\
      ), Backend::Keyring(AuthKeyringBackendKind::Direct) => { delet\
      e_oauth_tokens_from_direct_keyring(keyring_store, server_name,\
       url) } Backend::Keyring(AuthKeyringBackendKind::Secrets) => {\
       delete_oauth_tokens_from_secrets_keyring(keyring_store, serve\
      r_name, url) } });" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = self.clone();" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 475; end_line = 479;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let operation = self.execute_with_metadata_fallback( request.r\
      equest, request.redirect_policy, request.timeout, );" };
  { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let elapsed = self.started.elapsed();" };
  { source = "rmcp-client/src/ordered_byte_transport.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let send = self.inner.send(item);" };
  { source = "rmcp-client/src/parent_socket.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent = self.path.parent().ok_or(io::ErrorKind::InvalidIn\
      put)?;" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 148; end_line = 153;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let process = self.host.handle.as_ref().ok_or_else(|| { io::Er\
      ror::new( io::ErrorKind::PermissionDenied, \"Could not verify \
      MCP launch host\", ) })?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 876; end_line = 876;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let store_mode = self.store_mode;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 877; end_line = 877;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keyring_backend_kind = self.keyring_backend_kind;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 878; end_line = 878;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stored = self.complete(emit_browser_url).await?;" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 955; end_line = 955;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = self.server_name.clone();" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 959; end_line = 959;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let result = self.finish( false).await;" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 106; end_line = 106;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, refreshes) = self.authorization_state();" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 112; end_line = 112;
    pattern_kind = "tuple"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, refreshes) = self.authorization_state();" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let state = self.state.lock().unwrap_or_else(PoisonError::into\
      _inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 126; end_line = 126;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let state = self.state.lock().unwrap_or_else(PoisonError::into\
      _inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 131; end_line = 131;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 184; end_line = 184;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 215; end_line = 215;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 239; end_line = 239;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; member_kind = "self-clone";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cleanup = self.clone();" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 280; end_line = 280;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.inner.http_request(params).await;" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let cancellation = self.cancellation.child_token();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 888; end_line = 888;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut guard = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 915; end_line = 915;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut initialize_context = self.initialize_context.lock().aw\
      ait;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 919; end_line = 919;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let oauth_runtime = self.install_ready_session(session).await?\
      ;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 964; end_line = 964;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let cancellation = self.request_cancellation();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1031; end_line = 1031;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let result = self.list_tools(params, timeout).await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1097; end_line = 1097;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = self.request_cancellation();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1142; end_line = 1142;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = self.request_cancellation();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1190; end_line = 1190;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = self.request_cancellation();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1191; end_line = 1191;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requested_modern = self.protocol_mode != McpProtocolMode::\
      Legacy;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1231; end_line = 1231;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = self.request_cancellation();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1361; end_line = 1361;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requested_modern = self.protocol_mode != McpProtocolMode::\
      Legacy;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1583; end_line = 1583;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = self.request_cancellation();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1609; end_line = 1609;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let service = self.service().await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1632; end_line = 1632;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut guard = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1641; end_line = 1641;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1650; end_line = 1650;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let session = self.current_session().await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1654; end_line = 1654;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let session = self.reinitialize_after_session_expiry(&session)\
      .await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1665; end_line = 1665;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1674; end_line = 1674;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = self.oauth_runtime().await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1683; end_line = 1683;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let state = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1711; end_line = 1711;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut guard = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1995; end_line = 1995;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lifecycle = self.protocol_mode.client_lifecycle();" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2138; end_line = 2138;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fresh = self.launch_stdio_replacement(mode).await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2251; end_line = 2251;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut session = self.current_session().await?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2256; end_line = 2256;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recovery = self.reinitialize_after_session_expiry_inner(&s\
      ession, deadline);" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2307; end_line = 2313;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let recovered = self.reinitialize_after_session_expiry(&sessio\
      n) .await .inspect_err(|_| { if let TransportRecipe::Streamabl\
      eHttp { server_name, .. } = &self.transport_recipe { tracing::\
      error!(server = ?server_name, operation = label, \"MCP operati\
      on failed during session recovery\"); } })?;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2460; end_line = 2460;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = self.state.lock().await;" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2500; end_line = 2500;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_runtime = self.install_ready_session(session).await?\
      ;" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 56; end_line = 56;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let send = self.inner.send(message);" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session_expired = self.session_expired.clone();" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let service_cancellation = self.service_cancellation.clone();" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 141; end_line = 141;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let process = self.process.upgrade();" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let cleanup = self.local_cleanup.as_ref()?;" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 360; end_line = 360;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let fallback_cwd = self.fallback_cwd.clone();" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 842; end_line = 842;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let program_name = self.program_name.clone();" };
  { source = "rmcp-client/src/tool_list_changes.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let message = self.inner.receive().await?;" };
  { source = "rmcp-client/src/tool_task.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let poll = self.poll(interval, timeout);" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let servers = self.servers.clone();" };
]
