(* Differential-loop scan registry, round 17 (tools
   side). Registration only: no comparison is executed
   here (hard rule to 2026-12-24 07:36 CST). Each entry
   names a difference surface, its upstream source, the
   occx module carrying the transcription, the compare
   method for the post-hard-rule loop, and the known
   version deviation. Classification follows CONTRACT
   section 7 via Codex_crate_goldens (oracle binary
   predates source baseline; never roll the spec back).

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_crate_goldens diff classification + known-diff
   registration, Codex_crate_goldens_body body compare
   and Codex_precomputed_export_compare canonical JSON reused
   unchanged. *)

module Goldens = Codex_crate_goldens
module Goldens_body = Codex_crate_goldens_body

type compare_method =
  | Tool_round_bytes (* same tool call, compare output bytes *)
  | State_compare (* drive both, compare resulting state *)
  | Golden_snapshot (* insta .snap body compare *)
  | Wire_bytes (* frame/record byte compare *)
  | Render_bytes (* rendered text byte compare *)
  | Score_order (* ranking order + score compare *)
  | Error_wording (* error text + exit/kind compare *)

let compare_method_name = function
  | Tool_round_bytes -> "tool-round-bytes"
  | State_compare -> "state-compare"
  | Golden_snapshot -> "golden-snapshot"
  | Wire_bytes -> "wire-bytes"
  | Render_bytes -> "render-bytes"
  | Score_order -> "score-order"
  | Error_wording -> "error-wording"

type scan_entry = {
  surface : string;
  upstream : string;
  occx_module : string;
  method_ : compare_method;
  known_deviation : string;
}

let entry surface upstream occx_module method_ known_deviation =
  { surface; upstream; occx_module; method_; known_deviation }

(* Known-deviation shorthand values used below:
   "oracle-skew" = surface may differ on the older
   oracle binary, register known-diff per CONTRACT 7;
   "none-known" = no deviation registered yet. *)
