(* Differential-loop scan registry expansion: MCP
   elicitation/resource, streamable-HTTP adapter and
   catalog cache surfaces (tools side).  Registration
   only: no comparison is executed here (hard rule to
   2026-12-24 07:36 CST); every entry verdict is not-run.
   Extends the sqlite/v8/spawn registry with the surfaces
   transcribed in Codex_mcp_elicitation_resource_body,
   Codex_rmcp_http_adapter_body and
   Codex_mcp_catalog_cache_body.  Classification per
   CONTRACT section 7.
   ococ reuse (copy-style): Codex_differential_scan_body
   entry type, Codex_differential_scan_diagnostics
   _policy_body detailed_entry, and
   Codex_differential_scan_sqlite_v8_spawn combined count
   reused unchanged. *)

module Scan = Codex_differential_scan_body
module Scan_diagnostics_policy =
  Codex_differential_scan_diagnostics_policy_body
module Scan_sqlite_v8_spawn = Codex_differential_scan_sqlite_v8_spawn

let detailed = Scan_diagnostics_policy.detailed
let elicitation_module = "codex_mcp_elicitation_resource_body"
let http_module = "codex_rmcp_http_adapter_body"
let catalog_module = "codex_mcp_catalog_cache_body"

let mcp_catalog_http_scan_entries =
  [
    detailed "elicitation capability projection"
      "rmcp-client/src/elicitation_client_service.rs new"
      elicitation_module Scan.State_compare "none-known"
      "harness: extensions with/without form+userVerification objects"
      "openai/form key; elicitation form/userVerification non-object"
      "support flags identical; non-object settings unsupported";
    detailed "elicitation dispatch order"
      "rmcp-client/src/elicitation_client_service.rs handle_request"
      elicitation_module Scan.State_compare "none-known"
      "harness: each request kind x capability set"
      "typed, custom create, verification mode, form, bad mode, other"
      "dispatch target identical incl invalid elicitation mode";
    detailed "elicitation early cancellation saturation"
      "rmcp-client/src/elicitation_client_service.rs cancellations"
      elicitation_module Scan.State_compare "none-known"
      "harness: 1024 early cancels, oversized string id, duplicate"
      "early ids before request; 1025th; id over 1024 bytes"
      "saturated clears early; approval-unavailable vs interrupted";
    detailed "elicitation create race priority"
      "rmcp-client/src/elicitation_client_service.rs create_elicitation"
      elicitation_module Scan.State_compare "none-known"
      "harness: cancel token + host response same tick"
      "biased select inputs in each pairing"
      "context cancel wins; host error internal wording";
    detailed "elicitation restore context meta"
      "rmcp-client/src/elicitation_client_service.rs restore_context_meta"
      elicitation_module Scan.Wire_bytes "none-known"
      "harness: context meta with progressToken over each variant"
      "persist meta; non-object form meta"
      "progressToken removed; context wins; non-object drops meta";
    detailed "elicitation form parsing"
      "rmcp-client/src/elicitation_client_service.rs form parsers"
      elicitation_module Scan.Error_wording "none-known"
      "harness: missing params, missing fields, unknown mode tag"
      "openai/form and openai/elicitation/create payloads"
      "missing params / invalid params wordings identical";
    detailed "elicitation result modern vs legacy"
      "rmcp-client/src/elicitation_client_service.rs result rendering"
      elicitation_module Scan.Wire_bytes "none-known"
      "harness: render response at 2025 and 2026-07-28 peers"
      "accept with content and object/non-object meta"
      "typed vs custom shape; non-object meta rejected modern only";
    detailed "logging handler notifications"
      "rmcp-client/src/logging_client_handler.rs"
      elicitation_module Scan.Render_bytes "none-known"
      "harness: cancelled/progress/resource/list/logging events"
      "each level emergency..debug with logger present/absent"
      "log lines and severity routing identical";
    detailed "resource page and codex apps listing"
      "codex-mcp/src/resource_client.rs list paths"
      elicitation_module Scan.State_compare "none-known"
      "harness: cursor/no-cursor, catalog mime, result shapes"
      "mcp/plugin vs other mime; typed/custom/other result"
      "params, early route and error contexts identical";
    detailed "event stream recv and cancel"
      "codex-mcp/src/resource_client.rs McpEventStream"
      elicitation_module Scan.State_compare "none-known"
      "harness: removal, notification meta, each completion kind"
      "biased recv inputs; drop without recv"
      "removal error, _meta fold, ended vs failed, 30s cancel steps";
    detailed "resource origin bounds and checkpoint"
      "codex-mcp/src/resource_origin.rs checkpoint/restore"
      elicitation_module Scan.State_compare "none-known"
      "harness: 64/65 origins, 1024/1025 bytes, blank connector"
      "checkpoint with links present; invalid checkpoint"
      "checkpoint only with widgets; invalid resets empty";
    detailed "resource origin remember and annotate"
      "codex-mcp/src/resource_origin.rs remember/annotate_links"
      elicitation_module Scan.Wire_bytes "none-known"
      "harness: widget+links incl plugin/skill schemes, spoofed id"
      "codex_apps call, ambiguous link argument, error result"
      "retained set and origin_call_id annotation identical";
    detailed "resource origin observe and rollback"
      "codex-mcp/src/resource_origin.rs observe"
      elicitation_module Scan.State_compare "none-known"
      "harness: turn starts, completed items, rollback past start"
      "duplicate turn, oversized turn id, num_turns overflow"
      "queues, eviction and full reset identical";
    detailed "origin read gates and meta"
      "codex-mcp/src/resource_origin.rs read_for_origin"
      elicitation_module Scan.Error_wording "none-known"
      "harness: fail each gate in order; link present/absent"
      "uri/ambiguity/tool/connector/link/policy failures"
      "gate wordings and threadId/target/legacy meta identical";
    detailed "event opener auth matching"
      "codex-mcp/src/event_stream.rs matches_auth/open"
      elicitation_module Scan.State_compare "none-known"
      "harness: agent-identity, account, none pairings"
      "account id absent with differing full identity"
      "match results, decline response, timeout selection identical";
    detailed "http adapter error wordings"
      "rmcp-client/src/http_client_adapter.rs error enum"
      http_module Scan.Error_wording "none-known"
      "harness: construct each adapter error"
      "session 404, hook, status, header, too-large"
      "Display wordings byte-identical";
    detailed "http post preparation and headers"
      "rmcp-client/src/http_client_adapter.rs post_message_inner"
      http_module Scan.Wire_bytes "none-known"
      "harness: discovery/event/modern posts, hook vs prepared"
      "header sets with auth/session presence only"
      "caps, redirect policy, trace use, header order identical";
    detailed "http post early status gates"
      "rmcp-client/src/http_client_adapter.rs status gates"
      http_module Scan.State_compare "none-known"
      "harness: 404/401/403/202/204 and reply-body posts"
      "challenges present/absent; insufficient scope present"
      "outcome per status identical incl joined challenges";
    detailed "http transient retry and task poll"
      "rmcp-client/src/http_client_adapter.rs non-success path"
      http_module Scan.State_compare "none-known"
      "harness: transient statuses x handshake/poll/tools-list"
      "correlated rpc error on poll; interrupted poll body"
      "retryable flag, retry-after presence, preview hiding identical";
    detailed "http discovery rejection matrix"
      "rmcp-client/src/http_client_adapter.rs discovery rejection"
      http_module Scan.State_compare "none-known"
      "harness: 3xx/4xx/5xx x sessionless/final-attempt"
      "initial discovery, reoffer, challenge present"
      "plain error vs fallback answer per cell identical";
    detailed "http rejection classification"
      "rmcp-client/src/http_client_adapter.rs classify_http_rejection"
      http_module Scan.State_compare "none-known"
      "harness: rpc error, gateway json, batch, truncated bodies"
      "error.code equal to status with/without id; plain text"
      "rpc/unexpected/http classification identical";
    detailed "legacy discovery fallback translation"
      "rmcp-client/src/http_client_adapter.rs legacy fallback"
      http_module Scan.State_compare "none-known"
      "harness: discover result/error variants and id mismatch"
      "legacy-only offers, explicit rejection, -32000 evidence"
      "method-not-found translation or mismatch error identical";
    detailed "http body preview and collect cap"
      "rmcp-client/src/http_client_adapter.rs preview/collect"
      http_module Scan.Render_bytes "none-known"
      "harness: 8192-byte boundary inside multibyte char; chunk caps"
      "oversized body; chunk crossing cap"
      "preview truncation count and too-large wording identical";
    detailed "sse event size limit"
      "rmcp-client/src/http_client_adapter.rs SseEventSizeLimit"
      http_module Scan.State_compare "none-known"
      "harness: comment lines, CRLF, blank reset, repeat observe"
      "events at and over cap across chunk splits"
      "retained accounting and latched failure identical";
    detailed "http get stream and delete session"
      "rmcp-client/src/http_client_adapter.rs get/delete"
      http_module Scan.State_compare "none-known"
      "harness: 405/404/500 and content-type matrix"
      "modern protocol header present/absent"
      "outcomes, caps and GET/DELETE wordings identical";
    detailed "same origin redirect hops"
      "rmcp-client/src/http_client_redirect.rs execute"
      http_module Scan.State_compare "none-known"
      "harness: redirect chains cross-origin/http-domain/limit"
      "301/302/303/307/308 POST and HEAD hops"
      "hop decisions, method rewrite, header retention identical";
    detailed "www authenticate insufficient scope"
      "rmcp-client/src/www_authenticate.rs scope parser"
      http_module Scan.State_compare "none-known"
      "harness: quoted pairs, duplicate params, multi-challenge"
      "insufficient_scope with valid/invalid/duplicate scope"
      "required scope extraction identical; unterminated rejected";
    detailed "www authenticate discovery pinning"
      "rmcp-client/src/www_authenticate.rs discovery_challenges"
      http_module Scan.Wire_bytes "none-known"
      "harness: resource_metadata same/cross origin, relative url"
      "scope with equals sign; malformed trailing parameter"
      "kept fields, escaping and origin pinning identical";
    detailed "client capability projection"
      "codex-mcp/src/client_capabilities.rs"
      catalog_module Scan.State_compare "none-known"
      "harness: declared extensions x recipient trust"
      "userVerification present; network policy declared"
      "retained/stripped/re-added extensions identical";
    detailed "tool request meta hook gates"
      "codex-mcp/src/tool_request_meta.rs apply"
      catalog_module Scan.Error_wording "none-known"
      "harness: mismatch each gate; key already present"
      "exact registration with/without meta object"
      "no-op vs missing-object vs key-present wordings identical";
    detailed "client catalog notification refresh"
      "codex-mcp/src/client_tool_catalog.rs refresh_after_notifications"
      catalog_module Scan.State_compare "none-known"
      "harness: churn during fetch, cooldown, cancel mid-fetch"
      "two attempts, persistent churn, fetch error"
      "publish/cooldown/bail behaviour identical";
    detailed "client catalog hard refresh and admission"
      "codex-mcp/src/client_tool_catalog.rs refresh/run_with_snapshot"
      catalog_module Scan.State_compare "none-known"
      "harness: equivalent vs changed republication, stale snapshot"
      "explicit refresh after snapshot; shared update equal tools"
      "admission decisions and revision bumps identical";
    detailed "catalog equality ordering"
      "codex-mcp/src/client_tool_catalog.rs catalogs_match"
      catalog_module Scan.State_compare "none-known"
      "harness: permuted tools with duplicate identities"
      "same set reordered; duplicates swapped"
      "match results identical incl stable duplicate order";
    detailed "tool catalog cache acceptance and ttl"
      "codex-mcp/src/tool_catalog_cache.rs context reads"
      catalog_module Scan.State_compare "none-known"
      "harness: disabled/expired/untracked/tracked snapshots"
      "before-discovery with newer modern generation"
      "revision/tools/deadline answers identical";
    detailed "tool catalog cache generations"
      "codex-mcp/src/tool_catalog_cache.rs publish/discovery"
      catalog_module Scan.State_compare "none-known"
      "harness: stale ticket publish, disable, modern discovery"
      "generations out of order; annotations present"
      "publish acceptance and annotation stripping identical";
    detailed "tool catalog cache identity vetoes"
      "codex-mcp/src/tool_catalog_cache.rs identity"
      catalog_module Scan.State_compare "fingerprint-verify"
      "harness: http/stdio config matrix for cacheability"
      "helper/oauth/scopes/remote-env/discover-local variants"
      "cacheable decisions and fingerprint fields identical";
    detailed "mcp server key identity"
      "codex-mcp/src/server_key.rs"
      catalog_module Scan.Wire_bytes "none-known"
      "harness: unscoped and environment-scoped keys"
      "serialize/deserialize/display each form"
      "serde shape and display identical";
  ]

