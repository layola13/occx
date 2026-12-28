(* Completeness deepening round 47 (2026-12-25, tools
   line): body-level remaining conversion-constructor
   let bindings [let <pat> = <Path>::from..(<args>);]
   (490 occurrences over 17 of the 18 owning crates;
   see codex_body_let_from_conversion_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the remaining crates share: 164 occurrences
   (test-file 79; shell-command 49, apply-patch 30, tools 20, git-utils 16, exec-server-protocol 13, code-mode 11, code-mode-host 9, code-mode-protocol 4, code-mode-runtime 4, ext/goal 3, file-search 2, file-system 2, execpolicy 1)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct-pattern]),
   ctor_kind (the conversion family of the
   [::from..] head), context (what immediately
   precedes the binding), terminator ([semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml conversions are plain
   functions with no [From] trait or [::from..]
   constructor convention to transcribe, registered
   only, no replacement. *)

open Codex_body_let_from_conversion_semantics

let bodied_occurrences = 164

let all_occurrences : let_from_conversion list = [
  { source = "apply-patch/src/file_update.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let text_diff = TextDiff::from_lines(&original_contents, &new_\
      contents);" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_uri = PathUri::from_host_native_path(&path).expect(\"\
      absolute test path\");" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_path = PathUri::from_host_native_path(&path).expe\
      ct(\"absolute test path\");" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 133; end_line = 133;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolved_path = PathUri::from_host_native_path(&path).expe\
      ct(\"absolute test path\");" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_uri = PathUri::from_host_native_path(&path).expect(\"\
      absolute test path\");" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 228; end_line = 228;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_uri = PathUri::from_host_native_path(&path).expect(\"\
      absolute test path\");" };
  { source = "apply-patch/src/invocation.rs"; line = 923; end_line = 923;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(session_dir.path()).u\
      nwrap();" };
  { source = "apply-patch/src/invocation.rs"; line = 941; end_line = 942;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source_path = PathUri::from_host_native_path(worktree_dir.\
      join(source_name)) .expect(\"absolute test path\");" };
  { source = "apply-patch/src/invocation.rs"; line = 950; end_line = 952;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "block-head"; terminator = "semicolon";
    text = "let expected_move_path = PathUri::from_host_native_path(worktr\
      ee_dir.join(dest_name)) .expect(\"absolute test path\");" };
  { source = "apply-patch/src/invocation.rs"; line = 981; end_line = 981;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(session_dir.path()).e\
      xpect(\"absolute test path\");" };
  { source = "apply-patch/src/lib.rs"; line = 203; end_line = 203;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let changes = HashMap::from([(path.clone(), ApplyPatchFileChan\
      ge::Add { content })]);" };
  { source = "apply-patch/src/lib.rs"; line = 879; end_line = 879;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 880; end_line = 880;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_str = String::from_utf8(stderr).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 894; end_line = 894;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(dir.path()).expect(\"\
      absolute test path\");" };
  { source = "apply-patch/src/lib.rs"; line = 981; end_line = 981;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 982; end_line = 982;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_str = String::from_utf8(stderr).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1018; end_line = 1018;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1019; end_line = 1019;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_str = String::from_utf8(stderr).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1058; end_line = 1058;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1059; end_line = 1059;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_str = String::from_utf8(stderr).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1161; end_line = 1161;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1162; end_line = 1162;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_str = String::from_utf8(stderr).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1220; end_line = 1220;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1221; end_line = 1221;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr_str = String::from_utf8(stderr).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1313; end_line = 1313;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout_str = String::from_utf8(stdout).unwrap();" };
  { source = "apply-patch/src/lib.rs"; line = 1359; end_line = 1359;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(dir.path()).expect(\"\
      absolute test path\");" };
  { source = "apply-patch/src/parser.rs"; line = 497; end_line = 497;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(cwd_dir.path()).unwra\
      p();" };
  { source = "apply-patch/src/standalone_executable.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = codex_utils_path_uri::PathUri::from_abs_path(&cwd);" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 70; end_line = 70;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(&root)?;" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 110; end_line = 110;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(&root)?;" };
  { source = "code-mode-host/src/grpc/conversions.rs"; line = 101; end_line = 103;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let value = serde_json::from_slice(&result.output_json).map_er\
      r(|error| { Status::invalid_argument(format!(\"invalid code-mo\
      de tool output JSON: {error}\")) })?;" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 52; end_line = 52;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let duration = Duration::from_secs(u64::from(interval_s));" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 65; end_line = 70;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let channel = Endpoint::from_shared(format!(\"http://{address}\
      \"))? .http2_keep_alive_interval(Duration::from_millis( 50)) .\
      keep_alive_timeout(Duration::from_millis( 100)) .keep_alive_wh\
      ile_idle( true) .connect() .await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 144; end_line = 146;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let channel = Endpoint::from_shared(format!(\"http://{address}\
      \"))? .connect() .await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 180; end_line = 182;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let channel = Endpoint::from_shared(format!(\"http://{address}\
      \"))? .connect() .await?;" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 191; end_line = 191;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shutdown_marker = std::path::PathBuf::from(shutdown_marker\
      );" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 66; end_line = 72;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut channel = Endpoint::from_shared(host.endpoint.clone())\
       .context(\"gRPC code-mode host published an invalid endpoint\
      \")? .connect_timeout(TEST_TIMEOUT) .timeout(TEST_TIMEOUT) .co\
      nnect() .await .context(\"failed to connect to gRPC code-mode \
      host health endpoint\")?;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 139; end_line = 142;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = Endpoint::from_shared(endpoint.trim().to_string\
      ()) .context(\"gRPC code-mode host published an invalid endpoi\
      nt\")? .connect_timeout(TEST_TIMEOUT) .timeout(TEST_TIMEOUT);" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let duration = Duration::from_nanos(outcome.code_mode_host_dur\
      ation_ns);" };
  { source = "code-mode-protocol/src/description.rs"; line = 985; end_line = 991;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace_descriptions = BTreeMap::from([( \"mcp__sample__\
      \".to_string(), ToolNamespaceDescription { name: \"mcp__sample\
      \".to_string(), description: \"Shared namespace guidance.\".to\
      _string(), }, )]);" };
  { source = "code-mode-protocol/src/description.rs"; line = 1111; end_line = 1117;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let namespace_descriptions = BTreeMap::from([( \"mcp__sample__\
      \".to_string(), ToolNamespaceDescription { name: \"mcp__sample\
      \".to_string(), description: String::new(), }, )]);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 293; end_line = 294;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut types = Vec::from([\"null\", \"boolean\", \"number\", \
      \"string\"].map(TypeExpression::atom));" };
  { source = "code-mode-protocol/src/session_tests.rs"; line = 13; end_line = 13;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = StartedCell::from_result_receiver(CellId::new(\"\
      1\".to_string()), response_rx);" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 704; end_line = 704;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let interval = Duration::from_secs(5);" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 52; end_line = 53;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let item = McpToolOutput::from_content_block(block) .map_err(|\
      _| CONTENT_HELPER_EXPECTS_MESSAGE.to_string())?;" };
  { source = "code-mode-runtime/src/service.rs"; line = 359; end_line = 359;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let yield_time = Duration::from_millis(yield_time_ms);" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 120; end_line = 120;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut context = Context::from_waker(waker);" };
  { source = "code-mode/src/grpc_session/deadline_tests.rs"; line = 51; end_line = 52;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime_timeout = Duration::from_millis(DEFAULT_EXEC_YIELD\
      _TIME_MS).saturating_add(Duration::from_secs(1));" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 184; end_line = 187;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = StartedCell::from_future(wire_id, async move { i\
      nitial_response_claimed.store(true, Ordering::Release); respon\
      se_rx.await.expect(\"receive initial response\") });" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 254; end_line = 254;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = StartedCell::from_future(cell_id, async move { O\
      k(initial) });" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 249; end_line = 249;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delay = Duration::from_millis((delay_ms as f64 * jitter) a\
      s u64);" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 162; end_line = 164;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime_timeout = Duration::from_millis(request.yield_time\
      _ms.unwrap_or(DEFAULT_EXEC_YIELD_TIME_MS)) .saturating_add(Dur\
      ation::from_secs(1));" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 226; end_line = 246;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = StartedCell::from_future(cell_id.clone(), async \
      move { let closure = claim .session .state .lock() .unwrap_or_\
      else(PoisonError::into_inner) .mark_execution_ready(&claim.exe\
      cution_id); match closure { Ok(cell) => claim.session.report_c\
      losed_cell(cell), Err(error) => { claim.session.fail(error.clo\
      ne()); return Err(error); } } let response = response_rx .awai\
      t .map_err(|_| \"exec runtime ended unexpectedly\".to_string()\
      )??; claim.armed = false; drop(claim); Ok(response) });" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 349; end_line = 350;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime_timeout = Duration::from_millis(request.yield_time\
      _ms).saturating_add(Duration::from_secs(1));" };
  { source = "code-mode/src/grpc_session/process_metrics.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "block-head"; terminator = "semicolon";
    text = "let deadline = Duration::from_secs( 1);" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 39; end_line = 39;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let invocation_id = Uuid::from_u128(invocation_id).to_string()\
      ;" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 87; end_line = 89;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let channel = Endpoint::from_shared(endpoint.clone()) .map_err\
      (|error| format!(\"invalid gRPC code-mode Unix socket endpoint\
      : {error}\"))? .connect_lazy();" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 11; end_line = 11;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut instructions = HashMap::from([(\"work\".to_string(), \
      \"First\".to_string())]);" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1436; end_line = 1436;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let chunk = super::ByteChunk::from(vec![0, 255, 10]);" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1454; end_line = 1456;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "block-head"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(std::env::current_dir\
      ().expect(\"current directory\")) .expect(\"cwd URI\");" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1547; end_line = 1550;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut sandbox = FileSystemSandboxContext::from_permission_pr\
      ofile( PermissionProfile::read_only(), params.cwd.clone(), );" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1573; end_line = 1575;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "block-head"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(std::env::current_dir\
      ().expect(\"current directory\")) .expect(\"cwd URI\");" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1873; end_line = 1878;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let expected = PathUri::from_host_native_path( std::env::curre\
      nt_dir() .expect(\"current directory\") .join(\"relative-temp\
      \"), ) .expect(\"absolute temporary directory URI\");" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1897; end_line = 1900;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = FileSystemSandboxContext::from_permission_profil\
      e( PermissionProfile::default(), PathUri::from_host_native_pat\
      h(&native_cwd).expect(\"cwd URI\"), );" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1917; end_line = 1917;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(&native_cwd).expect(\
      \"cwd URI\");" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1947; end_line = 1948;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut sandbox = FileSystemSandboxContext::from_permission_pr\
      ofile(permissions, cwd.clone());" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2108; end_line = 2111;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut sandbox = FileSystemSandboxContext::from_permission_pr\
      ofile( PermissionProfile::Disabled, cwd.clone(), );" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2169; end_line = 2169;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(&native_cwd).expect(\
      \"cwd URI\");" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2177; end_line = 2180;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permissions = PermissionProfile::from_runtime_permissions(\
       &file_system_policy, NetworkSandboxPolicy::Restricted, );" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2181; end_line = 2181;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox = FileSystemSandboxContext::from_permission_profil\
      e(permissions, cwd.clone());" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 202; end_line = 202;
    pattern_kind = "mut-ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut deserializer = serde_json::Deserializer::from_str(&enc\
      oded);" };
  { source = "execpolicy/src/parser.rs"; line = 142; end_line = 146;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let policy = crate::Policy::from_parts( rules_by_program, Vec:\
      :new(), self.host_executables_by_name.clone(), );" };
  { source = "ext/goal/src/accounting.rs"; line = 651; end_line = 651;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let advance = Duration::from_secs(u64::try_from(accounted_seco\
      nds).unwrap_or(u64::MAX));" };
  { source = "ext/goal/src/api.rs"; line = 214; end_line = 214;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let previous_goal = PreviousGoalSnapshot::from(existing_goal);" };
  { source = "ext/goal/src/api.rs"; line = 257; end_line = 257;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let previous_goal = PreviousGoalSnapshot::from(&existing_goal)\
      ;" };
  { source = "file-search/src/lib.rs"; line = 445; end_line = 445;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut walk_roots = HashSet::from([first_root.as_path()]);" };
  { source = "file-search/src/lib.rs"; line = 517; end_line = 517;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let column = Utf32String::from(relative_path);" };
  { source = "file-system/src/find_up.rs"; line = 90; end_line = 102;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let probes = std::iter::from_fn(move || { let current_ancestor\
       = ancestor.clone()?; let marker = markers.get(marker_index)?;\
       let marker_path = marker_path(&current_ancestor, marker); mar\
      ker_index += 1; if marker_index == markers.len() { marker_inde\
      x = 0; ancestor = ancestors.next(); } Some((current_ancestor, \
      marker_path)) });" };
  { source = "file-system/src/lib.rs"; line = 502; end_line = 502;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permissions = ExecPermissionProfile::from(permissions);" };
  { source = "git-utils/src/apply.rs"; line = 144; end_line = 144;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let root = String::from_utf8_lossy(&out.stdout).trim().to_stri\
      ng();" };
  { source = "git-utils/src/apply.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = String::from_utf8_lossy(&out.stdout).into_owned()\
      ;" };
  { source = "git-utils/src/apply.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr = String::from_utf8_lossy(&out.stderr).into_owned()\
      ;" };
  { source = "git-utils/src/baseline.rs"; line = 501; end_line = 501;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let old_text = String::from_utf8_lossy(old_bytes.as_deref().un\
      wrap_or_default());" };
  { source = "git-utils/src/baseline.rs"; line = 502; end_line = 502;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let new_text = String::from_utf8_lossy(new_bytes.as_deref().un\
      wrap_or_default());" };
  { source = "git-utils/src/baseline.rs"; line = 533; end_line = 537;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let diff = TextDiff::from_lines(&old_text, &new_text) .unified\
      _diff() .context_radius(3) .header(&old_header, &new_header) .\
      to_string();" };
  { source = "git-utils/src/info.rs"; line = 77; end_line = 77;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let url = String::from_utf8(output.stdout).ok()?;" };
  { source = "git-utils/src/info.rs"; line = 305; end_line = 305;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let text = String::from_utf8_lossy(&log_out.stdout);" };
  { source = "git-utils/src/info.rs"; line = 706; end_line = 706;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut diff = String::from_utf8(output.stdout).ok()?;" };
  { source = "git-utils/src/info/remotes.rs"; line = 146; end_line = 146;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stdout = String::from_utf8(output.stdout).ok()?;" };
  { source = "git-utils/src/info/remotes.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let update = BTreeMap::from([remote]);" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 89; end_line = 114;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = BTreeMap::from([ ( \"origin\".to_string(), \
      SanitizedGitUrl::try_from(\"https://example.invalid/repo.git\"\
      ) .expect(\"parse expected remote URL\"), ), ( \"local\".to_st\
      ring(), SanitizedGitUrl::try_from(\"/a repo (fetch) [archive]\
      \") .expect(\"parse expected remote path\"), ), ( \"literal\".\
      to_string(), SanitizedGitUrl::try_from(\"literal\").expect(\"p\
      arse expected local URL\"), ), ( \"rewritten\".to_string(), Sa\
      nitizedGitUrl::try_from(\"rewritten\").expect(\"parse expected\
       rewritten URL\"), ), ( \"upstream\".to_string(), SanitizedGit\
      Url::try_from(\"git@github.com:org/upstream.git\") .expect(\"p\
      arse expected upstream URL\"), ), (\"middle-reset\".to_owned()\
      , native_fetch_url(\"middle-reset\")), ]);" };
  { source = "git-utils/src/operations.rs"; line = 153; end_line = 153;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "block-head"; terminator = "semicolon";
    text = "let stderr = String::from_utf8_lossy(&output.stderr).trim().to\
      _string();" };
  { source = "git-utils/src/status.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let git = PathBuf::from(\"git\");" };
  { source = "git-utils/src/status.rs"; line = 131; end_line = 131;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut pathspec = OsString::from(\":(top,literal)\");" };
  { source = "git-utils/src/worktree.rs"; line = 97; end_line = 97;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut seen = HashSet::from([cwd.to_path_buf()]);" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 38; end_line = 39;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let parse_source = String::from_utf8(parse_source) .map_err(|_\
      | \"masked command source is not UTF-8\".to_string())?;" };
  { source = "shell-command/src/parse_command.rs"; line = 2784; end_line = 2784;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut buf = PathBuf::from(base);" };
  { source = "shell-command/src/powershell.rs"; line = 116; end_line = 116;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let stdout = String::from_utf8_lossy(&out.stdout);" };
  { source = "shell-command/src/shell_detect.rs"; line = 521; end_line = 523;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let portable = PathBuf::from( r\"C:\\Users\\user\\.cache\\code\
      x-runtimes\\codex-primary-runtime\\dependencies\\native\\power\
      shell\\pwsh.exe\", );" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 315; end_line = 315;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = String::from_utf8_lossy(take_record(&mut remaining)\
      ?);" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 330; end_line = 330;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = std::str::from_utf8(&state[start..]).ok()?;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 331; end_line = 331;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let aliases = std::str::from_utf8(take_record(&mut remaining)?\
      ).ok()?;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 334; end_line = 334;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "block-head"; terminator = "semicolon";
    text = "let key = std::str::from_utf8(take_record(&mut remaining)?).ok\
      ()?;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 356; end_line = 356;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let value = String::from_utf8_lossy(&entry[equals + 1..]);" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 383; end_line = 383;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let source = String::from_utf8_lossy(take_record(&mut remainin\
      g)?);" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 268; end_line = 268;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "block-head"; terminator = "semicolon";
    text = "let mut text = String::from_utf8(bytes.clone()).ok()?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 113; end_line = 117;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let replay_environment = HashMap::from([ (\"CODEX_THREAD_ID\".\
      to_string(), \"capture-thread\".to_string()), (\"CODEX_TOOL_CA\
      LL_ID\".to_string(), \"profile-call\".to_string()), (\"APP_SET\
      TING\".to_string(), \"value\".to_string()), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 465; end_line = 472;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let original = HashMap::from([ (\"APP_SCRIPT\".to_string(), va\
      lue.to_string()), (\"EXCLUDED_SCRIPT\".to_string(), value.to_s\
      tring()), (\"ZZZ_AFTER\".to_string(), \"kept\".to_string()), (\
      \"name\".to_string(), \"original name\".to_string()), (\"value\
      \".to_string(), \"original value\".to_string()), (\"escaped\".\
      to_string(), \"original escaped\".to_string()), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 501; end_line = 501;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(captured.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 602; end_line = 617;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = HashMap::from([ ( \"VENDOR_PASSWORD\".to_string\
      (), captured_credential.to_string(), ), ( \"SERVICE_URLS\".to_\
      string(), [ format!(\"https://user:{captured_credential}@examp\
      le.invalid/path\"), String::new(), last.to_string(), appended.\
      clone(), ] .join(separator), ), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 625; end_line = 625;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(captured.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 708; end_line = 708;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(captured.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 789; end_line = 789;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let restored = HashMap::from([(keys[0].clone(), real.to_string\
      ())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 791; end_line = 794;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let original = HashMap::from([ (keys[0].clone(), captured_valu\
      e.to_string()), (\"AUTH_HEADER\".to_string(), captured_value.t\
      o_string()), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 795; end_line = 798;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allowed = HashMap::from([ (keys[0].clone(), allowed_value.\
      to_string()), (\"AUTH_HEADER\".to_string(), allowed_value.to_s\
      tring()), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 869; end_line = 869;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = HashMap::from([(\"VENDOR_PASSWORD\".to_string()\
      , real.to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 870; end_line = 873;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allowed = HashMap::from([( \"VENDOR_PASSWORD\".to_string()\
      , \"token_dummy_abcdefghijklmnopqr\".to_string(), )]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1007; end_line = 1007;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1176; end_line = 1176;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = String::from_utf8(capture.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1290; end_line = 1290;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = String::from_utf8(native.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1311; end_line = 1311;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1367; end_line = 1367;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = HashMap::from([(\"GH_TOKEN\".to_string(), real.\
      to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1368; end_line = 1368;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allowed = HashMap::from([(\"GH_TOKEN\".to_string(), \"dumm\
      y-github-token\".to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1388; end_line = 1388;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1484; end_line = 1484;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = HashMap::from([(\"VENDOR_PASSWORD\".to_string()\
      , real.to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1485; end_line = 1488;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allowed = HashMap::from([( \"VENDOR_PASSWORD\".to_string()\
      , \"token_dummy_abcdefghijklmnopqr\".to_string(), )]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1510; end_line = 1510;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1675; end_line = 1675;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1751; end_line = 1751;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1752; end_line = 1752;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = HashMap::from([(\"GH_TOKEN\".to_string(), real.\
      to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1753; end_line = 1753;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovered = HashMap::from([(\"GH_TOKEN\".to_string(), dum\
      my.to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1816; end_line = 1816;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(output.stdout)?;" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1817; end_line = 1820;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut original = HashMap::from([ (\"GH_TOKEN\".to_string(), \
      real.to_string()), (\"AUTH_HEADER\".to_string(), format!(\"Bea\
      rer {real}|plain\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1831; end_line = 1831;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let configured = HashMap::from([(\"AUTH_HEADER\".to_string(), \
      replacement.to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1893; end_line = 1896;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = HashMap::from([ (\"GH_TOKEN\".to_string(), real\
      .to_string()), (\"AUTH_HEADER\".to_string(), format!(\"Bearer \
      {real}\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1897; end_line = 1897;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovered = HashMap::from([(\"GH_TOKEN\".to_string(), dis\
      covered_dummy.to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1915; end_line = 1918;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut allowed = HashMap::from([ (\"GH_TOKEN\".to_string(), c\
      onfigured_dummy.to_string()), (\"AUTH_HEADER\".to_string(), al\
      ias), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1971; end_line = 1974;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let original = HashMap::from([ (\"VENDOR_PASSWORD\".to_string(\
      ), captured.to_string()), (\"AUTH_HEADER\".to_string(), format\
      !(\"Bearer {captured}\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1975; end_line = 1978;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let restored = HashMap::from([ (\"VENDOR_PASSWORD\".to_string(\
      ), real.to_string()), (\"AUTH_HEADER\".to_string(), format!(\"\
      Bearer {real}\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1979; end_line = 1982;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovered = HashMap::from([ (\"VENDOR_PASSWORD\".to_strin\
      g(), dummy.to_string()), (\"AUTH_HEADER\".to_string(), format!\
      (\"Bearer {dummy}\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1984; end_line = 1984;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let configured = HashMap::from([(\"AUTH_HEADER\".to_string(), \
      replacement.to_string())]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2035; end_line = 2039;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let original = HashMap::from([ (\"VENDOR_PASSWORD\".to_string(\
      ), captured.to_string()), (\"AUTH_HEADER\".to_string(), format\
      !(\"Bearer {captured}\")), (\"READONLY_HEADER\".to_string(), f\
      ormat!(\"Bearer {captured}\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2042; end_line = 2046;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allowed = HashMap::from([ (\"VENDOR_PASSWORD\".to_string()\
      , dummy.to_string()), (\"AUTH_HEADER\".to_string(), format!(\"\
      Bearer {dummy}\")), (\"READONLY_HEADER\".to_string(), format!(\
      \"Bearer {dummy}\")), ]);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2102; end_line = 2102;
    pattern_kind = "mut-ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = String::from_utf8(capture_output.stdout)?;" };
  { source = "tools/src/goal_spec.rs"; line = 38; end_line = 53;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"objective\".to_string(),\
       JsonSchema::string(Some( \"Required. The concrete objective t\
      o start pursuing. This starts a new active goal when no goal e\
      xists or replaces the current goal when it is complete.\" .to_\
      string(), )), ), ( \"token_budget\".to_string(), JsonSchema::i\
      nteger(Some( \"Positive token budget for the new goal. Omit un\
      less explicitly requested.\" .to_string(), )), ), ]);" };
  { source = "tools/src/goal_spec.rs"; line = 73; end_line = 82;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"status\".to_string(), Jso\
      nSchema::string_enum( vec![json!(\"complete\"), json!(\"blocke\
      d\"), json!(\"paused\")], Some( \"Required. `paused` requires \
      an explicit user request. Set to `complete` only when the obje\
      ctive is achieved and no required work remains. Set to `blocke\
      d` only after the same blocking condition has recurred for at \
      least three consecutive goal turns and the agent is at an impa\
      sse. After a previously blocked goal is resumed, the resumed r\
      un starts a fresh blocked audit.\" .to_string(), ), ), )]);" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 27; end_line = 33;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_namespaces = BTreeMap::from([( \"functions\".to_s\
      tring(), ToolNamespaceDescription { name: \"functions\".to_str\
      ing(), description: \"Original namespace guidance.\".to_string\
      (), }, )]);" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 207; end_line = 210;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let servers = BTreeMap::from([ (\"codex_apps\".into(), \" App \
      guidance. \".into()), (\"apps_alias\".into(), \"App guidance.\
      \\n\".into()), ]);" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 211; end_line = 211;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exact = BTreeMap::from([(\"mcp__codex_apps__gmail\".into()\
      , \"App guidance.\".into())]);" };
  { source = "tools/src/output_schema_tests.rs"; line = 16; end_line = 16;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = ToolOutputSchema::from_mcp_output_schema(Some(Arc\
      ::clone(&raw)));" };
  { source = "tools/src/output_schema_tests.rs"; line = 31; end_line = 35;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let populated = serde_json::from_value(serde_json::json!({ \"t\
      ype\": \"object\", \"properties\": {\"result\": {\"type\": \"s\
      tring\"}}, })) .unwrap();" };
  { source = "tools/src/output_schema_tests.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let lazy = ToolOutputSchema::from_mcp_output_schema(structured\
      _content);" };
  { source = "tools/src/output_schema_tests.rs"; line = 38; end_line = 38;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let materialized = ToolOutputSchema::from(lazy.to_value());" };
  { source = "tools/src/output_schema_tests.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let different = ToolOutputSchema::from(different);" };
  { source = "tools/src/output_schema_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = ToolOutputSchema::from(value);" };
  { source = "tools/src/request_plugin_install_tests.rs"; line = 9; end_line = 17;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let connector = DiscoverableTool::from(DiscoverableConnectorIn\
      fo { id: \"connector_2128aebfecb84f64a069897515042a44\".to_str\
      ing(), name: \"Google Calendar\".to_string(), description: Som\
      e(\"Plan events and schedules.\".to_string()), install_url: So\
      me( \"https://chatgpt.com/apps/google-calendar/connector_2128a\
      ebfecb84f64a069897515042a44\" .to_string(), ), });" };
  { source = "tools/src/request_plugin_install_tests.rs"; line = 97; end_line = 104;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let connector = DiscoverableTool::from(DiscoverableConnectorIn\
      fo { id: \"connector_68df038e0ba48191908c8434991bbac2\".to_str\
      ing(), name: \"Gmail\".to_string(), description: None, install\
      _url: Some( \"https://chatgpt.com/apps/gmail/connector_68df038\
      e0ba48191908c8434991bbac2\".to_string(), ), });" };
  { source = "tools/src/tool_discovery_tests.rs"; line = 21; end_line = 26;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let connector = DiscoverableTool::from(DiscoverableConnectorIn\
      fo { id: \"connector_google_calendar\".to_string(), name: \"Go\
      ogle Calendar\".to_string(), description: Some(\"Plan events a\
      nd schedules.\".to_string()), install_url: Some(\"https://exam\
      ple.test/google-calendar\".to_string()), });" };
  { source = "tools/src/tool_search_tests.rs"; line = 61; end_line = 63;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let normalized = ToolSearchInfo::from_spec(\"query\".to_string\
      (), spec.clone(), None) .unwrap();" };
  { source = "tools/src/tool_search_tests.rs"; line = 71; end_line = 76;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let info = ToolSearchInfo::from_shared_spec( \"query\".to_stri\
      ng(), Arc::clone(&spec), None, ) .unwrap();" };
  { source = "tools/src/tool_search_tests.rs"; line = 110; end_line = 114;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let search_info = ToolSearchInfo::from_tool_spec( ToolSpec::Fu\
      nction(configured_function_tool), None, ) .expect(\"top-level \
      function should be searchable\");" };
  { source = "tools/src/tool_search_tests.rs"; line = 148; end_line = 152;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let search_info = ToolSearchInfo::from_tool_spec( ToolSpec::Fr\
      eeform(custom_tool.clone()), None, ) .expect(\"top-level custo\
      m tool should be searchable\");" };
  { source = "tools/src/tool_search_tests.rs"; line = 209; end_line = 210;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let search_info = ToolSearchInfo::from_tool_spec(spec, None) .\
      expect(\"namespace should be searchable\");" };
  { source = "tools/src/tool_search_tests.rs"; line = 255; end_line = 256;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let search_info = ToolSearchInfo::from_tool_spec(spec, None) .\
      expect(\"mixed namespace should be searchable\");" };
]
