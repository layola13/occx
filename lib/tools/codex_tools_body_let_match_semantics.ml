(* Completeness deepening round 41 (2026-12-25, tools
   line): body-level let-match bindings
   [let <pattern> = match <scrutinee> { <arms> };]
   (532 occurrences over 16 of the 18 owning crates;
   see codex_body_let_match_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   remaining-crates share: 153 occurrences
   (test-file 16; code-mode-runtime 28, shell-command 24, code-mode 18, apply-patch 17, ext/goal 15, git-utils 12, code-mode-protocol 10, code-mode-host 9, file-search 8, tools 6, execpolicy 5, file-system 1) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (pattern form: [ident]/[ident-mut]/[ident-typed]/
   [tuple]/[struct]), context (what immediately
   precedes the binding), terminator (what follows
   the match block: [semicolon]/[method-chain]/
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   none (OCaml [let .. = match ..] is spelled
   [let .. = match .. with] and its exhaustiveness
   checking differs in surface); registered only, no
   replacement. *)

open Codex_body_let_match_semantics

let bodied_occurrences = 153

let all_occurrences : let_match list = [

  { source = "apply-patch/src/file_update_tests.rs"; line = 35; end_line = 38;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let update_file_chunks = match patch.hunks.as_slice() { \
      [Hunk::UpdateFile { chunks, .. }] => chunks, _ => \
      panic!(\"Expected a single UpdateFile hunk\"), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 82; end_line = 85;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let chunks = match patch.hunks.as_slice() { [Hunk::UpdateFile \
      { chunks, .. }] => chunks, _ => panic!(\"Expected a single \
      UpdateFile hunk\"), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 128; end_line = 131;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let chunks = match patch.hunks.as_slice() { [Hunk::UpdateFile \
      { chunks, .. }] => chunks, _ => panic!(\"Expected a single \
      UpdateFile hunk\"), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 172; end_line = 175;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let chunks = match patch.hunks.as_slice() { [Hunk::UpdateFile \
      { chunks, .. }] => chunks, _ => panic!(\"Expected a single \
      UpdateFile hunk\"), };" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 223; end_line = 226;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let chunks = match parsed.hunks.as_slice() { \
      [Hunk::UpdateFile { chunks, .. }] => chunks, _ => \
      panic!(\"Expected a single UpdateFile hunk\"), };" };
  { source = "apply-patch/src/invocation.rs"; line = 109; end_line = 132;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (body, workdir) = match argv { [body] if \
      parse_patch(body).is_ok() => return \
      MaybeApplyPatch::ImplicitInvocation, [cmd, body] if \
      APPLY_PATCH_COMMANDS.contains(&cmd.as_str()) => \
      (body.as_str(), None), _ => { let Some((shell, script)) = \
      parse_shell_script(argv, cwd) else { return \
      MaybeApplyPatch::NotApplyPatch; }; if \
      parse_patch(script).is_ok() { return \
      MaybeApplyPatch::ImplicitInvocation; } match \
      extract_apply_patch_from_shell(shell, script) { Ok(patch) => \
      patch, \
      Err(ExtractHeredocError::CommandDidNotStartWithApplyPatch) => \
      { return MaybeApplyPatch::NotApplyPatch; } \
      Err(ExtractHeredocError::UnsupportedInvocation) => { return \
      MaybeApplyPatch::PatchParseError(ParseError::InvalidPatchError( \
      \"Unsupported apply_patch invocation.\".to_owned(), )); } \
      Err(e) => return MaybeApplyPatch::ShellParseError(e), } } };" };
  { source = "apply-patch/src/invocation.rs"; line = 305; end_line = 308;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let separators: &[char] = match cwd.infer_path_convention() { \
      Some(PathConvention::Windows) => &['/', '\\\\', ':'], _ => \
      &['/'], };" };
  { source = "apply-patch/src/invocation.rs"; line = 452; end_line = 471;
    kind = "ident"; context = "block-head"; terminator = "method-chain";
    text = "let dir = match node.kind() { \"word\" if shell != \
      ApplyPatchShell::Unix => text .chars() .all(|c| \
      c.is_alphanumeric() || r\"/\\._-:@+\".contains(c)) .then(|| \
      text.to_owned()), \"string\" if shell != \
      ApplyPatchShell::Unix => text .strip_prefix('\"') \
      .and_then(|s| s.strip_suffix('\"')) .filter(|s| \
      !s.contains(['\"', '$', '`', '%', '!', '*', '?', '[', ']'])) \
      .map(str::to_owned), \"word\" | \"string\" | \"raw_string\" \
      => parse_literal_shell_word(node, src), _ => None, } \
      .filter(|dir| { !dir.is_empty() && !dir.starts_with('-') && \
      !dir.contains(['\\t', '\\n', '\\r']) }) \
      .ok_or(ExtractHeredocError::UnsupportedInvocation)?;" };
  { source = "apply-patch/src/invocation.rs"; line = 931; end_line = 934;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let action = match result { \
      MaybeApplyPatchVerified::Body(action) => action, other => \
      panic!(\"expected verified body, got {other:?}\"), };" };
  { source = "apply-patch/src/lib.rs"; line = 338; end_line = 363;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let hunks = match parse_patch(patch) { Ok(source) => \
      source.hunks, Err(e) => { match &e { \
      InvalidPatchError(message) => { writeln!(stderr, \"Invalid \
      patch: {message}\") .map_err(ApplyPatchError::from) \
      .map_err(ApplyPatchFailure::without_delta)?; } \
      InvalidHunkError { message, line_number, } => { writeln!( \
      stderr, \"Invalid patch hunk on line {line_number}: \
      {message}\" ) .map_err(ApplyPatchError::from) \
      .map_err(ApplyPatchFailure::without_delta)?; } } return \
      Err(ApplyPatchFailure::without_delta( \
      ApplyPatchError::ParseError(e), )); } };" };
  { source = "apply-patch/src/parser.rs"; line = 191; end_line = 194;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_lines = match mode { ParseMode::Strict => \
      check_patch_boundaries_strict(&lines)?, ParseMode::Lenient => \
      check_patch_boundaries_lenient(&lines)?, };" };
  { source = "apply-patch/src/parser.rs"; line = 211; end_line = 215;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (first_line, last_line) = match lines { [] => (None, \
      None), [first] => (Some(first), Some(first)), [first, .., \
      last] => (Some(first), Some(last)), };" };
  { source = "apply-patch/src/parser.rs"; line = 230; end_line = 233;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let original_parse_error = match \
      check_patch_boundaries_strict(original_lines) { Ok(lines) => \
      return Ok(lines), Err(e) => e, };" };
  { source = "apply-patch/src/standalone_executable.rs"; line = 16; end_line = 41;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_arg = match args.next() { Some(arg) => match \
      arg.into_string() { Ok(s) => s, Err(_) => { \
      eprintln!(\"Error: apply_patch requires a UTF-8 PATCH \
      argument.\"); return 1; } }, None => { let mut buf = \
      String::new(); match std::io::stdin().read_to_string(&mut \
      buf) { Ok(_) => { if buf.is_empty() { eprintln!(\"Usage: \
      apply_patch 'PATCH'\\n       echo 'PATCH' | apply_patch\"); \
      return 2; } buf } Err(err) => { eprintln!(\"Error: Failed to \
      read PATCH from stdin.\\n{err}\"); return 1; } } } };" };
  { source = "apply-patch/src/standalone_executable.rs"; line = 51; end_line = 57;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = match \
      codex_utils_absolute_path::AbsolutePathBuf::current_dir() { \
      Ok(cwd) => cwd, Err(err) => { eprintln!(\"Error: Failed to \
      determine current directory.\\n{err}\"); return 1; } };" };
  { source = "apply-patch/src/standalone_executable.rs"; line = 58; end_line = 67;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime = match \
      tokio::runtime::Builder::new_current_thread() .enable_all() \
      .build() { Ok(runtime) => runtime, Err(err) => { \
      eprintln!(\"Error: Failed to initialize runtime.\\n{err}\"); \
      return 1; } };" };
  { source = "apply-patch/src/text_file.rs"; line = 42; end_line = 52;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (ending, ending_len) = match contents.as_bytes()[cursor] \
      { b'\\r' if contents.as_bytes().get(cursor + 1) == \
      Some(&b'\\n') => { (LineEnding::CrLf, 2) } b'\\r' => \
      (LineEnding::Cr, 1), b'\\n' => (LineEnding::Lf, 1), _ => { \
      cursor += 1; continue; } };" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 123; end_line = 156;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (cell_id, content_items, outcome, \
      code_mode_host_duration) = match response { \
      RuntimeResponse::Yielded { cell_id, content_items, \
      code_mode_host_duration, } => ( cell_id, content_items, \
      proto::execution_outcome::Outcome::Yielded(proto::ExecutionYielded \
      {}), code_mode_host_duration, ), RuntimeResponse::Terminated \
      { cell_id, content_items, code_mode_host_duration, } => ( \
      cell_id, content_items, \
      proto::execution_outcome::Outcome::Terminated(proto::ExecutionTerminated \
      {}), code_mode_host_duration, ), RuntimeResponse::Result { \
      cell_id, content_items, error_text, code_mode_host_duration, \
      .. } => ( cell_id, content_items, \
      proto::execution_outcome::Outcome::Completed(proto::ExecutionCompleted \
      { error_text }), code_mode_host_duration, ), };" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 171; end_line = 178;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let state = match outcome { WaitOutcome::LiveCell(response) \
      => { \
      proto::wait_response::State::LiveCell(execution_outcome(response)?) \
      } WaitOutcome::MissingCell(response) => { \
      proto::wait_response::State::MissingCell(execution_outcome(response)?) \
      } };" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 190; end_line = 210;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let item = match item { \
      FunctionCallOutputContentItem::InputText { text } => { \
      proto::content_item::Item::Text(proto::TextContent { text }) \
      } FunctionCallOutputContentItem::InputImage { image_url, \
      detail } => { \
      proto::content_item::Item::Image(proto::ImageContent { \
      image_url, detail: detail.map(|detail| { (match detail { \
      ImageDetail::Auto => proto::ImageDetail::Auto, \
      ImageDetail::Low => proto::ImageDetail::Low, \
      ImageDetail::High => proto::ImageDetail::High, \
      ImageDetail::Original => proto::ImageDetail::Original, }) as \
      i32 }), }) } FunctionCallOutputContentItem::InputAudio { \
      audio_url } => { \
      proto::content_item::Item::Audio(proto::AudioContent { \
      audio_url }) } };" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 120; end_line = 130;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let output_truncation = match request .output_truncation \
      .map(proto::OutputTruncation::try_from) .transpose() \
      .map_err(|_| Status::invalid_argument(\"unknown code-mode \
      output truncation mode\"))? { None | \
      Some(proto::OutputTruncation::Unspecified | \
      proto::OutputTruncation::Client) => { \
      CodeModeOutputTruncation::Client } \
      Some(proto::OutputTruncation::Server) => \
      CodeModeOutputTruncation::Server, };" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 195; end_line = 205;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match request.outcome { \
      Some(proto::complete_tool_call_request::Outcome::Succeeded(result)) \
      => { Ok(conversions::tool_result(&result)?) } \
      Some(proto::complete_tool_call_request::Outcome::Failed(error)) \
      => Err(error.message), None => { return \
      Err(Status::invalid_argument( \"tool completion is missing \
      its outcome\", )); } };" };
  { source = "code-mode-host/src/main.rs"; line = 75; end_line = 81;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match trace_transport.as_mut() { \
      Some(trace_transport) => tokio::select! { result = \
      main_transport => result, result = \
      trace_transport.wait_for_failure() => result, }, None => \
      main_transport.await, };" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 88; end_line = 92;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let actual_code = match result.as_ref() { Ok(_) => None, \
      Err(GrpcSessionOpenError::AdmissionStatus { code, .. }) => \
      Some(*code), Err(error) => anyhow::bail!(\"unexpected session \
      open error: {error}\"), };" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 202; end_line = 206;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let index = match token { \"a\" => 0, \"b\" => 1, _ => \
      panic!(\"unexpected routing token\"), };" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 339; end_line = 342;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let source = match initial_host { Client => \
      \"text('x'.repeat(2 * 1024 * 1024))\", Server => \"throw \
      'begin:' + 'X'.repeat(65 * 1024 * 1024) + ':end'\", };" };
  { source = "code-mode-protocol/src/description.rs"; line = 323; end_line = 326;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let image_helper = match image_detail_visibility { \
      ImageDetailVisibility::Visible => \
      LEGACY_IMAGE_HELPER_DESCRIPTION, \
      ImageDetailVisibility::Hidden => \
      UNIFIED_IMAGE_HELPER_DESCRIPTION, };" };
  { source = "code-mode-protocol/src/description.rs"; line = 327; end_line = 330;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (nested_tool_types, all_tools) = match catalog_format { \
      crate::ToolCatalogFormat::Legacy => \
      (LEGACY_NESTED_TOOL_TYPES, LEGACY_ALL_TOOLS), \
      crate::ToolCatalogFormat::Structured => \
      (SIGNATURE_NESTED_TOOL_TYPES, SIGNATURE_ALL_TOOLS), };" };
  { source = "code-mode-protocol/src/description.rs"; line = 381; end_line = 389;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let default_guidance = match deferred_tool_discovery { \
      DeferredToolDiscovery::RankedSearch if !code_mode_only => { \
      format!(\"{DEFERRED_NESTED_TOOLS_GUIDANCE}\\n\\n{TOOL_SEARCH_GUIDANCE}\") \
      } DeferredToolDiscovery::Catalog | \
      DeferredToolDiscovery::RankedSearch => { \
      DEFERRED_NESTED_TOOLS_GUIDANCE.to_string() } };" };
  { source = "code-mode-protocol/src/description.rs"; line = 618; end_line = 621;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let input_name = match definition.kind { \
      CodeModeToolKind::Function => \"args\", \
      CodeModeToolKind::Freeform => \"input\", };" };
  { source = "code-mode-protocol/src/description.rs"; line = 622; end_line = 638;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let input_type = match definition.kind { \
      CodeModeToolKind::Function => definition .input_schema \
      .as_ref() .map(|schema| { \
      render_json_schema_to_typescript_with_budget( schema, \
      definition .input_schema_max_bytes \
      .unwrap_or(DEFAULT_INPUT_SCHEMA_MAX_BYTES), composition, \
      true, ) }) .unwrap_or_else(|| \"unknown\".to_string()), \
      CodeModeToolKind::Freeform => \"string\".to_string(), };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 111; end_line = 116;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let rendered = match schema { JsonValue::Bool(true) => \
      TypeExpression::unknown(), JsonValue::Bool(false) => \
      TypeExpression::atom(\"never\"), JsonValue::Object(map) => \
      self.render_map(map, context), _ => \
      TypeExpression::unknown(), };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 195; end_line = 204;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let branch_context = match self.composition { \
      SchemaComposition::Legacy => SchemaContext::Standalone, \
      SchemaComposition::IntersectSiblings => { match \
      map.get(\"type\").and_then(JsonValue::as_str) { Some(ty) => \
      SchemaContext::TypedComposition(ty), None if context == \
      SchemaContext::Standalone => SchemaContext::Composition, None \
      => context, } } };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 389; end_line = 394;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let bounds = match (minimum, maximum) { (Some(min), \
      Some(max)) => format!(\"minimum: {min}, maximum: {max}\"), \
      (Some(min), None) => format!(\"minimum: {min}\"), (None, \
      Some(max)) => format!(\"maximum: {max}\"), (None, None) => \
      return TypeExpression::atom(\"number\"), };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 442; end_line = 446;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let property_type = match additional_properties { \
      JsonValue::Bool(true) => Some(TypeExpression::unknown()), \
      JsonValue::Bool(false) => None, value => \
      Some(self.render(value)), };" };
  { source = "code-mode-protocol/src/json_schema_types/type_expression.rs"; line = 67; end_line = 72;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (terms, operator) = match self { Self::Union(terms) => \
      (terms, \" | \"), Self::Intersection(terms) => (terms, \" & \
      \"), Self::Atom(source) => return f.write_str(source), \
      Self::AnnotatedAtom { ty, annotation } => return write!(f, \
      \"{ty} /* {annotation} */\"), };" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 58; end_line = 71;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (command, failure_reason) = match callback { \
      Ok(Ok(result)) => (RuntimeCommand::ToolResponse { id, result \
      }, None), Ok(Err(error_text)) => (RuntimeCommand::ToolError { \
      id, error_text }, None), Err(_) => { let failure_reason = \
      \"code mode tool task panicked\".to_string(); ( \
      RuntimeCommand::ToolError { id, error_text: \
      failure_reason.clone(), }, Some(failure_reason), ) } };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 190; end_line = 194;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let response_tx = match \
      cell_state.route_observation(response_tx) { \
      ObservationDelivery::Running(response_tx) => response_tx, \
      ObservationDelivery::Delivered => break, \
      ObservationDelivery::Buffered | ObservationDelivery::Closed \
      => continue, };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 564; end_line = 567;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let control = match mode { ObserveMode::YieldAfter(_) => \
      RuntimeControlCommand::Continue, ObserveMode::PendingFrontier \
      => RuntimeControlCommand::Resume, };" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 232; end_line = 241;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (event, completed_at) = match std::mem::replace(&mut \
      *phase, CellPhase::Tombstone) { CellPhase::Completed { event, \
      completed_at, } => (event, completed_at), previous => { \
      *phase = previous; return \
      CompletionDelivery::Rejected(response_tx); } };" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 319; end_line = 331;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let observer_event = match std::mem::replace(&mut *phase, \
      CellPhase::Tombstone) { CellPhase::Running => Some(event), \
      CellPhase::Terminating { response_tx } => { let _ = \
      response_tx.send(Ok(event.clone())); Some(event) } \
      CellPhase::Completed { event, completed_at, } => \
      Some(buffered_completion(event, completed_at)), \
      CellPhase::CompletionClaimed(completed_event) => \
      Some(completed_event), CellPhase::Tombstone => None, };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 44; end_line = 52;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let payload = match &mut item { OutputItem::InputImage { \
      image_url, .. } => image_url, OutputItem::InputAudio { \
      audio_url } => audio_url, OutputItem::InputText { text } if \
      text.len() > MAX_OUTPUT_BYTES => { return \
      Self::Content(item); } OutputItem::InputText { text } => \
      text, };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 180; end_line = 200;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (len, used, limit, omission) = match item { \
      OutputItem::InputText { .. } => return Ok(()), \
      OutputItem::InputImage { image_url, .. } => ( \
      image_url.len(), &mut self.images, MAX_IMAGE_BYTES, \
      OutputOmission { image_items: 1, ..OutputOmission::default() \
      }, ), OutputItem::InputAudio { audio_url } => ( \
      audio_url.len(), &mut self.audio, MAX_AUDIO_BYTES, \
      OutputOmission { audio_items: 1, ..OutputOmission::default() \
      }, ), };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 485; end_line = 488;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (tail, retained) = match &mut self.state { \
      Retention::Open(open) => (&mut open.items, &mut \
      open.content_bytes), Retention::HeadTail(split) => (&mut \
      split.tail, &mut split.content_bytes), };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 89; end_line = 93;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let payload = match &mut item { OutputItem::InputText { text \
      } => text, OutputItem::InputImage { image_url, .. } => \
      image_url, OutputItem::InputAudio { audio_url } => audio_url, \
      };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 20; end_line = 26;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let tool_index = match \
      args.data().to_rust_string_lossy(scope).parse::<usize>() { \
      Ok(tool_index) => tool_index, Err(_) => { \
      throw_type_error(scope, \"invalid tool callback data\"); \
      return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 32; end_line = 38;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let input = match input { Ok(input) => input, Err(error_text) \
      => { throw_type_error(scope, &error_text); return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 91; end_line = 98;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let text = match serialize_output_text(scope, value) { \
      Ok(text) if can_omit_fallback => \
      super::mcp_result::without_fallback(&text).unwrap_or(text), \
      Ok(text) => text, Err(error_text) => { \
      throw_type_error(scope, &error_text); return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 124; end_line = 127;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let audio_item = match normalize_output_audio(scope, value) { \
      Ok(audio_item) => audio_item, Err(()) => return, };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 143; end_line = 146;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let image_item = match normalize_output_image(scope, value, \
      detail_override) { Ok(image_item) => image_item, Err(()) => \
      return, };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 171; end_line = 177;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let output_hint = match generated_image_output_hint(scope, \
      value) { Ok(output_hint) => output_hint, Err(error_text) => { \
      throw_type_error(scope, &error_text); return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 178; end_line = 181;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let image_item = match normalize_output_image(scope, value, \
      None) { Ok(image_item) => image_item, Err(()) => return, };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 222; end_line = 228;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let key = match args.get(0).to_string(scope) { Some(key) => \
      key.to_rust_string_lossy(scope), None => { \
      throw_type_error(scope, \"store key must be a string\"); \
      return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 230; end_line = 243;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let serialized = match v8_value_to_json(scope, value) { \
      Ok(Some(value)) => value, Ok(None) => { throw_type_error( \
      scope, &format!(\"Unable to store {key:?}. Only plain \
      serializable objects can be stored.\"), ); return; } \
      Err(error_text) => { throw_type_error(scope, &error_text); \
      return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 260; end_line = 266;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let key = match args.get(0).to_string(scope) { Some(key) => \
      key.to_rust_string_lossy(scope), None => { \
      throw_type_error(scope, \"load key must be a string\"); \
      return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 292; end_line = 298;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let text = match serialize_output_text(scope, value) { \
      Ok(text) => text, Err(error_text) => { \
      throw_type_error(scope, &error_text); return; } };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 319; end_line = 326;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let timeout_id = match timers::schedule_timeout(scope, args) \
      { Ok(Some(timeout_id)) => timeout_id, Ok(None) => return, \
      Err(error_text) => { throw_type_error(scope, &error_text); \
      return; } };" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 219; end_line = 225;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let pending_promise = match \
      module_loader::evaluate_main_module(scope, &config.source) { \
      Ok(pending_promise) => pending_promise, Err(error_text) => { \
      send_scope_result(scope, &event_tx, Some(error_text)); \
      return; } };" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 30; end_line = 38;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match module.evaluate(&tc) { Some(result) => \
      result, None => { if let Some(exception) = tc.exception() { \
      return Err(value_to_error_text(&mut tc, exception)); } return \
      Err(\"unknown code mode exception\".to_string()); } };" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 94; end_line = 104;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match message { HostMessage::Initialize { source \
      } => self .load(&source) .map(|()| \
      vec![RuntimeMessage::Initialized]), HostMessage::Dispatch { \
      id, export, return_mode, } => self.dispatch(id, &export, \
      return_mode), HostMessage::Close => \
      Err(ErrorCode::InvalidProgram), };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 91; end_line = 125;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let instance = match &packet.message { \
      HostMessage::Initialize { .. } => { if \
      last_id.is_some_and(|last| packet.instance <= last) { return \
      Err(io::Error::other(\"invalid plugin instance ID\")); } \
      last_id = Some(packet.instance); if live.len() >= \
      MAX_INSTANCES { let permit = \
      block_on(Arc::clone(&rejected_slot).acquire_owned()) \
      .map_err(io::Error::other)?; outgoing_tx \
      .try_send(QueuedOutput { packets: \
      vec![close_packet(packet.instance)], _reservation: \
      OutputReservation::Rejected { _permit: permit }, }) \
      .map_err(io::Error::other)?; continue; } let instance = \
      Arc::new(Instance::new(packet.instance)); live.insert( \
      instance.id, (Arc::clone(&instance.retired), \
      Arc::downgrade(&instance)), ); instance } \
      HostMessage::Dispatch { .. } | HostMessage::Close => { let \
      Some(instance) = live .get(&packet.instance) .and_then(|(_, \
      instance)| instance.upgrade()) else { continue; }; instance } \
      };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 167; end_line = 179;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (packet, instance, _permit) = match command { \
      Command::Close(instance) => { if \
      instances.remove(&instance.id).is_some() { \
      send_close(&outgoing_tx, instance, None)?; } continue; } \
      Command::Turn { packet, instance, _permit, } => (packet, \
      instance, _permit), };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 220; end_line = 233;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match (watchdog.disarm(), result) { (Ok(()), \
      Ok(Ok(messages))) => { if \
      engine.transport.write(messages).is_ok() { continue; } None } \
      (Ok(()), Ok(Err(error))) => Some(error), (Ok(()), Err(_)) => \
      None, (Err(_), _) => Some(RuntimeMessage::Error { code: \
      ErrorCode::ExecutionTimedOut, script_error: None, }), };" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 98; end_line = 106;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (content_items, error_text) = match outcome { Ok(text) => \
      ( vec![FunctionCallOutputContentItem::InputText { text: \
      text.to_string(), }], None, ), Err(error) => (Vec::new(), \
      Some(error.to_string())), };" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 123; end_line = 130;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let cancellation = match admission { \
      CallbackAdmission::Active(cancellation, delegate, trace) => { \
      Ok((cancellation, delegate, trace)) } \
      CallbackAdmission::Cancelled => return Ok(()), \
      CallbackAdmission::Closed => Err(format!(\"code-mode cell {} \
      is closed\", call.cell_id)), \
      CallbackAdmission::Rejected(error) => Err(error), };" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 131; end_line = 143;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (cancellation, delegate, trace) = match cancellation { \
      Ok(cancellation) => cancellation, Err(error) => { let inner = \
      Arc::clone(self); let invocation_id = call.invocation_id; \
      tokio::spawn(async move { inner \
      .complete_tool_call(invocation_id, CancellationToken::new(), \
      Err(error)) .await; }); return Ok(()); } };" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 183; end_line = 201;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match conversion::tool_call(call) { \
      Ok(invocation) => { let callback = AssertUnwindSafe(async { \
      delegate .invoke_tool(invocation, cancellation.child_token()) \
      .await }) .catch_unwind(); tokio::select! { biased; _ = \
      cancellation.cancelled() => return, result = callback => \
      match result { Ok(result) => result, Err(_) => \
      Err(\"code-mode tool delegate panicked\".to_string()), }, } } \
      Err(error) => Err(error), };" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 252; end_line = 261;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (cancellation, delegate, trace) = match admission { \
      CallbackAdmission::Active(cancellation, delegate, trace) => { \
      (cancellation, delegate, trace) } \
      CallbackAdmission::Cancelled | CallbackAdmission::Closed => \
      return Ok(()), CallbackAdmission::Rejected(error) => { \
      warn!(\"code-mode notification was dropped: {error}\"); \
      return Ok(()); } };" };
  { source = "code-mode/src/grpc_session/completion.rs"; line = 21; end_line = 26;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (value, format) = match result { \
      CodeModeToolResult::Json(value) => (value, \
      grpc::ToolResultFormat::JsonOrUnspecified), \
      CodeModeToolResult::McpCallToolResult(value) => { (value, \
      grpc::ToolResultFormat::McpCallToolResult) } };" };
  { source = "code-mode/src/grpc_session/completion.rs"; line = 34; end_line = 39;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match reply { Ok(reply) => \
      grpc::complete_tool_call_request::Outcome::Succeeded(reply), \
      Err(message) => { \
      grpc::complete_tool_call_request::Outcome::Failed(grpc::ToolCallFailed \
      { message }) } };" };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 104; end_line = 113;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let kind = match grpc::ToolKind::try_from(call.tool_kind) { \
      Ok(grpc::ToolKind::Function) => CodeModeToolKind::Function, \
      Ok(grpc::ToolKind::Freeform) => CodeModeToolKind::Freeform, \
      Ok(grpc::ToolKind::Unspecified) | Err(_) => { return \
      Err(format!( \"code-mode tool invocation has invalid kind \
      {}\", call.tool_kind )); } };" };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 138; end_line = 159;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let response = match outcome .outcome .ok_or_else(|| \
      \"code-mode execution omitted its outcome\".to_string())? { \
      grpc::execution_outcome::Outcome::Yielded(_) => \
      RuntimeResponse::Yielded { cell_id, content_items, \
      code_mode_host_duration, }, \
      grpc::execution_outcome::Outcome::Terminated(_) => \
      RuntimeResponse::Terminated { cell_id, content_items, \
      code_mode_host_duration, }, \
      grpc::execution_outcome::Outcome::Completed(completed) => \
      RuntimeResponse::Result { cell_id, content_items, error_text: \
      completed.error_text, result_buffered_for: Duration::ZERO, \
      code_mode_host_duration, }, };" };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 167; end_line = 190;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match response .state .ok_or_else(|| \
      \"code-mode wait omitted its outcome\".to_string())? { \
      grpc::wait_response::State::LiveCell(response) => { let mut \
      response = runtime_response(response)?; if let \
      RuntimeResponse::Result { result_buffered_for, .. } = &mut \
      response { *result_buffered_for = metadata \
      .get(grpc::RESULT_BUFFERED_FOR_NS_METADATA) .and_then(|value| \
      value.to_str().ok()?.parse().ok()) .map(Duration::from_nanos) \
      .unwrap_or_default(); } WaitOutcome::LiveCell(response) } \
      grpc::wait_response::State::MissingCell(response) => { \
      WaitOutcome::MissingCell(runtime_response(response)?) } };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 271; end_line = 276;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let output_truncation = match host_mode { \
      grpc::OutputTruncation::Unspecified | \
      grpc::OutputTruncation::Client => { \
      CodeModeOutputTruncation::Client } \
      grpc::OutputTruncation::Server => \
      CodeModeOutputTruncation::Server, };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 325; end_line = 335;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let response = match deadline::startup(\"tool subscription\", \
      client.subscribe_to_tool_calls(request)) \
      .instrument(subscribe_span) .await { Ok(response) => \
      response, Err(error) => { let _ = \
      wait_for_watch(inner.request_shutdown()).await; return \
      Err(error.into()); } };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 217; end_line = 223;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (cell_id, stream) = match opening { Ok(opening) => \
      opening, Err(error) => { let _ = started_tx.send(Err(error)); \
      return; } };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 280; end_line = 298;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let outcome = match outcome { Ok(response) if \
      runtime_response_cell_id(&response) != &cell_id => { let \
      error = format!( \"gRPC code-mode execution returned cell {} \
      instead of {cell_id}\", runtime_response_cell_id(&response) \
      ); self.fail(error.clone()); Err(error) } Ok(response) => { \
      tokio::select! { biased; _ = response_tx.closed() => return, \
      _ = self.settle_notifications(&response) => {} } Ok(response) \
      } Err(error) => Err(error), };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 314; end_line = 327;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let slot = match slots .get(&request.cell_id) \
      .and_then(std::sync::Weak::upgrade) { Some(slot) => slot, \
      None => { let slot = Arc::new(WaitSlot { lock: \
      Arc::new(tokio::sync::Mutex::new(())), active: \
      AtomicBool::new(false), }); \
      slots.insert(request.cell_id.clone(), Arc::downgrade(&slot)); \
      slot } };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 434; end_line = 436;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let response = match &outcome { \
      WaitOutcome::LiveCell(response) | \
      WaitOutcome::MissingCell(response) => response, };" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 261; end_line = 269;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let opening_permit = match \
      inner.opening_permit.acquire().await { Ok(permit) => permit, \
      Err(_) => { sender.send_replace(Some(Err( \"gRPC code-mode \
      session opening coordinator closed\".to_string(), ))); \
      return; } };" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 276; end_line = 279;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let result = match binding { Some(binding) => \
      wait_for_watch(binding.session.inner.request_shutdown()).await, \
      None => Ok(()), };" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 65; end_line = 72;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (endpoint, http_client_factory, client) = match self { \
      Self::Url { endpoint, http_client_factory, client, } => \
      (endpoint, http_client_factory, client), \
      Self::Connected(client) => return Ok(client.clone()), };" };
  { source = "execpolicy/src/parser.rs"; line = 343; end_line = 346;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let decision = match decision { Some(raw) => \
      Decision::parse(raw)?, None => Decision::Allow, };" };
  { source = "execpolicy/src/parser.rs"; line = 348; end_line = 354;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let justification = match justification { Some(raw) if \
      raw.trim().is_empty() => { return \
      Err(Error::InvalidRule(\"justification cannot be \
      empty\".to_string()).into()); } Some(raw) => \
      Some(raw.to_string()), None => None, };" };
  { source = "execpolicy/src/parser.rs"; line = 407; end_line = 413;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let justification = match justification { Some(raw) if \
      raw.trim().is_empty() => { return \
      Err(Error::InvalidRule(\"justification cannot be \
      empty\".to_string()).into()); } Some(raw) => \
      Some(raw.to_string()), None => None, };" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 51; end_line = 55;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let contents = match \
      tokio::fs::read_to_string(policy_path).await { Ok(contents) \
      => contents, Err(err) if err.kind() == \
      io::ErrorKind::NotFound => return Ok(()), Err(err) => return \
      Err(err), };" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 60; end_line = 69;
    kind = "ident-mut"; context = "after-close-brace"; terminator = "semicolon";
    text = "let mut file = match tokio::fs::OpenOptions::new() \
      .read(true) .write(true) .open(policy_path) .await { Ok(file) \
      => file, Err(err) if err.kind() == io::ErrorKind::NotFound => \
      return Ok(()), Err(err) => return Err(err), };" };
  { source = "ext/goal/src/analytics.rs"; line = 57; end_line = 62;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (cumulative_tokens_accounted, \
      cumulative_time_accounted_seconds) = match event_kind { \
      GoalEventKind::UsageAccounted => (Some(goal.tokens_used), \
      Some(goal.time_used_seconds)), GoalEventKind::Created | \
      GoalEventKind::StatusChanged | GoalEventKind::Cleared => { \
      (None, None) } };" };
  { source = "ext/goal/src/api.rs"; line = 161; end_line = 164;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let objective = match objective { GoalObjectiveUpdate::Keep \
      => None, GoalObjectiveUpdate::Set(objective) => \
      Some(objective.trim()), };" };
  { source = "ext/goal/src/api.rs"; line = 165; end_line = 170;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let token_budget = match token_budget { \
      GoalTokenBudgetUpdate::Keep => None, \
      GoalTokenBudgetUpdate::Set(token_budget) => { \
      Some(token_budget.or(max_goal_token_budget)) } };" };
  { source = "ext/goal/src/api.rs"; line = 183; end_line = 191;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let _goal_state_permit = match runtime.as_ref() { \
      Some(runtime) => Some( runtime .goal_state_permit() .await \
      .map_err(GoalServiceError::Internal)?, ), None => None, };" };
  { source = "ext/goal/src/api.rs"; line = 306; end_line = 314;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let goal_state_permit = match runtime.as_ref() { \
      Some(runtime) => Some( runtime .goal_state_permit() .await \
      .map_err(GoalServiceError::Internal)?, ), None => None, };" };
  { source = "ext/goal/src/extension.rs"; line = 528; end_line = 545;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let progress = match runtime .account_active_goal_progress( \
      turn_id, input.call_id, \
      codex_state::GoalAccountingMode::ActiveOnly, \
      BudgetLimitedGoalDisposition::KeepActive, ) .await { \
      Ok(Some(progress)) => progress, Ok(None) => return, Err(err) \
      => { tracing::warn!( \"failed to account active goal progress \
      after tool finish for {turn_id}: {err}\" ); return; } };" };
  { source = "ext/goal/src/metrics.rs"; line = 71; end_line = 75;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let label = match &effort { Some(ReasoningEffort::Custom(_)) \
      => \"custom\", Some(effort) => effort.as_str(), None => \
      \"unknown\", };" };
  { source = "ext/goal/src/metrics.rs"; line = 118; end_line = 126;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let counter = match goal.status { \
      codex_state::ThreadGoalStatus::Blocked => \
      GOAL_BLOCKED_METRIC, \
      codex_state::ThreadGoalStatus::UsageLimited => \
      GOAL_USAGE_LIMITED_METRIC, \
      codex_state::ThreadGoalStatus::BudgetLimited => \
      GOAL_BUDGET_LIMITED_METRIC, \
      codex_state::ThreadGoalStatus::Complete => \
      GOAL_COMPLETED_METRIC, codex_state::ThreadGoalStatus::Active \
      | codex_state::ThreadGoalStatus::Paused => { return; } };" };
  { source = "ext/goal/src/runtime.rs"; line = 322; end_line = 349;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (event_name, status, expected_goal_id) = match reason { \
      ActiveGoalStopReason::TurnError => { (\"turn-error\", \
      codex_state::ThreadGoalStatus::Blocked, None) } \
      ActiveGoalStopReason::UsageLimit => ( \"usage-limit\", \
      codex_state::ThreadGoalStatus::UsageLimited, None, ), \
      ActiveGoalStopReason::EmptyResponse => { let \
      Some(expected_goal_id) = \
      accounting.empty_response_goal(turn_id) else { return Ok(()); \
      }; if accounting_goal_id != expected_goal_id { return Ok(()); \
      } ( \"empty-response\", \
      codex_state::ThreadGoalStatus::Blocked, \
      Some(expected_goal_id), ) } \
      ActiveGoalStopReason::ExecutionUnavailable { expected_goal_id \
      } => ( \"execution-unavailable\", \
      codex_state::ThreadGoalStatus::Blocked, \
      Some(expected_goal_id), ), };" };
  { source = "ext/goal/src/steering.rs"; line = 130; end_line = 136;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (token_budget, remaining_tokens) = match \
      goal.token_budget { Some(token_budget) => ( \
      token_budget.to_string(), (token_budget - \
      goal.tokens_used).max(0).to_string(), ), None => \
      (\"none\".to_string(), \"unknown\".to_string()), };" };
  { source = "ext/goal/src/tool.rs"; line = 156; end_line = 160;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let name = match self.kind { GoalToolKind::Get => \
      GET_GOAL_TOOL_NAME, GoalToolKind::Create(_) => \
      CREATE_GOAL_TOOL_NAME, GoalToolKind::Update => \
      UPDATE_GOAL_TOOL_NAME, };" };
  { source = "ext/goal/src/tool.rs"; line = 486; end_line = 492;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let completion_budget_report = match report_mode { \
      CompletionBudgetReport::Include => goal .as_ref() \
      .filter(|goal| goal.status == ThreadGoalStatus::Complete) \
      .and_then(completion_budget_report), \
      CompletionBudgetReport::Omit => None, };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 123; end_line = 126;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match result { Ok(_) => panic!(\"goal budget \
      above the configured maximum should fail\"), Err(error) => \
      error, };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 226; end_line = 229;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let err = match create_tool.handle(second).await { Ok(_) => \
      panic!(\"duplicate create should fail\"), Err(err) => err, };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 1231; end_line = 1234;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let error = match result { Ok(_) => panic!(\"agent must not \
      set {status}\"), Err(error) => error, };" };
  { source = "file-search/src/lib.rs"; line = 253; end_line = 256;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let search_directory = match cwd { Some(dir) => dir, None => \
      std::env::current_dir()?, };" };
  { source = "file-search/src/lib.rs"; line = 257; end_line = 281;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let pattern_text = match pattern { Some(pattern) => pattern, \
      None => { reporter.warn_no_search_pattern(&search_directory); \
      #[cfg(unix)] Command::new(\"ls\") .arg(\"-al\") \
      .current_dir(search_directory) \
      .stdout(std::process::Stdio::inherit()) \
      .stderr(std::process::Stdio::inherit()) .status() .await?; \
      #[cfg(windows)] { Command::new(\"cmd\") .arg(\"/c\") \
      .arg(search_directory) \
      .stdout(std::process::Stdio::inherit()) \
      .stderr(std::process::Stdio::inherit()) .status() .await?; } \
      return Ok(()); } };" };
  { source = "file-search/src/lib.rs"; line = 498; end_line = 501;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let entry = match entry { Ok(entry) => entry, Err(_) => \
      return ignore::WalkState::Continue, };" };
  { source = "file-search/src/lib.rs"; line = 513; end_line = 516;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let match_type = match entry.file_type() { Some(file_type) if \
      file_type.is_dir() => MatchType::Directory, _ => \
      MatchType::File, };" };
  { source = "file-search/src/lib.rs"; line = 518; end_line = 528;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let indexed_entry = match &column { Utf32String::Ascii(_) => \
      IndexedEntry::Ascii { root_idx, match_type, }, \
      Utf32String::Unicode(_) => \
      IndexedEntry::Unicode(Box::new(UnicodeEntry { root_idx, \
      relative_path: Box::from(relative_path), match_type, })), };" };
  { source = "file-search/src/snapshot.rs"; line = 85; end_line = 88;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let kind = match item.data { IndexedEntry::Ascii { \
      match_type, .. } => *match_type, IndexedEntry::Unicode(entry) \
      => entry.match_type, };" };
  { source = "file-search/src/snapshot.rs"; line = 91; end_line = 112;
    kind = "ident"; context = "after-semicolon"; terminator = "method-chain";
    text = "let score = match kind { MatchType::File => \
      name.score(basename, matcher).map(|score| { let bonus = if \
      exact_length { 3 * NAME_BONUS } else { NAME_BONUS }; bonus + \
      u32::from(score) }), MatchType::Directory if \
      !self.found_exact_folder && exact_length && \
      name.score(basename, matcher).is_some() => { \
      self.found_exact_folder = true; Some(2 * NAME_BONUS + \
      matched.score) } MatchType::Directory => None, } \
      .unwrap_or(matched.score);" };
  { source = "file-search/src/snapshot.rs"; line = 163; end_line = 178;
    kind = "tuple"; context = "after-semicolon"; terminator = "semicolon";
    text = "let (root_idx, relative_path, match_type) = match item.data { \
      IndexedEntry::Ascii { root_idx, match_type, } => { let \
      Utf32String::Ascii(path) = &item.matcher_columns[0] else { \
      return None; }; (*root_idx, path.as_ref(), *match_type) } \
      IndexedEntry::Unicode(entry) => ( entry.root_idx, \
      entry.relative_path.as_ref(), entry.match_type, ), };" };
  { source = "file-system/src/lib.rs"; line = 505; end_line = 527;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy_needs_cwd = match &permissions { \
      ExecPermissionProfile::Managed { file_system: \
      ExecManagedFileSystemPermissions::Restricted { entries, .. }, \
      .. } => entries.iter().any(|entry| match &entry.path { \
      ExecFileSystemPath::GlobPattern { pattern } => match \
      cwd.infer_path_convention() { Some(convention) => \
      LegacyAppPathString::from_string(pattern) \
      .to_path_uri(convention) .is_err(), None => true, }, \
      ExecFileSystemPath::Special { value: \
      FileSystemSpecialPath::ProjectRoots { .. }, } => true, \
      ExecFileSystemPath::Path { .. } | ExecFileSystemPath::Special \
      { .. } => false, }), ExecPermissionProfile::Managed { \
      file_system: ExecManagedFileSystemPermissions::Unrestricted, \
      .. } | ExecPermissionProfile::Disabled | \
      ExecPermissionProfile::External { .. } => false, };" };
  { source = "git-utils/src/apply.rs"; line = 227; end_line = 230;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let quote = match chars.peek().copied() { Some('\"') | \
      Some('\\'') => chars.next(), _ => None, };" };
  { source = "git-utils/src/baseline.rs"; line = 198; end_line = 201;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let tree_id = match contents { BaselineContents::Empty => \
      repo.write_object(Tree::default())?.detach(), \
      BaselineContents::Current => write_tree(&repo, root)?, };" };
  { source = "git-utils/src/branch.rs"; line = 21; end_line = 24;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let head = match resolve_head(repo_root.as_path())? { \
      Some(head) => head, None => return Ok(None), };" };
  { source = "git-utils/src/branch.rs"; line = 72; end_line = 91;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let upstream = match run_git_for_stdout( repo_root, vec![ \
      OsString::from(\"rev-parse\"), \
      OsString::from(\"--abbrev-ref\"), \
      OsString::from(\"--symbolic-full-name\"), \
      OsString::from(format!(\"{branch}@{{upstream}}\")), ], None, \
      ) { Ok(name) => { let trimmed = name.trim(); if \
      trimmed.is_empty() { return Ok(None); } trimmed.to_string() } \
      Err(GitToolingError::GitCommand { .. }) => return Ok(None), \
      Err(other) => return Err(other), };" };
  { source = "git-utils/src/branch.rs"; line = 93; end_line = 106;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let counts = match run_git_for_stdout( repo_root, vec![ \
      OsString::from(\"rev-list\"), \
      OsString::from(\"--left-right\"), \
      OsString::from(\"--count\"), \
      OsString::from(format!(\"{branch}...{upstream}\")), ], None, \
      ) { Ok(counts) => counts, Err(GitToolingError::GitCommand { \
      .. }) => return Ok(None), Err(other) => return Err(other), };" };
  { source = "git-utils/src/git_process_tests.rs"; line = 27; end_line = 34;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let wrapper_command = match wrapper_lifetime { \
      GitWrapperLifetime::WaitForChild => { r#\"( : > \
      \"$CHILD_READY_FILE\"; while [ ! -f \"$RELEASE_CHILD_FILE\" \
      ]; do sleep 0.01; done; sleep 1; : > \
      \"$CHILD_SURVIVED_FILE\"; sleep 60 ) & child_pid=$!; printf \
      '%s\\n' \"$child_pid\" > \"$CHILD_PID_FILE\"; wait \
      \"$child_pid\"\"# } GitWrapperLifetime::ExitBeforeTimeout => \
      { r#\"( : > \"$CHILD_READY_FILE\"; while [ ! -f \
      \"$RELEASE_CHILD_FILE\" ]; do sleep 0.01; done; sleep 1; : > \
      \"$CHILD_SURVIVED_FILE\"; sleep 60 ) & child_pid=$!; printf \
      '%s\\n' \"$child_pid\" > \"$CHILD_PID_FILE\"; while [ ! -f \
      \"$RELEASE_WRAPPER_FILE\" ]; do sleep 0.01; done\"# } };" };
  { source = "git-utils/src/info.rs"; line = 184; end_line = 190;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let default_port = match scheme { \"git\" => Some(\"9418\"), \
      \"http\" => Some(\"80\"), \"https\" => Some(\"443\"), \"ssh\" \
      => Some(\"22\"), _ => return None, };" };
  { source = "git-utils/src/status.rs"; line = 164; end_line = 170;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let head_commit_hash = match oid? { b\"(initial)\" => None, \
      hash if matches!(hash.len(), 40 | 64) && \
      hash.iter().all(u8::is_ascii_hexdigit) => { \
      Some(GitSha::new(str::from_utf8(hash).ok()?)) } _ => return \
      None, };" };
  { source = "git-utils/src/trust.rs"; line = 26; end_line = 29;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let trust_root = match validate_checkout(fs, \
      TrustPath::Native(root.clone())).await { \
      Some(TrustPath::Native(root)) => Some(root), \
      Some(TrustPath::Uri(_)) | None => None, };" };
  { source = "git-utils/src/trust.rs"; line = 94; end_line = 100;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let base = match fs .get_metadata(&cwd_uri, \
      Default::default(), None) .await { Ok(metadata) if \
      metadata.is_directory => cwd.clone(), _ => cwd.parent()?, };" };
  { source = "git-utils/src/trust.rs"; line = 107; end_line = 129;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let candidate = match &base { TrustPath::Native(path) => \
      find_nearest_native_ancestor_with_markers( fs, path, \
      vec![\".git\".to_string()], FindUpErrorPolicy::Ignore, None, \
      ) .await .ok()? .map(TrustPath::Native)?, \
      TrustPath::Uri(path) => TrustPath::Uri( \
      find_nearest_ancestor_with_markers( fs, path, \
      vec![\".git\".to_string()], FindUpErrorPolicy::Ignore, None, \
      ) .await .ok()??, ), };" };
  { source = "git-utils/src/trust.rs"; line = 172; end_line = 175;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let git_dir_path = match &repo_root { TrustPath::Native(_) => \
      TrustPath::Native(git_dir_uri.to_abs_path().ok()?), \
      TrustPath::Uri(_) => TrustPath::Uri(git_dir_uri.clone()), };" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 117; end_line = 120;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let name = match name.as_bytes() { [drive, b':', ..] if \
      drive.is_ascii_alphabetic() => &name[2..], _ => name, };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 130; end_line = 136;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let stdin = match take_child_stdin(&mut child) { Ok(stdin) => \
      stdin, Err(error) => { kill_child(&mut child); return \
      Err(error); } };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 137; end_line = 143;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = match take_child_stdout(&mut child) { Ok(stdout) \
      => stdout, Err(error) => { kill_child(&mut child); return \
      Err(error); } };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 185; end_line = 188;
    kind = "ident-typed"; context = "after-close-brace"; terminator = "semicolon";
    text = "let cmd_tokens: Vec<String> = match remaining.as_slice() { \
      [only] => shlex_split(only).unwrap_or_else(|| \
      vec![only.clone()]), _ => remaining, };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 270; end_line = 276;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let op_len = match it.peek() { Some(&(j, next)) if next == ch \
      => { it.next(); (j + next.len_utf8()) - i } _ => \
      ch.len_utf8(), };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 408; end_line = 411;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let name = match name.as_bytes() { [drive, b':', ..] if \
      drive.is_ascii_alphabetic() => &name[2..], _ => name, };" };
  { source = "shell-command/src/parse_command.rs"; line = 1501; end_line = 1515;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = match parsed { ParsedCommand::Read { cmd, name, \
      path } => { if let Some(base) = &cwd { let full = \
      join_paths(base, &path.to_string_lossy()); \
      ParsedCommand::Read { cmd, name, path: PathBuf::from(full), } \
      } else { ParsedCommand::Read { cmd, name, path } } } other => \
      other, };" };
  { source = "shell-command/src/parse_command.rs"; line = 1586; end_line = 1589;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let s = match arg { Some(s) => s, None => return false, };" };
  { source = "shell-command/src/parse_command.rs"; line = 1590; end_line = 1593;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let core = match s.strip_suffix('p') { Some(rest) => rest, \
      None => return false, };" };
  { source = "shell-command/src/parse_command.rs"; line = 2051; end_line = 2065;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed = match parsed { ParsedCommand::Read { cmd, name, \
      path } => { if let Some(base) = &cwd { let full = \
      join_paths(base, &path.to_string_lossy()); \
      ParsedCommand::Read { cmd, name, path: PathBuf::from(full), } \
      } else { ParsedCommand::Read { cmd, name, path } } } other => \
      other, };" };
  { source = "shell-command/src/parse_command.rs"; line = 2314; end_line = 2333;
    kind = "ident-typed"; context = "block-head"; terminator = "semicolon";
    text = "let flags_with_vals: &[&str] = match head.as_str() { \"ls\" \
      => &[ \"-I\", \"-w\", \"--block-size\", \"--format\", \
      \"--time-style\", \"--color\", \"--quoting-style\", ], \
      \"eza\" | \"exa\" => &[ \"-I\", \"--ignore-glob\", \
      \"--color\", \"--sort\", \"--time-style\", \"--time\", ], _ \
      => &[], };" };
  { source = "shell-command/src/parse_command.rs"; line = 2596; end_line = 2604;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let has_valid_n = match tail.split_first() { Some((first, \
      rest)) if first == \"-n\" => rest .first() .is_some_and(|n| \
      n.chars().all(|c| c.is_ascii_digit())), Some((first, _)) if \
      first.starts_with(\"-n\") => { first[2..].chars().all(|c| \
      c.is_ascii_digit()) } _ => false, };" };
  { source = "shell-command/src/parse_command.rs"; line = 2646; end_line = 2657;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let has_valid_n = match tail.split_first() { Some((first, \
      rest)) if first == \"-n\" => rest.first().is_some_and(|n| { \
      let s = n.strip_prefix('+').unwrap_or(n); !s.is_empty() && \
      s.chars().all(|c| c.is_ascii_digit()) }), Some((first, _)) if \
      first.starts_with(\"-n\") => { let v = &first[2..]; let s = \
      v.strip_prefix('+').unwrap_or(v); !s.is_empty() && \
      s.chars().all(|c| c.is_ascii_digit()) } _ => false, };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 78; end_line = 83;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let script = match shell_type { ShellType::Zsh => \
      zsh_snapshot_script(options.startup), ShellType::Bash => \
      bash_snapshot_script(options.startup), ShellType::Sh => \
      sh_snapshot_script(options.startup), ShellType::PowerShell | \
      ShellType::Cmd => return None, };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 126; end_line = 129;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let startup = match shell_startup { \
      SnapshotStartup::Interactive => \
      shell_startup_script(ShellType::Zsh), \
      SnapshotStartup::NonInteractive => \"\", };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 157; end_line = 160;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let startup = match shell_startup { \
      SnapshotStartup::Interactive => \
      shell_startup_script(ShellType::Bash), \
      SnapshotStartup::NonInteractive => \"\", };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 194; end_line = 213;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let startup = match shell_startup { \
      SnapshotStartup::Interactive => [ \
      posix_env_path_expansion_function(), r##\"if [ -n \"${ENV-}\" \
      ]; then\n  __codex_env_file=$(__codex_snapshot_expand_env \
      \"$ENV\")\n  if [ -r \"$__codex_env_file\" ] && [ ! -d \
      \"$__codex_env_file\" ]; then\n    \
      SNAPSHOT_STARTUP_ENVIRONMENT\n    case \"$__codex_env_file\" \
      in\n      /*) . \"$__codex_env_file\" ;;\n      *) . \
      \"./$__codex_env_file\" ;;\n    esac\n  fi\n  command unset \
      __codex_env_file\nfi\ncommand unset -f \
      __codex_snapshot_expand_env\n\"##, ] .join(\"\\n\"), \
      SnapshotStartup::NonInteractive => String::new(), };" };
  { source = "shell-command/src/shell_snapshot_exports.rs"; line = 7; end_line = 74;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let script = match shell_type { ShellType::Bash => { r#\"(\n  \
      while IFS= read -r __codex_snapshot_export_name; do\n    case \
      \"$__codex_snapshot_export_name\" in\n      \
      \"\"|[0-9]*|*[!A-Za-z0-9_]*|PWD|OLDPWD) continue ;;\n    \
      esac\n    RECORD_START\n    declare -xp \
      \"$__codex_snapshot_export_name\" 2>/dev/null || true\n    \
      RECORD_END\n  done < <(compgen -e)\n)\n\"# } ShellType::Zsh \
      => { r#\"(\n  unsetopt rcquotes\n  # Some Zsh builds do not \
      include the zsh/parameter module.\n  for \
      __codex_snapshot_export_name in ${(f)\"$(typeset +x)\"}; do\n \
         case \"$__codex_snapshot_export_name\" in\n      \
      \"\"|[0-9]*|*[!A-Za-z0-9_]*|PWD|OLDPWD) continue ;;\n    \
      esac\n    case \"${(tP)__codex_snapshot_export_name}\" in\n   \
         *readonly*) continue ;;\n      *export*) ;;\n      *) \
      continue ;;\n    esac\n    RECORD_START\n    typeset -xp \
      \"$__codex_snapshot_export_name\"\n    RECORD_END\n  \
      done\n)\n\"# } ShellType::Sh => { r#\"if export -p >/dev/null \
      2>&1; then\nexport -p | __codex_snapshot_command awk \
      '\n/^(export|declare -x|typeset -x) [A-Za-z_][A-Za-z0-9_]*$/ \
      {\n  name=$0\n  sub(/^(export|declare -x|typeset -x) /, \"\", \
      name)\n  if (name ~ /^(PWD|OLDPWD)$/) {\n    next\n  }\n  if \
      (!seen[name]++) {\n    print name\n  }\n}' | while IFS= read \
      -r __codex_snapshot_export_name; do\n  # Only the validated \
      identifier enters eval. Set values come from the bulk \
      environment.\n  if eval '[ \
      \"${'\"$__codex_snapshot_export_name\"'+x}\" = x ]'; then\n   \
       continue\n  fi\n  # Only preserve an unset export if the \
      native shell confirms it already exists.\n  if (\n    set \
      +a\n    set -- \"$__codex_snapshot_export_name\" \"$(export \
      -p)\"\n    export \"$1\"\n    [ \"$2\" = \"$(export -p)\" ]\n \
       ); then\n    RECORD_START\n    printf 'export %s\\n' \
      \"$__codex_snapshot_export_name\"\n    RECORD_END\n  \
      fi\ndone\nfi\n\"# } ShellType::PowerShell | ShellType::Cmd => \
      return String::new(), };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 59; end_line = 62;
    kind = "ident-mut"; context = "after-semicolon"; terminator = "semicolon";
    text = "let mut quoting = match parsing { Parsing::Snapshot => \
      Quoting::Posix, Parsing::Deferred(quoting) => quoting, };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 475; end_line = 528;
    kind = "ident-mut"; context = "block-head"; terminator = "try-semicolon";
    text = "let mut word = match node.kind() { \"command_name\" => node \
      .named_child(0) .and_then(|name| literal_word_bytes(name, \
      script, shell_type, quoting)), \"concatenation\" => { let mut \
      cursor = node.walk(); let mut word = Vec::new(); let mut \
      raw_string_end = None; for child in node.named_children(&mut \
      cursor) { if matches!(quoting, Quoting::ZshRcQuotes) && \
      child.kind() == \"raw_string\" && raw_string_end == \
      Some(child.start_byte()) { word.push(b'\\''); } \
      word.extend(literal_word_bytes(child, script, shell_type, \
      quoting)?); raw_string_end = (child.kind() == \
      \"raw_string\").then_some(child.end_byte()); } Some(word) } \
      \"ansi_c_string\" => { \
      decode_ansi_c_bytes(node.utf8_text(script.as_bytes()).ok()?, \
      shell_type, quoting) } \"word\" | \"number\" | \"string\" | \
      \"raw_string\" => { let mut cursor = node.walk(); if node \
      .named_children(&mut cursor) .any(|child| child.kind() != \
      \"string_content\") { return None; } let text = \
      node.utf8_text(script.as_bytes()).ok()?; let mut context = \
      node.parent(); while context .is_some_and(|parent| \
      matches!(parent.kind(), \"expansion\" | \"concatenation\")) { \
      context = context.and_then(|parent| parent.parent()); } let \
      words = if shell_type == ShellType::Zsh && node.kind() == \
      \"word\" && context.is_some_and(|parent| parent.kind() == \
      \"string\") { shlex::split(&format!(\"\\\"{text}\\\"\"))? } \
      else { shlex::split(text)? }; let [word] = words.as_slice() \
      else { return None; }; Some(word.as_bytes().to_vec()) } _ => \
      None, }?;" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 570; end_line = 683;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let byte = match escape { 'a' => 7, 'b' => 8, 'e' | 'E' => \
      27, 'f' => 12, 'n' => b'\\n', 'r' => b'\\r', 't' => b'\\t', \
      'v' => 11, '\\\\' | '\\'' | '\"' | '?' => escape as u8, 'c' \
      if shell_type != ShellType::Zsh => { let Some(character) = \
      chars.next() else { decoded.push(b'\\\\'); if quoting != \
      Quoting::LegacyBash { decoded.push(b'c'); } break; }; if \
      character == '\\\\' && quoting != Quoting::LegacyBash && \
      chars.peek() == Some(&'\\\\') { chars.next(); } let mut bytes \
      = [0; 4]; let bytes = character.encode_utf8(&mut \
      bytes).as_bytes(); decoded.push(if bytes[0] == b'?' { 127 } \
      else { bytes[0] & 31 }); \
      decoded.extend_from_slice(&bytes[1..]); continue; } 'C' | 'M' \
      if shell_type == ShellType::Zsh => { if chars.peek() == \
      Some(&'-') { chars.next(); } if escape == 'C' { \
      modifiers.control = true; } else { modifiers.meta = Some(if \
      modifiers.control { MetaOrder::BeforeControl } else { \
      MetaOrder::AfterControl }); } continue; } '0'..='7' | 'x' | \
      'u' | 'U' => { if matches!(escape, 'u' | 'U') && quoting == \
      Quoting::LegacyBash { decoded.extend_from_slice(&[b'\\\\', \
      escape as u8]); continue; } let (radix, digits) = match \
      escape { 'x' => (16, 2), 'u' => (16, 4), 'U' => (16, 8), _ => \
      (8, 2), }; let mut value = escape.to_digit(8).unwrap_or(0); \
      let mut found = escape.is_ascii_digit(); for _ in 0..digits { \
      let Some(digit) = chars.peek().and_then(|next| \
      next.to_digit(radix)) else { break; }; chars.next(); value = \
      value.checked_mul(radix)?.checked_add(digit)?; found = true; \
      } if !found { if shell_type == ShellType::Zsh { return None; \
      } decoded.extend_from_slice(&[b'\\\\', escape as u8]); \
      continue; } if matches!(escape, 'u' | 'U') { let \
      Some(character) = char::from_u32(value) else { if shell_type \
      == ShellType::Zsh { return None; } let length = match value { \
      0..=0xffff => 3, 0x10000..=0x1fffff => 4, \
      0x200000..=0x3ffffff => 5, 0x4000000..=0x7fffffff => 6, _ => \
      continue, }; let mut bytes = [0; 6]; for index in \
      (1..length).rev() { bytes[index] = 0x80 | (value & 0x3f) as \
      u8; value >>= 6; } bytes[0] = (0xff << (8 - length)) | value \
      as u8; decoded.extend_from_slice(&bytes[..length]); continue; \
      }; let mut bytes = [0; 4]; \
      decoded.extend_from_slice(character.encode_utf8(&mut \
      bytes).as_bytes()); continue; } value as u8 } _ => { if \
      shell_type != ShellType::Zsh { decoded.push(b'\\\\'); } let \
      mut bytes = [0; 4]; let bytes = escape.encode_utf8(&mut \
      bytes).as_bytes(); decoded.push(modifiers.apply(bytes[0])); \
      decoded.extend_from_slice(&bytes[1..]); continue; } };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 621; end_line = 626;
    kind = "tuple"; context = "after-close-brace"; terminator = "semicolon";
    text = "let (radix, digits) = match escape { 'x' => (16, 2), 'u' => \
      (16, 4), 'U' => (16, 8), _ => (8, 2), };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 650; end_line = 656;
    kind = "ident"; context = "after-close-brace"; terminator = "semicolon";
    text = "let length = match value { 0..=0xffff => 3, \
      0x10000..=0x1fffff => 4, 0x200000..=0x3ffffff => 5, \
      0x4000000..=0x7fffffff => 6, _ => continue, };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1946; end_line = 1957;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = match expected { Some((value, assignment)) => \
      ( format!(\"# Snapshot file\\n# exports (native \
      declarations)\\n{assignment}\\n\"), \
      HashMap::from([(\"AUTH_HEADER\".to_string(), value)]), \
      Vec::new(), ), None => ( \"# Snapshot file\\n\".to_string(), \
      HashMap::new(), vec![\"AUTH_HEADER\".to_string()], ), };" };
  { source = "tools/benches/tool_catalog.rs"; line = 60; end_line = 71;
    kind = "ident"; context = "after-semicolon"; terminator = "semicolon";
    text = "let spec = match i % 3 { 0 => ToolSpec::Function(tool), kind \
      => ToolSpec::Namespace(ResponsesApiNamespace { name: if kind \
      == 1 { \"functions\".to_string() } else { \
      format!(\"provider_{i}\") }, description: format!(\"File \
      tools for collection {i}\"), tools: \
      vec![ResponsesApiNamespaceTool::Function(tool)], }), };" };
  { source = "tools/src/request_plugin_install.rs"; line = 78; end_line = 86;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (tool_type, suggestion_id, remote_plugin_id, \
      app_connector_ids) = match tool { \
      DiscoverableTool::Connector(_) => \
      (DiscoverableToolType::Connector, None, None, None), \
      DiscoverableTool::Plugin(plugin) => ( \
      DiscoverableToolType::Plugin, Some(suggestion_id), \
      plugin.remote_plugin_id.as_deref(), \
      Some(plugin.app_connector_ids.as_slice()), ), };" };
  { source = "tools/src/responses_api.rs"; line = 126; end_line = 129;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let definition = match schema_max_bytes { Some(max_bytes) => \
      parse_mcp_tool_with_schema_max_bytes(tool, max_bytes)?, None \
      => parse_mcp_tool(tool)?, };" };
  { source = "tools/src/tool_output.rs"; line = 275; end_line = 282;
    kind = "ident-mut"; context = "block-head"; terminator = "semicolon";
    text = "let mut result = match serde_json::to_value(self) { Ok(value) \
      => value, Err(err) => { return \
      CodeModeToolResult::Json(JsonValue::String(format!( \"failed \
      to serialize mcp result: {err}\" ))); } };" };
  { source = "tools/src/tool_search.rs"; line = 22; end_line = 32;
    kind = "tuple"; context = "block-head"; terminator = "semicolon";
    text = "let (namespace, name, tools): (&str, Option<&str>, \
      &[ResponsesApiNamespaceTool]) = match self.spec.as_ref() { \
      ToolSpec::Function(tool) => (DEFAULT_FUNCTION_NAMESPACE, \
      Some(&tool.name), &[]), ToolSpec::Freeform(tool) => \
      (DEFAULT_FUNCTION_NAMESPACE, Some(&tool.name), &[]), \
      ToolSpec::Namespace(namespace) => { (&namespace.name, None, \
      namespace.tools.as_slice()) } ToolSpec::ToolSearch { .. } | \
      ToolSpec::WebSearch { .. } => { unreachable!(\"search entries \
      contain only loadable tools\"); } };" };
  { source = "tools/src/tool_search.rs"; line = 99; end_line = 114;
    kind = "ident"; context = "block-head"; terminator = "semicolon";
    text = "let namespace = match spec { ToolSpec::Function(tool) => \
      ResponsesApiNamespace { name: \
      DEFAULT_FUNCTION_NAMESPACE.to_string(), description: \
      default_namespace_description(DEFAULT_FUNCTION_NAMESPACE), \
      tools: vec![ResponsesApiNamespaceTool::Function(tool)], }, \
      ToolSpec::Freeform(tool) => ResponsesApiNamespace { name: \
      DEFAULT_FUNCTION_NAMESPACE.to_string(), description: \
      default_namespace_description(DEFAULT_FUNCTION_NAMESPACE), \
      tools: vec![ResponsesApiNamespaceTool::Custom(tool)], }, \
      ToolSpec::Namespace(namespace) => namespace, \
      ToolSpec::ToolSearch { .. } | ToolSpec::WebSearch { .. } => { \
      return None; } };" };
]
