(* Completeness deepening round 38 (2026-12-25, tools
   line): body-level [return Err(..)] error-constructor
   early returns (619 occurrences over the 18 owning
   crates; see codex_body_error_return_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the remaining crates' share: 217 occurrences
   (test-file 0; code-mode-runtime 53, code-mode 39,
   code-mode-host 35, apply-patch 26, shell-command
   23, execpolicy 13, git-utils 7, tools 7,
   code-mode-protocol 6, ext/goal 5,
   exec-server-protocol 2, file-system 1;
   file-search and file-watcher none) semantic 1:1,
   each occurrence a record of source, line,
   end_line, kind ([Err] throughout), context (what
   immediately precedes the return), terminator ([;]
   or match-arm [,]) and return text verbatim with
   whitespace outside string literals collapsed, in
   source order.  ococ overlap: none (OCaml has no
   Rust [Result::Err] constructor-return surface);
   registered only, no replacement. *)

open Codex_body_error_return_semantics

let bodied_occurrences = 217

let all_occurrences : error_return list = [
  { source = "apply-patch/src/file_update.rs"; line = 80; end_line = 82;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ApplyPatchError::ComputeReplacements(format!( \
      \"Failed to find context '{ctx_line}' in {path}\" )))" };
  { source = "apply-patch/src/file_update.rs"; line = 155; end_line = 159;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ApplyPatchError::ComputeReplacements(format!( \
      \"Failed to find expected lines in {}:\\n{}\", path, \
      chunk.old_lines.join(\"\\n\"), )))" };
  { source = "apply-patch/src/invocation.rs"; line = 183; end_line = 187;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ParseError::InvalidPatchError(format!( \"multiple \
      operations target {}\", path.inferred_native_path_string() )) \
      .into())" };
  { source = "apply-patch/src/invocation.rs"; line = 331; end_line = 335;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ParseError::InvalidPatchError(format!( \"Ambiguous \
      parent of {}. Retry with an absolute path.\", \
      dir.inferred_native_path_string() )) .into())" };
  { source = "apply-patch/src/invocation.rs"; line = 364; end_line = 364;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(cd_error(err).into())" };
  { source = "apply-patch/src/invocation.rs"; line = 372; end_line = 372;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(cd_error(ErrorKind::NotADirectory.into()).into())" };
  { source = "apply-patch/src/invocation.rs"; line = 424; end_line = 424;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(ExtractHeredocError::CommandDidNotStartWithApplyPatch)" };
  { source = "apply-patch/src/invocation.rs"; line = 428; end_line = 428;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExtractHeredocError::UnsupportedInvocation)" };
  { source = "apply-patch/src/invocation.rs"; line = 439; end_line = 439;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExtractHeredocError::UnsupportedInvocation)" };
  { source = "apply-patch/src/invocation.rs"; line = 442; end_line = 442;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExtractHeredocError::UnsupportedInvocation)" };
  { source = "apply-patch/src/invocation.rs"; line = 449; end_line = 449;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExtractHeredocError::UnsupportedInvocation)" };
  { source = "apply-patch/src/lib.rs"; line = 359; end_line = 361;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(ApplyPatchFailure::without_delta( \
      ApplyPatchError::ParseError(e), ))" };
  { source = "apply-patch/src/lib.rs"; line = 463; end_line = 463;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(anyhow::Error::from(error))" };
  { source = "apply-patch/src/lib.rs"; line = 551; end_line = 551;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "apply-patch/src/lib.rs"; line = 645; end_line = 645;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "apply-patch/src/lib.rs"; line = 702; end_line = 705;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::InvalidInput, \
      \"path is a directory\", ))" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 58; end_line = 61;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: format!(\"Update file \
      hunk for path '{}' is empty\", path.display()), line_number: \
      hunk_line_number, })" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 68; end_line = 71;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: \"Update hunk does not \
      contain any lines\".to_string(), line_number: self.line_number, })" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 73; end_line = 78;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: format!( \"Unexpected \
      line found in update hunk: '{line}'. Every line should start with ' \
      ' (context line), '+' (added line), or '-' (removed line)\" ), \
      line_number: self.line_number, })" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 89; end_line = 91;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidPatchError( \"apply_patch environment_id \
      cannot be specified more than once\".to_string(), ))" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 95; end_line = 97;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidPatchError( \"apply_patch environment_id \
      cannot be empty\".to_string(), ))" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 167; end_line = 169;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidPatchError( \"The last line of the patch \
      must be '*** End Patch'\".to_string(), ))" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 244; end_line = 249;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: format!( \"Expected \
      update hunk to start with a @@ context marker, got: '{line}'\" ), \
      line_number: self.line_number, })" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 268; end_line = 273;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: format!( \"Unexpected \
      line found in update hunk: '{line}'. Every line should start with ' \
      ' (context line), '+' (added line), or '-' (removed line)\" ), \
      line_number: self.line_number, })" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 295; end_line = 298;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: \"Update hunk does not \
      contain any lines\".to_string(), line_number: self.line_number, })" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 354; end_line = 359;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(InvalidHunkError { message: format!( \"Expected \
      update hunk to start with a @@ context marker, got: '{line}'\" ), \
      line_number: self.line_number, })" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 87; end_line = 89;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::invalid_argument( \"tool definition has an \
      invalid kind\", ))" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 91; end_line = 91;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode session event stream is \
      closed\".to_string())" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 94; end_line = 94;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode session event was \
      cancelled\".to_string())" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 109; end_line = 109;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode session event stream is \
      closed\".to_string())" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 146; end_line = 148;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode session event exceeds the \
      {MAX_FRAME_BYTES}-byte gRPC message limit\" ))" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 115; end_line = 117;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::invalid_argument( \"callback capacity must \
      be positive\", ))" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 201; end_line = 203;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::invalid_argument( \"tool completion is \
      missing its outcome\", ))" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 240; end_line = 240;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode session is closed\"))" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 337; end_line = 337;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode wait was \
      cancelled\"))" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 340; end_line = 340;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode session is closed\"))" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 374; end_line = 374;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(Status::invalid_argument(\"missing code-mode \
      observation ID\"))" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 39; end_line = 39;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode session is closed\"))" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 42; end_line = 44;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::resource_exhausted( \"code-mode session \
      has too many tool subscriptions\", ))" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 109; end_line = 109;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode cell closed before dispatching its \
      tool call\".to_string())" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 136; end_line = 136;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"no code-mode tool subscription matches the \
      requested tool\".to_string())" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 152; end_line = 154;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode tool invocation exceeds the \
      {MAX_FRAME_BYTES}-byte gRPC message limit\" ))" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 168; end_line = 168;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code mode delegate request \
      cancelled\".to_string())" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 171; end_line = 171;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode session closed before dispatching its \
      tool call\".to_string())" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 177; end_line = 177;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"matching code-mode tool subscriptions are \
      unavailable\".to_string())" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 189; end_line = 189;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode cell closed before dispatching its \
      tool call\".to_string())" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 196; end_line = 198;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode tool invocation exceeds the \
      {MAX_FRAME_BYTES}-byte gRPC message limit\" ))" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 226; end_line = 228;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::not_found(format!( \"unknown code-mode \
      tool invocation {invocation_id}\" )))" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 301; end_line = 301;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode session is closed\"))" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 310; end_line = 312;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::already_exists(format!( \"code-mode \
      execution ID `{execution_id}` was reused\" )))" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 334; end_line = 334;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode execution was \
      abandoned\"))" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 337; end_line = 339;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::internal( \"code-mode runtime reused an \
      active cell ID\", ))" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 395; end_line = 395;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode session closed before cell \
      admission\".to_string())" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 398; end_line = 398;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode callback was cancelled before cell \
      admission\".to_string())" };
  { source = "code-mode-host/src/grpc/validation.rs"; line = 18; end_line = 20;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::invalid_argument(format!( \"code-mode \
      {field} must not be empty\" )))" };
  { source = "code-mode-host/src/grpc/validation.rs"; line = 33; end_line = 35;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::invalid_argument(format!( \"code-mode \
      {field} exceeds {maximum} bytes\" )))" };
  { source = "code-mode-host/src/grpc/validation.rs"; line = 50; end_line = 52;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::invalid_argument(format!( \"code-mode tool \
      subscription exceeds {MAX_TOOL_FILTERS} filters\" )))" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 32; end_line = 32;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode session is closed\"))" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 35; end_line = 37;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Status::already_exists(format!( \"code-mode wait \
      ID `{id}` was reused\" )))" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 41; end_line = 41;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(Status::cancelled(\"code-mode wait was \
      cancelled\"))" };
  { source = "code-mode-host/src/grpc_transport.rs"; line = 51; end_line = 51;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StatusCode::HTTP_VERSION_NOT_SUPPORTED)" };
  { source = "code-mode-protocol/src/description.rs"; line = 209; end_line = 211;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"exec expects raw JavaScript source text \
      (non-empty). Provide JS only, optionally with first-line `// @exec: \
      {\\\"yield_time_ms\\\": 10000, \\\"max_output_tokens\\\": \
      1000}`.\".to_string(), )" };
  { source = "code-mode-protocol/src/description.rs"; line = 229; end_line = 231;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"exec pragma must be followed by JavaScript \
      source on subsequent lines\".to_string(), )" };
  { source = "code-mode-protocol/src/description.rs"; line = 236; end_line = 239;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"exec pragma must be a JSON object with \
      supported fields `yield_time_ms` and `max_output_tokens`\" \
      .to_string(), )" };
  { source = "code-mode-protocol/src/description.rs"; line = 255; end_line = 257;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"exec pragma only supports \
      `yield_time_ms` and `max_output_tokens`; got `{key}`\" ))" };
  { source = "code-mode-protocol/src/description.rs"; line = 271; end_line = 273;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"exec pragma field `yield_time_ms` must be a \
      non-negative safe integer\".to_string(), )" };
  { source = "code-mode-protocol/src/description.rs"; line = 280; end_line = 282;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"exec pragma field `max_output_tokens` must be a \
      non-negative safe integer\".to_string(), )" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 202; end_line = 202;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(omission)" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 212; end_line = 212;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"generatedImage output_hint must be a string when \
      provided\".to_string())" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 49; end_line = 49;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"failed to install {name}\"))" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 84; end_line = 84;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"ambiguous binding: {label}\"))" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 209; end_line = 209;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"failed to set ALL_TOOLS name\".to_string())" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 214; end_line = 214;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"failed to set ALL_TOOLS \
      description\".to_string())" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 222; end_line = 222;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"failed to set ALL_TOOLS signature\".to_string())" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 34; end_line = 34;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(value_to_error_text(&mut tc, exception))" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 36; end_line = 36;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(\"unknown code mode exception\".to_string())" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 85; end_line = 88;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(tc .exception() .map(|exception| \
      value_to_error_text(&mut tc, exception)) .unwrap_or_else(|| \
      \"unknown code mode exception\".to_string()))" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 21; end_line = 21;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"setTimeout expects a function \
      callback\".to_string())" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 68; end_line = 68;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"runtime state unavailable\".to_string())" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 96; end_line = 99;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(tc .exception() .map(|exception| \
      value_to_error_text(&mut tc, exception)) .unwrap_or_else(|| \
      \"unknown code mode exception\".to_string()))" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 113; end_line = 113;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"clearTimeout expects a numeric timeout \
      id\".to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 86; end_line = 86;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 91; end_line = 91;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 95; end_line = 95;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 98; end_line = 98;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(INVALID_IMAGE_URL_ERROR.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 101; end_line = 101;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(REMOTE_IMAGE_URL_ERROR.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 104; end_line = 104;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(INVALID_IMAGE_URL_ERROR.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 143; end_line = 143;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 158; end_line = 158;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(expects_message.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 161; end_line = 161;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(expects_message.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 164; end_line = 166;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"{expected_type} only accepts MCP \
      {expected_type} blocks, got \\\"{item_type}\\\"\" ))" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 173; end_line = 173;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"{expected_type} expected MCP \
      {expected_type} data\"))" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 217; end_line = 217;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AUDIO_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 221; end_line = 221;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AUDIO_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 224; end_line = 224;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(INVALID_AUDIO_URL_ERROR.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 227; end_line = 227;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(INVALID_AUDIO_URL_ERROR.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 267; end_line = 267;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AUDIO_HELPER_EXPECTS_MESSAGE.to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 282; end_line = 285;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(tc .exception() .map(|exception| \
      value_to_error_text(&mut tc, exception)) .unwrap_or_else(|| \
      \"unknown code mode exception\".to_string()))" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 296; end_line = 296;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"JavaScript execution terminated\".to_string())" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 322; end_line = 322;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"failed to serialize JavaScript value: reserved \
      JSON object key\".to_string())" };
  { source = "code-mode-runtime/src/service.rs"; line = 140; end_line = 140;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"invalid code-mode catalog revision\".into())" };
  { source = "code-mode-runtime/src/service.rs"; line = 144; end_line = 144;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"unknown code-mode catalog revision\".into())" };
  { source = "code-mode-runtime/src/service.rs"; line = 150; end_line = 150;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"conflicting code-mode catalog revision\".into())" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 85; end_line = 85;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::ShuttingDown)" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 180; end_line = 180;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::ShuttingDown)" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 183; end_line = 183;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::DuplicateCell(cell_id))" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 60; end_line = 60;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other(\"failed to restrict UI \
      globals\"))" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 116; end_line = 116;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::InvalidProgram)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 149; end_line = 149;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ErrorCode::InvalidProgram)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 159; end_line = 159;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::ExecutionFailed)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 192; end_line = 192;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::QuotaExceeded)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 207; end_line = 207;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::QuotaExceeded)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 230; end_line = 230;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ErrorCode::ExecutionFailed)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 268; end_line = 268;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::QuotaExceeded)" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 50; end_line = 50;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::ExecutionFailed)" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 64; end_line = 64;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ErrorCode::ExecutionFailed)" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 67; end_line = 67;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ErrorCode::QuotaExceeded)" };
  { source = "code-mode-runtime/src/ui/mod.rs"; line = 20; end_line = 20;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other(\"sandbox-enabled V8 required\"))" };
  { source = "code-mode-runtime/src/ui/transport.rs"; line = 99; end_line = 99;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other(\"plugin instance closed\"))" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 94; end_line = 94;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other(\"invalid plugin instance ID\"))" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 105; end_line = 108;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"gRPC code-mode tool invocation belongs \
      to session {} instead of {}\", call.session_id, self.id ))" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 114; end_line = 114;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"gRPC code-mode heartbeat carried a tool \
      invocation\".to_string())" };
  { source = "code-mode/src/grpc_session/conversion.rs"; line = 108; end_line = 111;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode tool invocation has invalid \
      kind {}\", call.tool_kind ))" };
  { source = "code-mode/src/grpc_session/deadline.rs"; line = 60; end_line = 60;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"gRPC code-mode session closed\".to_string())" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 223; end_line = 225;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(tonic::Status::invalid_argument( \"session routing \
      token is too long\", ))" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 265; end_line = 265;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"gRPC code-mode session lease omitted its opening \
      event\".into())" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 280; end_line = 282;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"gRPC code-mode host selected \
      {output_truncation:?} output truncation, requested \
      {requested_mode:?}\" ).into())" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 286; end_line = 289;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"gRPC code-mode host changed the session output \
      truncation mode on reconnect\" .into(), )" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 333; end_line = 333;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error.into())" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 479; end_line = 479;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(SHUTDOWN_ERROR.to_string())" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 566; end_line = 566;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"gRPC code-mode host returned an empty \
      {field}\"))" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 569; end_line = 571;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"gRPC code-mode host returned {field} \
      exceeding {maximum} bytes\" ))" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 87; end_line = 87;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode host does not support structured \
      ALL_TOOLS metadata; upgrade the host or disable \
      code_mode_all_tools_schema\".to_string())" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 128; end_line = 130;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode execute request of \
      {encoded_bytes} encoded bytes exceeds the gRPC message limit of \
      {MAX_FRAME_BYTES} bytes\" ))" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 192; end_line = 192;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"gRPC code-mode execution omitted its starting \
      event\".to_string())" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 201; end_line = 201;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 211; end_line = 211;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 237; end_line = 237;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 329; end_line = 332;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"exec cell {} already has an active \
      observer\", request.cell_id ))" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 443; end_line = 443;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "code-mode/src/grpc_session/process_metrics.rs"; line = 33; end_line = 33;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"invalid code-mode process metrics \
      snapshot\".to_string())" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 160; end_line = 164;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(concat!( \"The exec runtime was replaced. Stored \
      values and running cells were lost. \", \"Prior external tool \
      operations may have completed; inspect their results before \
      retrying. \", \"You may continue with a fresh exec call.\", \
      ).into())" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 171; end_line = 171;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(SHUTDOWN_ERROR.into())" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 180; end_line = 180;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(SHUTDOWN_ERROR.into())" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 186; end_line = 186;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(SHUTDOWN_ERROR.into())" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 203; end_line = 203;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(SHUTDOWN_ERROR.into())" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 224; end_line = 224;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(SHUTDOWN_ERROR.into())" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 55; end_line = 57;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode execution changed cell ID \
      from {current} to {cell_id}\" ))" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 130; end_line = 130;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(self.closed_error())" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 142; end_line = 142;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode execution ID was empty or \
      reused\".to_string())" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 194; end_line = 194;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"code-mode execution {execution_id} \
      started twice\"))" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 211; end_line = 213;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode execution {execution_id} was \
      not ready to be claimed\" ))" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 229; end_line = 229;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode tool invocation ID was \
      reused\".to_string())" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 298; end_line = 298;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"code-mode notification call ID does not match \
      its execution\".to_string())" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 363; end_line = 366;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"code-mode host returned an invalid \
      closure for cell {}\", closed.cell_id ))" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 431; end_line = 431;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"code-mode host reused active cell ID \
      {cell_id}\"))" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 96; end_line = 96;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"gRPC code-mode host URL must use http or \
      https\".to_string())" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 99; end_line = 99;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"gRPC code-mode host URL must not include \
      credentials\".to_string())" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 102; end_line = 105;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"gRPC code-mode host URL must not include a \
      path, query, or fragment\" .to_string(), )" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 109; end_line = 111;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(de::Error::custom(format!( \"JSON-RPC message \
      exceeds the limit of {MAX_JSONRPC_VALUE_NODES} JSON values\" )))" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 222; end_line = 224;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(de::Error::custom(format!( \"duplicate JSON object \
      key `{key}`\" )))" };
  { source = "execpolicy/src/amend.rs"; line = 70; end_line = 70;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AmendError::EmptyPrefix)" };
  { source = "execpolicy/src/amend.rs"; line = 97; end_line = 99;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AmendError::InvalidNetworkRule( \"justification \
      cannot be empty\".to_string(), ))" };
  { source = "execpolicy/src/amend.rs"; line = 110; end_line = 112;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AmendError::InvalidNetworkRule( \"prompt-user is \
      only supported in managed command rules\".to_string(), ))" };
  { source = "execpolicy/src/amend.rs"; line = 142; end_line = 145;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AmendError::CreatePolicyDir { dir: \
      dir.to_path_buf(), source, })" };
  { source = "execpolicy/src/parser.rs"; line = 227; end_line = 229;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule(format!( \"host_executable \
      paths must be absolute (got {raw})\" )))" };
  { source = "execpolicy/src/parser.rs"; line = 238; end_line = 240;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule( \"host_executable name cannot \
      be empty\".to_string(), ))" };
  { source = "execpolicy/src/parser.rs"; line = 247; end_line = 249;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule(format!( \"host_executable name \
      must be a bare executable name (got {name})\" )))" };
  { source = "execpolicy/src/parser.rs"; line = 350; end_line = 350;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule(\"justification cannot be \
      empty\".to_string()).into())" };
  { source = "execpolicy/src/parser.rs"; line = 409; end_line = 409;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule(\"justification cannot be \
      empty\".to_string()).into())" };
  { source = "execpolicy/src/parser.rs"; line = 442; end_line = 445;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule(format!( \"host_executable path \
      `{raw}` must have basename `{name}`\" )) .into())" };
  { source = "execpolicy/src/parser.rs"; line = 448; end_line = 451;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(Error::InvalidRule(format!( \"host_executable path \
      `{raw}` must have basename `{name}`\" )) .into())" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 54; end_line = 54;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err)" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 68; end_line = 68;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err)" };
  { source = "ext/goal/src/api.rs"; line = 206; end_line = 208;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(GoalServiceError::InvalidRequest(format!( \"cannot \
      update goal for thread {thread_id}: no goal exists\" )))" };
  { source = "ext/goal/src/tool.rs"; line = 182; end_line = 184;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"Goal tools \
      require a persistent thread.\".to_string(), ))" };
  { source = "ext/goal/src/tool.rs"; line = 280; end_line = 283;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"update_goal \
      can only mark the existing goal complete, blocked, or paused at the \
      user's explicit request; resume, budget-limited, and usage-limited \
      status changes are controlled by the user or system\" .to_string(), \
      ))" };
  { source = "ext/goal/src/tool.rs"; line = 458; end_line = 458;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"goal budgets must be positive when \
      provided\".to_string())" };
  { source = "ext/goal/src/tool.rs"; line = 464; end_line = 466;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"goal token budget {value} exceeds the \
      maximum allowed goal token budget of {max_goal_token_budget}\" ))" };
  { source = "file-system/src/local_logs.rs"; line = 66; end_line = 69;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::NotFound, \"log \
      directory changed during initialization\", ))" };
  { source = "git-utils/src/apply.rs"; line = 138; end_line = 142;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other(format!( \"not a git repository \
      (exit {}): {}\", code, String::from_utf8_lossy(&out.stderr) )))" };
  { source = "git-utils/src/baseline.rs"; line = 138; end_line = 138;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err.into())" };
  { source = "git-utils/src/baseline.rs"; line = 170; end_line = 170;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err.into())" };
  { source = "git-utils/src/baseline.rs"; line = 176; end_line = 176;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err.into())" };
  { source = "git-utils/src/branch.rs"; line = 90; end_line = 90;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(other)" };
  { source = "git-utils/src/branch.rs"; line = 105; end_line = 105;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(other)" };
  { source = "git-utils/src/operations.rs"; line = 154; end_line = 158;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(GitToolingError::GitCommand { command: \
      command_string, status: output.status, stderr, })" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 134; end_line = 134;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 141; end_line = 141;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 165; end_line = 168;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(std::io::Error::new( ErrorKind::UnexpectedEof, \
      \"PowerShell parser closed stdout\", ))" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 176; end_line = 182;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(std::io::Error::new( ErrorKind::InvalidData, \
      format!( \"PowerShell parser returned response id {} for request \
      {}\", response.id, request.id ), ))" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 25; end_line = 25;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"PowerShell Unicode syntax alias\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 45; end_line = 45;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"tree contains ERROR or missing \
      nodes\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 48; end_line = 48;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"requires directives can execute before command \
      lowering\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 51; end_line = 51;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"unrecognized named node: {kind}\"))" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 56; end_line = 56;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"no literal command nodes\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 69; end_line = 69;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"source outside literal command \
      nodes\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 76; end_line = 76;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"using declarations require the PowerShell AST \
      oracle\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 82; end_line = 82;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"empty lowered command or word\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 334; end_line = 334;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"adjacent/concatenated command \
      elements\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 337; end_line = 337;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"empty word\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 346; end_line = 346;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"command lowered to no words\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 375; end_line = 375;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(\"expandable string contains variable \
      syntax\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 382; end_line = 382;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"PowerShell-version-dependent \
      escape\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 385; end_line = 385;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"PowerShell Unicode escape\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 423; end_line = 423;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"PowerShell-version-dependent \
      escape\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 430; end_line = 430;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"dynamic or structural bare character: \
      {ch:?}\"))" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 436; end_line = 436;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"empty bare word\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 466; end_line = 466;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"attached PowerShell parameter \
      value\".to_string())" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 474; end_line = 474;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"non-canonical numeric-leading bare \
      word\".to_string())" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 218; end_line = 222;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(IndirectNamespacePrefixConflict { namespace: \
      namespace.to_owned(), first_source: entry.get().1.clone(), \
      second_source: source, })" };
  { source = "tools/src/json_schema.rs"; line = 62; end_line = 62;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"schema must declare an object type\")" };
  { source = "tools/src/json_schema.rs"; line = 125; end_line = 125;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(singleton_null_schema_error())" };
  { source = "tools/src/json_schema.rs"; line = 129; end_line = 131;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(serde::de::Error::custom( \"tool schema discarded \
      encryption markers\", ))" };
  { source = "tools/src/json_schema.rs"; line = 136; end_line = 138;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(serde::de::Error::custom(format!( \"encrypted tool \
      parameters exceed the {max_bytes}-byte schema budget\" )))" };
  { source = "tools/src/responses_api.rs"; line = 145; end_line = 147;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(serde::de::Error::custom( \"encrypted MCP tool \
      parameters exceed the plugin tool size limit\", ))" };
  { source = "tools/src/tool_call.rs"; line = 134; end_line = 136;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(FunctionCallError::RespondToModel( \"file path \
      contains a null byte\".into(), ))" };
]
