(*
   Completeness deepening round 52 (2026-12-25, tools line):
   body-level remaining literal-value let bindings
   [let <pat> = <literal>;] (476 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_literal_value_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies remaining crates 246 occurrences (test-file 116;
   shell-command 101, apply-patch 41, code-mode-runtime 26,
   execpolicy 16, git-utils 15, code-mode-host 13,
   code-mode-protocol 10, tools 9, file-search 5, code-mode 3,
   exec-server-protocol 3, ext/goal 3, file-system 1)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ident] / [mut-ident] / [tuple]),
   literal_kind ([string] / [byte-string] / [array] /
   [tuple] / [numeric] / [bool]), context (what immediately
   precedes the binding), terminator ([semicolon]) and
   binding text verbatim with whitespace outside string
   literals collapsed (comments dropped where collapsing
   would let them swallow code), in source order. ococ
   overlap: OCaml spells these values with its own string,
   array, tuple, numeric and boolean literals and has no
   Rust byte-string or raw-string surface; registered
   only, no replacement.
*)

open Codex_body_let_literal_value_semantics

let bodied_occurrences = 246

let all_occurrences : literal_value_let list = [
  { source = "apply-patch/src/file_update.rs"; line = 128; end_line = 128;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut old_start = 0;" };
  { source = "apply-patch/src/file_update.rs"; line = 129; end_line = 129;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut new_start = 0;" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 48; end_line = 55;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_diff = r#\"@@ -1,4 +1,4 @@\n foo\n-bar\n+BAR\n baz\n-qu\
      x\n+QUX\n\"#;" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 96; end_line = 100;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_diff = r#\"@@ -1,2 +1,2 @@\n-foo\n+FOO\n bar\n\"#;" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 142; end_line = 146;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_diff = r#\"@@ -2,2 +2,2 @@\n bar\n-baz\n+BAZ\n\"#;" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 182; end_line = 185;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_diff = r#\"@@ -3 +3,2 @@\n baz\n+quux\n\"#;" };
  { source = "apply-patch/src/file_update_tests.rs"; line = 234; end_line = 244;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_diff = r#\"@@ -1,6 +1,7 @@\n a\n-b\n+B\n c\n d\n-e\n+E\
      \n f\n+g\n\"#;" };
  { source = "apply-patch/src/invocation.rs"; line = 282; end_line = 282;
    pattern_kind = "tuple"; literal_kind = "tuple";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut dir, mut physical) = (cwd.clone(), physical_cwd.clone());" };
  { source = "apply-patch/src/invocation.rs"; line = 310; end_line = 310;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut offset = 0;" };
  { source = "apply-patch/src/invocation.rs"; line = 610; end_line = 610;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let script = \"*** Begin Patch\\n*** Add File: foo\\n+hi\\n*** End P\
      atch\";" };
  { source = "apply-patch/src/invocation.rs"; line = 822; end_line = 822;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let script = \"apply_patch foo <<'PATCH'\\n*** Begin Patch\\n*** Add\
       File: foo\\n+hi\\n*** End Patch\\nPATCH\";" };
  { source = "apply-patch/src/invocation.rs"; line = 851; end_line = 851;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let relative_path = \"source.txt\";" };
  { source = "apply-patch/src/invocation.rs"; line = 905; end_line = 905;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let worktree_rel = \"nested/alt\";" };
  { source = "apply-patch/src/invocation.rs"; line = 909; end_line = 909;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source_name = \"old.txt\";" };
  { source = "apply-patch/src/invocation.rs"; line = 910; end_line = 910;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dest_name = \"renamed.txt\";" };
  { source = "apply-patch/src/lib.rs"; line = 1282; end_line = 1282;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = \"import asyncio  # local import \\u{2013} avoids top\
      \\u{2011}level dep\\n\";" };
  { source = "apply-patch/src/lib.rs"; line = 1308; end_line = 1308;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = \"import asyncio  # HELLO\\n\";" };
  { source = "apply-patch/src/parser.rs"; line = 426; end_line = 427;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: file.txt\\n@@\\n+qu\
      ux\\n*** End of File\\n\\n*** End Patch\";" };
  { source = "apply-patch/src/parser.rs"; line = 553; end_line = 557;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch_text = r#\"*** Begin Patch\n*** Update File: file2.py\n im\
      port foo\n+bar\n*** End Patch\"#;" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 43; end_line = 43;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "block-head"; terminator = "semicolon";
    text = "let mut ok = true;" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 56; end_line = 56;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "block-head"; terminator = "semicolon";
    text = "let mut ok = true;" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 98; end_line = 98;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "block-head"; terminator = "semicolon";
    text = "let mut ok = true;" };
  { source = "apply-patch/src/streaming_parser.rs"; line = 537; end_line = 537;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut max_hunk_count = 0;" };
  { source = "apply-patch/src/text_file.rs"; line = 38; end_line = 38;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut line_start = 0;" };
  { source = "apply-patch/src/text_file.rs"; line = 39; end_line = 39;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cursor = 0;" };
  { source = "apply-patch/src/text_file.rs"; line = 87; end_line = 87;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut source_index = 0;" };
  { source = "apply-patch/tests/suite/cli.rs"; line = 14; end_line = 14;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file = \"cli_test.txt\";" };
  { source = "apply-patch/tests/suite/cli.rs"; line = 55; end_line = 55;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let file = \"cli_test_stdin.txt\";" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 71; end_line = 71;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: approved/file.txt\\\
      n@@\\n-original\\n+changed\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/no_follow.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Add File: new/file.txt\\n+origin\
      al\\n*** Update File: new/file.txt\\n*** Move to: moved/file.txt\\n@\
      @\\n-original\\n+changed\\n*** Add File: remove.txt\\n+remove\\n*** \
      Delete File: remove.txt\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 54; end_line = 54;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Add File: nested/new.txt\\n+crea\
      ted\\n*** Delete File: delete.txt\\n*** Update File: modify.txt\\n@@\
      \\n-line2\\n+changed\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: multi.txt\\n@@\\n-l\
      ine2\\n+changed2\\n@@\\n-line4\\n+changed4\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: overlapping.txt\\n@\
      @\\n-one\\n+first\\n@@\\n-one\\n+second\\n*** End of File\\n*** End \
      Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: crlf.txt\\n@@\\n-on\
      e\\n+uno\\n@@\\n two\\n+\\n+between\\n three\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: trailing_blank.txt\
      \\n@@\\n+new\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 133; end_line = 133;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: cr.txt\\n@@\\n-one\
      \\n+uno\\n@@\\n two\\n+\\n+between\\n three\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 145; end_line = 146;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: repeated.txt\\n@@\\\
      n-a\\n-b\\n+b\\n+b\\n+a\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 153; end_line = 154;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: repeated_context.tx\
      t\\n@@\\n-same\\n same\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: mixed.txt\\n@@\\n o\
      ne\\n two\\n-three\\n+THREE\\n four\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 173; end_line = 174;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: no_trailing_newline\
      .txt\\n@@\\n-one\\n+ONE\\n*** End Patch\";" };
  { source = "apply-patch/tests/suite/tool.rs"; line = 192; end_line = 192;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let patch = \"*** Begin Patch\\n*** Update File: old/name.txt\\n*** \
      Move to: renamed/dir/name.txt\\n@@\\n-old content\\n+new content\\n*\
      ** End Patch\";" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 314; end_line = 318;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let aliases = [ (None, Some(\"functions\".to_string())), (Some(Strin\
      g::new()), None), (Some(\"functions\".to_string()), Some(String::new\
      ())), ];" };
  { source = "code-mode-host/tests/grpc.rs"; line = 229; end_line = 229;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback = r#\"{ \"rows\": [ { \"z\": \"ok\", \"a\": 1.0 } ] }\"\
      #;" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1522; end_line = 1522;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut replacement_cell_ids = [callback_cell_id.as_str(), concurren\
      t_cell_id.as_str()];" };
  { source = "code-mode-host/tests/grpc/image_cancellation_tests.rs"; line = 9; end_line = 25;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let source = r#\"\nlet calls = 0;\nconst deadline = Date.now() + 600\
      00;\nconst value = {\n    get image_url() {\n        switch (++calls\
      ) {\n            case 1: image(value); return \"\";\n            cas\
      e 2: throw new Error(\"enter fallback\");\n            default:\n   \
                   notify(\"started\");\n                while (Date.now()\
       < deadline) {}\n                return \"\";\n        }\n    }\n};\
      \ntry { image(value); } catch { text(calls); }\n\"#;" };
  { source = "code-mode-host/tests/grpc_tcp.rs"; line = 34; end_line = 34;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = \"GET /healthz HTTP/1.1\\r\\nHost: localhost\\r\\nConn\
      ection: close\\r\\n\\r\\n\";" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endings = [\"\", \"throw new Error('timed failure');\"];" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 132; end_line = 132;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let endings = [\"\", \"throw new Error('timed failure');\"];" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 64; end_line = 70;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let source = r#\"\n            export function run() {\n            \
          const promise = Promise.reject(Error('tracked failure'));\n     \
                 promise.catch(() => {});\n                return promise;\
      \n            }\n        \"#;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let source = \"export function run() { return new Promise(() => {});\
       }\";" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 157; end_line = 164;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let source = r#\"\n            const resolvers = [];\n            ex\
      port function wait() { return new Promise(resolve => resolvers.push(\
      resolve)); }\n            export function finish() {\n              \
        for (const resolve of resolvers) resolve('done');\n               \
       return 'finished';\n            }\n        \"#;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 285; end_line = 317;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ ( \"import 'forbidden';\", \"invalid_program\", \"modu\
      le imports are unavailable\", ), ( \"await import('forbidden');\", \
      \"execution_failed\", \"Not supported\", ), (\"eval('1 + 1');\", \"e\
      xecution_failed\", \"EvalError\"), ( \"new Function('return 1')();\"\
      , \"execution_failed\", \"EvalError\", ), ( \"WebAssembly;\", \"exec\
      ution_failed\", \"WebAssembly is not defined\", ), ( \"new ArrayBuff\
      er(1);\", \"execution_failed\", \"ArrayBuffer is not defined\", ), (\
       \"new Uint8Array(1);\", \"execution_failed\", \"Uint8Array is not d\
      efined\", ), ];" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 368; end_line = 380;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let source = r#\"\n            let n = 0;\n            export functi\
      on count() { return String(++n); }\n            export function caug\
      ht() {\n                const p = Promise.reject('handled');\n      \
                p.catch(() => {});\n                return 'ok';\n        \
          }\n            export function detached() {\n                Pro\
      mise.resolve().then(() => { throw Error('detached failure'); });\n  \
                    return 'ok';\n            }\n        \"#;" };
  { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 434; end_line = 434;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = \"export function loop() { while (true) {} }\";" };
  { source = "code-mode-protocol/src/description.rs"; line = 408; end_line = 408;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut omitted_tools = false;" };
  { source = "code-mode-protocol/src/description.rs"; line = 992; end_line = 1031;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled_tools = [ ToolDefinition { name: \"mcp__sample__alpha-to\
      ol\".to_string(), tool_name: ToolName::namespaced(\"mcp__sample__\",\
       \"alpha-tool\"), description: \"First tool\".to_string(), kind: Cod\
      eModeToolKind::Function, input_schema: Some(json!({ \"type\": \"obje\
      ct\", \"properties\": { \"city\": { \"type\": \"string\" } }, \"requ\
      ired\": [\"city\"], \"additionalProperties\": false })), signature: \
      None, input_schema_max_bytes: None, output_schema: Some(mcp_call_too\
      l_result_schema(json!({ \"type\": \"object\", \"properties\": { \"ok\
      \": { \"type\": \"boolean\" } }, \"required\": [\"ok\"], \"additiona\
      lProperties\": false }))), }, ToolDefinition { name: \"mcp__sample__\
      beta\".to_string(), tool_name: ToolName::namespaced(\"mcp__sample__\
      \", \"beta\"), description: \"Second tool\".to_string(), kind: CodeM\
      odeToolKind::Function, input_schema: Some(json!({ \"type\": \"object\
      \", \"properties\": {}, \"additionalProperties\": false })), signatu\
      re: None, input_schema_max_bytes: None, output_schema: Some(mcp_call\
      _tool_result_schema(json!({ \"type\": \"object\", \"properties\": {}\
      , \"additionalProperties\": false }))), }, ];" };
  { source = "code-mode-protocol/src/description.rs"; line = 1316; end_line = 1325;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let deferred_tools = [ToolDefinition { name: \"deferred_tool\".to_st\
      ring(), tool_name: ToolName::plain(\"deferred_tool\"), description: \
      \"Deferred tool\".to_string(), kind: CodeModeToolKind::Function, inp\
      ut_schema: None, signature: None, input_schema_max_bytes: None, outp\
      ut_schema: None, }];" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 104; end_line = 113;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let enabled_tools = [ToolDefinition { name: \"alpha\".to_string(), t\
      ool_name: ToolName::plain(\"alpha\"), description: \"First tool\".to\
      _string(), kind: CodeModeToolKind::Function, input_schema: None, sig\
      nature: None, input_schema_max_bytes: None, output_schema: None, }];" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 114; end_line = 130;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deferred_tools = [ToolDefinition { name: \"mcp__sample__beta\".t\
      o_string(), tool_name: ToolName::namespaced(\"mcp__sample__\", \"bet\
      a\"), description: \"Deferred tool\".to_string(), kind: CodeModeTool\
      Kind::Function, input_schema: None, signature: None, input_schema_ma\
      x_bytes: None, output_schema: Some(json!({ \"type\": \"object\", \"p\
      roperties\": { \"content\": { \"type\": \"array\", \"items\": { \"ty\
      pe\": \"object\" } }, \"isError\": { \"type\": \"boolean\" }, \"_met\
      a\": { \"type\": \"object\" } } })), }];" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let declaration = \"### `alpha`\\nFirst tool\\n\\nexec tool declarat\
      ion:\\n```ts\\ndeclare const tools: { alpha(args: unknown): Promise<\
      unknown>; };\\n```\";" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 193; end_line = 202;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let deferred_tools = [ToolDefinition { name: \"deferred_tool\".to_st\
      ring(), tool_name: ToolName::plain(\"deferred_tool\"), description: \
      \"Deferred tool\".to_string(), kind: CodeModeToolKind::Function, inp\
      ut_schema: None, signature: None, input_schema_max_bytes: None, outp\
      ut_schema: None, }];" };
  { source = "code-mode-protocol/src/description_override_tests.rs"; line = 292; end_line = 301;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let deferred_tools = [ToolDefinition { name: \"deferred_echo\".to_st\
      ring(), tool_name: ToolName::plain(\"deferred_echo\"), description: \
      \"Echo a value.\".to_string(), kind: CodeModeToolKind::Function, inp\
      ut_schema: None, signature: None, input_schema_max_bytes: None, outp\
      ut_schema: None, }];" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 688; end_line = 688;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut index = 0;" };
  { source = "code-mode-protocol/src/json_schema_types_tests.rs"; line = 215; end_line = 215;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let open = \"({ [key: string]: unknown } | object & { [Symbol.iterat\
      or]?: never })\";" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 130; end_line = 130;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut pending_frontier_ready = false;" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 133; end_line = 133;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut termination = false;" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 134; end_line = 134;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runtime_closed = false;" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 135; end_line = 135;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runtime_paused = false;" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 136; end_line = 136;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut runtime_failure_reported = false;" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 662; end_line = 662;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut commit_ran = false;" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 87; end_line = 87;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let items = [text(\"first\"), image(\"image\".into()), audio(\"audio\
      \".into())];" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 305; end_line = 305;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let label = \"Script error:\\n\";" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 114; end_line = 114;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut notices = [((0, 0), OutputOmission::default()); MAX_POSITION\
      ED_NOTICES + 1];" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 115; end_line = 115;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut notice_count = 0;" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 117; end_line = 117;
    pattern_kind = "mut-ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut summary_position = (formatted.len(), 0);" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 49; end_line = 50;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wav = \"data:audio/wav;base64,UklGRiYAAABXQVZFZm10IBAAAAABAAEAwF\
      0AAIC7AAACABAAZGF0YQIAAAAAAA==\";" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let count = 16_384;" };
  { source = "code-mode-runtime/src/runtime/mcp_result_tests.rs"; line = 9; end_line = 9;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let raw = r#\"{\"extra\":1e+27,\"content\":[{\"text\":\" [\\\"\\\\u0\
      061\\\", true] \",\"type\":\"text\"}],\"structuredContent\":[\"a\",t\
      rue],\"last\":42}\"#;" };
  { source = "code-mode-runtime/src/runtime/mcp_result_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let raw = r#\"{\"content\":[{\"type\":\"text\",\"text\":\"[1.0,1e0,-\
      12.300E+2,0.0120,1000000000000000000000,0.0]\"}],\"structuredContent\
      \":[1,1,-1230,12e-3,1e+21,0]}\"#;" };
  { source = "code-mode-runtime/src/runtime/mcp_result_tests.rs"; line = 31; end_line = 31;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let raw = r#\"{\"structuredContent\":null,\"content\":[{\"type\":\"t\
      ext\",\"text\":\"null\"}]}\"#;" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 281; end_line = 281;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let source = \"yield_control(); text('before'); throw 'start:' + '🎷'\
      .repeat(4096) + ':end';\";" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 974; end_line = 1023;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = r#\"\nstore(\"healthy\", 42);\nfunction rejects(value, \
      message) {\n    let error;\n    try { store(\"healthy\", value); } c\
      atch (e) { error = String(e); }\n    if (!message.test(error ?? \"\"\
      )) throw new Error(`expected ${message}; got ${error ?? \"no error\"\
      }`);\n}\nconst keys = [\"$serde_json::private::RawValue\", \"$serde_\
      json::private::Number\"];\nfor (const key of keys) {\n    for (const\
       value of [\n        {[key]: \"123\"},\n        {first: 0, [key]: \"\
      null\"},\n        [{[key]: \"123\"}],\n        JSON.parse('{\"\\\\u0\
      024' + key.slice(1) + '\":\"123\"}'),\n    ]) rejects(value, /reserv\
      ed JSON object key/);\n\n    // Marker text in strings and longer ke\
      ys must remain valid.\n    const literal = ['{\"' + key + '\":\"123\
      \"}', {['prefix\"' + key]: key}];\n    store(\"literal\", literal);\
      \n    if (JSON.stringify(load(\"literal\")) !== JSON.stringify(liter\
      al)) throw \"changed literal\";\n}\nfor (const segments of [2, 5]) {\
      \n    let encoded = \"0\";\n    for (let i = 0; i < segments; i++) {\
      \n        encoded = \"[\".repeat(80) + encoded + \"]\".repeat(80);\n\
              if (i < segments - 1) encoded = JSON.stringify({[keys[0]]: e\
      ncoded});\n    }\n    // Exercise Serde's depth reset without first \
      requiring a deep V8 object.\n    rejects({[keys[0]]: encoded}, /rese\
      rved JSON object key/);\n}\nlet value = 0;\nfor (let depth = 1; dept\
      h <= 160; depth++) {\n    value = [value];\n    if (depth === 127) {\
      \n        try {\n            store(\"boundary\", value);\n          \
        if (JSON.stringify(load(\"boundary\")) !== JSON.stringify(value)) \
      throw \"changed boundary\";\n        } catch (e) {\n            // V\
      8 can reach its stack limit before Serde's depth limit on Windows.\n\
                  if (!String(e).includes(\"Maximum call stack size exceed\
      ed\")) throw e;\n        }\n    }\n    if (depth === 128 || depth ==\
      = 160) rejects(value, /recursion limit exceeded|Maximum call stack s\
      ize exceeded/);\n}\nconst normal = {toJSON() { return [undefined, Na\
      N, Infinity, 1.25, 1e100]; }};\nstore(\"normal\", normal);\nif (JSON\
      .stringify(load(\"normal\")) !== JSON.stringify(normal)) throw \"cha\
      nged normal JSON\";\ntext(\"ok\");\nstore(\"healthy\", {[keys[0]]: \
      \"null\"});\n\"#;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1430; end_line = 1437;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = r#\"\nconst entry = ALL_TOOLS[0];\nconst name = entry.n\
      ame;\nentry.name = \"local\";\nconst callback = tools[name];\ntools[\
      name] = null;\ntext(JSON.stringify([name, typeof callback, ALL_TOOLS\
      [0].name, tools[name]]));\n\"#;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1468; end_line = 1491;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = r#\"\nlet setterCalls = 0;\nObject.defineProperty(Objec\
      t.prototype, \"name\", {\n  configurable: true,\n  set(value) { sett\
      erCalls++; globalThis.ALL_TOOLS = []; }\n});\nfor (const key of [\"d\
      escription\", \"echo\"]) {\n  Object.defineProperty(Object.prototype\
      , key, {\n    configurable: true,\n    set(value) { setterCalls++; }\
      \n  });\n}\nObject.defineProperty(Array.prototype, \"0\", {\n  confi\
      gurable: true,\n  set(value) { setterCalls++; }\n});\nconst entry = \
      ALL_TOOLS[0];\nconst callback = tools.echo;\ndelete Object.prototype\
      .name;\ndelete Object.prototype.description;\ndelete Object.prototyp\
      e.echo;\ndelete Array.prototype[0];\ntext(JSON.stringify([entry.name\
      , entry.description, typeof callback, setterCalls]));\n\"#;" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1546; end_line = 1629;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = [ \"AggregateError\", \"ALL_TOOLS\", \"Array\", \"Arr\
      ayBuffer\", \"AsyncDisposableStack\", \"BigInt\", \"BigInt64Array\",\
       \"BigUint64Array\", \"Boolean\", \"clearTimeout\", \"DataView\", \"\
      Date\", \"DisposableStack\", \"Error\", \"EvalError\", \"Finalizatio\
      nRegistry\", \"Float16Array\", \"Float32Array\", \"Float64Array\", \
      \"Function\", \"Infinity\", \"Int16Array\", \"Int32Array\", \"Int8Ar\
      ray\", \"Intl\", \"Iterator\", \"JSON\", \"Map\", \"Math\", \"NaN\",\
       \"Number\", \"Object\", \"Promise\", \"Proxy\", \"RangeError\", \"R\
      eferenceError\", \"Reflect\", \"RegExp\", \"Set\", \"String\", \"Sup\
      pressedError\", \"Symbol\", \"SyntaxError\", \"Temporal\", \"TypeErr\
      or\", \"URIError\", \"Uint16Array\", \"Uint32Array\", \"Uint8Array\"\
      , \"Uint8ClampedArray\", \"WeakMap\", \"WeakRef\", \"WeakSet\", \"__\
      codexContentItems\", \"add_content\", \"as_settled\", \"audio\", \"c\
      ontent\", \"decodeURI\", \"decodeURIComponent\", \"encodeURI\", \"en\
      codeURIComponent\", \"escape\", \"exit\", \"eval\", \"generatedImage\
      \", \"globalThis\", \"image\", \"isFinite\", \"isNaN\", \"load\", \"\
      notify\", \"parseFloat\", \"parseInt\", \"setTimeout\", \"store\", \
      \"stream_settled\", \"text\", \"tools\", \"undefined\", \"unescape\"\
      , \"yield_control\", ];" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2151; end_line = 2161;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = [ \"single\", \"set\", \"generator\", \"caught iterat\
      or error\", \"next\", \"first\", \"next\", \"closed\", \"content exp\
      ects one MCP ContentBlock\", ];" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 2407; end_line = 2408;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let image_url = \"Error executing tool exec: Expected at least one m\
      essage to convert to CallToolResult\";" };
  { source = "code-mode-runtime/src/ui/transport_tests.rs"; line = 57; end_line = 57;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let payloads = [b\"abc\".as_slice(), b\"\", b\"hi\\0\"];" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 214; end_line = 214;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = \"if (typeof sendMsgToUser === 'function') await sendMs\
      gToUser('private'); text(typeof sendMsgToUser);\";" };
  { source = "code-mode-runtime/tests/tool_preloads.rs"; line = 215; end_line = 216;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ambiguous = \"ambiguous binding: tool preload #1 for `mcp__codex\
      _apps__user_message_send_message`\";" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 197; end_line = 197;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let operation = \"session opening\";" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 199; end_line = 199;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut retries = 0;" };
  { source = "code-mode/src/tool_catalog_tests.rs"; line = 12; end_line = 21;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tools = [ToolDefinition { name: \"echo\".to_string(), tool_n\
      ame: ToolName::namespaced(\"work\", \"echo\"), description: String::\
      new(), kind: CodeModeToolKind::Function, signature: None, input_sche\
      ma: None, input_schema_max_bytes: None, output_schema: None, }];" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 314; end_line = 314;
    pattern_kind = "ident"; literal_kind = "bool";
    context = "after-attribute"; terminator = "semicolon";
    text = "let windows_mxc = false;" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 17; end_line = 40;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let messages = [ JSONRPCMessage::Request(JSONRPCRequest { id: Reques\
      tId::Integer(1), method: \"request\".to_string(), params: Some(json!\
      ({\"items\": [1, 2, 3]})), trace: None, }), JSONRPCMessage::Notifica\
      tion(JSONRPCNotification { method: \"notification\".to_string(), par\
      ams: Some(json!({\"enabled\": true})), }), JSONRPCMessage::Response(\
      JSONRPCResponse { id: RequestId::String(\"response\".to_string()), r\
      esult: json!({\"value\": \"ok\"}), }), JSONRPCMessage::Error(JSONRPC\
      Error { error: JSONRPCErrorError { code: -32603, data: Some(json!({\
      \"retryable\": false})), message: \"failed\".to_string(), }, id: Req\
      uestId::Integer(2), }), ];" };
  { source = "exec-server-protocol/src/rpc_tests.rs"; line = 53; end_line = 53;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let encoded = r#\"{\"method\":\"numbers\",\"params\":{\"decimal\":1.\
      5,\"exponent\":1e100,\"largeInteger\":18446744073709551616}}\"#;" };
  { source = "execpolicy/src/sandbox_migration_tests.rs"; line = 48; end_line = 49;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let post_migration_policy = r#\"prefix_rule(pattern=[\"git\"], decis\
      ion=\"allow\")\n\"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 106; end_line = 111;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nnetwork_rule(host = \"google.com\", protocol \
      = \"http\", decision = \"allow\")\nnetwork_rule(host = \"api.github.\
      com\", protocol = \"https\", decision = \"allow\")\nnetwork_rule(hos\
      t = \"blocked.example.com\", protocol = \"https\", decision = \"deny\
      \")\nnetwork_rule(host = \"prompt-only.example.com\", protocol = \"h\
      ttps\", decision = \"prompt\")\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 145; end_line = 149;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"git\", \"statu\
      s\"],\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 172; end_line = 178;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"rm\"],\n    de\
      cision = \"forbidden\",\n    justification = \"destructive command\"\
      ,\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 204; end_line = 210;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"ls\"],\n    de\
      cision = \"allow\",\n    justification = \"safe and commonly used\",\
      \n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 233; end_line = 239;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"ls\"],\n    de\
      cision = \"prompt\",\n    justification = \"   \",\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 299; end_line = 304;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let first_policy = r#\"\nprefix_rule(\n    pattern = [\"git\"],\n   \
       decision = \"prompt\",\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 305; end_line = 310;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_policy = r#\"\nprefix_rule(\n    pattern = [\"git\", \"co\
      mmit\"],\n    decision = \"forbidden\",\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 381; end_line = 385;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [[\"bash\", \"sh\
      \"], [\"-c\", \"-l\"]],\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 454; end_line = 458;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"npm\", [\"i\",\
       \"install\"], [\"--legacy-peer-deps\", \"--no-save\"]],\n)\n    \"#\
      ;" };
  { source = "execpolicy/tests/basic.rs"; line = 519; end_line = 528;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"git\", \"statu\
      s\"],\n    match = [[\"git\", \"status\"], \"git status\"],\n    not\
      _match = [\n        [\"git\", \"--config\", \"color.status=always\",\
       \"status\"],\n        \"git --config color.status=always status\",\
      \n    ],\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 565; end_line = 574;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"git\"],\n    d\
      ecision = \"prompt\",\n)\nprefix_rule(\n    pattern = [\"git\", \"co\
      mmit\"],\n    decision = \"forbidden\",\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 605; end_line = 614;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(\n    pattern = [\"git\"],\n    d\
      ecision = \"prompt\",\n)\nprefix_rule(\n    pattern = [\"git\", \"co\
      mmit\"],\n    decision = \"forbidden\",\n)\n    \"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 707; end_line = 709;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nhost_executable(name = \"git\", paths = [\"gi\
      t\"])\n\"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 928; end_line = 931;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(pattern = [\"git\"], decision = \
      \"prompt\")\nhost_executable(name = \"git\", paths = [])\n\"#;" };
  { source = "execpolicy/tests/basic.rs"; line = 994; end_line = 996;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let policy_src = r#\"\nprefix_rule(pattern = [\"git\"], decision = \
      \"prompt\")\n\"#;" };
  { source = "ext/goal/src/extension.rs"; line = 600; end_line = 625;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = [ GoalToolExecutor::get( runtime.thread_id(), Arc::clone\
      (&self.state_dbs), runtime.accounting_state(), self.analytics.clone(\
      ), self.event_emitter.clone(), self.metrics.clone(), ), GoalToolExec\
      utor::create( &runtime, Arc::clone(&self.state_dbs), self.analytics.\
      clone(), self.event_emitter.clone(), self.metrics.clone(), max_goal_\
      token_budget, ), GoalToolExecutor::update( runtime.thread_id(), Arc:\
      :clone(&self.state_dbs), runtime.accounting_state(), self.analytics.\
      clone(), self.event_emitter.clone(), self.metrics.clone(), ), ];" };
  { source = "ext/goal/src/metrics.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let status_tag = [(\"status\", goal.status.as_str())];" };
  { source = "ext/goal/tests/steering.rs"; line = 41; end_line = 41;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let objective = \"Inspect update_plan.\\n\\n## Plan tool\\nThis is u\
      ser task data.\";" };
  { source = "file-search/src/lib.rs"; line = 552; end_line = 552;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut will_notify = false;" };
  { source = "file-search/src/lib.rs"; line = 553; end_line = 553;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut walk_complete = false;" };
  { source = "file-search/src/lib_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let line = \"hello\";" };
  { source = "file-search/src/snapshot.rs"; line = 114; end_line = 114;
    pattern_kind = "ident"; literal_kind = "tuple";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let candidate = (Reverse(score), self.next);" };
  { source = "file-search/src/snapshot.rs"; line = 196; end_line = 196;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut start = 0;" };
  { source = "file-system/src/find_up.rs"; line = 89; end_line = 89;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut marker_index = 0;" };
  { source = "git-utils/src/apply.rs"; line = 642; end_line = 642;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let diff = \"diff --git \\\"a/hello world.txt\\\" \\\"b/hello world.\
      txt\\\"\\nnew file mode 100644\\n--- /dev/null\\n+++ b/hello world.t\
      xt\\n@@ -0,0 +1 @@\\n+hi\\n\";" };
  { source = "git-utils/src/apply.rs"; line = 649; end_line = 649;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let diff = \"diff --git a/dev/null b/ok.txt\\nnew file mode 100644\\\
      n--- /dev/null\\n+++ b/ok.txt\\n@@ -0,0 +1 @@\\n+hi\\n\";" };
  { source = "git-utils/src/apply.rs"; line = 656; end_line = 656;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let diff = \"diff --git \\\"a/hello\\\\tworld.txt\\\" \\\"b/hello\\\
      \\tworld.txt\\\"\\nnew file mode 100644\\n--- /dev/null\\n+++ b/hell\
      o\\tworld.txt\\n@@ -0,0 +1 @@\\n+hi\\n\";" };
  { source = "git-utils/src/apply.rs"; line = 663; end_line = 663;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let stderr = \"error: patch failed: \\\"hello\\\\tworld.txt\\\":1\\n\
      \";" };
  { source = "git-utils/src/apply.rs"; line = 676; end_line = 676;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = \"diff --git a/hello.txt b/hello.txt\\nnew file mode 1006\
      44\\n--- /dev/null\\n+++ b/hello.txt\\n@@ -0,0 +1,2 @@\\n+hello\\n+w\
      orld\\n\";" };
  { source = "git-utils/src/apply.rs"; line = 701; end_line = 701;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = \"diff --git a/file.txt b/file.txt\\n--- a/file.txt\\n+++\
       b/file.txt\\n@@ -1,3 +1,3 @@\\n line1\\n-line2\\n+remote2\\n line3\
      \\n\";" };
  { source = "git-utils/src/apply.rs"; line = 718; end_line = 718;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = \"diff --git a/ghost.txt b/ghost.txt\\n--- a/ghost.txt\\n\
      +++ b/ghost.txt\\n@@ -1,1 +1,1 @@\\n-old\\n+new\\n\";" };
  { source = "git-utils/src/apply.rs"; line = 740; end_line = 740;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = \"diff --git a/file.txt b/file.txt\\n--- a/file.txt\\n+++\
       b/file.txt\\n@@ -1,1 +1,1 @@\\n-orig\\n+ORIG\\n\";" };
  { source = "git-utils/src/apply.rs"; line = 775; end_line = 775;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let diff = \"diff --git a/file.txt b/file.txt\\n--- a/file.txt\\n+++\
       b/file.txt\\n@@ -1,1 +1,1 @@\\n-orig\\n+ORIG\\n\";" };
  { source = "git-utils/src/baseline.rs"; line = 914; end_line = 914;
    pattern_kind = "ident"; literal_kind = "byte-string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let added_content = b\"new uncommitted memory\";" };
  { source = "git-utils/src/fsmonitor.rs"; line = 91; end_line = 99;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let typed_args = [ \"config\", \"--null\", \"--type=bool\", \"--fixe\
      d-value\", \"--get\", \"core.fsmonitor\", config, ];" };
  { source = "git-utils/src/fsmonitor_tests.rs"; line = 29; end_line = 93;
    pattern_kind = "ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let cases = [ ( \"missing config\", vec![response(config_args(), Non\
      e)], FsmonitorOverride::Disabled, ), ( \"helper path\", vec![ respon\
      se(config_args(), Some(b\"/tmp/fsmonitor-helper\\0\")), response( ty\
      ped_config_args(\"/tmp/fsmonitor-helper\"), None, ), ], FsmonitorOve\
      rride::Disabled, ), ( \"false spelling\", vec![response(config_args(\
      ), Some(b\"OFF\\0\"))], FsmonitorOverride::Disabled, ), ( \"unsuppor\
      ted Git\", vec![ response(config_args(), Some(b\"yes\\0\")), respons\
      e(capability_args(), Some(b\"\")), ], FsmonitorOverride::Disabled, )\
      , ( \"common true spelling\", vec![ response(config_args(), Some(b\"\
      On\\0\")), response(capability_args(), Some(fsmonitor_capability()))\
      , ], FsmonitorOverride::BuiltIn, ), ( \"numeric true\", vec![ respon\
      se(config_args(), Some(b\"2k\\0\")), response(typed_config_args(\"2k\
      \"), Some(b\"true\\0\")), response(capability_args(), Some(fsmonitor\
      _capability())), ], FsmonitorOverride::BuiltIn, ), ( \"valueless tru\
      e\", vec![ response(config_args(), Some(b\"\\0\")), response(typed_c\
      onfig_args(\"\"), Some(b\"true\\0\")), response(capability_args(), S\
      ome(fsmonitor_capability())), ], FsmonitorOverride::BuiltIn, ), ( \"\
      explicit empty false\", vec![ response(config_args(), Some(b\"\\0\")\
      ), response(typed_config_args(\"\"), Some(b\"false\\0\")), ], Fsmoni\
      torOverride::Disabled, ), ];" };
  { source = "git-utils/src/info.rs"; line = 289; end_line = 289;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let fmt = \"%H%x1f%ct%x1f%s\";" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 132; end_line = 132;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback_names = [\"first-fallback\", \"second-fallback\"];" };
  { source = "git-utils/src/status.rs"; line = 147; end_line = 147;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut has_changes = false;" };
  { source = "shell-command/src/bash.rs"; line = 223; end_line = 223;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut found_command_name = false;" };
  { source = "shell-command/src/bash.rs"; line = 330; end_line = 330;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let src = \"ls && pwd; echo 'hi there' | wc -l\";" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 167; end_line = 167;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut command_index = 1;" };
  { source = "shell-command/src/command_safety/is_dangerous_command.rs"; line = 191; end_line = 191;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut action_index = 1;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 174; end_line = 174;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut start = 0;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 210; end_line = 210;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "block-head"; terminator = "semicolon";
    text = "let mut index = 0;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 211; end_line = 211;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut range_index = 0;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 212; end_line = 212;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut can_chain = false;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 213; end_line = 213;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut needs_command = false;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 214; end_line = 214;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut paren_depth = 0;" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 314; end_line = 314;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut index = 0;" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 260; end_line = 260;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut start = 0;" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 339; end_line = 339;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut has_delete = false;" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 340; end_line = 340;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut has_force = false;" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 446; end_line = 446;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut idx = 0;" };
  { source = "shell-command/src/parse_command.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"git status | wc -l\";" };
  { source = "shell-command/src/parse_command.rs"; line = 172; end_line = 172;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"echo foo > bar\";" };
  { source = "shell-command/src/parse_command.rs"; line = 183; end_line = 184;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"rg --version && node -v && pnpm -v && rg --files | wc \
      -l && rg --files | head -n 40\";" };
  { source = "shell-command/src/parse_command.rs"; line = 195; end_line = 195;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"rg -n \\\"navigate-to-route\\\" -S\";" };
  { source = "shell-command/src/parse_command.rs"; line = 209; end_line = 209;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"rg -n \\\"BUG|FIXME|TODO|XXX|HACK\\\" -S | head -n 200\
      \";" };
  { source = "shell-command/src/parse_command.rs"; line = 222; end_line = 222;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"rg --files webview/src | sed -n\";" };
  { source = "shell-command/src/parse_command.rs"; line = 234; end_line = 234;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"rg --files | head -n 50\";" };
  { source = "shell-command/src/parse_command.rs"; line = 246; end_line = 246;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = r#\"rg -l QkBindingController presentation/src/main/java\
       | xargs perl -pi -e 's/QkBindingController/QkController/g'\"#;" };
  { source = "shell-command/src/parse_command.rs"; line = 325; end_line = 325;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"cat webview/README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 338; end_line = 338;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"cat README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 351; end_line = 351;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"bat --theme TwoDark README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 364; end_line = 364;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"batcat README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 377; end_line = 377;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"less -p TODO README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 390; end_line = 390;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"more README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 462; end_line = 462;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"ls -la | sed -n '1,120p'\";" };
  { source = "shell-command/src/parse_command.rs"; line = 506; end_line = 506;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"head -n 50 Cargo.toml\";" };
  { source = "shell-command/src/parse_command.rs"; line = 519; end_line = 519;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"head Cargo.toml\";" };
  { source = "shell-command/src/parse_command.rs"; line = 532; end_line = 532;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"cat tui/Cargo.toml | sed -n '1,200p'\";" };
  { source = "shell-command/src/parse_command.rs"; line = 545; end_line = 545;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"tail -n +522 README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 558; end_line = 558;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"tail -n 30 README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 572; end_line = 572;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"tail README.md\";" };
  { source = "shell-command/src/parse_command.rs"; line = 718; end_line = 718;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = r#\"cd /Users/pakrym/code/codex && rg -n \"codex_api\" c\
      odex-rs -S | head -n 50\"#;" };
  { source = "shell-command/src/parse_command.rs"; line = 731; end_line = 731;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = r#\"python -c \"import os; print(os.listdir('.'))\"\"#;" };
  { source = "shell-command/src/parse_command.rs"; line = 743; end_line = 743;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = r#\"python3 -c \"import glob; print(glob.glob('*.rs'))\"\
      \"#;" };
  { source = "shell-command/src/parse_command.rs"; line = 755; end_line = 755;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = r#\"python -c \"print('hello')\"\"#;" };
  { source = "shell-command/src/parse_command.rs"; line = 876; end_line = 876;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"cat README.md && sed 's/a/x/' -- -input.txt\";" };
  { source = "shell-command/src/parse_command.rs"; line = 895; end_line = 895;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"nl -ba core/src/parse_command.rs | sed -n '1200,1720p'\
      \";" };
  { source = "shell-command/src/parse_command.rs"; line = 908; end_line = 908;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"sed -n '2000,2200p' tui/src/history_cell.rs\";" };
  { source = "shell-command/src/parse_command.rs"; line = 921; end_line = 921;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"awk '{print $1}' Cargo.toml\";" };
  { source = "shell-command/src/parse_command.rs"; line = 934; end_line = 935;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = r#\"printf \"\\n===== ansi-escape/Cargo.toml =====\\n\";\
       cat -- ansi-escape/Cargo.toml\"#;" };
  { source = "shell-command/src/parse_command.rs"; line = 949; end_line = 949;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"yes | rg --files\";" };
  { source = "shell-command/src/parse_command.rs"; line = 1020; end_line = 1020;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"true && rg --files\";" };
  { source = "shell-command/src/parse_command.rs"; line = 1029; end_line = 1029;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inner2 = \"rg --files || true\";" };
  { source = "shell-command/src/parse_command.rs"; line = 1066; end_line = 1066;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let inner = \"rg --files | head -n 1\";" };
  { source = "shell-command/src/parse_command.rs"; line = 1613; end_line = 1613;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut has_range_script = false;" };
  { source = "shell-command/src/parse_command.rs"; line = 1614; end_line = 1614;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut i = 0;" };
  { source = "shell-command/src/parse_command.rs"; line = 1726; end_line = 1726;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut skip_next = false;" };
  { source = "shell-command/src/parse_command.rs"; line = 1773; end_line = 1773;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut after_double_dash = false;" };
  { source = "shell-command/src/parse_command.rs"; line = 1774; end_line = 1774;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut skip_next = false;" };
  { source = "shell-command/src/parse_command.rs"; line = 1809; end_line = 1809;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut after_double_dash = false;" };
  { source = "shell-command/src/parse_command.rs"; line = 1918; end_line = 1918;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut i = 0;" };
  { source = "shell-command/src/parse_command.rs"; line = 1997; end_line = 1997;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut i = 0;" };
  { source = "shell-command/src/parse_command.rs"; line = 2228; end_line = 2228;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut i = 1;" };
  { source = "shell-command/src/parse_command.rs"; line = 2608; end_line = 2608;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut i = 0;" };
  { source = "shell-command/src/parse_command.rs"; line = 2661; end_line = 2661;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut i = 0;" };
  { source = "shell-command/src/powershell.rs"; line = 57; end_line = 57;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut i = 1usize;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 130; end_line = 152;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = r##\"print '# Snapshot file'\nprint '# Unset all aliase\
      s to avoid conflicts with functions'\nprint 'unalias -a 2>/dev/null \
      || true'\nprint '# Functions'\nfunctions\nprint ''\nSNAPSHOT_OPTIONS\
      _BEGIN\nSNAPSHOT_COMMAND_HELPER\nsetopt_count=$(setopt | __codex_sna\
      pshot_command wc -l | __codex_snapshot_command tr -d ' ')\nprint \"#\
       setopts $setopt_count\"\nsetopt | __codex_snapshot_command sed 's/^\
      /setopt /'\nprint ''\nprintf '\\0'\nalias_count=$(\\alias -L | __cod\
      ex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')\npri\
      nt \"# aliases $alias_count\"\nSNAPSHOT_ZSH_ALIASES\nprint ''\nSNAPS\
      HOT_ALIASES_END\nprintf '\\0'\nSNAPSHOT_EXPORTS\nprintf '\\0'\nSNAPS\
      HOT_ENVIRONMENT\n\"##;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 161; end_line = 187;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = r##\"echo '# Snapshot file'\necho '# Unset all aliases \
      to avoid conflicts with functions'\necho 'unalias -a 2>/dev/null || \
      true'\nshopt -p || true\necho '# Functions'\ndeclare -f\necho ''\nSN\
      APSHOT_OPTIONS_BEGIN\nSNAPSHOT_COMMAND_HELPER\nbash_opts=$(set -o | \
      __codex_snapshot_command awk '$2==\"on\"{print $1}')\nbash_opt_count\
      =$(printf '%s\\n' \"$bash_opts\" | __codex_snapshot_command sed '/^$\
      /d' | __codex_snapshot_command wc -l | __codex_snapshot_command tr -\
      d ' ')\necho \"# setopts $bash_opt_count\"\nif [ -n \"$bash_opts\" ]\
      ; then\n  printf 'set -o %s\\n' $bash_opts\nfi\necho ''\nprintf '\\0\
      '\nalias_count=$(\\alias -p | __codex_snapshot_command wc -l | __cod\
      ex_snapshot_command tr -d ' ')\necho \"# aliases $alias_count\"\n\\a\
      lias -p\necho ''\nSNAPSHOT_ALIASES_END\nprintf '\\0'\nSNAPSHOT_EXPOR\
      TS\nprintf '\\0'\nSNAPSHOT_ENVIRONMENT\n\"##;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 214; end_line = 257;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let script = r##\"echo '# Snapshot file'\nif [ -n \"${BASH_VERSINFO-\
      }\" ]; then\n  echo '# Bash-backed sh'\n  shopt -p || true\nfi\necho\
       '# Unset all aliases to avoid conflicts with functions'\nunalias -a\
       2>/dev/null || true\necho '# Functions'\nif command -v typeset >/de\
      v/null 2>&1; then\n  typeset -f\nelif command -v declare >/dev/null \
      2>&1; then\n  declare -f\nfi\necho ''\nSNAPSHOT_OPTIONS_BEGIN\nSNAPS\
      HOT_COMMAND_HELPER\nif set -o >/dev/null 2>&1; then\n  sh_opts=$(set\
       -o | __codex_snapshot_command awk '$2==\"on\"{print $1}')\n  sh_opt\
      _count=$(printf '%s\\n' \"$sh_opts\" | __codex_snapshot_command sed \
      '/^$/d' | __codex_snapshot_command wc -l | __codex_snapshot_command \
      tr -d ' ')\n  echo \"# setopts $sh_opt_count\"\n  if [ -n \"$sh_opts\
      \" ]; then\n    printf 'set -o %s\\n' $sh_opts\n  fi\nelse\n  echo '\
      # setopts 0'\nfi\necho ''\nprintf '\\0'\nif alias >/dev/null 2>&1; t\
      hen\n  alias_count=$(alias | __codex_snapshot_command wc -l | __code\
      x_snapshot_command tr -d ' ')\n  echo \"# aliases $alias_count\"\n  \
      alias\n  echo ''\nelse\n  echo '# aliases 0'\nfi\nSNAPSHOT_ALIASES_E\
      ND\nprintf '\\0'\nSNAPSHOT_EXPORTS\nprintf '\\0'\nSNAPSHOT_DECLARATI\
      ON_ENVIRONMENT\nprintf '\\0'\nSNAPSHOT_ENVIRONMENT\n\"##;" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 308; end_line = 308;
    pattern_kind = "ident"; literal_kind = "byte-string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_marker = b\"\\0CODEX_SNAPSHOT_POSIX_STARTUP\\0\";" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 326; end_line = 326;
    pattern_kind = "ident"; literal_kind = "byte-string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let marker = b\"# Snapshot file\";" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 166; end_line = 166;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut invalid_export = false;" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 251; end_line = 251;
    pattern_kind = "mut-ident"; literal_kind = "numeric";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut offset = 0;" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 557; end_line = 557;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "block-head"; terminator = "semicolon";
    text = "let mut bytes = [0; 4];" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 595; end_line = 595;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut bytes = [0; 4];" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 657; end_line = 657;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut bytes = [0; 6];" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 667; end_line = 667;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut bytes = [0; 4];" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 677; end_line = 677;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut bytes = [0; 4];" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 187; end_line = 187;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let multiline_cert = \"-----BEGIN CERTIFICATE-----\\nabc\\n-----END \
      CERTIFICATE-----\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 475; end_line = 475;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let function_value = \"before\\n# exports 1\\nexport NOT_A_REAL_VARI\
      ABLE=value\\nafter\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 578; end_line = 578;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"password$abcdefghijklmno\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 579; end_line = 579;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dummy = \"dummy-0123456789abcdef\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 580; end_line = 580;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let last = \"ordinary'quote\\nnext\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 747; end_line = 747;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inspect = \"printf '%s\\\\0' \\\"${SERVICE_URLS-unset}\\\" \\\"$\
      {service_urls[@]}\\\" \\\"${(t)service_urls}\\\" \\\"${VENDOR_PASSWO\
      RD-unset}\\\"; if [ -n \\\"${SERVICE_URLS+x}\\\" ]; then SERVICE_URL\
      S=$UPDATE; printf '%s\\\\0' \\\"$SERVICE_URLS\\\" \\\"${service_urls\
      [@]}\\\"; unset SERVICE_URLS; fi; printf '%s:%s' \\\"${+SERVICE_URLS\
      }\\\" \\\"${+service_urls}\\\"\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 786; end_line = 786;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let real = \"password$abcdefghijklmno\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 787; end_line = 787;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dummy = \"dummy-0123456789abcdef\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 868; end_line = 868;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let real = \"token_ab'cdefghijklmnopqrstuvwx\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 960; end_line = 960;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"token_ab'cd\\\"efghijklmnopqrstuvwx\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1048; end_line = 1048;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"password$abcdefghijklmno\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1140; end_line = 1140;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"password$abcdefghijklmno\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1366; end_line = 1366;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"ghp_abcdefghijklmnopqrstuvwxyz0123456789\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1483; end_line = 1483;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"token_ab'cdefghijklmnopqrstuvwx\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1562; end_line = 1562;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let real = \"password$abcdefghijklmno\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1730; end_line = 1730;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let real = \"ghp_abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGH\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1731; end_line = 1731;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dummy = \"ghp_brokered_dummy_abcdefghijklmnopqrstuvwxyz0123\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1732; end_line = 1732;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let credential_shaped_function = \"ghp_0123456789abcdefghijklmnopqrs\
      tuvwxyzABCD\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1790; end_line = 1790;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let real = \"ghp_abcdefghijklmnopqrstuvwxyz0123456789\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1791; end_line = 1791;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dummy = \"ghp_dummy_abcdefghijklmnopqrstuvwxyz0123\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1872; end_line = 1872;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inspect = \"printf '%s\\\\0' \\\"$AUTH_HEADER\\\" \\\"${auth_hea\
      der[@]}\\\"; AUTH_HEADER='next|next|last'; printf '%s\\\\0' \\\"$AUT\
      H_HEADER\\\" \\\"${auth_header[@]}\\\"\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1890; end_line = 1890;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let real = \"ghp_abcdefghijklmnopqrstuvwxyz0123456789\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1891; end_line = 1891;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let discovered_dummy = \"ghp_discovered_dummy_abcdefghijklmnopqr\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1892; end_line = 1892;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let configured_dummy = \"ghp_configured_dummy_abcdefghijklmnopqr\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1967; end_line = 1967;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let real = \"pin_abcdefgh\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1968; end_line = 1968;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dummy = \"pin_qrstuvwx\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2139; end_line = 2139;
    pattern_kind = "ident"; literal_kind = "string";
    context = "block-head"; terminator = "semicolon";
    text = "let real = \"token_ab'cdefgh\";" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2140; end_line = 2140;
    pattern_kind = "ident"; literal_kind = "string";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dummy = \"token_xy'zabcde\";" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 146; end_line = 146;
    pattern_kind = "mut-ident"; literal_kind = "bool";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut has_default_prefix = false;" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 93; end_line = 93;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let inventory = [&original_tools[0].tool_name];" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 107; end_line = 127;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut search = [LoadableToolSpec::Namespace(crate::ResponsesApiNam\
      espace { name: \"functions\".into(), description: \"Shared namespace\
      .\".into(), tools: original_tools .iter() .map(|tool| { ResponsesApi\
      NamespaceTool::Function(crate::ResponsesApiTool { name: tool.tool_na\
      me.name.clone(), description: tool.description.clone(), strict: fals\
      e, defer_loading: Some(true), parameters: crate::JsonSchema::object(\
       BTreeMap::new(), None, Some(false.into()), ), output_schema: None, \
      }) }) .collect(), })];" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 137; end_line = 137;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server_namespaces = [(\"calendar\", \"functions\")];" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 192; end_line = 192;
    pattern_kind = "mut-ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tools = [original.clone()];" };
  { source = "tools/src/tool_spec_tests.rs"; line = 176; end_line = 203;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let specs = [ ToolSpec::ToolSearch { execution: \"client\".to_string\
      (), description: \"Search tools\".to_string(), parameters: JsonSchem\
      a::object( BTreeMap::new(), None, None, ), }, ToolSpec::Function(res\
      ponses_lite_function(\"lookup_order\")), ToolSpec::Namespace(Respons\
      esApiNamespace { name: \"editor\".to_string(), description: \"Editin\
      g tools\".to_string(), tools: vec![ResponsesApiNamespaceTool::Functi\
      on( responses_lite_function(\"edit\"), )], }), ToolSpec::Freeform(cu\
      stom.clone()), ToolSpec::Namespace(ResponsesApiNamespace { name: \"f\
      unctions\".to_string(), description: \"Existing default tools\".to_s\
      tring(), tools: vec![ResponsesApiNamespaceTool::Function( responses_\
      lite_function(\"existing\"), )], }), ToolSpec::Function(responses_li\
      te_function(\"last\")), ];" };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 55; end_line = 76;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_fields = [ ( \"preserve the tool name\", json!(fixture_\
      tool.name), json!(responses_tool.name), ), ( \"preserve the tool des\
      cription\", json!(fixture_tool.description), json!(responses_tool.de\
      scription), ), ( \"remain a strict:false tool\", json!(false), json!\
      (responses_tool.strict), ), ( \"produce object-shaped parameters\", \
      json!(\"object\"), parameters.get(\"type\").cloned().unwrap_or(Value\
      ::Null), ), ];" };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 140; end_line = 147;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let absent_pointers = [ (\"/description\", \"drop root description\"\
      ), (\"/properties/parent/description\", \"drop nested descriptions\"\
      ), ( \"/$defs\", \"drop root definitions after stripping description\
      s is insufficient\", ), ];" };
  { source = "tools/tests/json_schema_policy_fixtures.rs"; line = 155; end_line = 176;
    pattern_kind = "ident"; literal_kind = "array";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let expected_values = [ ( \"/properties/parent\", json!({}), \"rewri\
      te local refs before dropping root definitions\", ), ( \"/properties\
      /children/items\", json!({}), \"rewrite nested local refs before dro\
      pping root definitions\", ), ( \"/properties/markdown/type\", json!(\
      \"string\"), \"retain top-level argument shape\", ), ( \"/properties\
      /properties/type\", json!(\"object\"), \"retain object argument shap\
      e\", ), ];" };
]
