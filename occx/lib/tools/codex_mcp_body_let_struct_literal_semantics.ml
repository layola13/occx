(* Completeness deepening round 45 (2026-12-25, tools
   line): body-level remaining struct-literal let
   bindings [let <name> = <Path> { .. };] (534
   occurrences over 17 of the 18 owning crates; see
   codex_body_let_struct_literal_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the codex-mcp share: 60 occurrences (test-file 42)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident]), head_kind ([plain] / [qualified] /
   [self] / [turbofish]), context (what immediately
   precedes the binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml record construction [{ field = value; .. }]
   has no struct-update spread and no variant
   struct-literal form; registered only, no
   replacement. *)

open Codex_body_let_struct_literal_semantics

let bodied_occurrences = 60

let all_occurrences : let_struct_literal list = [

  { source = "codex-mcp/src/binding.rs"; line = 567; end_line = 570;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = ToolCallOptions { timeout, on_progress, };" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 65; end_line = 81;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = ToolInfo { server_key: McpServerKey::unscoped(SERVER_\
      NAME), supports_parallel_tool_calls: false, server_origin: None,\
       callable_name: TOOL_NAME.to_string(), callable_namespace: SERVE\
      R_NAME.to_string(), namespace_description: None, tool: Tool::new\
      ( TOOL_NAME.to_string(), format!(\"{label} catalog\"), Arc::new(\
      JsonObject::default()), ), openai_file_input_optional_fields: De\
      fault::default(), connector_id: None, connector_name: None, plug\
      in_display_names: Vec::new(), };" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 158; end_line = 173;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = McpCallSource { snapshot: tool_catalog.read(Arc::ne\
      w).await, metadata: McpServerMetadata { environment_id: format!(\
      \"{label}-environment\"), server_key: McpServerKey::unscoped(SER\
      VER_NAME), pollutes_memory: label == \"old\", origin: Some(McpSe\
      rverOrigin::StreamableHttp(format!( \"https://{label}.example\" \
      ))), supports_parallel_tool_calls: false, default_tools_approval\
      _mode: Some(approval_mode), tool_approval_modes: HashMap::new(),\
       }, plugin_id: Some(format!(\"{label}-plugin\")), selected_plugi\
      n_server: label == \"old\", };" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 570; end_line = 578;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = crate::SandboxState { permission_profile: Permission\
      Profile::default(), codex_linux_sandbox_exe: None, sandbox_cwd: \
      codex_utils_path_uri::PathUri::from_host_native_path( std::env::\
      current_dir()?, )?, use_legacy_landlock: false, use_mxc: false, \
      };" };
  { source = "codex-mcp/src/catalog.rs"; line = 875; end_line = 881;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut builder = McpCatalogBuilder { exposure: self.exposure, d\
      isabled_server_names: self.disabled_server_names.clone(), requir\
      ements_disabled_server_names: self.requirements_disabled_server_\
      names.clone(), ema_idp: self.ema_idp.clone(), ..Default::default\
      () };" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 241; end_line = 246;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let idp = McpServerIdpOAuthConfig { issuer: \"https://idp.exampl\
      e\".to_string(), client_secret: None, token_endpoint_auth_method\
      : None, client_id: \"enterprise-client\".to_string(), };" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 938; end_line = 941;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let policy = EnvironmentMcpPolicy { servers: Some(BTreeMap::new(\
      )), plugins: None, };" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 1007; end_line = 1013;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata_only_policy = EnvironmentMcpPolicy { servers: None,\
       plugins: Some(BTreeMap::from([( \"metadata-only-plugin\".to_str\
      ing(), PluginMcpRequirements { mcp_servers: None }, )])), };" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 1014; end_line = 1017;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deny_all_policy = EnvironmentMcpPolicy { servers: Some(BTree\
      Map::new()), plugins: None, };" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 160; end_line = 164;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let snapshot = ToolCatalogSnapshot { revision: current.revision,\
       tools, meta, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1011; end_line = 1019;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = McpStartupStatus::Failed { error: mcp_init_error_di\
      splay( &server_name, Some(&configured_config), &error, reason, )\
      , reason, };" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1296; end_line = 1308;
    pattern_kind = "ident"; head_kind = "self";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = Self { config: Some(config), network_policy_metada\
      ta, servers, event_stream_connection, disabled_servers, required\
      _servers, tool_plugin_context, prefix_mcp_tool_names, non_prefix\
      ed_mcp_tool_servers, elicitation_requests: elicitation_requests.\
      clone(), trusted_access, };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 445; end_line = 448;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut outcome = StartupWaitOutcome { span: tracing::Span::curr\
      ent(), value: \"interrupted\", };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 653; end_line = 661;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_metadata = McpServerMetadata { environment_id: codex_\
      config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID.to_string(), server_ke\
      y: key, pollutes_memory: true, origin: Some(McpServerOrigin::Std\
      io), supports_parallel_tool_calls: false, default_tools_approval\
      _mode: None, tool_approval_modes: HashMap::new(), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1080; end_line = 1096;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = ManagedClient { connection_sharing: Default\
      ::default(), shared_elicitation: None, _auth_change_notification\
      s: None, client, server_info: create_test_server_info(\"Codex Ap\
      ps\"), tool_catalog: Arc::new(ClientToolCatalog::new( vec![tool]\
      ,   None,   None, )), tool_timeout: Some(Duration::from_secs(5))\
      , server_instructions: None, server_supports_sandbox_state_meta_\
      capability: false, client_supports_network_policy_meta_capabilit\
      y: false, codex_apps_tools_cache_context: Some(cache_context.clo\
      ne()), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1557; end_line = 1561;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let user_response = ElicitationResponse { action: ElicitationAct\
      ion::Accept, content: Some(serde_json::json!({ \"message\": \"Th\
      e actual user response.\" })), meta: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1840; end_line = 1844;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response_a = ElicitationResponse { action: ElicitationAction\
      ::Accept, content: Some(serde_json::json!({\"runtime\": \"a\"}))\
      , meta: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1853; end_line = 1857;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response_b = ElicitationResponse { action: ElicitationAction\
      ::Accept, content: Some(serde_json::json!({\"runtime\": \"b\"}))\
      , meta: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1948; end_line = 1952;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ElicitationResponse { action: ElicitationAction::\
      Accept, content: Some(serde_json::json!({\"answer\": \"yes\"})),\
       meta: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2294; end_line = 2297;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let filter = ToolFilter { enabled: Some(HashSet::from([\"allowed\
      \".to_string()])), disabled: HashSet::new(), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2305; end_line = 2308;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let filter = ToolFilter { enabled: None, disabled: HashSet::from\
      ([\"blocked\".to_string()]), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2316; end_line = 2319;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let filter = ToolFilter { enabled: Some(HashSet::from([\"keep\".\
      to_string(), \"remove\".to_string()])), disabled: HashSet::from(\
      [\"remove\".to_string()]), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2333; end_line = 2336;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server1_filter = ToolFilter { enabled: Some(HashSet::from([\
      \"tool_a\".to_string(), \"tool_b\".to_string()])), disabled: Has\
      hSet::from([\"tool_b\".to_string()]), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2337; end_line = 2340;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server2_filter = ToolFilter { enabled: None, disabled: HashS\
      et::from([\"tool_a\".to_string()]), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2813; end_line = 2816;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_filter = ToolFilter { enabled: None, disabled: HashSet:\
      :from([\"client_local_blocked\".to_string()]), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5846; end_line = 5874;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = McpServerConfig { auth: Default::default(), transpo\
      rt: McpServerTransportConfig::StreamableHttp { url: \"https://ap\
      i.githubcopilot.com/mcp/\".to_string(), bearer_token_env_var: No\
      ne, http_headers: None, env_http_headers: None, http_headers_hel\
      per: None, http_headers_helper_env_vars: None, }, environment_id\
      : codex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID.to_string(), e\
      nabled: true, required: false, startup_readiness: Default::defau\
      lt(), supports_parallel_tool_calls: false, tool_input_schema_max\
      _bytes: None, omit_tools_from: None, disabled_reason: None, upst\
      ream_url: None, startup_timeout_sec: None, tool_timeout_sec: Non\
      e, default_tools_approval_mode: None, enabled_tools: None, disab\
      led_tools: None, scopes: None, oauth: None, oauth_resource: None\
      , tools: HashMap::new(), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5935; end_line = 5942;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = StartupOutcomeError::Failed { error: \"authorization\
       required: Bearer error=\\\"invalid_token\\\"\".to_string(), is_\
      authentication_required: true, http_status: None, retryable_sinc\
      e: None, is_ema_authentication_required: false, shutdown: None, \
      };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6002; end_line = 6009;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let error = StartupOutcomeError::Failed { error: \"startup faile\
      d\".to_string(), is_authentication_required, http_status: None, \
      retryable_since: None, is_ema_authentication_required: false, sh\
      utdown: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6022; end_line = 6050;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = McpServerConfig { auth: Default::default(), transpo\
      rt: McpServerTransportConfig::StreamableHttp { url: \"https://ex\
      ample.com\".to_string(), bearer_token_env_var: Some(\"TOKEN\".to\
      _string()), http_headers: None, env_http_headers: None, http_hea\
      ders_helper: None, http_headers_helper_env_vars: None, }, enviro\
      nment_id: codex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID.to_str\
      ing(), enabled: true, required: false, startup_readiness: Defaul\
      t::default(), supports_parallel_tool_calls: false, tool_input_sc\
      hema_max_bytes: None, omit_tools_from: None, disabled_reason: No\
      ne, upstream_url: None, startup_timeout_sec: None, tool_timeout_\
      sec: None, default_tools_approval_mode: None, enabled_tools: Non\
      e, disabled_tools: None, scopes: None, oauth: None, oauth_resour\
      ce: None, tools: HashMap::new(), };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6616; end_line = 6632;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_client = ManagedClient { connection_sharing: Default\
      ::default(), shared_elicitation: None, _auth_change_notification\
      s: None, client: Arc::clone(&client), server_info: create_test_s\
      erver_info(\"Mutable tools\"), tool_catalog: Arc::new(ClientTool\
      Catalog::new( initial_tools, initial_meta,   None, )), tool_time\
      out: None, server_instructions: initialize.instructions, server_\
      supports_sandbox_state_meta_capability: false, client_supports_n\
      etwork_policy_meta_capability: false, codex_apps_tools_cache_con\
      text: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7402; end_line = 7406;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ElicitationResponse { action: ElicitationAction::\
      Accept, content: Some(serde_json::json!({\"message\": \"continue\
      \"})), meta: None, };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7752; end_line = 7762;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let record = codex_login::auth::AgentIdentityAuthRecord { agent_\
      runtime_id: \"agent-a\".to_string(), agent_private_key: \"MC4CAQ\
      AwBQYDK2VwBCIEIJ7kFBaOujmoz1gvBNEC+BeM2IX87FFB0xmISOZ/XO0c\" .to\
      _string(), account_id: \"account-a\".to_string(), chatgpt_user_i\
      d: \"user-a\".to_string(), email: Some(\"agent@example.com\".to_\
      string()), plan_type: codex_protocol::account::PlanType::Plus, c\
      hatgpt_account_is_fedramp: false, task_id: Some(\"task-a\".to_st\
      ring()), };" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 552; end_line = 555;
    pattern_kind = "ident"; head_kind = "self";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let negotiation = Self { callback: Arc::clone(&callback), sharin\
      g_declined: sharing_declined.clone(), };" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 278; end_line = 281;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let frame = LeaseFrame { message: serde_json::from_str(&line).un\
      wrap(), replies: replies.clone(), };" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 432; end_line = 435;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = McpStartupStatus::Failed { error, reason: None, };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 223; end_line = 232;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let event = Event { id: \"mcp_elicitation_abandoned\".to_string(\
      ), msg: EventMsg::ElicitationAbandoned(ElicitationAbandonedEvent\
       { server_name: key.0.clone(), id: match &key.1 { RequestId::Str\
      ing(id) => ProtocolRequestId::String(id.to_string()), RequestId:\
      :Number(id) => ProtocolRequestId::Integer(*id), }, }), };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 373; end_line = 382;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = Event { id: \"mcp_elicitation_request\".to_string(),\
       msg: EventMsg::ElicitationRequest(ElicitationRequestEvent { tur\
      n_id: None, server_name, environment_id: server_key.scoped_envir\
      onment_id().map(str::to_owned), id: ProtocolRequestId::String(pu\
      blic_request_id), request, }), };" };
  { source = "codex-mcp/src/elicitation.rs"; line = 673; end_line = 679;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let request = ElicitationReviewRequest { server_key: server_key.\
      clone(), server_name: server_name.clone(), request_id: id.clone(\
      ), elicitation: elicitation.clone(), traceparent, };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 26; end_line = 30;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ElicitationRequest::Form { meta: None, message: \"\
      Continue\".into(), requested_schema: json!({\"type\": \"object\"\
      }), };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 196; end_line = 200;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ElicitationRequest::Form { meta: None, message: \"\
      Continue\".into(), requested_schema: json!({\"type\": \"object\"\
      }), };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 554; end_line = 558;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ElicitationResponse { action: ElicitationAction::\
      Accept, content: Some(json!({\"answer\": \"continue\"})), meta: \
      None, };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 955; end_line = 959;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let proof = ElicitationResponse { action: ElicitationAction::Acc\
      ept, content: Some(json!({\"credentialId\": \"AQID\", \"signatur\
      e\": \"BAUG\"})), meta: None, };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 256; end_line = 259;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = McpAuthStatusEntry { config: Some(config), auth_stat\
      e, };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 558; end_line = 561;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let discovered = ResolvedMcpOAuthScopes { scopes: vec![\"scope\"\
      .to_string()], source: McpOAuthScopesSource::Discovered, };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 569; end_line = 572;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let configured = ResolvedMcpOAuthScopes { scopes: vec![\"scope\"\
      .to_string()], source: McpOAuthScopesSource::Configured, };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 362; end_line = 365;
    pattern_kind = "mut-ident"; head_kind = "self";
    context = "block-head"; terminator = "semicolon";
    text = "let mut tool_plugin_context = Self { disabled_connector_ids: con\
      fig.connector_snapshot.disabled_connector_ids().clone(), ..Self:\
      :default() };" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 132; end_line = 139;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let auth_failure = StartupOutcomeError::Failed { error: \"OAuth \
      refresh token was rejected\".to_string(), is_authentication_requ\
      ired: true, http_status: None, retryable_since: None, is_ema_aut\
      hentication_required: false, shutdown: None, };" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 307; end_line = 312;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let idp = codex_config::McpServerIdpOAuthConfig { issuer: \"http\
      s://idp.example\".into(), client_secret: None, token_endpoint_au\
      th_method: None, client_id: \"enterprise-client\".into(), };" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 313; end_line = 316;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deny_all = codex_protocol::mcp_policy::EnvironmentMcpPolicy \
      { servers: Some(Default::default()), plugins: None, };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 566; end_line = 600;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_http = McpServerConfig { auth: Default::default(), \
      transport: McpServerTransportConfig::StreamableHttp { url: \"htt\
      ps://example.com/mcp\".to_string(), bearer_token_env_var: None, \
      http_headers: None, env_http_headers: None, http_headers_helper:\
       None, http_headers_helper_env_vars: None, }, environment_id: DE\
      FAULT_MCP_SERVER_ENVIRONMENT_ID.to_string(), enabled: true, requ\
      ired: false, startup_readiness: Default::default(), supports_par\
      allel_tool_calls: false, tool_input_schema_max_bytes: None, omit\
      _tools_from: None, disabled_reason: None, upstream_url: None, st\
      artup_timeout_sec: None, tool_timeout_sec: None, default_tools_a\
      pproval_mode: None, enabled_tools: None, disabled_tools: None, s\
      copes: None, oauth: Some(McpServerOAuthConfig { client_id: Some(\
      \"client-id\".to_string()), client_secret: Some(\"plugin-client-\
      secret\".into()), callback_url: Some(\"http://127.0.0.1/callback\
      /registered\".to_string()), callback_port: Some(9876), ..Default\
      ::default() }), oauth_resource: None, tools: HashMap::new(), };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 601; end_line = 604;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected_helper = McpServerConfig { oauth: None, ..expec\
      ted_http.clone() };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1434; end_line = 1452;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let managed = ManagedClient { connection_sharing, shared_elicita\
      tion: None, _auth_change_notifications: auth_change_notification\
      s, client: Arc::clone(&client), server_info, tool_catalog: Arc::\
      new(ClientToolCatalog::new( client_tools, meta, codex_apps_tools\
      _cache_context .as_ref() .and_then(ConnectorRuntimeContext::subs\
      cribe), )), tool_timeout: None, server_instructions: initialize_\
      result.instructions, server_supports_sandbox_state_meta_capabili\
      ty, client_supports_network_policy_meta_capability: client_suppo\
      rts_network_policy_meta, codex_apps_tools_cache_context, };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 2053; end_line = 2065;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = ToolInfo { server_key: McpServerKey::unscoped(COD\
      EX_APPS_MCP_SERVER_NAME), supports_parallel_tool_calls: false, s\
      erver_origin: None, callable_name: \"capture_file_upload\".to_st\
      ring(), callable_namespace: \"codex_apps__gmail\".to_string(), n\
      amespace_description: Some(\"Mail connector\".to_string()), tool\
      : expected_tool, openai_file_input_optional_fields: HashMap::new\
      (), connector_id: Some(\"connector_gmail\".to_string()), connect\
      or_name: Some(\"Gmail\".to_string()), plugin_display_names: Vec:\
      :new(), };" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 2092; end_line = 2095;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scoped = ToolInfo { server_key: McpServerKey::in_environment\
      (\"executor-1\", CODEX_APPS_MCP_SERVER_NAME), ..expected };" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 49; end_line = 66;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let params = StartServerTaskParams { server_key: McpServerKey::u\
      nscoped(CODEX_APPS_MCP_SERVER_NAME), publish_apps: Some(publish)\
      , sharing_declined: None, server_capabilities: Arc::default(), i\
      s_codex_apps_mcp_server: true, session_tags: Default::default(),\
       startup_timeout, tx_event: None, elicitation_requests: elicitat\
      ion_requests.clone(), codex_apps_tools_cache_context: Some(cache\
      .clone()), tool_catalog_cache_context: None, tool_catalog_fetch_\
      ticket: None, client_elicitation_capability: ElicitationCapabili\
      ty::default(), client_mcp_extensions: ClientMcpExtensions::defau\
      lt(), auth_changes: None, catalog_item_limit: crate::pagination:\
      :MAX_CODEX_APPS_TOOL_CATALOG_ITEMS, };" };
  { source = "codex-mcp/src/runtime.rs"; line = 440; end_line = 443;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let mut reconnect = McpReconnectGuard { pending: &self.reconnect\
      _pending, claimed: self.reconnect_pending.swap(false, Ordering::\
      AcqRel), };" };
  { source = "codex-mcp/src/runtime_shared_connection_tests.rs"; line = 84; end_line = 106;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input = McpRuntimeInput { network_policy_metadata: None, run\
      time_auth: None, startup_policy: McpStartupPolicy::Eager, config\
      , plugins_available: false, ready_selected_capability_roots: Vec\
      ::new(), mcp_servers: HashMap::new(), submit_id: \"refresh\".to_\
      string(), tx_event: None, startup_cancellation_token: Cancellati\
      onToken::new(), runtime_context: fixture::context(), codex_apps_\
      tools_cache: ConnectorRuntimeManager::default(), tool_catalog_ca\
      che: McpToolCatalogCache::default(), codex_apps_tools_cache_key:\
       ConnectorRuntimeContextKey::personal(   None,   None, ), client\
      _mcp_extensions: ClientMcpExtensions::default(), auth: None, aut\
      h_manager: None, elicitation_reviewer: None, elicitation_lifecyc\
      le: None, };" };
  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 13; end_line = 19;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_state = SandboxState { permission_profile: Permissio\
      nProfile::workspace_write(), codex_linux_sandbox_exe: None, sand\
      box_cwd, use_legacy_landlock: false, use_mxc: false, };" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 58; end_line = 62;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = HttpRequestResponse { status: self.status, header\
      s: Vec::new(), body: ByteChunk::from(self.response.clone()), };" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 78; end_line = 82;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = HttpRequestResponse { status: self.status, header\
      s: Vec::new(), body: ByteChunk::from(Vec::new()), };" };
]
