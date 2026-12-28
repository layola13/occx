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
   bindings).  This module bodies the codex-mcp share
   (8 occurrences, 6 files,
   0 inner; owners fn 8;
   lints clippy::too_many_arguments 8)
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
let bodied_occurrences = 8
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


module CodexMcpSrcConnectionManager = struct
  let allow_call_tool () : allow_attr =
    { source = "codex-mcp/src/connection_manager.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn call_tool(" }
  let all = [
    allow_call_tool ();
  ]
end

module CodexMcpSrcMcpAuth = struct
  let allow_compute_auth_status () : allow_attr =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "async fn compute_auth_status(" }
  let all = [
    allow_compute_auth_status ();
  ]
end

module CodexMcpSrcMcpMod = struct
  let allow_read_mcp_resource () : allow_attr =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn read_mcp_resource(" }
  let allow_collect_mcp_server_status_snapshot_with_detail () : allow_attr =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn collect_mcp_server_status_snapshot_with_detail(" }
  let all = [
    allow_read_mcp_resource ();
    allow_collect_mcp_server_status_snapshot_with_detail ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let allow_new () : allow_attr =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) fn new(" }
  let allow_make_rmcp_client () : allow_attr =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) async fn make_rmcp_client(" }
  let all = [
    allow_new ();
    allow_make_rmcp_client ();
  ]
end

module CodexMcpSrcRuntime = struct
  let allow_latest_call_tool () : allow_attr =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub async fn latest_call_tool(" }
  let all = [
    allow_latest_call_tool ();
  ]
end

module CodexMcpSrcServer = struct
  let allow_new () : allow_attr =
    { source = "codex-mcp/src/server.rs";
      header = "#[allow(clippy::too_many_arguments)]";
      lints = ["clippy::too_many_arguments"]; reason = None;
      owner_kind = "fn";
      owner = "pub(crate) fn new(" }
  let all = [
    allow_new ();
  ]
end

let all_attrs =
  CodexMcpSrcConnectionManager.all @ CodexMcpSrcMcpAuth.all @ CodexMcpSrcMcpMod.all @ CodexMcpSrcRmcpClient.all @ CodexMcpSrcRuntime.all @ CodexMcpSrcServer.all
let total_lints = total_lints_of all_attrs
