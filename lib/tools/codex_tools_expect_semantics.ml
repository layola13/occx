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
   This module bodies the the remaining crates share
   (remaining crates 7 (apply-patch 3,
   file-search 2, shell-command 1, execpolicy 1;
   tools/file-system/file-watcher/
   exec-server-protocol/git-utils/ext-goal none); 7 occurrences,
   5 files; owners expression 3, statement 2, field 2;
   lints clippy::expect_used 5, clippy::unwrap_used 2; 0 with a reason)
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
let bodied_occurrences = 7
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


module ApplyPatchSrcInvocation = struct
  let expect_query_new () : expect_attr =
    { source = "apply-patch/src/invocation.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "expression";
      owner = "Query::new(" }
  let all = [
    expect_query_new ();
  ]
end

module ApplyPatchSrcLib = struct
  let expect_filename () : expect_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "let filename = path.basename().expect(\"path should not be empty\");" }
  let expect_self_struct () : expect_attr =
    { source = "apply-patch/src/lib.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "expression";
      owner = "Self {" }
  let all = [
    expect_filename ();
    expect_self_struct ();
  ]
end

module ExecpolicySrcParser = struct
  let expect_eval_extra () : expect_attr =
    { source = "execpolicy/src/parser.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "expression";
      owner = "eval.extra" }
  let all = [
    expect_eval_extra ();
  ]
end

module FileSearchSrcLib = struct
  let expect_limit () : expect_attr =
    { source = "file-search/src/lib.rs";
      header = "#[expect(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "field";
      owner = "limit: NonZero::new(20).unwrap()," }
  let expect_threads () : expect_attr =
    { source = "file-search/src/lib.rs";
      header = "#[expect(clippy::unwrap_used)]";
      lints = ["clippy::unwrap_used"]; reason = None;
      owner_kind = "field";
      owner = "threads: NonZero::new(2).unwrap()," }
  let all = [
    expect_limit ();
    expect_threads ();
  ]
end

module ShellCommandSrcBash = struct
  let expect_parser_set_language () : expect_attr =
    { source = "shell-command/src/bash.rs";
      header = "#[expect(clippy::expect_used)]";
      lints = ["clippy::expect_used"]; reason = None;
      owner_kind = "statement";
      owner = "parser.set_language(&lang).expect(\"load bash grammar\");" }
  let all = [
    expect_parser_set_language ();
  ]
end

let all_attrs =
  ApplyPatchSrcInvocation.all @ ApplyPatchSrcLib.all @ ExecpolicySrcParser.all @ FileSearchSrcLib.all @ ShellCommandSrcBash.all
let total_lints = total_lints_of all_attrs
