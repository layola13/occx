(*
   Completeness deepening round 56 (2026-12-25, tools line):
   body-level remaining value-combinator let bindings
   [let <pat> = <expr>.map(f);] / [.and_then(f);] /
   [.unwrap_or(v);] / [.unwrap_or_else(f);] /
   [.unwrap_or_default();] (486 occurrences over 17 of the
   18 owning crates; see
   codex_body_let_value_combinator_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies
   tools 144 occurrences (test-file 10; shell-command 31, code-mode-runtime 22, code-mode-protocol 16, git-utils 15, ext/goal 11, file-watcher 11, code-mode-host 10, code-mode 9, tools 7, apply-patch 4, file-search 4, execpolicy 3, exec-server-protocol 1)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] / [mut-ident] /
   [tuple] / [slice]), tail_kind ([map] / [and_then] /
   [unwrap_or] / [unwrap_or_else] / [unwrap_or_default]),
   context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order. ococ overlap: OCaml
   [Option.map] / [Option.bind] / [Option.value] supply
   the same values but there is no method-tail
   combinator grammar, eager [unwrap_or] argument or
   [Default] trait surface; registered only, no
   replacement.
*)

open Codex_body_let_value_combinator_semantics

let bodied_occurrences = 144

let all_occurrences : value_combinator_let list = [
  { source = "apply-patch/src/invocation.rs"; line = 63; end_line = 66;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stem = basename .rsplit_once('.') .and_then(|(stem, _extension)| \
     (!stem.is_empty()).then_some(stem)) .unwrap_or(basename);" };
  { source = "apply-patch/src/parser.rs"; line = 200; end_line = 200;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environment_id = parser.environment_id().map(str::to_owned);" };
  { source = "apply-patch/src/parser.rs"; line = 255; end_line = 255;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let first_line = first_line.map(|line| line.trim());" };
  { source = "apply-patch/src/parser.rs"; line = 256; end_line = 256;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let last_line = last_line.map(|line| line.trim());" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let limits = limits.unwrap_or_default();" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 181; end_line = 181;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let nanos = u64::try_from(buffered.as_nanos()).unwrap_or(u64::MAX);" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 167; end_line = 170;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let buffered = response .metadata() \
     .get(proto::RESULT_BUFFERED_FOR_NS_METADATA) .map(|value| \
     value.to_str().unwrap());" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 514; end_line = 515;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let callback_traceparent = \
     codex_otel::span_w3c_trace_context(&execute_span).and_then(|trace| \
     trace.traceparent);" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 62; end_line = 62;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = \
     session.state.lock().unwrap_or_else(PoisonError::into_inner);" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 30; end_line = 30;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = \
     session.state.lock().unwrap_or_else(PoisonError::into_inner);" };
  { source = "code-mode-host/src/main.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let otel_layer = \
     otel.as_ref().and_then(OtelProvider::tracing_layer);" };
  { source = "code-mode-host/tests/capacity.rs"; line = 108; end_line = 111;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = session .execute(request, delegate.clone(), None) \
     .await .unwrap_or_else(|error| panic!(\"admit cell {index}: \
     {error}\"));" };
  { source = "code-mode-host/tests/grpc.rs"; line = 291; end_line = 304;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = [ reduced.to_string(), reduced.to_string(), \
     raw.to_string(), raw.to_string(), raw.to_string(), raw.to_string(), \
     fallback.to_string(), edited.to_string(), raw.to_string(), \
     raw.to_string(), \"1\".to_string(), ] .map(|text| \
     FunctionCallOutputContentItem::InputText { text });" };
  { source = "code-mode-host/tests/support/recording_delegate.rs"; line = 30; end_line = 35;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let result = invocation .input .as_ref() .and_then(|input| \
     self.results_by_input.get(input)) .cloned() .unwrap_or_else(|| \
     CodeModeToolResult::from(json!({ \"value\": \"output\" })));" };
  { source = "code-mode-protocol/src/description.rs"; line = 221; end_line = 221;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_line = lines.next().unwrap_or_default();" };
  { source = "code-mode-protocol/src/description.rs"; line = 222; end_line = 222;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rest = lines.next().unwrap_or_default();" };
  { source = "code-mode-protocol/src/description.rs"; line = 338; end_line = 340;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let description_override = messages .and_then(|messages| \
     messages.exec.as_ref()) .and_then(|exec| \
     exec.description.as_deref());" };
  { source = "code-mode-protocol/src/description.rs"; line = 390; end_line = 392;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let guidance = messages .and_then(|messages| \
     messages.deferred_nested_tools_guidance.as_deref()) \
     .unwrap_or(&default_guidance);" };
  { source = "code-mode-protocol/src/description.rs"; line = 400; end_line = 402;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let preamble = messages .and_then(|messages| \
     messages.mcp_typescript_preamble.as_deref()) \
     .unwrap_or(MCP_TYPESCRIPT_PREAMBLE);" };
  { source = "code-mode-protocol/src/description.rs"; line = 418; end_line = 422;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespace_description = tool .tool_name .namespace .as_ref() \
     .and_then(|namespace| namespace_descriptions.get(namespace));" };
  { source = "code-mode-protocol/src/description.rs"; line = 423; end_line = 424;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let next_namespace = namespace_description \
     .map(|namespace_description| namespace_description.name.as_str());" };
  { source = "code-mode-protocol/src/description.rs"; line = 686; end_line = 688;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = output_schema .get(\"properties\") \
     .and_then(JsonValue::as_object)?;" };
  { source = "code-mode-protocol/src/description.rs"; line = 689; end_line = 689;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let content_schema = \
     properties.get(\"content\").and_then(JsonValue::as_object)?;" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 320; end_line = 324;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let active_expansions = self .active_local_ref_expansions \
     .get(&pointer) .copied() .unwrap_or_default();" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let minimum = map.get(\"minimum\").and_then(JsonValue::as_number);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let maximum = map.get(\"maximum\").and_then(JsonValue::as_number);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 488; end_line = 497;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let required = map .get(\"required\") .and_then(JsonValue::as_array) \
     .map(|items| { items .iter() .filter_map(JsonValue::as_str) \
     .collect::<Vec<_>>() }) .unwrap_or_default();" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 499; end_line = 502;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = map .get(\"properties\") \
     .and_then(JsonValue::as_object) .unwrap_or(&empty_properties);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 511; end_line = 514;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let additional_property = map .get(\"additionalProperties\") \
     .filter(|schema| schema.is_object()) \
     .unwrap_or(&JsonValue::Bool(true));" };
  { source = "code-mode-protocol/src/shared_catalog.rs"; line = 47; end_line = 47;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut index = \
     index.lock().unwrap_or_else(PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 481; end_line = 481;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let error_text = error_text.map(|error_text| \
     output.collect_error(error_text));" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 170; end_line = 173;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut phase = self .phase .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 207; end_line = 210;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut phase = self .phase .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 228; end_line = 231;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut phase = self .phase .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 268; end_line = 271;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut phase = self .phase .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 315; end_line = 318;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut phase = self .phase .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let max_tokens = \
     max_output_tokens.unwrap_or(DEFAULT_MAX_OUTPUT_TOKENS_PER_EXEC_CALL);" };
  { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 148; end_line = 149;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = v8::Script::compile(&tc, program, \
     None).and_then(|script| script.run(&tc));" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 318; end_line = 320;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stored_value_writes = state .map(|state| \
     state.stored_value_writes.clone()) .unwrap_or_default();" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 174; end_line = 176;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let error = v8::String::new(scope, \"failed to instantiate module\") \
     .map(Into::into) .unwrap_or_else(|| v8::undefined(scope).into());" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 185; end_line = 187;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let error = v8::String::new(scope, \"failed to evaluate module\") \
     .map(Into::into) .unwrap_or_else(|| v8::undefined(scope).into());" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 196; end_line = 198;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let error = v8::String::new(scope, \"unsupported import in exec\") \
     .map(Into::into) .unwrap_or_else(|| v8::undefined(scope).into());" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 26; end_line = 30;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delay_ms = args .get(1) .number_value(scope) \
     .map(normalize_delay_ms) .unwrap_or(0);" };
  { source = "code-mode-runtime/src/service.rs"; line = 182; end_line = 182;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let yield_time_ms = \
     request.yield_time_ms.unwrap_or(DEFAULT_EXEC_YIELD_TIME_MS);" };
  { source = "code-mode-runtime/src/service.rs"; line = 199; end_line = 210;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let response = started .initial_event() .await .map_err(|error| \
     error.to_string()) .and_then(|event| { runtime_response( \
     &response_cell_id, event, output_truncation, max_output_tokens, ) \
     });" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 118; end_line = 119;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let urls = [metadata_short, truncated, bounded, bad_byte_rate, \
     valid] .map(|wav| format!(\"data:audio/wav;base64,{}\", \
     BASE64_STANDARD.encode(wav)));" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 720; end_line = 734;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = tokio::time::timeout( Duration::from_secs(5), \
     execute( &service, ExecuteRequest { source: format!( \
     r#\"store(\"phase\", \"before\"); text(\"before\"); {source} \
     store(\"phase\", \"after\"); text(\"after\");\"# ), yield_time_ms: \
     Some(30_000), ..execute_request(\"\") }, ), ) .await \
     .unwrap_or_else(|_| panic!(\"exit did not stop {label}\"));" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 43; end_line = 45;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = lock .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 74; end_line = 76;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = lock .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 119; end_line = 121;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = lock .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 63; end_line = 64;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let bytes = serde_json::to_vec(packet).unwrap_or_else(|error| \
     fatal(error.into()));" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 215; end_line = 218;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = engine .transport .ensure_open() .map(|()| \
     engine.turn(packet.message));" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 154; end_line = 157;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent = trace .as_ref() \
     .and_then(codex_otel::context_from_w3c_trace_context) \
     .unwrap_or_default();" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 262; end_line = 265;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent = trace .as_ref() \
     .and_then(codex_otel::context_from_w3c_trace_context) \
     .unwrap_or_default();" };
  { source = "code-mode/src/grpc_session/completion.rs"; line = 20; end_line = 33;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let reply = result.and_then(|result| { let (value, format) = match \
     result { CodeModeToolResult::Json(value) => (value, \
     grpc::ToolResultFormat::JsonOrUnspecified), \
     CodeModeToolResult::McpCallToolResult(value) => { (value, \
     grpc::ToolResultFormat::McpCallToolResult) } }; let output_json = \
     serde_json::to_vec(&value) .map_err(|error| format!(\"failed to \
     encode code-mode tool result: {error}\"))?; \
     Ok(grpc::ToolCallSucceeded { output_json, result_format: format as \
     i32, }) });" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 183; end_line = 183;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let requested_mode = \
     pinned_mode.unwrap_or(options.output_truncation);" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 522; end_line = 525;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut result = self .shutdown_result .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 309; end_line = 312;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut slots = self .wait_slots .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 362; end_line = 367;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let watcher = preempt.map(|signal| { self.watch_yield( signal, \
     grpc::yield_observation_request::Observation::WaitId(wait_id), ) });" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 249; end_line = 252;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut result = self .shutdown_result .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 125; end_line = 126;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = request.map(|body| \
     reqwest::Body::wrap_stream(body.into_data_stream()));" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 495; end_line = 499;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = sandbox.map(|sandbox| { let policy_cwd = \
     sandbox.cwd().unwrap_or(&cwd).clone(); \
     sandbox.into_context(policy_cwd) });" };
  { source = "execpolicy/src/parser.rs"; line = 364; end_line = 367;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let location = eval .call_stack_top_location() .as_ref() \
     .map(error_location_from_file_span);" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 103; end_line = 103;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let line = line.strip_suffix('\\n').unwrap_or(line);" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let line = line.strip_suffix('\\r').unwrap_or(line);" };
  { source = "ext/goal/src/api.rs"; line = 160; end_line = 160;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status = status.map(state_status_from_protocol);" };
  { source = "ext/goal/src/api.rs"; line = 367; end_line = 367;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = runtimes.get(&key).and_then(Weak::upgrade);" };
  { source = "ext/goal/src/extension.rs"; line = 125; end_line = 148;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root_accounting_state = input .session_source \
     .parent_thread_id() .or_else(|| { \
     ThreadId::from_string(input.session_store.level_id()) .ok() \
     .filter(|_| input.session_source.is_non_root_agent()) }) \
     .and_then(|parent_thread_id| { self.goal_service \
     .runtime_for_thread(parent_thread_id) .or_else(|| { \
     ThreadId::from_string(input.session_store.level_id()) .ok() \
     .and_then(|root_thread_id| { \
     self.goal_service.runtime_for_thread(root_thread_id) }) }) }) \
     .map(|parent| { parent .root_accounting_state() .unwrap_or_else(|| \
     parent.accounting_state()) });" };
  { source = "ext/goal/src/extension.rs"; line = 598; end_line = 598;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let max_goal_token_budget = config.and_then(|config| \
     config.max_goal_token_budget);" };
  { source = "ext/goal/src/metrics.rs"; line = 37; end_line = 39;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let effort = metadata .and_then(|metadata| \
     serde_json::from_str::<ToolMetadata>(metadata).ok()) \
     .and_then(|metadata| metadata.reasoning_effort);" };
  { source = "ext/goal/src/runtime.rs"; line = 217; end_line = 219;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let previous_status = previous_goal .as_ref() \
     .and_then(|previous_goal| \
     (!replaced_existing_goal).then_some(previous_goal.status));" };
  { source = "ext/goal/src/runtime.rs"; line = 483; end_line = 487;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let start_options = thread .thread_extension_data() \
     .get::<TurnStartOptions>() .map(|options| options.as_ref().clone()) \
     .unwrap_or_default();" };
  { source = "ext/goal/src/steering.rs"; line = 81; end_line = 84;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_budget = goal .token_budget .map(|budget| \
     budget.to_string()) .unwrap_or_else(|| \"none\".to_string());" };
  { source = "ext/goal/src/steering.rs"; line = 85; end_line = 88;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remaining_tokens = goal .token_budget .map(|budget| (budget - \
     goal.tokens_used).max(0).to_string()) .unwrap_or_else(|| \
     \"unbounded\".to_string());" };
  { source = "ext/goal/src/steering.rs"; line = 110; end_line = 113;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let token_budget = goal .token_budget .map(|budget| \
     budget.to_string()) .unwrap_or_else(|| \"none\".to_string());" };
  { source = "ext/goal/src/tool.rs"; line = 482; end_line = 485;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let remaining_tokens = goal.as_ref().and_then(|goal| { \
     goal.token_budget .map(|budget| (budget - goal.tokens_used).max(0)) \
     });" };
  { source = "file-search/src/lib.rs"; line = 212; end_line = 212;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cancelled = cancel_flag.unwrap_or_else(|| \
     Arc::new(AtomicBool::new(false)));" };
  { source = "file-search/src/lib_tests.rs"; line = 129; end_line = 129;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = [parent.clone(), child.clone()].map(|root| (root, \
     PathBuf::from(\"target.txt\")));" };
  { source = "file-search/src/snapshot.rs"; line = 127; end_line = 138;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let selected = std::mem::take(&mut self.best) .into_sorted_vec() \
     .into_iter() .map(|(Reverse(score), index)| { ( Match { score, idx: \
     ranked[index].idx, }, score >= NAME_BONUS, ) });" };
  { source = "file-search/src/snapshot.rs"; line = 179; end_line = 206;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let indices = inner.index_unit.map(|unit| { let mut indices = \
     Vec::<u32>::new(); let path = item.matcher_columns[0].slice(..); let \
     haystack = if matched_name { basename(path) } else { path }; let _ = \
     pattern.indices(haystack, matcher, &mut indices); for index in &mut \
     indices { *index += (path.len() - haystack.len()) as u32; } \
     indices.sort_unstable(); indices.dedup(); if unit == \
     IndexUnit::Scalar && matches!(item.data, IndexedEntry::Unicode(_)) \
     && path.len() != relative_path.chars().count() { let mut matches = \
     indices.into_iter().peekable(); indices = Vec::new(); let mut start \
     = 0; for (i, grapheme) in relative_path.graphemes( true).enumerate() \
     { let end = start + grapheme.chars().count() as u32; if \
     matches.next_if_eq(&(i as u32)).is_some() { \
     indices.extend(start..end); } start = end; } } indices });" };
  { source = "file-watcher/src/lib.rs"; line = 452; end_line = 455;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self .state .write() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 480; end_line = 483;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .state .write() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 547; end_line = 550;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .state .write() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 590; end_line = 593;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self .state .write() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 646; end_line = 648;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = inner .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 730; end_line = 730;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let inner = inner.as_ref().and_then(std::sync::Weak::upgrade);" };
  { source = "file-watcher/src/lib.rs"; line = 751; end_line = 753;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = state .write() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 832; end_line = 835;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let state = self .state .read() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "file-watcher/src/lib.rs"; line = 869; end_line = 872;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let matched_path = requested .path .canonicalize() \
     .unwrap_or_else(|_| requested.path.clone());" };
  { source = "file-watcher/src/lib.rs"; line = 885; end_line = 885;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let actual_path = path.canonicalize().unwrap_or_else(|_| \
     path.to_path_buf());" };
  { source = "file-watcher/src/lib.rs"; line = 886; end_line = 890;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let matched_path = requested .path .strip_prefix(path) .map(|suffix| \
     actual_path.join(suffix)) .unwrap_or_else(|_| \
     requested.path.clone());" };
  { source = "git-utils/src/apply.rs"; line = 136; end_line = 136;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code = out.status.code().unwrap_or(-1);" };
  { source = "git-utils/src/apply.rs"; line = 162; end_line = 162;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let code = out.status.code().unwrap_or(-1);" };
  { source = "git-utils/src/apply.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let trimmed = trimmed.strip_prefix(prefix).unwrap_or(trimmed);" };
  { source = "git-utils/src/apply.rs"; line = 298; end_line = 298;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let mut value = next.to_digit(8).unwrap_or(0);" };
  { source = "git-utils/src/apply.rs"; line = 372; end_line = 372;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let first = trimmed.chars().next().unwrap_or('\\0');" };
  { source = "git-utils/src/apply.rs"; line = 373; end_line = 373;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let last = trimmed.chars().last().unwrap_or('\\0');" };
  { source = "git-utils/src/info.rs"; line = 111; end_line = 116;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let commit_hash = lines .next() .and_then(|line| \
     str::from_utf8(line).ok()) .map(str::trim) .filter(|hash| \
     !hash.is_empty()) .map(GitSha::new);" };
  { source = "git-utils/src/info.rs"; line = 117; end_line = 122;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let branch = lines .next() .and_then(|line| \
     str::from_utf8(line).ok()) .map(str::trim) .filter(|name| \
     !name.is_empty() && *name != \"HEAD\") .map(str::to_owned);" };
  { source = "git-utils/src/info.rs"; line = 315; end_line = 315;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let timestamp = ts_s.parse::<i64>().unwrap_or(0);" };
  { source = "git-utils/src/info.rs"; line = 437; end_line = 437;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "block-head"; terminator = "semicolon";
    text = "let remotes = get_git_remotes(cwd).await.unwrap_or_default();" };
  { source = "git-utils/src/info.rs"; line = 548; end_line = 548;
    pattern_kind = "ident"; tail_kind = "unwrap_or_default";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let remotes = get_git_remotes(cwd).await.unwrap_or_default();" };
  { source = "git-utils/src/info.rs"; line = 727; end_line = 741;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let futures_iter = untracked.into_iter().map(|file| async move { let \
     file_owned = file; let args_vec: Vec<&str> = vec![ \"diff\", \
     \"--no-textconv\", \"--no-ext-diff\", \"--binary\", \"--no-index\", \
     \"--\", null_device, &file_owned, ]; \
     run_git_command_with_timeout_from(git, &args_vec, cwd, \
     fsmonitor).await });" };
  { source = "git-utils/src/info/remotes.rs"; line = 76; end_line = 79;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let separator = entry .iter() .position(|byte| *byte == b'\\n') \
     .unwrap_or(entry.len());" };
  { source = "git-utils/src/status.rs"; line = 150; end_line = 150;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let line = line.strip_suffix(b\"\\r\").unwrap_or(line);" };
  { source = "git-utils/src/status.rs"; line = 201; end_line = 203;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let mut runs = runs .lock() \
     .unwrap_or_else(std::sync::PoisonError::into_inner);" };
  { source = "shell-command/src/bash.rs"; line = 286; end_line = 288;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stripped = raw .strip_prefix('\"') .and_then(|text| \
     text.strip_suffix('\"'))?;" };
  { source = "shell-command/src/bash.rs"; line = 442; end_line = 442;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let command = [shell, flag, script].map(str::to_owned);" };
  { source = "shell-command/src/bash.rs"; line = 483; end_line = 483;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let command = [shell, \"-lc\", script].map(str::to_owned);" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 137; end_line = 139;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let cmd0 = command .first() .and_then(|command| \
     executable_name_lookup_key(command, platform));" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 31; end_line = 33;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut parser_processes = PARSER_PROCESSES .lock() \
     .unwrap_or_else(PoisonError::into_inner);" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 385; end_line = 389;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let urlish = lowercase_token .find(\"https://\") .or_else(|| \
     lowercase_token.find(\"http://\")) .map(|idx| &token[idx..]) \
     .unwrap_or(token);" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 391; end_line = 396;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let candidate = RE .as_ref() .and_then(|re| re.captures(urlish)) \
     .and_then(|caps| caps.get(1)) .map(|m| m.as_str()) \
     .unwrap_or(urlish);" };
  { source = "shell-command/src/parse_command.rs"; line = 18; end_line = 19;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or_else";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tokens = shlex_split(&normalized) .unwrap_or_else(|| \
     normalized.split_whitespace().map(str::to_string).collect());" };
  { source = "shell-command/src/parse_command.rs"; line = 1446; end_line = 1453;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let powershell_command = command .first() .filter(|shell| \
     shell.contains('\\\\')) .map(|shell| { let mut normalized = \
     command.to_vec(); normalized[0] = shell.rsplit(['/', \
     '\\\\']).next().unwrap_or(shell).to_owned(); normalized });" };
  { source = "shell-command/src/parse_command.rs"; line = 1698; end_line = 1701;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let idx = tokens .iter() .position(|t| t == \"|\" || t == \"&&\" || \
     t == \"||\" || t == \";\") .unwrap_or(tokens.len());" };
  { source = "shell-command/src/parse_command.rs"; line = 1854; end_line = 1854;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = operands.get(path_index).map(|s| short_display_path(s));" };
  { source = "shell-command/src/parse_command.rs"; line = 2023; end_line = 2023;
    pattern_kind = "ident"; tail_kind = "unwrap_or_else";
    context = "block-head"; terminator = "semicolon";
    text = "let script_tokens = shlex_split(script).unwrap_or_else(|| \
     vec![script.to_string()]);" };
  { source = "shell-command/src/parse_command.rs"; line = 2334; end_line = 2335;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = first_non_flag_operand(tail, flags_with_vals).map(|p| \
     short_display_path(&p));" };
  { source = "shell-command/src/parse_command.rs"; line = 2342; end_line = 2346;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let path = first_non_flag_operand( tail, &[\"-L\", \"-P\", \"-I\", \
     \"--charset\", \"--filelimit\", \"--sort\"], ) .map(|p| \
     short_display_path(&p));" };
  { source = "shell-command/src/parse_command.rs"; line = 2353; end_line = 2364;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let path = first_non_flag_operand( tail, &[ \"-d\", \"--max-depth\", \
     \"-B\", \"--block-size\", \"--exclude\", \"--time-style\", ], ) \
     .map(|p| short_display_path(&p));" };
  { source = "shell-command/src/parse_command.rs"; line = 2397; end_line = 2397;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let path = non_flags.first().map(|s| short_display_path(s));" };
  { source = "shell-command/src/parse_command.rs"; line = 2403; end_line = 2403;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let query = non_flags.first().cloned().map(String::from);" };
  { source = "shell-command/src/parse_command.rs"; line = 2404; end_line = 2404;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = non_flags.get(1).map(|s| short_display_path(s));" };
  { source = "shell-command/src/parse_command.rs"; line = 2415; end_line = 2419;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let path = first_non_flag_operand( sub_tail, &[\"--exclude\", \
     \"--exclude-from\", \"--pathspec-from-file\"], ) .map(|p| \
     short_display_path(&p));" };
  { source = "shell-command/src/parse_command.rs"; line = 2480; end_line = 2480;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let query = non_flags.first().cloned().map(String::from);" };
  { source = "shell-command/src/parse_command.rs"; line = 2481; end_line = 2481;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = non_flags.get(1).map(|s| short_display_path(s));" };
  { source = "shell-command/src/parse_command.rs"; line = 2648; end_line = 2648;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let s = n.strip_prefix('+').unwrap_or(n);" };
  { source = "shell-command/src/parse_command.rs"; line = 2653; end_line = 2653;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let s = v.strip_prefix('+').unwrap_or(v);" };
  { source = "shell-command/src/parse_command.rs"; line = 2665; end_line = 2665;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let s = n.strip_prefix('+').unwrap_or(n);" };
  { source = "shell-command/src/shell_detect.rs"; line = 99; end_line = 102;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let buffer_len = usize::try_from(suggested_buffer_len) .ok() \
     .filter(|len| *len > 0) .unwrap_or(1024);" };
  { source = "shell-command/src/shell_detect.rs"; line = 372; end_line = 372;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-attribute"; terminator = "semicolon";
    text = "let path = \
     std::env::var_os(\"CODEX_POWERSHELL_PATH\").map(PathBuf::from);" };
  { source = "shell-command/src/shell_detect.rs"; line = 433; end_line = 435;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let user_default_shell = user_shell_path .and_then(|shell| \
     detect_shell_type(&shell)) .and_then(get_shell);" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 394; end_line = 407;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let array = tree.as_ref().and_then(|tree| { if \
     tree.root_node().has_error() { return None; } let mut cursor = \
     tree.root_node().walk(); tree.root_node() .named_child( 0)? \
     .named_children(&mut cursor) .find_map(|child| { child \
     .child_by_field_name(\"value\") .filter(|value| value.kind() == \
     \"array\") }) });" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 421; end_line = 421;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let separator = array.parent().and_then(|node| \
     node.next_named_sibling());" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 220; end_line = 223;
    pattern_kind = "mut-ident"; tail_kind = "map";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut arguments = command_words.iter().map(|(_, word)| { \
     word.as_ref() .map(|word| \
     String::from_utf8_lossy(word).into_owned()) });" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 627; end_line = 627;
    pattern_kind = "mut-ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut value = escape.to_digit(8).unwrap_or(0);" };
  { source = "tools/src/catalog_tool_message.rs"; line = 20; end_line = 34;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "block-head"; terminator = "semicolon";
    text = "let parameters = \
     parse_catalog_tool_parameters(parameters).and_then(|mut parameters| \
     { if let Some(properties) = &tool.parameters.properties { for (name, \
     bundled_property) in properties.iter() { if \
     bundled_property.encrypted == Some(true) { let property = parameters \
     .properties .as_mut() .and_then(|properties| \
     properties.get_mut(name)) .ok_or(\"schema omits an encrypted \
     parameter\")?; property.encrypted = Some(true); } } } Ok(parameters) \
     });" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 13; end_line = 26;
    pattern_kind = "ident"; tail_kind = "map";
    context = "block-head"; terminator = "semicolon";
    text = "let original_tools = [ ToolName::plain(\"plain\"), \
     ToolName::namespaced(\"functions\", \"namespaced\"), ] \
     .map(|tool_name| ToolDefinition { name: tool_name.name.clone(), \
     tool_name, description: \"Tool guidance.\".to_string(), kind: \
     CodeModeToolKind::Function, input_schema: None, signature: None, \
     input_schema_max_bytes: None, output_schema: None, });" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 217; end_line = 226;
    pattern_kind = "ident"; tail_kind = "map";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = [\"gmail\", \"calendar\", \"drive\", \
     \"slack\"].map(|app| ToolDefinition { name: \
     format!(\"mcp__codex_apps__{app}__search\"), tool_name: \
     ToolName::namespaced(format!(\"mcp__codex_apps__{app}\"), \
     \"search\"), description: \"Search.\".to_string(), kind: \
     CodeModeToolKind::Function, input_schema: None, signature: None, \
     input_schema_max_bytes: None, output_schema: None, });" };
  { source = "tools/src/json_schema.rs"; line = 83; end_line = 83;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "block-head"; terminator = "semicolon";
    text = "let budget = max_bytes.unwrap_or(DEFAULT_COMPACT_TOOL_SCHEMA_BYTES);" };
  { source = "tools/src/json_schema.rs"; line = 242; end_line = 242;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let minimum = map.get(\"minimum\").and_then(JsonValue::as_number);" };
  { source = "tools/src/json_schema.rs"; line = 243; end_line = 243;
    pattern_kind = "ident"; tail_kind = "and_then";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let maximum = map.get(\"maximum\").and_then(JsonValue::as_number);" };
  { source = "tools/src/response_history.rs"; line = 24; end_line = 32;
    pattern_kind = "ident"; tail_kind = "unwrap_or";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let earliest_retained_user_idx = items .iter() .enumerate() .rev() \
     .filter(|(_, item)| item.is_user_message()) \
     .take(user_message_count) .last() .map(|(idx, _)| idx) \
     .unwrap_or(latest_user_idx);" };
]
