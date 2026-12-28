(*
   Completeness deepening round 50 (2026-12-25, tools line):
   body-level remaining self-receiver let bindings
   [let <pat> = self.<member>...;] (465 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_self_receiver_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the remaining crates 126 occurrences (test-file 4; ext/goal 31, code-mode-host 28, code-mode 19, code-mode-protocol 13, code-mode-runtime 13, file-watcher 6, file-search 3, file-system 3, tools 3, apply-patch 2, git-utils 2, shell-command 2, execpolicy 1) semantic 1:1,
   each occurrence a record of source, line, end_line,
   pattern_kind ([ident] / [mut-ident] / [tuple] / [struct]),
   member_kind ([field] / [method] / [self-clone] /
   [tuple-field]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order. ococ overlap: OCaml records and
   objects spell receiver access without a Rust [self]
   surface; registered only, no replacement.
*)

open Codex_body_let_self_receiver_semantics

let bodied_occurrences = 126

let all_occurrences : self_receiver_let list = [
  { source = "apply-patch/src/parser.rs"; line = 96; end_line = 96;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (source, _) = self.paths();" };
  { source = "apply-patch/src/parser.rs"; line = 102; end_line = 102;
    pattern_kind = "tuple"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let (source, destination) = self.paths();" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 131; end_line = 139;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let events = self.state.open_session( CodeModeSessionOptions {\
       cell_execution_limits: limits, output_truncation, ..Default::\
      default() }, max_pending_delegate_calls, self.tool_preloads, )\
      ?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 174; end_line = 174;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 193; end_line = 193;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 226; end_line = 226;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 228; end_line = 228;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_permit = self.state.request_permit()?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 232; end_line = 232;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cell_permit = self.state.cell_permit()?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 320; end_line = 320;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 355; end_line = 355;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 366; end_line = 366;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 384; end_line = 384;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.state.session(&request.session_id)?;" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 37; end_line = 37;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let closed = self.closed.clone();" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let state = self.state.lock().unwrap_or_else(PoisonError::into\
      _inner);" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 182; end_line = 182;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 221; end_line = 221;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 148; end_line = 148;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut sessions = self.sessions.lock().unwrap_or_else(PoisonE\
      rror::into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 191; end_line = 191;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut sessions = self.sessions.lock().unwrap_or_else(PoisonE\
      rror::into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 265; end_line = 265;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 272; end_line = 272;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = self.runtime.shutdown().await.map_err(Status::int\
      ernal);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 299; end_line = 299;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 332; end_line = 332;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 359; end_line = 359;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 382; end_line = 382;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let changed = self.cells_changed.notified();" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 407; end_line = 407;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 88; end_line = 88;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 99; end_line = 99;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 119; end_line = 119;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode-host/src/process_metrics.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collector = self.collector.clone();" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 143; end_line = 143;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let literal = self.render_literal(value);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 174; end_line = 178;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let part = self.render_composition( map, SchemaContext::TypedC\
      omposition(ty), Some((key, variant)), );" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 229; end_line = 229;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let part = self.render_in_context(variant, branch_context);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 250; end_line = 250;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let base = self.render_base_type(map, branch_context);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 291; end_line = 291;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let object = self.render_object(map, context);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 292; end_line = 292;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let array = self.render_array(map);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let root = self.root;" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 342; end_line = 342;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rendered = self.render_in_context(target, context);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 366; end_line = 366;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let sibling_type = self.render_map(&siblings, context);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let item_type = self.render(items);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 476; end_line = 476;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let property_type = self.render(value);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 544; end_line = 544;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let property = self.render_object_property(name, value, &requi\
      red);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 562; end_line = 562;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let property = self.render_object_property(name, value, &requi\
      red);" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 290; end_line = 290;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let excess = self.content_bytes - MAX_OUTPUT_BYTES;" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 382; end_line = 382;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let slots = self.tail.make_contiguous();" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let item = self.advance_front();" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 425; end_line = 425;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let item = self.advance_front();" };
  { source = "code-mode-runtime/src/service.rs"; line = 138; end_line = 138;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut cache = self.catalog.lock().unwrap_or_else(PoisonError\
      ::into_inner);" };
  { source = "code-mode-runtime/src/service.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_truncation = self.options.output_truncation;" };
  { source = "code-mode-runtime/src/service.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_truncation = self.options.output_truncation;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let cell_id = self.allocate_cell_id()?;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 147; end_line = 147;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cells = self.inner.cells.lock().await;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let stored_values = self.inner.stored_values.lock().await.clon\
      e();" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 178; end_line = 178;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cells = self.inner.cells.lock().await;" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 196; end_line = 196;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let task = self.inner.cell_tasks.spawn(task);" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 180; end_line = 180;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace = self.namespace.as_ref().ok_or(ErrorCode::Inval\
      idProgram)?;" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 221; end_line = 221;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = self.client()?;" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 502; end_line = 502;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 97; end_line = 103;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let admission = self.catalog.as_ref().and_then(|cache| { crate\
      ::tool_catalog::CatalogAdmission::prepare( cache, &request.ena\
      bled_tools, &request.namespace_instructions, ) });" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 166; end_line = 166;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut client = self.client()?;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 167; end_line = 167;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = self.request(request);" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 361; end_line = 361;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = self.client()?;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 388; end_line = 391;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = self.request(grpc::YieldObservationRequest { ses\
      sion_id: self.id.clone(), observation: Some(observation), });" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 410; end_line = 410;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut client = self.client()?;" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 507; end_line = 507;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let slot = self.slot.take();" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 514; end_line = 514;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permit = self.permit.take();" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let generation = self.inner.binding().map(|binding| binding.ge\
      neration);" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let binding = self.inner.binding_for_request(generation).await\
      ?;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 108; end_line = 108;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let generation = self.inner.binding().map(|binding| binding.ge\
      neration);" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let binding = self.inner.binding_for_request(generation).await\
      ?;" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 212; end_line = 212;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut current = self.binding.lock().unwrap_or_else(PoisonErr\
      or::into_inner);" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 243; end_line = 243;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let binding = self.binding.lock().unwrap_or_else(PoisonError::\
      into_inner);" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation_cancelled = self.cancelled_invocations.remove(&\
      invocation_id);" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 318; end_line = 318;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let execution = self.executions.get_mut(execution_id)?;" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 412; end_line = 412;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let execution = self.executions.remove(execution_id)?;" };
  { source = "execpolicy/src/parser.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let pending_validation_count = self.builder.borrow().pending_e\
      xample_validations.len();" };
  { source = "ext/goal/src/accounting.rs"; line = 98; end_line = 98;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 127; end_line = 127;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 156; end_line = 156;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 176; end_line = 176;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 223; end_line = 223;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 230; end_line = 230;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 266; end_line = 266;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 288; end_line = 288;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 314; end_line = 314;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 336; end_line = 336;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 361; end_line = 361;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 375; end_line = 375;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 390; end_line = 390;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 405; end_line = 405;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current_descendant_token_usage = self.descendant_token_usa\
      ge.load(Ordering::Relaxed);" };
  { source = "ext/goal/src/accounting.rs"; line = 436; end_line = 436;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 439; end_line = 439;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let current_descendant_token_usage = self.descendant_token_usa\
      ge.load(Ordering::Relaxed);" };
  { source = "ext/goal/src/accounting.rs"; line = 461; end_line = 461;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 479; end_line = 479;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 491; end_line = 491;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 508; end_line = 508;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 520; end_line = 520;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/accounting.rs"; line = 527; end_line = 527;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut inner = self.inner();" };
  { source = "ext/goal/src/api.rs"; line = 102; end_line = 106;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = self.runtime_for_thread(thread_id).ok_or_else(||\
       { GoalServiceError::Internal(format!( \"goal runtime is unava\
      ilable for thread {thread_id}\" )) })?;" };
  { source = "ext/goal/src/api.rs"; line = 180; end_line = 180;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let runtime = self.runtime_for_thread(thread_id);" };
  { source = "ext/goal/src/api.rs"; line = 303; end_line = 303;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = self.runtime_for_thread(thread_id);" };
  { source = "ext/goal/src/api.rs"; line = 355; end_line = 355;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runtimes = self.runtimes();" };
  { source = "ext/goal/src/api.rs"; line = 366; end_line = 366;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runtimes = self.runtimes();" };
  { source = "ext/goal/src/runtime.rs"; line = 559; end_line = 559;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let accounting = self.accounting_state();" };
  { source = "ext/goal/src/runtime.rs"; line = 621; end_line = 621;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let accounting = self.accounting_state();" };
  { source = "ext/goal/src/tool.rs"; line = 332; end_line = 332;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_id = self.accounting_state.clear_current_turn_goal();" };
  { source = "file-search/src/lib.rs"; line = 644; end_line = 644;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-attribute"; terminator = "semicolon";
    text = "let mut guard = self.snapshot.write().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 241; end_line = 241;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut updates = self.updates.lock().unwrap();" };
  { source = "file-search/src/lib_tests.rs"; line = 248; end_line = 248;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut complete_times = self.complete_times.lock().unwrap();" };
  { source = "file-system/src/environment_accessor.rs"; line = 133; end_line = 133;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let bytes = self.read_file(path, options).await?;" };
  { source = "file-system/src/lib.rs"; line = 698; end_line = 698;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let bytes = self.read_file(path, options, sandbox).await?;" };
  { source = "file-system/src/local_logs.rs"; line = 42; end_line = 42;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let path = self.path.clone();" };
  { source = "file-watcher/src/lib.rs"; line = 141; end_line = 141;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let notified = self.inner.notify.notified();" };
  { source = "file-watcher/src/lib.rs"; line = 143; end_line = 143;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut changed_paths = self.inner.changed_paths.lock().await;" };
  { source = "file-watcher/src/lib.rs"; line = 164; end_line = 164;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut changed_paths = self.inner.changed_paths.lock().await;" };
  { source = "file-watcher/src/lib.rs"; line = 271; end_line = 271;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let event = self.rx.recv().await;" };
  { source = "file-watcher/src/lib.rs"; line = 344; end_line = 344;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registration_succeeded = self.file_watcher.register_paths(\
      self.id, &watched_paths);" };
  { source = "file-watcher/src/lib.rs"; line = 719; end_line = 719;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner = self.inner.as_ref().map(Arc::downgrade);" };
  { source = "git-utils/src/diff_tests.rs"; line = 225; end_line = 225;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wrapper = self.directory.path().join(\"git\");" };
  { source = "git-utils/src/fsmonitor_tests.rs"; line = 21; end_line = 21;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let response = self.responses.pop_front().expect(\"missing pro\
      be response\");" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 703; end_line = 703;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let meta = self.meta.take();" };
  { source = "shell-command/src/shell_snapshot_render.rs"; line = 25; end_line = 25;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut script = self.render_state();" };
  { source = "tools/src/tool_call.rs"; line = 128; end_line = 132;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let convention = self.cwd.infer_path_convention().ok_or_else(|\
      | { FunctionCallError::RespondToModel(format!( \"invalid worki\
      ng directory path for environment {id}\" )) })?;" };
  { source = "tools/src/tool_executor.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let spec = self.spec();" };
  { source = "tools/src/tool_output.rs"; line = 258; end_line = 258;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let output = self.as_function_call_output_payload(McpOutputMod\
      e::PreferStructured);" };
]
