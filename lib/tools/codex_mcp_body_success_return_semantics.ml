(* Completeness deepening round 36 (2026-12-25, tools
   line): body-level [return Ok(..)] / [return
   Some(..)] success-constructor early returns (463
   occurrences over the 18 owning crates; see
   codex_body_success_return_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the MCP
   share: 221 occurrences (test-file 38; codex-mcp 70,
   rmcp-client 151) semantic 1:1, each occurrence a
   record of source, line, end_line, kind
   ([Ok]/[Some]), context (what immediately precedes
   the return), terminator ([;] or match-arm [,]) and
   return text verbatim with whitespace outside
   string literals collapsed, in source order.  ococ
   overlap: none (OCaml has no Rust [Result]/[Option]
   constructor-return surface); registered only, no
   replacement. *)

open Codex_body_success_return_semantics

let bodied_occurrences = 221

let all_occurrences : success_return list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 351; end_line = 351;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(AgentPluginCwdRoot::Package)" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 356; end_line = 356;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(AgentPluginCwdRoot::Package)" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 363; end_line = 363;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(root)" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 368; end_line = 368;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(root)" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 440; end_line = 440;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(lexical_normalize(&resolved))" };
  { source = "codex-mcp/src/auth_changes.rs"; line = 29; end_line = 29;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/binding.rs"; line = 171; end_line = 171;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ListResourceTemplatesResult::with_all_items(Vec::new()))" };
  { source = "codex-mcp/src/catalog.rs"; line = 826; end_line = 826;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(key)" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 213; end_line = 213;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 224; end_line = 224;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 245; end_line = 245;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 288; end_line = 288;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 190; end_line = 190;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Some(client)" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 193; end_line = 193;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(client)" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 725; end_line = 725;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(context.with_discovery_model(model))" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 52; end_line = 52;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/connection_manager/startup.rs"; line = 67; end_line = 67;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(McpStartupFailureReason::ReauthenticationRequired)" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 149; end_line = 149;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 940; end_line = 940;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1090; end_line = 1090;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 434; end_line = 434;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok((lease, role))" };
  { source = "codex-mcp/src/elicitation.rs"; line = 337; end_line = 341;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 515; end_line = 522;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: Some( \
      codex_rmcp_client::UserVerificationReason::ApprovalUnavailable \
      .into_meta(), ), })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 544; end_line = 548;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 552; end_line = 556;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 567; end_line = 571;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 583; end_line = 583;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(strict_auto_review_decline())" };
  { source = "codex-mcp/src/elicitation.rs"; line = 586; end_line = 586;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(strict_auto_review_decline())" };
  { source = "codex-mcp/src/elicitation.rs"; line = 591; end_line = 621;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok( match reviewer .review(ElicitationReviewRequest { \
      server_key, server_name, request_id: id, elicitation, traceparent, \
      }) .await { Ok(Some(response)) if (response.action == \
      ElicitationAction::Accept && response.content == \
      Some(serde_json::json!({})) || matches!( response.action, \
      ElicitationAction::Decline | ElicitationAction::Cancel ) && \
      response.content.is_none()) && response .meta .as_ref() \
      .and_then(Value::as_object) .and_then(|meta| \
      meta.get(APPROVALS_REVIEWER_KEY)) .and_then(Value::as_str) == \
      Some(\"auto_review\") => { response } Ok(Some(_)) | Ok(None) | \
      Err(_) => strict_auto_review_decline(), }, )" };
  { source = "codex-mcp/src/elicitation.rs"; line = 624; end_line = 624;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(strict_auto_review_decline())" };
  { source = "codex-mcp/src/elicitation.rs"; line = 633; end_line = 637;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Accept, \
      content: Some(serde_json::json!({})), meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 665; end_line = 669;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 681; end_line = 681;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "codex-mcp/src/elicitation.rs"; line = 688; end_line = 692;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/elicitation.rs"; line = 722; end_line = 726;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Decline, \
      content: None, meta: None, })" };
  { source = "codex-mcp/src/ema_account.rs"; line = 104; end_line = 104;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(\"Sign in to your Codex account again to enable this \
      enterprise MCP server\")" };
  { source = "codex-mcp/src/ema_account.rs"; line = 110; end_line = 112;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some( \"Codex sign-in and enterprise MCP issuer strings \
      differ by a trailing slash; align their OIDC issuer configuration\", \
      )" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 204; end_line = 204;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Arc::clone(grant))" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 281; end_line = 281;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 112; end_line = 112;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(token)" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 307; end_line = 307;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(token)" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 74; end_line = 74;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Some(callback_url.to_string()))" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 81; end_line = 81;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(global_callback_url.map(ToOwned::to_owned))" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 281; end_line = 281;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpAuthState::Unsupported)" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 285; end_line = 285;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpAuthState::Unsupported)" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 291; end_line = 291;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpAuthState::LoggedOut(McpLoginRequirement::Login))" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 298; end_line = 298;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpAuthState::LoggedOut(McpLoginRequirement::Login))" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 316; end_line = 316;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpAuthState::BearerToken)" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 318; end_line = 339;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok( match crate::ema_auth::stored_ema_credentials( \
      registration.idp(), &scope, store_mode, keyring_backend_kind, ) \
      .await? { Some(snapshot) if \
      codex_rmcp_client::stored_ema_identity_is_usable( \
      snapshot.credentials(), &registration.idp().issuer, \
      &registration.idp().client_id, ) => { McpAuthState::OAuth } Some(_) \
      => McpAuthState::LoggedOut(McpLoginRequirement::Reauthentication), \
      None => McpAuthState::LoggedOut(McpLoginRequirement::Login), }, )" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 353; end_line = 357;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(if has_explicit_http_authorization(config) { \
      McpAuthState::BearerToken } else { McpAuthState::Unsupported })" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 361; end_line = 361;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpAuthState::BearerToken)" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 377; end_line = 386;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(determine_streamable_http_auth_status_from_credentials( \
      config.oauth_credential_name(server_name).as_ref(), url, \
      bearer_token_env_var.as_deref(), http_headers.clone(), \
      env_http_headers.clone(), store_mode, keyring_backend_kind, )? \
      .unwrap_or(McpAuthState::Unknown))" };
  { source = "codex-mcp/src/pagination.rs"; line = 62; end_line = 62;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(collected)" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 207; end_line = 207;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(root.clone().into())" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 229; end_line = 229;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 240; end_line = 240;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/resource_client.rs"; line = 118; end_line = 118;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 204; end_line = 204;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(attempt.clone())" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 736; end_line = 736;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(client)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1214; end_line = 1214;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "codex-mcp/src/runtime.rs"; line = 694; end_line = 694;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Some(binding)" };
  { source = "codex-mcp/src/runtime.rs"; line = 736; end_line = 736;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(Arc::new(binding))" };
  { source = "codex-mcp/src/runtime.rs"; line = 751; end_line = 751;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(binding)" };
  { source = "codex-mcp/src/runtime.rs"; line = 1105; end_line = 1113;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpToolCallResult { result: CallToolResult { content: \
      Vec::new(), structured_content: None, is_error: None, meta: None, }, \
      source_tool_namespace: None, })" };
  { source = "codex-mcp/src/runtime.rs"; line = 1365; end_line = 1365;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(client)" };
  { source = "codex-mcp/src/runtime.rs"; line = 1468; end_line = 1468;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Some(environment))" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 62; end_line = 62;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok((config, McpServerStatusSnapshot::default()))" };
  { source = "codex-mcp/src/sandbox_metadata.rs"; line = 96; end_line = 96;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 434; end_line = 436;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Some(Self::StreamableHttp { fingerprint: \
      hasher.finalize().into(), })" };
  { source = "codex-mcp/src/user_verification_elicitation.rs"; line = 24; end_line = 28;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: \
      Some(codex_rmcp_client::UserVerificationReason::ApprovalUnavailable.\
      into_meta()), })" };
  { source = "rmcp-client/src/auth_status.rs"; line = 105; end_line = 105;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(status)" };
  { source = "rmcp-client/src/auth_status.rs"; line = 159; end_line = 159;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(AuthStatusCheck::Complete(McpAuthState::BearerToken))" };
  { source = "rmcp-client/src/auth_status.rs"; line = 164; end_line = 164;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(AuthStatusCheck::Complete(McpAuthState::BearerToken))" };
  { source = "rmcp-client/src/auth_status.rs"; line = 168; end_line = 168;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(AuthStatusCheck::Complete(McpAuthState::Unsupported))" };
  { source = "rmcp-client/src/auth_status.rs"; line = 173; end_line = 173;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(AuthStatusCheck::Complete(McpAuthState::OAuth))" };
  { source = "rmcp-client/src/auth_status.rs"; line = 176; end_line = 178;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(AuthStatusCheck::Complete(McpAuthState::LoggedOut( \
      McpLoginRequirement::Reauthentication, )))" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 107; end_line = 107;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 142; end_line = 142;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 172; end_line = 172;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 614; end_line = 618;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ListToolsResult { tools: vec![search], next_cursor: \
      Some(\"stale\".to_string()), ..Default::default() })" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 705; end_line = 714;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok( \
      ReadResourceResult::new(vec![ResourceContents::TextResourceContents \
      { uri, mime_type: Some(\"APPLICATION/JSON; charset=utf-8\".into()), \
      text: json!({\"type\":\"text\", \"children\":[format!(\"Provider \
      thread {thread} ({mode})\")]}) .to_string(), meta: None, }]) \
      .into(), )" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 718; end_line = 722;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(ReadResourceResult::new(vec![ResourceContents::text( \
      metadata.to_string(), uri, )]) .into())" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 887; end_line = 887;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      Ok(CallToolResult::success(vec![ContentBlock::text(answer)]).into())" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 900; end_line = 903;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(InputRequiredResult::from_input_requests(BTreeMap::from([ \
      (\"confirmation\".into(), input), ])) .into())" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1177; end_line = 1177;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 148; end_line = 148;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 163; end_line = 163;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 456; end_line = 456;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(next.run(request).await)" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 475; end_line = 475;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(next.run(request).await)" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 96; end_line = 96;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 164; end_line = 175;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: user_verification.then(|| { if \
      cancellations.saturated { \
      crate::UserVerificationReason::ApprovalUnavailable } else { \
      crate::UserVerificationReason::Interrupted } .into_meta() }), })" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 187; end_line = 191;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: user_verification.then(|| \
      crate::UserVerificationReason::Interrupted.into_meta()), })" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 194; end_line = 198;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ElicitationResponse { action: ElicitationAction::Cancel, \
      content: None, meta: user_verification.then(|| \
      crate::UserVerificationReason::Interrupted.into_meta()), })" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 222; end_line = 222;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok((metadata, resource, authentication))" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 274; end_line = 281;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(match registered_method { \
      McpEmaTokenEndpointAuthMethod::ClientSecretBasic => { \
      EmaClientAuthentication::ClientSecretBasic(secret) } \
      McpEmaTokenEndpointAuthMethod::ClientSecretPost => { \
      EmaClientAuthentication::ClientSecretPost(secret) } })" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 341; end_line = 341;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 136; end_line = 136;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 139; end_line = 139;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 181; end_line = 181;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 203; end_line = 203;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 66; end_line = 66;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 45; end_line = 45;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(false)" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 154; end_line = 154;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 267; end_line = 267;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 351; end_line = 351;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 22; end_line = 22;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 97; end_line = 97;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 121; end_line = 121;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 189; end_line = 189;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 193; end_line = 193;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 197; end_line = 197;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/event_notification_transport.rs"; line = 200; end_line = 200;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 283; end_line = 283;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(message)" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 363; end_line = 363;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 454; end_line = 454;
    kind = "Some"; context = "arm"; terminator = "comma";
    text = "return Some(message)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 296; end_line = 296;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 333; end_line = 333;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Accepted)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 568; end_line = 568;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Accepted)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 652; end_line = 655;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Json( \
      JsonRpcMessage::Error(error), session_id, ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 731; end_line = 740;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Json( \
      ServerJsonRpcMessage::error( ErrorData::invalid_request( \
      format!(\"server/discover rejected with HTTP {status}\"), None, ), \
      Some(id.clone()), ), None, ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 751; end_line = 754;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Json( \
      ServerJsonRpcMessage::error(error.error, Some(id.clone())), None, ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 772; end_line = 772;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Json(reply, session_id))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 798; end_line = 798;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(StreamableHttpPostResponse::Json(response, session_id))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 934; end_line = 934;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1289; end_line = 1289;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1292; end_line = 1292;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1344; end_line = 1351;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(ServerJsonRpcMessage::error( ErrorData::new( \
      ErrorCode::METHOD_NOT_FOUND, \"MCP discovery requires legacy \
      initialization\", None, ), Some(request.id.clone()), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1494; end_line = 1494;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 92; end_line = 92;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 101; end_line = 101;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/http_headers.rs"; line = 168; end_line = 168;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok((params, None, None))" };
  { source = "rmcp-client/src/http_headers.rs"; line = 171; end_line = 171;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok((params, None, None))" };
  { source = "rmcp-client/src/http_headers.rs"; line = 331; end_line = 331;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 304; end_line = 304;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth.rs"; line = 271; end_line = 271;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 296; end_line = 296;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 371; end_line = 371;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 499; end_line = 499;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 712; end_line = 712;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(false)" };
  { source = "rmcp-client/src/oauth.rs"; line = 879; end_line = 879;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth.rs"; line = 937; end_line = 937;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 941; end_line = 941;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 948; end_line = 948;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 1093; end_line = 1093;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 1138; end_line = 1138;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(Some((stored_key.clone(), stored)))" };
  { source = "rmcp-client/src/oauth.rs"; line = 1195; end_line = 1195;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(false)" };
  { source = "rmcp-client/src/oauth.rs"; line = 1321; end_line = 1321;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth.rs"; line = 1370; end_line = 1370;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth.rs"; line = 1634; end_line = 1634;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth.rs"; line = 1690; end_line = 1690;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 99; end_line = 99;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 142; end_line = 142;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(current.clone())" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 379; end_line = 379;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 389; end_line = 389;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 405; end_line = 405;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 81; end_line = 81;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(EmaSubjectToken::RefreshToken(refresh_token.clone()))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 207; end_line = 207;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 224; end_line = 224;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 36; end_line = 36;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 63; end_line = 63;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 89; end_line = 89;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 74; end_line = 74;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 56; end_line = 56;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 161; end_line = 161;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 334; end_line = 334;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 311; end_line = 311;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 392; end_line = 392;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 489; end_line = 489;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 69; end_line = 69;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 107; end_line = 107;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(token)" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 264; end_line = 264;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 491; end_line = 491;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 17; end_line = 17;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 131; end_line = 131;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(true)" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 208; end_line = 208;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 255; end_line = 255;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 310; end_line = 310;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 384; end_line = 384;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 60; end_line = 60;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(McpOAuthCallbackMode::CallbackSpecific)" };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 115; end_line = 115;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(parsed.to_string())" };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 162; end_line = 164;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(CallbackResult::Error(OAuthProviderError::new( /*error*/ \
      None, /*error_description*/ None, )))" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 116; end_line = 116;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(original)" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 137; end_line = 137;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 145; end_line = 145;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 146; end_line = 146;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(response)" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 147; end_line = 147;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(original)" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 586; end_line = 586;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(parsed.to_string())" };
  { source = "rmcp-client/src/request_hook.rs"; line = 83; end_line = 83;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/request_hook.rs"; line = 139; end_line = 139;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/request_hook.rs"; line = 279; end_line = 279;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/request_input.rs"; line = 128; end_line = 128;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok((result, guard))" };
  { source = "rmcp-client/src/request_input.rs"; line = 260; end_line = 260;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Ok(ServerRequest::CustomRequest(request.clone()))" };
  { source = "rmcp-client/src/request_input.rs"; line = 269; end_line = 269;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 370; end_line = 370;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 383; end_line = 383;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 420; end_line = 420;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1413; end_line = 1413;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(Err(error))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1441; end_line = 1441;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(Err(error))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1444; end_line = 1444;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Err(error))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1453; end_line = 1453;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Err(error))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1652; end_line = 1652;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(Arc::clone(&session.service))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2355; end_line = 2355;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2584; end_line = 2592;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(PendingTransport::StreamableHttpWithAccessTokenOnly { \
      handshake_rejection, transport: spawn_http_transport( \
      AuthClient::new(http_client, manager), \
      StreamableHttpClientTransportConfig::with_uri(url.to_string()), \
      initialize_cancellation, ), handshake_cleanup, })" };
  { source = "rmcp-client/src/stdio_handshake.rs"; line = 27; end_line = 27;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(should_restart_legacy(error, \
      discovery).then_some(McpProtocolMode::Legacy))" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 675; end_line = 675;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 811; end_line = 811;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 109; end_line = 109;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 192; end_line = 192;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(delay.max(hint.remaining_delay()))" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 256; end_line = 256;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(None)" };
  { source = "rmcp-client/src/tool_task.rs"; line = 240; end_line = 240;
    kind = "Ok"; context = "arm"; terminator = "comma";
    text = "return Ok(result)" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 174; end_line = 174;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "return Some(challenge)" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 58; end_line = 58;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(pid)" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 75; end_line = 75;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 630; end_line = 630;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1165; end_line = 1165;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 391; end_line = 391;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 300; end_line = 300;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 346; end_line = 346;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 46; end_line = 46;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Ok(())" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 395; end_line = 395;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(listen_url.to_string())" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 424; end_line = 424;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "return Ok(address)" };
]
