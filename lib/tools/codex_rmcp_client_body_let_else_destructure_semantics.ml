(*
   Completeness deepening round 48 (2026-12-25, tools line):
   body-level remaining let-else bindings [let <pat> = <expr>
   else { <diverge> };] with constructor, struct, slice or
   tuple patterns (336 occurrences over 14 of the 18 owning
   crates, closing the let-else lens; see
   codex_body_let_else_destructure_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the rmcp-client 37
   occurrences (test-file 16) semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ctor] /
   [struct] / [slice] / [tuple]), divergence_kind (the else
   block's first statement head), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order. ococ overlap: OCaml has no
   Rust let-else surface; registered only, no replacement.
*)

open Codex_body_let_else_destructure_semantics

let bodied_occurrences = 37

let all_occurrences : let_else_destructure list = [
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 530; end_line = 532;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ServerRequest::ElicitRequest(request) = request else \
      { panic!(\"legacy elicitation/create must dispatch to the type\
      d handler\"); };" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 533; end_line = 538;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ElicitRequestParams::FormElicitationParams { requeste\
      d_schema, .. } = request.params else { panic!(\"an omitted leg\
      acy elicitation mode must default to form\"); };" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 577; end_line = 584;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Elicitation::Mcp(rmcp::model::ElicitRequestParams::Fo\
      rmElicitationParams { requested_schema, .. }) = custom_mcp_eli\
      citation(request) .expect(\"legacy custom elicitation paramete\
      rs must deserialize\") else { panic!(\"omitted legacy elicitat\
      ion mode must default to form\"); };" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 711; end_line = 713;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let Value::Object(map) = value else { panic!(\"meta must \
      be an object\"); };" };
  { source = "rmcp-client/src/ema_claims.rs"; line = 30; end_line = 34;
    pattern_kind = "tuple"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (Some(header), Some(payload), Some(signature), None) \
      = (parts.next(), parts.next(), parts.next(), parts.next()) els\
      e { bail!(\"identity assertion is not a compact signed JWT\"); \
      };" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 263; end_line = 265;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EmaSubjectToken::RefreshToken(token) = identity.subje\
      ct_token else { panic!(\"expected the refresh token to take pr\
      ecedence\"); };" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 296; end_line = 298;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let EmaSubjectToken::IdToken(token) = identity?.subject_t\
      oken else { panic!(\"expected the login's ID token\"); };" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 192; end_line = 194;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let JsonRpcMessage::Notification(envelope) = &message els\
      e { return Some(message); };" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 195; end_line = 198;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ServerNotification::CustomNotification(notification) \
      = &envelope.notification else { return Some(message); };" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1288; end_line = 1290;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let JsonRpcMessage::Request(request) = request else { ret\
      urn Ok(response); };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 732; end_line = 736;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let StreamableHttpPostResponse::Json(JsonRpcMessage::Erro\
      r(error), None) = post(server.uri().into()).await? else { pani\
      c!(\"expected a discovery error for rmcp Auto\"); };" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 840; end_line = 842;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let StreamableHttpPostResponse::Json(error @ JsonRpcMessa\
      ge::Error(_), _) = request? else { anyhow::bail!(\"request los\
      t its JSON-RPC error\"); };" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 617; end_line = 619;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [original, retry] = requests.as_slice() else { panic!\
      (\"expected exactly two requests\"); };" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 244; end_line = 248;
    pattern_kind = "ctor"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let StdioTransport::Modern(transport) = std::mem::replace\
      (&mut self.transport, StdioTransport::Closed) else { unreachab\
      le!(); };" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 8; end_line = 15;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let CallbackResult::Success(callback) = parse_callback_ur\
      l( \" https://callback.example:9443/registered?tenant=a&code=a\
      %2Bb&state=csrf&iss=https%3A%2F%2Fissuer.example \", \"https:/\
      /callback.example:9443/registered?tenant=a\", \"https://issuer\
      .example/authorize?state=csrf\", ) .unwrap() else { panic!(\"e\
      xpected successful callback\"); };" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 53; end_line = 60;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackResult::Error(error) = parse_callback_url( &i\
      nput, redirect, \"https://issuer.example/authorize?state=csrf\
      \", ) .unwrap() else { panic!(\"expected provider error\"); };" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 622; end_line = 627;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(ip) = loopback_ip(&url) else { return match url.\
      host_str() { Some(\"localhost\") | None => local, Some(_) => I\
      pv4Addr::UNSPECIFIED.into(), }; };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 621; end_line = 632;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let TransportRecipe::StreamableHttp { url, auth_provider, \
      bearer_token: None, http_headers, env_http_headers, pinned_cre\
      dential_store, .. } = &self.transport_recipe else { return fal\
      se; };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2113; end_line = 2126;
    pattern_kind = "tuple"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (Some(mode), Some((_, process))) = (mode, discovery) \
      else { return initial?.map_err(|source| { let status = match &\
      self.transport_recipe { TransportRecipe::StreamableHttp { hand\
      shake, .. } => { handshake .lock() .unwrap_or_else(std::sync::\
      PoisonError::into_inner) .last_error_status } _ => None, }; Ha\
      ndshakeError { source, status }.into() }); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2206; end_line = 2208;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let TransportRecipe::Stdio { command, launcher } = &self.\
      transport_recipe else { unreachable!(\"stdio discovery uses a \
      stdio launch recipe\"); };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2409; end_line = 2413;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ClientOperationError::Service(rmcp::service::ServiceE\
      rror::TransportSend(error)) = error else { return false; };" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2422; end_line = 2426;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ClientOperationError::Service(rmcp::service::ServiceE\
      rror::TransportSend(error)) = error else { return false; };" };
  { source = "rmcp-client/src/startup_error.rs"; line = 21; end_line = 25;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ClientOperationError::Service(ServiceError::Transport\
      Send(error)) = source.downcast_ref::<ClientOperationError>()? \
      else { return None; };" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 800; end_line = 802;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let StdioServerProcessKind::Local(Some(terminator)) = &se\
      lf.kind else { return Err(io::Error::other(\"missing local MCP \
      stdio process\")); };" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 180; end_line = 182;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ClientOperationError::Service(ServiceError::Transport\
      Send(transport)) = error else { return None; };" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 245; end_line = 247;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let ClientInitializeError::TransportError { error, contex\
      t } = error else { return None; };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 306; end_line = 308;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "block-head"; terminator = "semicolon";
    text = "let TryMaybeDone::Done(value) = prompt else { anyhow::bai\
      l!(\"missing MCP task input response\"); };" };
  { source = "rmcp-client/src/tool_task.rs"; line = 342; end_line = 344;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ServerResult::GetTaskResult(result) = result else { a\
      nyhow::bail!(\"unexpected MCP task response\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 132; end_line = 134;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ClientNotification::CancelledNotification(cancelled) \
      = notification.notification else { anyhow::bail!(\"expected ca\
      ncellation notification\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 228; end_line = 230;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ClientNotification::CancelledNotification(cancelled) \
      = notification.notification else { anyhow::bail!(\"expected ca\
      ncellation\"); };" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 636; end_line = 638;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ClientJsonRpcMessage::Response(accepted) = accepted e\
      lse { anyhow::bail!(\"expected the second verification respons\
      e\"); };" };
  { source = "rmcp-client/src/user_verification_dispatch_tests.rs"; line = 206; end_line = 208;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ClientJsonRpcMessage::Error(response) = response else \
      { anyhow::bail!(\"expected invalid params\"); };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 156; end_line = 158;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "block-head"; terminator = "semicolon";
    text = "let Elicitation::Mcp(request) = request else { anyhow::ba\
      il!(\"MRTR input must be a standard MCP elicitation\"); };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 225; end_line = 227;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ServerResult::InputRequiredResult(result) = result el\
      se { anyhow::bail!(\"SSE response must remain an input_require\
      d result\"); };" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 314; end_line = 316;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Elicitation::Mcp(request) = request else { panic!(\"e\
      xpected standard MCP input\"); };" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 111; end_line = 117;
    pattern_kind = "ctor"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Elicitation::Mcp(ElicitRequestParams::FormElicitation\
      Params { requested_schema, .. }) = request else { anyhow::bail\
      !(\"expected a standard MCP form elicitation\"); };" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1110; end_line = 1116;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_config::McpServerTransportConfig::StreamableHtt\
      p { http_headers_helper: Some(helper), .. } = server.transport \
      else { panic!(\"expected HTTP headers helper\"); };" };
]
