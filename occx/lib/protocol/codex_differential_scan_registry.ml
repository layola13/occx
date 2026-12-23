(* Protocol round 17, part 4: differential-loop scan
   registry (T2 protocol, 2026-12-23; transcription only,
   hard rule until 2026-12-24 07:36 CST: compile sanity
   only, no network/login/dialogue testing, no debugging,
   NO comparison execution in this round).

   This module only REGISTERS the difference surfaces the
   differential loop will scan once the hard rule lifts:
   surface name, upstream source file (codex 52baeae),
   occx counterpart module, comparison method (oracle
   bytes / mock SSE / state comparison / golden files),
   and known version delta. The same list is mirrored in
   COVERAGE.md (round 17 section); keep the two in sync.
   Verdict accounting shapes are transcribed so the loop
   can record pass/diff/blocked per surface without
   inventing its bookkeeping then.

   Reuse (iron rule): golden registry/verdict shapes from
   round 14/16, compare shape from round 12. ococ has no
   codex differential registry; no dune dependency on the
   ococ library. Upstream paths/names transcribed verbatim
   per the copy-first rule. *)

type compare_method =
  | Oracle_bytes (* run upstream binary/crate, diff stdout/files byte-exact *)
  | Mock_sse (* replay recorded SSE/event stream into both, diff frames *)
  | State_compare (* drive both to same state, diff persisted state *)
  | Golden_files (* diff generated files against upstream goldens/fixtures *)

let compare_method_name = function
  | Oracle_bytes -> "oracle-bytes"
  | Mock_sse -> "mock-sse"
  | State_compare -> "state-compare"
  | Golden_files -> "golden-files"

type scan_entry = {
  se_name : string;
  se_upstream : string;
  se_occx_module : string;
  se_method : compare_method;
  se_version_delta : string;
  se_notes : string;
}

let e name upstream occx method_ delta notes =
  { se_name = name; se_upstream = upstream;
    se_occx_module = occx; se_method = method_;
    se_version_delta = delta; se_notes = notes }