let scan_entries =
  [
    entry "unified-exec output bytes"
      "core/src/tools/handlers/unified_exec.rs + utils/pty"
      "codex_exec/codex_unified_exec_process_state" Tool_round_bytes
      "oracle-skew";
    entry "exec output truncation + omission marker"
      "utils/output-truncation + utils/head-tail-buffer"
      "codex_truncation/codex_utils_text_body" Render_bytes
      "none-known";
    entry "apply_patch seek + delta"
      "apply-patch/src/lib.rs" "codex_apply_patch" Tool_round_bytes
      "oracle-skew";
    entry "tool spec JSON schema compaction"
      "tools/src/json_schema.rs" "codex_json_schema" Wire_bytes
      "oracle-skew";
    entry "tool search BM25 ranking"
      "core/src/tools/tool_search.rs + tools/src/tool_search.rs"
      "codex_tool_search_ranking/codex_bm25_scoring" Score_order
      "f32 dot rounding transcribed; verify tie order";
    entry "file-search nucleo scores + indices"
      "file-search/src/{lib,snapshot}.rs (nucleo crate)"
      "codex_file_search_watcher_body" Score_order
      "nucleo score tables approximated; indices exact";
    entry "file-search name-bonus ranking"
      "file-search/src/snapshot.rs"
      "codex_file_search_watcher_body" Score_order "none-known";
    entry "file-watcher routing + fallback watches"
      "file-watcher/src/lib.rs (notify crate)"
      "codex_file_search_watcher_body" State_compare
      "backend event coalescing is OS-dependent";
    entry "fuzzy-match subsequence score"
      "utils/fuzzy-match/src/lib.rs" "codex_utils_text_body"
      Score_order "fold tables partial (Latin/Greek/Cyrillic)";
    entry "shell snapshot capture + replay"
      "core/src/shell_snapshot*.rs"
      "codex_shell_snapshot_body/codex_snapshot_replay_body"
      State_compare "oracle-skew";
    entry "shell literal extraction"
      "core/src/shell_snapshot_literals.rs"
      "codex_shell_snapshot_literals" Render_bytes "none-known";
    entry "tree-sitter bash CST + queries"
      "shell-command/src/bash.rs (tree-sitter-bash crate)"
      "codex_tree_sitter/codex_tree_sitter_grammar" State_compare
      "grammar table data not vendored; node-types unverified";
    entry "tree-sitter powershell CST + scanner order"
      "shell-command/src/powershell.rs (tree-sitter-powershell)"
      "codex_tree_sitter_grammar" State_compare
      "external-scanner token order unverified";
    entry "dangerous-command classification"
      "core/src/command_safety" "codex_tree_sitter" State_compare
      "windows rule predicates are sandbox-line";
    entry "MCP tool dispatch + result conversion"
      "core/src/tools/handlers/mcp.rs + codex-mcp"
      "codex_mcp_dispatch/codex_mcp_agent_body" Tool_round_bytes
      "oracle-skew";
    entry "MCP naming budget + approval routing"
      "codex-mcp/src + core/src/mcp_tool_call.rs"
      "codex_mcp_name_approval" Render_bytes "none-known";
    entry "rmcp stdio framing + lifecycle"
      "rmcp-client/src" "codex_mcp_rmcp" Wire_bytes "oracle-skew";
    entry "multi-agent spawn/wait/close items"
      "core/src/tools/handlers/multi_agents*.rs"
      "codex_multi_agent_handlers/codex_agent_control"
      Tool_round_bytes "oracle-skew";
    entry "code-mode cell lifecycle + output helpers"
      "code-mode{,-host,-runtime}/src"
      "codex_code_mode_runtime/codex_code_mode_interpreter_body"
      Tool_round_bytes "V8 isolate is host injection";
    entry "V8 value serialization + error text"
      "code-mode-runtime/src (rusty_v8)"
      "codex_image_resize_v8_conversion_body/codex_code_mode_v8" Render_bytes
      "JS engine semantics beyond value model unverified";
    entry "request_permissions grant round-trip"
      "core/src/tools/handlers/request_permissions.rs"
      "codex_request_permissions" State_compare
      "hybrid approval popup is a stage-1 deviation";
    entry "request_user_input registry"
      "core/src/tools/handlers/request_user_input.rs"
      "codex_request_user_input" State_compare "oracle-skew";
    entry "guardian elicitation + review decision"
      "core/src/guardian + ext/guardian"
      "codex_guardian_elicitation" State_compare "oracle-skew";
    entry "goals SQLite statements + accounting"
      "state/src + core/src/goals.rs"
      "codex_goals/codex_http_proxy_sqlite_body" State_compare
      "sqlx driver is host injection";
    entry "exec-server RPC dispatch + fs handles"
      "exec-server/src" "codex_exec_server_body" Wire_bytes
      "oracle-skew";
    entry "exec-server client reconnect + noise relay"
      "exec-server/src/client + noise channel"
      "codex_exec_server_client_body" Wire_bytes
      "clatter Noise crypto is host injection";
    entry "http-client proxy/TLS/cookie decisions"
      "http-client/src" "codex_http_client_tls_body" State_compare
      "reqwest transport is host injection";
    entry "outbound proxy resolution + NO_PROXY"
      "http-client/src/outbound_proxy.rs"
      "codex_http_proxy_sqlite_body" State_compare "none-known";
    entry "websocket frame codec + close codes"
      "websocket-client/src (tungstenite)"
      "codex_spawn_socket_dial_body" Wire_bytes "none-known";
    entry "spawn env/PATH/wait-status"
      "utils/pty + utils/process" "codex_process_socket_host_body" State_compare
      "oracle-skew";
    entry "image resize/encode/sanitizer"
      "utils/image/src/lib.rs (image crate)"
      "codex_image_resize_v8_conversion_body/codex_image_decision"
      Tool_round_bytes "codec byte-identity unverified";
    entry "plugin bundle pack/unpack + manifest"
      "plugin-materialization/src + core-plugins/src"
      "codex_plugin_bundle/codex_archive_manifest_body"
      State_compare "oracle-skew";
    entry "tar/gzip codec + signature verify"
      "plugin-archive-verification/src"
      "codex_archive_manifest_body/codex_deflate_rsa_codec_body"
      Wire_bytes "none-known";
    entry "deflate encoder vs miniz level 6"
      "miniz_oxide (flate2 backend)" "codex_deflate_miniz_body"
      Wire_bytes "byte-identity not claimed; profile registered";
    entry "inflate/gzip decode"
      "flate2/miniz_oxide decode" "codex_deflate_rsa_codec_body" Wire_bytes
      "none-known";
    entry "ryu shortest float + serde_json render"
      "ryu + serde_json" "codex_ryu_float_rendering_body" Render_bytes
      "none-known";
    entry "crate goldens inventory + snap compare"
      "insta snapshots workspace-wide" "codex_crate_goldens_body"
      Golden_snapshot "oracle binary predates source baseline";
    entry "core suite goldens (241)"
      "core/tests/suite snapshots" "codex_crate_goldens"
      Golden_snapshot "oracle-skew";
    entry "unified_exec + guardian goldens"
      "core snapshots (unified_exec 4, guardian 3)"
      "codex_crate_goldens_body" Golden_snapshot "oracle-skew";
    entry "git/npm marketplace execution"
      "core-plugins/src + git-utils/src" "codex_git_npm_powershell_body"
      State_compare "process execution is host injection";
    entry "powershell parser oracle lowering"
      "shell-command powershell_parser.ps1"
      "codex_git_npm_powershell_body" State_compare "test-only upstream";
    entry "stream-parser hidden tags + plan blocks"
      "utils/stream-parser/src" "codex_stream_parser_body"
      Render_bytes "none-known";
    entry "template parse/render errors"
      "utils/template/src/lib.rs" "codex_stream_parser_body"
      Error_wording "none-known";
    entry "MCP result truncation preview"
      "utils/output-truncation/src/lib.rs"
      "codex_utils_text_body" Render_bytes "none-known";
    entry "mixed output boundaries + omission notices"
      "utils/output-truncation/src/lib.rs"
      "codex_utils_text_body" State_compare "none-known";
    entry "tcp-tunnel admission race + relay"
      "tcp-tunnel/src/{transport,tcp,http2,websocket}.rs"
      "codex_tcp_tunnel_uds_body" State_compare
      "gateway/QUIC host injection; no live compare planned";
    entry "uds private dir + daemon directory"
      "uds/src/{lib,daemon_directory}.rs"
      "codex_tcp_tunnel_uds_body" State_compare
      "windows DACL path host injection";
    entry "sleep inhibitor backend selection"
      "utils/sleep-inhibitor/src" "codex_tcp_tunnel_uds_body"
      State_compare "platform backends host injection";
    entry "parallel tool-call scheduling + abort"
      "core/src/tools/parallel.rs" "codex_parallel_call_scheduler"
      State_compare "oracle-skew";
    entry "root pipeline tool exposure + mailbox"
      "core/src/session + tools router" "codex_tool_router_turn_pipeline"
      State_compare "oracle-skew";
    entry "spec plan exposure + namespace merge"
      "tools/src + core/src/tools/spec_plan.rs" "codex_spec_plan"
      Wire_bytes "oracle-skew";
  ]

