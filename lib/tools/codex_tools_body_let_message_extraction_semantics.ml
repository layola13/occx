(*
   Completeness deepening round 65 (2026-12-26, tools line): body-level
   message-annotated extraction let bindings
   [let x = f(<args>).expect(msg);] /
   [let x = Path::f(<args>).context(msg)?;] /
   [let x = Path::f(<args>).with_context(|| ..)?;]
   (221 of 482 occurrences; see
   codex_body_let_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies remaining crates 221
   occurrences semantic 1:1 (apply-patch 1, code-mode-host 4, code-mode-protocol 1, code-mode-runtime 4, exec-server-protocol 20, execpolicy 15, file-search 14, file-watcher 13, git-utils 65, shell-command 20, tools 64), each occurrence a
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

let bodied_occurrences = 221

let all_occurrences : message_extraction_let list = [
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 43; end_line = 44;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let patch = fs::read_to_string(&patch_path) .with_context(|| \
      format!(\"failed to read {}\", patch_path.display()))?;"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1623; end_line = 1623;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let directory = tempfile::tempdir().context(\"create Unix \
      socket directory\")?;"; };
  { source = "code-mode-host/tests/grpc.rs"; line = 1625; end_line = 1625;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let listener = \
      UnixListener::bind(&socket_path).context(\"bind code-mode Unix \
      socket\")?;"; };
  { source = "code-mode-host/tests/stdio.rs"; line = 966; end_line = 967;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let host_program = \
      codex_utils_cargo_bin::cargo_bin(\"codex-code-mode-host\").expect(\"\
      host binary\");"; };
  { source = "code-mode-host/tests/stdio.rs"; line = 968; end_line = 968;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let proxy_dir = tempfile::tempdir().expect(\"create host \
      proxy directory\");"; };
  { source = "code-mode-protocol/src/runtime_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let payload = \
      serde_json::to_value(&expected).expect(\"serialize response\");"; };
  { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let marker = v8::Function::new(scope, \
      mark_exit_requested).expect(\"exit marker\");"; };
  { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 132; end_line = 132;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let key = v8::String::new(scope, \
      \"markExit\").expect(\"marker name\");"; };
  { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 134; end_line = 145;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let program = v8::String::new( scope, &format!( \
      r#\"\ntext(\"before\"); store(\"phase\", \"before\"); \
      notify(\"before\");\ntools.echo(\"before\");\nconst earlyTimer = \
      setTimeout(() => text(\"early timer\"), 60000);\n{source}\n\"# ), ) \
      .expect(\"test program\");"; };
  { source = "code-mode-runtime/src/runtime/module_loader_tests.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let resolver = \
      v8::PromiseResolver::new(scope).expect(\"create tool promise\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1493; end_line = 1493;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut serialized = \
      serde_json::to_value(&params).expect(\"serialize exec params\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1534; end_line = 1535;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let legacy_serialized = \
      serde_json::to_value(&legacy).expect(\"serialize exec params \
      without proxy launch\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1553; end_line = 1553;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut json = \
      serde_json::to_value(&params).expect(\"serialize sandboxed exec\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1828; end_line = 1828;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = std::env::current_dir().expect(\"current \
      directory\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1889; end_line = 1889;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let native_cwd = std::env::current_dir().expect(\"current \
      directory\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1901; end_line = 1902;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut native_path_sandbox = \
      serde_json::to_value(sandbox).expect(\"sandbox should serialize\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1916; end_line = 1916;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let native_cwd = std::env::current_dir().expect(\"current \
      directory\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1952; end_line = 1952;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_value(&sandbox).expect(\"serialize sandbox\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1991; end_line = 1991;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_value(&preserve).expect(\"serialize preserve mode\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2003; end_line = 2003;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = PathUri::parse(\"file:///C:/a%20b\").expect(\"drive \
      cwd URI\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2004; end_line = 2004;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let unc = \
      PathUri::parse(\"file://host/s/a%20b\").expect(\"UNC path URI\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2025; end_line = 2026;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_value(WireFsReadFileParams::from(params.clone())) \
      .expect(\"serialize filesystem wire request\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2056; end_line = 2056;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///workspace/selected\").expect(\"selected \
      policy cwd\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2057; end_line = 2057;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let workspace = \
      PathUri::parse(\"file:///workspace/other\").expect(\"selected \
      workspace\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2069; end_line = 2070;
    pattern_kind = "mut-ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut json = \
      serde_json::to_value(WireFsReadFileParams::from(params.clone())) \
      .expect(\"serialize wire read\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2106; end_line = 2106;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let cwd = \
      PathUri::parse(\"file:///D:/selected\").expect(\"Windows policy \
      cwd\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2124; end_line = 2125;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let open_wire = \
      serde_json::to_value(WireFsOpenParams::from(open.clone())).expect(\"\
      serialize open\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2126; end_line = 2126;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let capability_wire = \
      serde_json::to_value(&capability).expect(\"serialize capability\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2168; end_line = 2168;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let native_cwd = std::env::current_dir().expect(\"current \
      directory\");"; };
  { source = "exec-server-protocol/src/protocol.rs"; line = 2183; end_line = 2183;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_value(&sandbox).expect(\"serialize sandbox\");"; };
  { source = "execpolicy/src/amend.rs"; line = 208; end_line = 208;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().expect(\"create temp dir\");"; };
  { source = "execpolicy/src/amend.rs"; line = 217; end_line = 217;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(&policy_path).expect(\"default.rules should \
      exist\");"; };
  { source = "execpolicy/src/amend.rs"; line = 227; end_line = 227;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().expect(\"create temp dir\");"; };
  { source = "execpolicy/src/amend.rs"; line = 243; end_line = 243;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(&policy_path).expect(\"read policy\");"; };
  { source = "execpolicy/src/amend.rs"; line = 254; end_line = 254;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().expect(\"create temp dir\");"; };
  { source = "execpolicy/src/amend.rs"; line = 269; end_line = 269;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(&policy_path).expect(\"read policy\");"; };
  { source = "execpolicy/src/amend.rs"; line = 280; end_line = 280;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().expect(\"create temp dir\");"; };
  { source = "execpolicy/src/amend.rs"; line = 292; end_line = 292;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(&policy_path).expect(\"read policy\");"; };
  { source = "execpolicy/src/amend.rs"; line = 302; end_line = 302;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().expect(\"create temp dir\");"; };
  { source = "execpolicy/src/amend.rs"; line = 316; end_line = 316;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      std::fs::read_to_string(&policy_path).expect(\"read policy\");"; };
  { source = "execpolicy/src/amend.rs"; line = 327; end_line = 327;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().expect(\"create temp dir\");"; };
  { source = "execpolicy/src/execpolicycheck.rs"; line = 77; end_line = 78;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let policy_file_contents = fs::read_to_string(policy_path) \
      .with_context(|| format!(\"failed to read policy at {}\", \
      policy_path.display()))?;"; };
  { source = "execpolicy/src/sandbox_migration_tests.rs"; line = 13; end_line = 13;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"create codex home\");"; };
  { source = "execpolicy/tests/basic.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let tmp = tempdir().context(\"create temp dir\")?;"; };
  { source = "execpolicy/tests/basic.rs"; line = 95; end_line = 95;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let contents = \
      fs::read_to_string(&policy_path).context(\"read policy\")?;"; };
  { source = "file-search/src/lib_tests.rs"; line = 268; end_line = 274;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = create_session( vec![dir.path().to_path_buf()], \
      FileSearchOptions::default(), reporter.clone(),   None, ) \
      .expect(\"session\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 359; end_line = 365;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = create_session( vec![dir.path().to_path_buf()], \
      FileSearchOptions::default(), reporter.clone(),   None, ) \
      .expect(\"session\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 390; end_line = 396;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = create_session( vec![dir.path().to_path_buf()], \
      FileSearchOptions::default(), reporter.clone(),   None, ) \
      .expect(\"session\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 419; end_line = 425;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session_a = create_session( \
      vec![root_a.path().to_path_buf()], FileSearchOptions::default(), \
      reporter_a, Some(cancel_flag.clone()), ) .expect(\"session_a\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 428; end_line = 434;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session_b = create_session( \
      vec![root_b.path().to_path_buf()], FileSearchOptions::default(), \
      reporter_b.clone(), Some(cancel_flag), ) .expect(\"session_b\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 450; end_line = 456;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let session = create_session( vec![dir.path().to_path_buf()], \
      FileSearchOptions::default(), reporter.clone(),   None, ) \
      .expect(\"session\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 482; end_line = 488;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let results = run( \"file-000\", \
      vec![dir.path().to_path_buf()], options,   None, ) .expect(\"run \
      ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 507; end_line = 519;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let results = run( \"guides\", \
      vec![dir.path().to_path_buf()], FileSearchOptions { limit: \
      NonZero::new(20).unwrap(), exclude: Vec::new(), threads: \
      NonZero::new(2).unwrap(), index_unit: None, respect_gitignore: \
      true, },   None, ) .expect(\"run ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 536; end_line = 542;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let results = run( \"guides-link\", \
      vec![dir.path().to_path_buf()], FileSearchOptions::default(),   \
      None, ) .expect(\"run ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 634; end_line = 646;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let respect_results = run( \"package\", vec![repo.clone()], \
      FileSearchOptions { limit: NonZero::new(20).unwrap(), exclude: \
      Vec::new(), threads: NonZero::new(2).unwrap(), index_unit: None, \
      respect_gitignore: true, },   None, ) .expect(\"run ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 654; end_line = 666;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let nested_file_results = run( \"settings\", vec![repo], \
      FileSearchOptions { limit: NonZero::new(20).unwrap(), exclude: \
      Vec::new(), threads: NonZero::new(2).unwrap(), index_unit: None, \
      respect_gitignore: true, },   None, ) .expect(\"run ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 698; end_line = 710;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let package_results = run( \"package\", vec![repo.clone()], \
      FileSearchOptions { limit: NonZero::new(20).unwrap(), exclude: \
      Vec::new(), threads: NonZero::new(2).unwrap(), index_unit: None, \
      respect_gitignore: true, },   None, ) .expect(\"run ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 718; end_line = 730;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let ignored_results = run( \"extensions.json\", \
      vec![repo.clone()], FileSearchOptions { limit: \
      NonZero::new(20).unwrap(), exclude: Vec::new(), threads: \
      NonZero::new(2).unwrap(), index_unit: None, respect_gitignore: \
      true, },   None, ) .expect(\"run ok\");"; };
  { source = "file-search/src/lib_tests.rs"; line = 738; end_line = 750;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let whitelisted_results = run( \"settings.json\", vec![repo], \
      FileSearchOptions { limit: NonZero::new(20).unwrap(), exclude: \
      Vec::new(), threads: NonZero::new(2).unwrap(), index_unit: None, \
      respect_gitignore: true, },   None, ) .expect(\"run ok\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 228; end_line = 228;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 247; end_line = 247;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 279; end_line = 279;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 297; end_line = 297;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 323; end_line = 323;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 358; end_line = 358;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 386; end_line = 386;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 483; end_line = 483;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 513; end_line = 513;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 547; end_line = 547;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 589; end_line = 589;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"temp dir\");"; };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 672; end_line = 672;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let watcher = FileWatcher::new().expect(\"watcher\");"; };
  { source = "git-utils/src/apply.rs"; line = 625; end_line = 625;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let dir = tempfile::tempdir().expect(\"tempdir\");"; };
  { source = "git-utils/src/apply.rs"; line = 683; end_line = 683;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let r = apply_git_patch(&req).expect(\"run apply\");"; };
  { source = "git-utils/src/apply.rs"; line = 708; end_line = 708;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let r = apply_git_patch(&req).expect(\"run apply\");"; };
  { source = "git-utils/src/apply.rs"; line = 725; end_line = 725;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let r = apply_git_patch(&req).expect(\"run apply\");"; };
  { source = "git-utils/src/apply.rs"; line = 747; end_line = 747;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let res_apply = apply_git_patch(&apply_req).expect(\"apply \
      ok\");"; };
  { source = "git-utils/src/apply.rs"; line = 759; end_line = 759;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let res_revert = apply_git_patch(&revert_req).expect(\"revert \
      ok\");"; };
  { source = "git-utils/src/apply.rs"; line = 782; end_line = 782;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let res_apply = apply_git_patch(&apply_req).expect(\"apply \
      ok\");"; };
  { source = "git-utils/src/apply.rs"; line = 796; end_line = 796;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let res_preflight = \
      apply_git_patch(&preflight_req).expect(\"preflight ok\");"; };
  { source = "git-utils/src/apply.rs"; line = 826; end_line = 826;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let r1 = apply_git_patch(&req1).expect(\"preflight apply\");"; };
  { source = "git-utils/src/apply.rs"; line = 844; end_line = 844;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let r2 = apply_git_patch(&req2).expect(\"direct apply\");"; };
  { source = "git-utils/src/baseline.rs"; line = 311; end_line = 312;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let target = fs::read_link(&path).with_context(|| \
      format!(\"read symlink {}\", path.display()))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 399; end_line = 400;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let target = fs::read_link(&path).with_context(|| \
      format!(\"read symlink {}\", path.display()))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 415; end_line = 415;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let file = fs::File::open(path).with_context(|| \
      format!(\"open {}\", path.display()))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 556; end_line = 557;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let metadata = fs::symlink_metadata(&path).with_context(|| \
      format!(\"stat {}\", path.display()))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 559; end_line = 560;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "with_context"; context = "block-head";
    terminator = "semicolon";
    text = "let target = fs::read_link(&path).with_context(|| \
      format!(\"read symlink {}\", path.display()))?;"; };
  { source = "git-utils/src/baseline.rs"; line = 674; end_line = 674;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/baseline.rs"; line = 767; end_line = 767;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/baseline.rs"; line = 795; end_line = 795;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/baseline.rs"; line = 832; end_line = 832;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/baseline.rs"; line = 891; end_line = 891;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/baseline.rs"; line = 900; end_line = 900;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let repo = gix::open(&root).expect(\"open repo\");"; };
  { source = "git-utils/src/baseline.rs"; line = 910; end_line = 910;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/baseline.rs"; line = 920; end_line = 920;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let repo = gix::open(&root).expect(\"open repo\");"; };
  { source = "git-utils/src/baseline.rs"; line = 921; end_line = 921;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let added_oid = blob_oid(&repo, \
      added_content).expect(\"compute added oid\");"; };
  { source = "git-utils/src/baseline.rs"; line = 933; end_line = 933;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let home = TempDir::new().expect(\"tempdir\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 20; end_line = 20;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repo = tempfile::tempdir().expect(\"create repository\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repo = tempfile::tempdir().expect(\"create repository\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let patch_file = \
      tempfile::NamedTempFile::new().expect(\"create patch file\");"; };
  { source = "git-utils/src/diff_tests.rs"; line = 144; end_line = 144;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let directory = tempfile::tempdir().expect(\"create fixture \
      directory\");"; };
  { source = "git-utils/src/git_process_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/git_process_tests.rs"; line = 83; end_line = 83;
    pattern_kind = "tuple"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (mut wrapper, process_tree) = spawn_git_command(&mut \
      command).expect(\"spawn Git wrapper\");"; };
  { source = "git-utils/src/info.rs"; line = 837; end_line = 837;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/info.rs"; line = 924; end_line = 924;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/info.rs"; line = 962; end_line = 963;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = \
      SanitizedGitUrl::try_from(\"https://example.invalid/org/repo.git\") \
      .expect(\"parse expected remote URL\");"; };
  { source = "git-utils/src/info.rs"; line = 971; end_line = 972;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let partial = git_info_from_probes(head, \
      git_info.repository_url.clone()) .expect(\"keep the sanitized \
      origin when HEAD is unavailable\");"; };
  { source = "git-utils/src/info.rs"; line = 997; end_line = 997;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/info.rs"; line = 1037; end_line = 1037;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/info.rs"; line = 1088; end_line = 1088;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/info.rs"; line = 1156; end_line = 1156;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let actual = std::fs::read_to_string(log).expect(\"read \
      layered-config Git log\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 11; end_line = 11;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 55; end_line = 60;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let url = crate::operations::run_git_for_stdout( &repo, \
      [\"ls-remote\", \"--get-url\", \"--\", name],   None, ) \
      .expect(\"read Git's effective fetch URL\");"; };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 242; end_line = 242;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let temp_dir = tempfile::tempdir().expect(\"create temp \
      dir\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 34; end_line = 34;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 92; end_line = 92;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let fixture = TempDir::new().expect(\"create fixture\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 160; end_line = 160;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 212; end_line = 212;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 250; end_line = 250;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 273; end_line = 273;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 325; end_line = 325;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let temp_dir = TempDir::new().expect(\"create temp \
      directory\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 339; end_line = 339;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 360; end_line = 360;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let first_repository = TempDir::new().expect(\"create first \
      repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 361; end_line = 361;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second_repository = TempDir::new().expect(\"create second \
      repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 387; end_line = 387;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let first_repository = TempDir::new().expect(\"create first \
      repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 412; end_line = 412;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let second_repository = TempDir::new().expect(\"create second \
      repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 433; end_line = 433;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 475; end_line = 475;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/status_tests.rs"; line = 527; end_line = 527;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let repository = TempDir::new().expect(\"create repository\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 7; end_line = 7;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let root = tempfile::tempdir().expect(\"temporary \
      repository\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let primary_cwd = \
      canonicalize_native(primary.join(\"nested\")).expect(\"primary \
      cwd\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 34; end_line = 34;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let linked_cwd = \
      canonicalize_native(linked.join(\"nested\")).expect(\"linked cwd\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 62; end_line = 62;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let canonical_cwd = \
      fs::canonicalize(primary.join(\"nested\")).expect(\"primary cwd\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let linked_cwd = \
      fs::canonicalize(linked.join(\"nested\")).expect(\"linked cwd\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 74; end_line = 74;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let primary_cwd = \
      canonicalize_native(primary.join(\"nested\")).expect(\"primary \
      cwd\");"; };
  { source = "git-utils/src/worktree_tests.rs"; line = 90; end_line = 90;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let primary_cwd = \
      fs::canonicalize(primary.join(\"nested\")).expect(\"primary cwd\");"; };
  { source = "shell-command/src/powershell.rs"; line = 176; end_line = 176;
    pattern_kind = "tuple"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (_shell, script) = \
      extract_powershell_command(&cmd).expect(\"extract\");"; };
  { source = "shell-command/src/powershell.rs"; line = 188; end_line = 188;
    pattern_kind = "tuple"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (_shell, script) = \
      extract_powershell_command(&cmd).expect(\"extract\");"; };
  { source = "shell-command/src/powershell.rs"; line = 200; end_line = 200;
    pattern_kind = "tuple"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (_shell, script) = \
      extract_powershell_command(&cmd).expect(\"extract\");"; };
  { source = "shell-command/src/powershell.rs"; line = 212; end_line = 212;
    pattern_kind = "tuple"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (_shell, script) = \
      extract_powershell_command(&cmd).expect(\"extract\");"; };
  { source = "shell-command/src/powershell.rs"; line = 261; end_line = 267;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let commands = \
      parse_powershell_command_into_plain_commands(&[ \
      \"powershell.exe\".to_string(), \"-NoProfile\".to_string(), \
      \"-Command\".to_string(), \"echo hi\".to_string(), ]) \
      .expect(\"parse\");"; };
  { source = "shell-command/src/powershell.rs"; line = 275; end_line = 281;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let commands = \
      parse_powershell_command_into_plain_commands(&[ \
      \"powershell.exe\".to_string(), \"-NoProfile\".to_string(), \
      \"-Command\".to_string(), \"Write-Output foo | \
      Measure-Object\".to_string(), ]) .expect(\"parse\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 119; end_line = 129;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let brokered = prepare_snapshot_credentials( &captured, \
      SnapshotCredentialEnvironment { original: &replay_environment, \
      restored: &replay_environment, allowed: &replay_environment, \
      ..empty_snapshot_credentials(&empty, &|_| true) }, |_| true, ) \
      .expect(\"metadata is not a credential\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 276; end_line = 283;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script = snapshot_capture_script( ShellType::Sh, \
      SnapshotCaptureOptions { startup: SnapshotStartup::NonInteractive, \
      ..CAPTURE_ALL }, ) .expect(\"sh supports snapshots\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 476; end_line = 483;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let capture_script = snapshot_capture_script( shell_type, \
      SnapshotCaptureOptions { startup: SnapshotStartup::NonInteractive, \
      ..CAPTURE_ALL }, ) .expect(\"shell supports snapshots\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 634; end_line = 655;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rewritten = rewrite_snapshot_credentials( ShellType::Zsh, \
      &mut snapshot, SnapshotCredentialEnvironment { original: &original, \
      restored: &restored, configured: &HashMap::new(), discovered: \
      &allowed, allowed: &allowed, is_allowed_unset: &|_| true, \
      brokered_keys: &brokered_keys, brokered_alias_keys: &[], \
      allowed_brokered_keys: &brokered_keys, }, |text| { *text = text \
      .replace(real, dummy) .replace(captured_credential, dummy); true }, \
      ) .expect(\"tied export can be brokered\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 722; end_line = 741;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rewritten = rewrite_snapshot_credentials( ShellType::Zsh, \
      &mut snapshot, SnapshotCredentialEnvironment { original: &original, \
      restored: &original, configured: &HashMap::new(), discovered: \
      &allowed, allowed: &allowed, is_allowed_unset: &|_| true, \
      brokered_keys: &[], brokered_alias_keys: &alias_keys, \
      allowed_brokered_keys: &[], }, |text| { *text = text.replace(real, \
      dummy); true }, ) .expect(\"source-less tied alias can be \
      brokered\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1298; end_line = 1299;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script = snapshot_capture_script(shell_type, \
      CAPTURE_NON_INTERACTIVE) .expect(\"zsh supports snapshots\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1370; end_line = 1371;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
      CAPTURE_NON_INTERACTIVE) .expect(\"zsh supports snapshots\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1432; end_line = 1433;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
      CAPTURE_NON_INTERACTIVE) .expect(\"zsh supports snapshots\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1490; end_line = 1491;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script = snapshot_capture_script(ShellType::Zsh, \
      CAPTURE_NON_INTERACTIVE) .expect(\"zsh supports snapshots\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1840; end_line = 1862;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = rewrite_snapshot_credentials( ShellType::Zsh, \
      &mut snapshot, SnapshotCredentialEnvironment { original: &original, \
      restored: &original, configured: &configured, discovered: \
      &discovered, allowed: &allowed, is_allowed_unset: &|_| true, \
      brokered_keys, brokered_alias_keys: &[], allowed_brokered_keys: \
      allowed_keys, }, |value| { if !source_allowed && \
      (value.contains(real) || value.contains(dummy)) { return false; } \
      *value = value.replace(real, dummy); true }, ) .expect(\"policy \
      override keeps the tied alias usable\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1990; end_line = 2009;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = rewrite_snapshot_credentials( ShellType::Bash, \
      &mut snapshot, SnapshotCredentialEnvironment { original: &original, \
      restored: &restored, configured: &configured, discovered: \
      &discovered, allowed: &allowed, is_allowed_unset: &|_| false, \
      brokered_keys: &keys, brokered_alias_keys: &[], \
      allowed_brokered_keys: &keys, }, |value| { *value = \
      value.replace(real, dummy).replace(captured, dummy); true }, ) \
      .expect(\"policy override keeps short aliases usable\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2051; end_line = 2072;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rewrite = rewrite_snapshot_credentials( ShellType::Bash, \
      &mut snapshot, SnapshotCredentialEnvironment { original: &original, \
      restored: &restored, configured: &HashMap::new(), discovered: \
      &allowed, allowed: &allowed, is_allowed_unset: &|_| false, \
      brokered_keys: &keys, brokered_alias_keys: &[], \
      allowed_brokered_keys: &keys, }, |text| { *text = text \
      .replace(&format!(\"Bearer {real}\"), &format!(\"Bearer {dummy}\")) \
      .replace(&format!(\"Bearer {captured}\"), &format!(\"Bearer \
      {dummy}\")); true }, ) .expect(\"captured dummy aliases should be \
      rewritten\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2103; end_line = 2122;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let rewritten = rewrite_snapshot_credentials( ShellType::Zsh, \
      &mut snapshot, SnapshotCredentialEnvironment { original: &original, \
      restored: &restored, configured: &HashMap::new(), discovered: \
      &allowed, allowed: &allowed, is_allowed_unset: &|_| false, \
      brokered_keys: &keys, brokered_alias_keys: &[], \
      allowed_brokered_keys: &keys, }, |text| { *text = \
      text.replace(real, dummy).replace(captured, dummy); true }, ) \
      .expect(\"omitted readonly exports retain their alias metadata\");"; };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2285; end_line = 2286;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let captured = CapturedSnapshot::parse(shell_type, \
      source.as_bytes()).context(\"invalid native capture\")?;"; };
  { source = "tools/benches/tool_catalog.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let fixture = std::fs::read(path).expect(\"read connector \
      fixture\");"; };
  { source = "tools/benches/tool_catalog.rs"; line = 48; end_line = 49;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = \
      parse_tool_input_schema(&load_schema(\"google_drive\")).expect(\"pre\
      pare tool schema\");"; };
  { source = "tools/benches/tool_catalog.rs"; line = 75; end_line = 76;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tools = \
      create_tools_json_for_responses_lite(divan::black_box(specs.as_slice\
      ())) .expect(\"serialize Responses Lite catalog\");"; };
  { source = "tools/src/code_mode_tests.rs"; line = 348; end_line = 360;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let definition = \
      tool_spec_to_code_mode_tool_definition(&ToolSpec::ToolSearch { \
      execution: \"client\".to_string(), description: \"Native tool \
      discovery\".to_string(), parameters: JsonSchema::object( \
      BTreeMap::from([( \"query\".to_string(), JsonSchema::string(  \
      None), )]), Some(vec![\"query\".to_string()]), \
      Some(AdditionalProperties::Boolean(false)), ), }) .expect(\"tool \
      search should be callable from Code Mode\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parsed = \
      parse_catalog_tool_parameters(&parameters.to_string()).expect(\"cata\
      log schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = \
      parse_tool_input_schema(&serde_json::json!(true)).expect(\"parse \
      schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 68; end_line = 73;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"properties\": { \"query\": {\"description\": \"search query\"} } \
      })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 96; end_line = 100;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"description\": \"Ticket identifier\", \"title\": \"Ticket ID\" \
      })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 119; end_line = 126;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"page\": {\"type\": \
      \"integer\"}, \"tags\": {\"type\": \"array\"} } })) .expect(\"parse \
      schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 171; end_line = 180;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"additionalProperties\": { \"required\": \
      [\"value\"], \"properties\": { \"value\": {\"anyOf\": [{\"type\": \
      \"string\"}, {\"type\": \"number\"}]} } } })) .expect(\"parse \
      schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 215; end_line = 218;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"additionalProperties\": false })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 236; end_line = 239;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"minimum\": 1 })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 254; end_line = 257;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"multipleOf\": 5 })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 272; end_line = 275;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let enum_schema = \
      parse_tool_input_schema(&serde_json::json!({ \"enum\": [\"fast\", \
      \"safe\"] })) .expect(\"parse enum schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 276; end_line = 279;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let const_schema = \
      parse_tool_input_schema(&serde_json::json!({ \"const\": \"file\" \
      })) .expect(\"parse const schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 280; end_line = 283;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let format_schema = \
      parse_tool_input_schema(&serde_json::json!({ \"format\": \
      \"date-time\" })) .expect(\"parse format schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 307; end_line = 307;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = \
      parse_tool_input_schema(&serde_json::json!({})).expect(\"parse \
      schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 329; end_line = 339;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"metadata\": { \
      \"properties\": { \"extra\": {} } } } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 371; end_line = 376;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"prefixItems\": [ {\"type\": \"string\"} ] })) .expect(\"parse \
      schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 403; end_line = 411;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"metadata\": { \
      \"additionalProperties\": true } } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 440; end_line = 445;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"additionalProperties\": { \"type\": \"string\" } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 467; end_line = 470;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"const\": \"tagged\" })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 502; end_line = 505;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": [\"object\", \"null\"] })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 530; end_line = 533;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": [\"array\", \"null\"] })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 579; end_line = 601;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"open\": { \"anyOf\": [ { \
      \"type\": \"array\", \"items\": { \"type\": \"object\", \
      \"properties\": { \"ref_id\": {\"type\": \"string\"}, \"lineno\": \
      {\"anyOf\": [{\"type\": \"integer\"}, {\"type\": \"null\"}]} }, \
      \"required\": [\"ref_id\"], \"additionalProperties\": false } }, \
      {\"type\": \"null\"} ] } } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 662; end_line = 673;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"nickname\": { \"type\": \
      [\"string\", \"null\"], \"description\": \"Optional nickname\" } }, \
      \"required\": [\"nickname\"], \"additionalProperties\": false })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 713; end_line = 724;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"query\": { \"anyOf\": [ { \
      \"type\": \"string\" }, { \"type\": \"number\" } ] } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 763; end_line = 774;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"query\": { \"oneOf\": [ { \
      \"const\": \"exact\" }, { \"type\": \"number\" } ] } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 816; end_line = 827;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"query\": { \"allOf\": [ { \
      \"type\": \"string\" }, { \"description\": \"unrecognized by \
      itself\" } ] } } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 859; end_line = 863;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": [\"string\", \"null\"], \"description\": \"optional \
      string\" })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 889; end_line = 894;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = \
      super::parse_tool_input_schema(&serde_json::json!({ \"type\": \
      [\"string\", \"null\"], \"enum\": [\"short\", \"medium\", \
      \"long\"], \"description\": \"optional response length\" })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 942; end_line = 942;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let schema = \
      parse_tool_input_schema(&input_schema).expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 961; end_line = 961;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let schema = \
      parse_tool_input_schema_without_compaction(&input_schema).expect(\"p\
      arse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1013; end_line = 1013;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&input).expect(\"parse \
      schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1040; end_line = 1072;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"description\": \"x\".repeat(5_500), \
      \"properties\": { \"event\": { \"type\": \"object\", \
      \"description\": \"Calendar event\", \"properties\": { \
      \"recurrence\": { \"type\": \"object\", \"description\": \
      \"Recurrence settings\", \"properties\": { \"pattern\": { \"type\": \
      \"string\", \"description\": \"Recurrence pattern\" } } } } }, \
      \"metadata\": { \"$ref\": \"#/$defs/metadata\" } }, \"$defs\": { \
      \"metadata\": { \"type\": \"object\", \"description\": \"metadata \
      object\", \"properties\": many_string_properties(  300) } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1100; end_line = 1148;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"description\": \"x\".repeat(5_500), \
      \"properties\": { \"description\": { \"type\": \"string\", \
      \"description\": \"User-facing description value\" }, \"metadata\": \
      { \"type\": \"object\", \"description\": \"Metadata object\", \
      \"properties\": { \"label\": { \"type\": \"string\", \
      \"description\": \"Metadata label\" } } }, \"tags\": { \"type\": \
      \"array\", \"description\": \"Tag list\", \"items\": { \"type\": \
      \"string\", \"description\": \"Tag value\" } }, \"extras\": { \
      \"type\": \"object\", \"additionalProperties\": { \"type\": \
      \"string\", \"description\": \"Extra value\" } }, \"choice\": { \
      \"description\": \"Choice value\", \"anyOf\": [ { \"type\": \
      \"string\", \"description\": \"String choice\" }, { \"type\": \
      \"number\", \"description\": \"Number choice\" } ] } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1217; end_line = 1223;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"choice\": choice } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1239; end_line = 1252;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"choice\": { \"anyOf\": [ \
      { \"type\": \"string\", \"enum\": [\"x\".repeat(5_500)] } ] } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1267; end_line = 1285;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"description\": \"x\".repeat(5_500), \
      \"properties\": { \"choice\": { \"enum\": [ { \"description\": \
      \"first literal\", \"id\": 1 }, { \"description\": \"second \
      literal\", \"id\": 2 } ] } } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1325; end_line = 1342;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = \
      super::parse_tool_input_schema(&serde_json::json!({ \"type\": \
      \"object\", \"properties\": { \"response_length\": { \"type\": \
      \"enum\", \"enum\": [\"short\", \"medium\", \"long\"] }, \"kind\": \
      { \"type\": \"const\", \"const\": \"tagged\" }, \"scope\": { \
      \"type\": \"enum\", \"enum\": [\"one\", \"two\"] } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1396; end_line = 1411;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"user\": {\"$ref\": \
      \"#/$defs/User\"} }, \"$defs\": { \"User\": { \"type\": \"object\", \
      \"properties\": { \"name\": {\"type\": \"string\"} } }, \"Unused\": \
      {\"type\": \"string\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1456; end_line = 1466;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"$defs\": {\"$ref\": \
      \"#/$defs/User\"} }, \"$defs\": { \"User\": {\"type\": \"string\"}, \
      \"Unused\": {\"type\": \"boolean\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1490; end_line = 1529;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"items_holder\": { \
      \"type\": \"array\", \"items\": {\"$ref\": \"#/$defs/Item\"} }, \
      \"map_holder\": { \"type\": \"object\", \"additionalProperties\": \
      {\"$ref\": \"#/$defs/Extra\"} }, \"choice\": { \"anyOf\": [ \
      {\"$ref\": \"#/$defs/Choice\"}, {\"type\": \"string\"} ] }, \
      \"exclusive_choice\": { \"oneOf\": [ {\"$ref\": \
      \"#/$defs/ExclusiveChoice\"}, {\"type\": \"integer\"} ] }, \
      \"combined\": { \"allOf\": [ {\"$ref\": \"#/$defs/Combined\"}, \
      {\"type\": \"object\"} ] } }, \"$defs\": { \"Combined\": {\"type\": \
      \"object\"}, \"Choice\": {\"type\": \"boolean\"}, \
      \"ExclusiveChoice\": {\"type\": \"null\"}, \"Extra\": {\"type\": \
      \"number\"}, \"Item\": {\"type\": \"string\"}, \"Unused\": \
      {\"type\": \"null\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1593; end_line = 1607;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"node\": {\"$ref\": \
      \"#/$defs/Node\"} }, \"$defs\": { \"Node\": { \"type\": \"object\", \
      \"properties\": { \"next\": {\"$ref\": \"#/$defs/Node\"} } } } })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1655; end_line = 1676;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"user\": {\"$ref\": \
      \"#/definitions/User\"} }, \"definitions\": { \"User\": { \"type\": \
      \"object\", \"properties\": { \"profile\": {\"$ref\": \
      \"#/definitions/Profile\"} } }, \"Profile\": { \"type\": \
      \"object\", \"properties\": { \"name\": {\"type\": \"string\"} } }, \
      \"Unused\": {\"type\": \"string\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1737; end_line = 1747;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"missing\": {\"$ref\": \
      \"#/$defs/Missing\"}, \"remote\": {\"$ref\": \
      \"https://example.com/schema.json\"} }, \"$defs\": { \"Unused\": \
      {\"type\": \"string\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1791; end_line = 1807;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"name\": {\"$ref\": \
      \"#/$defs/User/properties/name\"} }, \"$defs\": { \"User\": { \
      \"type\": \"object\", \"properties\": { \"name\": {\"type\": \
      \"string\"} } }, \"name\": {\"type\": \"string\"}, \"Unused\": \
      {\"type\": \"boolean\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1857; end_line = 1869;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"user\": {\"$ref\": \
      \"#/$defs/User%20Name\"}, \"profile\": {\"$ref\": \
      \"#/%24defs/Profile%7E0Name\"} }, \"$defs\": { \"User Name\": \
      {\"type\": \"string\"}, \"Profile~Name\": {\"type\": \"string\"}, \
      \"Unused\": {\"type\": \"boolean\"} } })) .expect(\"parse schema\");"; };
  { source = "tools/src/json_schema_tests.rs"; line = 1918; end_line = 1925;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let schema = parse_tool_input_schema(&serde_json::json!({ \
      \"type\": \"object\", \"properties\": { \"user\": {\"$ref\": \
      \"#/$defs/User\"} }, \"$defs\": [\"not\", \"an\", \"object\"] })) \
      .expect(\"parse schema\");"; };
  { source = "tools/src/mcp_tool_tests.rs"; line = 29; end_line = 30;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let compacted = \
      super::parse_mcp_tool_with_schema_max_bytes(&tool, schema_bytes - \
      1) .expect(\"argument types fit without descriptions\");"; };
  { source = "tools/src/mcp_tool_tests.rs"; line = 31; end_line = 32;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expanded = \
      super::parse_mcp_tool_with_schema_max_bytes(&tool, schema_bytes) \
      .expect(\"parameter description fits\");"; };
  { source = "tools/src/mcp_tool_tests.rs"; line = 80; end_line = 80;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parsed = \
      parse_agent_plugin_mcp_tool(&tool).expect(\"parse Agent Plugin MCP \
      tool\");"; };
  { source = "tools/src/responses_api_tests.rs"; line = 213; end_line = 218;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tool = super::mcp_tool_to_responses_api_tool( \
      &ToolName::from(\"oversized\"), &tool, server_limit, ) \
      .expect(\"legacy MCP conversion must preserve existing \
      acceptance\");"; };
  { source = "tools/src/responses_api_tests.rs"; line = 219; end_line = 221;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let definition = \
      crate::tool_spec_to_code_mode_tool_definition(&crate::ToolSpec::Func\
      tion(tool)) .expect(\"Code Mode tool\");"; };
  { source = "tools/src/responses_api_tests.rs"; line = 246; end_line = 246;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = \
      serde_json::to_value(namespace).expect(\"serialize namespace\");"; };
  { source = "tools/src/tool_spec_tests.rs"; line = 204; end_line = 205;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let tools = \
      create_tools_json_for_responses_lite(&specs).expect(\"serialize \
      Responses Lite tools\");"; };
  { source = "tools/src/tool_spec_tests.rs"; line = 206; end_line = 220;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = create_tools_json_for_responses_api(&[ \
      specs[0].clone(), ToolSpec::Namespace(ResponsesApiNamespace { name: \
      \"functions\".to_string(), description: \"Existing default \
      tools\".to_string(), tools: vec![ \
      ResponsesApiNamespaceTool::Function(responses_lite_function(\"lookup\
      _order\")), ResponsesApiNamespaceTool::Custom(custom), \
      ResponsesApiNamespaceTool::Function(responses_lite_function(\"existi\
      ng\")), \
      ResponsesApiNamespaceTool::Function(responses_lite_function(\"last\"\
      )), ], }), specs[2].clone(), ]) .expect(\"serialize expected tool \
      namespaces\");"; };
  { source = "tools/src/tool_spec_tests.rs"; line = 230; end_line = 233;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tools = \
      create_tools_json_for_responses_lite(&[ToolSpec::Function( \
      responses_lite_function(\"lookup_order\"), )]) .expect(\"serialize \
      Responses Lite tools\");"; };
  { source = "tools/src/tool_spec_tests.rs"; line = 239; end_line = 245;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let tools = \
      create_tools_json_for_responses_lite(&[ToolSpec::Namespace(Responses\
      ApiNamespace { name: \"functions\".to_string(), description: \
      \"Empty default tools\".to_string(), tools: Vec::new(), })]) \
      .expect(\"serialize Responses Lite tools\");"; };
  { source = "tools/src/tool_spec_tests.rs"; line = 263; end_line = 263;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = \
      create_tools_json_for_responses_api(&specs).expect(\"serialize \
      tools\");"; };
  { source = "tools/src/tool_spec_tests.rs"; line = 264; end_line = 264;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let raw = \
      create_tools_raw_json_for_responses_api(&specs).expect(\"serialize \
      raw tools\");"; };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 52; end_line = 53;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parameters = \
      serde_json::to_value(&responses_tool.parameters) \
      .expect(\"responses parameters should serialize\");"; };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 131; end_line = 132;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parameters = \
      serde_json::to_value(&responses_tool.parameters).expect(\"responses \
      parameters serialize\");"; };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 188; end_line = 188;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let fixture = fs::read_to_string(&path).expect(\"fixture \
      should be readable\");"; }
]
