(*
   Completeness deepening round 49 (2026-12-25, tools line):
   body-level remaining literal-construction macro let
   bindings [let <pat> = format!(..) / vec![..] / json!(..) /
   concat!(..);] (586 occurrences over 17 of the 18 owning
   crates; see codex_body_let_literal_macro_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies the remaining
   crates 207 occurrences (test-file 135; shell-command 54,
   apply-patch 26, code-mode-runtime 25, tools 20,
   code-mode-protocol 19, execpolicy 15, code-mode-host 12,
   git-utils 12, exec-server-protocol 10, code-mode 5,
   ext/goal 4, file-search 4, file-watcher 1) semantic 1:1,
   each occurrence a record of source, line, end_line,
   pattern_kind ([ident] / [mut-ident]), macro_kind
   ([format] / [vec] / [json] / [concat]), context (what
   immediately precedes the binding), terminator
   ([semicolon]) and binding text verbatim with whitespace
   outside string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source order.
   ococ overlap: OCaml has no Rust literal-macro surface;
   registered only, no replacement.
*)

open Codex_body_let_literal_macro_semantics

let bodied_occurrences = 207

let all_occurrences : literal_macro_let list = [
  { source = "apply-patch/src/file_update_tests.rs"; line = 203; end_line = 218;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_body = format!( r#\"*** Update File: {}\010@@\010 \
      a\010-b\010+B\010@@\010 d\010-e\010+E\010@@\010 f\010+g\010*\
      ** End of File\"#, path.display() );" };
  { source = "apply-patch/src/invocation.rs"; line = 587; end_line = 587;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let args = vec![patch];" };
  { source = "apply-patch/src/invocation.rs"; line = 858; end_line = 867;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let argv = vec![ \"apply_patch\".to_string(), r#\"*** Begin \
      Patch\010*** Update File: source.txt\010@@\010-session direc\
      tory content\010+updated session directory content\010*** En\
      d Patch\"# .to_string(), ];" };
  { source = "apply-patch/src/invocation.rs"; line = 922; end_line = 922;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell_script = format!(\"cd {worktree_rel} && apply_patc\
      h <<'PATCH'\\n{patch}\\nPATCH\");" };
  { source = "apply-patch/src/invocation.rs"; line = 982; end_line = 985;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let add_argv = vec![ \"apply_patch\".to_string(), \"*** Begi\
      n Patch\\n*** Add File: binary.dat\\n+text\\n*** End Patch\"\
      .to_string(), ];" };
  { source = "apply-patch/src/invocation.rs"; line = 987; end_line = 990;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let move_argv = vec![ \"apply_patch\".to_string(), \"*** Beg\
      in Patch\\n*** Update File: source.txt\\n*** Move to: binary\
      .dat\\n@@\\n-before\\n+after\\n*** End Patch\".to_string(), \
      ];" };
  { source = "apply-patch/src/invocation.rs"; line = 1017; end_line = 1020;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let argv = vec![ \"apply_patch\".to_string(), \"*** Begin Pa\
      tch\\n*** Delete File: link.txt\\n*** End Patch\".to_string(\
      ), ];" };
  { source = "apply-patch/src/lib.rs"; line = 196; end_line = 202;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = format!( r#\"*** Begin Patch\010*** Update File: \
      {filename}\010@@\010+ {content}\010*** End Patch\"#, );" };
  { source = "apply-patch/src/lib.rs"; line = 881; end_line = 884;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nA {}\\n\", path.display() );" };
  { source = "apply-patch/src/lib.rs"; line = 983; end_line = 986;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nD {}\\n\", path.display() );" };
  { source = "apply-patch/src/lib.rs"; line = 1020; end_line = 1023;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nM {}\\n\", path.display() );" };
  { source = "apply-patch/src/lib.rs"; line = 1060; end_line = 1063;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nM {}\\n\", dest.display() );" };
  { source = "apply-patch/src/lib.rs"; line = 1163; end_line = 1166;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nM {}\\n\", path.display() );" };
  { source = "apply-patch/src/lib.rs"; line = 1223; end_line = 1226;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nM {}\\n\", path.display() );" };
  { source = "apply-patch/src/lib.rs"; line = 1314; end_line = 1317;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_out = format!( \"Success. Updated the following \
      files:\\nM {}\\n\", path.display() );" };
  { source = "apply-patch/src/parser.rs"; line = 453; end_line = 465;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_text = format!( r#\"*** Begin Patch\010*** Add Fil\
      e: relative-add.py\010+content\010*** Delete File: {}\010*** \
      Update File: {}\010@@\010-old\010+new\010*** End Patch\"#, \
      absolute_delete.display(), absolute_update.display() );" };
  { source = "apply-patch/src/parser.rs"; line = 558; end_line = 568;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_patch = vec![UpdateFile { path: PathBuf::from(\
      \"file2.py\"), move_path: None, chunks: vec![UpdateFileChunk \
      { change_context: None, old_lines: vec![\"import foo\".to_s\
      tring()], new_lines: vec![\"import foo\".to_string(), \"bar\
      \".to_string()], context_line_indices: vec![(0, 0)], is_end_\
      of_file: false, }], }];" };
  { source = "apply-patch/src/parser.rs"; line = 572; end_line = 572;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_text_in_heredoc = format!(\"<<EOF\\n{patch_text}\\\
      nEOF\\n\");" };
  { source = "apply-patch/src/parser.rs"; line = 586; end_line = 586;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_text_in_single_quoted_heredoc = format!(\"<<'EOF'\
      \\n{patch_text}\\nEOF\\n\");" };
  { source = "apply-patch/src/parser.rs"; line = 600; end_line = 600;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_text_in_double_quoted_heredoc = format!(\"<<\\\"EO\
      F\\\"\\n{patch_text}\\nEOF\\n\");" };
  { source = "apply-patch/src/parser.rs"; line = 614; end_line = 614;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch_text_in_mismatched_quotes_heredoc = format!(\"<<\\\
      \"EOF'\\n{patch_text}\\nEOF\\n\");" };
  { source = "apply-patch/tests/suite/cli.rs"; line = 18; end_line = 23;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let add_patch = format!( r#\"*** Begin Patch\010*** Add File\
      : {file}\010+hello\010*** End Patch\"# );" };
  { source = "apply-patch/tests/suite/cli.rs"; line = 33; end_line = 40;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let update_patch = format!( r#\"*** Begin Patch\010*** Updat\
      e File: {file}\010@@\010-hello\010+world\010*** End Patch\"# \
      );" };
  { source = "apply-patch/tests/suite/cli.rs"; line = 59; end_line = 64;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let add_patch = format!( r#\"*** Begin Patch\010*** Add File\
      : {file}\010+hello\010*** End Patch\"# );" };
  { source = "apply-patch/tests/suite/cli.rs"; line = 74; end_line = 81;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let update_patch = format!( r#\"*** Begin Patch\010*** Updat\
      e File: {file}\010@@\010-hello\010+world\010*** End Patch\"# \
      );" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = format!(\"*** Begin Patch\\n{body}\\n*** End Pat\
      ch\");" };
  { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let value = serde_json::json!({\"content\": [], \"structured\
      Content\": {}});" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 642; end_line = 642;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = format!(\"text('0123456789'.repeat(4)); yield_c\
      ontrol(); {after_yield}\");" };
  { source = "code-mode-host/tests/grpc.rs"; line = 230; end_line = 234;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw = json!({ \"content\": [{\"type\": \"text\", \"text\
      \": fallback}], \"structuredContent\": {\"rows\": [{\"a\": 1\
      , \"z\": \"ok\"}]}, \"isError\": false, });" };
  { source = "code-mode-host/tests/grpc.rs"; line = 288; end_line = 288;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reduced = json!({\"structuredContent\": raw[\"structured\
      Content\"], \"isError\": false});" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 36; end_line = 36;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = format!(\"http://{}\", listener.local_addr()?\
      );" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = format!(\"http://{}\", listener.local_addr()?\
      );" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 296; end_line = 296;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endpoint = format!(\"http://{}\", listener.local_addr()?\
      );" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 44; end_line = 52;
    pattern_kind = "mut-ident"; macro_kind = "concat";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = concat!( \"POST /codex.code_mode.v1.CodeMo\
      deHost/OpenSession HTTP/1.1\\r\\n\", \"Host: localhost\\r\\n\
      \", \"Content-Type: application/grpc\\r\\n\", \"Content-Leng\
      th: 5\\r\\n\", \"Connection: close\\r\\n\\r\\n\" ) .as_bytes\
      () .to_vec();" };
  { source = "code-mode-host/tests/stdio.rs"; line = 697; end_line = 700;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut parallel_tools = vec![ next_callback_event(&mut even\
      ts_rx).await, next_callback_event(&mut events_rx).await, ];" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 19; end_line = 19;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let source = format!(\"/*{}*/ export default () => 'x'.repea\
      t(5000);\", \"p\".repeat(40 * 1024));" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 243; end_line = 245;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = format!( r#\"export function fail() {{ throw Er\
      ror('xxx\\u001b[31m' + 'x'.repeat({MAX_SCRIPT_ERROR_BYTES}))\
      ; }}\"# );" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 486; end_line = 486;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initialize = json!({\"type\":\"initialize\", \"source\":\
      \"export default () => 'ok'\"});" };
  { source = "code-mode-protocol/src/description.rs"; line = 361; end_line = 361;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let helpers = format!(\"{helpers}\\n{all_tools}\\n{EXEC_YIEL\
      D_CONTROL_GUIDANCE}\");" };
  { source = "code-mode-protocol/src/description.rs"; line = 433; end_line = 436;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let description = format!( \"## {}\\n{namespace_description_\
      text}\", namespace_description.name );" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 16; end_line = 46;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"properties\": { \
      \"clauses\": { \"type\": \"array\", \"items\": { \"$ref\": \
      \"#/$defs/Boolean~1Clause~0v1\" } } }, \"$defs\": { \"Boolea\
      n/Clause~v1\": { \"type\": \"object\", \"properties\": { \"q\
      uery\": { \"$ref\": \"#/$defs/Query\" } } }, \"Query\": { \"\
      oneOf\": [ { \"type\": \"string\" }, { \"type\": \"object\", \
      \"properties\": { \"clauses\": { \"type\": \"array\", \"ite\
      ms\": { \"$ref\": \"#/$defs/Boolean~1Clause~0v1\" } } } } ] \
      } } });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 86; end_line = 89;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"string\", \"allOf\": [{\"en\
      um\": [\"a | b\"]}, {\"enum\": [\"a | b\", \"x\"]}] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 104; end_line = 115;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"required\": [\"\
      name\"], \"properties\": { \"name\": { \"type\": \"string\" \
      }, \"emails\": { \"type\": \"array\", \"items\": { \"type\": \
      \"string\" } } }, \"anyOf\": [ { \"properties\": { \"emails\
      \": { \"type\": \"array\" } }, \"required\": [\"emails\"] }, \
      { \"properties\": { \"phone\": { \"type\": \"string\" } }, \
      \"required\": [\"phone\"] } ] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 132; end_line = 135;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut schema = json!({ \"properties\": {\"name\": {\"type\
      \": \"string\"}}, \"anyOf\": [{\"type\": \"null\"}, {\"type\
      \": \"object\"}] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 150; end_line = 153;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"anyOf\": [{\"type\": \"null\"}, {\"ty\
      pe\": \"object\"}], \"allOf\": [{\"properties\": {\"name\": \
      {\"type\": \"string\"}}}] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 166; end_line = 166;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = json!({\"id\": {\"type\": \"string\"}});" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 167; end_line = 170;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = json!({ \"anyOf\": [{\"type\": \"object\", \"pr\
      operties\": properties}, {\"type\": \"null\"}], \"allOf\": [\
      {\"properties\": properties}] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 184; end_line = 192;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"properties\": {\
      }, \"anyOf\": [{ \"type\": \"object\", \"properties\": {\"id\
      \": {\"type\": \"string\"}}, \"required\": [\"id\"] }] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 205; end_line = 214;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"properties\": { \
      \"email\": {\"type\": \"string\"}, \"name\": {\"type\": \"s\
      tring\"}, \"phone\": {\"type\": \"string\"} }, \"allOf\": [{\
      \"required\": [\"name\"]}], \"anyOf\": [{\"required\": [\"em\
      ail\"]}, {\"required\": [\"phone\"]}] });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 228; end_line = 231;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"anyOf\": [{\"re\
      quired\": [\"count\"], \"additionalProperties\": {\"type\": \
      \"number\"}}], });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 243; end_line = 247;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"additionalPrope\
      rties\": false, \"anyOf\": [{\"type\": \"string\"}, {\"type\
      \": \"object\"}], });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 259; end_line = 276;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"$defs\": { \"Choice\": { \"type\": \"\
      string\" } }, \"type\": \"object\", \"properties\": { \"nest\
      ed\": { \"$id\": \"urn:nested\", \"$defs\": { \"Choice\": { \
      \"type\": \"number\" } }, \"type\": \"object\", \"properties\
      \": { \"value\": { \"$ref\": \"#/$defs/Choice\" } } } } });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 295; end_line = 299;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"properties\": p\
      roperties, \"$defs\": { \"Valid\": { \"type\": \"string\" } \
      } });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 334; end_line = 348;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"properties\": p\
      roperties, \"$defs\": { \"Item\": { \"type\": \"object\", \"\
      properties\": { \"value\": { \"type\": \"string\", \"descrip\
      tion\": \"x\".repeat(DEFAULT_INPUT_SCHEMA_MAX_BYTES / 2) } } \
      } } });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 361; end_line = 368;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({ \"$ref\": \"#/$defs/Value\", \"$defs\": \
      { \"Value\": { \"const\": \"x\".repeat(DEFAULT_INPUT_SCHEMA\
      _MAX_BYTES * RENDER_WORK_MULTIPLIER) } } });" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 382; end_line = 387;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let schema = json!({ \"type\": \"object\", \"properties\": { \
      \"value\": { \"type\": \"string\", \"description\": descrip\
      tion } } });" };
  { source = "code-mode-protocol/src/runtime_tests.rs"; line = 13; end_line = 15;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let content_items = vec![FunctionCallOutputContentItem::Inpu\
      tText { text: \"output\".to_string(), }];" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = format!(\"{}{}z\", \"a\".repeat(half - 1), \"\
      \240\159\152\128\".repeat(half));" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 203; end_line = 203;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = format!(\"{}b{}\", \"a\".repeat(half), \"c\".\
      repeat(half - 1));" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 207; end_line = 207;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut items = vec![text(&original)];" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 211; end_line = 211;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = vec![retained.clone(), text(\"z\")];" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 230; end_line = 234;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let items = vec![ text(&\"t\".repeat(MAX_OUTPUT_BYTES)), ima\
      ge(\"i\".repeat(MAX_IMAGE_BYTES)), audio(\"a\".into()), ];" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 307; end_line = 312;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let error = format!( \"{}XYZ{}\240\159\146\161{}\", \"p\".re\
      peat(MAX_OUTPUT_BYTES - label.len() - 3), \"m\".repeat(22), \
      \"s\".repeat(MAX_OUTPUT_BYTES - 3), );" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 27; end_line = 27;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let items = vec![text(\"a\"), text(&\"b\".repeat(4 * limit - \
      2 + extra))];" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = format!(\"{before}{}{after}\", \"x\".repeat(1\
      0_000));" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 67; end_line = 67;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let id = format!(\"tool-{}\", state.next_tool_call_id);" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; macro_kind = "concat";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let helpers = concat!(include_str!(\"settled.js\"), \"\\n\", \
      include_str!(\"content.js\"));" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let label = format!(\"tool preload #{} for `{binding}`\", in\
      dex + 1);" };
  { source = "code-mode-runtime/src/runtime/mcp_result_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let raw = json!({\"structuredContent\": 1, \"content\": [{\"\
      type\":\"text\",\"text\":text}]});" };
  { source = "code-mode-runtime/src/runtime/mcp_result_tests.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let text = json!({\"type\":\"text\", \"text\": \"{}\"});" };
  { source = "code-mode-runtime/src/runtime/mcp_result_tests.rs"; line = 45; end_line = 45;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let raw = json!({\"structuredContent\": {}, \"content\": con\
      tent, \"isError\": is_error});" };
  { source = "code-mode-runtime/src/runtime/module_loader_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = json!({\"content\": [{\"type\": \"text\", \"t\
      ext\": \"tool result\"}]});" };
  { source = "code-mode-runtime/src/service.rs"; line = 562; end_line = 562;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let error_text = format!(\"exec cell {cell_id} not found\");" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let audio_url = format!(\"data:audio/wav;base64,{payload}\")\
      ;" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 144; end_line = 149;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = vec![ FunctionCallOutputContentItem::Inpu\
      tText { text: SHORT_AUDIO_OMISSION_TEXT.to_string(), }; 4 ];" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 192; end_line = 194;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = format!( \"const clip = 'data:audio/wav;base64,\
      {payload}'; for (let i = 0; i < 6; i++) {{ audio(clip); text\
      (''); }}\" );" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 282; end_line = 282;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_error = format!(\"start:{}:end\", \"\240\159\142\183\
      \".repeat(4096));" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2051; end_line = 2053;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let link = serde_json::json!({ \"type\": \"resource_link\", \
      \"name\": \"notes\", \"uri\": \"file:///notes\", });" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2054; end_line = 2056;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resource = serde_json::json!({ \"type\": \"resource\", \
      \"resource\": {\"uri\": \"file:///notes\", \"text\": \"notes\
      \"}, });" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2057; end_line = 2059;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let blob = serde_json::json!({ \"type\": \"resource\", \"res\
      ource\": {\"uri\": \"file:///sample\", \"blob\": \"YWJj\"}, \
      });" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2060; end_line = 2070;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let blocks = serde_json::json!([ {\"type\": \"text\", \"text\
      \": \"caption\", \"annotations\": {\"priority\": 0.5}}, { \"\
      type\": \"image\", \"data\": \"aW1hZ2U=\", \"mimeType\": \"i\
      mage/png\", \"_meta\": {\"codex/imageDetail\": \"original\"}\
      , }, {\"type\": \"audio\", \"data\": \"YXVkaW8=\", \"mimeTyp\
      e\": \"audio/mpeg\"}, link, resource, blob, ]);" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 82; end_line = 82;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut bytes = vec![0; full_len.min(MAX_SCRIPT_ERROR_BYTES)\
      ];" };
  { source = "code-mode/src/grpc_session/deadline.rs"; line = 109; end_line = 109;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let mut message = format!(\"gRPC code-mode {operation} faile\
      d: {error}\");" };
  { source = "code-mode/src/grpc_session/generation.rs"; line = 62; end_line = 62;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let prefix = format!(\"g{generation}:\");" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 196; end_line = 199;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let error = format!( \"gRPC code-mode execution returned ID \
      {} instead of {}\", started.execution_id, ownership.executio\
      n_id );" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 282; end_line = 285;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let error = format!( \"gRPC code-mode execution returned cel\
      l {} instead of {cell_id}\", runtime_response_cell_id(&respo\
      nse) );" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 439; end_line = 441;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let error = format!( \"gRPC code-mode host returned cell {ac\
      tual_cell_id} instead of {expected_cell_id}\" );" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 21; end_line = 28;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_json = serde_json::json!({ \"processId\": \"proc\
      ess-1\", \"request\": { \"protocol\": \"https_connect\", \"h\
      ost\": \"example.com\", \"port\": 443, }, });" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 43; end_line = 45;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let decision_json = serde_json::json!({ \"decision\": {\"typ\
      e\": \"allow\"}, });" };
  { source = "exec-server-protocol/src/network_policy_tests.rs"; line = 94; end_line = 107;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = serde_json::json!({ \"processId\": \"process-\
      1\", \"timestamp\": \"2026-08-11T12:34:56.789Z\", \"scope\": \
      \"domain\", \"decision\": \"deny\", \"source\": \"baseline_\
      policy\", \"reason\": \"not_allowed\", \"protocol\": \"https\
      _connect\", \"host\": \"example.com\", \"port\": 443, \"meth\
      od\": \"CONNECT\", \"client\": \"127.0.0.1\", \"policyOverri\
      de\": false, });" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1722; end_line = 1724;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut input = serde_json::json!({ \"capabilityDiscoverySan\
      dbox\": true, });" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1740; end_line = 1750;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected_wire = serde_json::json!({ \"networkProxyLa\
      unch\": launch.unwrap_or_default(), \"capabilityDiscoverySan\
      dbox\": true, \"capabilityDiscoveryV2\": false, \"environmen\
      tConfigRead\": false, \"httpHeaderEnvVars\": false, \"sandbo\
      xedFileStreaming\": false, \"fileWriteStreaming\": false, \"\
      shellSnapshotV2\": false, \"windowsMxc\": false, });" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1796; end_line = 1816;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let expected = serde_json::json!({ \"shell\": { \"name\": \"\
      powershell\", \"path\": \"powershell.exe\" }, \"executorVers\
      ion\": \"1.2.3-alpha.4\", \"providerId\": \"sha256:e0a0cebe6\
      3ab8189ffe3eed378ccf6aa89ef15bc75e39dbbf1fc55951ec6888b\", \
      \"cwd\": null, \"userHomeDir\": \"file:///C:/Users/remote\", \
      \"platformOs\": \"windows\", \"prependPathDirs\": [\"file:/\
      //C:/tools/bin\", \"file:///D:/tools/bin\"], \"temporaryDire\
      ctories\": [\"file:///C:/Temp\", \"file:///D:/Temp\"], \"cap\
      abilities\": { \"networkProxyLaunch\": false, \"capabilityDi\
      scoverySandbox\": false, \"capabilityDiscoveryV2\": false, \
      \"environmentConfigRead\": false, \"httpHeaderEnvVars\": fal\
      se, \"sandboxedFileStreaming\": false, \"fileWriteStreaming\
      \": false, \"shellSnapshotV2\": false, \"windowsMxc\": false\
      , }, });" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 65; end_line = 66;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = format!(r#\"{{\"method\":\"raw\",\"params\":{{\
      \"{SERDE_JSON_RAW_VALUE_TOKEN}\":\"[0,1]\"}}}}\"#);" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 83; end_line = 84;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let encoded = format!(r#\"{{\"method\":\"raw\",\"params\":{{\
      \"{SERDE_JSON_RAW_VALUE_TOKEN}\":\"{wrapped}\"}}}}\"#);" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 88; end_line = 88;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_error = format!(\"exceeds the limit of {MAX_JSO\
      NRPC_VALUE_NODES} JSON values\");" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 141; end_line = 141;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_error = format!(\"exceeds the limit of {MAX_JSO\
      NRPC_VALUE_NODES} JSON values\");" };
  { source = "execpolicy/src/amend.rs"; line = 78; end_line = 78;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pattern = format!(\"[{}]\", tokens.join(\", \"));" };
  { source = "execpolicy/src/amend.rs"; line = 79; end_line = 79;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let rule = format!(r#\"prefix_rule(pattern={pattern}, decisi\
      on=\"allow\")\"#);" };
  { source = "execpolicy/src/amend.rs"; line = 118; end_line = 122;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut args = vec![ format!(\"host={host}\"), format!(\"pro\
      tocol={protocol}\"), format!(\"decision={decision}\"), ];" };
  { source = "execpolicy/src/amend.rs"; line = 128; end_line = 128;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let rule = format!(\"network_rule({})\", args.join(\", \"));" };
  { source = "execpolicy/tests/basic.rs"; line = 619; end_line = 622;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let commands = vec![ tokens(&[\"git\", \"status\"]), tokens(\
      &[\"git\", \"commit\", \"-m\", \"hi\"]), ];" };
  { source = "execpolicy/tests/basic.rs"; line = 678; end_line = 689;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!( r#\"\010host_executable(\010    na\
      me = \"git\",\010    paths = [\010        \"{homebrew_git_li\
      teral}\",\010        \"{usr_git_literal}\",\010        \"{us\
      r_git_literal}\",\010    ],\010)\010\"# );" };
  { source = "execpolicy/tests/basic.rs"; line = 724; end_line = 725;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!(r#\"host_executable(name = \"{git_p\
      ath_literal}\", paths = [\"{git_path_literal}\"])\"#);" };
  { source = "execpolicy/tests/basic.rs"; line = 740; end_line = 740;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!(r#\"host_executable(name = \"git\", \
      paths = [\"{rg_path_literal}\"])\"#);" };
  { source = "execpolicy/tests/basic.rs"; line = 781; end_line = 786;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!( r#\"\010prefix_rule(pattern = [\"g\
      it\", \"status\"], decision = \"prompt\")\010host_executable\
      (name = \"git\", paths = [\"{git_path_literal}\"])\010\"# );" };
  { source = "execpolicy/tests/basic.rs"; line = 832; end_line = 832;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut prefix = vec![git.clone()];" };
  { source = "execpolicy/tests/basic.rs"; line = 863; end_line = 863;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut exact = vec![git.clone()];" };
  { source = "execpolicy/tests/basic.rs"; line = 884; end_line = 893;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!( r#\"\010prefix_rule(\010    patter\
      n = [\"git\", \"status\"],\010    match = [[\"{allowed_git_l\
      iteral}\", \"status\"]],\010    not_match = [[\"{other_git_l\
      iteral}\", \"status\"]],\010)\010host_executable(name = \"gi\
      t\", paths = [\"{allowed_git_literal}\"])\010\"# );" };
  { source = "execpolicy/tests/basic.rs"; line = 914; end_line = 921;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!( r#\"\010prefix_rule(pattern = [\"b\
      ash\"], canonical_matching = True, decision = \"forbidden\",\
      \010            match = [[\"{bash_path}\"]], not_match = [[\
      \"{long_s_bash_path}\"]])\010host_executable(name = \"bash\"\
      , paths = [\"{bash_path}\"])\010host_executable(name = \"ba\
      \197\191h\", paths = [\"{long_s_bash_path}\"])\010\"# );" };
  { source = "execpolicy/tests/basic.rs"; line = 962; end_line = 967;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!( r#\"\010prefix_rule(pattern = [\"g\
      it\"], decision = \"prompt\")\010host_executable(name = \"gi\
      t\", paths = [\"{allowed_git_literal}\"])\010\"# );" };
  { source = "execpolicy/tests/basic.rs"; line = 1028; end_line = 1034;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy_src = format!( r#\"\010prefix_rule(pattern = [\"{\
      git_path_literal}\"], decision = \"allow\")\010prefix_rule(p\
      attern = [\"git\"], decision = \"prompt\")\010host_executabl\
      e(name = \"git\", paths = [\"{git_path_literal}\"])\010\"# )\
      ;" };
  { source = "ext/goal/tests/accounting.rs"; line = 149; end_line = 149;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let turn_id = format!(\"turn-{turn}\");" };
  { source = "ext/goal/tests/accounting.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let turn_id = format!(\"turn-{turn}\");" };
  { source = "ext/goal/tests/accounting.rs"; line = 223; end_line = 223;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let turn_id = format!(\"turn-{turn}\");" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 896; end_line = 896;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let turn_id = format!(\"turn-{turn}\");" };
  { source = "file-search/src/lib.rs"; line = 395; end_line = 395;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let exclude_pattern = format!(\"!{exclude}\");" };
  { source = "file-search/src/lib_tests.rs"; line = 32; end_line = 36;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut matches = vec![ (100, \"b_path\".to_string()), (100, \
      \"a_path\".to_string()), (90, \"zzz\".to_string()), ];" };
  { source = "file-search/src/lib_tests.rs"; line = 41; end_line = 45;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = vec![ (100, \"a_path\".to_string()), (100, \"\
      b_path\".to_string()), (90, \"zzz\".to_string()), ];" };
  { source = "file-search/src/main.rs"; line = 66; end_line = 66;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let value = json!({\"matches_truncated\": true});" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 716; end_line = 725;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let paths = vec![ WatchPath { path: missing.clone(), recursi\
      ve: true, }, WatchPath { path: watched.clone(), recursive: t\
      rue, }, ];" };
  { source = "git-utils/src/apply.rs"; line = 78; end_line = 78;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut check_args = vec![\"apply\".to_string(), \"--check\"\
      .to_string()];" };
  { source = "git-utils/src/baseline.rs"; line = 514; end_line = 514;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut section = format!(\"diff --git a/{0} b/{0}\\n\", cha\
      nge.path);" };
  { source = "git-utils/src/diff_tests.rs"; line = 146; end_line = 146;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut paths = vec![ready_path];" };
  { source = "git-utils/src/info.rs"; line = 594; end_line = 594;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let remote_ref = format!(\"refs/remotes/{remote}/{branch}\")\
      ;" };
  { source = "git-utils/src/info.rs"; line = 999; end_line = 1002;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let envs = vec![ (\"GIT_CONFIG_GLOBAL\", \"/dev/null\"), (\"\
      GIT_CONFIG_NOSYSTEM\", \"1\"), ];" };
  { source = "git-utils/src/info.rs"; line = 1069; end_line = 1069;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disabled_hooks = format!(\"core.hooksPath={DISABLED_HOOK\
      S_PATH}\");" };
  { source = "git-utils/src/info.rs"; line = 1157; end_line = 1157;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disabled_hooks = format!(\"core.hooksPath={DISABLED_HOOK\
      S_PATH}\");" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 187; end_line = 187;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let long_url = format!(\"https://example.invalid/{}\", \"p\"\
      .repeat(5000));" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 189; end_line = 189;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let name = format!(\"a{index:02}\");" };
  { source = "git-utils/src/operations.rs"; line = 30; end_line = 30;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut environment = vec![(\"GIT_CONFIG_COUNT\".to_owned(), \
      overrides.len().to_string())];" };
  { source = "git-utils/src/status_tests.rs"; line = 299; end_line = 299;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut output = format!(\"# branch.head (detached)\\n# bran\
      ch.oid {hash}\\n\").into_bytes();" };
  { source = "git-utils/src/worktree.rs"; line = 96; end_line = 96;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut result = vec![cwd.to_path_buf()];" };
  { source = "shell-command/src/bash.rs"; line = 56; end_line = 56;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stack = vec![root];" };
  { source = "shell-command/src/bash.rs"; line = 142; end_line = 142;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut stack = vec![root];" };
  { source = "shell-command/src/bash.rs"; line = 465; end_line = 465;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let expected = vec![expected.into_iter().map(str::to_owned).\
      collect::<Vec<_>>()];" };
  { source = "shell-command/src/bash.rs"; line = 516; end_line = 516;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let command = vec![\"zsh\".to_string(), \"-lc\".to_string(), \
      \"ls\".to_string()];" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 201; end_line = 201;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell_command = vec![\"sh\".to_string(), \"-c\".to_strin\
      g(), action.clone()];" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 89; end_line = 89;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stack = vec![root];" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 106; end_line = 106;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stack = vec![root];" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 130; end_line = 130;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut stack = vec![root];" };
  { source = "shell-command/src/parse_command.rs"; line = 866; end_line = 866;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = format!(\"cat README.md && {sed_command}\");" };
  { source = "shell-command/src/powershell.rs"; line = 171; end_line = 175;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let cmd = vec![ \"powershell\".to_string(), \"-Command\".to_\
      string(), \"Write-Host hi\".to_string(), ];" };
  { source = "shell-command/src/powershell.rs"; line = 182; end_line = 187;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let cmd = vec![ \"powershell\".to_string(), \"-nologo\".to_s\
      tring(), \"-command\".to_string(), \"Write-Host hi\".to_stri\
      ng(), ];" };
  { source = "shell-command/src/powershell.rs"; line = 199; end_line = 199;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cmd = vec![command, \"-Command\".to_string(), \"Write-Ho\
      st hi\".to_string()];" };
  { source = "shell-command/src/powershell.rs"; line = 206; end_line = 211;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let cmd = vec![ \"pwsh\".to_string(), \"-NoProfile\".to_stri\
      ng(), \"-c\".to_string(), \"Get-ChildItem | Select-String fo\
      o\".to_string(), ];" };
  { source = "shell-command/src/powershell.rs"; line = 229; end_line = 233;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let cmd = vec![ \"powershell\".to_string(), \"-Command\".to_\
      string(), \"Write-Host hi\".to_string(), ];" };
  { source = "shell-command/src/powershell.rs"; line = 249; end_line = 253;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let cmd = vec![ \"powershell\".to_string(), \"-Command\".to_\
      string(), format!(\"{UTF8_OUTPUT_PREFIX}Write-Host hi\"), ];" };
  { source = "shell-command/src/shell_detect.rs"; line = 103; end_line = 103;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut buffer = vec![0; buffer_len];" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 361; end_line = 361;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut pieces = vec![node];" };
  { source = "shell-command/src/shell_snapshot_render.rs"; line = 85; end_line = 85;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let mut output = format!(\"{state}{aliases}\");" };
  { source = "shell-command/src/shell_snapshot_restore.rs"; line = 25; end_line = 27;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let restore = format!( \"if [ -z \\\"${{{copy_key}+x}}\\\" ]\
      ; then exit 1; fi\\nif [ -n \\\"${{{key}+x}}\\\" ] && [ -n \
      \\\"${{{key}}}\\\" ] && [ \\\"${{{key}}}\\\" != \\\"${{{copy\
      _key}}}\\\" ]; then export {key}=\\\"${{{copy_key}}}\\\" || \
      exit 1; fi\\nif [ -n \\\"${{{key}+x}}\\\" ] && [ -n \\\"${{{\
      key}}}\\\" ] && [ \\\"${{{key}}}\\\" != \\\"${{{copy_key}}}\
      \\\" ]; then exit 1; fi\" );" };
  { source = "shell-command/src/shell_snapshot_restore.rs"; line = 47; end_line = 49;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let restore = format!( \"if [ -z \\\"${{{marker_key}+x}}\\\" \
      ]; then exit 1; fi\\nif [ -n \\\"${{{key}+x}}\\\" ] && [ -n \
      \\\"${{{key}}}\\\" ]; then unset {key} || exit 1; fi\\nif [ \
      -n \\\"${{{key}+x}}\\\" ] && [ -n \\\"${{{key}}}\\\" ]; the\
      n exit 1; fi\" );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 325; end_line = 328;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let script = format!( \"{}\\n__codex_snapshot_expand_env \\\
      \"$ENV\\\"\", super::posix_env_path_expansion_function() );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 427; end_line = 430;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let injected_env = format!( \"\\\"; touch '{}'; __codex_env_\
      file=\\\"\", injected_marker.display() );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 581; end_line = 581;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let brokered_keys = vec![\"VENDOR_PASSWORD\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 583; end_line = 583;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let appended = format!(\"ordinary{separator}other\");" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 591; end_line = 601;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let setup = format!( \"{}\\nexport -UT SERVICE_URLS service_\
      urls=( \\\"https://user:$VENDOR_PASSWORD@example.invalid/pat\
      h\\\" '' {} ) {}\\nservice_urls+=({})\\n{script}\", if rcquo\
      tes { \"setopt rcquotes rcexpandparam\" } else { \":\" }, sh\
      lex::try_quote(last)?, shlex::try_quote(separator)?, shlex::\
      try_quote(&appended)?, );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 672; end_line = 676;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut array = vec![ format!(\"https://user:{live}@example.\
      invalid/path\"), String::new(), last.to_string(), ];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 694; end_line = 694;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let binding = format!(\"export {flags} SERVICE_URLS service_\
      urls {separator}\");" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 721; end_line = 721;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let alias_keys = vec![\"SERVICE_URLS\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 788; end_line = 788;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keys = vec![\"VENDOR_PASSWORD\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 800; end_line = 802;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let data = format!( \"# Snapshot file\\n\\0\\0AUTH_HEADER\\0\
      typeset -xT AUTH_HEADER header=( '{first}' '{last}' ) ''\\n\
      \\0\\0\" );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 841; end_line = 841;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let script = format!(\"printf '%s' {word}\");" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 874; end_line = 874;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let brokered_keys = vec![\"VENDOR_PASSWORD\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 908; end_line = 911;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = format!( \"# aliases\\n{}\\n# exports 0\\\
      n\", String::from_utf8(output.stdout)? );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 961; end_line = 961;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let body = format!(\"printf '%s' {}\", shlex::try_quote(real\
      )?);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 998; end_line = 1001;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let capture = format!( \"helper() {{ local name=captured; {p\
      refix} {name}={}; }}\\ntypeset -f helper\", shlex::try_quote\
      (&body)? );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1234; end_line = 1249;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut expressions = vec![ r#\"\"`printf '%s' 'password\\$a\
      bcdefghijklmno'`\"\"#, r#\"`printf '%s' 'password\\$abcdefgh\
      ijklmno'`\"#, r#\"\"`printf '%s' \\`printf '%s' 'password\\\
      \\\\$abcdefghijklmno'\\``\"\"#, r#\"\"${EMPTY-`printf '%s' '\
      password\\\"abcdefghijklmno'`}\"\"#, r#\"$\"token_ab'cdefghi\
      jklmnopqrstuvwx\"\"#, r#\"prefix$\"token_ab'cdefghijklmnopqr\
      stuvwx\"\"#, r#\"$\"token_ab'cdefghijklmnopqrstuvwx\"\"${EMP\
      TY-}\"\"#, r#\"$'token_\\c\\\\abcdefghijklmnopqrstuvwx'\"#, \
      r#\"\"$(printf '%s' $'token_\\c\\\\abcdefghijklmnopqrstuvwx'\
      )\"\"#, r#\"$'token_\\C-Aabcdefghijklmnopqrstuvwx'\"#, r#\"$\
      'token_\\C-\\x41abcdefghijklmnopqrstuvwx'\"#, r#\"$'token_\\\
      C-\\101abcdefghijklmnopqrstuvwx'\"#, r#\"$'token_\\C-\\u0041\
      abcdefghijklmnopqrstuvwx'\"#, r#\"$'token_\\C\\101abcdefghij\
      klmnopqrstuvwx'\"#, ];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1261; end_line = 1261;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let initializer = format!(r#\"([0]=$'{escape}' [1]=\"passwor\
      d\\$abcdefghijklmno\")\"#);" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1284; end_line = 1284;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let body = format!(\"printf '%s' {expression}\");" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1292; end_line = 1295;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut captures = vec![ format!(\"helper() {{ {body}; }}\\n\
      typeset -f helper\"), format!(\"alias helper=\\\"$ALIAS_VALU\
      E\\\"\\n{aliases}\"), ];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1369; end_line = 1369;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keys = vec![\"GH_TOKEN\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1489; end_line = 1489;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let brokered_keys = vec![\"VENDOR_PASSWORD\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1754; end_line = 1754;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let brokered_keys = vec![\"GH_TOKEN\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1792; end_line = 1792;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keys = vec![\"GH_TOKEN\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1898; end_line = 1898;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let brokered_keys = vec![\"GH_TOKEN\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1925; end_line = 1926;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = format!(\"# Snapshot file\\n\\0\\0AUTH_HE\
      ADER\\0export AUTH_HEADER='Bearer {real}'\\n\\0\\0\");" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1969; end_line = 1969;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keys = vec![\"VENDOR_PASSWORD\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1987; end_line = 1989;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = format!( \"# Snapshot file\\n\\0\\0AUTH_H\
      EADER\\0export AUTH_HEADER='Bearer {captured}'\\n\\0\\0\" );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2047; end_line = 2047;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let keys = vec![\"VENDOR_PASSWORD\".to_string()];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2048; end_line = 2050;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = format!( \"# Snapshot file\\n\\0\\0AUTH_H\
      EADER\\0export AUTH_HEADER='Bearer {captured}'\\n\\0READONLY\
      _HEADER\\0declare -rx READONLY_HEADER='Bearer {captured}'\\n\
      \\0\\0\" );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2141; end_line = 2144;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut snapshot = format!( \"# Snapshot file\\n# aliases 1\
      \\nalias helper='tool {escaped}'\\n# exports 0\\n\", escaped \
      = real.replace('\\'', r#\"'\\''\"#), );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2167; end_line = 2171;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_path = format!( \"{}:{}:/usr/bin:/bin\", path_w\
      ith_spaces.display(), plain_path.display() );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2172; end_line = 2177;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let zshrc = format!( \"export -UT PATH path=('{}' '{}' '{}' \
      /usr/bin /bin)\\n\", path_with_spaces.display(), plain_path.\
      display(), plain_path.display() );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2316; end_line = 2318;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let setup = format!( \"{options}\\nhelper() {{ printf helper\
      ; }}\\nfunction : () {{ exit 41; }}\\nalias snapshot_alias=\
      \\\"printf 'one''two'\\\"\\n\" );" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2345; end_line = 2346;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = format!(\"{restore}\\n\\\\alias snapshot_alias\
      \\neval snapshot_alias\\nhelper\\n\");" };
  { source = "tools/benches/tool_catalog.rs"; line = 31; end_line = 31;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let path = format!(\"tests/fixtures/json_schema_policy/{name\
      }.json\");" };
  { source = "tools/src/catalog_tool_message_tests.rs"; line = 29; end_line = 36;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut catalog = json!({ \"type\": \"object\", \"properties\
      \": { \"text\": {\"type\": \"string\", \"description\": \"Ca\
      talog guidance.\", \"encrypted\": false}, \"title\": {\"type\
      \": \"string\"}, \"path\": {\"type\": \"string\"} } });" };
  { source = "tools/src/code_mode_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let output = json!({\"type\": \"object\", \"properties\": {\
      \"ok\": {\"type\": \"boolean\"}}});" };
  { source = "tools/src/code_mode_tests.rs"; line = 75; end_line = 78;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = json!({ \"type\": \"object\", \"properties\": {\
      \"a/~\": {\"allOf\": [{\"properties\": {}}, {\"type\": \"obj\
      ect\", \"properties\": {}}]}} });" };
  { source = "tools/src/code_mode_tests.rs"; line = 162; end_line = 162;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let signature = format!(\"signup(args: {args}): Promise<numb\
      er>;\");" };
  { source = "tools/src/image_detail_tests.rs"; line = 88; end_line = 104;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut items = vec![ FunctionCallOutputContentItem::InputTe\
      xt { text: \"header\".to_string(), }, FunctionCallOutputCont\
      entItem::InputImage { image: ImageReference::Inline { image_\
      url: Arc::from(\"data:image/png;base64,AAA\"), }, detail: So\
      me(ImageDetail::Original), }, FunctionCallOutputContentItem:\
      :InputImage { image: ImageReference::Inline { image_url: Arc\
      ::from(\"data:image/png;base64,BBB\"), }, detail: Some(Image\
      Detail::Low), }, ];" };
  { source = "tools/src/json_schema/compaction_tests.rs"; line = 5; end_line = 72;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut schema = serde_json::json!({ \"type\": \"object\", \
      \"properties\": { \"object_parent\": { \"type\": \"object\", \
      \"properties\": { \"complex\": { \"type\": \"object\", \"pr\
      operties\": { \"nested\": { \"type\": \"object\", \"properti\
      es\": { \"leaf\": { \"type\": \"string\" } } } } }, \"scalar\
      \": { \"type\": \"string\" } } }, \"array_parent\": { \"type\
      \": \"array\", \"items\": { \"type\": \"object\", \"properti\
      es\": { \"nested\": { \"type\": \"object\", \"properties\": \
      { \"leaf\": { \"type\": \"string\" } } } } } }, \"map_parent\
      \": { \"type\": \"object\", \"additionalProperties\": { \"ty\
      pe\": \"object\", \"properties\": { \"nested\": { \"type\": \
      \"object\", \"properties\": { \"leaf\": { \"type\": \"string\
      \" } } } } } }, \"union_parent\": { \"anyOf\": [ { \"type\": \
      \"object\", \"properties\": { \"nested\": { \"type\": \"obj\
      ect\", \"properties\": { \"leaf\": { \"type\": \"string\" } \
      } } } }, { \"type\": \"string\" } ] } } });" };
  { source = "tools/src/json_schema_tests.rs"; line = 13; end_line = 17;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let parameters = serde_json::json!({ \"type\": \"object\", \
      \"properties\": {\"paths\": {\"type\": \"array\"}}, \"$defs\
      \": {\"unused\": {\"type\": \"string\"}} });" };
  { source = "tools/src/json_schema_tests.rs"; line = 927; end_line = 941;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let input_schema = serde_json::json!({ \"type\": \"object\", \
      \"description\": \"x\".repeat(5_500), \"properties\": { \"m\
      etadata\": { \"$ref\": \"#/$defs/metadata\", \"encrypted\": \
      true } }, \"$defs\": { \"metadata\": { \"type\": \"string\", \
      \"description\": \"Metadata value\" } } });" };
  { source = "tools/src/json_schema_tests.rs"; line = 986; end_line = 1011;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let input = serde_json::json!({ \"type\": \"object\", \"prop\
      erties\": { \"event\": { \"type\": \"object\", \"title\": \"\
      Calendar event\", \"properties\": { \"recurrence\": { \"type\
      \": \"object\", \"examples\": [ { \"encrypted\": true, \"pay\
      load\": \"x\".repeat(5_500) } ], \"properties\": { \"pattern\
      \": { \"type\": \"string\", \"title\": \"Recurrence pattern\
      \" } } } } } } });" };
  { source = "tools/src/json_schema_tests.rs"; line = 1197; end_line = 1210;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let variants = vec![ serde_json::json!({ \"type\": \"string\
      \", \"enum\": [\"first \".repeat(400)] }), serde_json::json!\
      ({ \"type\": \"string\", \"enum\": [\"second \".repeat(400)] \
      }), serde_json::json!({ \"type\": \"string\", \"enum\": [\"\
      third \".repeat(400)] }), ];" };
  { source = "tools/src/mcp_tool.rs"; line = 77; end_line = 96;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut schema = json!({ \"type\": \"object\", \"properties\
      \": { \"content\": { \"type\": \"array\", \"items\": { \"typ\
      e\": \"object\" } }, \"structuredContent\": null, \"isError\
      \": { \"type\": \"boolean\" }, \"_meta\": { \"type\": \"obje\
      ct\" } }, \"required\": [\"content\"], \"additionalPropertie\
      s\": false });" };
  { source = "tools/src/mcp_tool_tests.rs"; line = 19; end_line = 24;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let input_schema = serde_json::json!({ \"type\": \"object\", \
      \"properties\": {\"query\": {\"type\": \"string\", \"descri\
      ption\": \"parameter guidance \195\169 \".repeat(400)}}, \"r\
      equired\": [\"query\"], \"additionalProperties\": false, });" };
  { source = "tools/src/mcp_tool_tests.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let description = format!(\"{}\195\169\", \"a\".repeat(super\
      ::MAX_MCP_TOOL_DESCRIPTION_BYTES - 1));" };
  { source = "tools/src/output_schema_tests.rs"; line = 55; end_line = 55;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let value = serde_json::json!({\"description\": \"An output \
      schema\"});" };
  { source = "tools/src/response_history.rs"; line = 108; end_line = 116;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut items = vec![ message(\"system\", \"system\"), messa\
      ge(\"user\", \"old user\"), message(\"assistant\", \"old ass\
      istant\"), message(\"user\", \"previous user\"), message(\"a\
      ssistant\", \"previous assistant\"), message(\"user\", \"cur\
      rent user\"), message(\"assistant\", \"later assistant\"), ]\
      ;" };
  { source = "tools/src/response_history.rs"; line = 133; end_line = 138;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = vec![ message(\"user\", \"previous user\"), \
      message(\"assistant\", &long_assistant), message(\"assistant\
      \", \"after budget\"), message(\"user\", \"current user\"), \
      ];" };
  { source = "tools/src/responses_api_tests.rs"; line = 20; end_line = 28;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut expected_wire_shape = json!({ \"name\": \"apply_patc\
      h\", \"description\": \"Apply a patch\", \"format\": { \"typ\
      e\": \"grammar\", \"syntax\": \"lark\", \"definition\": \"st\
      art: \\\"patch\\\"\", }, });" };
  { source = "tools/src/tool_discovery_tests.rs"; line = 27; end_line = 38;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discoverable_tools = vec![ connector.clone(), Discoverab\
      leTool::Plugin(Box::new(DiscoverablePluginInfo { id: \"slack\
      @openai-curated\".to_string(), remote_plugin_id: None, name: \
      \"Slack\".to_string(), description: Some(\"Search Slack mes\
      sages\".to_string()), has_skills: true, mcp_server_names: ve\
      c![\"slack\".to_string()], app_connector_ids: vec![\"connect\
      or_slack\".to_string()], })), ];" };
  { source = "tools/src/tool_spec_tests.rs"; line = 251; end_line = 262;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let specs = vec![ToolSpec::Function(ResponsesApiTool { name: \
      \"demo\".to_string(), description: \"A demo tool\".to_strin\
      g(), strict: false, defer_loading: None, parameters: JsonSch\
      ema::object( BTreeMap::new(), None, None, ), output_schema: \
      None, })];" };
]
