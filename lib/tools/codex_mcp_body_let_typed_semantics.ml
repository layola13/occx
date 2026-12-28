(* Completeness deepening round 43 (2026-12-25, tools
   line): body-level remaining type-ascribed let
   bindings [let <pattern>: <type> =
   <initializer>;] (457 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_typed_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the codex-mcp share: 40 occurrences
   (test-file 31; codex-mcp 40) semantic 1:1,
   each occurrence a record of source, line,
   end_line, pattern_kind ([ident]/[ident-mut]/
   [tuple]/[slice]), type_kind (ascription-head
   category), context (what immediately precedes
   the binding), terminator ([semicolon]/
   [try-semicolon]) and binding text verbatim
   with whitespace outside string literals
   collapsed (comments dropped where collapsing
   would let them swallow code), in source
   order.  ococ overlap: OCaml spells this
   [let (x : t) = ..] with the annotation inside
   the pattern parentheses; registered only, no
   replacement. *)

open Codex_body_let_typed_semantics

let bodied_occurrences = 40

let all_occurrences : let_typed list = [

  { source = "codex-mcp/src/catalog_tests.rs"; line = 147; end_line = 152;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"url\": \"https://executor.example/mcp\", \
      \"environment_id\": \"remote\", \"bearer_token_env_var\": \
      \"MCP_EXECUTOR_CREDENTIAL_CANARY\", })) .expect(\"valid MC\
      P server config\");" };

  { source = "codex-mcp/src/catalog_tests.rs"; line = 159; end_line = 161;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let mut remote_stdio: McpServerConfig = serde_json::from_v\
      alue(serde_json::json!({ \"command\": \"remote-server\" })\
      ) .expect(\"valid stdio server\");" };

  { source = "codex-mcp/src/connection_manager.rs"; line = 1718; end_line = 1732;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let result: rmcp::model::CallToolResult = client .call_too\
      l( tool.to_string(), arguments, self.network_policy_meta_f\
      or_call( &client, permission_profile, environment_id, meta\
      , ), ToolCallTimeout::from(effective_timeout), || Ok(()), \
      ) .await .with_context(|| format!(\"tool call failed for `\
      {server_key}/{tool}`\"))?;" };

  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 690; end_line = 690;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tools: Arc<[ToolInfo]> = tools.into();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 763; end_line = 765;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdio: McpServerConfig = serde_json::from_value(serde_\
      json::json!({\"command\":\"test-helper\"})) .expect(\"vali\
      d test stdio config\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1144; end_line = 1153;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let client: ManagedClientFuture = futures::future::ready(E\
      rr(StartupOutcomeError::Failed { error: \"startup failed\"\
      .to_string(), is_authentication_required: false, http_stat\
      us: None, retryable_since: None, is_ema_authentication_req\
      uired: false, shutdown: None, })) .boxed() .shared();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2342; end_line = 2345;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let filtered: Vec<_> = filter_tools(server1_tools, &server\
      1_filter) .into_iter() .chain(filter_tools(server2_tools, \
      &server2_filter)) .collect();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2367; end_line = 2370;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"url\": \"http://127.0.0.1:1/mcp\",\
       \"http_headers\": {\"authorization\": \"Bearer fixture\"}\
      , }))?;" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2454; end_line = 2455;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"url\": \"http://127.0.0.1:1/ps/mcp\
      \" }))?;" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2634; end_line = 2635;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"url\": \"http://127.0.0.1:1\" }))?\
      ;" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3123; end_line = 3127;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"command\": \"docs-mcp\", \"environment_id\
      \": \"remote\" })) .expect(\"MCP config\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3216; end_line = 3223;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"command\": \"docs-mcp\", \"env_vars\": [M\
      cpServerEnvVar::Config { name: \"DOCS_TOKEN\".to_string(),\
       source: Some(\"remote\".to_string()), }], })) .expect(\"M\
      CP config\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3824; end_line = 3826;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"command\": \"pending-mcp\" })) .ex\
      pect(\"pending MCP server configuration\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3985; end_line = 3987;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"command\": \"pending-mcp\" })) .ex\
      pect(\"server configuration\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4089; end_line = 4091;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"command\": \"server-a-mcp\" })) .e\
      xpect(\"MCP server configuration\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4179; end_line = 4181;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"command\": \"cached-mcp\" })) .exp\
      ect(\"server configuration\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5875; end_line = 5875;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err: StartupOutcomeError = anyhow::anyhow!(\"OAuth is \
      unsupported\").into();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5892; end_line = 5896;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_config: McpServerConfig = serde_json::from_va\
      lue(serde_json::json!({ \"url\": \"https://example.com/mcp\
      \", \"environment_id\": \"executor-1\", })) .expect(\"exec\
      utor MCP configuration should deserialize\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5943; end_line = 5947;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_config: McpServerConfig = serde_json::from_va\
      lue(serde_json::json!({ \"url\": \"https://example.com/mcp\
      \", \"environment_id\": \"executor-1\", })) .expect(\"exec\
      utor MCP configuration should deserialize\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6051; end_line = 6051;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let err: StartupOutcomeError = anyhow::anyhow!(\"boom\").i\
      nto();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6062; end_line = 6065;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let github_config: McpServerConfig = serde_json::from_valu\
      e(serde_json::json!({ \"url\": \"https://api.githubcopilot\
      .com/mcp/\", })) .expect(\"GitHub MCP configuration should\
       deserialize\");" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6066; end_line = 6066;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error: StartupOutcomeError = anyhow::anyhow!(\"request\
       timed out\").into();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6088; end_line = 6088;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let err: StartupOutcomeError = anyhow::anyhow!(error).into\
      ();" };

  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7024; end_line = 7031;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let config: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"url\": \"http://127.0.0.1:1\", \"http_hea\
      ders\": authorization.map(|value| HashMap::from([ (\"Autho\
      rization\", value) ])), \"oauth\": oauth })) .expect(\"val\
      id OAuth configuration\");" };

  { source = "codex-mcp/src/connection_pool.rs"; line = 556; end_line = 572;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender: SendElicitation = Box::new(move |id, request| \
      { let callback = callback .lock() .unwrap_or_else(std::syn\
      c::PoisonError::into_inner); if let Some(callback) = callb\
      ack.as_ref() { sharing_declined.cancel(); callback(id, req\
      uest) } else { futures::future::ready(Ok(ElicitationRespon\
      se { action: ElicitationAction::Cancel, content: None, met\
      a: None, })) .boxed() } });" };

  { source = "codex-mcp/src/elicitation_tests.rs"; line = 749; end_line = 759;
    pattern_kind = "ident"; type_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let invalid_decisions: [fn(&mut ElicitationResponse); 6] =\
       [ |response| { response.action = ElicitationAction::Decli\
      ne; response.meta = Some(json!({ \"message\": \"Ask the us\
      er to approve this request.\" })); }, |response| response.\
      action = ElicitationAction::Cancel, |response| response.me\
      ta = None, |response| response.meta = Some(json!({ \"appro\
      vals_reviewer\": \"user\" })), |response| response.meta = \
      Some(json!({ \"approvals_reviewer\": \"guardian_subagent\"\
       })), |response| response.content = Some(json!({ \"approve\
      d_for_session\": true })), ];" };

  { source = "codex-mcp/src/ema_auth.rs"; line = 240; end_line = 244;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exchange_client: Arc<dyn HttpClient> = Arc::new(Enterp\
      riseExchangeHttpClient { inner: Arc::clone(&http_client), \
      authority: self.authority.clone(), cancellation: self.owne\
      r.config.mcp_ema_cancellation.token(), });" };

  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 81; end_line = 84;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut server: McpServerConfig = serde_json::from_value(s\
      erde_json::json!({ \"url\": format!(\"https://resource.exa\
      mple/{name}\"), \"auth\": \"ema_auth\" }))?;" };

  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 283; end_line = 286;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let server: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"url\": \"https://resource.example/mcp\", \
      \"auth\": \"ema_auth\", \"oauth\": { \"client_id\": \"reso\
      urce-client\", \"authorization_server_issuer\": \"https://\
      as.example\" } })).unwrap();" };

  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 709; end_line = 714;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"url\": \"https://executor.example/mcp\", \
      \"environment_id\": \"remote\", \"bearer_token_env_var\": \
      \"MCP_EXECUTOR_CREDENTIAL_CANARY\", })) .expect(\"valid MC\
      P server config\");" };

  { source = "codex-mcp/src/parent_socket_tests.rs"; line = 25; end_line = 29;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config: McpServerConfig = serde_json::from_value(json!\
      ({ \"command\": \"launcher\", \"env\": {\"CODEX_MCP_PARENT\
      _BINDING_ID\":\"v1\"} })) .unwrap();" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 1701; end_line = 1701;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let command_os: OsString = command.into();" };

  { source = "codex-mcp/src/rmcp_client.rs"; line = 1702; end_line = 1702;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args_os: Vec<OsString> = args.into_iter().map(Into::in\
      to).collect();" };

  { source = "codex-mcp/src/runtime.rs"; line = 1837; end_line = 1841;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let config: McpServerConfig = serde_json::from_value(serde\
      _json::json!({ \"url\": \"http://127.0.0.1:1\", \"http_hea\
      ders_helper\": \"echo {}\", })) .expect(\"HTTP server with\
       an implicit local environment\");" };

  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 54; end_line = 55;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deserialized: SandboxState = serde_json::from_value(se\
      rialized.clone()).expect(\"deserialize legacy sandbox stat\
      e\");" };

  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deserialized: SandboxState = serde_json::from_value(ex\
      tended).expect(\"extended state\");" };

  { source = "codex-mcp/src/server_tests.rs"; line = 21; end_line = 27;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let mut config: McpServerConfig = serde_json::from_value(s\
      erde_json::json!({ \"url\": \"https://example.com/mcp\", \
      \"environment_id\": \"executor-1\", \"bearer_token_env_var\
      \": \"NODE_REPL_AUTH_TOKEN\", \"env_http_headers\": {\"X-A\
      pi-Key\": \"PATH\"}, })) .expect(\"remote MCP configuratio\
      n should deserialize\");" };

  { source = "codex-mcp/src/server_tests.rs"; line = 34; end_line = 39;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_host_bearer: McpServerConfig = serde_json::from\
      _value(serde_json::json!({ \"url\": \"https://example.com/\
      mcp\", \"environment_id\": \"executor-1\", \"bearer_token_\
      env_var\": \"PATH\", })) .expect(\"host-resolved remote MC\
      P configuration should deserialize\");" };

  { source = "codex-mcp/src/trusted_access.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let response: VerifiedAccessResponse = serde_json::from_sl\
      ice(&response_bytes).ok()?;" };

  { source = "codex-mcp/src/trusted_access.rs"; line = 284; end_line = 284;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let program: VerifiedAccessProgram = serde_json::from_valu\
      e(program).ok()?;" };
]
