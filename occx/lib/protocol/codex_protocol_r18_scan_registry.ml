(* Protocol round 18, part 4: differential-loop scan
   registry expansion (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: compile sanity only, no network/login/dialogue
   testing, no debugging, NO comparison execution).

   Round 17 registered 44 surfaces. This module registers
   the surfaces round 18 made auditable (state crate
   goldens, utils-adjacent crates and their live bodies)
   plus the remaining protocol-track surfaces that had
   no entry: 28 new entries, mirrored in COVERAGE.md
   round-18 table; keep the two in sync. Registration
   only -- every verdict stays not-run until the hard
   rule lifts.

   Reuse (iron rule): entry/verdict shapes from round 17
   scan registry; ococ has no codex differential registry;
   no dune dependency on the ococ library. Upstream
   paths/names verbatim (copy-first). *)

module R17 = Codex_protocol_r17_scan_registry

let e name upstream occx method_ delta notes : R17.scan_entry =
  { se_name = name; se_upstream = upstream;
    se_occx_module = occx; se_method = method_;
    se_version_delta = delta; se_notes = notes }

open R17

let scan_registry_r18 : scan_entry list =
  [ e "state crate goldens (267 tests)"
      "codex-rs/state/src/ (36 test files)"
      "Codex_protocol_r18_state_goldens + Codex_state_db"
      State_compare
      "sqlite version on oracle machine; 231 tokio bodies"
      "temp-home sqlite state diff per registered test name";
    e "state migrations goldens"
      "codex-rs/state/src/migrations_tests.rs + 84 SQL files"
      "Codex_state_migrations" State_compare
      "checksum/execution_time stamp modelled"
      "fresh + upgrade + dirty + renumber DB shapes";
    e "state memories/goals/logs runtime"
      "codex-rs/state/src/runtime/{memories,goals,logs}.rs"
      "Codex_state_db" State_compare "none known"
      "claim/lease/prune outcomes over seeded DB";
    e "state thread sections/projects/read state"
      "codex-rs/state/src/runtime/{thread_sections,projects,thread_read_state}.rs"
      "Codex_state_db" State_compare "none known"
      "ordering + receipt state diff";
    e "utils/path-uri goldens (98 tests)"
      "codex-rs/utils/path-uri/src/"
      "Codex_path_uri" Oracle_bytes
      "url-crate IDNA host rewriting modelled (r5)"
      "parse/render/join/config-path byte diff";
    e "utils/absolute-path goldens (35 tests)"
      "codex-rs/utils/absolute-path/src/"
      "Codex_path_uri + Codex_protocol_r14_permissions"
      Oracle_bytes "1 ignored test upstream"
      "absolutize + system-alias shapes";
    e "utils/output-truncation live body"
      "codex-rs/utils/output-truncation/src/lib.rs"
      "Codex_protocol_r18_utils_live" Oracle_bytes
      "none known"
      "formatted/mixed/boundary truncation byte diff";
    e "utils/string truncation + approx tokens"
      "codex-rs/utils/string/src/truncate.rs"
      "Codex_protocol_r18_utils_live + Codex_protocol_semantics"
      Oracle_bytes "none known"
      "marker wording, budgets, char boundaries";
    e "utils/string json helpers"
      "codex-rs/utils/string/src/json.rs"
      "Codex_protocol_r18_utils_live" Oracle_bytes
      "none known"
      "ascii escaping, bounded byte limit error";
    e "utils/string metric tag / uuid / markdown suffix"
      "codex-rs/utils/string/src/lib.rs"
      "Codex_protocol_r18_utils_live" Oracle_bytes
      "regex_lite leftmost match modelled by scanner"
      "sanitize/find_uuids/normalize suffix outputs";
    e "utils/json-equality equivalent"
      "codex-rs/utils/json-equality/src/lib.rs"
      "Codex_protocol_r18_utils_live" Oracle_bytes
      "depth-64 decline + repeated-key ambiguity"
      "key-order/number-spelling equivalence verdicts";
    e "utils/model-facing-id goldens (10 tests)"
      "codex-rs/utils/model-facing-id/"
      "Codex_event_payloads + Codex_history" Oracle_bytes
      "none known"
      "id allocation wire shapes";
    e "secrets sanitizer + local store goldens (12 tests)"
      "codex-rs/secrets/src/"
      "Codex_protocol_semantics" Oracle_bytes
      "redact word table Unicode 17.0 (r15)"
      "redaction outputs; credential values never in reports";
    e "truncation policy budgets"
      "codex-rs/protocol/src/protocol.rs TruncationPolicy"
      "Codex_protocol_r18_utils_live" Oracle_bytes
      "none known"
      "byte/token budget + 1.2 allowance ceil";
    e "mcp tool result truncation"
      "codex-rs/utils/output-truncation truncate_mcp_tool_result"
      "Codex_protocol_r18_utils_live" Mock_sse
      "none known"
      "preview/link-budget/auth-challenge stripping";
    e "error context budget"
      "codex-rs/utils/output-truncation ErrorContextBudget"
      "Codex_protocol_r18_utils_live" Oracle_bytes
      "none known"
      "256/512 detail charging across errors";
    e "combined protocol-track goldens (1,513 tests)"
      "protocol+history+rollout+app-server-protocol+state+utils"
      "Codex_protocol_r18_utils_goldens + Codex_protocol_r16_goldens_live"
      Golden_files
      "execution deferred by hard rule"
      "libtest accounting: pass/fail/ignored/filtered";
    e "rollout recorder writer lock + ordinal"
      "codex-rs/rollout/src/{recorder,writer_lock,ordinal}.rs"
      "Codex_rollout_fs" State_compare "none known"
      "append/lock contention state diff";
    e "rollout reverse scanner + seekable reader"
      "codex-rs/rollout/src/{reverse_jsonl_scanner,seekable_reader}.rs"
      "Codex_rollout_fs" Oracle_bytes "none known"
      "prefix/tail byte windows over .jsonl/.zst";
    e "history guardian checkpoint envelope"
      "codex-rs/history/src/guardian_history.rs"
      "Codex_history + Codex_rollout_typed" Golden_files
      "none known"
      "flattened payload + metadata round-trip";
    e "protocol parse_command + shell environment"
      "codex-rs/protocol/src/{parse_command,shell_environment}.rs"
      "Codex_approvals + Codex_protocol_extra" Oracle_bytes
      "none known"
      "parsed command variants + env scrub table";
    e "protocol network policy + request country"
      "codex-rs/protocol/src/{network_policy,request_country}.rs"
      "Codex_protocol_types" Oracle_bytes "none known"
      "policy JSON + country enum spellings";
    e "protocol hooks + guardian transcript"
      "codex-rs/protocol/src/{hooks,guardian_transcript}.rs"
      "Codex_event_payloads + Codex_protocol_longtail"
      Oracle_bytes "none known"
      "hook run summary + transcript rendering";
    e "app-server protocol experimental derive"
      "codex-rs/app-server-protocol (experimental_api)"
      "Codex_protocol_r13_experimental" Golden_files
      "none known"
      "experimental retention in generated trees";
    e "generated python SDK model_dump"
      "sdk/python (pydantic runtime)"
      "Codex_protocol_r15_longtail + Codex_generated_python"
      Oracle_bytes "pydantic version on oracle machine"
      "by_alias/exclude_* dump byte diff";
    e "zstd dictionary finalize + shrink"
      "zstd dictBuilder (COVER finalize)"
      "Codex_protocol_r15_ryu_cover + Codex_protocol_r16_cover_zstd_live"
      Oracle_bytes "trainer byte-identity not claimed"
      "dictID/header/entropy-table bytes";
    e "idna domain_to_ascii checked (bidi+contextj)"
      "Cargo.lock idna_adapter 1.2.1 / icu_normalizer 2.2.0"
      "Codex_protocol_r16_bidi_contextj + Codex_protocol_r17_joining_full"
      Oracle_bytes
      "mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived"
      "label accept/reject + punycode output";
    e "serde strict derive edges"
      "serde derive (deny_unknown/duplicate/missing)"
      "Codex_protocol_semantics + Codex_rollout_typed"
      Oracle_bytes "error columns modelled (r16)"
      "strict decoder error wording + position";
  ]

let scan_registry_r18_count = List.length scan_registry_r18 (* 28 *)

let scan_registry_all = R17.scan_registry @ scan_registry_r18

let scan_registry_all_count = List.length scan_registry_all
(* 44 (r17) + 28 (r18) = 72 *)

let scan_entries_by_method_all method_ =
  List.filter
    (fun entry -> entry.se_method = method_)
    scan_registry_all

let method_counts_all =
  List.map
    (fun m ->
      (R17.compare_method_name m,
       List.length (scan_entries_by_method_all m)))
    [ Oracle_bytes; Mock_sse; State_compare; Golden_files ]

(* Initial verdicts: all not-run (registration only). *)
let scan_registry_all_initial_results =
  List.map
    (fun entry -> { R17.sr_entry = entry; sr_verdict = R17.Scan_not_run })
    scan_registry_all

let scan_summary_all =
  R17.scan_summary scan_registry_all_initial_results
