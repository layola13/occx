(*
   Completeness deepening round 52 (2026-12-25, tools line):
   body-level remaining literal-value let bindings
   [let <pat> = <literal>;] (476 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_literal_value_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies rmcp-client 76 occurrences (test-file 54)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ident] / [mut-ident] / [tuple]),
   literal_kind ([string] / [byte-string] / [array] /
   [tuple] / [numeric] / [bool]), context (what immediately
   precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string
   literals collapsed (comments dropped where collapsing
   would let them swallow code), in source order. ococ
   overlap: OCaml spells these values with its own string,
   array, tuple, numeric and boolean literals and has no
   Rust byte-string or raw-string surface; registered
   only, no replacement.
*)

open Codex_body_let_literal_value_semantics

let bodied_occurrences = 76

let all_occurrences : literal_value_let list = [
  { source = "rmcp-client/src/bin/test_mcp_2026_stdio_server.rs"; line = 68; end_line = 68;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut initialized = false;" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 155; end_line = 155;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut bind_retries = 0;" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 443; end_line = 443;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let default_addr = \"127.0.0.1:3920\";" };
  { source = "rmcp-client/src/ema_auth_policy_tests.rs"; line = 8; end_line = 8;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server = \"https://mcp.example/enterprise/tools?tenant=one\";" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 71; end_line = 75;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback_paths = [ \"/.well-known/oauth-protected-resource/enter\
      prise\", \"/enterprise/.well-known/oauth-protected-resource\", \"/.w\
      ell-known/oauth-protected-resource\", ];" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let query = \"tenant=one%2Ftwo&tenant=three+four&flag=&encoded=%2f\"\
      ;" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 112; end_line = 112;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let requested_scopes = [\"files.read\".to_string(), \"files.write\".\
      to_string()];" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let idp_secret = \"idp:+ /%secret\";" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 185; end_line = 185;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource_secret = \"resource:+ /%secret\";" };
  { source = "rmcp-client/src/ema_exchange_tests.rs"; line = 309; end_line = 309;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let requested = [\"files.read\".to_string(), \"files.write\".to_stri\
      ng()];" };
  { source = "rmcp-client/src/ema_http_client_regression_tests.rs"; line = 105; end_line = 105;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let endpoint = \"https://mcp.example/mcp?tenant=one\";" };
  { source = "rmcp-client/src/ema_identity_tests.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer = \"https://idp.example\";" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 206; end_line = 206;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let issuer = \"https://idp.example\";" };
  { source = "rmcp-client/src/enterprise_oauth_logout_tests.rs"; line = 26; end_line = 26;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = \"https://idp.example\";" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 54; end_line = 54;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut redirects = 0;" };
  { source = "rmcp-client/src/http_client_redirect_tests.rs"; line = 255; end_line = 255;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = \"https://mcp.example/start\";" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 460; end_line = 460;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unchanged = \"printf '{\\\"Proxy-Authorization\\\":\\\"Bearer to\
      ken\\\"}'\";" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 461; end_line = 461;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changed = \"printf '{\\\"Proxy-Authorization\\\":\\\"Bearer toke\
      n-%s\\\"}' \\\"$count\\\"\";" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 462; end_line = 462;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failed = \"if [ \\\"$count\\\" -gt 1 ]; then exit 23; fi; printf\
       '{\\\"Proxy-Authorization\\\":\\\"Bearer token\\\"}'\";" };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 564; end_line = 564;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = \"if [ -e invoked ]; then printf '{\\\"Proxy-Authoriza\
      tion\\\":\\\"Bearer fresh\\\"}'; else touch invoked; printf '{}'; fi\
      \";" };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 34; end_line = 34;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut output = [0; 3];" };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut input = [0; 2];" };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut mode = 0;" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 286; end_line = 286;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sentinel = \"private-workspace-sentinel\";" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 374; end_line = 374;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let issuer = \"https://idp.example\";" };
  { source = "rmcp-client/src/oauth/ema_identity_tests.rs"; line = 375; end_line = 375;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enterprise_name = \"ema-idp:synthetic-identity\";" };
  { source = "rmcp-client/src/oauth/enterprise_generation.rs"; line = 75; end_line = 75;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let mut generation = [0; 32];" };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 70; end_line = 70;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut reported_contention = false;" };
  { source = "rmcp-client/src/oauth/refresh_lock_tests.rs"; line = 9; end_line = 9;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let store_key = \"test-store-key\";" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 154; end_line = 184;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tags = [ ( \"store\", match store { OAuthStore::File => \"file\"\
      , OAuthStore::Secrets => \"secrets\", }, ), ( \"lock_mode\", match m\
      ode { OAuthStoreLockMode::Shared => \"shared\", OAuthStoreLockMode::\
      Exclusive(_) => \"exclusive\", }, ), ( \"operation\", match mode { O\
      AuthStoreLockMode::Shared => \"load\", OAuthStoreLockMode::Exclusive\
      (OAuthStoreWriteOperation::Save) => \"save\", OAuthStoreLockMode::Ex\
      clusive(OAuthStoreWriteOperation::Delete) => \"delete\", OAuthStoreL\
      ockMode::Exclusive(OAuthStoreWriteOperation::RetireRefreshToken) => \
      { \"retire_refresh_token\" } }, ), ( codex_otel::ORIGINATOR_TAG, Aut\
      hStorageOriginator::current().as_str(), ), ];" };
  { source = "rmcp-client/src/oauth/store_lock.rs"; line = 186; end_line = 186;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut reported_contention = false;" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let redirect = \"http://127.0.0.1:1234/callback/server?tenant=a\";" };
  { source = "rmcp-client/src/oauth_callback_input_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let redirect = \"http://127.0.0.1:1234/callback/server\";" };
  { source = "rmcp-client/src/oauth_callback_tests.rs"; line = 10; end_line = 10;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_url = \"https://mcp.example.com/mcp?tenant=one\";" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 199; end_line = 199;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let native = \"http://localhost:43123/callback/abc123ABC_-x\";" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 200; end_line = 200;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shared_native = \"http://localhost:43123/callback\";" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 201; end_line = 201;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom = \"https://callbacks.example.com/oauth/callback/abc123AB\
      C_-x\";" };
  { source = "rmcp-client/src/oauth_client_registration_tests.rs"; line = 514; end_line = 514;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let valid = \"http://127.0.0.1:43123/callback/abc123ABC_-x\";" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 303; end_line = 303;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut redirects = 0;" };
  { source = "rmcp-client/src/ordered_byte_transport_tests.rs"; line = 49; end_line = 52;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let received = [ timeout(Duration::from_secs(5), server.receive()).a\
      wait?, timeout(Duration::from_secs(5), server.receive()).await?, ];" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 171; end_line = 171;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut pid = 0;" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 197; end_line = 197;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut size = 0;" };
  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut bytes = [0; 3];" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1310; end_line = 1310;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let redirect_uri = \"http://127.0.0.1:43123/callback/configured-clie\
      nt\";" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 104; end_line = 104;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut waited = 0;" };
  { source = "rmcp-client/src/request_input.rs"; line = 76; end_line = 76;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state_only_rounds = 0;" };
  { source = "rmcp-client/src/request_input.rs"; line = 77; end_line = 77;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut submitted_verification_proof = false;" };
  { source = "rmcp-client/src/service_error_tests.rs"; line = 11; end_line = 11;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let message = \"error sending request for url (https://example.test/\
      mcp?sig=private)\";" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 595; end_line = 595;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut draining = false;" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 30; end_line = 35;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let contexts = [ \"send discover request\", \"send initialize reques\
      t\", \"send initialized notification\", \"receive initialize respons\
      e\", ];" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 47; end_line = 87;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let errors = [ StreamableHttpError::Client(StreamableHttpClientAdapt\
      erError::HttpRequest( ExecServerError::RequestNotSent(\"enterprise p\
      olicy is updating\".to_string()), )), StreamableHttpError::Client(St\
      reamableHttpClientAdapterError::HttpRequest( ExecServerError::HttpRe\
      quest(\"error sending request for url\".to_string()), )), Streamable\
      HttpError::Client(StreamableHttpClientAdapterError::HttpRequest( Exe\
      cServerError::Server { code: JSON_RPC_INTERNAL_ERROR_CODE, message: \
      \"http/request failed: error sending request for url\".to_string(), \
      }, )), StreamableHttpError::Client(StreamableHttpClientAdapterError:\
      :HttpRequest( ExecServerError::Protocol( \"http response stream `htt\
      p-1` failed: exec-server transport disconnected\" .to_string(), ), )\
      ), StreamableHttpError::Client(StreamableHttpClientAdapterError::Htt\
      pRequest( ExecServerError::Protocol( \"http response stream `http-1`\
       received seq 2, expected 1\".to_string(), ), )), StreamableHttpErro\
      r::Client(StreamableHttpClientAdapterError::HttpStatus { status: 502\
      , retryable: true, retry_after: None, body: \"upstream failure\".to_\
      string(), }), StreamableHttpError::UnexpectedServerResponse(\"HTTP 4\
      00: bad request\".into()), StreamableHttpError::Client(StreamableHtt\
      pClientAdapterError::Auth( codex_api::AuthError::Transient(\"credent\
      ial refresh unavailable\".to_string()), )), StreamableHttpError::Cli\
      ent(StreamableHttpClientAdapterError::Auth( codex_api::AuthError::Bu\
      ild(\"invalid authentication\".to_string()), )), StreamableHttpError\
      ::Client(StreamableHttpClientAdapterError::Auth( codex_api::AuthErro\
      r::Policy(codex_http_client::NetworkPolicyDenied::Revoked), )), ];" };
  { source = "rmcp-client/src/streamable_http_retry_tests.rs"; line = 110; end_line = 118;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let errors = [ anyhow::Error::new(rmcp::service::ClientInitializeErr\
      or::TransportError { error: transport_error(), context: \"send initi\
      alize request\".into(), }), anyhow::Error::new(ClientOperationError:\
      :from( rmcp::service::ServiceError::TransportSend(transport_error())\
      , )), ];" };
  { source = "rmcp-client/src/tool_task.rs"; line = 230; end_line = 230;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut attempt = 0;" };
  { source = "rmcp-client/src/trace_context_tests.rs"; line = 20; end_line = 26;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requests = [ ClientRequest::ListToolsRequest(ListToolsRequest::w\
      ith_param(params)), ClientRequest::CustomRequest(CustomRequest::new(\
       \"test/custom\", Some(json!({\"_meta\": params_meta})), )), ];" };
  { source = "rmcp-client/src/utils.rs"; line = 243; end_line = 243;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let custom_var = \"EXTRA_RMCP_ENV\";" };
  { source = "rmcp-client/src/utils.rs"; line = 244; end_line = 244;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value = \"from-env\";" };
  { source = "rmcp-client/src/utils.rs"; line = 256; end_line = 256;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom_var = \"EXTRA_REMOTE_RMCP_ENV\";" };
  { source = "rmcp-client/src/utils.rs"; line = 278; end_line = 278;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let remote_var = \"REMOTE_ONLY_RMCP_ENV\";" };
  { source = "rmcp-client/src/utils.rs"; line = 279; end_line = 279;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_var = \"LOCAL_RMCP_ENV\";" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 230; end_line = 230;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut segment_start = 0;" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 231; end_line = 231;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut in_quotes = false;" };
  { source = "rmcp-client/src/www_authenticate.rs"; line = 232; end_line = 232;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut escaped = false;" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 17; end_line = 17;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let header = r#\"Bearer resource_metadata=http://other.example/info?\
      test-pointer-canary, scope=\"read resource_metadata=value\", resourc\
      e_metadata=\"/info?v=1\"\"#;" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let header = r#\"Bearer resource_metadata=\"/metadata\", scope=\"rea\
      d\", realm=\"unfinished\"#;" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let header = r#\"Basic scope=\"basic\", bEaReR scope=\"read\", Beare\
      r realm=\"tools\", scope=\"list\", Digest scope=\"digest\"\"#;" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 78; end_line = 108;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ ( r#\"Bearer error=\"insufficient_scope\", scope=\"fil\
      es:read files:write\"\"#, \"files:read files:write\", ), ( r#\"Beare\
      r error=\"insufficient_scope\", ScOpE = \"files:read\"\"#, \"files:r\
      ead\", ), ( r#\"Bearer scope=\"read:data\", error=\"insufficient_sco\
      pe\"\"#, \"read:data\", ), (r#\"Bearer error=\"insufficient_scope\",\
       scope=read\"#, \"read\"), ( r#\"Bearer error=\"insufficient_scope\"\
      , scope=\"files:read\\ files:write\"\"#, \"files:read files:write\",\
       ), ( r#\"Bearer error=\"insufficient_scope\", error_description=\"r\
      equest scope=admin, not \\\"root\\\"\", scope=\"files:read\"\"#, \"f\
      iles:read\", ), ( r#\"Basic realm=\"example\", Bearer error=\"insuff\
      icient_scope\", scope=\"files:read\"\"#, \"files:read\", ), ( r#\"Ne\
      wauth scope=\"wrong\", Bearer error=\"insufficient_scope\", scope=\"\
      files:read\"\"#, \"files:read\", ), ];" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 131; end_line = 140;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ r#\"Bearer error=\"insufficient_scope\", scope=\"#, r#\
      \"Bearer error=\"insufficient_scope\", scope=\"read\\\"write\"\"#, r\
      #\"Bearer error=\"insufficient_scope\", scope=\"read\\\\write\"\"#, \
      r#\"Bearer error=\"insufficient_scope\", scope=\"read  write\"\"#, r\
      #\"Bearer error=\"insufficient_scope\", scope=read:data\"#, r#\"Bear\
      er error=\"insufficient_scope\", scope=files:read files:write\"#, r#\
      \"Bearer error=\"insufficient_scope\", scope=read=value\"#, r#\"Bear\
      er error=\"insufficient_scope\", scope=\"read\", scope=\"write\"\"#,\
       ];" };
  { source = "rmcp-client/src/www_authenticate_tests.rs"; line = 155; end_line = 160;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ r#\"Bearer error_description=\"request scope=admin\"\"\
      #, r#\"Bearer resource_scope=\"admin\"\"#, r#\"Bearer \"scope=admin\
      \"\"#, r#\"Bearer error_description=\"unterminated scope=admin\"#, ]\
      ;" };
  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-attribute"; terminator = "semicolon";
    text = "let cwd = r\"C:\\Users\\openai\\share\";" };
  { source = "rmcp-client/tests/foreign_stdio_cwd.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-attribute"; terminator = "semicolon";
    text = "let cwd = \"/home/openai/share\";" };
  { source = "rmcp-client/tests/mcp_2026_mrtr.rs"; line = 305; end_line = 309;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callers = [ (&client, \"first\"), (&client, \"second\"), (&other\
      _client, \"other connection\"), ];" };
  { source = "rmcp-client/tests/mcp_2026_stdio.rs"; line = 61; end_line = 61;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = \"#!/bin/sh\\nprintf '%s' \\\"$0\\\" > argv0\\nexec \\\
      \"$MCP_SERVER\\\" \\\"$@\\\"\\n\";" };
  { source = "rmcp-client/tests/mcp_2026_stdio_discovery.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-attribute"; terminator = "semicolon";
    text = "let requests_ca_bundle = \"certs/custom-ca.pem\";" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 399; end_line = 399;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = \"https://example.invalid/mcp\";" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 335; end_line = 335;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let challenge = r#\"Bearer error=\"invalid_token\", resource_metadat\
      a=\"https://example.com/.well-known/oauth-protected-resource\"\"#;" };
  { source = "rmcp-client/tests/streamable_http_user_agent.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let custom_user_agent = \"custom-agent/9.9\";" };
]
