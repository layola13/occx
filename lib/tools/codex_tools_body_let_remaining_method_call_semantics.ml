(* Completeness deepening round 78 (2026-12-26, tools
   line): body-level remaining method-call let
   bindings -- the method-call forms the earlier
   receiver, pattern and zero-argument partitions
   deferred: [let <pattern> =
   <receiver>.<method>(<args>);] and its fallible
   form [<receiver>.<method>(<args>)?;], 441
   occurrences in all (see
   codex_body_let_remaining_method_call_semantics
   for the census definition, the 64,250
   primary-lens total and the shared semantic core).
   This module bodies remaining crates 206 (shell-command 82, git-utils 45, code-mode-host 18, ext/goal 13, code-mode-runtime 11, apply-patch 11, code-mode 7, tools 7, file-search 3, file-system 3, file-watcher 2, code-mode-protocol 2, exec-server-protocol 2) occurrences
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind, context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let
   them swallow code), in source order.  ococ
   overlap: OCaml method invocation is object
   dispatch with no Rust receiver-resolution or [?]
   propagation surface to reuse; registered only, no
   replacement.  *)

open Codex_body_let_remaining_method_call_semantics

let bodied_occurrences = 206

let all_occurrences : remaining_method_call_let list =
  [
    { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 500;
      end_line = 502;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let dropped_observation = harness .handle \
      .observe(ObserveMode::YieldAfter(Duration::from_secs(60)));" };
    { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 566;
      end_line = 566;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let dropped_observation = \
      harness.handle.observe(ObserveMode::PendingFrontier);" };
    { source = "code-mode-runtime/src/runtime/audio.rs"; line = 9;
      end_line = 9;
      pattern_kind = "tuple";
      context = "block-head";
      terminator = "semicolon";
      text = "let (metadata, payload) = audio_url.split_once(',')?;" };
    { source = "code-mode-runtime/src/runtime/audio.rs"; line = 18;
      end_line = 18;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let bytes = BASE64_STANDARD.decode(payload).ok()?;" };
    { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 142;
      end_line = 142;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let detail_override = (args.length() > 1).then(|| args.get(1));" };
    { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 82;
      end_line = 82;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let structured = result.field(\"structuredContent\")?;" };
    { source = "code-mode-runtime/src/runtime/value.rs"; line = 333;
      end_line = 333;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let json = serde_json::to_string(value).ok()?;" };
    { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 39;
      end_line = 65;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let thread = std::thread::Builder::new() \
      .name(\"ui-plugin-watchdog\".into()) .spawn(move || { let (lock, \
      changed) = &*shared; let mut state = lock .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); while \
      !state.stopped { if let Some(active) = &mut state.active && \
      !active.terminated { let remaining = \
      active.deadline.saturating_duration_since(Instant::now()); if \
      remaining.is_zero() { active.handle.terminate_execution(); \
      active.terminated = true; } else { (state, _) = changed \
      .wait_timeout(state, remaining) \
      .unwrap_or_else(std::sync::PoisonError::into_inner); continue; } } \
      state = changed .wait(state) \
      .unwrap_or_else(std::sync::PoisonError::into_inner); } })?;" };
    { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 50;
      end_line = 50;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let remaining = \
      active.deadline.saturating_duration_since(Instant::now());" };
    { source = "code-mode-runtime/src/ui/workers.rs"; line = 206;
      end_line = 206;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let was_closed = instance.closed.swap(true, Ordering::AcqRel);" };
    { source = "code-mode-runtime/src/ui/workers.rs"; line = 207;
      end_line = 210;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let error = (!was_closed).then_some(RuntimeMessage::Error { code: \
      ErrorCode::ExecutionFailed, script_error: None, });" };
    { source = "code-mode-host/src/grpc/mod.rs"; line = 175;
      end_line = 175;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let calls = session.subscribe(request.tool_names)?;" };
    { source = "code-mode-host/src/grpc/mod.rs"; line = 233;
      end_line = 233;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let yield_signal = session.reserve_execution(&execution_id)?;" };
    { source = "code-mode-host/src/grpc/routing.rs"; line = 239;
      end_line = 244;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let pending = self .state .lock() \
      .unwrap_or_else(PoisonError::into_inner) .pending_invocations \
      .remove(&invocation_id);" };
    { source = "code-mode-host/src/grpc/session.rs"; line = 347;
      end_line = 347;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let closed = state.pending_closures.remove(&cell_id);" };
    { source = "code-mode-host/src/main.rs"; line = 51;
      end_line = 53;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let otel = trace_exporter_endpoint .map(build_trace_provider) \
      .transpose()?;" };
    { source = "code-mode-host/tests/grpc.rs"; line = 1345;
      end_line = 1347;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let listen_url = original .endpoint .replacen(\"http://\", \
      \"grpc://\", 1);" };
    { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 13;
      end_line = 19;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let proxy_response = axum::http::Response::builder() \
      .status(StatusCode::SERVICE_UNAVAILABLE) .header( \
      axum::http::header::CONTENT_TYPE, \"text/plain; charset=utf-8\", ) \
      .body(\"no healthy upstream\")?;" };
    { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 24;
      end_line = 27;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let html_proxy_response = axum::http::Response::builder() \
      .status(StatusCode::SERVICE_UNAVAILABLE) \
      .header(axum::http::header::CONTENT_TYPE, \"text/html\") \
      .body(\"<html>no healthy upstream</html>\")?;" };
    { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 80;
      end_line = 80;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let address = listener.local_addr()?;" };
    { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 118;
      end_line = 118;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let address = listener.local_addr()?;" };
    { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 224;
      end_line = 224;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let address = listener.local_addr()?;" };
    { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 49;
      end_line = 49;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let address = listener.local_addr()?;" };
    { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 128;
      end_line = 128;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let address = listener.local_addr()?;" };
    { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 159;
      end_line = 161;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let runtime = tokio::runtime::Builder::new_current_thread() \
      .enable_all() .build()?;" };
    { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 173;
      end_line = 173;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let address = listener.local_addr()?;" };
    { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 200;
      end_line = 207;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut child = std::process::Command::new(std::env::current_exe()?) \
      .args([ \"--exact\", \
      \"process_metrics_tests::stuck_collector_does_not_block_runtime_shutdown\", \
      \"--nocapture\", ]) .env(CHILD_ENV, &shutdown_marker) .spawn()?;" };
    { source = "code-mode-host/tests/ui_sandbox.rs"; line = 8;
      end_line = 10;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = codex_utils_process::background_command(&program) \
      .args(arguments) .output()?;" };
    { source = "code-mode-host/tests/ui_sandbox.rs"; line = 20;
      end_line = 22;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = codex_utils_process::background_command(&program) \
      .args(arguments) .output()?;" };
    { source = "shell-command/src/bash.rs"; line = 168;
      end_line = 168;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let word_node = child.named_child(0)?;" };
    { source = "shell-command/src/bash.rs"; line = 285;
      end_line = 285;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let raw = node.utf8_text(src.as_bytes()).ok()?;" };
    { source = "shell-command/src/bash.rs"; line = 306;
      end_line = 306;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let raw_string = node.utf8_text(src.as_bytes()).ok()?;" };
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 113;
      end_line = 116;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let name = raw .rsplit(['/', '\\\\']) .next() .filter(|name| \
      !name.is_empty())?;" };
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 198;
      end_line = 200;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let action = command .get(action_index) .filter(|action| \
      !action.starts_with('-'))?;" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 129;
      end_line = 129;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut child = command.spawn()?;" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 277;
      end_line = 277;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let powershell = which::which(\"powershell.exe\").ok()?;" };
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 404;
      end_line = 407;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let name = exe .rsplit(['/', '\\\\']) .next() .filter(|name| \
      !name.is_empty())?;" };
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 452;
      end_line = 452;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let script = args.get(idx + 1)?;" };
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 466;
      end_line = 466;
      pattern_kind = "tuple";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let (_, script) = arg.split_once(':')?;" };
    { source = "shell-command/src/parse_command.rs"; line = 1764;
      end_line = 1764;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let first = operands.next()?;" };
    { source = "shell-command/src/shell_detect.rs"; line = 138;
      end_line = 138;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let new_len = buffer.len().checked_mul(2)?;" };
    { source = "shell-command/src/shell_detect.rs"; line = 319;
      end_line = 322;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let shell_path = \
      get_windows_sandbox_compatible_powershell_path(\"pwsh\", \
      PWSH_FALLBACK_PATHS) .or_else(|| { \
      get_windows_sandbox_compatible_powershell_path(\"powershell\", \
      POWERSHELL_FALLBACK_PATHS) })?;" };
    { source = "shell-command/src/shell_snapshot_capture.rs"; line = 327;
      end_line = 329;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let start = state .windows(marker.len()) .position(|part| part == \
      marker)?;" };
    { source = "shell-command/src/shell_snapshot_capture.rs"; line = 342;
      end_line = 342;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let equals = entry.iter().position(|byte| *byte == b'=')?;" };
    { source = "shell-command/src/shell_snapshot_capture.rs"; line = 458;
      end_line = 458;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let boundary = remaining.iter().position(|byte| *byte == 0)?;" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 110;
      end_line = 112;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let dummy = discovered .get(*credential_key) .filter(|dummy| \
      !dummy.is_empty())?;" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 114;
      end_line = 121;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let allowed_key = allowed_brokered_keys .iter() .find(|allowed_key| \
      allowed_key.as_str() == *credential_key) .or_else(|| { \
      allowed_brokered_keys.iter().find(|allowed_key| { \
      real_credential_value(allowed_key) == Some(real) }) })?;" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 186;
      end_line = 186;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let value = allowed.get(key)?;" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 231;
      end_line = 231;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let scalar = array.values.join(array.separator.as_slice());" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 144;
      end_line = 144;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let parent = node.parent()?;" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 146;
      end_line = 150;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let delimiter = parent .named_children(&mut cursor) .find(|child| \
      child.kind() == \"heredoc_start\")? .utf8_text(script.as_bytes()) \
      .ok()?;" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 314;
      end_line = 314;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let text = piece.utf8_text(script.as_bytes()).ok()?;" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 417;
      end_line = 417;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let content = piece.utf8_text(script.as_bytes()).ok()?;" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 507;
      end_line = 507;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let text = node.utf8_text(script.as_bytes()).ok()?;" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 547;
      end_line = 547;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let body = raw.strip_prefix(\"$'\")?;" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 548;
      end_line = 551;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let body = body.strip_suffix('\\'').or_else(|| { (shell_type == \
      ShellType::Bash).then_some(body) })?;" };
    { source = "shell-command/src/shell_snapshot_restore.rs"; line = 17;
      end_line = 17;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let key = \
      copy_key.strip_prefix(SNAPSHOT_BROKERED_VALUE_ENV_PREFIX)?;" };
    { source = "shell-command/src/shell_snapshot_restore.rs"; line = 39;
      end_line = 39;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let key = \
      marker_key.strip_prefix(SNAPSHOT_BROKERED_UNSET_ENV_PREFIX)?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 83;
      end_line = 91;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-c\", &format!(\"readonly \
      CODEX_THREAD_ID; {script}\")]) .env_clear() .env(\"HOME\", \
      dir.path()) .env(\"PATH\", \"/usr/bin:/bin\") \
      .env(\"CODEX_THREAD_ID\", \"capture-thread\") \
      .env(\"CODEX_TOOL_CALL_ID\", \"profile-call\") .env(\"APP_SETTING\", \
      \"value\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 143;
      end_line = 150;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(shell) .args([\"-c\", \"set -e; . \
      \\\"$1\\\"; printf '%s|%s|%s' \\\"$CODEX_THREAD_ID\\\" \
      \\\"$CODEX_TOOL_CALL_ID\\\" \\\"$APP_SETTING\\\"\", \"replay\"]) \
      .arg(&path) .env_clear() .env(\"PATH\", \"/usr/bin:/bin\") \
      .env(\"CODEX_THREAD_ID\", \"current-thread\") \
      .env(\"CODEX_TOOL_CALL_ID\", \"current-call\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 164;
      end_line = 172;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/bash\") .arg(\"-c\") \
      .arg(snapshot_script(ShellType::Bash).expect(\"bash supports \
      snapshots\")) .env(\"BASH_ENV\", \"/dev/null\") .env(\"VALID_NAME\", \
      \"ok\") .env(\"PWD\", \"/tmp/stale\") \
      .env(\"NEXTEST_BIN_EXE_codex-write-config-schema\", \
      \"/path/to/bin\") .env(\"BAD-NAME\", \"broken\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 188;
      end_line = 193;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/bash\") .arg(\"-c\") \
      .arg(snapshot_script(ShellType::Bash).expect(\"bash supports \
      snapshots\")) .env(\"BASH_ENV\", \"/dev/null\") \
      .env(\"MULTILINE_CERT\", multiline_cert) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 207;
      end_line = 213;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let validate = Command::new(\"/bin/bash\") .arg(\"-c\") .arg(\"set \
      -e; . \\\"$1\\\"\") .arg(\"bash\") .arg(&snapshot_path) \
      .env(\"BASH_ENV\", \"/dev/null\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 298;
      end_line = 301;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let captured = Command::new(shell) .args([\"-uc\", \
      &format!(\"{setup}\\n{script}\")]) .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 307;
      end_line = 315;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let restored = Command::new(shell) .args([ \"-c\", \"unset PATH; . \
      \\\"$1\\\"; printf '%s:%s' \\\"${PATH+x}\\\" \\\"${PATH-}\\\"\", \
      \"snapshot\", ]) .arg(&snapshot_path) .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 329;
      end_line = 333;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/sh\") .arg(\"-uc\") .arg(&script) \
      .env(\"ENV\", \"$MISSING\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 385;
      end_line = 390;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/sh\") .arg(\"-uc\") .arg(&script) \
      .env(\"ENV\", &env_value) .envs(expansion_env) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 417;
      end_line = 417;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let output = command.output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 431;
      end_line = 435;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/sh\") .arg(\"-uc\") .arg(&script) \
      .env(\"ENV\", injected_env) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 494;
      end_line = 499;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let captured = Command::new(shell) .args([\"-c\", &capture]) \
      .env_clear() .envs(&original) .env(\"PATH\", \"/usr/bin:/bin\") \
      .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 515;
      end_line = 519;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replayed = Command::new(shell) .args([\"-c\", \". \\\"$1\\\"; \
      printf '%s\\\\n' \\\"${APP_SETTING-unset}\\\"; \
      APP_SETTING=production; /usr/bin/printenv APP_SETTING; \
      NOT_A_REAL_VARIABLE=unexpected; /usr/bin/printenv \
      NOT_A_REAL_VARIABLE\", \"snapshot\"]) .arg(&raw_path) .env_clear() \
      .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 545;
      end_line = 549;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replayed = Command::new(shell) .args([\"-c\", \". \\\"$1\\\"; \
      printf '%s\\\\0%s\\\\0%s\\\\0%s\\\\0%s\\\\0%s' \\\"$APP_SCRIPT\\\" \
      \\\"${EXCLUDED_SCRIPT-unset}\\\" \\\"$ZZZ_AFTER\\\" \\\"$name\\\" \
      \\\"$value\\\" \\\"$escaped\\\"; if command -v emit_source \
      >/dev/null; then emit_source; fi; APP_SETTING=production; \
      EXCLUDED_SETTING=denied; /usr/bin/printenv APP_SETTING; \
      /usr/bin/printenv EXCLUDED_SETTING || :\", \"snapshot\"]) \
      .arg(&path) .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 618;
      end_line = 623;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let captured = Command::new(\"/bin/zsh\") .args([\"-fc\", &setup]) \
      .env_clear() .env(\"VENDOR_PASSWORD\", captured_credential) \
      .env(\"PATH\", \"/usr/bin:/bin\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 664;
      end_line = 669;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let replayed = Command::new(\"/bin/zsh\") .args([\"-fc\", \"set -e; \
      . \\\"$1\\\"; printf '%s\\\\0' \\\"$SERVICE_URLS\\\" \
      \\\"${service_urls[@]}\\\" \\\"$options[rcquotes]\\\"\", \
      \"snapshot\"]) .arg(&path) .env_clear() .env(\"VENDOR_PASSWORD\", \
      live) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 671;
      end_line = 671;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let scalar = original[\"SERVICE_URLS\"].replace(captured_credential, \
      live);" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 696;
      end_line = 706;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let captured = Command::new(\"/bin/zsh\") .args([ \"-fc\", &format!( \
      \"export {flags} SERVICE_URLS service_urls=( '' \
      \\\"$VENDOR_PASSWORD\\\" '' plain plain '' ) {separator}\\nunset \
      VENDOR_PASSWORD\\n{script}\" ), ]) .env_clear() \
      .env(\"VENDOR_PASSWORD\", real) .env(\"PATH\", \"/usr/bin:/bin\") \
      .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 772;
      end_line = 772;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let output = command.output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 842;
      end_line = 845;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let native = Command::new(\"/bin/zsh\") .args([\"-fc\", &script]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 902;
      end_line = 906;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-c\", &format!(\"alias \
      helper=\\\"$ALIAS_VALUE\\\"; {aliases}\")]) .env_clear() \
      .env(\"ALIAS_VALUE\", &value) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 936;
      end_line = 939;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let replay = Command::new(shell) .args([\"-fc\", \
      &format!(\"{snapshot}\\nprint -rn -- $aliases[helper]\")]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1002;
      end_line = 1005;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-fc\", &capture]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1029;
      end_line = 1035;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let replay = Command::new(shell) .args([ \"-fc\", \
      &format!(\"{setup}\\n{snapshot}\\nhelper\\neval captured\"), ]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1169;
      end_line = 1174;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let capture = Command::new(shell) .arg0(\"sh\") .args([\"-c\", \
      &format!(\"{setup}\\n{script}\")]) .env_clear() .env(\"PATH\", \
      \"/usr/bin:/bin\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1205;
      end_line = 1209;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let replay = Command::new(shell) .arg0(\"sh\") .args([\"-c\", \
      &format!(\"{snapshot}\\nprintf '%s' \\\"${{TEMPLATE-}}\\\"\")]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1210;
      end_line = 1214;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let control = Command::new(shell) .arg0(\"sh\") .args([\"-c\", \
      &format!(\"{setup}\\nprintf '%s' \\\"${{TEMPLATE-}}\\\"\")]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1285;
      end_line = 1288;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let native = Command::new(shell) .args([\"-fc\", &body]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1305;
      end_line = 1309;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-fc\", &capture]) \
      .env_clear() .env(\"ALIAS_VALUE\", &body) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1343;
      end_line = 1346;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(shell) .args([\"-fc\", \
      &format!(\"{setup}{snapshot}\\neval helper\")]) .env_clear() \
      .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1380;
      end_line = 1386;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/zsh\") .args([\"-fc\", &format!(\". \
      \\\"$1\\\"\\n{script}\"), \"snapshot\"]) .arg(startup) .env_clear() \
      .envs(&original) .env(\"HOME\", dir.path()) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1412;
      end_line = 1417;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(\"/bin/zsh\") .args([\"-fc\", \". \
      \\\"$1\\\"; helper\", \"snapshot\"]) .arg(path) .env_clear() \
      .envs(&allowed) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1450;
      end_line = 1455;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/zsh\") .args([\"-fc\", &format!(\". \
      \\\"$1\\\"\\n{script}\"), \"snapshot\"]) .arg(startup_path) \
      .env_clear() .env(\"HOME\", dir.path()) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1460;
      end_line = 1464;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(\"/bin/zsh\") .args([\"-fc\", \". \
      \\\"$1\\\"; eval helper\", \"snapshot\"]) .arg(path) .env_clear() \
      .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1499;
      end_line = 1508;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/zsh\") .args([ \"-fc\", \
      &format!(\"{option}\\n{alias}\\nunset ALIAS_VALUE\\n{script}\"), ]) \
      .env_clear() .envs(&original) .env(\"HOME\", dir.path()) \
      .env(\"ALIAS_VALUE\", value) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1538;
      end_line = 1547;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(\"/bin/zsh\") .args([ \"-fc\", \". \
      \\\"$1\\\"; eval helper; printf '\\\\n%s\\\\n' $options[rcquotes]\", \
      \"snapshot\", ]) .arg(path) .env_clear() .envs(&allowed) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1669;
      end_line = 1673;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-c\", &script]) \
      .env_clear() .env(\"ALIAS_VALUE\", body) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1698;
      end_line = 1702;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(shell) .args([\"-c\", replay_command, \
      \"snapshot\"]) .args([&path, &invocation, &inner_invocation]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1708;
      end_line = 1712;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let native = Command::new(shell) .args([\"-c\", &native_command, \
      \"native\"]) .arg(&inner_invocation) .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1739;
      end_line = 1748;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/bash\") .arg(\"-c\") .arg( \
      snapshot_capture_script(ShellType::Bash, CAPTURE_ALL).expect(\"bash \
      supports snapshots\"), ) .env_clear() .env(\"HOME\", dir.path()) \
      .env(\"PATH\", \"/usr/bin:/bin\") .env(\"BASH_ENV\", &startup) \
      .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1805;
      end_line = 1814;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/zsh\") .args([ \"-fc\", &format!( \
      \"export -UT AUTH_HEADER auth_header=(\\\"Bearer $GH_TOKEN\\\" \
      plain) '|'\\n{unset_source}\\n{script}\" ), ]) .env_clear() \
      .env(\"GH_TOKEN\", real) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1875;
      end_line = 1879;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/zsh\") .args([\"-fc\", \
      &format!(\"set -e; {setup}\\n{inspect}\")]) .env_clear() \
      .env(\"AUTH_HEADER\", replacement) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2013;
      end_line = 2016;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(\"/bin/bash\") .args([\"-c\", \
      &format!(\"{snapshot}\\nprintf '%s' \\\"$AUTH_HEADER\\\"\")]) \
      .env_clear() .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2080;
      end_line = 2087;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(\"/bin/bash\") .args([ \"-c\", \
      &format!(\"{snapshot}\\nprintf '%s\\\\n%s' \\\"$AUTH_HEADER\\\" \
      \\\"$READONLY_HEADER\\\"\"), ]) .env_clear() \
      .env(\"VENDOR_PASSWORD\", real) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2095;
      end_line = 2100;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let capture_output = Command::new(\"/bin/zsh\") .args([\"-fc\", \
      &format!(\"readonly READONLY_HEADER\\n{script}\")]) .env_clear() \
      .envs(&original) .env(\"PATH\", \"/usr/bin:/bin\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2124;
      end_line = 2129;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let replay = Command::new(\"/bin/zsh\") .args([\"-fc\", \
      &format!(\"readonly READONLY_HEADER\\n{snapshot}\\n[[ \
      $parameters[READONLY_HEADER] == *readonly* ]] || exit 1\\nprintf \
      '%s' \\\"$READONLY_HEADER\\\"\")]) .env_clear() \
      .env(\"VENDOR_PASSWORD\", real) .env(\"READONLY_HEADER\", \
      format!(\"Bearer {real}\")) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2180;
      end_line = 2187;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let snapshot = Command::new(\"/bin/zsh\") .arg(\"-f\") .arg(\"-c\") \
      .arg(snapshot_script(ShellType::Zsh).expect(\"zsh supports \
      snapshots\")) .env_clear() .env(\"PATH\", \"/usr/bin:/bin\") \
      .env(\"ZDOTDIR\", dir.path()) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2194;
      end_line = 2202;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let restored = Command::new(\"/bin/zsh\") .arg(\"-f\") .arg(\"-c\") \
      .arg(\"set -e; . \\\"$1\\\"; print -r -- \\\"$PATH\\\"\") \
      .arg(\"zsh\") .arg(&snapshot_path) .env_clear() .env(\"PATH\", \
      \"/usr/bin:/bin\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2217;
      end_line = 2224;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let readonly_snapshot = Command::new(\"/bin/zsh\") .arg(\"-f\") \
      .arg(\"-c\") .arg(snapshot_script(ShellType::Zsh).expect(\"zsh \
      supports snapshots\")) .env_clear() .env(\"PATH\", \
      \"/usr/bin:/bin\") .env(\"ZDOTDIR\", dir.path()) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2232;
      end_line = 2240;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let readonly_restored = Command::new(\"/bin/zsh\") .arg(\"-f\") \
      .arg(\"-c\") .arg(\"set -e; . \\\"$1\\\"; export \
      PATH='/codex-path':\\\"$PATH\\\"; print -r -- \\\"$PATH\\\"\") \
      .arg(\"zsh\") .arg(&snapshot_path) .env_clear() .env(\"PATH\", \
      \"/usr/bin:/bin\") .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2265;
      end_line = 2265;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let source_only = !snapshot.contains('\\0');" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2333;
      end_line = 2335;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-c\", \
      &format!(\"{setup}{shadow}{capture}\")]) .output()?;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2347;
      end_line = 2350;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = Command::new(shell) .args([\"-c\", &command, \
      \"snapshot-test\"]) .arg(&path) .output()?;" };
    { source = "git-utils/src/apply.rs"; line = 135;
      end_line = 135;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let out = command.output()?;" };
    { source = "git-utils/src/apply.rs"; line = 161;
      end_line = 161;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let out = cmd.current_dir(cwd).output()?;" };
    { source = "git-utils/src/apply.rs"; line = 342;
      end_line = 342;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let out = cmd.current_dir(git_root).output()?;" };
    { source = "git-utils/src/baseline.rs"; line = 145;
      end_line = 150;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let lock = fs::File::options() .read(true) .write(true) \
      .create(true) .truncate(false) \
      .open(control.join(\"codex-baseline.lock\"))?;" };
    { source = "git-utils/src/baseline.rs"; line = 191;
      end_line = 197;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let repo = gix::ThreadSafeRepository::init_opts( root, \
      gix::create::Kind::WithWorktree, gix::create::Options::default(), \
      baseline_open_options(), )? .to_thread_local();" };
    { source = "git-utils/src/baseline.rs"; line = 239;
      end_line = 239;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut repo = \
      baseline_open_options().open(root)?.to_thread_local();" };
    { source = "git-utils/src/baseline.rs"; line = 283;
      end_line = 283;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let file_type = entry.file_type()?;" };
    { source = "git-utils/src/baseline.rs"; line = 301;
      end_line = 304;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let oid = repo .write_blob(bytes) .with_context(|| format!(\"write \
      blob {}\", path.display()))? .detach();" };
    { source = "git-utils/src/baseline.rs"; line = 313;
      end_line = 316;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let oid = repo .write_blob(path_to_bytes(&target)) .with_context(|| \
      format!(\"write symlink blob {}\", path.display()))? .detach();" };
    { source = "git-utils/src/baseline.rs"; line = 383;
      end_line = 383;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let file_type = entry.file_type()?;" };
    { source = "git-utils/src/baseline.rs"; line = 416;
      end_line = 416;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let metadata = file.metadata()?;" };
    { source = "git-utils/src/baseline.rs"; line = 550;
      end_line = 550;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut blob = repo.find_blob(entry.oid)?;" };
    { source = "git-utils/src/baseline_recovery_tests.rs"; line = 40;
      end_line = 49;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut child = \
      codex_utils_process::background_command(std::env::current_exe()?) \
      .args([ \"--exact\", \
      \"baseline::recovery_tests::concurrent_operations_share_the_workspace_lock\", \
      \"--nocapture\", ]) .env(CHILD_ROOT, root) .stdin(Stdio::piped()) \
      .stdout(Stdio::piped()) .spawn()?;" };
    { source = "git-utils/src/baseline_recovery_tests.rs"; line = 57;
      end_line = 60;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let lock = fs::File::options() .read(true) .write(true) \
      .open(baseline_control(root).join(\"codex-baseline.lock\"))?;" };
    { source = "git-utils/src/git_process.rs"; line = 44;
      end_line = 44;
      pattern_kind = "tuple";
      context = "after-close-bracket";
      terminator = "semicolon";
      text = "let (child, job) = \
      JobObject::spawn_running_background(command).ok()?;" };
    { source = "git-utils/src/git_process.rs"; line = 46;
      end_line = 46;
      pattern_kind = "ident";
      context = "after-close-bracket";
      terminator = "semicolon";
      text = "let child = command.spawn().ok()?;" };
    { source = "git-utils/src/info.rs"; line = 110;
      end_line = 110;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut lines = head.stdout.split(|byte| *byte == b'\\n');" };
    { source = "git-utils/src/info.rs"; line = 179;
      end_line = 179;
      pattern_kind = "tuple";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let (host_part, path) = url.split_once('/')?;" };
    { source = "git-utils/src/info.rs"; line = 195;
      end_line = 195;
      pattern_kind = "tuple";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let (host_part, path) = rest.split_once('/')?;" };
    { source = "git-utils/src/info.rs"; line = 208;
      end_line = 208;
      pattern_kind = "tuple";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let (host_part, path) = remote.split_once(':')?;" };
    { source = "git-utils/src/info.rs"; line = 290;
      end_line = 290;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let limit_arg = (limit > 0).then(|| limit.to_string());" };
    { source = "git-utils/src/info/remotes.rs"; line = 148;
      end_line = 148;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let url = lines.next()?;" };
    { source = "git-utils/src/info/remotes.rs"; line = 152;
      end_line = 152;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let url = SanitizedGitUrl::try_from(url.trim_start()).ok()?;" };
    { source = "git-utils/src/operations.rs"; line = 15;
      end_line = 15;
      pattern_kind = "tuple";
      context = "block-head";
      terminator = "semicolon";
      text = "let (bytes, consumed) = gix::quote::ansi_c::undo(line.into()).ok()?;" };
    { source = "git-utils/src/operations.rs"; line = 151;
      end_line = 151;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let output = command.output()?;" };
    { source = "git-utils/src/trust.rs"; line = 130;
      end_line = 130;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let dot_git = candidate.join(\".git\")?;" };
    { source = "git-utils/src/trust.rs"; line = 156;
      end_line = 156;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let dot_git_uri = repo_root.join(\".git\")?.uri();" };
    { source = "git-utils/src/trust.rs"; line = 185;
      end_line = 185;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let worktrees_dir_uri = canonical_git_dir_uri.parent()?;" };
    { source = "git-utils/src/trust.rs"; line = 189;
      end_line = 189;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let common_dir_uri = worktrees_dir_uri.parent()?;" };
    { source = "git-utils/src/trust.rs"; line = 190;
      end_line = 190;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let worktree_gitdir_uri = \
      canonical_git_dir_uri.join(\"gitdir\").ok()?;" };
    { source = "git-utils/src/trust.rs"; line = 191;
      end_line = 191;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let commondir_uri = canonical_git_dir_uri.join(\"commondir\").ok()?;" };
    { source = "git-utils/src/trust.rs"; line = 201;
      end_line = 203;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let worktree_dot_git_uri = canonical_git_dir_uri \
      .join_native_bytes(worktree_gitdir) .ok()?;" };
    { source = "git-utils/src/trust.rs"; line = 212;
      end_line = 212;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let linked_common_dir_uri = \
      canonical_git_dir_uri.join_native_bytes(commondir).ok()?;" };
    { source = "git-utils/src/trust.rs"; line = 213;
      end_line = 213;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let registered_checkout_uri = worktree_dot_git_uri.parent()?;" };
    { source = "git-utils/src/trust.rs"; line = 234;
      end_line = 234;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let common_dir = git_dir_path.parent()?.parent()?;" };
    { source = "git-utils/src/trust.rs"; line = 235;
      end_line = 235;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let main_root = common_dir.parent()?;" };
    { source = "git-utils/src/trust.rs"; line = 236;
      end_line = 236;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let main_dot_git_uri = main_root.join(\".git\")?.uri();" };
    { source = "git-utils/src/trust.rs"; line = 260;
      end_line = 260;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let target = \
      contents.trim_ascii().strip_prefix(b\"gitdir:\")?.trim_ascii();" };
    { source = "git-utils/src/worktree.rs"; line = 41;
      end_line = 44;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let relative_cwd = canonical_cwd .strip_prefix(&checkout_root) \
      .ok()? .to_path_buf();" };
    { source = "git-utils/src/worktree.rs"; line = 46;
      end_line = 46;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let entry_type = fs::symlink_metadata(&git_entry).ok()?.file_type();" };
    { source = "git-utils/src/worktree.rs"; line = 75;
      end_line = 75;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let primary_root = common_dir.parent()?.to_path_buf();" };
    { source = "git-utils/src/worktree.rs"; line = 77;
      end_line = 77;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let primary_entry_type = \
      fs::symlink_metadata(&primary_git_entry).ok()?.file_type();" };
    { source = "git-utils/src/worktree.rs"; line = 104;
      end_line = 104;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let worktrees = identity.common_dir.join(\"worktrees\");" };
    { source = "git-utils/src/worktree.rs"; line = 168;
      end_line = 168;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let contents = fs::read_to_string(path).ok()?;" };
    { source = "git-utils/src/worktree.rs"; line = 169;
      end_line = 169;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let value = contents.trim().strip_prefix(prefix)?.trim();" };
    { source = "apply-patch/src/invocation.rs"; line = 62;
      end_line = 62;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let basename = convention.path_segments(shell).next_back()?;" };
    { source = "apply-patch/src/invocation.rs"; line = 88;
      end_line = 88;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let convention = cwd.infer_path_convention()?;" };
    { source = "apply-patch/src/invocation.rs"; line = 181;
      end_line = 181;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let path = hunk.resolve_path(cwd)?;" };
    { source = "apply-patch/src/invocation.rs"; line = 294;
      end_line = 294;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let path = path.join(\".\")?;" };
    { source = "apply-patch/src/invocation.rs"; line = 357;
      end_line = 357;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let child = resolved.join(\".codex-cd-check\")?;" };
    { source = "apply-patch/src/lib.rs"; line = 471;
      end_line = 471;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let path_uri = hunk.resolve_path(cwd)?;" };
    { source = "apply-patch/src/lib.rs"; line = 584;
      end_line = 584;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let dest_uri = cwd.join(&dest.to_string_lossy())?;" };
    { source = "apply-patch/src/parser.rs"; line = 199;
      end_line = 199;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let hunks = parser.finish()?;" };
    { source = "apply-patch/tests/suite/no_follow.rs"; line = 26;
      end_line = 26;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let root = temp.path().canonicalize()?;" };
    { source = "apply-patch/tests/suite/no_follow.rs"; line = 65;
      end_line = 65;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let root = temp.path().canonicalize()?;" };
    { source = "apply-patch/tests/suite/no_follow.rs"; line = 109;
      end_line = 109;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let root = temp.path().canonicalize()?;" };
    { source = "ext/goal/src/accounting.rs"; line = 157;
      end_line = 157;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn = inner.turns.get(turn_id)?;" };
    { source = "ext/goal/src/accounting.rs"; line = 158;
      end_line = 158;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let goal_id = turn.active_goal_id.clone()?;" };
    { source = "ext/goal/src/accounting.rs"; line = 236;
      end_line = 236;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn = inner.turns.get_mut(turn_id)?;" };
    { source = "ext/goal/src/accounting.rs"; line = 237;
      end_line = 237;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let goal_id = turn.active_goal_id.clone()?;" };
    { source = "ext/goal/src/accounting.rs"; line = 275;
      end_line = 275;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let turn = inner.turns.get(turn_id)?;" };
    { source = "ext/goal/src/accounting.rs"; line = 289;
      end_line = 289;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn = inner.turns.get_mut(&turn_id)?;" };
    { source = "ext/goal/src/accounting.rs"; line = 337;
      end_line = 337;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn_id = inner.current_turn_id.clone()?;" };
    { source = "ext/goal/src/accounting.rs"; line = 343;
      end_line = 343;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn = inner.turns.get_mut(turn_id.as_str())?;" };
    { source = "ext/goal/src/accounting.rs"; line = 376;
      end_line = 376;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn_id = inner.current_turn_id.clone()?;" };
    { source = "ext/goal/src/accounting.rs"; line = 406;
      end_line = 406;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn = inner.turns.get(turn_id)?;" };
    { source = "ext/goal/src/accounting.rs"; line = 410;
      end_line = 410;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let expected_goal_id = turn.active_goal_id()?;" };
    { source = "ext/goal/src/accounting.rs"; line = 437;
      end_line = 437;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let expected_goal_id = inner.wall_clock.active_goal_id.clone()?;" };
    { source = "ext/goal/src/tool.rs"; line = 248;
      end_line = 250;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let turn_id = self .accounting_state \
      .mark_current_turn_goal_active(goal.goal_id.clone());" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 92;
      end_line = 96;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let cell = self .state .lock() \
      .unwrap_or_else(PoisonError::into_inner) .close_cell(closed)?;" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 118;
      end_line = 122;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let admission = self .state .lock() \
      .unwrap_or_else(PoisonError::into_inner) .admit_invocation(&call)?;" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 247;
      end_line = 251;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let admission = self .state .lock() \
      .unwrap_or_else(PoisonError::into_inner) \
      .admit_notification(&notification)?;" };
    { source = "code-mode/src/grpc_session/mod.rs"; line = 193;
      end_line = 195;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let cell_execution_limits = (limits.max_yield_time_ms.is_some() || \
      limits.max_heap_size_bytes.is_some()) .then_some(limits);" };
    { source = "code-mode/src/grpc_session/mod.rs"; line = 324;
      end_line = 324;
      pattern_kind = "mut-ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let mut client = inner.client()?;" };
    { source = "code-mode/src/grpc_session/reconnect.rs"; line = 196;
      end_line = 199;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let generation = self .provider .next_generation .fetch_add(1, \
      Ordering::Relaxed);" };
    { source = "code-mode/src/tool_catalog.rs"; line = 34;
      end_line = 34;
      pattern_kind = "mut-ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let mut cache = Arc::clone(cache).try_lock_owned().ok()?;" };
    { source = "tools/src/code_mode.rs"; line = 19;
      end_line = 19;
      pattern_kind = "mut-ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let mut schema = serde_json::to_value(parameters).ok()?;" };
    { source = "tools/src/json_schema.rs"; line = 395;
      end_line = 395;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let fragment = schema_ref.strip_prefix('#')?;" };
    { source = "tools/src/json_schema.rs"; line = 396;
      end_line = 396;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let pointer = urlencoding::decode(fragment).ok()?;" };
    { source = "tools/src/json_schema.rs"; line = 397;
      end_line = 397;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let pointer = jsonptr::Pointer::parse(pointer.as_ref()).ok()?;" };
    { source = "tools/src/json_schema.rs"; line = 399;
      end_line = 399;
      pattern_kind = "tuple";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let (table_token, pointer) = pointer.split_front()?;" };
    { source = "tools/src/json_schema.rs"; line = 401;
      end_line = 403;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let table = DEFINITION_TABLE_KEYS .into_iter() .find(|candidate| \
      table.as_ref() == *candidate)?;" };
    { source = "tools/src/json_schema.rs"; line = 407;
      end_line = 407;
      pattern_kind = "tuple";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let (name, _) = pointer.split_front()?;" };
    { source = "file-watcher/src/file_watcher_tests.rs"; line = 402;
      end_line = 408;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let state_lock_observed = (0..100).any(|_| { let locked = \
      watcher.state.try_write().is_err(); if !locked { \
      std::thread::sleep(Duration::from_millis(10)); } locked });" };
    { source = "file-watcher/src/file_watcher_tests.rs"; line = 710;
      end_line = 710;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let root = directory.path().canonicalize()?;" };
    { source = "file-search/src/lib.rs"; line = 398;
      end_line = 398;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let matcher = override_builder.build()?;" };
    { source = "file-search/src/snapshot.rs"; line = 162;
      end_line = 162;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let item = snapshot.get_item(match_.idx)?;" };
    { source = "file-search/src/snapshot.rs"; line = 181;
      end_line = 181;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let path = item.matcher_columns[0].slice(..);" };
    { source = "code-mode-protocol/src/description.rs"; line = 403;
      end_line = 404;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let shared_types = (!preamble.is_empty()).then(|| format!(\"Shared \
      MCP Types:\\n```ts\\n{preamble}\\n```\"));" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 676;
      end_line = 676;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let fragment = reference.strip_prefix('#')?;" };
    { source = "exec-server-protocol/src/rpc.rs"; line = 215;
      end_line = 217;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let first_value = object.next_value_seed(BoundedValueSeed { \
      remaining: &mut *self.remaining, })?;" };
    { source = "exec-server-protocol/src/rpc.rs"; line = 226;
      end_line = 228;
      pattern_kind = "ident";
      context = "after-close-brace";
      terminator = "semicolon";
      text = "let value = object.next_value_seed(BoundedValueSeed { remaining: \
      &mut *self.remaining, })?;" };
    { source = "file-system/src/find_up.rs"; line = 91;
      end_line = 91;
      pattern_kind = "ident";
      context = "block-head";
      terminator = "semicolon";
      text = "let current_ancestor = ancestor.clone()?;" };
    { source = "file-system/src/find_up.rs"; line = 92;
      end_line = 92;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let marker = markers.get(marker_index)?;" };
    { source = "file-system/src/local_logs.rs"; line = 61;
      end_line = 61;
      pattern_kind = "ident";
      context = "after-semicolon";
      terminator = "semicolon";
      text = "let locked = directory.metadata()?;" };
  ]
