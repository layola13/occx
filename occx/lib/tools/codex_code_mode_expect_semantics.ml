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
   This module bodies the code-mode x4 share
   (code-mode x4 2 (code-mode-host 1,
   code-mode-runtime 1, code-mode and
   code-mode-protocol none); 2 occurrences,
   2 files; owners module 1, fn 1;
   lints dead_code 1, clippy::await_holding_invalid_type 1; 2 with a reason)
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


module CodeModeHostTestsGrpcTiming = struct
  let expect_recording_delegate () : expect_attr =
    { source = "code-mode-host/tests/grpc_timing.rs";
      header = "#[expect(dead_code, reason = \"Other suites use the shared cell_id helper.\")]";
      lints = ["dead_code"]; reason = Some "Other suites use the shared cell_id helper.";
      owner_kind = "module";
      owner = "mod recording_delegate;" }
  let all = [
    expect_recording_delegate ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeTests = struct
  let expect_shutdown_rejects_cell_admission_queued_before_the_registry_lock () : expect_attr =
    { source = "code-mode-runtime/src/session_runtime/tests.rs";
      header = "#[expect( clippy::await_holding_invalid_type, reason = \"test holds the registry lock to force admission ahead of shutdown\" )]";
      lints = ["clippy::await_holding_invalid_type"]; reason = Some "test holds the registry lock to force admission ahead of shutdown";
      owner_kind = "fn";
      owner = "async fn shutdown_rejects_cell_admission_queued_before_the_registry_lock() {" }
  let all = [
    expect_shutdown_rejects_cell_admission_queued_before_the_registry_lock ();
  ]
end

let all_attrs =
  CodeModeHostTestsGrpcTiming.all @ CodeModeRuntimeSrcSessionRuntimeTests.all
let total_lints = total_lints_of all_attrs