let scan_entry_count = List.length scan_entries

let scan_surfaces_unique =
  let names = List.map (fun e -> e.surface) scan_entries in
  List.length names = List.length (List.sort_uniq compare names)

let scan_entries_complete =
  List.for_all
    (fun e ->
      e.surface <> "" && e.upstream <> "" && e.occx_module <> ""
      && e.known_deviation <> "")
    scan_entries

let scan_by_method method_ =
  List.filter (fun e -> e.method_ = method_) scan_entries

let scan_method_counts =
  [
    Tool_round_bytes;
    State_compare;
    Golden_snapshot;
    Wire_bytes;
    Render_bytes;
    Score_order;
    Error_wording;
  ]
  |> List.map (fun m -> (compare_method_name m, List.length (scan_by_method m)))

let scan_find surface =
  List.find_opt (fun e -> e.surface = surface) scan_entries

(* Loop step per entry (registration of method, not
   execution): capture both sides, normalize with the
   goldens-body normalizations, compare, classify per
   CONTRACT 7, register known-diff when version skew. *)
type scan_step =
  | Scan_capture_upstream
  | Scan_capture_occx
  | Scan_normalize
  | Scan_compare
  | Scan_classify
  | Scan_register

let scan_steps =
  [
    Scan_capture_upstream;
    Scan_capture_occx;
    Scan_normalize;
    Scan_compare;
    Scan_classify;
    Scan_register;
  ]

let scan_classify = Goldens.classify_diff

let scan_register_known_diff entry class_ =
  Goldens.register_known_diff ~diff_surface:entry.surface ~class_

let scan_compare_bodies = Goldens_body.compare_bodies

let scan_oracle_binary_version = Goldens.oracle_binary_version
let scan_source_baseline = Goldens.source_baseline
