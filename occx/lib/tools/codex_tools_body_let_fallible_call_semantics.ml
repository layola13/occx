(*
   Completeness deepening round 67 (2026-12-26, tools line): body-level
   fallible non-method call let bindings
   [let x = f(<args>)?;] / [let x = Path::f(<args>)?;] /
   [let x = <chain>.collect::<Result<..>>()?;] /
   [let x = value?;]
   (185 of 469 occurrences; see
   codex_body_let_fallible_call_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies remaining crates 185
   occurrences semantic 1:1 (apply-patch 21, code-mode 7, code-mode-host 22, code-mode-protocol 5, code-mode-runtime 17, exec-server-protocol 14, execpolicy 7, file-search 4, file-system 3, file-watcher 1, git-utils 34, shell-command 42, tools 8), each occurrence a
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

let bodied_occurrences = 185

let all_occurrences : fallible_call_let list = [
  { source = "apply-patch/src/file_update.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacements = compute_replacements(&original_lines, \
      &path_text, chunks)?;"; };
  { source = "apply-patch/src/invocation.rs"; line = 326; end_line = 326;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let parent = directory_uri(dir.join(\"..\")?)?;"; };
  { source = "apply-patch/src/invocation.rs"; line = 327; end_line = 327;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let physical_parent = directory_uri(physical.join(\"..\")?)?;"; };
  { source = "apply-patch/src/invocation.rs"; line = 345; end_line = 345;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let path = directory_uri(path)?;"; };
  { source = "apply-patch/src/invocation.rs"; line = 353; end_line = 353;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved = directory_uri(fs.canonicalize(&path, \
      sandbox).await.map_err(cd_error)?)?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 13; end_line = 13;
    pattern_kind = "ident"; call_kind = "macro-call";
    context = "block-head"; terminator = "semicolon";
    text = "let scenarios_marker = \
      find_resource!(\"tests/fixtures/scenarios/.gitattributes\")?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 20; end_line = 20;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let scenario = scenario?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_snapshot = snapshot_dir(&expected_dir)?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual_snapshot = snapshot_dir(tmp.path())?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 90; end_line = 90;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = entry?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = fs::metadata(&path)?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 105; end_line = 105;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let contents = fs::read(&path)?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = entry?;"; };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = fs::metadata(&path)?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_target_path = resolved_under(tmp.path(), \
      \"overlapping.txt\")?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_target_path = resolved_under(tmp.path(), \
      \"modify.txt\")?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 240; end_line = 240;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_path = resolved_under(tmp.path(), \"missing.txt\")?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 270; end_line = 270;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_path = resolved_under(tmp.path(), \"missing.txt\")?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 329; end_line = 329;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_dir = resolved_under(tmp.path(), \"dir\")?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 370; end_line = 370;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let contents = fs::read_to_string(&target_path)?;"; };
  { source = "apply-patch/tests/suite/tool.rs"; line = 381; end_line = 381;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_file = resolved_under(tmp.path(), \"missing.txt\")?;"; };
  { source = "code-mode-host/src/grpc/events.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let message = validate_event(event)?;"; };
  { source = "code-mode-host/src/grpc/events.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let message = validate_event(event)?;"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let limits = \
      conversions::session_limits(request.cell_execution_limits)?;"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 194; end_line = 194;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation_id = validation::uuid(&request.invocation_id, \
      \"tool invocation ID\")?;"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 231; end_line = 231;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = conversions::execute_request(request)?;"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 324; end_line = 327;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let max_output_tokens = conversions::observation_budget( \
      request.max_output_tokens, session.runtime.output_truncation(), \
      )?;"; };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 387; end_line = 390;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let max_output_tokens = conversions::observation_budget( \
      request.max_output_tokens, session.runtime.output_truncation(), \
      )?;"; };
  { source = "code-mode-host/src/grpc/session.rs"; line = 169; end_line = 169;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let session_id = validation::uuid(id, \"session ID\")?;"; };
  { source = "code-mode-host/src/grpc/session.rs"; line = 179; end_line = 179;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let session_id = validation::uuid(id, \"session ID\")?;"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1100; end_line = 1100;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = fast_response?;"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1488; end_line = 1488;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let callback_response = callback_response?;"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1505; end_line = 1505;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let concurrent_response = concurrent_response?;"; };
  { source = "code-mode-host/tests/support/host.rs"; line = 19; end_line = 19;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let host_program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 15; end_line = 15;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 117; end_line = 117;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 153; end_line = 153;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 222; end_line = 222;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 281; end_line = 281;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 364; end_line = 364;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 481; end_line = 481;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-host/tests/ui_sandbox.rs"; line = 3; end_line = 3;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\")?;"; };
  { source = "code-mode-protocol/build.rs"; line = 9; end_line = 9;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let proto_files = \
      glob::glob(\"src/grpc/*.proto\")?.collect::<Result<Vec<_>, \
      _>>()?;"; };
  { source = "code-mode-protocol/src/description.rs"; line = 685; end_line = 685;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let output_schema = output_schema?;"; };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 677; end_line = 677;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pointer = percent_decode_uri_fragment(fragment)?;"; };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 691; end_line = 691;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let high = decode_hex_digit(*bytes.get(index + 1)?)?;"; };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 692; end_line = 692;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let low = decode_hex_digit(*bytes.get(index + 2)?)?;"; };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 68; end_line = 74;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (runtime_tx, runtime_control_tx, runtime_terminate_handle) = \
      spawn_runtime( stored_values, request, event_tx, \
      PendingRuntimeMode::PauseUntilResumed, \
      task_failure_handler.clone(), )?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 32; end_line = 32;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let clear_timeout = helper_function(scope, \"clearTimeout\", \
      clear_timeout_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let set_timeout = helper_function(scope, \"setTimeout\", \
      set_timeout_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 34; end_line = 34;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text = helper_function(scope, \"text\", text_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content_block = helper_function(scope, \"content\", \
      content_block_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image = helper_function(scope, \"image\", image_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let audio = helper_function(scope, \"audio\", audio_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 38; end_line = 38;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let generated_image = helper_function(scope, \"generatedImage\", \
      generated_image_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let store = helper_function(scope, \"store\", store_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let load = helper_function(scope, \"load\", load_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let notify = helper_function(scope, \"notify\", \
      notify_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let yield_control = helper_function(scope, \"yield_control\", \
      yield_control_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exit = helper_function(scope, \"exit\", exit_callback)?;"; };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let function = tool_function(scope, tool_index)?;"; };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 16; end_line = 16;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let origin = script_origin(&mut tc, \"exec_main.mjs\")?;"; };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 73; end_line = 73;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut explicit_detail = parse_image_detail_value(scope, \
      detail_override)?;"; };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 147; end_line = 147;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let detail = parse_image_detail_value(scope, object.get(scope, \
      detail_key.into()))?;"; };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 133; end_line = 137;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content_items = outcome .content_items .into_iter() \
      .map(content_item) .collect::<Result<Vec<_>, _>>()?;"; };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 172; end_line = 172;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = runtime_response(response)?;"; };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 104; end_line = 104;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = conversion::execute_request(&self.id, \
      execution_id.clone(), request)?;"; };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 378; end_line = 378;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = conversion::wait_outcome(response?)?;"; };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 425; end_line = 425;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = conversion::wait_outcome(response)?;"; };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell_id = generation::remote_cell_id(binding.generation, \
      &request.cell_id)?;"; };
  { source = "code-mode/src/grpc_session/state.rs"; line = 149; end_line = 163;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled_tools = request .enabled_tools .iter() \
      .map(|definition| { let name = definition .tool_name .as_ref() \
      .ok_or_else(|| \"code-mode enabled tool omitted its tool \
      name\".to_string())?; Ok(( ToolName::new(name.namespace.clone(), \
      name.name.clone()) .with_default_namespace(), definition.kind, \
      )) }) .collect::<Result<HashMap<_, _>, String>>()?;"; };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 14; end_line = 14;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wire = serde_json::to_value(&request)?;"; };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 24; end_line = 24;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wire = serde_json::to_value(&refreshed)?;"; };
  { source = "exec-server-protocol/src/capabilities_tests.rs"; line = 79; end_line = 79;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut wire = serde_json::to_value(&response)?;"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1369; end_line = 1369;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = String::deserialize(deserializer)?;"; };
  { source = "exec-server-protocol/src/rpc.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = object.next_value::<String>()?;"; };
  { source = "exec-server-protocol/src/rpc.rs"; line = 201; end_line = 201;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = object.next_value::<String>()?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = serde_json::to_string(&expected)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = serde_json::from_str::<JSONRPCMessage>(&encoded)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = serde_json::from_str::<Value>(encoded)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 56; end_line = 56;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let message = serde_json::from_str::<JSONRPCMessage>(encoded)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = serde_json::to_value(message)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = serde_json::from_str::<JSONRPCMessage>(&encoded)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let encoded = serde_json::to_string(&expected)?;"; };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let actual = serde_json::from_str::<JSONRPCMessage>(&encoded)?;"; };
  { source = "execpolicy/src/execpolicycheck.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let policy = load_policies(&self.rules)?;"; };
  { source = "execpolicy/src/execpolicycheck.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let json = format_matches_json(&matched_rules, self.pretty)?;"; };
  { source = "execpolicy/src/parser.rs"; line = 356; end_line = 356;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pattern_tokens = parse_pattern(pattern)?;"; };
  { source = "execpolicy/src/parser.rs"; line = 405; end_line = 405;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let protocol = NetworkRuleProtocol::parse(protocol)?;"; };
  { source = "execpolicy/src/parser.rs"; line = 406; end_line = 406;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision = parse_network_rule_decision(decision)?;"; };
  { source = "execpolicy/src/parser.rs"; line = 440; end_line = 440;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = parse_literal_absolute_path(raw)?;"; };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 37; end_line = 37;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut marker = tempfile::NamedTempFile::new_in(codex_home)?;"; };
  { source = "file-search/src/lib.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let override_matcher = \
      build_override_matcher(primary_search_directory, &exclude)?;"; };
  { source = "file-search/src/lib.rs"; line = 283; end_line = 297;
    pattern_kind = "struct"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let FileSearchResults { total_match_count, matches, } = run( \
      &pattern_text, vec![search_directory.to_path_buf()], \
      FileSearchOptions { limit, exclude, threads, index_unit: \
      compute_indices.then_some(IndexUnit::Scalar), respect_gitignore: \
      true, }, None, )?;"; };
  { source = "file-search/src/lib.rs"; line = 320; end_line = 320;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = create_session(roots, options, reporter.clone(), \
      cancel_flag)?;"; };
  { source = "file-search/src/lib.rs"; line = 417; end_line = 417;
    pattern_kind = "tuple"; call_kind = "place";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (root_idx, rel_path) = best_match?;"; };
  { source = "file-system/src/find_up.rs"; line = 105; end_line = 105;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let marker_path = marker_path?;"; };
  { source = "file-system/src/local_logs.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let directory = std::fs::File::open(&path)?;"; };
  { source = "file-system/src/local_logs.rs"; line = 62; end_line = 62;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current = std::fs::metadata(&path)?;"; };
  { source = "file-watcher/src/lib.rs"; line = 415; end_line = 417;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = notify::recommended_watcher(move |res| { let _ = \
      raw_tx_clone.send(res); })?;"; };
  { source = "git-utils/src/apply.rs"; line = 43; end_line = 43;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let git_root = resolve_git_root(&req.cwd)?;"; };
  { source = "git-utils/src/apply.rs"; line = 46; end_line = 46;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (tmpdir, patch_path) = write_temp_patch(&req.diff)?;"; };
  { source = "git-utils/src/apply.rs"; line = 84; end_line = 84;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (c_code, c_out, c_err) = run_git(&git_root, &cfg_parts, \
      &check_args)?;"; };
  { source = "git-utils/src/apply.rs"; line = 105; end_line = 105;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (code, stdout, stderr) = run_git(&git_root, &cfg_parts, \
      &args)?;"; };
  { source = "git-utils/src/apply.rs"; line = 218; end_line = 218;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first = read_diff_git_token(&mut chars)?;"; };
  { source = "git-utils/src/apply.rs"; line = 219; end_line = 219;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second = read_diff_git_token(&mut chars)?;"; };
  { source = "git-utils/src/baseline.rs"; line = 129; end_line = 129;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = fs::canonicalize(root)?;"; };
  { source = "git-utils/src/baseline.rs"; line = 240; end_line = 240;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut head_entries = head_file_entries(&repo)?;"; };
  { source = "git-utils/src/baseline.rs"; line = 252; end_line = 253;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unified_diff = render_unified_diff(&repo, root, \
      &head_entries, &current_entries, &changes)?;"; };
  { source = "git-utils/src/baseline.rs"; line = 276; end_line = 276;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = entry?;"; };
  { source = "git-utils/src/baseline.rs"; line = 285; end_line = 285;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let oid = write_tree(repo, &path)?;"; };
  { source = "git-utils/src/baseline.rs"; line = 348; end_line = 348;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = entry?;"; };
  { source = "git-utils/src/baseline.rs"; line = 377; end_line = 377;
    pattern_kind = "ident"; call_kind = "place";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = entry?;"; };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 80; end_line = 80;
    pattern_kind = "tuple"; call_kind = "macro-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ((), (), diff) = tokio::try_join!(reset, ensure, diff)?;"; };
  { source = "git-utils/src/branch.rs"; line = 20; end_line = 20;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let repo_root = resolve_repository_root(repo_path)?;"; };
  { source = "git-utils/src/branch.rs"; line = 37; end_line = 45;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let merge_base = run_git_for_stdout( repo_root.as_path(), vec![ \
      OsString::from(\"merge-base\"), OsString::from(head), \
      OsString::from(preferred_ref), ], None, )?;"; };
  { source = "git-utils/src/branch.rs"; line = 190; end_line = 190;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let merge_base = merge_base_with_head(repo, \"main\")?;"; };
  { source = "git-utils/src/branch.rs"; line = 235; end_line = 235;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let merge_base = merge_base_with_head(&repo, \"main\")?;"; };
  { source = "git-utils/src/branch.rs"; line = 251; end_line = 251;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let merge_base = merge_base_with_head(repo, \
      \"missing-branch\")?;"; };
  { source = "git-utils/src/git_process.rs"; line = 91; end_line = 91;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (child, process_tree) = spawn_git_command(command)?;"; };
  { source = "git-utils/src/operations.rs"; line = 77; end_line = 84;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let root = run_git_for_stdout( path, vec![ \
      OsString::from(\"rev-parse\"), \
      OsString::from(\"--show-toplevel\"), ], None, )?;"; };
  { source = "git-utils/src/operations.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let run = run_git(dir, args, env)?;"; };
  { source = "git-utils/src/platform.rs"; line = 27; end_line = 27;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata = std::fs::symlink_metadata(source)?;"; };
  { source = "git-utils/src/trust.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let worktree_gitdir_bytes = worktree_gitdir_bytes?;"; };
  { source = "git-utils/src/trust.rs"; line = 207; end_line = 207;
    pattern_kind = "ident"; call_kind = "place";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let commondir_bytes = commondir_bytes?;"; };
  { source = "git-utils/src/worktree.rs"; line = 35; end_line = 35;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let canonical_cwd = canonicalize_native(cwd)?;"; };
  { source = "git-utils/src/worktree.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let checkout_root = \
      canonicalize_native(get_git_repo_root(&canonical_cwd)?)?;"; };
  { source = "git-utils/src/worktree.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let git_dir = read_git_path(&git_entry, &checkout_root, \
      \"gitdir:\")?;"; };
  { source = "git-utils/src/worktree.rs"; line = 58; end_line = 58;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let common_dir = read_git_path(&git_dir.join(\"commondir\"), \
      &git_dir, \"\")?;"; };
  { source = "git-utils/src/worktree.rs"; line = 62; end_line = 62;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let registered_root = \
      canonicalize_native(common_dir.join(\"worktrees\"))?;"; };
  { source = "git-utils/src/worktree.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let backlink = read_git_path(&git_dir.join(\"gitdir\"), \
      &git_dir, \"\")?;"; };
  { source = "git-utils/src/worktree.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let identity = repository_identity(cwd)?;"; };
  { source = "git-utils/src/worktree.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current_cwd = canonicalize_native(cwd)?;"; };
  { source = "git-utils/src/worktree.rs"; line = 108; end_line = 108;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let worktrees = canonicalize_native(worktrees)?;"; };
  { source = "shell-command/src/bash.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let words = parse_plain_command_from_node(node, src)?;"; };
  { source = "shell-command/src/bash.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let tree = try_parse_shell(script)?;"; };
  { source = "shell-command/src/bash.rs"; line = 122; end_line = 122;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, script) = extract_bash_command(command)?;"; };
  { source = "shell-command/src/bash.rs"; line = 134; end_line = 134;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, script) = extract_bash_command(command)?;"; };
  { source = "shell-command/src/bash.rs"; line = 135; end_line = 135;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tree = try_parse_shell(script)?;"; };
  { source = "shell-command/src/bash.rs"; line = 178; end_line = 178;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_double_quoted_string(child, src)?;"; };
  { source = "shell-command/src/bash.rs"; line = 182; end_line = 182;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_raw_string(child, src)?;"; };
  { source = "shell-command/src/bash.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_double_quoted_string(part, src)?;"; };
  { source = "shell-command/src/bash.rs"; line = 200; end_line = 200;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let parsed = parse_raw_string(part, src)?;"; };
  { source = "shell-command/src/bash.rs"; line = 227; end_line = 227;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let command_name = \
      parse_literal_shell_word(child.named_child(0)?, src)?;"; };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 158; end_line = 158;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request_json = serialize_request(&request)?;"; };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let response = deserialize_response(&response_line)?;"; };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 323; end_line = 323;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (word, next) = parse_single_quoted(&chars, index)?;"; };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 326; end_line = 326;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (word, next) = parse_double_quoted(&chars, index)?;"; };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 329; end_line = 329;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (word, next) = parse_bare_word(&chars, index)?;"; };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tokens = shlex_split(script)?;"; };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 467; end_line = 467;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tokens = shlex_split(script)?;"; };
  { source = "shell-command/src/parse_command.rs"; line = 2013; end_line = 2013;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, script) = extract_bash_command(original)?;"; };
  { source = "shell-command/src/powershell.rs"; line = 80; end_line = 80;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, script) = extract_powershell_command(command)?;"; };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 325; end_line = 325;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = take_record(&mut remaining)?;"; };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 338; end_line = 338;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = take_record(&mut remaining)?;"; };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 113; end_line = 113;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = real_credential_value(credential_key)?;"; };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 227; end_line = 228;
    pattern_kind = "tuple"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (assignment, value) = \
      credential_alias_assignment(allowed.get(key)?, \
      &credential_keys)?;"; };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 323; end_line = 323;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = render::render(captured.state, captured.aliases, \
      &exports)?;"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 38; end_line = 39;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut words = literal_words_with_quoting(script, shell_type, \
      Parsing::Snapshot, &mut checked_aliases)?;"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let tree = try_parse_shell(script)?;"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 315; end_line = 315;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decoded = shlex::split(&format!(\"\\\"{text}\\\"\"))?;"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 418; end_line = 418;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decoded = shlex::split(&format!(\"\\\"{content}\\\"\"))?;"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 465; end_line = 465;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let bytes = literal_word_bytes(node, script, shell_type, \
      quoting)?;"; };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 542; end_line = 542;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let bytes = decode_ansi_c_bytes(raw, shell_type, quoting)?;"; };
  { source = "shell-command/src/shell_snapshot_render.rs"; line = 100; end_line = 103;
    pattern_kind = "ident"; call_kind = "turbofish-call";
    context = "block-head"; terminator = "semicolon";
    text = "let elements = elements .iter() .map(Value::render) \
      .collect::<Option<Vec<_>>>()?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 176; end_line = 176;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = captured_script(ShellType::Bash, \
      &String::from_utf8(output.stdout)?)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = captured_script(ShellType::Bash, \
      &String::from_utf8(output.stdout)?)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 244; end_line = 244;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let native = run(\"/usr/bin/env -0\")?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = run(&script)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 693; end_line = 693;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let separator = shlex::try_quote(separator)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1262; end_line = 1262;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initializer = shlex::try_quote(&initializer)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1457; end_line = 1457;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = captured_script(ShellType::Zsh, \
      &String::from_utf8(output.stdout)?)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2191; end_line = 2191;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let snapshot = captured_script(ShellType::Zsh, \
      &String::from_utf8(snapshot.stdout)?)?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2226; end_line = 2229;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let readonly_snapshot = captured_script( ShellType::Zsh, \
      &String::from_utf8(readonly_snapshot.stdout)?, )?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2271; end_line = 2271;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let capture = CapturedSnapshot::parse(shell_type, \
      framed.as_bytes())?;"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2272; end_line = 2272;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prepared = prepare_snapshot_credentials(&capture, \
      environment, virtualize_text)?;"; };
  { source = "tools/src/code_mode.rs"; line = 124; end_line = 124;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let definition = code_mode_tool_definition_for_spec(spec, \
      CodeModeSchemaOptions::default())?;"; };
  { source = "tools/src/json_schema.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = compact_large_tool_schema(&mut value, \
      DEFAULT_COMPACT_TOOL_SCHEMA_BYTES)?;"; };
  { source = "tools/src/json_schema.rs"; line = 85; end_line = 85;
    pattern_kind = "mut-ident"; call_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut schema = compact_large_tool_schema(&mut value, budget)?;"; };
  { source = "tools/src/json_schema/compaction.rs"; line = 29; end_line = 29;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = JsonSchema::deserialize(&*value)?;"; };
  { source = "tools/src/mcp_tool.rs"; line = 56; end_line = 57;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let input_schema = \
      parse_external_tool_input_schema(&serialized_input_schema, \
      schema_max_bytes)?;"; };
  { source = "tools/src/tool_search.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; call_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let output = normalize_search_spec(spec)?;"; };
  { source = "tools/src/tool_spec.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let json = serde_json::to_value(tool)?;"; };
  { source = "tools/src/tool_spec.rs"; line = 127; end_line = 133;
    pattern_kind = "mut-ident"; call_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut namespace = \
      serde_json::to_value(ToolSpec::Namespace(ResponsesApiNamespace { \
      name: DEFAULT_FUNCTION_NAMESPACE.to_string(), description: \
      description .cloned() .unwrap_or_else(|| \
      default_namespace_description(DEFAULT_FUNCTION_NAMESPACE)), \
      tools: Vec::new(), }))?;"; };
]
