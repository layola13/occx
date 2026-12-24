(* Completeness deepening round 25 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg layers are closed, so
   this round opens the next sibling-attribute layer
   -- every #[allow(...)] / #![allow(...)] lint
   suppression, the surface each owning-crate fn,
   item, module, import, statement, block, expression,
   variant, field and file declares.  Masked census
   over the 18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 81 allow
   attributes (70 outer + 11 inner, 44 source files;
   lints clippy::too_many_arguments 35, deprecated
   15, clippy::expect_used 9, clippy::unwrap_used 8,
   dead_code 7, clippy::large_enum_variant 2, five
   singletons; owners fn 41, inner 11, statement 14,
   block 4, item 3, module 2, use 2, expression 2,
   variant 1, field 1; every attribute single-line at
   line start after indent, one with a trailing
   comment, one carrying a reason; 76 headers absent
   verbatim from prior body text, 5 already present
   in production bodies and re-bodied here so the
   layer denominator closes; 4 duplicate (source,
   header, owner) triples bodied as separate
   bindings).  This module bodies the remaining crates (tools, apply-patch, file-search, shell-command, execpolicy, ext/goal; file-system, file-watcher, exec-server-protocol, git-utils have none) share
   (21 occurrences, 13 files,
   7 inner; owners inner 7, statement 6, item 3, module 2, block 1, expression 1, variant 1;
   lints clippy::unwrap_used 8, clippy::expect_used 5, dead_code 4, clippy::large_enum_variant 2, clippy::enum_variant_names 1, clippy::items_after_test_module 1)
   semantic 1:1: each suppression is a real binding
   returning its source, header verbatim (whitespace
   collapsed), ordered suppressed lints, optional
   reason, owner kind and owner declaration line
   verbatim (whitespace collapsed; inner attributes
   own their file).  [suppresses] is the lint-level
   decision rustc/clippy makes at that scope; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   allow-attribute surface; registered only, no
   replacement.  expect/error/from/source/
   instrument/cfg_attr attributes and private [use]
   imports are later layers, not claimed. *)


