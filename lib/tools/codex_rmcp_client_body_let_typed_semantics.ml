(* Completeness deepening round 43 (2026-12-25, tools
   line): body-level remaining type-ascribed let
   bindings [let <pattern>: <type> =
   <initializer>;] (457 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_typed_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the rmcp-client share: 160 occurrences
   (test-file 137; rmcp-client 160) semantic 1:1,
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

let bodied_occurrences = 160

let all_occurrences : let_typed list = [

  { source = "rmcp-client/src/auth_status.rs"; line = 348; end_line = 350;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "block-head"; terminator = "semicolon";
    text = "let client: Arc<dyn HttpClient> = Arc::new(RouteAwareHttpC\
      lient::new( HttpClientFactory::new(OutboundProxyPolicy::Re\
      qwestDefault), ));" };

  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 37; end_line = 46;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(json!({ \"\
      type\": \"object\", \"properties\": { \"message\": { \"typ\
      e\": \"string\" }, \"env_var\": { \"type\": \"string\" } }\
      , \"required\": [\"message\"], \"additionalProperties\": f\
      alse })) .expect(\"echo tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 54; end_line = 68;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let output_schema: JsonObject = serde_json::from_value(jso\
      n!({ \"type\": \"object\", \"properties\": { \"echo\": { \
      \"type\": \"string\" }, \"env\": { \"anyOf\": [ { \"type\"\
      : \"string\" }, { \"type\": \"null\" } ] } }, \"required\"\
      : [\"echo\", \"env\"], \"additionalProperties\": false }))\
       .expect(\"echo tool output schema should deserialize\");" };

  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env_snapshot: HashMap<String, String> = std::env::vars\
      ().collect();" };

  { source = "rmcp-client/src/bin/test_mcp_2026_discovery_stdio_server.rs"; line = 14; end_line = 14;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "try-semicolon";
    text = "let request: Value = serde_json::from_str(&line?)?;" };

  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "try-semicolon";
    text = "let message: Value = serde_json::from_str(&line?)?;" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 94; end_line = 99;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let sandbox_meta_schema: JsonObject = serde_json::from_val\
      ue(serde_json::json!({ \"type\": \"object\", \"properties\
      \": {}, \"additionalProperties\": false })) .expect(\"sand\
      box_meta tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 130; end_line = 135;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let thread_hint_schema: JsonObject = serde_json::from_valu\
      e(json!({ \"type\": \"object\", \"properties\": {}, \"addi\
      tionalProperties\": false })) .expect(\"thread_hint tool s\
      chema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 147; end_line = 152;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let encrypted_output_schema: JsonObject = serde_json::from\
      _value(json!({ \"type\": \"object\", \"properties\": {}, \
      \"additionalProperties\": false })) .expect(\"encrypted_ou\
      tput tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 185; end_line = 191;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(json!({ \"\
      type\": \"object\", \"properties\": { \"code\": { \"type\"\
      : \"string\" } }, \"required\": [\"code\"], \"additionalPr\
      operties\": false })) .expect(\"js tool schema should dese\
      rialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 237; end_line = 246;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(json!({ \"\
      type\": \"object\", \"properties\": { \"message\": { \"typ\
      e\": \"string\" }, \"env_var\": { \"type\": \"string\" } }\
      , \"required\": [\"message\"], \"additionalProperties\": f\
      alse })) .expect(\"echo tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 254; end_line = 268;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let output_schema: JsonObject = serde_json::from_value(jso\
      n!({ \"type\": \"object\", \"properties\": { \"echo\": { \
      \"type\": \"string\" }, \"env\": { \"anyOf\": [ { \"type\"\
      : \"string\" }, { \"type\": \"null\" } ] }, }, \"required\
      \": [\"echo\", \"env\"], \"additionalProperties\": false }\
      )) .expect(\"echo tool output schema should deserialize\")\
      ;" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 276; end_line = 281;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(json!({ \"\
      type\": \"object\", \"properties\": {}, \"additionalProper\
      ties\": false })) .expect(\"cwd tool schema should deseria\
      lize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 289; end_line = 297;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let output_schema: JsonObject = serde_json::from_value(jso\
      n!({ \"type\": \"object\", \"properties\": { \"cwd\": { \"\
      type\": \"string\" } }, \"required\": [\"cwd\"], \"additio\
      nalProperties\": false })) .expect(\"cwd tool output schem\
      a should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 305; end_line = 310;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(serde_json\
      ::json!({ \"type\": \"object\", \"properties\": {}, \"addi\
      tionalProperties\": false })) .expect(\"client capabilitie\
      s tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 323; end_line = 341;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(json!({ \"\
      type\": \"object\", \"properties\": { \"sleep_before_ms\":\
       { \"type\": \"number\" }, \"sleep_after_ms\": { \"type\":\
       \"number\" }, \"barrier\": { \"type\": \"object\", \"prop\
      erties\": { \"id\": { \"type\": \"string\" }, \"participan\
      ts\": { \"type\": \"number\" }, \"timeout_ms\": { \"type\"\
      : \"number\" } }, \"required\": [\"id\", \"participants\"]\
      , \"additionalProperties\": false } }, \"additionalPropert\
      ies\": false })) .expect(\"sync tool schema should deseria\
      lize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 351; end_line = 359;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let output_schema: JsonObject = serde_json::from_value(jso\
      n!({ \"type\": \"object\", \"properties\": { \"result\": {\
       \"type\": \"string\" } }, \"required\": [\"result\"], \"a\
      dditionalProperties\": false })) .expect(\"sync tool outpu\
      t schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 373; end_line = 378;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(serde_json\
      ::json!({ \"type\": \"object\", \"properties\": {}, \"addi\
      tionalProperties\": false })) .expect(\"image tool schema \
      should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 410; end_line = 435;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(serde_json\
      ::json!({ \"type\": \"object\", \"properties\": { \"scenar\
      io\": { \"type\": \"string\", \"enum\": [ \"image_only\", \
      \"image_only_original_detail\", \"text_then_image\", \"inv\
      alid_base64_then_image\", \"invalid_image_bytes_then_image\
      \", \"multiple_valid_images\", \"image_then_text\", \"text\
      _only\" ] }, \"caption\": { \"type\": \"string\" }, \"data\
      _url\": { \"type\": \"string\", \"description\": \"Optiona\
      l data URL like data:image/png;base64,AAAA...; if omitted,\
       uses a built-in tiny PNG.\" } }, \"required\": [\"scenari\
      o\"], \"additionalProperties\": false })) .expect(\"image_\
      scenario tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 906; end_line = 906;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let env_snapshot: HashMap<String, String> = std::env::vars\
      ().collect();" };

  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 354; end_line = 354;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env_snapshot: HashMap<String, String> = std::env::vars\
      ().collect();" };

  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 386; end_line = 395;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let schema: JsonObject = serde_json::from_value(json!({ \"\
      type\": \"object\", \"properties\": { \"message\": { \"typ\
      e\": \"string\" }, \"env_var\": { \"type\": \"string\" } }\
      , \"required\": [\"message\"], \"additionalProperties\": f\
      alse })) .expect(\"echo tool schema should deserialize\");" };

  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 403; end_line = 417;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-attribute"; terminator = "semicolon";
    text = "let output_schema: JsonObject = serde_json::from_value(jso\
      n!({ \"type\": \"object\", \"properties\": { \"echo\": { \
      \"type\": \"string\" }, \"env\": { \"anyOf\": [ { \"type\"\
      : \"string\" }, { \"type\": \"null\" } ] } }, \"required\"\
      : [\"echo\", \"env\"], \"additionalProperties\": false }))\
       .expect(\"echo tool output schema should deserialize\");" };

  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 361; end_line = 362;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let params: rmcp::model::ElicitRequestParams = serde_json:\
      :from_value(raw_params) .map_err(|err| rmcp::ErrorData::in\
      valid_params(err.to_string(), None))?;" };

  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 30; end_line = 32;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "block-head"; terminator = "semicolon";
    text = "let client: Arc<dyn HttpClient> = Arc::new(RouteAwareHttpC\
      lient::new(HttpClientFactory::new( OutboundProxyPolicy::Re\
      qwestDefault, )));" };

  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 452; end_line = 455;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let tokens: StoredOAuthTokens = serde_json::from_value(jso\
      n!({ \"server_name\": \"ema-idp:revoked-test\", \"url\": i\
      dp, \"issuer\": idp, \"client_id\": \"enterprise-client\",\
       \"token_response\": {\"access_token\": \"unused\", \"toke\
      n_type\": \"Bearer\", \"refresh_token\": \"old-grant\"}, }\
      ))?;" };

  { source = "rmcp-client/src/ema_claims.rs"; line = 38; end_line = 39;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let header: JwtHeader = serde_json::from_slice(&URL_SAFE_N\
      O_PAD.decode(header)?) .map_err(|_| anyhow!(\"invalid iden\
      tity assertion JWT header\"))?;" };

  { source = "rmcp-client/src/ema_claims.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let claims: OidcClaims = signed_jwt(assertion)?;" };

  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 35; end_line = 40;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let tokens: StoredOAuthTokens = serde_json::from_value(jso\
      n!({ \"server_name\": CREDENTIAL_NAME, \"url\": issuer, \"\
      issuer\": issuer, \"client_id\": \"enterprise-client\", \"\
      token_response\": { \"access_token\": SECRET, \"refresh_to\
      ken\": SECRET, \"id_token\": assertion, \"token_type\": \"\
      Bearer\" } }))?;" };

  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 159; end_line = 161;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_message: TxJsonRpcMessage<RoleClient> = serde_js\
      on::from_value(json!({ \"jsonrpc\": \"2.0\", \"id\": 1, \"\
      method\": \"ping\" })) .expect(\"first MCP message should \
      deserialize\");" };

  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 162; end_line = 164;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_message: TxJsonRpcMessage<RoleClient> = serde_j\
      son::from_value(json!({ \"jsonrpc\": \"2.0\", \"id\": 2, \
      \"method\": \"ping\" })) .expect(\"second MCP message shou\
      ld deserialize\");" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 425; end_line = 425;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let uri: Arc<str> = format!(\"{}/mcp\", server.uri()).into\
      ();" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 426; end_line = 429;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let notification: rmcp::model::ClientJsonRpcMessage = serd\
      e_json::from_value(serde_json::json!({ \"jsonrpc\": \"2.0\
      \", \"method\": \"notifications/initialized\", }))?;" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 508; end_line = 508;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: serde_json::Value = request.body_json().unwrap()\
      ;" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 585; end_line = 591;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let streams: Vec<_> = server .received_requests() .await .\
      unwrap() .into_iter() .filter(|request| request.method == \
      \"GET\") .collect();" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 824; end_line = 826;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let reply: rmcp::model::ClientJsonRpcMessage = serde_json:\
      :from_value(json!({ \"jsonrpc\": \"2.0\", \"id\": 7, \"res\
      ult\": {\"action\": \"accept\"}, }))?;" };

  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1038; end_line = 1038;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner: Arc<dyn HttpClient> = recorder.clone();" };

  { source = "rmcp-client/src/http_headers_tests.rs"; line = 293; end_line = 295;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner: Arc<dyn HttpClient> = Arc::new(RouteAwareHttpCl\
      ient::new(HttpClientFactory::new( OutboundProxyPolicy::Req\
      westDefault, )));" };

  { source = "rmcp-client/src/http_headers_tests.rs"; line = 402; end_line = 404;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner: Arc<dyn HttpClient> = Arc::new(RouteAwareHttpCl\
      ient::new( HttpClientFactory::new(OutboundProxyPolicy::Req\
      westDefault), ));" };

  { source = "rmcp-client/src/http_headers_tests.rs"; line = 500; end_line = 502;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner: Arc<dyn HttpClient> = Arc::new(RouteAwareHttpCl\
      ient::new( HttpClientFactory::new(OutboundProxyPolicy::Req\
      westDefault), ));" };

  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wide_name: Vec<u16> = name.encode_utf16().chain(std::i\
      ter::once(0)).collect();" };

  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 121; end_line = 124;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let sddl: Vec<u16> = \"D:P(A;;GA;;;SY)(A;;GA;;;OW)\" .enco\
      de_utf16() .chain(std::iter::once(0)) .collect();" };

  { source = "rmcp-client/src/oauth.rs"; line = 470; end_line = 471;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut tokens: StoredOAuthTokens = serde_json::from_str(&\
      serialized) .context(\"failed to deserialize OAuth tokens \
      from keyring\")?;" };

  { source = "rmcp-client/src/oauth.rs"; line = 507; end_line = 508;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut tokens: StoredOAuthTokens = serde_json::from_str(&\
      serialized) .context(\"failed to deserialize OAuth tokens \
      from encrypted storage\")?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 59; end_line = 65;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let tokens: StoredOAuthTokens = serde_json::from_value(jso\
      n!({ \"server_name\": \"ema-idp:rejected-grant\", \"url\":\
       \"https://idp.example\", \"issuer\": \"https://idp.exampl\
      e\", \"client_id\": \"client\", \"token_response\": { \"ac\
      cess_token\": \"unused\", \"token_type\": \"Bearer\", \"re\
      fresh_token\": \"old-grant\" }, }))?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 249; end_line = 259;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let tokens: StoredOAuthTokens = serde_json::from_value(jso\
      n!({ \"server_name\": \"ema-idp:keyring-failure\", \"url\"\
      : \"https://idp.example\", \"issuer\": \"https://idp.examp\
      le\", \"client_id\": \"client\", \"token_response\": { \"a\
      ccess_token\": \"unused\", \"token_type\": \"Bearer\", \"r\
      efresh_token\": \"stale-refresh\", }, }))?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 376; end_line = 379;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let ordinary: codex_config::McpServerConfig = serde_json::\
      from_value(json!({ \"url\": issuer, \"oauth\": {\"client_i\
      d\": \"idp-client\"}, }))?;" };

  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 397; end_line = 402;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let enterprise_tokens: StoredOAuthTokens = serde_json::fro\
      m_value(json!({ \"server_name\": enterprise_name, \"url\":\
       issuer, \"issuer\": issuer, \"client_id\": \"idp-client\"\
      , \"token_response\": { \"access_token\": \"unused\", \"to\
      ken_type\": \"Bearer\", \"refresh_token\": \"enterprise-re\
      fresh\" } }))?;" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 376; end_line = 376;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: serde_json::Value = request.body_json().expect(\
      \"MCP JSON request\");" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 423; end_line = 423;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let uri: Arc<str> = initial.url.clone().into();" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 472; end_line = 475;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deletes: Vec<_> = requests .iter() .filter(|request| r\
      equest.method == \"DELETE\") .collect();" };

  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 978; end_line = 978;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let uri: Arc<str> = initial.url.clone().into();" };

  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 126; end_line = 128;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let config: codex_config::McpServerConfig = serde_json::fr\
      om_value(serde_json::json!({ \"url\": \"https://example.te\
      st\", }))?;" };

  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: Result<Option<()>> = Err(error);" };

  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 115; end_line = 115;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut response_params: Vec<_> = callback.query_pairs().i\
      nto_owned().collect();" };

  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 118; end_line = 118;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_params: Vec<_> = expected.query_pairs().into_\
      owned().collect();" };

  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 69; end_line = 70;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let registration: Value = serde_json::from_slice(&request.\
      body) .expect(\"dynamic registration should contain JSON\"\
      );" };

  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 176; end_line = 178;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let body: HashMap<_, _> = url::form_urlencoded::parse(&req\
      uest.body) .into_owned() .collect();" };

  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 235; end_line = 235;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let registration: Value = serde_json::from_slice(&registra\
      tions[0].body)?;" };

  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 288; end_line = 292;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let metadata: AuthorizationMetadata = serde_json::from_val\
      ue(json!({ \"issuer\": issuer, \"authorization_endpoint\":\
       authorization_endpoint, \"token_endpoint\": token_endpoin\
      t, }))?;" };

  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 326; end_line = 327;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let registration: Value = serde_json::from_slice(&request.\
      body) .expect(\"dynamic registration should contain JSON\"\
      );" };

  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let expected: AuthorizationMetadata = serde_json::from_val\
      ue(metadata)?;" };

  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 395; end_line = 397;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "block-head"; terminator = "semicolon";
    text = "let http_client: Arc<dyn codex_exec_server::HttpClient> = \
      Arc::new(RouteAwareHttpClient::new( HttpClientFactory::new\
      (OutboundProxyPolicy::ReqwestDefault), ));" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 30; end_line = 30;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let mut socket: ParentSocket = serde_json::from_value(loca\
      l_binding()).unwrap();" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut socket: ParentSocket = serde_json::from_value(loca\
      l_binding())?;" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let socket: ParentSocket = serde_json::from_value(invalid)\
      ?;" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; type_kind = "scalar-string-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ticks: u64 = binding[\"creation_time\"].as_str().unwra\
      p().parse().unwrap();" };

  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 112; end_line = 112;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let socket: ParentSocket = serde_json::from_value(invalid)\
      ?;" };

  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 703; end_line = 710;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_http_client: Arc<dyn OAuthHttpClient> = Arc::new\
      (OAuthHttpClientAdapter::new_with_redirect_mode( http_clie\
      nt, default_headers, server_url, has_configured_headers, r\
      edirect_mode, )?);" };

  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 795; end_line = 795;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let scope_refs: Vec<&str> = scopes.iter().map(String::as_s\
      tr).collect();" };

  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let uri: Arc<str> = Arc::from(server.uri());" };

  { source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session: Arc<str> = Arc::from(\"allocated-session\");" };

  { source = "rmcp-client/src/request_hook.rs"; line = 85; end_line = 86;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let mut meta: Option<RequestMetaObject> = serde_json::from\
      _value(body[\"params\"][\"_meta\"].clone())?;" };

  { source = "rmcp-client/src/request_hook.rs"; line = 216; end_line = 216;
    pattern_kind = "ident-mut"; type_kind = "reference";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut object: &mut serde_json::Map<String, Value> = meta\
      ;" };

  { source = "rmcp-client/src/request_hook.rs"; line = 246; end_line = 246;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut map: serde_json::Map<String, Value> = serde_json::\
      from_str(encoded)?;" };

  { source = "rmcp-client/src/request_hook_tests.rs"; line = 12; end_line = 13;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "block-head"; terminator = "semicolon";
    text = "let mut meta: Option<RequestMetaObject> = serde_json::from\
      _value(json!({\"progressToken\":1})).expect(\"metadata\");" };

  { source = "rmcp-client/src/request_hook_tests.rs"; line = 96; end_line = 98;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut meta: Option<RequestMetaObject> = serde_json::from\
      _value( json!({\"progressToken\":attempt,\"x-codex-turn-me\
      tadata\":{\"turn_id\":\"one\"}}), )?;" };

  { source = "rmcp-client/src/request_input.rs"; line = 133; end_line = 134;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let input: RequiredInput = serde_json::from_value(input).m\
      ap_err(|_| invalid(\"invalid MCP input request\"))?;" };

  { source = "rmcp-client/src/request_input.rs"; line = 239; end_line = 240;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let request: ServerRequest = serde_json::from_value(value)\
      .map_err(|_| invalid(\"invalid MCP input request\"))?;" };

  { source = "rmcp-client/src/rmcp_client.rs"; line = 1032; end_line = 1040;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let apps: HashMap<_, _> = result .meta .as_ref() .and_then\
      (|meta| meta.get(\"openai/apps\")) .and_then(Value::as_arr\
      ay) .into_iter() .flatten() .filter_map(|app| Some((app[\"\
      connectorId\"].as_str()?, app))) .collect();" };

  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 923; end_line = 925;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let cwd: PathUri = LegacyAppPathString::from_path(Path::ne\
      w(&cwd)) .try_into() .map_err(|err| io::Error::new(io::Err\
      orKind::InvalidInput, err))?;" };

  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 178; end_line = 178;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = req.body_json().expect(\"discovery reque\
      st\");" };

  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = req.body_json().expect(\"handshake reque\
      st\");" };

  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 232; end_line = 238;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods: Vec<_> = server .received_requests() .await .\
      expect(\"recorded requests\") .iter() .map(|req| req.body_\
      json::<Value>().expect(\"JSON-RPC request\")[\"method\"].c\
      lone()) .collect();" };

  { source = "rmcp-client/src/tool_task_tests.rs"; line = 15; end_line = 17;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let seconds: Vec<_> = (0..7) .map(|_| schedule.next_delay(\
      &task, Duration::ZERO).as_secs()) .collect();" };

  { source = "rmcp-client/src/utils.rs"; line = 21; end_line = 26;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env: HashMap<OsString, OsString> = DEFAULT_ENV_VAR\
      S .iter() .copied() .chain(additional_env_vars) .filter_ma\
      p(|var| env::var_os(var).map(|value| (OsString::from(var),\
       value))) .collect();" };

  { source = "rmcp-client/src/utils.rs"; line = 68; end_line = 73;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut env: HashMap<OsString, OsString> = env_vars .iter(\
      ) .filter(|var| !var.is_remote_source()) .filter_map(|var|\
       env::var_os(var.name()).map(|value| (OsString::from(var.n\
      ame()), value))) .chain(extra_env.unwrap_or_default()) .co\
      llect();" };

  { source = "rmcp-client/src/www_authenticate.rs"; line = 23; end_line = 57;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let fields: Vec<_> = segments .iter() .filter_map(|segment\
      | { let (key, raw) = segment.split_once('=')?; let name = \
      key.split_ascii_whitespace().last()?; let raw = raw.trim()\
      ; let value = if raw.starts_with('\"') { parse_auth_param_\
      value(raw)? } else { raw.split_ascii_whitespace().next()?.\
      to_owned() }; let value = if name.eq_ignore_ascii_case(\"r\
      esource_metadata\") { let value = value.trim(); let url = \
      Url::parse(value).or_else(|_| resource.join(value)).ok()?;\
       if value.is_empty() || !matches!(url.scheme(), \"http\" |\
       \"https\") || url.origin() != resource.origin() { return \
      None; } url.to_string() } else if name.eq_ignore_ascii_cas\
      e(\"scope\") { value } else { return None; }; let value = \
      value .replace('\\\\', \"\\\\\\\\\") .replace('\"', \"\\\\\
      \\\"\") .replace('=', \"\\\\=\"); Some(format!(r#\"{name}=\
      \"{value}\"\"#)) }) .collect();" };

  { source = "rmcp-client/src/www_authenticate.rs"; line = 160; end_line = 160;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut bearer_challenge: Option<BearerChallenge> = None;" };

  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 41; end_line = 43;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-attribute"; terminator = "semicolon";
    text = "let expected_cwd: PathUri = \"file:///C:/Users/openai/shar\
      e\" .parse() .expect(\"expected cwd should be a path URI\"\
      );" };

  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 45; end_line = 47;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-attribute"; terminator = "semicolon";
    text = "let expected_cwd: PathUri = \"file:///home/openai/share\" \
      .parse() .expect(\"expected cwd should be a path URI\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 226; end_line = 226;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 263; end_line = 263;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 297; end_line = 297;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 466; end_line = 466;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 512; end_line = 512;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 536; end_line = 536;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 568; end_line = 568;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 593; end_line = 593;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 618; end_line = 618;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 638; end_line = 647;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods: Vec<_> = server .received_requests() .await .\
      expect(\"recorded requests\") .iter() .filter(|request| re\
      quest.method == \"POST\") .map(|request| { request.body_js\
      on::<Value>().expect(\"JSON-RPC request\")[\"method\"].clo\
      ne() }) .collect();" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 663; end_line = 663;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 710; end_line = 710;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 820; end_line = 820;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 862; end_line = 862;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 900; end_line = 909;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods: Vec<_> = server .received_requests() .await .\
      expect(\"recorded requests\") .iter() .filter(|request| re\
      quest.method == \"POST\") .map(|request| { request.body_js\
      on::<Value>().expect(\"JSON-RPC request\")[\"method\"].clo\
      ne() }) .collect();" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 926; end_line = 926;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 973; end_line = 973;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1017; end_line = 1017;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1072; end_line = 1072;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1134; end_line = 1134;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1174; end_line = 1174;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1212; end_line = 1212;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1250; end_line = 1250;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1328; end_line = 1328;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1354; end_line = 1366;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods: Vec<_> = server .received_requests() .await .\
      unwrap() .iter() .filter(|r| r.method.as_str() == \"POST\"\
      ) .map(|r| { r.body_json::<Value>().unwrap()[\"method\"] .\
      as_str() .unwrap() .to_owned() }) .collect();" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1417; end_line = 1417;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1569; end_line = 1569;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1581; end_line = 1581;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1600; end_line = 1607;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let methods: Vec<_> = server .received_requests() .await .\
      unwrap() .iter() .filter(|request| request.method == \"POS\
      T\") .map(|r| r.body_json::<Value>().unwrap()[\"method\"].\
      clone()) .collect();" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1633; end_line = 1633;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1669; end_line = 1669;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1714; end_line = 1714;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 16; end_line = 16;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 187; end_line = 187;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 200; end_line = 200;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 246; end_line = 246;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 312; end_line = 332;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender: SendElicitation = Box::new(move |id, request| \
      { inputs.lock().unwrap().push((caller, id)); let Elicitati\
      on::Mcp(request) = request else { panic!(\"expected standa\
      rd MCP input\"); }; let meta = match request { ElicitReque\
      stParams::FormElicitationParams { meta, .. } | ElicitReque\
      stParams::UrlElicitationParams { meta, .. } => meta, _ => \
      panic!(\"expected form or URL input\"), }; assert_eq!( met\
      a.and_then(|meta| meta.get(\"inputContext\").cloned()), So\
      me(json!(\"server-context\")) ); futures::future::ready(Ok\
      (ElicitationResponse { action: ElicitationAction::Accept, \
      content: Some(json!({\"confirmed\": true, \"caller\": call\
      er})), meta: Some(json!({\"clientContext\": \"preserved\"}\
      )), })) .boxed() });" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 379; end_line = 379;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 538; end_line = 538;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 593; end_line = 605;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sender: SendElicitation = Box::new(move |_, request| {\
       assert!(matches!( request, Elicitation::Mcp(ElicitRequest\
      Params::FormElicitationParams { .. }) )); observed_modes.l\
      ock().unwrap().push(\"form\"); futures::future::ready(Ok(E\
      licitationResponse { action: ElicitationAction::Accept, co\
      ntent: Some(json!({\"confirmed\": true})), meta: Some(json\
      !({\"clientContext\": \"preserved\"})), })) .boxed() });" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 638; end_line = 638;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 728; end_line = 728;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 132; end_line = 132;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 225; end_line = 232;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let calls: Vec<_> = server .received_requests() .await .un\
      wrap() .into_iter() .map(|request| request.body_json::<Val\
      ue>().unwrap()) .filter(|body| body[\"method\"] == \"tools\
      /call\") .collect();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 245; end_line = 245;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 292; end_line = 292;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = http.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 327; end_line = 327;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 381; end_line = 381;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = http.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 440; end_line = 440;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 483; end_line = 483;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 533; end_line = 533;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 567; end_line = 571;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let sender: SendElicitation = Box::new(move |id, _| { let \
      (reply_tx, reply_rx) = oneshot::channel(); tx.send((caller\
      , id, reply_tx)).unwrap(); Box::pin(async move { Ok(reply_\
      rx.await?) }) });" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 364; end_line = 378;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicit: SendElicitation = Box::new(move |_, _| { let (\
      reply, response) = tokio::sync::oneshot::channel::<()>(); \
      sender.send(reply).unwrap(); let notify = Arc::clone(&prom\
      pts_ready); async move { let _response = response; notify.\
      notified().await; Ok(ElicitationResponse { action: Elicita\
      tionAction::Accept, content: Some(json!({\"confirmed\": tr\
      ue})), meta: None, }) } .boxed() });" };

  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 984; end_line = 997;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let elicit: SendElicitation = Box::new(move |_, _| { let i\
      ndex = prompts.fetch_add(1, Ordering::SeqCst); async move \
      { if index == 0 { return std::future::pending().await; } O\
      k(ElicitationResponse { action: ElicitationAction::Accept,\
       content: Some(json!({\"confirmed\": index == 1})), meta: \
      None, }) } .boxed() });" };

  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 85; end_line = 85;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 124; end_line = 124;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 176; end_line = 176;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };

  { source = "rmcp-client/tests/mcp_events.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_auth: SharedAuthProvider = auth.clone();" };

  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().unwrap();" };

  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 485; end_line = 485;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let form: HashMap<_, _> = url::form_urlencoded::parse(&req\
      uest.body).collect();" };

  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"JSON-RPC re\
      quest\");" };

  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 128; end_line = 131;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let tags: BTreeMap<_, _> = point .attributes() .map(|tag| \
      (tag.key.to_string(), tag.value.to_string())) .collect();" };

  { source = "rmcp-client/tests/streamable_http_user_agent.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let body: Value = request.body_json().expect(\"valid JSON-\
      RPC request\");" };
]
