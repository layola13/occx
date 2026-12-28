(* Completeness deepening round 47 (2026-12-25, tools
   line): body-level remaining conversion-constructor
   let bindings [let <pat> = <Path>::from..(<args>);]
   (490 occurrences over 17 of the 18 owning crates;
   see codex_body_let_from_conversion_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the codex-mcp share: 58 occurrences
   (test-file 44; codex-mcp 58)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct-pattern]),
   ctor_kind (the conversion family of the
   [::from..] head), context (what immediately
   precedes the binding), terminator ([semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml conversions are plain
   functions with no [From] trait or [::from..]
   constructor convention to transcribe, registered
   only, no replacement. *)

open Codex_body_let_from_conversion_semantics

let bodied_occurrences = 58

let all_occurrences : let_from_conversion list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 86; end_line = 89;
    pattern_kind = "struct-pattern"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let AgentPluginMcpFile { schema, mcp_servers, } = serde_json::\
      from_str(contents)?;" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 278; end_line = 278;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut object = JsonMap::from_iter([(\"url\".to_string(), Jso\
      nValue::String(url))]);" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 139; end_line = 142;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut sandbox = FileSystemSandboxContext::from_permission_pr\
      ofile( PermissionProfile::read_only(), PathUri::from_abs_path(\
      &config.host_cwd.join(\"executor\")), );" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 174; end_line = 174;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls = HashMap::from([(TOOL_NAME.to_string(), tool.clone(\
      ).into())]);" };
  { source = "codex-mcp/src/client_capabilities_tests.rs"; line = 19; end_line = 31;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let extensions = HashMap::from([ ( OPENAI_ELICITATION_EXTENSIO\
      N_ID.to_string(), json!({\"form\": form, \"userVerification\":\
       {}, \"unsupported\": {}}), ), (MCP_APP_UI_EXTENSION_ID.to_str\
      ing(), app_ui.clone()), (OPENAI_FORM_EXTENSION_ID.to_string(),\
       json!({})), ( OPENAI_STANDARD_FORM_INPUT_EXTENSION_ID.to_stri\
      ng(), json!({}), ), (\"example/other\".to_string(), json!({\"e\
      nabled\": true})), ]);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 458; end_line = 458;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let trusted_access = TrustedAccessContext::from_runtime(&input\
      );" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 637; end_line = 637;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let configured_tool_filter = ToolFilter::from_config(&configur\
      ed_config);" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1333; end_line = 1333;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let outcomes = JoinSet::from_iter(eager_workers).join_all().aw\
      ait;" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 160; end_line = 163;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = FileSystemSandboxContext::from_permission_profil\
      e( PermissionProfile::read_only(), PathUri::from_host_native_p\
      ath(std::env::temp_dir())?, );" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grace = Duration::from_millis(50);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 770; end_line = 775;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plugin = crate::McpServerRegistration::from_plugin( name.t\
      o_string(), crate::McpPluginAttribution::new(\"other@example\"\
      .into(), \"Other\".into()), 0, stdio.clone(), );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 816; end_line = 816;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = serde_json::from_value(serde_json::json!({ \"comm\
      and\": \"docs\" }))?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 922; end_line = 937;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = HashMap::from([ (McpServerKey::unscoped(\"c\
      onnected\"), Status::Connected), (McpServerKey::unscoped(\"fai\
      led\"), Status::Failed), ( McpServerKey::unscoped(\"auth\"), S\
      tatus::AuthenticationRequired, ), ( McpServerKey::unscoped(\"f\
      lattened-auth\"), Status::AuthenticationRequired, ), (McpServe\
      rKey::unscoped(\"cancelled\"), Status::Cancelled), (McpServerK\
      ey::unscoped(\"starting\"), Status::Starting), (scoped_key, St\
      atus::NotStarted), (McpServerKey::unscoped(\"disabled\"), Stat\
      us::Disabled), ]);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2650; end_line = 2655;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registration = crate::McpServerRegistration::from_exte\
      nsion( CODEX_APPS_MCP_SERVER_NAME.to_string(), \"test-extensio\
      n\", 0, server_config.clone(), );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3679; end_line = 3679;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let required_plugins = HashSet::from([plugin_id.to_string()]);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5321; end_line = 5321;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_server = EffectiveMcpServer::from_host_config(local_\
      config.clone());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5336; end_line = 5336;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_server = EffectiveMcpServer::from_host_config(remot\
      e_config);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5677; end_line = 5751;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_servers = HashMap::from([ ( McpServerKey::unscoped(\"h\
      elper\"), EffectiveMcpServer::from_host_config( serde_json::fr\
      om_value(serde_json::json!({ \"url\": \"http://127.0.0.1:1\", \
      \"http_headers_helper\": \"echo {} > helper-ran && echo {}\", \
      })) .expect(\"HTTP server with an implicit local environment\"\
      ), ), ), ( McpServerKey::unscoped(\"stdio\"), EffectiveMcpServ\
      er::from_host_config(McpServerConfig { auth: Default::default(\
      ), transport: McpServerTransportConfig::Stdio { command: \"ech\
      o\".to_string(), args: Vec::new(), env: None, env_vars: Vec::n\
      ew(), cwd: None, }, environment_id: codex_config::DEFAULT_MCP_\
      SERVER_ENVIRONMENT_ID.to_string(), enabled: true, required: fa\
      lse, startup_readiness: Default::default(), supports_parallel_\
      tool_calls: false, tool_input_schema_max_bytes: None, omit_too\
      ls_from: None, disabled_reason: None, upstream_url: None, star\
      tup_timeout_sec: None, tool_timeout_sec: None, default_tools_a\
      pproval_mode: None, enabled_tools: None, disabled_tools: None,\
       scopes: None, oauth: None, oauth_resource: None, tools: HashM\
      ap::new(), }), ), ( McpServerKey::unscoped(\"http\"), Effectiv\
      eMcpServer::from_host_config(McpServerConfig { auth: Default::\
      default(), transport: McpServerTransportConfig::StreamableHttp\
       { url: \"http://127.0.0.1:1\".to_string(), bearer_token_env_v\
      ar: None, http_headers: None, env_http_headers: None, http_hea\
      ders_helper: None, http_headers_helper_env_vars: None, }, envi\
      ronment_id: codex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID.to\
      _string(), enabled: true, required: false, startup_readiness: \
      Default::default(), supports_parallel_tool_calls: false, tool_\
      input_schema_max_bytes: None, omit_tools_from: None, disabled_\
      reason: None, upstream_url: None, startup_timeout_sec: None, t\
      ool_timeout_sec: None, default_tools_approval_mode: None, enab\
      led_tools: None, disabled_tools: None, scopes: None, oauth: No\
      ne, oauth_resource: None, tools: HashMap::new(), }), ), ]);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6148; end_line = 6148;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config.clone\
      ());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6181; end_line = 6181;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config.clone\
      ());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6642; end_line = 6642;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config.clone\
      ());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7117; end_line = 7117;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7628; end_line = 7628;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(server_confi\
      g.clone());" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7705; end_line = 7705;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7707; end_line = 7711;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_auth = CodexAuth::from_external_chatgpt_tokens( a\
      ccess_token, \"account-a\", None, )?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7712; end_line = 7716;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changed_auth = CodexAuth::from_external_chatgpt_tokens( ac\
      cess_token, \"account-b\", None, )?;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7751; end_line = 7751;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config);" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 741; end_line = 742;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let manager = AuthManager::from_auth_for_testing(CodexAuth::cr\
      eate_dummy_chatgpt_auth_for_testing());" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 364; end_line = 369;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let active_during_review = usize::from( request .elicitation .\
      meta() .is_some_and(|meta| meta.get(STRICT_AUTO_REVIEW_KEY) ==\
       Some(&Value::Bool(true))), );" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 527; end_line = 527;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut requests = Vec::from(form_elicitations( None, json!({}\
      )));" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 584; end_line = 584;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let expected_calls = usize::from(marker == Value::Bool(true));" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 743; end_line = 743;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let marker = serde_json::from_str(marker).expect(\"valid malfo\
      rmed marker\");" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 796; end_line = 799;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let sandbox = codex_exec_server::FileSystemSandboxContext::fro\
      m_permission_profile( permissions, codex_utils_path_uri::PathU\
      ri::from_host_native_path(std::env::temp_dir()).unwrap(), );" };
  { source = "codex-mcp/src/ema_account.rs"; line = 32; end_line = 32;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let revision = AccountOAuthGrantRevision::from(tokens);" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 455; end_line = 461;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let server = serde_json::from_value(serde_json::json!({ \"url\
      \": \"https://mcp.example.com/mcp\", \"oauth\": { \"client_id\
      \": client_id, \"callback_url\": saved_callback, }, }))?;" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 739; end_line = 740;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut http_headers = HashMap::from([(\"X-OpenAI-Product-Sku\
      \".to_string(), product_sku.to_string())]);" };
  { source = "codex-mcp/src/parent_socket_tests.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shadow = McpServerRegistration::from_config(\"server\".to_\
      string(), config);" };
  { source = "codex-mcp/src/parent_socket_tests.rs"; line = 81; end_line = 85;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let config = serde_json::from_value(json!({ \"command\": \"lau\
      ncher\", \"env\": {\"CODEX_MCP_PARENT_BINDING_ID\": \"v1\"} })\
      ) .unwrap();" };
  { source = "codex-mcp/src/parent_socket_tests.rs"; line = 97; end_line = 103;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bindings = ParentMcpBindings::from_value(json!([ second, e\
      ndpoint(\"other@market\", \"first\", \"v1\", \"/other-plugin\"\
      ), endpoint(\"plugin@market\", \"first\", \"v2\", \"/other-ver\
      sion\"), {\"plugin_id\": \"malformed\"}, first, ]));" };
  { source = "codex-mcp/src/parent_socket_tests.rs"; line = 109; end_line = 113;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let bindings = ParentMcpBindings::from_value(json!([ first, se\
      cond, endpoint(\"plugin@market\", \"first\", \"v1\", \"/ambigu\
      ous\"), ]));" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1870; end_line = 1870;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let http = serde_json::from_value(serde_json::json!({\"url\": \
      \"https://example.invalid\"}))?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1871; end_line = 1871;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdio = serde_json::from_value(serde_json::json!({\"comman\
      d\": \"example\"}))?;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1901; end_line = 1901;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = StartupOutcomeError::from(error);" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 10; end_line = 14;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth = CodexAuth::from_external_chatgpt_tokens( \"header.e\
      30.token\", \"account\", None, )?;" };
  { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs"; line = 15; end_line = 16;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_manager = AuthManager::from_auth_for_testing_with_hom\
      e(auth.clone(), home.path().to_path_buf());" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let servers = HashMap::from([(key, server)]);" };
  { source = "codex-mcp/src/sandbox_executable.rs"; line = 41; end_line = 48;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let status = tokio::process::Command::from(background_command(\
      executable.as_os_str())) .args([\"sandbox\", \"--sandbox-state\
      -json\", \"{}\", \"--help\"]) .stdin(Stdio::null()) .stdout(St\
      dio::null()) .stderr(Stdio::null()) .kill_on_drop(true) .statu\
      s() .await?;" };
  { source = "codex-mcp/src/sandbox_metadata.rs"; line = 77; end_line = 77;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executable = AbsolutePathBuf::from_absolute_path_checked(e\
      xecutable).ok()?;" };
  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 9; end_line = 12;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "block-head"; terminator = "semicolon";
    text = "let sandbox_cwd = PathUri::from_host_native_path( std::env::cu\
      rrent_dir().expect(\"current directory should be available\"),\
       ) .expect(\"current directory should convert to a URI\");" };
  { source = "codex-mcp/src/server_tests.rs"; line = 103; end_line = 106;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_server = EffectiveMcpServer::from_config_with_pol\
      icy( host_server.config().clone(), McpCredentialPolicy::Execut\
      orOnly, );" };
  { source = "codex-mcp/src/server_tests.rs"; line = 140; end_line = 140;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = serde_json::from_value(serde_json::json!({\"url\"\
      : \"https://example.com/mcp\"}))?;" };
  { source = "codex-mcp/src/server_tests.rs"; line = 141; end_line = 141;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server = EffectiveMcpServer::from_host_config(config);" };
  { source = "codex-mcp/src/server_tests.rs"; line = 161; end_line = 168;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host_server = EffectiveMcpServer::from_host_config( serde_\
      json::from_value(serde_json::json!({ \"url\": \"https://exampl\
      e.com/mcp\", \"environment_id\": \"executor-1\", \"bearer_toke\
      n_env_var\": \"PATH\", })) .expect(\"remote MCP configuration \
      should deserialize\"), );" };
  { source = "codex-mcp/src/server_tests.rs"; line = 169; end_line = 172;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_server = EffectiveMcpServer::from_config_with_pol\
      icy( host_server.config().clone(), McpCredentialPolicy::Execut\
      orOnly, );" };
  { source = "codex-mcp/src/server_tests.rs"; line = 188; end_line = 191;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_server = EffectiveMcpServer::from_config_with_pol\
      icy( host_server.config().clone(), McpCredentialPolicy::Execut\
      orOnly, );" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 268; end_line = 276;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth = CodexAuth::from_auth_storage( home.path(), AuthCred\
      entialsStoreMode::File, None, AuthKeyringBackendKind::default(\
      ), &codex_login::test_support::transport_default_auth_route_co\
      nfig(), ) .await? .expect(\"managed ChatGPT auth\");" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 538; end_line = 542;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refreshed = CodexAuth::from_external_chatgpt_tokens( \"hea\
      der.e30.refreshed\", \"account-a\", None, )?;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 574; end_line = 575;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let workspace = CodexAuth::from_external_chatgpt_tokens(\"head\
      er.e30.same\", \"account-a\", Some(\"team\"))?;" };
]
