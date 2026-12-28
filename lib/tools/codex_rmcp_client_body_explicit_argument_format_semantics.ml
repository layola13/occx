(* Completeness deepening round 81 (2026-12-26, tools
   line): body-level explicit-argument [format!]
   invocations -- every bare [format!(<literal>, <arg>,
   ..)] carrying at least one explicit positional or
   named argument, the captured-identifier-only form
   left for its own round, 492 occurrences in all
   (see codex_body_explicit_argument_format_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the rmcp-client share: 226
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, argument_count,
   argument_kind ([positional] / [named] / [mixed]),
   context (what immediately precedes the invocation,
   a leading [&] / [&mut] recorded in [reference]),
   reference and invocation text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  The format
   literal is fixed text; every explicit argument
   evaluates left to right before formatting, and a
   placeholder with no argument is a compile error
   upstream, never a defaulted or fabricated value
   at run time.  ococ overlap: OCaml [Printf] has no
   Rust captured-identifier, named-argument or
   [Display] placeholder surface to reuse; registered
   only, no replacement. *)

open Codex_body_explicit_argument_format_semantics

let bodied_occurrences = 226

let all_occurrences : explicit_argument_format list =
  [
    { source = "rmcp-client/src/auth_status.rs"; line = 617;
      end_line = 617; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/redirect-target\", redirect_target.uri())" };
    { source = "rmcp-client/src/auth_status.rs"; line = 638;
      end_line = 638; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/src/auth_status.rs"; line = 679;
      end_line = 679; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 84;
      end_line = 84; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"rmcp-test-process-{}\", std::process::id())" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 876;
      end_line = 876; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"missing arguments for {} tool\", request.name)" };
    { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 909;
      end_line = 909; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"ECHOING: {}\", args.message)" };
    { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 356;
      end_line = 356; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"ECHOING: {}\", args.message)" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 95;
      end_line = 95; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/enterprise?{query}\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 96;
      end_line = 96; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/enterprise/tools?{query}\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 97;
      end_line = 97; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 108;
      end_line = 108; argument_count = 1;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!(\"{}/unused\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 175;
      end_line = 175; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 177;
      end_line = 177; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/enterprise/resource\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 232;
      end_line = 232; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/capture\", attacker.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 297;
      end_line = 297; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 298;
      end_line = 298; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/custom/metadata\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 408;
      end_line = 408; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 409;
      end_line = 409; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 410;
      end_line = 410; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_auth_tests.rs"; line = 411;
      end_line = 418; argument_count = 3;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.{}\", \
      URL_SAFE_NO_PAD.encode(br#\"{\"alg\":\"ES256\",\"typ\":\"oauth-id-ja\
      g+jwt\"}\"#), \
      URL_SAFE_NO_PAD.encode(serde_json::to_vec(&json!({\"iss\": idp, \
      \"aud\": issuer, \"client_id\": \"resource-client\", \"sub\": \
      \"user\", \"jti\": \"one\", \"iat\": 0, \"exp\": u64::MAX, \
      \"resource\": resource}))?), \
      URL_SAFE_NO_PAD.encode(b\"signature\") )" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 49;
      end_line = 53; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"{}.{}.c2lnbmF0dXJl\", \
      URL_SAFE_NO_PAD.encode(br#\"{\"alg\":\"ES256\",\"typ\":\"oauth-id-ja\
      g+jwt\"}\"#), \
      URL_SAFE_NO_PAD.encode(serde_json::to_vec(claims).expect(\"se\
      rialize claims\")) )" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 83;
      end_line = 83; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 84;
      end_line = 84; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 89;
      end_line = 89; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 149;
      end_line = 149; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 150;
      end_line = 150; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 151;
      end_line = 151; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 252;
      end_line = 255; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Basic {}\", \
      base64::engine::general_purpose::STANDARD.encode(format!(\"{c\
      lient_id}:{encoded}\")) )" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 321;
      end_line = 321; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 322;
      end_line = 322; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 323;
      end_line = 323; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 378;
      end_line = 378; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 379;
      end_line = 379; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 380;
      end_line = 380; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 490;
      end_line = 490; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 491;
      end_line = 491; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/as\", server.uri())" };
    { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 492;
      end_line = 492; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 179;
      end_line = 179; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 183;
      end_line = 183; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 211;
      end_line = 211; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 250;
      end_line = 250; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 265;
      end_line = 265; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}/mcp\", listener.local_addr()?)" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 326;
      end_line = 326; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 378;
      end_line = 378; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 412;
      end_line = 412; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/ema_identity_tests.rs"; line = 34;
      end_line = 43; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.signature\", \
      URL_SAFE_NO_PAD.encode(br#\"{\"alg\":\"ES256\"}\"#), \
      URL_SAFE_NO_PAD.encode( serde_json::to_vec(&json!({ \
      \"iss\":issuer,\"aud\":\"idp-client\",\"sub\":subject,\"exp\":expires_\
      at, })) .expect(\"claims\") ) )" };
    { source = "rmcp-client/src/ema_identity_tests.rs"; line = 81;
      end_line = 81; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/ema_identity_tests.rs"; line = 108;
      end_line = 108; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 134;
      end_line = 138; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"GET {}?{} HTTP/1.1\\r\\nHost: \
      127.0.0.1:{port}\\r\\nConnection: close\\r\\n\\r\\n\", \
      callback.path(), callback.query().expect(\"query\") )" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 157;
      end_line = 157; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 174;
      end_line = 174; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 275;
      end_line = 275; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 287;
      end_line = 294; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.signature\", \
      URL_SAFE_NO_PAD.encode(r#\"{\"alg\":\"ES256\"}\"#), \
      URL_SAFE_NO_PAD.encode( \
      json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterprise-client\",\"\
      exp\":4102444800_u64}) .to_string() ) )" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 356;
      end_line = 356; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 358;
      end_line = 365; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.signature\", \
      URL_SAFE_NO_PAD.encode(r#\"{\"alg\":\"ES256\"}\"#), \
      URL_SAFE_NO_PAD.encode( \
      json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterprise-client\",\"\
      exp\":4102444800_u64}) .to_string() ) )" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 413;
      end_line = 417; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Basic {}\", base64::engine::general_purpose::STANDARD \
      .encode(format!(\"enterprise-client:{CLIENT_SECRET}\")) )" };
    { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 591;
      end_line = 591; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/callback\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 27;
      end_line = 34; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.signature\", \
      URL_SAFE_NO_PAD.encode(r#\"{\"alg\":\"ES256\"}\"#), \
      URL_SAFE_NO_PAD.encode( \
      json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterprise-client\",\"\
      exp\":4102444800_u64}) .to_string() ) )" };
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 124;
      end_line = 124; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/idp\", server.uri())" };
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 126;
      end_line = 133; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.signature\", \
      URL_SAFE_NO_PAD.encode(r#\"{\"alg\":\"ES256\"}\"#), \
      URL_SAFE_NO_PAD.encode( \
      json!({\"iss\":issuer,\"sub\":\"user\",\"aud\":\"enterprise-client\",\"\
      exp\":4102444800_u64}) .to_string() ) )" };
    { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 401;
      end_line = 401; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{:x}\", Sha256::digest(user.as_bytes()))" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 300;
      end_line = 300; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"DELETE returned HTTP {}\", response.status)" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 578;
      end_line = 581; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"expected acknowledgement for MCP reply, got HTTP \
      {}\", response.status )" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 612;
      end_line = 615; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"server rejected discovery after offering a modern \
      protocol: {}\", error.error )" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 673;
      end_line = 673; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\" (WWW-Authenticate: {})\", body_preview(value))" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 677;
      end_line = 677; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}{auth}\", preview())" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 853;
      end_line = 856; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"{content_type}; body: {}\", \
      body_preview(String::from_utf8_lossy(&body).to_string()) )" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 1022;
      end_line = 1022; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"GET returned HTTP {}\", response.status)" };
    { source = "rmcp-client/src/http_client_adapter.rs"; line = 1077;
      end_line = 1080; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \"... (truncated {} bytes)\", \
      body_len.saturating_sub(boundary) )" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 352;
      end_line = 352; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"AgentAssertion proof-{}\", self.0)" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 402;
      end_line = 402; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/leaked\", server.uri())" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 425;
      end_line = 425; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 464;
      end_line = 464; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/redirect\", server.uri())" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 556;
      end_line = 556; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 648;
      end_line = 648; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"http://{}/mcp\", listener.local_addr()?)" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 817;
      end_line = 817; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}{path}\", server.uri())" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 956;
      end_line = 956; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr().unwrap())" };
    { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 1154;
      end_line = 1154; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 192;
      end_line = 192; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/start\", server.uri())" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 210;
      end_line = 210; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/start\", server.uri())" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 316;
      end_line = 316; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/start\", server.uri())" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 354;
      end_line = 354; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/private\", destination.uri())" };
    { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 368;
      end_line = 368; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/start\", server.uri())" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 65;
      end_line = 72; argument_count = 3;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"test \\\"$(pwd)\\\" = '{0}'; test -n \\\"$HOME\\\"; \
      test -n \\\"$PATH\\\"; \\\n             printf x >> '{1}'; sleep \
      0.2; printf x > '{2}'; \\\n             printf \
      '{{\\\"X-Gateway\\\":\\\"token\\\"}}'\", cwd.display(), \
      cancelled_invocations.display(), cancelled_finished.display(), )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 124;
      end_line = 128; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"sleep 0.6; printf '%s\\\\n' \\\"$$\\\" > '{}'; sleep \
      30; printf x > '{}'\", dropped_started.display(), \
      dropped_finished.display(), )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 183;
      end_line = 186; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( r#\"echo x>>\"{0}\" & echo {{\"X-Gateway\":\"valid\"}} \
      & exit /b 23\"#, failed_invocations.display() )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 188;
      end_line = 191; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"echo x >> '{0}'; printf \
      '{{\\\"X-Gateway\\\":\\\"valid\\\"}}'; exit 23\", \
      failed_invocations.display() )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 211;
      end_line = 216; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"printf x >> '{0}'; count=$(wc -c < '{0}'); \\\n       \
      if [ \\\"$count\\\" -gt 1 ]; then exit 23; fi; \\\n         \
      printf '{{\\\"X-Gateway\\\":\\\"token\\\"}}'\", \
      invocations.display(), )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 264;
      end_line = 264; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}/start\", \
      cross_listener.local_addr().unwrap())" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 278;
      end_line = 278; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}/mcp\", listener.local_addr().unwrap())" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 289;
      end_line = 292; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"printf x >> '{}'; printf \
      '{{\\\"Proxy-Authorization\\\":\\\"Bearer \
      token\\\",\\\"X-Label\\\":\\\"café\\\"}}'\", \
      invocation_file.display(), )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 362;
      end_line = 362; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}/mcp\", listener.local_addr().unwrap())" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 395;
      end_line = 401; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"printf x >> '{0}'; count=$(wc -c < '{0}'); \
      count=$((count)); \\\n             if [ \\\"$count\\\" -eq 1 ]; \
      then \\\n                 printf \
      '{{\\\"{credential_header}\\\":\\\"Bearer \
      token-1\\\",\\\"X-Helper-Only\\\":\\\"stale\\\"}}'; \\\n         \
      else printf '{{\\\"{credential_header}\\\":\\\"Bearer \
      token-%s\\\"}}' \\\"$count\\\"; fi\", invocations.display(), )" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 485;
      end_line = 485; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/http_headers_tests.rs"; line = 496;
      end_line = 499; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"printf x >> '{0}'; count=$(wc -c < '{0}'); \
      {helper_output}\", invocations.display(), )" };
    { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 69;
      end_line = 69; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(r\"\\\\.\\pipe\\codex-mcp-{}\", Uuid::new_v4().simple())" };
    { source = "rmcp-client/src/oauth.rs"; line = 1310;
      end_line = 1310; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{MCP_OAUTH_SECRET_PREFIX}_{}\", &hex[..32])" };
    { source = "rmcp-client/src/oauth.rs"; line = 1323;
      end_line = 1326; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to read credentials file at {}\", \
      path.display() )" };
    { source = "rmcp-client/src/oauth.rs"; line = 1332;
      end_line = 1335; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to parse credentials file at {}\", \
      path.display() )" };
    { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 124;
      end_line = 133; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}.{}.signature\", \
      URL_SAFE_NO_PAD.encode(br#\"{\"alg\":\"ES256\"}\"#), \
      URL_SAFE_NO_PAD.encode( json!({ \"iss\":\"https://idp.example\", \
      \"aud\":\"client\", \"sub\":\"user\", \"exp\":4102444800_u64, }) \
      .to_string() ), )" };
    { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 44;
      end_line = 44; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{:x}.{suffix}\", Sha256::digest(key.as_bytes()))" };
    { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 94;
      end_line = 97; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth refresh credentials for server {} are missing \
      an authorization server issuer; authorization required\", \
      tokens.server_name )" };
    { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 107;
      end_line = 110; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth metadata for server {} did not include an \
      authorization server issuer; authorization required\", \
      tokens.server_name )" };
    { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 116;
      end_line = 119; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth authorization server issuer changed for server \
      {}; authorization required\", tokens.server_name )" };
    { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 54;
      end_line = 54; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{:x}.lock\", hasher.finalize())" };
    { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 65;
      end_line = 65; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to open OAuth refresh lock {}\", \
      path.display())" };
    { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 97;
      end_line = 97; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to lock OAuth refresh lock {}\", \
      path.display())" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 84;
      end_line = 87; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth refresh task failed for server {}\", \
      self.inner.server_name )" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 134;
      end_line = 137; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth tokens for server {} were removed before \
      refresh; authorization required\", self.inner.server_name )" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 151;
      end_line = 154; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth refresh credentials for server {} could not be \
      bound to the previously validated issuer; authorization \
      required\", self.inner.server_name )" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 167;
      end_line = 170; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"OAuth tokens for server {} cannot be refreshed; \
      authorization required\", self.inner.server_name )" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 208;
      end_line = 211; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"failed to refresh OAuth tokens for server {}: \
      {error}\", self.inner.server_name )" };
    { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 219;
      end_line = 222; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"failed to refresh OAuth tokens for server {}\", \
      self.inner.server_name )" };
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 214;
      end_line = 217; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( r#\"Bearer \
      resource_metadata=\"{}/metadata?key=private\"\"#, server.uri() )" };
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1306;
      end_line = 1306; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1331;
      end_line = 1331; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1332;
      end_line = 1332; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", server.uri())" };
    { source = "rmcp-client/src/oauth/tests/persistor_tests.rs"; line = 1333;
      end_line = 1333; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 107;
      end_line = 107; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 113;
      end_line = 113; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 169;
      end_line = 169; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 307;
      end_line = 307; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", issuer_server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 314;
      end_line = 314; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", endpoint_server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 315;
      end_line = 315; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", endpoint_server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 316;
      end_line = 316; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/register\", endpoint_server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 380;
      end_line = 383; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Basic {}\", \
      STANDARD.encode(format!(\"{DUMMY_CLIENT_ID}:{DUMMY_CLIENT_SEC\
      RET}\")) )" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 387;
      end_line = 387; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 388;
      end_line = 388; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 418;
      end_line = 418; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", authorization_server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 419;
      end_line = 419; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", server.uri())" };
    { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 420;
      end_line = 420; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/register\", server.uri())" };
    { source = "rmcp-client/src/oauth_discovery_tests.rs"; line = 120;
      end_line = 123; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( r#\"Bearer scope=\"other\", \
      resource_metadata=\"{}/metadata\"\"#, other.uri() )" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 38;
      end_line = 38; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 43;
      end_line = 46; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Bearer \
      resource_metadata=\\\"{}/resource-metadata\\\"\", resource.uri() \
      )" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 54;
      end_line = 54; argument_count = 1;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!(\"{}{issuer_path}\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 92;
      end_line = 92; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}{issuer_path}\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 93;
      end_line = 93; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 94;
      end_line = 94; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 155;
      end_line = 155; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/other-tenant\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 156;
      end_line = 156; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 157;
      end_line = 157; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", authorization.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 229;
      end_line = 229; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 235;
      end_line = 235; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}{request_path}\", server.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 316;
      end_line = 316; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 331;
      end_line = 331; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/redirected-register\", redirect_target.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 369;
      end_line = 369; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/register\", resource_server.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 407;
      end_line = 407; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 444;
      end_line = 444; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/warmup\", server.uri())" };
    { source = "rmcp-client/src/oauth_http_client_security_tests.rs"; line = 455;
      end_line = 455; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/register\", server.uri())" };
    { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 14;
      end_line = 14; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(r\"\\\\.\\pipe\\codex-mcp-{}\", Uuid::new_v4())" };
    { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 37;
      end_line = 37; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(r\"\\\\.\\pipe\\codex-mcp-{}\", Uuid::nil())" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 339;
      end_line = 339; argument_count = 1;
      argument_kind = "positional"; context = "comparison";
      reference = false;
      text = "format!(\"http/request failed: {}\", \
      NetworkPolicyDenied::Destination)" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1374;
      end_line = 1377; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"http://{}\", listener.local_addr().expect(\"read \
      listener address\") )" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1605;
      end_line = 1608; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( r#\"Bearer \
      resource_metadata=\"{}/metadata?key=private\"\"#, server.uri() )" };
    { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1627;
      end_line = 1627; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/src/program_resolver.rs"; line = 117;
      end_line = 117; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}.cmd\", env.program_name)" };
    { source = "rmcp-client/src/program_resolver.rs"; line = 197;
      end_line = 197; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}.cmd\", Self::TEST_PROGRAM)" };
    { source = "rmcp-client/src/protocol_mode.rs"; line = 56;
      end_line = 59; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"unsupported CODEX_MCP_PROTOCOL_VERSION `{}` for stdio \
      MCP server; expected `2026-07-28`\", version.to_string_lossy() )" };
    { source = "rmcp-client/src/user_verification_cancellation_tests.rs"; line = 282;
      end_line = 282; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"late cancellation for {}\", params[\"mode\"])" };
    { source = "rmcp-client/src/www_authenticate.rs"; line = 58;
      end_line = 58; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"Bearer {}\", fields.join(\", \"))" };
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 55;
      end_line = 55; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 368;
      end_line = 368; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/forwarded\", redirect_target.uri())" };
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 376;
      end_line = 376; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 431;
      end_line = 431; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 456;
      end_line = 456; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/private\", destination.uri())" };
    { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 108;
      end_line = 108; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_message_limits.rs"; line = 152;
      end_line = 155; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"event: message\\ndata: {}\\n\\n\", \
      tools_response(&body, &padding), )" };
    { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 123;
      end_line = 123; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 55;
      end_line = 55; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 126;
      end_line = 126; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 127;
      end_line = 127; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 198;
      end_line = 198; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", authorization_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 199;
      end_line = 199; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", authorization_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 276;
      end_line = 276; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 277;
      end_line = 277; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 309;
      end_line = 312; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"{}/redirected-authorization-metadata\", \
      redirect_target.uri() )" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 348;
      end_line = 348; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 349;
      end_line = 349; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 411;
      end_line = 411; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 412;
      end_line = 412; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 434;
      end_line = 434; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/redirect-target\", redirect_target.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 499;
      end_line = 499; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 561;
      end_line = 561; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 562;
      end_line = 562; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", resource_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 578;
      end_line = 578; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", authorization_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 579;
      end_line = 579; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/register\", authorization_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 580;
      end_line = 580; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", attacker_token_server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs"; line = 601;
      end_line = 604; argument_count = 1;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!( \"{}/.well-known/untrusted-provider\", \
      resource_server.uri() )" };
    { source = "rmcp-client/tests/mcp_2026_sse_discovery.rs"; line = 33;
      end_line = 33; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 36;
      end_line = 36; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{}:certs\\\\custom-ca.pem\", char::from(drive))" };
    { source = "rmcp-client/tests/mcp_events.rs"; line = 161;
      end_line = 161; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr()?)" };
    { source = "rmcp-client/tests/mcp_events.rs"; line = 264;
      end_line = 264; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr()?)" };
    { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 57;
      end_line = 57; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to parse pid from {}\", path.display())" };
    { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 64;
      end_line = 64; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to read {}\", path.display())" };
    { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 176;
      end_line = 176; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"#!{}\\n\", interpreter.display())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 93;
      end_line = 93; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 98;
      end_line = 98; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 99;
      end_line = 99; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 289;
      end_line = 289; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 360;
      end_line = 360; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 393;
      end_line = 393; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 416;
      end_line = 416; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", token_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 417;
      end_line = 417; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", token_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 593;
      end_line = 593; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"header helper{}\", std::env::consts::EXE_SUFFIX)" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 666;
      end_line = 666; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", mcp_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 667;
      end_line = 667; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", mcp_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 691;
      end_line = 691; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", issuer_b.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 692;
      end_line = 692; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", issuer_b.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 768;
      end_line = 768; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", mcp_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 769;
      end_line = 769; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/resource-metadata\", mcp_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 809;
      end_line = 809; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", issuer_a.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 810;
      end_line = 810; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", issuer_a.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 820;
      end_line = 820; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", issuer_b.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 821;
      end_line = 821; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", issuer_b.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 897;
      end_line = 897; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 898;
      end_line = 898; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 913;
      end_line = 913; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/mcp\", server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 932;
      end_line = 932; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/authorize\", first_login_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 933;
      end_line = 933; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/oauth/token\", first_login_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 939;
      end_line = 939; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", first_login_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 103;
      end_line = 103; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}/mcp\", mcp.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 111;
      end_line = 111; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/authorize\", authorization.uri())" };
    { source = "rmcp-client/tests/streamable_http_oauth_tool_call.rs"; line = 112;
      end_line = 112; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/token\", authorization.uri())" };
    { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 89;
      end_line = 89; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", http_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_remote.rs"; line = 116;
      end_line = 116; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{}/ready\", http_server.uri())" };
    { source = "rmcp-client/tests/streamable_http_user_agent.rs"; line = 53;
      end_line = 53; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}/mcp\", server.uri())" };
  ]
