(* Completeness deepening round 81 (2026-12-26, tools
   line): body-level explicit-argument [format!]
   invocations -- every bare [format!(<literal>, <arg>,
   ..)] carrying at least one explicit positional or
   named argument, the captured-identifier-only form
   left for its own round, 492 occurrences in all
   (see codex_body_explicit_argument_format_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the remaining-crates share: 154 (apply-patch 49, git-utils 27, shell-command 20, code-mode-host 12, code-mode-runtime 12, code-mode 11, execpolicy 9, code-mode-protocol 8, tools 4, ext/goal 1, file-search 1)
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, argument_count,
   argument_kind ([positional] / [named] / [mixed]),
   context (what immediately precedes the invocation,
   a leading [&] / [&mut] recorded in [reference]),
   reference and invocation text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  The format
   literal is fixed text; every explicit argument
   evaluates left to right before formatting, and a
   placeholder with no argument is a compile error
   upstream, never a defaulted or fabricated value
   at run time.  ococ overlap: OCaml [Printf] has no
   Rust captured-identifier, named-argument or
   [Display] placeholder surface to reuse; registered
   only, no replacement. *)

open Codex_body_explicit_argument_format_semantics

let bodied_occurrences = 154

let all_occurrences : explicit_argument_format list =
  [
    { source = "apply-patch/src/file_update.rs"; line = 37;
      end_line = 40; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"Failed to read file to update {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/file_update.rs"; line = 155;
      end_line = 159; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to find expected lines in {}:\\n{}\", path, \
      chunk.old_lines.join(\"\\n\"), )" };
    { source = "apply-patch/src/file_update_tests.rs"; line = 21;
      end_line = 32; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n foo\n-bar\n+BAR\n@@\n \
      baz\n-qux\n+QUX\"#, path.display() )" };
    { source = "apply-patch/src/file_update_tests.rs"; line = 71;
      end_line = 79; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n-foo\n+FOO\n bar\n\"#, \
      path.display() )" };
    { source = "apply-patch/src/file_update_tests.rs"; line = 116;
      end_line = 125; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n foo\n \
      bar\n-baz\n+BAZ\n\"#, path.display() )" };
    { source = "apply-patch/src/file_update_tests.rs"; line = 162;
      end_line = 169; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n+quux\n*** End of \
      File\n\"#, path.display() )" };
    { source = "apply-patch/src/file_update_tests.rs"; line = 203;
      end_line = 218; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( r#\"*** Update File: {}\n@@\n a\n-b\n+B\n@@\n \
      d\n-e\n+E\n@@\n f\n+g\n*** End of File\"#, path.display() )" };
    { source = "apply-patch/src/invocation.rs"; line = 183;
      end_line = 186; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"multiple operations target {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/invocation.rs"; line = 199;
      end_line = 202; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"Failed to read {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/invocation.rs"; line = 331;
      end_line = 334; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Ambiguous parent of {}. Retry with an absolute \
      path.\", dir.inferred_native_path_string() )" };
    { source = "apply-patch/src/invocation.rs"; line = 347;
      end_line = 350; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"Cannot change directory to {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 520;
      end_line = 523; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to delete file {}\", \
      path_uri.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 537;
      end_line = 540; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to delete file {}\", \
      path_uri.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 614;
      end_line = 617; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to remove original {}\", \
      path_uri.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 631;
      end_line = 634; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to remove original {}\", \
      path_uri.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 666;
      end_line = 669; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!( \"Failed to write file {}\", \
      path_uri.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 794;
      end_line = 797; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to create parent directories for {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 808;
      end_line = 811; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to write file {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 816;
      end_line = 819; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"Failed to write file {}\", \
      path.inferred_native_path_string() )" };
    { source = "apply-patch/src/lib.rs"; line = 860;
      end_line = 865; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Add File: {}\n+ab\n+cd\"#, path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 881;
      end_line = 884; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nA {}\\n\", \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 906;
      end_line = 924; argument_count = 3;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Add File: relative-add.txt\n+relative add\n*** \
      Add File: {}\n+absolute add\n*** Delete File: \
      relative-delete.txt\n*** Delete File: {}\n*** Update File: \
      relative-update.txt\n@@\n-relative old\n+relative new\n*** \
      Update File: {}\n@@\n-absolute old\n+absolute new\"#, \
      absolute_add.display(), absolute_delete.display(), \
      absolute_update.display(), )" };
    { source = "apply-patch/src/lib.rs"; line = 954;
      end_line = 959; argument_count = 3;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nA \
      relative-add.txt\\nA {}\\nM relative-update.txt\\nM {}\\nD \
      relative-delete.txt\\nD {}\\n\", absolute_add.display(), \
      absolute_update.display(), absolute_delete.display(), )" };
    { source = "apply-patch/src/lib.rs"; line = 968;
      end_line = 968; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"*** Delete File: {}\", path.display())" };
    { source = "apply-patch/src/lib.rs"; line = 983;
      end_line = 986; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nD {}\\n\", \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 997;
      end_line = 1004; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n foo\n-bar\n+baz\"#, \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1020;
      end_line = 1023; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nM {}\\n\", \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1036;
      end_line = 1044; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n*** Move to: \
      {}\n@@\n-line\n+line2\"#, src.display(), dest.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1060;
      end_line = 1063; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nM {}\\n\", \
      dest.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1107;
      end_line = 1107; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"Failed to remove original {}\", src.display())" };
    { source = "apply-patch/src/lib.rs"; line = 1137;
      end_line = 1148; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n foo\n-bar\n+BAR\n@@\n \
      baz\n-qux\n+QUX\"#, path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1163;
      end_line = 1166; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nM {}\\n\", \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1189;
      end_line = 1205; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n a\n-b\n+B\n@@\n c\n \
      d\n-e\n+E\n@@\n f\n+g\n*** End of File\"#, path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1223;
      end_line = 1226; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nM {}\\n\", \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1239;
      end_line = 1250; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: \
      {}\n@@\n+after-context\n+second-line\n@@\n \
      line1\n-line2\n-line3\n+line2-replacement\"#, path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1286;
      end_line = 1292; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( r#\"*** Update File: {}\n@@\n-import asyncio  # local \
      import - avoids top-level dep\n+import asyncio  # HELLO\"#, \
      path.display() )" };
    { source = "apply-patch/src/lib.rs"; line = 1314;
      end_line = 1317; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"Success. Updated the following files:\\nM {}\\n\", \
      path.display() )" };
    { source = "apply-patch/src/parser.rs"; line = 453;
      end_line = 465; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( r#\"*** Begin Patch\n*** Add File: \
      relative-add.py\n+content\n*** Delete File: {}\n*** Update File: \
      {}\n@@\n-old\n+new\n*** End Patch\"#, absolute_delete.display(), \
      absolute_update.display() )" };
    { source = "apply-patch/src/streaming_parser.rs"; line = 59;
      end_line = 59; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"Update file hunk for path '{}' is empty\", \
      path.display())" };
    { source = "apply-patch/tests/suite/scenarios.rs"; line = 18;
      end_line = 18; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to read {}\", scenarios_dir.display())" };
    { source = "apply-patch/tests/suite/scenarios.rs"; line = 24;
      end_line = 24; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to run scenario {}\", path.display())" };
    { source = "apply-patch/tests/suite/scenarios.rs"; line = 44;
      end_line = 44; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to read {}\", patch_path.display())" };
    { source = "apply-patch/tests/suite/scenarios.rs"; line = 53;
      end_line = 53; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to run scenario {}\", dir.display())" };
    { source = "apply-patch/tests/suite/tool.rs"; line = 98;
      end_line = 101; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to find expected lines in {}:\\none\\n\", \
      expected_target_path.display() )" };
    { source = "apply-patch/tests/suite/tool.rs"; line = 228;
      end_line = 231; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to find expected lines in {}:\\nmissing\\n\", \
      expected_target_path.display() )" };
    { source = "apply-patch/tests/suite/tool.rs"; line = 246;
      end_line = 249; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to delete file {}\\n\", missing_path.display() \
      )" };
    { source = "apply-patch/tests/suite/tool.rs"; line = 276;
      end_line = 279; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to read file to update {}: No such file or \
      directory (os error 2)\\n\", missing_path.display() )" };
    { source = "apply-patch/tests/suite/tool.rs"; line = 336;
      end_line = 339; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to delete file {}\\n\", expected_dir.display() \
      )" };
    { source = "apply-patch/tests/suite/tool.rs"; line = 388;
      end_line = 391; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"Failed to read file to update {}: No such file or \
      directory (os error 2)\\n\", missing_file.display() )" };
    { source = "code-mode-host/tests/grpc.rs"; line = 1633;
      end_line = 1633; argument_count = 1;
      argument_kind = "positional"; context = "array-element";
      reference = false;
      text = "format!(\"unix://{}\", socket_path.display())" };
    { source = "code-mode-host/tests/grpc.rs"; line = 1634;
      end_line = 1634; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"unix:{}\", socket_path.display())" };
    { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 23;
      end_line = 23; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"https://{}\", listener.local_addr()?)" };
    { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 36;
      end_line = 36; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr()?)" };
    { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 97;
      end_line = 97; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr()?)" };
    { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 137;
      end_line = 140; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"gRPC code-mode execution failed: {}\", \
      Status::not_found(\"session was lost\") )" };
    { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 172;
      end_line = 172; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr()?)" };
    { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 296;
      end_line = 296; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"http://{}\", listener.local_addr()?)" };
    { source = "code-mode-host/tests/grpc_tcp.rs"; line = 74;
      end_line = 74; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}/healthz\", host.endpoint)" };
    { source = "code-mode-host/tests/stdio.rs"; line = 973;
      end_line = 977; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \"#!/bin/sh\\nprintf '%s\\\\n' \\\"$$\\\" > '{}'\\nexec \
      '{}'\\n\", pid_path.display(), host_program.display() )" };
    { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 19;
      end_line = 19; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"/*{}*/ export default () => 'x'.repeat(5000);\", \
      \"p\".repeat(40 * 1024))" };
    { source = "code-mode-host/tests/ui_plugin_wire.rs"; line = 350;
      end_line = 354; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"plugin helper exited with {}; stderr: {:?}\", \
      exit.status, String::from_utf8_lossy(&exit.stderr_tail) )" };
    { source = "code-mode-protocol/src/description.rs"; line = 433;
      end_line = 436; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"## {}\\n{namespace_description_text}\", \
      namespace_description.name )" };
    { source = "code-mode-protocol/src/description.rs"; line = 439;
      end_line = 442; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"Namespace instructions: {}\", \
      namespace_description.name )" };
    { source = "code-mode-protocol/src/description.rs"; line = 458;
      end_line = 461; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"{}\\n{nested_description}\", \
      render_tool_heading(&global_name, name) )" };
    { source = "code-mode-protocol/src/description_override_tests.rs"; line = 59;
      end_line = 59; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"`{}`: \", definitions.helper_signatures)" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 427;
      end_line = 427; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"[{}]\", item_types.join(\", \"))" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 588;
      end_line = 588; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{{ {} }}\", lines.join(\" \"))" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 609;
      end_line = 609; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{{ {} }}\", lines.join(\" \"))" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 741;
      end_line = 741; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"\\\"{}\\\"\", name.replace('\"', \"\\\\\\\"\"))" };
    { source = "code-mode-runtime/src/output/output_collection.rs"; line = 450;
      end_line = 450; argument_count = 2;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!(\"{LABEL}{}{}\", &error[..head_end], \
      &error[tail_start..])" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 104;
      end_line = 104; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}{}z\", \"a\".repeat(half - 1), \"😀\".repeat(half))" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 203;
      end_line = 203; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}b{}\", \"a\".repeat(half), \"c\".repeat(half - 1))" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 307;
      end_line = 312; argument_count = 3;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}XYZ{}💡{}\", \"p\".repeat(MAX_OUTPUT_BYTES - \
      label.len() - 3), \"m\".repeat(22), \
      \"s\".repeat(MAX_OUTPUT_BYTES - 3), )" };
    { source = "code-mode-runtime/src/output/output_render.rs"; line = 173;
      end_line = 179; argument_count = 4;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"[Code Mode session output limit reached: \
      {scope}omitted {} text bytes; discarded {} text segments, {} \
      images, {} audio items]\", omission.text_bytes, \
      omission.text_items, omission.image_items, omission.audio_items \
      )" };
    { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 197;
      end_line = 197; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{before}{}{after}\", \"x\".repeat(10_000))" };
    { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 67;
      end_line = 67; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"tool-{}\", state.next_tool_call_id)" };
    { source = "code-mode-runtime/src/runtime/globals.rs"; line = 73;
      end_line = 73; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"tool preload #{} for `{binding}`\", index + 1)" };
    { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 119;
      end_line = 119; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"data:audio/wav;base64,{}\", \
      BASE64_STANDARD.encode(wav))" };
    { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 119;
      end_line = 122; argument_count = 1;
      argument_kind = "positional"; context = "field";
      reference = false;
      text = "format!( \"[Code Mode session output limit reached: omitted {} \
      text bytes; discarded 0 text segments, 0 images, 0 audio \
      items]\", 4_000_000 - MAX_OUTPUT_BYTES )" };
    { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 282;
      end_line = 282; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"start:{}:end\", \"🎷\".repeat(4096))" };
    { source = "code-mode-runtime/src/v8_init.rs"; line = 27;
      end_line = 30; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"V8 was already initialized with JIT {}\", \
      initialization.jit_mode.description() )" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 105;
      end_line = 108; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"gRPC code-mode tool invocation belongs to session {} \
      instead of {}\", call.session_id, self.id )" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 128;
      end_line = 128; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"code-mode cell {} is closed\", call.cell_id)" };
    { source = "code-mode/src/grpc_session/conversion.rs"; line = 108;
      end_line = 111; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"code-mode tool invocation has invalid kind {}\", \
      call.tool_kind )" };
    { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 234;
      end_line = 237; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"gRPC code-mode host returned cell ID exceeding {} \
      bytes\", grpc::MAX_IDENTIFIER_BYTES )" };
    { source = "code-mode/src/grpc_session/operations.rs"; line = 196;
      end_line = 199; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"gRPC code-mode execution returned ID {} instead of \
      {}\", started.execution_id, ownership.execution_id )" };
    { source = "code-mode/src/grpc_session/operations.rs"; line = 282;
      end_line = 285; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"gRPC code-mode execution returned cell {} instead of \
      {cell_id}\", runtime_response_cell_id(&response) )" };
    { source = "code-mode/src/grpc_session/operations.rs"; line = 329;
      end_line = 332; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"exec cell {} already has an active observer\", \
      request.cell_id )" };
    { source = "code-mode/src/grpc_session/state.rs"; line = 363;
      end_line = 366; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"code-mode host returned an invalid closure for cell \
      {}\", closed.cell_id )" };
    { source = "code-mode/src/grpc_session/state_tests.rs"; line = 193;
      end_line = 196; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"gRPC code-mode host returned cell ID exceeding {} \
      bytes\", grpc::MAX_IDENTIFIER_BYTES )" };
    { source = "code-mode/src/grpc_session/state_tests.rs"; line = 418;
      end_line = 421; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"gRPC code-mode host returned tool call ID exceeding \
      {} bytes\", grpc::MAX_TOOL_CALL_ID_BYTES )" };
    { source = "code-mode/src/grpc_session/state_tests.rs"; line = 437;
      end_line = 440; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"gRPC code-mode host returned notification call ID \
      exceeding {} bytes\", grpc::MAX_TOOL_CALL_ID_BYTES )" };
    { source = "execpolicy/src/amend.rs"; line = 78;
      end_line = 78; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"[{}]\", tokens.join(\", \"))" };
    { source = "execpolicy/src/amend.rs"; line = 128;
      end_line = 128; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"network_rule({})\", args.join(\", \"))" };
    { source = "execpolicy/src/execpolicycheck.rs"; line = 78;
      end_line = 78; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to read policy at {}\", policy_path.display())" };
    { source = "execpolicy/src/execpolicycheck.rs"; line = 82;
      end_line = 82; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"failed to parse policy at {}\", policy_path.display())" };
    { source = "execpolicy/src/parser.rs"; line = 197;
      end_line = 200; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"pattern alternative must be a string (got {})\", \
      value.get_type() )" };
    { source = "execpolicy/src/parser.rs"; line = 214;
      end_line = 217; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"pattern element must be a string or list of strings \
      (got {})\", value.get_type() )" };
    { source = "execpolicy/src/parser.rs"; line = 275;
      end_line = 278; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"example must be a string or list of strings (got \
      {})\", value.get_type() )" };
    { source = "execpolicy/src/parser.rs"; line = 304;
      end_line = 307; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"example tokens must be strings (got {})\", \
      value.get_type() )" };
    { source = "execpolicy/src/parser.rs"; line = 435;
      end_line = 438; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"host_executable paths must be strings (got {})\", \
      value.get_type() )" };
    { source = "ext/goal/src/runtime.rs"; line = 187;
      end_line = 187; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{}:external-goal-mutation\", self.inner.thread_id)" };
    { source = "file-search/src/lib_tests.rs"; line = 89;
      end_line = 89; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"viewmodel{}\", std::path::MAIN_SEPARATOR)" };
    { source = "git-utils/src/apply.rs"; line = 138;
      end_line = 142; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"not a git repository (exit {}): {}\", code, \
      String::from_utf8_lossy(&out.stderr) )" };
    { source = "git-utils/src/apply.rs"; line = 175;
      end_line = 175; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"'{}'\", s.replace('\\'', \"'\\\\''\"))" };
    { source = "git-utils/src/apply.rs"; line = 188;
      end_line = 192; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!( \"(cd {} && {})\", \
      quote_shell(&cwd.display().to_string()), parts.join(\" \") )" };
    { source = "git-utils/src/baseline.rs"; line = 275;
      end_line = 275; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read {}\", dir.display())" };
    { source = "git-utils/src/baseline.rs"; line = 288;
      end_line = 288; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"load tree {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 303;
      end_line = 303; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"write blob {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 312;
      end_line = 312; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read symlink {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 315;
      end_line = 315; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"write symlink blob {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 376;
      end_line = 376; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read {}\", dir.display())" };
    { source = "git-utils/src/baseline.rs"; line = 400;
      end_line = 400; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read symlink {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 415;
      end_line = 415; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"open {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 495;
      end_line = 495; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read HEAD content for {}\", change.path)" };
    { source = "git-utils/src/baseline.rs"; line = 499;
      end_line = 499; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read current content for {}\", change.path)" };
    { source = "git-utils/src/baseline.rs"; line = 504;
      end_line = 504; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"a/{}\", change.path)" };
    { source = "git-utils/src/baseline.rs"; line = 509;
      end_line = 509; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"b/{}\", change.path)" };
    { source = "git-utils/src/baseline.rs"; line = 514;
      end_line = 514; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"diff --git a/{0} b/{0}\\n\", change.path)" };
    { source = "git-utils/src/baseline.rs"; line = 517;
      end_line = 517; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"new file mode {}\\n\", mode_label(entry.mode))" };
    { source = "git-utils/src/baseline.rs"; line = 520;
      end_line = 520; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"deleted file mode {}\\n\", mode_label(entry.mode))" };
    { source = "git-utils/src/baseline.rs"; line = 523;
      end_line = 527; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \"old mode {}\\nnew mode {}\\n\", mode_label(old.mode), \
      mode_label(new.mode) )" };
    { source = "git-utils/src/baseline.rs"; line = 557;
      end_line = 557; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"stat {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 560;
      end_line = 560; argument_count = 1;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"read symlink {}\", path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 634;
      end_line = 634; argument_count = 2;
      argument_kind = "positional"; context = "closure-body";
      reference = false;
      text = "format!(\"strip {} from {}\", root.display(), path.display())" };
    { source = "git-utils/src/baseline.rs"; line = 807;
      end_line = 810; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \"#!/bin/sh\\nprintf ran > \\\"{}\\\"\\n\", \
      marker_path.to_string_lossy() )" };
    { source = "git-utils/src/info.rs"; line = 246;
      end_line = 246; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{host}/{}\", path.to_ascii_lowercase())" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 187;
      end_line = 187; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"https://example.invalid/{}\", \"p\".repeat(5000))" };
    { source = "git-utils/src/worktree_tests.rs"; line = 19;
      end_line = 19; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}\\n\", linked.join(\".git\").display())" };
    { source = "git-utils/src/worktree_tests.rs"; line = 24;
      end_line = 24; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"gitdir: {}\\n\", admin.display())" };
    { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 178;
      end_line = 181; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"PowerShell parser returned response id {} for request \
      {}\", response.id, request.id )" };
    { source = "shell-command/src/shell_snapshot_capture.rs"; line = 358;
      end_line = 361; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"export {key}={}\\n\", shlex::try_quote(&value).ok()? \
      )" };
    { source = "shell-command/src/shell_snapshot_render.rs"; line = 12;
      end_line = 12; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{}{}\", self.state, self.aliases)" };
    { source = "shell-command/src/shell_snapshot_render.rs"; line = 93;
      end_line = 93; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{declaration}={}\\n\", value.render()?)" };
    { source = "shell-command/src/shell_snapshot_render.rs"; line = 104;
      end_line = 104; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!(\"{prefix}({}){suffix}\", elements.join(\" \"))" };
    { source = "shell-command/src/shell_snapshot_render.rs"; line = 111;
      end_line = 114; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = true;
      text = "format!( \"if [ \\\"${{{key}+x}}\\\" = x ]; \
      then\\n{declaration}{}\\nfi\\n\", suffix.trim_end() )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 325;
      end_line = 328; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}\\n__codex_snapshot_expand_env \\\"$ENV\\\"\", \
      super::posix_env_path_expansion_function() )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 361;
      end_line = 361; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"{}:/usr/bin:/bin\", dir.path().display())" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 373;
      end_line = 373; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"$PATH{}\", startup.display())" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 377;
      end_line = 377; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!(\"${{PATH}}{}\", startup.display())" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 427;
      end_line = 430; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"\\\"; touch '{}'; __codex_env_file=\\\"\", \
      injected_marker.display() )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 591;
      end_line = 601; argument_count = 4;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}\\nexport -UT SERVICE_URLS service_urls=( \
      \\\"https://user:$VENDOR_PASSWORD@example.invalid/path\\\" '' {} \
      ) {}\\nservice_urls+=({})\\n{script}\", if rcquotes { \"setopt \
      rcquotes rcexpandparam\" } else { \":\" }, \
      shlex::try_quote(last)?, shlex::try_quote(separator)?, \
      shlex::try_quote(&appended)?, )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 680;
      end_line = 684; argument_count = 2;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"{scalar}\\0{}\\0{}\\0\", array.join(\"\\0\"), if \
      rcquotes { \"on\" } else { \"off\" } )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 908;
      end_line = 911; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"# aliases\\n{}\\n# exports 0\\n\", \
      String::from_utf8(output.stdout)? )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 961;
      end_line = 961; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"printf '%s' {}\", shlex::try_quote(real)?)" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 998;
      end_line = 1001; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"helper() {{ local name=captured; {prefix} {name}={}; \
      }}\\ntypeset -f helper\", shlex::try_quote(&body)? )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1314;
      end_line = 1314; argument_count = 2;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{}{}\", capture.state, capture.aliases)" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2141;
      end_line = 2144; argument_count = 1;
      argument_kind = "named"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"# Snapshot file\\n# aliases 1\\nalias helper='tool \
      {escaped}'\\n# exports 0\\n\", escaped = real.replace('\\'', \
      r#\"'\\''\"#), )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2167;
      end_line = 2171; argument_count = 2;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"{}:{}:/usr/bin:/bin\", path_with_spaces.display(), \
      plain_path.display() )" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2172;
      end_line = 2177; argument_count = 3;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!( \"export -UT PATH path=('{}' '{}' '{}' /usr/bin \
      /bin)\\n\", path_with_spaces.display(), plain_path.display(), \
      plain_path.display() )" };
    { source = "tools/src/code_mode.rs"; line = 311;
      end_line = 311; argument_count = 1;
      argument_kind = "positional"; context = "statement";
      reference = false;
      text = "format!(\"{namespace}{}\", tool_name.name)" };
    { source = "tools/src/code_mode.rs"; line = 313;
      end_line = 313; argument_count = 1;
      argument_kind = "positional"; context = "match-arm";
      reference = false;
      text = "format!(\"{namespace}__{}\", tool_name.name)" };
    { source = "tools/src/mcp_tool_tests.rs"; line = 73;
      end_line = 73; argument_count = 1;
      argument_kind = "positional"; context = "binding-or-assignment";
      reference = false;
      text = "format!(\"{}é\", \
      \"a\".repeat(super::MAX_MCP_TOOL_DESCRIPTION_BYTES - 1))" };
    { source = "tools/src/tool_call.rs"; line = 234;
      end_line = 237; argument_count = 1;
      argument_kind = "positional"; context = "call-argument";
      reference = false;
      text = "format!( \"tool {} invoked with incompatible payload\", \
      self.tool_name )" };
  ]