let mcp_catalog_http_scan_entry_count =
  List.length mcp_catalog_http_scan_entries

let mcp_catalog_http_scan_method_counts =
  let count method_ =
    List.length
      (List.filter
         (fun e -> e.Scan_diagnostics_policy.base.Scan.method_ = method_)
         mcp_catalog_http_scan_entries)
  in
  List.map
    (fun method_ -> (Scan.compare_method_name method_, count method_))
    [ Scan.Tool_round_bytes; Scan.State_compare;
      Scan.Golden_snapshot; Scan.Wire_bytes; Scan.Render_bytes;
      Scan.Score_order; Scan.Error_wording ]

let combined_scan_entry_count =
  Scan_sqlite_v8_spawn.combined_scan_entry_count
  + mcp_catalog_http_scan_entry_count

let mcp_catalog_http_scan_surfaces_unique =
  let surfaces =
    List.map
      (fun e -> e.Scan_diagnostics_policy.base.Scan.surface)
      mcp_catalog_http_scan_entries
  in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)

let mcp_catalog_http_scan_all_detailed =
  List.for_all
    (fun e ->
      e.Scan_diagnostics_policy.command <> ""
      && e.Scan_diagnostics_policy.input <> ""
      && e.Scan_diagnostics_policy.expected <> "")
    mcp_catalog_http_scan_entries

(* Verdict registry: registration only, nothing executed. *)
let mcp_catalog_http_scan_verdicts =
  List.map
    (fun e -> (e.Scan_diagnostics_policy.base.Scan.surface, "not-run"))
    mcp_catalog_http_scan_entries
