(*
   Completeness deepening round 65 (2026-12-26, tools line): body-level
   message-annotated extraction let bindings
   [let x = f(<args>).expect(msg);] /
   [let x = Path::f(<args>).context(msg)?;] /
   [let x = Path::f(<args>).with_context(|| ..)?;]
   (53 of 482 occurrences; see
   codex_body_let_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies rmcp-client 53
   occurrences semantic 1:1 (rmcp-client 53), each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([plain-call] /
   [path-call]), tail_kind ([expect] / [context] /
   [with_context]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml binds a synchronously
   produced value and raises or returns a result explicitly;
   there is no [.expect(msg)] / anyhow [context] extraction
   convention; registered only, no replacement.
*)


open Codex_body_let_message_extraction_semantics

let bodied_occurrences = 53

let all_occurrences : message_extraction_let list = [
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 601; end_line = 620;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let elicitation = openai_form_elicitation(CustomRequest::new( \
      OPENAI_FORM_METHOD, Some(json!({ \"message\": \"Select a \
      template\", \"requestedSchema\": { \"type\": \"object\", \
      \"properties\": { \"template\": { \"type\": \"openai/imagePicker\", \
      \"items\": [{ \"id\": \"monthly-review\", \"title\": \"Monthly \
      review\", \"image\": \
      \"data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcv\
      MjAwMC9zdmciLz4=\" }] } } } })), )) .expect(\"valid openai/form \
      request\");"; };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 667; end_line = 672;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let result = typed_elicitation_result(ElicitationResponse { \
      action: ElicitationAction::Accept, content: Some(json!({ \
      \"confirmed\": true })), meta: Some(json!({ \"persist\": \"always\" \
      })), }) .expect(\"modern elicitation response should serialize\");"; };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 301; end_line = 301;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let url = Url::parse(endpoint).with_context(|| \
      format!(\"{description} is not a valid URL\"))?;"; };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 338; end_line = 338;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let server = Url::parse(server_url).context(\"enterprise MCP \
      server URL is invalid\")?;"; };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 343; end_line = 343;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resource = Url::parse(resource).context(\"enterprise MCP \
      resource indicator is invalid\")?;"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 8; end_line = 8;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempfile::tempdir().expect(\"helper directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 56; end_line = 56;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp = tempdir().expect(\"temporary helper directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 63; end_line = 75;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cancelled = HttpHeadersProvider::new( \
      \"https://example.com\", &McpHttpHeadersHelper::new(format!( \"test \
      \\\"$(pwd)\\\" = '{0}'; test -n \\\"$HOME\\\"; test -n \
      \\\"$PATH\\\"; \\\n             printf x >> '{1}'; sleep 0.2; \
      printf x > '{2}'; \\\n             printf \
      '{{\\\"X-Gateway\\\":\\\"token\\\"}}'\", cwd.display(), \
      cancelled_invocations.display(), cancelled_finished.display(), )), \
      cwd.clone(), ) .expect(\"cancelled provider\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 122; end_line = 131;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dropped = HttpHeadersProvider::new( \
      \"https://example.com\", &McpHttpHeadersHelper::new(format!( \
      \"sleep 0.6; printf '%s\\\\n' \\\"$$\\\" > '{}'; sleep 30; printf x \
      > '{}'\", dropped_started.display(), dropped_finished.display(), \
      )), cwd, ) .expect(\"dropped provider\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 180; end_line = 180;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp = tempfile::tempdir().expect(\"temporary helper \
      directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 193; end_line = 198;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let failed = HttpHeadersProvider::new( \
      \"https://example.com/mcp\", &McpHttpHeadersHelper::new(command), \
      temp.path().to_path_buf(), ) .expect(\"failed provider\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 202; end_line = 202;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let invocations = \
      std::fs::read_to_string(failed_invocations).expect(\"failed \
      invocation count\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 209; end_line = 209;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp = tempfile::tempdir().expect(\"temporary helper \
      directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 217; end_line = 222;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let provider = HttpHeadersProvider::new( \
      \"https://example.com/mcp\", &McpHttpHeadersHelper::new(command), \
      temp.path().to_path_buf(), ) .expect(\"headers provider\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 259; end_line = 259;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let temp = tempdir().expect(\"temporary helper directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 296; end_line = 302;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let client = with_http_headers_helper( inner, &url, \
      &McpHttpHeadersHelper::new(&command), temp.path().to_path_buf(), ) \
      .expect(\"headers helper client\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 359; end_line = 359;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp = tempdir().expect(\"temporary helper directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 405; end_line = 411;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let client = with_http_headers_helper( inner, &url, \
      &McpHttpHeadersHelper::new(&command), temp.path().to_path_buf(), ) \
      .expect(\"headers helper client\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 482; end_line = 482;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp = tempdir().expect(\"temporary helper directory\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 503; end_line = 509;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let client = with_http_headers_helper( inner, &url, \
      &McpHttpHeadersHelper::new(&command), temp.path().to_path_buf(), ) \
      .expect(\"headers helper client\");"; };
  { source = "rmcp-client/src/http_headers_tests.rs"; line = 563; end_line = 563;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp = tempfile::tempdir().expect(\"helper directory\");"; };
  { source = "rmcp-client/src/oauth.rs"; line = 601; end_line = 601;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_string(tokens).context(\"failed to serialize OAuth \
      tokens\")?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 616; end_line = 616;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_string(tokens).context(\"failed to serialize OAuth \
      tokens\")?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1392; end_line = 1393;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_string(&value).context(\"failed to serialize MCP \
      OAuth key payload\")?;"; };
  { source = "rmcp-client/src/oauth.rs"; line = 1961; end_line = 1962;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = super::expires_in_from_timestamp(expires_at) \
      .expect(\"expires_at should still be in the future\");"; };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 14; end_line = 15;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let authorization_endpoint = \
      Url::parse(&metadata.authorization_endpoint) .context(\"OAuth \
      authorization endpoint must be a valid URL\")?;"; };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 39; end_line = 40;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let token_endpoint = \
      Url::parse(&metadata.token_endpoint).context(\"OAuth token endpoint \
      must be a valid URL\")?;"; };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 219; end_line = 222;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = Error::new(error).context(format!( \"failed to \
      refresh OAuth tokens for server {}\", self.inner.server_name ));"; };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 328; end_line = 329;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_string(&retired).context(\"failed to serialize OAuth \
      tokens\")?;"; };
  { source = "rmcp-client/src/oauth/test_support.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let dir = tempdir().expect(\"create CODEX_HOME temp dir\");"; };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 93; end_line = 94;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let mut parsed = Url::parse(server_url).with_context(|| \
      format!(\"invalid MCP server URL `{server_url}`\"))?;"; };
  { source = "rmcp-client/src/oauth_callback.rs"; line = 108; end_line = 109;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let mut parsed = Url::parse(redirect_uri) .with_context(|| \
      format!(\"invalid redirect URI `{redirect_uri}`\"))?;"; };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 107; end_line = 107;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let mut callback = Url::parse(input.trim()).context(\"Invalid \
      OAuth callback URL\")?;"; };
  { source = "rmcp-client/src/oauth_callback_input.rs"; line = 108; end_line = 108;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut expected = Url::parse(redirect_uri).context(\"Invalid \
      OAuth redirect URI\")?;"; };
  { source = "rmcp-client/src/oauth_callback_tests.rs"; line = 11; end_line = 11;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let callback_id = \
      callback_id_from_server_url(server_url).expect(\"resolve callback \
      ID\");"; };
  { source = "rmcp-client/src/parent_socket_windows_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let parent = parent_pid().expect(\"test process has a \
      parent\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 566; end_line = 567;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut parsed = Url::parse(callback_url) .with_context(|| \
      format!(\"invalid MCP OAuth callback URL `{callback_url}`\"))?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 593; end_line = 594;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let parsed = Url::parse(redirect_uri) .with_context(|| \
      format!(\"invalid redirect URI `{redirect_uri}`\"))?;"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1746; end_line = 1747;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let path = \
      callback_path_from_redirect_uri(\"https://example.com/oauth/callback\
      \") .expect(\"redirect URI should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1753; end_line = 1754;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let callback_id = \
      callback_id_from_server_url(\"https://mcp.example.com/mcp?tenant=one\
      \") .expect(\"server URL should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1755; end_line = 1757;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let same_without_fragment = \
      callback_id_from_server_url(\"https://mcp.example.com/mcp?tenant=one\
      #unused\") .expect(\"server URL should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1758; end_line = 1759;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let different_path = \
      callback_id_from_server_url(\"https://mcp.example.com/sse?tenant=one\
      \") .expect(\"server URL should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1760; end_line = 1761;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let different_query = \
      callback_id_from_server_url(\"https://mcp.example.com/mcp?tenant=two\
      \") .expect(\"server URL should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1762; end_line = 1763;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let different_origin = \
      callback_id_from_server_url(\"https://mcp.example.com:8443/mcp\") \
      .expect(\"server URL should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1774; end_line = 1776;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let redirect_uri = \
      append_callback_id_to_redirect_uri(\"http://127.0.0.1:1234/callback\
      \", \"abc123\") .expect(\"redirect URI should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1788; end_line = 1792;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let redirect_uri = append_callback_id_to_redirect_uri( \
      \"https://callbacks.example.com/oauth/callback?provider=github\", \
      \"abc123\", ) .expect(\"redirect URI should parse\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1808; end_line = 1808;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server = tiny_http::Server::http((ip, 0)).expect(\"start \
      callback listener\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1810; end_line = 1810;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path = \
      callback_path_from_redirect_uri(callback).expect(\"callback path\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1818; end_line = 1818;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let server = \
      tiny_http::Server::http(\"127.0.0.1:0\").expect(\"start callback \
      listener\");"; };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1843; end_line = 1843;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let server = tiny_http::Server::http((ip, 0)).expect(\"start \
      callback listener\");"; };
  { source = "rmcp-client/src/utils.rs"; line = 225; end_line = 235;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let env = create_env_for_mcp_server( Some(HashMap::from([ \
      (OsString::from(\"TZ\"), expected.clone()), ( \
      OsString::from(\"openai_identity_token_file\"), \
      OsString::from(\"/run/identity-token\"), ), ])), &[], ) \
      .expect(\"local MCP env should build\");"; };
  { source = "rmcp-client/src/utils.rs"; line = 247; end_line = 248;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let env = create_env_for_mcp_server(  None, \
      &[custom_var.into()]) .expect(\"local MCP env should build\");"; };
  { source = "rmcp-client/src/utils.rs"; line = 352; end_line = 353;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let env = create_env_for_mcp_server(  None, \
      &[]).expect(\"local MCP env should build\");"; }
]
