(* Completeness deepening round 26 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde/cfg/allow layers are closed,
   so this round opens the next sibling-attribute
   layer -- every #[expect(...)] lint expectation, the
   surface each owning-crate fn, statement, expression,
   field and module declares.  Masked census over the
   18 owning crates (upstream 52baeae;
   string/comment/char-literal masked) finds 45 expect
   attributes (all outer, no inner, 22 source files;
   lints clippy::expect_used 24,
   clippy::await_holding_invalid_type 16,
   clippy::too_many_arguments 2,
   clippy::unwrap_used 2, dead_code 1; owners
   statement 20, fn 18, expression 4, field 2,
   module 1; 20 carry a reason, 25 do not; 19 are
   multiline at line start after indent, 26
   single-line; all 45 headers absent verbatim from
   prior body text; 3 duplicate (source, header,
   owner) triples bodied as separate bindings).
   This module bodies the codex-mcp share
   (codex-mcp 3; 3 occurrences,
   3 files; owners fn 2, statement 1;
   lints clippy::too_many_arguments 2, clippy::expect_used 1; 3 with a reason)
   semantic 1:1: each expectation is a real binding
   returning its source, header verbatim (whitespace
   collapsed), ordered expected lints, optional
   reason, owner kind and owner declaration line
   verbatim (whitespace collapsed).  [suppresses] is
   the lint-level decision rustc/clippy makes at that
   scope, [fulfilled]/[warns_unfulfilled] the
   expectation check #[allow] does not make; host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   expect-attribute surface; registered only, no
   replacement.  error/from/source (thiserror),
   instrument and cfg_attr attributes and private
   [use] imports are later layers, not claimed. *)

type expect_attr = {
  source : string; header : string; lints : string list;
  reason : string option; owner_kind : string; owner : string; }
let bodied_occurrences = 3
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
let expects ~lint attr = has_lint lint attr
(* #[expect] differs from #[allow]: the suppression is
   fulfilled only when the lint actually fires at the
   scope; otherwise rustc warns the expectation is
   unfulfilled. *)
let fulfilled ~lint ~triggered attr =
  has_lint lint attr && triggered
let warns_unfulfilled ~lint ~triggered attr =
  has_lint lint attr && not triggered
let is_clippy_lint lint =
  String.length lint > 8 && String.sub lint 0 8 = "clippy::"
let clippy_lints attr = List.filter is_clippy_lint attr.lints
let has_reason attr = attr.reason <> None
let count_reason attrs =
  List.length (List.filter has_reason attrs)


module CodexMcpSrcBinding = struct
  let expect_new () : expect_attr =
    { source = "codex-mcp/src/binding.rs";
      header = "#[expect( clippy::too_many_arguments, reason = \"the exact call authority stays together\" )]";
      lints = ["clippy::too_many_arguments"]; reason = Some "the exact call authority stays together";
      owner_kind = "fn";
      owner = "pub(crate) fn new(" }
  let all = [
    expect_new ();
  ]
end

module CodexMcpSrcCatalog = struct
  let expect_previous () : expect_attr =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[expect( clippy::expect_used, reason = \"materialized servers must have catalog registrations\" )]";
      lints = ["clippy::expect_used"]; reason = Some "materialized servers must have catalog registrations";
      owner_kind = "statement";
      owner = "let previous = self" }
  let all = [
    expect_previous ();
  ]
end

module CodexMcpSrcResourceOrigin = struct
  let expect_remember () : expect_attr =
    { source = "codex-mcp/src/resource_origin.rs";
      header = "#[expect( clippy::too_many_arguments, reason = \"only bounded provenance fields are retained\" )]";
      lints = ["clippy::too_many_arguments"]; reason = Some "only bounded provenance fields are retained";
      owner_kind = "fn";
      owner = "fn remember(" }
  let all = [
    expect_remember ();
  ]
end

let all_attrs =
  CodexMcpSrcBinding.all @ CodexMcpSrcCatalog.all @ CodexMcpSrcResourceOrigin.all
let total_lints = total_lints_of all_attrs