let scan_registry : scan_entry list =
  [ e "protocol serde wire types"
      "codex-rs/protocol/src/protocol.rs"
      "Codex_protocol_types + Codex_event_payloads"
      Oracle_bytes "none known"
      "EventMsg/Op JSON round-trip, tag spellings, defaults";
    e "approvals wire types"
      "codex-rs/protocol/src/approvals.rs"
      "Codex_approvals" Oracle_bytes "none known"
      "approval request/response JSON shapes";
    e "permission profiles + intersection"
      "codex-rs/protocol/src/permissions.rs + permission_profile_intersection.rs"
      "Codex_permissions_enforcement" State_compare
      "Windows/glob enforcement modelled"
      "resolved profile equality over path sets";
    e "config types"
      "codex-rs/protocol/src/config_types.rs"
      "Codex_config_types" Oracle_bytes "none known"
      "enum spellings, serde defaults";
    e "models + openai models"
      "codex-rs/protocol/src/models.rs + openai_models.rs"
      "Codex_models + Codex_openai_models" Mock_sse
      "none known"
      "ResponseItem stream decode/encode over recorded SSE";
    e "items"
      "codex-rs/protocol/src/items.rs + items/"
      "Codex_items" Mock_sse "none known"
      "item lifecycle events, ids";
    e "history compaction + retained context"
      "codex-rs/history/src/lib.rs + retained_context.rs"
      "Codex_history" State_compare "none known"
      "compaction checkpoint state after same history";
    e "rollout JSONL envelope"
      "codex-rs/rollout/src/lib.rs + recorder.rs"
      "Codex_rollout + Codex_rollout_typed_payloads" Golden_files
      "none known"
      "RolloutLine 13 variants, ordinal/timestamp fields";
    e "rollout listing/search/session index"
      "codex-rs/rollout/src/list.rs + search.rs + session_index.rs"
      "Codex_rollout_filesystem" State_compare "none known"
      "same rollout dir, listing order + search hits";
    e "rollout compression (zstd frames)"
      "codex-rs/rollout/src/compression.rs"
      "Codex_cover_suffix_zstd_encoder + Codex_zstd_optimal_parser"
      Oracle_bytes
      "libzstd via zstd 0.13.3/zstd-safe 7.2.4; encoder byte-identity not claimed"
      "frame bytes per level, dictionary use, worker queue";
    e "state sqlite schema + migrations"
      "codex-rs/state/src/migrations.rs + runtime.rs"
      "Codex_state_migrations + Codex_state_db"
      State_compare "sqlite version on oracle machine"
      "schema dump + row state after migration chain";
    e "state log db + telemetry shape"
      "codex-rs/state/src/log_db.rs + telemetry.rs"
      "Codex_state_db" State_compare "none known"
      "log rows, filter behaviour; telemetry values in code only";
    e "app-server TS schema generation"
      "codex-rs/app-server-protocol/schema/typescript/"
      "Codex_generated_schema" Golden_files
      "ts_number retype not yet applied (integrator-owned)"
      "generated .ts byte diff per type";
    e "app-server JSON schema generation"
      "codex-rs/app-server-protocol/schema/json/"
      "Codex_json_schema + Codex_json_schema_validator_codecs"
      Golden_files "none known"
      "335 schema docs byte diff";
    e "precomputed exports"
      "codex-rs/app-server-protocol/src/precomputed_exports.rs + schema/precomputed/"
      "Codex_precomputed_payload + Codex_schema_codecs_precomputed"
      Golden_files "zstd payloads: see compression delta"
      "stable/experimental export payload compare";
    e "python SDK generated types"
      "sdk/python/src/openai_codex/"
      "Codex_generated_python + Codex_sdk_types"
      Golden_files "pydantic version on oracle machine"
      "model_dump/model_dump_json, smart-union branch choice";
    e "pydantic error wording + truncation"
      "sdk/python (pydantic runtime)"
      "Codex_pydantic_smart_union_generator + Codex_ryu_power_table"
      Oracle_bytes "pydantic truncation modelled, not core-verified"
      "validation error text, input_value 50-char cap";
    e "record codecs (generated)"
      "codex-rs/app-server-protocol/src/lib.rs"
      "Codex_record_codecs" Oracle_bytes "none known"
      "per-type encode/decode round-trip vs upstream serde";
    e "serde_json float rendering (Ryu)"
      "Cargo.lock ryu 1.0.22 via serde_json 1.0.157"
      "Codex_ryu_table_cover_trainer + Codex_ryu_power_table + Codex_ryu_split_literals"
      Oracle_bytes "literal table vs generated audit registered"
      "f64/f32 shortest rendering over edge corpus";
    e "serde_json error positions"
      "Cargo.lock serde_json 1.0.157"
      "Codex_ryu_power_table" Oracle_bytes
      "error column model not core-verified"
      "line/column + message over malformed corpus";
    e "IDNA UTS46 + bidi + CONTEXTJ"
      "Cargo.lock idna_adapter 1.2.1 / icu_normalizer 2.2.0"
      "Codex_idna_mapping_table + Codex_idna_bidi_contextj + Codex_unicode_joining_tables"
      Oracle_bytes
      "mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived; pinned icu may be newer"
      "domain_to_ascii accept/reject + punycode over label corpus";
    e "emoji data + RGI sequences"
      "unicode emoji-data (UTS #51)"
      "Codex_unicode_emoji_tables" Oracle_bytes
      "table Unicode 17.0"
      "property membership + sequence segmentation";
    e "redact word-boundary tables"
      "Cargo.lock regex 1.12.3 unicode word class"
      "Codex_unicode_emoji_tables" Oracle_bytes
      "table Unicode 17.0"
      "redaction spans over text corpus";
    e "ECMA pattern semantics"
      "codex-rs/protocol (pattern fields)"
      "Codex_pattern_ecma" Oracle_bytes "none known"
      "pattern accept/reject + match spans";
    e "path URI / absolute path types"
      "codex-rs/protocol/src/protocol.rs (AbsolutePathBuf)"
      "Codex_path_uri" Oracle_bytes "none known"
      "URI parse/render, Windows path shapes modelled";
    e "shell environment + sanitized git url"
      "codex-rs/protocol/src/shell_environment.rs + sanitized_git_url.rs"
      "Codex_protocol_auxiliary_types" Oracle_bytes "none known"
      "env filtering, URL sanitization output";
    e "num format + budget units"
      "codex-rs/protocol/src/num_format.rs + budget_units.rs"
      "Codex_precomputed_export_pydantic_plans" Oracle_bytes "none known"
      "formatted strings over value corpus";
    e "crate goldens (registered tests)"
      "codex-rs/protocol + history + rollout + state test suites"
      "Codex_crate_goldens_registry + Codex_goldens_runner_sdk_samples"
      Golden_files "execution deferred by hard rule"
      "1,036 registered tests: pass/skip/should_panic accounting";
    e "SDK sample runner"
      "sdk/python + sdk/typescript samples"
      "Codex_goldens_runner_sdk_samples" State_compare
      "network/login gates; spawn injected"
      "sample assertions + child env contract";
    e "COVER dictionary training"
      "zstd dictBuilder (COVER/fastCover)"
      "Codex_ryu_table_cover_trainer + Codex_cover_suffix_zstd_encoder"
      Oracle_bytes
      "trainer byte-identity not claimed; tie-break contract in r17 optimal module"
      "dictionary bytes + dictID over sample corpus";
    e "zstd entropy table selection"
      "libzstd FSE/HUF selection"
      "Codex_zstd_optimal_parser + Codex_zstd_frame_codec"
      Oracle_bytes
      "cost model modelled; repeat mode added r17"
      "mode choice + header bytes per block corpus";
    e "zstd optimal parser (btopt/btultra)"
      "libzstd optimal parsing"
      "Codex_zstd_optimal_parser" Oracle_bytes
      "candidate order + price refresh modelled"
      "sequence stream per level 17-19 corpus";
    e "generated-code formatting (prettier/ruff)"
      "sdk + schema generation pipeline"
      "Codex_internal_schema_sdk_dump_semantics" Golden_files
      "formatter versions on oracle machine"
      "formatted output byte diff for generated subsets";
    e "sqlite quick-check + interrupt"
      "codex-rs/state/src/sqlite.rs"
      "Codex_internal_schema_sdk_dump_semantics" State_compare
      "none known" "pragma shape, interrupt codes";
    e "macOS ACL / Windows guard predicates"
      "codex-rs/protocol/src/permissions/"
      "Codex_internal_schema_sdk_dump_semantics + Codex_permissions_enforcement"
      State_compare "platform guards modelled on Linux"
      "predicate verdicts over path/ACL corpus";
    e "sandbox projection input contract"
      "codex-rs/protocol/src/permissions.rs"
      "Codex_internal_schema_sdk_dump_semantics" State_compare
      "bwrap/seatbelt rendering is sandbox track's"
      "projection inputs from resolved permissions";
    e "experimental API surface"
      "codex-rs/app-server-protocol (experimental exports)"
      "Codex_experimental_api_registry" Golden_files
      "none known" "experimental type set + gating";
    e "archive codec"
      "codex-rs/rollout + state archive paths"
      "Codex_archive_codec" Oracle_bytes "none known"
      "archive encode/decode bytes";
    e "ids (thread/session/response-item)"
      "codex-rs/protocol/src/thread_id.rs + session_id.rs + response_item_id.rs"
      "Codex_ids" Oracle_bytes "none known"
      "id parse/render, ordering";
    e "realtime + request user input/permissions"
      "codex-rs/protocol/src/realtime.rs + request_user_input.rs + request_permissions.rs"
      "Codex_protocol_types + Codex_protocol_auxiliary_types"
      Mock_sse "none known"
      "event shapes over recorded stream";
    e "guardian transcript + review format"
      "codex-rs/protocol/src/guardian_transcript.rs + review_format.rs"
      "Codex_precomputed_export_pydantic_plans" Oracle_bytes "none known"
      "rendered transcript text";
    e "memory citation + version"
      "codex-rs/protocol/src/memory_citation.rs + memory_version.rs"
      "Codex_protocol_auxiliary_types" Oracle_bytes "none known"
      "citation parse/render";
    e "dynamic tools + plan tool + tool name"
      "codex-rs/protocol/src/dynamic_tools.rs + plan_tool.rs + tool_name.rs"
      "Codex_protocol_auxiliary_types" Mock_sse "none known"
      "tool spec JSON shapes";
    e "agent path / environment / capabilities"
      "codex-rs/protocol/src/agent_path.rs + environment.rs + capabilities.rs"
      "Codex_regexp_pydantic_interpreter" State_compare "none known"
      "path resolution + capability state";
  ]

let scan_registry_count = List.length scan_registry

let scan_entries_by_method method_ =
  List.filter (fun entry -> entry.se_method = method_) scan_registry

(* Verdict accounting for the loop (shapes only; no
   comparison is executed in this round). *)
type scan_verdict =
  | Scan_pass
  | Scan_diff of string
  | Scan_blocked of string
  | Scan_not_run

type scan_result = {
  sr_entry : scan_entry;
  sr_verdict : scan_verdict;
}

let scan_summary results =
  let count verdict =
    List.length
      (List.filter (fun r -> r.sr_verdict = verdict) results)
  in
  let diffs =
    List.length
      (List.filter
         (fun r ->
           match r.sr_verdict with Scan_diff _ -> true | _ -> false)
         results)
  in
  let blocked =
    List.length
      (List.filter
         (fun r ->
           match r.sr_verdict with
           | Scan_blocked _ -> true
           | _ -> false)
         results)
  in
  (count Scan_pass, diffs, blocked, count Scan_not_run)

let scan_registry_initial_results =
  List.map
    (fun entry -> { sr_entry = entry; sr_verdict = Scan_not_run })
    scan_registry