type allow_attr = {
  source : string; header : string; lints : string list;
  reason : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 21
let run ~check attr = check attr
let count_kind kind attrs =
  List.length (List.filter (fun a -> a.owner_kind = kind) attrs)
let has_lint lint attr = List.mem lint attr.lints
let count_lint lint attrs =
  List.length (List.filter (has_lint lint) attrs)
let total_lints_of attrs =
  List.fold_left (fun acc a -> acc + List.length a.lints) 0 attrs
let is_inner attr =
  String.length attr.header >= 2
  && String.sub attr.header 0 2 = "#!"
let scope attr = if is_inner attr then "file" else attr.owner_kind
let suppresses ~lint attr = has_lint lint attr
let is_clippy_lint lint =
  String.length lint > 8 && String.sub lint 0 8 = "clippy::"
let clippy_lints attr = List.filter is_clippy_lint attr.lints
let has_reason attr = attr.reason <> None


module ApplyPatchSrcParser = struct
  let allow_hunk () : allow_attr =
    { source = "apply-patch/src/parser.rs";
      header = "#[allow(clippy::enum_variant_names)]";
      lints = ["clippy::enum_variant_names"]; reason = None;
      owner_kind = "item";
      owner = "pub enum Hunk {" }
  let all = [
    allow_hunk ();
  ]
end

module ExecpolicyTestsBasic = struct
  let allow_basic_inner () : allow_attr =
    { source = "execpolicy/tests/basic.rs";
      header = "#![allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "inner";
      owner = "execpolicy/tests/basic.rs" }
  let all = [
    allow_basic_inner ();
  ]
end

module ExtGoalTestsAccounting = struct
  let allow_accounting_inner () : allow_attr =
    { source = "ext/goal/tests/accounting.rs";
      header = "#![allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "inner";
      owner = "ext/goal/tests/accounting.rs" }
  let all = [
    allow_accounting_inner ();
  ]
end

module ExtGoalTestsGoalExtensionBackend = struct
  let allow_goal_extension_backend_inner () : allow_attr =
    { source = "ext/goal/tests/goal_extension_backend.rs";
      header = "#![allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "inner";
      owner = "ext/goal/tests/goal_extension_backend.rs" }
  let all = [
    allow_goal_extension_backend_inner ();
  ]
end

module ExtGoalTestsSteering = struct
  let allow_steering_inner () : allow_attr =
    { source = "ext/goal/tests/steering.rs";
      header = "#![allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "inner";
      owner = "ext/goal/tests/steering.rs" }
  let all = [
    allow_steering_inner ();
  ]
end

module FileSearchSrcLib = struct
  let allow_let_guard () : allow_attr =
    { source = "file-search/src/lib.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "statement";
      owner = "let mut guard = self.snapshot.write().unwrap();" }
  let allow_let_completed () : allow_attr =
    { source = "file-search/src/lib.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "statement";
      owner = "let mut completed = mutex.lock().unwrap();" }
  let allow_let_completed_2 () : allow_attr =
    { source = "file-search/src/lib.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "statement";
      owner = "let mut completed = mutex.lock().unwrap();" }
  let allow_block () : allow_attr =
    { source = "file-search/src/lib.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "block";
      owner = "{" }
  let allow_self_snapshot_read () : allow_attr =
    { source = "file-search/src/lib.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "expression";
      owner = "self.snapshot.read().unwrap().clone()" }
  let all = [
    allow_let_guard ();
    allow_let_completed ();
    allow_let_completed_2 ();
    allow_block ();
    allow_self_snapshot_read ();
  ]
end

module FileSearchSrcLibTests = struct
  let allow_lib_tests_inner () : allow_attr =
    { source = "file-search/src/lib_tests.rs";
      header = "#![allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "inner";
      owner = "file-search/src/lib_tests.rs" }
  let all = [
    allow_lib_tests_inner ();
  ]
end

module FileSearchSrcMain = struct
  let allow_let_json () : allow_attr =
    { source = "file-search/src/main.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "statement";
      owner = "let json = serde_json::to_string(file_match).unwrap();" }
  let allow_let_indices () : allow_attr =
    { source = "file-search/src/main.rs";
      header = "#[allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let indices = file_match" }
  let allow_let_json_2 () : allow_attr =
    { source = "file-search/src/main.rs";
      header = "#[allow(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "statement";
      owner = "let json = serde_json::to_string(&value).unwrap();" }
  let all = [
    allow_let_json ();
    allow_let_indices ();
    allow_let_json_2 ();
  ]
end

module ShellCommandSrcCommandSafetyMod = struct
  let allow_powershell_parser () : allow_attr =
    { source = "shell-command/src/command_safety/mod.rs";
      header = "#[allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "module";
      owner = "mod powershell_parser;" }
  let all = [
    allow_powershell_parser ();
  ]
end

module ShellCommandSrcParseCommand = struct
  let allow_tests () : allow_attr =
    { source = "shell-command/src/parse_command.rs";
      header = "#[allow(clippy::items_after_test_module)]";
      lints = ["clippy::items_after_test_module"]; reason = None;
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    allow_tests ();
  ]
end

module ToolsBenchesToolCatalog = struct
  let allow_tool_catalog_inner () : allow_attr =
    { source = "tools/benches/tool_catalog.rs";
      header = "#![allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "inner";
      owner = "tools/benches/tool_catalog.rs" }
  let all = [
    allow_tool_catalog_inner ();
  ]
end

module ToolsSrcResponsesApi = struct
  let allow_loadable_tool_spec () : allow_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[allow(clippy::large_enum_variant)]";
      lints = ["clippy::large_enum_variant"]; reason = None;
      owner_kind = "item";
      owner = "pub enum LoadableToolSpec {" }
  let allow_function () : allow_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[allow(dead_code)]";
      lints = ["dead_code"]; reason = None;
      owner_kind = "variant";
      owner = "Function(ResponsesApiTool)," }
  let allow_responses_api_namespace_tool () : allow_attr =
    { source = "tools/src/responses_api.rs";
      header = "#[allow(clippy::large_enum_variant)]";
      lints = ["clippy::large_enum_variant"]; reason = None;
      owner_kind = "item";
      owner = "pub enum ResponsesApiNamespaceTool {" }
  let all = [
    allow_loadable_tool_spec ();
    allow_function ();
    allow_responses_api_namespace_tool ();
  ]
end

module ToolsTestsJsonSchemaPolicyFixtures = struct
  let allow_json_schema_policy_fixtures_inner () : allow_attr =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#![allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "inner";
      owner = "tools/tests/json_schema_policy_fixtures.rs" }
  let all = [
    allow_json_schema_policy_fixtures_inner ();
  ]
end

let all_attrs =
  ApplyPatchSrcParser.all @ ExecpolicyTestsBasic.all @ ExtGoalTestsAccounting.all @ ExtGoalTestsGoalExtensionBackend.all @ ExtGoalTestsSteering.all @ FileSearchSrcLib.all @ FileSearchSrcLibTests.all @ FileSearchSrcMain.all @ ShellCommandSrcCommandSafetyMod.all @ ShellCommandSrcParseCommand.all @ ToolsBenchesToolCatalog.all @ ToolsSrcResponsesApi.all @ ToolsTestsJsonSchemaPolicyFixtures.all
let total_lints = total_lints_of all_attrs
