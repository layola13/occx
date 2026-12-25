(*
   Completeness deepening round 67 (2026-12-26, tools line): body-level
   fallible non-method call let bindings
   [let x = f(<args>)?;] / [let x = Path::f(<args>)?;] /
   [let x = <chain>.collect::<Result<..>>()?;] /
   [let x = value?;]
   (21 of 469 occurrences; see
   codex_body_let_fallible_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies codex-mcp 21
   occurrences semantic 1:1 (codex-mcp 21), each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct]), call_kind ([plain-call] /
   [path-call] / [turbofish-call] / [macro-call] / [place] /
   [block]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml [let x = f ()] binds a
   synchronously produced value and raises or returns a result
   explicitly; there is no [?] propagation operator that exits
   the enclosing function before the name binds; registered
   only, no replacement.
*)


open Codex_body_let_fallible_call_semantics

let bodied_occurrences = 21

let all_occurrences : fallible_call_let list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 201; end_line = 201;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let root_path = absolute_plugin_path(plugin_root)?;"; };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 202; end_line = 202;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let data_root_path = absolute_plugin_path(plugin_data_root)?;"; };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 420; end_line = 420;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = resolve_existing_path_prefix(&path)?;"; };
  { source = "codex-mcp/src/auth_elicitation.rs"; line = 72; end_line = 72;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_failure = connector_auth_failure_metadata(result, \
      connector_id)?;"; };
  { source = "codex-mcp/src/auth_elicitation.rs"; line = 149; end_line = 150;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let auth_failure = \
      connector_auth_failure_from_tool_result(result, connector_id, \
      connector_name, install_url)?;"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 509; end_line = 509;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executable = codex_utils_cargo_bin::cargo_bin(\"codex\")?;"; };
  { source = "codex-mcp/src/binding_tests.rs"; line = 579; end_line = 579;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_state = serde_json::to_value(&state)?;"; };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 237; end_line = 237;
    pattern_kind = "tuple"; call_kind = "place";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (tools, meta) = tools?;"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5506; end_line = 5506;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let server_config = \
      serde_json::from_value::<McpServerConfig>(server_json)?;"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6519; end_line = 6519;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_tools = serde_json::to_value(old_binding.tools())?;"; };
  { source = "codex-mcp/src/ema_auth.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = auth?;"; };
  { source = "codex-mcp/src/plugin_config.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let declarations = parse_plugin_mcp_declarations(contents)?;"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 291; end_line = 295;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resources = result .resources .into_iter() \
      .map(resource_from_rmcp) .collect::<Result<Vec<_>>>()?;"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 335; end_line = 339;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resources = result .resources .into_iter() \
      .map(resource_from_rmcp) .collect::<Result<Vec<_>>>()?;"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 353; end_line = 357;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = result .contents .into_iter() \
      .map(resource_content_from_rmcp) .collect::<Result<Vec<_>>>()?;"; };
  { source = "codex-mcp/src/resource_origin.rs"; line = 378; end_line = 378;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut mismatch = call(\"mismatch\", \"work\")?;"; };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 141; end_line = 141;
    pattern_kind = "tuple"; call_kind = "macro-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first_result, second_result) = tokio::try_join!(first.task, \
      second.task)?;"; };
  { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 84; end_line = 84;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut meta = meta_for_session(caps)?;"; };
  { source = "codex-mcp/src/runtime.rs"; line = 191; end_line = 191;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let auth = auth?;"; };
  { source = "codex-mcp/src/sandbox_metadata.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let state = serde_json::to_value(state)?;"; };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 382; end_line = 382;
    pattern_kind = "tuple"; call_kind = "place";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (connection_identity, protocol_mode, agent_plugin) = \
      connection_identity?;"; };
]
