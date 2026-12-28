(*
   Completeness deepening round 52 (2026-12-25, tools line):
   body-level remaining literal-value let bindings
   [let <pat> = <literal>;] (476 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_literal_value_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies codex-mcp 33 occurrences (test-file 21)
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

let bodied_occurrences = 33

let all_occurrences : literal_value_let list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; literal_kind = "bool";
    context = "after-attribute"; terminator = "semicolon";
    text = "let has_windows_path_prefix = false;" };
  { source = "codex-mcp/src/auth_tests.rs"; line = 94; end_line = 110;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = ( Arc::new(std::sync::OnceLock::from(Arc::new( Runtime\
      AuthManager::new( Arc::clone(&credentials), AgentHostAuthorization::\
      InstallationId { installation_id: uuid::Uuid::nil(), }, RuntimeRegis\
      trationMetadata { harness: Some(\"codex\".into()), harness_version: \
      None, role: RuntimeRole::Orchestrator, }, format!(\"{}/agent/registe\
      r\", server.uri()).parse()?, ), ))), mode, );" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 899; end_line = 899;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let name = \"host-auth\";" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 198; end_line = 198;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guidance = \"This parameter expects an absolute local file path.\
       If you want to upload a file, provide the absolute path to that fil\
      e here.\";" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 68; end_line = 68;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fast_name = \"fast-server\";" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let slow_name = \"team/slow.server:v1\";" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 332; end_line = 332;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut available_server_count = 0;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 333; end_line = 333;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut unavailable_server_count = 0;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 603; end_line = 603;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cacheable = true;" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 644; end_line = 644;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cacheable = true;" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 749; end_line = 749;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let name = \"node_repl\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2097; end_line = 2097;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace = \"mcp__codex_apps\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2121; end_line = 2121;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"my_server\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3341; end_line = 3341;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = (\"rmcp\", \"rmcp\", \"echo\", \"echo\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4397; end_line = 4397;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = (\"rmcp\", \"mcp__rmcp\", \"echo\", \"echo\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5236; end_line = 5236;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"docs\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5437; end_line = 5489;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cases = [ (\"missing\", None, None, None, false), (\"empty\", So\
      me((\"Authorization\", \"\")), None, None, false), ( \"whitespace\",\
       Some((\"Authorization\", \" \\t \")), None, None, false, ), ( \"inv\
      alid newline\", Some((\"Authorization\", \"Bearer executor\\r\\nsecr\
      et\")), None, None, false, ), ( \"invalid NUL\", Some((\"Authorizati\
      on\", \"Bearer executor\\0secret\")), None, None, false, ), ( \"inva\
      lid DEL\", Some((\"Authorization\", \"Bearer executor\\u{007f}secret\
      \")), None, None, false, ), ( \"environment header\", Some((\"Author\
      ization\", \"Bearer executor-secret\")), None, Some((\"aUtHoRiZaTiOn\
      \", \"CODEX_TEST_HOSTED_SECRET\")), false, ), ( \"environment bearer\
      \", Some((\"Authorization\", \"Bearer executor-secret\")), Some(\"CO\
      DEX_TEST_HOSTED_SECRET\"), None, false, ), ( \"mixed-case static hea\
      der\", Some((\"aUtHoRiZaTiOn\", \"Bearer executor-secret\")), None, \
      None, true, ), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5845; end_line = 5845;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"github\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5888; end_line = 5888;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"example\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5934; end_line = 5934;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"example\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6021; end_line = 6021;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"custom\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6083; end_line = 6083;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let server_name = \"slow\";" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6420; end_line = 6423;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let clients = [ ClientToolCatalog::new(Vec::new(), None, context.sub\
      scribe()), ClientToolCatalog::new(Vec::new(), None, context.subscrib\
      e()), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7706; end_line = 7706;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let access_token = \"header.e30.same\";" };
  { source = "codex-mcp/src/elicitation.rs"; line = 317; end_line = 317;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "block-head"; terminator = "semicolon";
    text = "let key = (server_name, id);" };
  { source = "codex-mcp/src/elicitation.rs"; line = 363; end_line = 366;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_key = ( server_name.clone(), RequestId::String(public_re\
      quest_id.clone().into()), );" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 214; end_line = 217;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = ( published.server_name.clone(), RequestId::String(id.clon\
      e().into()), );" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 308; end_line = 311;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = ( \"server\".to_string(), RequestId::String(\"published-to\
      ken\".into()), );" };
  { source = "codex-mcp/src/pagination.rs"; line = 41; end_line = 41;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut page_count = 0;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1070; end_line = 1070;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut shown = 0;" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1770; end_line = 1770;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let url = \"http://127.0.0.1:0/mcp\";" };
  { source = "codex-mcp/src/tools.rs"; line = 380; end_line = 380;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut attempt = 0_u32;" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 338; end_line = 380;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ ( 200, json!({ \"programs\": [ { \"program\": \"future\
      \", \"state\": \"pending\", \"grants\": [{ \"level\": \"premium\", \
      \"source\": \"subscription\" }] }, { \"program\": \"cyber\", \"state\
      \": \"active\", \"grants\": [{ \"level\": \"tac1\", \"source\": \"in\
      dividual\" }] } ] }), expected_metadata(\"granted\", json!([{ \"leve\
      l\": \"tac1\", \"source\": \"user\" }])), ), ( 200, cyber_response(\
      \"inactive\", json!([])), expected_metadata(\"not_granted\", json!([\
      ])), ), ( 200, cyber_response(\"unavailable\", json!([])), expected_\
      metadata(\"unknown\", json!([])), ), ( 200, json!({ \"programs\": [{\
       \"program\": \"other\", \"state\": \"active\", \"grants\": [] }] })\
      , expected_metadata(\"unknown\", json!([])), ), ( 200, cyber_respons\
      e( \"active\", json!([{ \"level\": \"admin\", \"source\": \"individu\
      al\" }]), ), expected_metadata(\"unknown\", json!([])), ), ( 200, cy\
      ber_response(\"active\", json!([])), expected_metadata(\"unknown\", \
      json!([])), ), ( 403, json!({ \"error\": \"forbidden\" }), expected_\
      metadata(\"unknown\", json!([])), ), ];" };
]
