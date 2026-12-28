(*
   Completeness deepening round 49 (2026-12-25, tools line):
   body-level remaining literal-construction macro let
   bindings [let <pat> = format!(..) / vec![..] / json!(..) /
   concat!(..);] (586 occurrences over 17 of the 18 owning
   crates; see codex_body_let_literal_macro_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies the rmcp-client
   176 occurrences (test-file 156) semantic 1:1, each
   occurrence a record of source, line, end_line,
   pattern_kind ([ident] / [mut-ident]), macro_kind
   ([format] / [vec] / [json] / [concat]), context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with whitespace
   outside string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source order.
   ococ overlap: OCaml has no Rust literal-macro surface;
   registered only, no replacement.
*)

open Codex_body_let_literal_macro_semantics

let bodied_occurrences = 176

let all_occurrences : literal_macro_let list = [
  { source = "rmcp-client/src/auth_status.rs"; line = 562; end_line = 566;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = serde_json::json!({ \"issuer\": format!(\"htt\
      p://{address}/mcp\"), \"authorization_endpoint\": format!(\"\
      http://{address}/authorize\"), \"token_endpoint\": format!(\
      \"http://{address}/token\"), });" };
  { source = "rmcp-client/src/auth_status.rs"; line = 596; end_line = 596;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = format!(\"http://{address}/mcp\");" };
  { source = "rmcp-client/src/auth_status.rs"; line = 617; end_line = 617;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_url = format!(\"{}/redirect-target\", redirect_\
      target.uri());" };
  { source = "rmcp-client/src/auth_status.rs"; line = 872; end_line = 873;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let challenge = format!(r#\"Bearer resource_metadata=\"oauth\
      -resource\"{challenge_scope}\"#);" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 29; end_line = 29;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![Self::echo_tool()];" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 121; end_line = 124;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let structured_content = json!({ \"echo\": args.message, \"e\
      nv\": env_snapshot.get(env_name), });" };
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 270; end_line = 276;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut result = json!({ \"tools\": [{ \"name\": \"echo\", \
      \"description\": description, \"inputSchema\": {\"type\": \"\
      object\"}, }], });" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let event = serde_json::json!([method, id]);" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 169; end_line = 181;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut tools = vec![ Self::echo_tool(), Self::echo_dash_too\
      l(), encrypted_output_tool, thread_hint_tool, Self::client_c\
      apabilities_tool(), Self::cwd_tool(), Self::sync_tool(), Sel\
      f::sync_readonly_tool(), Self::image_tool(), Self::image_sce\
      nario_tool(), sandbox_meta_tool, ];" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let resources = vec![Self::memo_resource()];" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 211; end_line = 211;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_templates = vec![Self::memo_template()];" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 910; end_line = 913;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let structured_content = json!({ \"echo\": echo, \"env\": en\
      v_snapshot.get(env_name), });" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 355; end_line = 358;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let structured_content = json!({ \"echo\": format!(\"ECHOING\
      : {}\", args.message), \"env\": env_snapshot.get(\"MCP_TEST_\
      VALUE\"), });" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 374; end_line = 374;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![Self::echo_tool()];" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 375; end_line = 375;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resources = vec![Self::memo_resource()];" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 376; end_line = 376;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_templates = vec![Self::memo_template()];" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 506; end_line = 526;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let request = json!({ \"method\": \"elicitation/create\", \"\
      params\": { \"message\": \"Confirm the default values\", \"r\
      equestedSchema\": { \"type\": \"object\", \"properties\": { \
      \"name\": {\"type\": \"string\", \"default\": \"John Doe\"}, \
      \"age\": {\"type\": \"integer\", \"default\": 30}, \"score\
      \": {\"type\": \"number\", \"default\": 95.5}, \"status\": { \
      \"type\": \"string\", \"enum\": [\"active\", \"inactive\"], \
      \"default\": \"active\", }, \"verified\": {\"type\": \"bool\
      ean\", \"default\": true}, }, \"required\": [], }, }, });" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 168; end_line = 171;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut urls = vec![ issuer_url.join(&format!(\"/.well-known\
      /oauth-authorization-server{suffix}\"))?, issuer_url.join(&f\
      ormat!(\"/.well-known/openid-configuration{suffix}\"))?, ];" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = format!(\"{}/enterprise?{query}\", server.uri\
      ());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let transport = format!(\"{}/enterprise/tools?{query}\", ser\
      ver.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/as\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 112; end_line = 114;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut metadata = json!({\"issuer\": issuer, \"token_endpoi\
      nt\": format!(\"{issuer}/token\"), \"grant_types_supported\"\
      : [JWT_BEARER_GRANT_TYPE], \"token_endpoint_auth_methods_sup\
      ported\": [\"none\"]});" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 175; end_line = 175;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prm = format!(\"{}/enterprise/resource\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 202; end_line = 204;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({\"issuer\": issuer, \"token_endpoint\"\
      : format!(\"{issuer}/token\"), \"grant_types_supported\": [J\
      WT_BEARER_GRANT_TYPE], \"token_endpoint_auth_methods_support\
      ed\": [\"none\"]});" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 297; end_line = 297;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 298; end_line = 298;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prm = format!(\"{}/custom/metadata\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 302; end_line = 304;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let body = json!({ \"jsonrpc\": \"2.0\", \"id\": id, \"error\
      \": {\"code\": code, \"message\": message}, });" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 408; end_line = 408;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 409; end_line = 409;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/as\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 410; end_line = 410;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let idp = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 411; end_line = 418;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.{}\", URL_SAFE_NO_PAD.encod\
      e(br#\"{\"alg\":\"ES256\",\"typ\":\"oauth-id-jag+jwt\"}\"#), \
      URL_SAFE_NO_PAD.encode(serde_json::to_vec(&json!({\"iss\": \
      idp, \"aud\": issuer, \"client_id\": \"resource-client\", \"\
      sub\": \"user\", \"jti\": \"one\", \"iat\": 0, \"exp\": u64:\
      :MAX, \"resource\": resource}))?), URL_SAFE_NO_PAD.encode(b\
      \"signature\") );" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 66; end_line = 67;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = json!({\"access_token\":jwt(claims),\"iss\
      ued_token_type\":ID_JAG_TOKEN_TYPE, \"token_type\":\"N_A\",\
      \"resource\":claims[\"resource\"]});" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 83; end_line = 83;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 84; end_line = 84;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let audience = format!(\"{}/as\", server.uri());" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 149; end_line = 149;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 150; end_line = 150;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let audience = format!(\"{}/as\", server.uri());" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 252; end_line = 255;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let basic = format!( \"Basic {}\", base64::engine::general_p\
      urpose::STANDARD.encode(format!(\"{client_id}:{encoded}\")) \
      );" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 384; end_line = 384;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let details = json!([{\"type\": \"payment_initiation\"}]);" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 211; end_line = 211;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 265; end_line = 265;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = format!(\"http://{}/mcp\", listener.local_add\
      r()?);" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 34; end_line = 43;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.signature\", URL_SAFE_NO_PA\
      D.encode(br#\"{\"alg\":\"ES256\"}\"#), URL_SAFE_NO_PAD.encod\
      e( serde_json::to_vec(&json!({ \"iss\":issuer,\"aud\":\"idp-\
      client\",\"sub\":subject,\"exp\":expires_at, })) .expect(\"c\
      laims\") ) );" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 81; end_line = 81;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 108; end_line = 108;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 110; end_line = 115;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut metadata = json!({ \"issuer\": issuer, \"authorizati\
      on_endpoint\": format!(\"{issuer}/authorize\"), \"token_endp\
      oint\": format!(\"{issuer}/token\"), \"token_endpoint_auth_m\
      ethods_supported\": [\"none\"], \"grant_types_supported\": [\
      \"authorization_code\"], });" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 252; end_line = 252;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut resource_urls = vec![server.clone()];" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 157; end_line = 157;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 174; end_line = 174;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 287; end_line = 294;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.signature\", URL_SAFE_NO_PA\
      D.encode(r#\"{\"alg\":\"ES256\"}\"#), URL_SAFE_NO_PAD.encode\
      ( json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterpris\
      e-client\",\"exp\":4102444800_u64}) .to_string() ) );" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 295; end_line = 297;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut token_response = json!({ \"access_token\":SECRET,\"i\
      d_token\":assertion,\"token_type\":\"Bearer\", });" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 356; end_line = 356;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 358; end_line = 365;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.signature\", URL_SAFE_NO_PA\
      D.encode(r#\"{\"alg\":\"ES256\"}\"#), URL_SAFE_NO_PAD.encode\
      ( json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterpris\
      e-client\",\"exp\":4102444800_u64}) .to_string() ) );" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 413; end_line = 417;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_basic = format!( \"Basic {}\", base64::engine::\
      general_purpose::STANDARD .encode(format!(\"enterprise-clien\
      t:{CLIENT_SECRET}\")) );" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 27; end_line = 34;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.signature\", URL_SAFE_NO_PA\
      D.encode(r#\"{\"alg\":\"ES256\"}\"#), URL_SAFE_NO_PAD.encode\
      ( json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterpris\
      e-client\",\"exp\":4102444800_u64}) .to_string() ) );" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 124; end_line = 124;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/idp\", server.uri());" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 126; end_line = 133;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.signature\", URL_SAFE_NO_PA\
      D.encode(r#\"{\"alg\":\"ES256\"}\"#), URL_SAFE_NO_PAD.encode\
      ( json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterpris\
      e-client\",\"exp\":4102444800_u64}) .to_string() ) );" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 401; end_line = 401;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let name = format!(\"{:x}\", Sha256::digest(user.as_bytes())\
      );" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 775; end_line = 778;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rejection = json!({ \"jsonrpc\": \"2.0\", \"id\": 7, \"e\
      rror\": {\"code\": -32600, \"message\": \"unknown request\"}\
      , });" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1044; end_line = 1048;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let body = json!({ \"jsonrpc\":\"2.0\", \"id\":body[\"id\"], \
      \"result\":{ \"protocolVersion\":body[\"params\"][\"protoco\
      lVersion\"], \"capabilities\":{\"tools\":{}}, \"serverInfo\"\
      :{\"name\":\"fixture\",\"version\":\"1\"} } });" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1058; end_line = 1060;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let prompt = json!({\"jsonrpc\":\"2.0\",\"id\":\"prompt-1\",\
      \"method\":\"elicitation/create\",\"params\":{ \"mode\":\"fo\
      rm\",\"message\":\"Continue?\",\"requestedSchema\":{\"type\"\
      :\"object\",\"properties\":{}} }});" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1061; end_line = 1061;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut events = format!(\"retry: 1\\nid: cursor-1\\nevent: \
      message\\ndata: {prompt}\\n\\n\");" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1074; end_line = 1074;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let event = json!({\"jsonrpc\":\"2.0\",\"method\":\"notifica\
      tions/tools/list_changed\"});" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_referer = format!(\"{}/start\", server.uri());" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = format!(\"{}/start\", server.uri());" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 211; end_line = 216;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = format!( \"printf x >> '{0}'; count=$(wc -c < \
      '{0}'); \\\010         if [ \\\"$count\\\" -gt 1 ]; then exi\
      t 23; fi; \\\010         printf '{{\\\"X-Gateway\\\":\\\"tok\
      en\\\"}}'\", invocations.display(), );" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 264; end_line = 264;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cross_url = format!(\"http://{}/start\", cross_listener.\
      local_addr().unwrap());" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 278; end_line = 278;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = format!(\"http://{}/mcp\", listener.local_addr().u\
      nwrap());" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 289; end_line = 292;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = format!( \"printf x >> '{}'; printf '{{\\\"Pro\
      xy-Authorization\\\":\\\"Bearer token\\\",\\\"X-Label\\\":\\\
      \"caf\195\169\\\"}}'\", invocation_file.display(), );" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 362; end_line = 362;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = format!(\"http://{}/mcp\", listener.local_addr().u\
      nwrap());" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 395; end_line = 401;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = format!( \"printf x >> '{0}'; count=$(wc -c < \
      '{0}'); count=$((count)); \\\010             if [ \\\"$count\
      \\\" -eq 1 ]; then \\\010                 printf '{{\\\"{cre\
      dential_header}\\\":\\\"Bearer token-1\\\",\\\"X-Helper-Only\
      \\\":\\\"stale\\\"}}'; \\\010             else printf '{{\\\
      \"{credential_header}\\\":\\\"Bearer token-%s\\\"}}' \\\"$co\
      unt\\\"; fi\", invocations.display(), );" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 485; end_line = 485;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 496; end_line = 499;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = format!( \"printf x >> '{0}'; count=$(wc -c < \
      '{0}'); {helper_output}\", invocations.display(), );" };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let name = format!(r\"\\\\.\\pipe\\codex-mcp-{}\", Uuid::new\
      _v4().simple());" };
  { source = "rmcp-client/src/oauth.rs"; line = 1309; end_line = 1309;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hex = format!(\"{digest:X}\");" };
  { source = "rmcp-client/src/oauth.rs"; line = 1397; end_line = 1397;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hex = format!(\"{digest:x}\");" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 124; end_line = 133;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let assertion = format!( \"{}.{}.signature\", URL_SAFE_NO_PA\
      D.encode(br#\"{\"alg\":\"ES256\"}\"#), URL_SAFE_NO_PAD.encod\
      e( json!({ \"iss\":\"https://idp.example\", \"aud\":\"client\
      \", \"sub\":\"user\", \"exp\":4102444800_u64, }) .to_string(\
      ) ), );" };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let name = format!(\"{:x}.{suffix}\", Sha256::digest(key.as_\
      bytes()));" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 679; end_line = 680;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = serde_json::json!({\"access_token\":next, \
      \"token_type\":\"Bearer\",\"expires_in\":3600});" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1574; end_line = 1574;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let access = format!(\"access-{generation}\");" };
  { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1575; end_line = 1575;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let refresh = format!(\"refresh-{generation}\");" };
  { source = "rmcp-client/src/oauth/tests/store_lock_tests.rs"; line = 163; end_line = 174;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = serde_json::json!({ \"server_name\": \"test\
      -server\", \"url\": \"https://example.test\", \"client_id\": \
      \"client-id\", \"token_response\": { \"access_token\": \"ac\
      cess-token\", \"token_type\": \"Bearer\", \"refresh_token\": \
      \"refresh-token\", \"scope\": \"scope-a scope-b\", }, }) .t\
      o_string();" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 77; end_line = 108;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = vec![ expected_metric( 1, &[ (\"operation\
      \", \"save\"), (\"actual_store\", \"file\"), (\"secure_outco\
      me\", \"error\"), (\"fallback_reason\", \"secure_error\"), (\
      \"secure_error\", \"unsupported\"), (\"originator\", \"none\
      \"), ], ), expected_metric( 1, &[]), expected_metric( 1, &[ \
      (\"storage_phase\", \"pinned\"), (\"secure_outcome\", \"not_\
      found\"), (\"outcome\", \"not_found\"), ], ), expected_metri\
      c( 1, &[ (\"storage_phase\", \"pinned\"), (\"operation\", \"\
      save\"), (\"secure_outcome\", \"error\"), (\"outcome\", \"er\
      ror\"), (\"secure_error\", \"timeout\"), ], ), ];" };
  { source = "rmcp-client/src/oauth/tests/telemetry_tests.rs"; line = 424; end_line = 428;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = vec![( \"codex.mcp.oauth.refresh_request\
      \".into(), 1, BTreeMap::from([(\"outcome\".into(), \"respons\
      e_ok\".into())]), )];" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let input = format!(\"{redirect}?error=access_denied&error_d\
      escription=secret&state=csrf\");" };
  { source = "rmcp-client/src/oauth_callback_tests.rs"; line = 12; end_line = 12;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let distinct_callback = format!(\"http://127.0.0.1/callback/\
      {callback_id}\");" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 37; end_line = 45;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut metadata = json!({ \"authorization_endpoint\": forma\
      t!(\"{base_url}/authorize\"), \"token_endpoint\": format!(\"\
      {base_url}/token\"), \"registration_endpoint\": format!(\"{b\
      ase_url}/register\"), \"client_id_metadata_document_supporte\
      d\": true, \"token_endpoint_auth_methods_supported\": [\"non\
      e\"], \"code_challenge_methods_supported\": [\"S256\"], \"sc\
      opes_supported\": [\"read\", \"offline_access\"], });" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 156; end_line = 156;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect = format!(\"http://{host}:43123/callback\");" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 307; end_line = 307;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{}/mcp\", issuer_server.uri());" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 308; end_line = 308;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_uri = format!(\"http://127.0.0.1:43123/callback\
      /{CALLBACK_ID}\");" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 380; end_line = 383;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sdk_authorization = format!( \"Basic {}\", STANDARD.enco\
      de(format!(\"{DUMMY_CLIENT_ID}:{DUMMY_CLIENT_SECRET}\")) );" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , server.uri());" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_uri = format!(\"http://127.0.0.1:43123/callback\
      /{CALLBACK_ID}\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_url = format!(\"{issuer}/authorize\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_url = format!(\"{issuer}/token\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let device_url = format!(\"{issuer}/device\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 83; end_line = 83;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!(\"{origin}/tenant-a\");" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 84; end_line = 88;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wrong_tenant = json!({ \"issuer\": format!(\"{origin}/te\
      nant-b\"), \"authorization_endpoint\": format!(\"{origin}/au\
      thorize\"), \"token_endpoint\": format!(\"{origin}/token\"), \
      });" };
  { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 113; end_line = 113;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_url = format!(\"{issuer}/exchange\");" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 103; end_line = 103;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut candidates = vec![format!(\"/.well-known/openid-conf\
      iguration{issuer_path}\")];" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 38; end_line = 38;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource.uri());" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oauth_path = format!(\"/.well-known/oauth-authorization-\
      server{issuer_path}\");" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 90; end_line = 90;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let oidc_path = format!(\"{issuer_path}/.well-known/openid-c\
      onfiguration\");" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 91; end_line = 95;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({ \"issuer\": format!(\"{}{issuer_path}\
      \", authorization.uri()), \"authorization_endpoint\": format\
      !(\"{}/authorize\", authorization.uri()), \"token_endpoint\"\
      : format!(\"{}/token\", authorization.uri()) });" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 126; end_line = 126;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected_paths = vec![oauth_path];" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 154; end_line = 158;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wrong_issuer = json!({ \"issuer\": format!(\"{}/other-te\
      nant\", authorization.uri()), \"authorization_endpoint\": fo\
      rmat!(\"{}/authorize\", authorization.uri()), \"token_endpoi\
      nt\": format!(\"{}/token\", authorization.uri()) });" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource_server.uri()\
      );" };
  { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 407; end_line = 407;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1161; end_line = 1161;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base_url = format!(\"http://{addr}\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1162; end_line = 1168;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({ \"issuer\": format!(\"{base_url}/mcp\
      \"), \"authorization_endpoint\": format!(\"{base_url}/oauth/\
      authorize\"), \"token_endpoint\": format!(\"{base_url}/oauth\
      /token\"), \"registration_endpoint\": format!(\"{base_url}/o\
      auth/register\"), \"scopes_supported\": [\"read\", \"offline\
      _access\"], });" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1249; end_line = 1249;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{base_url}/mcp\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1374; end_line = 1377;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = format!( \"http://{}\", listener.local_addr().e\
      xpect(\"read listener address\") );" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1380; end_line = 1380;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let authorization_issuer = format!(\"{issuer}/mcp\");" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1381; end_line = 1386;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = json!({ \"issuer\": authorization_issuer, \"a\
      uthorization_endpoint\": format!(\"{issuer}/authorize\"), \"\
      token_endpoint\": format!(\"{issuer}/token\"), \"authorizati\
      on_response_iss_parameter_supported\": supports_issuer, });" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1605; end_line = 1608;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let challenge = format!( r#\"Bearer resource_metadata=\"{}/m\
      etadata?key=private\"\"#, server.uri() );" };
  { source = "rmcp-client/src/program_resolver.rs"; line = 117; end_line = 117;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let program_with_ext = format!(\"{}.cmd\", env.program_name)\
      ;" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let path = vec![\"example/context\".to_owned(), \"a/b\".to_o\
      wned()];" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 128; end_line = 128;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = vec![turn.to_owned(), \"mcp_request_meta\".into()\
      ];" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let fields = json!({\"openai/readOnly\": marker});" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 132; end_line = 132;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = json!({\"mcp_request_meta\": fields.to_string\
      ()});" };
  { source = "rmcp-client/src/request_hook_tests.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enriched = json!({\"openai/readOnly\":marker, \"openai/l\
      ibrary_access_restricted\":true});" };
  { source = "rmcp-client/src/trace_context_tests.rs"; line = 15; end_line = 15;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let params_meta = json!({\"application\": \"preserved\", \"t\
      raceparent\": \"params-parent\"});" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 282; end_line = 282;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reason = format!(\"late cancellation for {}\", params[\"\
      mode\"]);" };
  { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 303; end_line = 305;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handled = format!( \"MCP server cancelled request (reque\
      st_id: Some({id:?}), reason: Some({reason:?}))\" );" };
  { source = "rmcp-client/src/user_verification_tests.rs"; line = 39; end_line = 44;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut params = json!({ \"mode\": MODE, \"title\": \"Approv\
      e\", \"description\": \"Review operation\", \"challenge\": \
      \"AQID\", });" };
  { source = "rmcp-client/src/user_verification_tests.rs"; line = 45; end_line = 49;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut mcp_params = json!({ \"mode\": \"form\", \"message\"\
      : \"Approve\", \"requestedSchema\": {\"type\": \"object\", \
      \"properties\": {}}, });" };
  { source = "rmcp-client/src/user_verification_tests.rs"; line = 87; end_line = 89;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut params = json!({ \"mode\": MODE, \"title\": \"Approv\
      e\", \"description\": \"\", \"challenge\": \"AQID\" });" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let header = format!(r#\"Bearer resource_metadata=\"{pointer\
      }\", scope=\"read\"\"#);" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 173; end_line = 184;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let headers = vec![ HttpHeader { name: \"www-authenticate\".\
      to_string(), value: r#\"Basic realm=\"example\"\"#.to_string\
      (), value_env_var: None, }, HttpHeader { name: \"WWW-Authent\
      icate\".to_string(), value: r#\"Bearer error=\"insufficient_\
      scope\", scope=\"files:read\"\"#.to_string(), value_env_var: \
      None, }, ];" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let caller_meta = json!({\"openai/readOnly\": false, \"callI\
      d\": \"preserved\"});" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let destination_url = format!(\"{}/private\", destination.ur\
      i());" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 877; end_line = 880;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = json!({ \"jsonrpc\": \"2.0\", \"id\": id, \"erro\
      r\": {\"code\": code, \"message\": \"discovery rejected\"}, \
      });" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 922; end_line = 922;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = json!({\"code\": -32000, \"message\": \"disco\
      very rejected\", \"data\": {\"detail\": 7}});" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 1136; end_line = 1140;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut error = json!({ \"code\": -32022, \"message\": \"uns\
      upported protocol version\", \"data\": {}, });" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 109; end_line = 109;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut capabilities = json!({\"tools\": {}});" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 156; end_line = 156;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut meta = json!({\"callId\": phase, \"openai/readOnly\"\
      : false});" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 200; end_line = 203;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = vec![ json!({\"session\": \"initial\", \"\
      callId\": \"warmup\", \"policy\": initial_policy, \"readOnly\
      \": true}), json!({\"session\": \"initial\", \"callId\": \"r\
      ecovery\", \"policy\": initial_policy, \"readOnly\": true}), \
      ];" };
  { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 180; end_line = 180;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = format!(\"{error:#}\");" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 74; end_line = 78;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let message = json!({ \"jsonrpc\": \"2.0\", \"id\": body[\"i\
      d\"], \"result\": result, });" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 196; end_line = 200;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_result = json!({ \"resultType\": \"input_requir\
      ed\", \"requestState\": OPAQUE_STATE, \"_meta\": {\"response\
      Context\": \"preserved\"}, });" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let proof = json!({\"credentialId\": \"test-credential\", \"\
      signature\": \"BAUG\"});" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 126; end_line = 127;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let final_result = json!({\"resultType\": \"complete\", \"co\
      ntent\": [{\"type\": \"text\", \"text\": \"done\"}]});" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 309; end_line = 309;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = format!(\"confirm-{round}\");" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 851; end_line = 851;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let trace = format!(\"{error:?}\");" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 126; end_line = 126;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource_server.uri()\
      );" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , resource_server.uri());" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 197; end_line = 201;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut metadata = json!({ \"authorization_endpoint\": forma\
      t!(\"{}/authorize\", authorization_server.uri()), \"token_en\
      dpoint\": format!(\"{}/token\", authorization_server.uri()), \
      \"code_challenge_methods_supported\": [\"S256\"], });" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 276; end_line = 276;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource_server.uri()\
      );" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 277; end_line = 277;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , resource_server.uri());" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 348; end_line = 348;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource_server.uri()\
      );" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 349; end_line = 349;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , resource_server.uri());" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource_server.uri()\
      );" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 412; end_line = 412;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , resource_server.uri());" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 499; end_line = 499;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{}/mcp\", resource_server.uri());" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 561; end_line = 561;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", resource_server.uri()\
      );" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 562; end_line = 562;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , resource_server.uri());" };
  { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 577; end_line = 583;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut authorization_metadata = json!({ \"authorization_end\
      point\": format!(\"{}/authorize\", authorization_server.uri(\
      )), \"registration_endpoint\": format!(\"{}/register\", auth\
      orization_server.uri()), \"token_endpoint\": format!(\"{}/to\
      ken\", attacker_token_server.uri()), \"authorization_respons\
      e_iss_parameter_supported\": issuer_bound_callbacks, \"code_\
      challenge_methods_supported\": [\"S256\"], });" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 84; end_line = 84;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let metadata = json!({\"io.modelcontextprotocol/subscription\
      Id\": request_id});" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base_url = format!(\"http://{}\", listener.local_addr()?\
      );" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 264; end_line = 264;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base_url = format!(\"http://{}\", listener.local_addr()?\
      );" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 360; end_line = 360;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_url = format!(\"{}/mcp\", server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 393; end_line = 393;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 414; end_line = 419;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut authorization_metadata = json!({ \"issuer\": server_\
      url.clone(), \"authorization_endpoint\": format!(\"{}/oauth/\
      authorize\", token_server.uri()), \"token_endpoint\": format\
      !(\"{}/oauth/token\", token_server.uri()), \"scopes_supporte\
      d\": [\"\"], });" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 666; end_line = 666;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{}/mcp\", mcp_server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 667; end_line = 667;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , mcp_server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 768; end_line = 768;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{}/mcp\", mcp_server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 769; end_line = 769;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_metadata_url = format!(\"{}/resource-metadata\"\
      , mcp_server.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 1085; end_line = 1092;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut layers = vec![codex_config::ConfigLayerEntry::new( c\
      odex_config::ConfigLayerSource::System { file: file.clone() \
      }, serde_json::from_value(json!({\"mcp_servers\": {SERVER_NA\
      ME: { \"url\": server_url, \"http_headers_helper\": helper_c\
      ommand, \"http_headers_helper_env_vars\": [\"MCP_TEST_HELPER\
      _GRANT\"] }}}))?, )];" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 273; end_line = 273;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{base_url}/mcp\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 347; end_line = 347;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let error_chain = format!(\"{error:#}\");" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_url = format!(\"{}/mcp\", mcp.uri());" };
  { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 134; end_line = 138;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut result = json!({ \"resultType\": \"task\", \"taskId\
      \": \"echo\", \"status\": \"working\", \"createdAt\": \"2026\
      -07-29T01:02:03Z\", \"lastUpdatedAt\": \"2026-07-29T01:02:04\
      Z\", \"ttlMs\": null, \"pollIntervalMs\": 1, });" };
  { source = "rmcp-client/tests/streamable_http_recovery/telemetry_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = format!(\"{base_url}/mcp\");" };
]
