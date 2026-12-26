(* Completeness deepening round 79 (2026-12-26, tools
   line): body-level conditional [Some]-pattern
   method-call let heads -- [if let Some(<name>) =
   <receiver>.<method>(<args>)] with its [while let]
   and let-chain forms, the binding head only, never
   the guarded block, 475 occurrences in all (see
   codex_body_let_conditional_some_method_call_
   semantics for the census definition, the 64,250
   primary-lens total and the shared semantic core).
   This module bodies the rmcp-client share: 65
   occurrences semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind,
   context ([if-let] / [while-let] / [let-chain]),
   terminator ([then-block] / [chain-and]) and head
   text verbatim with whitespace outside string
   literals collapsed (comments dropped where
   collapsing would let them swallow code), in
   source order.  The name binds only when the
   scrutinee call returns [Some]; [None] never
   enters the guarded block.  ococ overlap: OCaml
   [match] on an [option] has no Rust
   receiver-resolution, borrow or let-chain
   short-circuit surface to reuse; registered only,
   no replacement.  *)

open Codex_body_let_conditional_some_method_call_semantics

let bodied_occurrences = 65

let all_occurrences : conditional_some_method_call_let list =
  [
    { source = "rmcp-client/src/auth_status.rs"; line = 429;
      end_line = 429;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(metadata) = metadata.as_object_mut()" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 201;
      end_line = 202;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(echo) = tools.iter_mut().find(|tool| tool.name \
      == \"echo\")" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 206;
      end_line = 207;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(echo) = tools.iter_mut().find(|tool| tool.name \
      == \"echo\")" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 592;
      end_line = 593;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(cwd) = tools.iter_mut().find(|tool| tool.name \
      == \"cwd\")" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 785;
      end_line = 785;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(lease) = context.meta.get(\"codex/connectionLease\")" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 818;
      end_line = 819;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "chain-and";
      text = "let Some(text) = args.code.strip_prefix(\"nodeRepl.write(\")" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 819;
      end_line = 820;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(text) = text.strip_suffix(')')" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1158;
      end_line = 1159;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "chain-and";
      text = "let Some(state) = map.get(barrier_id)" };
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 562;
      end_line = 563;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "chain-and";
      text = "let Some(failure) = armed_failure.as_mut()" };
    { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 94;
      end_line = 95;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(message) = self.decode_pending_message()" };
    { source = "rmcp-client/src/elicitation_client_service.rs"; line = 324;
      end_line = 325;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(request_id) = cancelled.params.request_id.as_ref()" };
    { source = "rmcp-client/src/elicitation_client_service.rs"; line = 330;
      end_line = 330;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(cancel) = cancellations.pending.remove(request_id)" };
    { source = "rmcp-client/src/ema_auth_policy.rs"; line = 61;
      end_line = 61;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(error) = error.downcast_ref::<EmaError>()" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 68;
      end_line = 68;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(scope) = claims.get(\"scope\")" };
    { source = "rmcp-client/src/ema_http_client.rs"; line = 277;
      end_line = 277;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(error) = error.downcast_ref::<crate::EmaTokenSourceError>()" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 106;
      end_line = 106;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(error) = self.renewal_error.lock().unwrap().take()" };
    { source = "rmcp-client/src/event_notification_transport.rs"; line = 133;
      end_line = 134;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "chain-and";
      text = "let Some(request_id) = cancelled.params.request_id.as_ref()" };
    { source = "rmcp-client/src/event_notification_transport.rs"; line = 134;
      end_line = 139;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(route) = self .routes .lock() .unwrap_or_else(PoisonError::into_inner) \
      .remove(request_id)" };
    { source = "rmcp-client/src/event_notification_transport.rs"; line = 151;
      end_line = 156;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(previous) = self .routes .lock() .unwrap_or_else(PoisonError::into_inner) \
      .insert(request_id, sender)" };
    { source = "rmcp-client/src/event_notification_transport.rs"; line = 166;
      end_line = 170;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(route) = routes .lock() .unwrap_or_else(PoisonError::into_inner) \
      .remove(&route_id)" };
    { source = "rmcp-client/src/event_notification_transport.rs"; line = 181;
      end_line = 186;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(route) = self .routes .lock() .unwrap_or_else(PoisonError::into_inner) \
      .remove(request_id)" };
    { source = "rmcp-client/src/event_notification_transport.rs"; line = 230;
      end_line = 235;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(route) = self .routes .lock() .unwrap_or_else(PoisonError::into_inner) \
      .remove(&subscription_id)" };
    { source = "rmcp-client/src/executor_process_transport.rs"; line = 282;
      end_line = 282;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(message) = self.take_stdout_message( self.closed)" };
    { source = "rmcp-client/src/executor_process_transport.rs"; line = 469;
      end_line = 469;
      pattern_kind = "some-ident";
      context = "while-let";
      terminator = "then-block";
      text = "let Some(line) = self.stderr.take_line()" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 325;
      end_line = 326;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "chain-and";
      text = "let Some(request_id) = cancelled.params.request_id.as_ref()" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 326;
      end_line = 331;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(cancellation) = self .event_stream_cancellations \
      .lock() .unwrap_or_else(PoisonError::into_inner) .remove(request_id)" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 381;
      end_line = 383;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(edits) = rmcp::model::GetExtensions::extensions(&request.request) \
      .get::<Arc<crate::McpRequestEdits>>()" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 406;
      end_line = 406;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(auth_token) = auth_token.as_ref()" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 414;
      end_line = 414;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(session_id_value) = session_id.as_ref()" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 530;
      end_line = 530;
      pattern_kind = "some-ident";
      context = "while-let";
      terminator = "then-block";
      text = "let Some(chunk) = body.recv().await.expect(\"response body chunk\")" };
    { source = "rmcp-client/src/local_stdio_transport.rs"; line = 59;
      end_line = 60;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "chain-and";
      text = "let Some(tx) = self.finished.take()" };
    { source = "rmcp-client/src/local_stdio_transport.rs"; line = 60;
      end_line = 61;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(outcome) = self.outcome.take()" };
    { source = "rmcp-client/src/oauth.rs"; line = 1119;
      end_line = 1119;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(refresh) = entry.refresh_token.clone()" };
    { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 73;
      end_line = 78;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(refresh_token) = tokens .token_response .0 \
      .refresh_token() .filter(|token| !token.secret().trim().is_empty())" };
    { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 55;
      end_line = 55;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(parent) = path.parent()" };
    { source = "rmcp-client/src/oauth/store_lock.rs"; line = 135;
      end_line = 135;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(parent) = path.parent()" };
    { source = "rmcp-client/src/oauth/test_support.rs"; line = 120;
      end_line = 125;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(entered) = self .entered .lock() .unwrap_or_else(PoisonError::into_inner) \
      .take()" };
    { source = "rmcp-client/src/oauth_http_client.rs"; line = 400;
      end_line = 401;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "chain-and";
      text = "let Some(issuer) = metadata.issuer.as_deref()" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 327;
      end_line = 327;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(adapter_error) = source.downcast_ref::<OAuthHttpClientAdapterError>()" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 348;
      end_line = 352;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(status) = detail .strip_prefix(\"unexpected HTTP status \") \
      .and_then(|s| s.split_ascii_whitespace().next()) .and_then(|code| \
      code.parse::<StatusCode>().ok())" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1226;
      end_line = 1226;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(query) = callback_url.query()" };
    { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 216;
      end_line = 220;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(allocation) = state .allocation .as_mut() .filter(|allocation| \
      allocation.session == *session)" };
    { source = "rmcp-client/src/request_cancellation.rs"; line = 126;
      end_line = 126;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(dropped) = self.0.take()" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1046;
      end_line = 1047;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "chain-and";
      text = "let Some(app) = connector_id.as_deref().and_then(|id| \
      apps.get(id))" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1054;
      end_line = 1057;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(value) = app[shared_key] .as_str() .filter(|value| \
      !value.trim().is_empty())" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1429;
      end_line = 1429;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(hook) = self.request_hook()" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1720;
      end_line = 1720;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(cleanup) = process.start_local_cleanup(reason)" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1837;
      end_line = 1837;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(store) = pinned_credential_store.get().copied()" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 1855;
      end_line = 1855;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(resolved) = tokens.as_ref()" };
    { source = "rmcp-client/src/rmcp_client.rs"; line = 2092;
      end_line = 2092;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(reason) = rejection.as_ref().and_then(|error| \
      error.get())" };
    { source = "rmcp-client/src/service_error.rs"; line = 28;
      end_line = 29;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(http_error) = transport.error.downcast_mut()" };
    { source = "rmcp-client/src/startup_error.rs"; line = 18;
      end_line = 18;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(handshake) = source.downcast_ref::<HandshakeError>()" };
    { source = "rmcp-client/src/startup_error.rs"; line = 49;
      end_line = 49;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(error) = source.downcast_ref::<crate::EmaTokenSourceError>()" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 178;
      end_line = 178;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(cleanup) = self.start_local_cleanup(reason)" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 181;
      end_line = 181;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(process) = self.process.upgrade()" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 409;
      end_line = 410;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "chain-and";
      text = "let Some(child) = leader.as_ref()" };
    { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 410;
      end_line = 411;
      pattern_kind = "some-ident";
      context = "let-chain";
      terminator = "then-block";
      text = "let Some(pid) = child.id()" };
    { source = "rmcp-client/src/streamable_http_retry.rs"; line = 84;
      end_line = 84;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(deadline) = retry_deadline.as_mut()" };
    { source = "rmcp-client/src/tool_task.rs"; line = 160;
      end_line = 160;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(ttl) = task.ttl_ms.map(Duration::from_millis)" };
    { source = "rmcp-client/src/trace_context.rs"; line = 146;
      end_line = 146;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(value) = value.and_then(|value| HeaderValue::from_str(&value).ok())" };
    { source = "rmcp-client/src/utils.rs"; line = 91;
      end_line = 91;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(remote_var) = env_vars.iter().find(|var| var.is_remote_source())" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 164;
      end_line = 164;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(challenge) = bearer_challenge.as_mut()" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 170;
      end_line = 173;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(challenge) = bearer_challenge .take() .and_then(BearerChallenge::into_insufficient_scope)" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 211;
      end_line = 211;
      pattern_kind = "some-ident";
      context = "if-let";
      terminator = "then-block";
      text = "let Some(quoted_value) = value.strip_prefix('\"')" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 215;
      end_line = 215;
      pattern_kind = "some-ident";
      context = "while-let";
      terminator = "then-block";
      text = "let Some(character) = characters.next()" };
  ]
