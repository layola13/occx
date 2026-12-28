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
   bindings).  This module bodies the code-mode x4 (code-mode-host, code-mode-protocol, code-mode-runtime; code-mode has none) share
   (6 occurrences, 6 files,
   2 inner; owners fn 4, inner 2;
   lints clippy::expect_used 4, clippy::too_many_arguments 1, clippy::double_must_use 1)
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
let bodied_occurrences = 6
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


module CodeModeHostTestsCapacity = struct
  let allow_assert_shared_capacity () : allow_attr =
    { source = "code-mode-host/tests/capacity.rs";
      header = "#[allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "fn";
      owner = "async fn assert_shared_capacity(" }
  let all = [
    allow_assert_shared_capacity ();
  ]
end

module CodeModeHostTestsSettled = struct
  let allow_assert_partial_results () : allow_attr =
    { source = "code-mode-host/tests/settled.rs";
      header = "#[allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "fn";
      owner = "async fn assert_partial_results(provider: &dyn CodeModeSessionProvider) {" }
  let all = [
    allow_assert_partial_results ();
  ]
end

module CodeModeHostTestsStdio = struct
  let allow_stdio_inner () : allow_attr =
    { source = "code-mode-host/tests/stdio.rs";
      header = "#![allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "inner";
      owner = "code-mode-host/tests/stdio.rs" }
  let all = [
    allow_stdio_inner ();
  ]
end

module CodeModeProtocolSrcDescription = struct
  let allow_build_exec_tool_description_and_definitions () : allow_attr =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub fn build_exec_tool_description_and_definitions(" }
  let all = [
    allow_build_exec_tool_description_and_definitions ();
  ]
end

module CodeModeProtocolSrcGrpcMod = struct
  let allow_mod_inner () : allow_attr =
    { source = "code-mode-protocol/src/grpc/mod.rs";
      header = "#![allow(clippy::double_must_use)]";
      lints = ["clippy::double_must_use"]; reason = None;
      owner_kind = "inner";
      owner = "code-mode-protocol/src/grpc/mod.rs" }
  let all = [
    allow_mod_inner ();
  ]
end

module CodeModeRuntimeTestsSettled = struct
  let allow_assert_output () : allow_attr =
    { source = "code-mode-runtime/tests/settled.rs";
      header = "#[allow(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "fn";
      owner = "async fn assert_output(source: &str, expected: Value) {" }
  let all = [
    allow_assert_output ();
  ]
end

let all_attrs =
  CodeModeHostTestsCapacity.all @ CodeModeHostTestsSettled.all @ CodeModeHostTestsStdio.all @ CodeModeProtocolSrcDescription.all @ CodeModeProtocolSrcGrpcMod.all @ CodeModeRuntimeTestsSettled.all
let total_lints = total_lints_of all_attrs
