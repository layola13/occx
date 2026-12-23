(* Protocol round 21, part 6: differential-loop scan
   registry expansion (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: NO comparison execution, registration only).

   Rounds 17-20 registered 126 surfaces. This module
   registers the surfaces round 21 made auditable
   (item builders, event mapping, rollout list,
   live/thread-history projection, census deltas):
   33 new entries, mirrored in COVERAGE.md round-21
   table; keep the two in sync. Every verdict not-run.
   Notes name the concrete drive input and the expected
   surface to diff.

   Reuse: entry/verdict shapes from round 17 registry,
   combined registry from round 20; ococ has no codex
   differential registry; no dune dependency on the
   ococ library. Paths/names verbatim (copy-first). *)

module Scan_registry = Codex_differential_scan_registry
module Scan_auth_rollout = Codex_scan_registry_auth_rollout

let e name upstream occx method_ delta notes : Scan_registry.scan_entry =
  { se_name = name;
    se_upstream = upstream;
    se_occx_module = occx;
    se_method = method_;
    se_version_delta = delta;
    se_notes = notes }

open Scan_registry

let scan_registry_item_projection : scan_entry list =
  [ e "command presentation redaction + shlex join"
      "item_builders.rs CommandExecutionPresentation::from_raw"
      "Codex_app_server_item_builders" Oracle_bytes
      "shlex quoting modelled"
      "drive: argv with spaces/quotes/NUL/secret assignments; expect redacted shlex-joined command, NUL placeholder";
    e "command actions path-uri projection"
      "item_builders.rs command_actions_for_path_uri"
      "Codex_app_server_item_builders" Oracle_bytes
      "PathUri join modelled lexically"
      "drive: read/list/search/unknown parsed_cmd, opaque cwd; expect read dropped on join failure, query redacted";
    e "file change builders + patch conversion sort"
      "item_builders.rs build_file_change_* + convert_patch_changes"
      "Codex_app_server_item_builders" Golden_files
      "pathUri qualification modelled"
      "drive: add/delete/update+move changes unsorted; expect path-sorted changes, move suffix in diff, statuses";
    e "command execution begin/end builders"
      "item_builders.rs build_command_execution_*"
      "Codex_app_server_item_builders" Golden_files
      "none known"
      "drive: empty/nonempty aggregated_output, huge duration; expect null output, i64::MAX duration clamp";
    e "guardian item synthesis declines"
      "item_builders.rs build_item_from_guardian_event"
      "Codex_app_server_item_builders" Oracle_bytes
      "execve parse_command classifier modelled"
      "drive: command/execve/write_stdin/apply_patch/network/mcp/permissions, sandbox-retry id, missing target; expect only command/execve items";
    e "guardian review notification started/completed"
      "item_builders.rs guardian_auto_approval_review_notification"
      "Codex_app_server_item_builders" Oracle_bytes
      "none known"
      "drive: all 5 statuses, empty turn_id, missing completed_at/decision_source; expect fallbacks";
    e "file update change display paths/label/diff body"
      "item_builders.rs FileUpdateChange display_*"
      "Codex_app_server_item_builders" Oracle_bytes
      "environment URI rendering modelled"
      "drive: local/foreign/missing URIs, rename one-sided owner, arrow/quote/control paths; expect labels + stripped move suffix";
    e "event mapping dynamic + collab arms"
      "event_mapping.rs DynamicToolCallResponse + Collab*"
      "Codex_app_server_event_mapping" Golden_files
      "none known"
      "drive: spawn/interaction/wait/close/resume begin+end, errored/not_found/no-receiver; expect status matrix + agentsStates";
    e "event mapping delta arms"
      "event_mapping.rs delta notifications"
      "Codex_app_server_event_mapping" Oracle_bytes
      "none known"
      "drive: agent/plan/reasoning summary+raw/section break; expect method names + indexes";
    e "event mapping item started/completed"
      "event_mapping.rs ItemStarted/ItemCompleted"
      "Codex_app_server_event_mapping" Golden_files
      "TurnItem nested renames modelled"
      "drive: agent message with content_format, completed_at 0, content_token_count; expect cleared source, null completed, count passthrough";
    e "event mapping exec/patch/mcp/terminal arms"
      "event_mapping.rs Exec*/PatchApplyUpdated/Mcp/Terminal"
      "Codex_app_server_event_mapping" Oracle_bytes
      "utf8-lossy modelled"
      "drive: exec begin/output delta/end, patch update, mcp progress foreign turn, terminal; expect originating turn wins for mcp";
    e "event mapping unsupported event unreachable"
      "event_mapping.rs unreachable tail"
      "Codex_app_server_event_mapping" Oracle_bytes
      "exception vs panic modelled"
      "drive: user_message/error events; expect Unsupported_item_event";
    e "thread item payload from turn item"
      "v2/item.rs From<CoreTurnItem>"
      "Codex_app_server_event_mapping" Golden_files
      "nested enum renames modelled"
      "drive: every TurnItem variant; expect agent text join, reasoning rename, command presentation, file-change default status";
    e "rollout list cursor parse/serialize"
      "rollout/src/list.rs parse_cursor + Cursor serde"
      "Codex_rollout_thread_list" Oracle_bytes
      "offset normalization modelled"
      "drive: RFC3339, legacy format, ts|uuid, bad uuid, extra pipes; expect accept/decline + round-trip";
    e "rollout list anchor skip semantics"
      "rollout/src/list.rs AnchorState"
      "Codex_rollout_thread_list" State_compare
      "none known"
      "drive: descending (ts,id) stream vs anchor with/without id; expect legacy cursor skips whole timestamp";
    e "rollout list filesystem cursor sort keys"
      "rollout/src/list.rs filesystem_sort_key/cursor"
      "Codex_rollout_thread_list" Oracle_bytes
      "none known"
      "drive: created/updated/recency with missing fields; expect fallback chains";
    e "rollout list cwd/provider/source filters"
      "rollout/src/list.rs SummaryFilters/ProviderMatcher/matches_cwd_filters"
      "Codex_rollout_thread_list" Oracle_bytes
      "path normalization modelled POSIX"
      "drive: attached, source allowlist, provider default, cwd exact vs normalized; expect match matrix";
    e "rollout list head summary scan"
      "rollout/src/list.rs read_head_summary"
      "Codex_rollout_thread_list" Golden_files
      "none known"
      "drive: fork meta, guardian source, legacy+paginated user previews, goal objective, scan limits; expect preview/first-message + early exits";
    e "rollout list build item gate + head projection"
      "rollout/src/list.rs build_thread_item/read_head_for_summary"
      "Codex_rollout_thread_list" Golden_files
      "none known"
      "drive: no preview/fork/attached/include-empty, head record mix; expect gate + 10-record projection";
    e "rollout list session meta head errors"
      "rollout/src/list.rs read_session_meta_*"
      "Codex_rollout_thread_list" Oracle_bytes
      "none known"
      "drive: response-before-meta, image refs before meta, unknown history mode, empty, bad UTF-8; expect reasons";
    e "rollout list traverse pagination + scan cap"
      "rollout/src/list.rs traverse_* loops"
      "Codex_rollout_thread_list" State_compare
      "fs traversal injected"
      "drive: page fill, filtered candidates, 10000 scan cap, updated sort ties; expect next_cursor/reached_scan_cap";
    e "rollout list find path decision flow"
      "rollout/src/list.rs find_thread_path_by_id_str*"
      "Codex_rollout_thread_list" State_compare
      "db/fs/search injected"
      "drive: verified/unverified/stale/mismatch/missing/db-error, filename vs search, scan error; expect pick + fallback reason";
    e "rollout list filename selection + date parts"
      "rollout/src/list.rs find_*_from_filenames/rollout_date_parts"
      "Codex_rollout_thread_list" Oracle_bytes
      "none known"
      "drive: same-second rollouts, active vs archived duplicates, sibling prefetch gates, short names; expect newest/first picks";
    e "live projection observe delta accumulation"
      "live_thread_projection.rs observe"
      "Codex_live_thread_projection" State_compare
      "none known"
      "drive: turn/item lifecycle, agent/plan/reasoning deltas, patch update, error willRetry; expect snapshot state";
    e "live projection retention + eviction"
      "live_thread_projection.rs retention modes"
      "Codex_live_thread_projection" State_compare
      "none known"
      "drive: in-progress-only, keep-latest-text corrections, evicted ids, release saved MCP; expect retention matrix";
    e "live projection command output cap"
      "live_thread_projection.rs append_capped_command_output"
      "Codex_live_thread_projection" Oracle_bytes
      "none known"
      "drive: delta >20000 chars, cumulative overflow, multibyte boundary; expect truncated prefix + tail";
    e "turn items view summary projection"
      "turn_items_view.rs project_items/is_delivered_prompt"
      "Codex_live_thread_projection" Oracle_bytes
      "kind is_prompt set modelled"
      "drive: notLoaded/full/summary, compaction-first, delegation/heartbeat/automation prompts; expect opening+final selection";
    e "thread history projection per line"
      "thread_history_projection.rs project_rollout_line"
      "Codex_live_thread_projection" Golden_files
      "none known"
      "drive: turn started/complete/aborted/item completed/other lines; expect change sets + status/error mapping";
    e "mappers exec one-off params"
      "mappers.rs ExecOneOffCommandParams conversion"
      "Codex_live_thread_projection" Oracle_bytes
      "none known"
      "drive: timeout present/absent/overflow; expect defaults + 60000 fallback";
    e "error constructors + debug/downcast/kind"
      "protocol/src/error.rs constructors/Debug"
      "Codex_pubfn_census_audit" Oracle_bytes
      "debug rendering modelled"
      "drive: all unit/tuple constructors, Stream debug with/without retry delay; expect details + kind names";
    e "retained saved retention + source identity"
      "history retained_context.rs MessageRetention::saved/source"
      "Codex_pubfn_census_audit" State_compare
      "ptr identity modelled"
      "drive: settings-applied newest wins incl. None, compacted fallback, foreign thread; expect saved retention";
    e "image dimensions + externalize/hydrate plans"
      "rollout/src/images.rs dimensions/batching/hydration"
      "Codex_pubfn_census_audit" State_compare
      "store IO injected"
      "drive: zero dimensions, batch flush, digest dedupe, remaining budget, replay invalid vs abort; expect plans";
    e "permissions materialize path-uris guard"
      "protocol/src/permissions.rs materialize_*_with_path_uris"
      "Codex_pubfn_census_audit" Oracle_bytes
      "home-relative detection modelled"
      "drive: project-roots/glob expansion per root, deny home-relative subpath; expect expansion or clear-all-grants";
  ]

let scan_registry_item_projection_count = List.length scan_registry_item_projection
(* 33 *)

let scan_registry_all = Scan_auth_rollout.scan_registry_all @ scan_registry_item_projection

let scan_registry_all_count = List.length scan_registry_all
(* 159 *)
