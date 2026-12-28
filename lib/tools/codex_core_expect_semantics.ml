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
   This module bodies the core/tools + core/unified_exec share
   (core/tools 2 (core/unified_exec none); 2 occurrences,
   2 files; owners fn 2;
   lints clippy::await_holding_invalid_type 2; 2 with a reason)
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
let bodied_occurrences = 2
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


module CoreSrcToolsHandlersDynamic = struct
  let expect_request_dynamic_tool () : expect_attr =
    { source = "core/src/tools/handlers/dynamic.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"active turn checks and dynamic tool response registration must remain atomic\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "active turn checks and dynamic tool response registration must remain atomic";
      owner_kind = "fn";
      owner = "async fn request_dynamic_tool(" }
  let all = [
    expect_request_dynamic_tool ();
  ]
end

module CoreSrcToolsRegistry = struct
  let expect_dispatch_any_with_state () : expect_attr =
    { source = "core/src/tools/registry.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"tool dispatch must keep active-turn accounting atomic\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "tool dispatch must keep active-turn accounting atomic";
      owner_kind = "fn";
      owner = "pub(crate) async fn dispatch_any_with_state(" }
  let all = [
    expect_dispatch_any_with_state ();
  ]
end

let all_attrs =
  CoreSrcToolsHandlersDynamic.all @ CoreSrcToolsRegistry.all
let total_lints = total_lints_of all_attrs
