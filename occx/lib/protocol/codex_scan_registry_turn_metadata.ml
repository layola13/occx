(* Protocol round 19, part 4: differential-loop scan
   registry expansion (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: NO comparison execution, registration only).

   Rounds 17+18 registered 72 surfaces. This module
   registers the surfaces round 19 made auditable
   (turn-metadata extractors, thread_data/realtime/
   mappers/serde_helpers) plus extractor test suites:
   26 new entries, mirrored in COVERAGE.md round-19
   table; keep the two in sync. Every verdict not-run.

   Reuse: entry/verdict shapes from round 17 registry,
   combined registry from round 18; ococ has no codex
   differential registry; no dune dependency on the
   ococ library. Paths/names verbatim (copy-first). *)

module R17 = Codex_protocol_r17_scan_registry
module R18 = Codex_protocol_r18_scan_registry

let e name upstream occx method_ delta notes : R17.scan_entry =
  { se_name = name; se_upstream = upstream;
    se_occx_module = occx; se_method = method_;
    se_version_delta = delta; se_notes = notes }

open R17

let scan_registry_r19 : scan_entry list =
  [ e "turn metadata extract dispatch + FORMAT tag" "app-server-protocol/src/turn_metadata_extractors/mod.rs" "Codex_protocol_r19_extractors_mcp" Golden_files "none known" "empty-id decline, variant routing, format 4096";
    e "turn metadata activity extractor" "turn_metadata_extractors/activity.rs" "Codex_protocol_r19_turn_metadata" Golden_files "trim is ASCII-shape vs Unicode Pattern_White_Space" "reasoning/command skill-path/commentary directive gates";
    e "turn metadata agents extractor + assignment preview" "turn_metadata_extractors/agents.rs" "Codex_protocol_r19_turn_metadata" Golden_files "none known" "participant ordering, 256 UTF-16 preview bound, deferred flag";
    e "turn metadata attachments/steer extractor" "turn_metadata_extractors/attachments.rs" "Codex_protocol_r19_turn_metadata" Golden_files "none known" "summary vs steer, audio decline, inline-image token/data: gate";
    e "turn metadata file edits patch budget + finish" "turn_metadata_extractors/file_edits.rs" "Codex_protocol_r19_turn_metadata" Golden_files "none known" "envelope overhead budget, rename attribution ambiguity decline";
    e "turn metadata generated image extractor" "turn_metadata_extractors/images.rs" "Codex_protocol_r19_turn_metadata" Golden_files "none known" "file vs inline ref, panorama prompt probe";
    e "turn metadata web search extractor" "turn_metadata_extractors/web_search.rs" "Codex_protocol_r19_turn_metadata" Golden_files "none known" "action shapes, text_result link filtering order";
    e "turn metadata MCP collect + receipt unwrap" "turn_metadata_extractors/mcp.rs" "Codex_protocol_r19_extractors_mcp" Golden_files "none known" "codex_apps proxy unwrap, error detection, status gates";
    e "turn metadata MCP display/requires-full-item" "turn_metadata_extractors/mcp.rs display" "Codex_protocol_r19_extractors_mcp" Golden_files "url crate parse modelled" "template/widget/inline-resource gates, credential URI decline";
    e "turn metadata MCP resources declared + legacy" "turn_metadata_extractors/mcp.rs resources" "Codex_protocol_r19_extractors_mcp" Golden_files "url normalization modelled" "version-1 declaration, notion/figma legacy shapes, activity sort/dedup";
    e "turn metadata provider credits" "turn_metadata_extractors/mcp.rs provider_credits" "Codex_protocol_r19_extractors_mcp" Golden_files "none known" "32-credit cap, icon https/theme/length filter";
    e "turn metadata native dynamic cards" "turn_metadata_extractors/native.rs" "Codex_protocol_r19_extractors_mcp" Golden_files "none known" "environment review/setup, created task, automation view/delete";
    e "turn metadata pages cards" "turn_metadata_extractors/pages.rs" "Codex_protocol_r19_extractors_mcp" Golden_files "none known" "connector routing, operation_results title attribution";
    e "turn metadata drive card" "turn_metadata_extractors/tool_cards.rs drive" "Codex_protocol_r19_extractors_mcp" Golden_files "url crate parse modelled" "URL key priority/dedup, title/mime fallback chain";
    e "turn metadata site + site schedule cards" "turn_metadata_extractors/tool_cards.rs site*" "Codex_protocol_r19_extractors_mcp" Golden_files "chrono RFC3339 modelled" "envelope payload choice, schedule suggestion UTF-16 bounds";
    e "turn metadata browser/computer-use card" "turn_metadata_extractors/tool_cards.rs browser" "Codex_protocol_r19_extractors_mcp" Golden_files "none known" "toolSurface decode, history gate, webMCP call validation";
    e "turn metadata record/card wire shapes" "protocol/v2/turn_metadata.rs" "Codex_protocol_r19_turn_metadata" Oracle_bytes "none known" "skip_serializing_none/default/double-option field presence";
    e "turn metadata list params/entry/page shapes" "protocol/v2/turn_metadata.rs list types" "Codex_protocol_r19_turn_metadata" Golden_files "paging body is app-server track's" "limit default/cap 128, entry ordinal shape";
    e "extractor golden suites (mcp/activity/agents/attachments/images/extraction)" "turn_metadata_extractors/*_tests.rs" "Codex_protocol_r19_extractors_mcp + r19_turn_metadata" Golden_files "execution deferred by hard rule" "registered surfaces only; bodies not executed";
    e "thread_data SessionSource/ThreadSource/history-mode conversions" "protocol/v2/thread_data.rs" "Codex_protocol_r19_thread_data" Oracle_bytes "none known" "mcp<->appServer, internal->unknown, serde(other)";
    e "thread_data Thread compat decoder" "protocol/v2/thread_data.rs ThreadCompatibility" "Codex_protocol_r19_thread_data" Oracle_bytes "turns decode delegated" "projectId/environments/section/historyMode omission defaults";
    e "thread_data Turn/TurnError + misalignment redaction" "protocol/v2/thread_data.rs" "Codex_protocol_r19_thread_data" Oracle_bytes "none known" "additionalDetails always None, Debug presence-only redaction";
    e "realtime history params/response contract" "protocol/v2/realtime_history.rs" "Codex_protocol_r19_thread_data" State_compare "projection read path is app-server/state tracks'" "observed window bounds, order, snapshot/required-through pending";
    e "mappers v1 exec-one-off to v2 command/exec" "protocol/mappers.rs" "Codex_protocol_r19_thread_data" Oracle_bytes "none known" "timeout overflow to 60000, all other fields defaulted";
    e "serde helpers empty-path/double-option/nullable schema" "protocol/serde_helpers.rs" "Codex_protocol_r19_thread_data" Oracle_bytes "none known" "absent vs null vs value three-state round-trip";
    e "rollout image reference token gate" "rollout/src/lib.rs is_rollout_image_reference" "Codex_protocol_r19_turn_metadata" Oracle_bytes "none known" "prefix gate in attachment extraction";
  ]

let scan_registry_r19_count = List.length scan_registry_r19 (* 26 *)

let scan_registry_all = R18.scan_registry_all @ scan_registry_r19

let scan_registry_all_count = List.length scan_registry_all
(* 44 (r17) + 28 (r18) + 26 (r19) = 98 *)

let scan_entries_by_method_all method_ =
  List.filter (fun entry -> entry.se_method = method_) scan_registry_all

let method_counts_all =
  List.map
    (fun m ->
      (R17.compare_method_name m,
       List.length (scan_entries_by_method_all m)))
    [ Oracle_bytes; Mock_sse; State_compare; Golden_files ]

let scan_registry_all_initial_results =
  List.map
    (fun entry -> { R17.sr_entry = entry; sr_verdict = R17.Scan_not_run })
    scan_registry_all

let scan_summary_all = R17.scan_summary scan_registry_all_initial_results
