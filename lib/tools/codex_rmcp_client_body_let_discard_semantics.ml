(* Completeness deepening round 44 (2026-12-25, tools
   line): body-level remaining discard-pattern let
   bindings [let _ = <initializer>;] / [let _<name> =
   <initializer>;] (453 occurrences over 15 of
   the 18 owning crates; see
   codex_body_let_discard_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the rmcp-client share: 153 occurrences (test-file 85)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([underscore] /
   [underscore-ident]), init_kind (initializer head
   form), context (what immediately precedes the
   binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml spells these [let _ = ..] / [ignore (..)]
   and [let _name = ..] but has no deterministic
   drop for the held form; registered only, no
   replacement. *)

open Codex_body_let_discard_semantics

let bodied_occurrences = 153

let all_occurrences : let_discard list = [

  { source = "rmcp-client/src/auth_status.rs"; line = 534; end_line = 534;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _guard = EnvVarGuard::set(\"CODEX_RMCP_CLIENT_AUTH_ST\
      ATUS_TEST_TOKEN\", \"Bearer token\");" };

  { source = "rmcp-client/src/auth_status.rs"; line = 662; end_line = 662;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = crate::oauth::test_support::TempCodexHome::ne\
      w();" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1221; end_line = 1221;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = child.kill();" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1222; end_line = 1222;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = child.wait();" };

  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 183; end_line = 183;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _pause = self.pause_state.enter();" };

  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 331; end_line = 331;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = cancel.send(());" };

  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 402; end_line = 402;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 478; end_line = 483;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _exclusive = tokio::time::timeout( std::time::Duratio\
      n::from_secs(1), RefreshCredentialLock::acquire_for_server(&to\
      kens.server_name, &idp), ) .await .expect(\"failed exchange mu\
      st not retain the credential lock\")?;" };

  { source = "rmcp-client/src/ema_http_client.rs"; line = 119; end_line = 119;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _responses = self.responses.clone().write_owned().awa\
      it;" };

  { source = "rmcp-client/src/ema_http_client.rs"; line = 209; end_line = 211;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _renewal = self.renewal.acquire().await.map_err(|_| {\
       ExecServerError::HttpRequest(\"enterprise token renewal gate \
      closed\".to_string()) })?;" };

  { source = "rmcp-client/src/ema_http_client.rs"; line = 305; end_line = 305;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _authority = self.authority.acquire().await?;" };

  { source = "rmcp-client/src/ema_http_client.rs"; line = 334; end_line = 334;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _authority = self.authority.acquire().await?;" };

  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.entered.send(());" };

  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 59; end_line = 59;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.release.await;" };

  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 93; end_line = 96;
    pattern_kind = "underscore-ident"; init_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _lease = CredentialLease { source: Arc::clone(self), \
      _lock: lock, };" };

  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 226; end_line = 226;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = release_tx.send(());" };

  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 302; end_line = 304;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = chunks .send(Ok(bytes::Bytes::from_static(b\"data\
      : second\\n\\n\"))) .await;" };

  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 307; end_line = 307;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = server.await;" };

  { source = "rmcp-client/src/ema_identity.rs"; line = 223; end_line = 223;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _credential_lock = credential_lock;" };

  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 181; end_line = 181;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 242; end_line = 246;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let _released = tokio::time::timeout( REREAD_TEST_TIMEOUT\
      , RefreshCredentialLock::acquire_for_server(&stored.server_nam\
      e, &issuer), ) .await??;" };

  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 267; end_line = 267;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _released = RefreshCredentialLock::acquire_for_server\
      (&stored.server_name, &issuer).await?;" };

  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 273; end_line = 273;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 317; end_line = 317;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/event_notification_transport.rs"; line = 236; end_line = 242;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = route.send( CustomNotification::new( \"notificati\
      ons/events/terminated\", None, ), 0, );" };

  { source = "rmcp-client/src/executor_process_transport.rs"; line = 241; end_line = 244;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _stdin_write_permit = stdin_write_semaphore .acquire(\
      ) .await .map_err(io::Error::other)?;" };

  { source = "rmcp-client/src/http_client_adapter.rs"; line = 332; end_line = 332;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = cancellation.send(());" };

  { source = "rmcp-client/src/http_client_adapter.rs"; line = 372; end_line = 372;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = rejection.set(error.to_string());" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 728; end_line = 731;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _mock = Mock::given(method(\"POST\")) .respond_with(r\
      esponse) .mount_as_scoped(&server) .await;" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 750; end_line = 753;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _mock = Mock::given(method(\"POST\")) .respond_with(r\
      esponse) .mount_as_scoped(&server) .await;" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 965; end_line = 965;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = tokio::io::copy(&mut socket, &mut tokio::io::sink\
      ()).await;" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1181; end_line = 1181;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = ready_tx.send(());" };

  { source = "rmcp-client/src/http_client_redirect.rs"; line = 162; end_line = 162;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = referer.set_username(\"\");" };

  { source = "rmcp-client/src/http_client_redirect.rs"; line = 163; end_line = 163;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = referer.set_password(None);" };

  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _guard = runtime.enter();" };

  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 49; end_line = 49;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _guard = runtime.enter();" };

  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 62; end_line = 62;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = tx.send(outcome);" };

  { source = "rmcp-client/src/oauth.rs"; line = 617; end_line = 618;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::acquire_for_write(OAuth\
      Store::Secrets, OAuthStoreWriteOperation::Save)?;" };

  { source = "rmcp-client/src/oauth.rs"; line = 804; end_line = 805;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::acquire_for_write(OAuth\
      Store::Secrets, OAuthStoreWriteOperation::Delete)?;" };

  { source = "rmcp-client/src/oauth.rs"; line = 1082; end_line = 1082;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::acquire_for_read(OAuthS\
      tore::File)?;" };

  { source = "rmcp-client/src/oauth.rs"; line = 1147; end_line = 1148;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::acquire_for_write(OAuth\
      Store::File, OAuthStoreWriteOperation::Save)?;" };

  { source = "rmcp-client/src/oauth.rs"; line = 1191; end_line = 1192;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::acquire_for_write(OAuth\
      Store::File, OAuthStoreWriteOperation::Delete)?;" };

  { source = "rmcp-client/src/oauth.rs"; line = 1422; end_line = 1422;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1463; end_line = 1463;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1489; end_line = 1489;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1511; end_line = 1511;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1535; end_line = 1535;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1564; end_line = 1564;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1587; end_line = 1587;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1637; end_line = 1637;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1738; end_line = 1738;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1763; end_line = 1763;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1846; end_line = 1846;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1882; end_line = 1882;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1905; end_line = 1905;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth.rs"; line = 1928; end_line = 1928;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 305; end_line = 305;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _guard = guard;" };

  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 340; end_line = 340;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _guard = guard;" };

  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 409; end_line = 409;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _guard = guard;" };

  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 210; end_line = 210;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cancel_on_drop = cancelled.clone().drop_guard();" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 112; end_line = 113;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _reader = RefreshCredentialLock::acquire_for_server(&\
      tokens.server_name, &tokens.url).await?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 227; end_line = 227;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 234; end_line = 234;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _active_request = pinned.acquire_current_ema_credenti\
      als().await?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 248; end_line = 248;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 261; end_line = 261;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = RefreshCredentialLock::acquire_for_server(&to\
      kens.server_name, &tokens.url).await?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 373; end_line = 373;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/refresh_lock_tests.rs"; line = 33; end_line = 38;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _reacquired = RefreshCredentialLock::acquire_in( code\
      x_home.path(), store_key, Duration::from_millis( 100), ) .awai\
      t?;" };

  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 110; end_line = 112;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = RefreshCredentialLock::acquire_for_server(&se\
      lf.inner.server_name, &self.inner.url) .await?;" };

  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 231; end_line = 231;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = metrics.counter(\"codex.mcp.oauth.refresh_timeout\
      \", 1, &[]);" };

  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 136; end_line = 136;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::try_acquire_for_read(OA\
      uthStore::File)?;" };

  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 203; end_line = 206;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _store_lock = OAuthStoreLock::acquire_for_write( OAut\
      hStore::File, OAuthStoreWriteOperation::Save, )?;" };

  { source = "rmcp-client/src/oauth/runtime.rs"; line = 45; end_line = 45;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _manager = self.authorization_manager().lock().await;" };

  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 67; end_line = 71;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = codex_otel::record_global_duration( \"codex.auth_\
      storage.lock_hold.duration\", self.acquired_at.elapsed(), &sel\
      f.tags, );" };

  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 243; end_line = 258;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = codex_otel::record_global_operation( \"codex.auth\
      _storage.lock_acquire\", \"codex.auth_storage.lock_wait.durati\
      on\", started.elapsed(), &[ tags[0], tags[1], tags[2], tags[3]\
      , (\"outcome\", outcome), ( \"contended\", if reported_content\
      ion { \"true\" } else { \"false\" }, ), ], );" };

  { source = "rmcp-client/src/oauth/test_support.rs"; line = 126; end_line = 126;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = entered.send(());" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 38; end_line = 38;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _guard = tokio::time::timeout(Duration::from_secs( 5)\
      , contender).await??;" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 102; end_line = 102;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _guard = store.acquire_transaction_guard().await?;" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 167; end_line = 167;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 241; end_line = 241;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 274; end_line = 274;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _guard = store.acquire_transaction_guard().await?;" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 300; end_line = 300;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 334; end_line = 334;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _guard = tokio::time::timeout(Duration::from_secs( 5)\
      , contender).await??;" };

  { source = "rmcp-client/src/oauth/tests/credential_store_tests.rs"; line = 352; end_line = 352;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 97; end_line = 98;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber_guard = tracing::subscriber::set_default(\
      LockContentionSubscriber { contended_tx });" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 556; end_line = 557;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber_guard = tracing::subscriber::set_default(\
      LockContentionSubscriber { contended_tx });" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1031; end_line = 1036;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = tokio::time::timeout( Duration::from_secs( 2)\
      , RefreshCredentialLock::acquire_for_server(&initial.server_na\
      me, &initial.url), ) .await .context(\"detached refresh did no\
      t release its credential lock\")??;" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1205; end_line = 1210;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = tokio::time::timeout( Duration::from_millis( \
      100), RefreshCredentialLock::acquire_for_server(&initial.serve\
      r_name, &initial.url), ) .await .context(\"provider timeout di\
      d not release the credential lock\")??;" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1231; end_line = 1232;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber_guard = tracing::subscriber::set_default(\
      LockContentionSubscriber { contended_tx });" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1250; end_line = 1254;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = tokio::time::timeout( Duration::from_millis( \
      100), RefreshCredentialLock::acquire_for_server(&initial.serve\
      r_name, &initial.url), ) .await??;" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1464; end_line = 1464;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _manager = manager.try_lock().expect(\"no detached wa\
      iter\");" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1465; end_line = 1469;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _credential = tokio::time::timeout( Duration::from_se\
      cs( 2), RefreshCredentialLock::acquire_for_server(&initial.ser\
      ver_name, &initial.url), ) .await??;" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 125; end_line = 125;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 157; end_line = 157;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 242; end_line = 247;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = OAuthStoreLock::acquire_in_with_mode( env.pat\
      h(), OAuthStore::File, Duration::from_secs( 1), OAuthStoreLock\
      Mode::Exclusive(OAuthStoreWriteOperation::Save), )?;" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 252; end_line = 252;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = child.kill();" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = child.wait();" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 266; end_line = 267;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = OAuthStoreLock::acquire_for_write(OAuthStore:\
      :File, OAuthStoreWriteOperation::Save)?;" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 330; end_line = 330;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 368; end_line = 369;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _lock = OAuthStoreLock::acquire_for_write(OAuthStore:\
      :File, OAuthStoreWriteOperation::Save)?;" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 387; end_line = 388;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _lock = OAuthStoreLock::acquire_for_write(OAuthStore:\
      :Secrets, OAuthStoreWriteOperation::Save)?;" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 841; end_line = 846;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _writer = OAuthStoreLock::acquire_in_with_mode( home.\
      path(), OAuthStore::Secrets, Duration::ZERO, OAuthStoreLockMod\
      e::Exclusive(OAuthStoreWriteOperation::Save), )?;" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 856; end_line = 856;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _home = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 19; end_line = 19;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 210; end_line = 210;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 312; end_line = 312;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 336; end_line = 336;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _guard = store.acquire_transaction_guard().await?;" };

  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 351; end_line = 351;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let _ = operation_metrics(&metrics)?;" };

  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 97; end_line = 102;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _mock = Mock::given(method(\"GET\")) .and(path(\"/.we\
      ll-known/oauth-authorization-server/tenant-a\")) .respond_with\
      (response) .expect(1) .mount_as_scoped(&server) .await;" };

  { source = "rmcp-client/src/oauth_refresh_telemetry.rs"; line = 82; end_line = 87;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = codex_otel::record_global_operation( \"codex.mcp.\
      oauth.refresh_request\", \"codex.mcp.oauth.refresh_request.dur\
      ation\", elapsed, &[(\"outcome\", self.outcome)], );" };

  { source = "rmcp-client/src/parent_socket_tests.rs"; line = 62; end_line = 62;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _listener = UnixListener::bind(dir.path().join(\"mcp\
      \"))?;" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 62; end_line = 62;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _replacement = ServerOptions::new().create(&socket.pa\
      th)?;" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _listener = ServerOptions::new().create(binding[\"pat\
      h\"].as_str().unwrap())?;" };

  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 378; end_line = 378;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _closed = closed.drop_guard();" };

  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 964; end_line = 964;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = tx.send(result);" };

  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1247; end_line = 1247;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _env = TempCodexHome::new();" };

  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 165; end_line = 165;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _complete = complete;" };

  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 264; end_line = 264;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _complete = complete;" };

  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 87; end_line = 87;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cancellation = adapter.enable_recovery_cancellation(\
      cleanup.clone());" };

  { source = "rmcp-client/src/request_cancellation.rs"; line = 54; end_line = 54;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cancel_on_drop = cancellation.clone().drop_guard();" };

  { source = "rmcp-client/src/request_cancellation.rs"; line = 112; end_line = 112;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = tokio::time::timeout(Duration::from_secs( 5), sen\
      d()).await;" };

  { source = "rmcp-client/src/request_cancellation.rs"; line = 127; end_line = 127;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = dropped.send(());" };

  { source = "rmcp-client/src/request_cancellation.rs"; line = 187; end_line = 192;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = peer .notify_cancelled(CancelledNotificationParam\
      ::new( Some(id), Some(\"MCP request cancelled by caller\".into\
      ()), )) .await;" };

  { source = "rmcp-client/src/rmcp_client.rs"; line = 375; end_line = 375;
    pattern_kind = "underscore-ident"; init_kind = "deref";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _paused = *pause_state.borrow_and_update();" };

  { source = "rmcp-client/src/rmcp_client.rs"; line = 2175; end_line = 2175;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = time::timeout(remaining, cleanup.wait_after_failu\
      re()).await;" };

  { source = "rmcp-client/src/rmcp_client.rs"; line = 2255; end_line = 2255;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _remaining = remaining_operation_timeout(label, timeo\
      ut, deadline)?;" };

  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 423; end_line = 423;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.kill();" };

  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 714; end_line = 714;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = wait.await;" };

  { source = "rmcp-client/src/tool_task.rs"; line = 128; end_line = 134;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = RequestCancellation::OnDrop .send( self.service.p\
      eer(), ClientRequest::CancelTaskRequest(CancelTaskRequest::new\
      (params)), options, ) .await;" };

  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 258; end_line = 258;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = ready_tx.send(ElicitationTestServer.serve(server)\
      .await);" };

  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 736; end_line = 736;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _manager_guard = manager.lock().await;" };

  { source = "rmcp-client/src/utils.rs"; line = 246; end_line = 246;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _guard = EnvVarGuard::set(custom_var, value);" };

  { source = "rmcp-client/src/utils.rs"; line = 258; end_line = 258;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _default_guard = EnvVarGuard::set(default_var, \"from\
      -default\");" };

  { source = "rmcp-client/src/utils.rs"; line = 259; end_line = 259;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _custom_guard = EnvVarGuard::set(custom_var, &custom_\
      value);" };

  { source = "rmcp-client/src/utils.rs"; line = 281; end_line = 281;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _remote_guard = EnvVarGuard::set(remote_var, \"should\
      -not-be-copied\");" };

  { source = "rmcp-client/src/utils.rs"; line = 282; end_line = 282;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _local_guard = EnvVarGuard::set(local_var, &local_val\
      ue);" };

  { source = "rmcp-client/src/utils.rs"; line = 350; end_line = 350;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _guard = EnvVarGuard::set(\"PATH\", raw_path);" };

  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 51; end_line = 59;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = RmcpClient::new_stdio_client( OsString::from(\"ec\
      ho\"), Vec::new(), None, &[], Some(cwd.to_string()), launcher,\
       ) .await;" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 369; end_line = 369;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _response = response;" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 545; end_line = 545;
    pattern_kind = "underscore-ident"; init_kind = "reference";
    context = "block-head"; terminator = "semicolon";
    text = "let _catalog_permit = &permit;" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 551; end_line = 551;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _refresh = catalog.acquire().await.unwrap();" };

  { source = "rmcp-client/tests/mcp_events.rs"; line = 66; end_line = 66;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.closed.send(self.event_name.clone());" };

  { source = "rmcp-client/tests/mcp_events.rs"; line = 145; end_line = 145;
    pattern_kind = "underscore"; init_kind = "reference";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = &closed;" };

  { source = "rmcp-client/tests/mcp_events.rs"; line = 237; end_line = 237;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = server.await;" };

  { source = "rmcp-client/tests/mcp_events.rs"; line = 289; end_line = 289;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = server.await;" };

  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 178; end_line = 178;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _ = tokio::time::timeout(Duration::from_secs(5), call\
      _task).await?;" };

  { source = "rmcp-client/tests/stdio_stderr_cleanup.rs"; line = 77; end_line = 83;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber_guard = tracing::subscriber::set_default(\
       tracing_subscriber::fmt() .with_ansi(false) .with_max_level(t\
      racing::Level::INFO) .with_writer(move || TestLogWriter(Arc::c\
      lone(&writer_logs))) .finish(), );" };

  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 343; end_line = 343;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.child.start_kill();" };
]
