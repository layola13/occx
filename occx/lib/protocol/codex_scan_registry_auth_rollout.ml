(* Protocol round 20, part 5: differential-loop scan
   registry expansion (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: NO comparison execution, registration only).

   Rounds 17+18+19 registered 98 surfaces. This module
   registers the surfaces round 20 made auditable
   (auth/account predicates, legacy-event fanout,
   rollout persistence policy, heartbeat/checkpoint):
   28 new entries, mirrored in COVERAGE.md round-20
   table; keep the two in sync. Every verdict not-run.
   Notes name the concrete drive input and the expected
   surface to diff.

   Reuse: entry/verdict shapes from round 17 registry,
   combined registry from round 19; ococ has no codex
   differential registry; no dune dependency on the
   ococ library. Paths/names verbatim (copy-first). *)

module Scan_registry = Codex_differential_scan_registry
module Scan_turn_metadata = Codex_scan_registry_turn_metadata

let e name upstream occx method_ delta notes :
    Scan_registry.scan_entry =
  { se_name = name; se_upstream = upstream;
    se_occx_module = occx; se_method = method_;
    se_version_delta = delta; se_notes = notes }

open Scan_registry

let scan_registry_auth_rollout : scan_entry list =
  [ e "auth mode wire + backend predicates"
      "protocol/src/auth.rs AuthMode"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: serialize all 8 modes; expect apikey/chatgpt/chatgptAuthTokens/headers/agentIdentity/personalAccessToken/bedrockApiKey/bedrockAccessKeys; has_chatgpt_account true only chatgpt/chatgptAuthTokens/personalAccessToken";
    e "auth plan from_raw_value aliases + case folding"
      "protocol/src/auth.rs PlanType::from_raw_value"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: HC/Education/PROMAX/mystery-tier inputs; expect enterprise/edu/promax known, unknown keeps original case";
    e "auth plan serde untagged case sensitivity"
      "protocol/src/auth.rs PlanType/KnownPlan serde"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: JSON \"hc\"/\"education\"/\"HC\"/\"Pro\"; expect first two known, last two Unknown verbatim";
    e "known plan display names"
      "protocol/src/auth.rs KnownPlan::display_name"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: all 22 plans; expect Pro (More)/Pro/Pro (Max) skew and industry plans displaying Enterprise";
    e "account plan family predicates"
      "protocol/src/account.rs PlanType predicates"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: full 23-variant truth table; expect native-USD only ent26/hc_consumption/law/finserv, workspace excludes free/go/plus/pro/prolite/promax/unknown";
    e "account plan serde other + no aliases"
      "protocol/src/account.rs PlanType serde"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: JSON \"hc\"/\"education\"/\"mystery\"; expect all Unknown (aliases are auth-side only)";
    e "auth-to-account plan conversion"
      "protocol/src/account.rs From impls"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: Known(all) + Unknown(raw); expect identity by variant, unknown collapses losing raw";
    e "refresh token failed error display"
      "protocol/src/auth.rs RefreshTokenFailedError"
      "Codex_auth_account_plan_types" Oracle_bytes
      "none known"
      "drive: each reason with message; expect Display = message alone";
    e "legacy user message flatten + rebased elements"
      "protocol/src/legacy_events.rs + items.rs accessors"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: mixed text/image/file/local/audio inputs; expect concatenated message, image_order, trimmed trailing details, rebased byte ranges";
    e "legacy agent message parts vs moderation"
      "protocol/src/legacy_events.rs AgentMessageItem"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: 2 text parts with and without moderation; expect 2 events vs 1 concatenated moderated event";
    e "legacy reasoning summary/raw gating"
      "protocol/src/legacy_events.rs ReasoningItem"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: show_raw false/true; expect summary-only vs summary+raw order";
    e "legacy command begin/end + in-progress decline"
      "protocol/src/legacy_events.rs CommandExecutionItem"
      "Codex_legacy_event_conversion" Golden_files
      "duration wire shape modelled"
      "drive: in_progress/completed/failed/declined, missing output/exit/duration; expect decline vs defaults";
    e "legacy dynamic tool request/response"
      "protocol/src/legacy_events.rs DynamicToolCallItem"
      "Codex_legacy_event_conversion" Golden_files
      "duration wire shape modelled"
      "drive: in_progress vs completed missing content/success; expect decline vs empty/false defaults";
    e "legacy collab begin/end matrix"
      "protocol/src/legacy_events.rs CollabAgentToolCallItem"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: all 9 tools x receiver present/absent x in_progress; expect private tools silent, spawn status not_found without receiver";
    e "legacy file change + mcp begin/end declines"
      "protocol/src/legacy_events.rs FileChange/McpToolCall"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: status absent, result+error both, neither, duration absent, arguments null; expect decline/result-wins/arguments omitted";
    e "legacy turn item + lifecycle dispatch"
      "protocol/src/legacy_events.rs TurnItem/HasLegacyEvent"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: every TurnItem variant via item_started/item_completed/bare; expect lifecycle-owned silent bare, delta events silent";
    e "legacy web search/image view/image generation/review"
      "protocol/src/legacy_events.rs misc items"
      "Codex_legacy_event_conversion" Golden_files
      "none known"
      "drive: each item completed; expect web_search_end/view_image_tool_call/image_generation_end inline result/review events with turn+item ids";
    e "rollout policy response item gates"
      "rollout/src/policy.rs should_persist_response_item*"
      "Codex_rollout_persistence_policy" Oracle_bytes
      "none known"
      "drive: all ResponseItem types + developer message; expect compaction_trigger/other dropped, memories set narrower";
    e "rollout policy event durable/legacy/transient sets"
      "rollout/src/policy.rs persisted_event_msg"
      "Codex_rollout_persistence_policy" State_compare
      "none known"
      "drive: every EventMsg type x legacy/paginated; expect three-set membership incl raw_response_completed guardian gate";
    e "rollout policy item-completed legacy keep set"
      "rollout/src/policy.rs persisted_item_completed_event"
      "Codex_rollout_persistence_policy" State_compare
      "extension sleep shape modelled"
      "drive: each TurnItem in legacy mode; expect function-output/plan/sleep/image-view-with-env/subagent-completed only";
    e "rollout policy paginated command output truncation"
      "rollout/src/policy.rs command truncation"
      "Codex_rollout_persistence_policy" Oracle_bytes
      "none known"
      "drive: aggregated_output 64KiB and 64KiB+1; expect verbatim vs middle-truncated with marker";
    e "rollout policy mcp arguments projection"
      "rollout/src/policy.rs truncate_mcp_tool_call"
      "Codex_rollout_persistence_policy" Oracle_bytes
      "none known"
      "drive: arguments >256KiB with/without persist_full metadata, ambiguous link_id; expect null/selector/connector-drop branches";
    e "rollout policy mcp result/error truncation"
      "rollout/src/policy.rs truncate_mcp_tool_call"
      "Codex_rollout_persistence_policy" Oracle_bytes
      "none known"
      "drive: result >64KiB with auth challenge, error >64KiB; expect challenge stripped before preview, error marker";
    e "rollout policy envelope filter"
      "rollout/src/policy.rs persisted_rollout_item(s)"
      "Codex_rollout_persistence_policy" State_compare
      "none known"
      "drive: every envelope type x history mode; expect realtime paginated-only, markers always kept";
    e "history heartbeat origin classification"
      "history/src/heartbeat.rs UserInputOrigin"
      "Codex_history_heartbeat_checkpoint" Oracle_bytes
      "none known"
      "drive: trigger strings + metadata kinds [], [user.heartbeat], [user.heartbeat,x], developer role; expect exact-single-kind user gate";
    e "history heartbeat envelope parse bounds"
      "history/src/heartbeat.rs Heartbeat::parse"
      "Codex_history_heartbeat_checkpoint" Oracle_bytes
      "none known"
      "drive: valid envelope, 3600-byte boundary, id 128/129 chars, bad charset, missing trailing newline; expect accept/decline per bound";
    e "history compaction checkpoint latest/usable/compatible"
      "history/src/compaction_checkpoint.rs"
      "Codex_history_heartbeat_checkpoint" State_compare
      "none known"
      "drive: malformed newest over valid older, missing id/empty encrypted, hash match/mismatch/empty/missing; expect newest wins, usable/compatible gates";
    e "auth rollout policy heartbeat golden suites registration"
      "protocol auth/account + rollout policy_tests + history heartbeat/checkpoint tests"
      "Codex_auth_account_plan_types+Codex_legacy_event_conversion+Codex_rollout_persistence_policy+Codex_history_heartbeat_checkpoint" Golden_files
      "execution deferred by hard rule"
      "drive: upstream test suites for the four areas; expect registered surfaces only, bodies not executed";
  ]

let scan_registry_auth_rollout_count = List.length scan_registry_auth_rollout
(* 28 *)

let scan_registry_all =
  Scan_turn_metadata.scan_registry_all @ scan_registry_auth_rollout

let scan_registry_all_count = List.length scan_registry_all
(* 126 *)
