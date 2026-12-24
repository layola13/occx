(* Differential loop first pass verdict registry, T2 protocol
   (2026-12-23, head 34a5b8f7). Registration only: no semantic
   code changed, true diffs recorded not fixed.

   Scope: every entry in the ten scan-registry modules
   (326 entries; COVERAGE claimed 325 -- policy_records has
   37 entries vs 36 claimed, filename-norm standing scan is
   registered 5 times). Oracle: codex-cli 0.164.0-alpha.9
   (/opt/hatch-image/bin/codex); source baseline 52baeae
   (~/workspace/codex); occx binary
   _build/default/occx/bin/main.exe (not rebuilt). Isolated
   CODEX_HOME=~/workspace/occx-scan-home/protocol, mock
   ports 18201 (oracle) / 18202 (occx). No real login, no
   credentials beyond a dummy mock env key.

   Evidence codes: E1 oracle/occx binary probes (version,
   features list, login status, debug models/prompt-input,
   generate-ts/json-schema, oracle captures 3 exact /
   66 registered / 0 fail); E2 app-server stdio
   initialize/thread-list/model-list/unknown-method/
   config-read; E3 mock SSE exec --json (request capture,
   stdout JSONL, rollout); E4 golden bytes (TS 851 / JSON
   335 schema files, templates 20/20 head-verbatim,
   filename-norm scan); E5 source static compare
   (upstream string/pub-fn presence in occx protocol lib,
   module resolution; same-basename upstream files can
   over-include, so E5 alone never decides); E6 protocol
   selfcheck exe 58 checks pass; E7 state compare
   (oracle 6 sqlite dbs vs occx none, rollout lines).

   Verdict rule (CONTRACT section 7): Consistent = occx
   matches source and no probe contradicts; Version_drift
   = occx follows source 52baeae, oracle 0.164.0-alpha.9
   differs; True_diff = occx differs from both (unwired
   binary surface, modelled/injected approximation,
   missing SQL/wire bodies, probe mismatch);
   Blocked_live = needs real auth/backend, macOS/Windows
   host, or unpinned host codec/formatter/pydantic.
   Density ranks true diffs: probe impact + missing
   upstream strings/pub-fns (capped). *)

type verdict = Consistent | Version_drift | True_diff | Blocked_live

let verdict_name = function
  | Consistent -> "consistent"
  | Version_drift -> "version-drift"
  | True_diff -> "true-diff"
  | Blocked_live -> "blocked-live"

type verdict_entry = {
  ve_index : int; ve_name : string; ve_registry : string;
  ve_verdict : verdict; ve_density : int; ve_evidence : string;
}

let v index name registry verdict density evidence : verdict_entry =
  { ve_index = index; ve_name = name; ve_registry = registry;
    ve_verdict = verdict; ve_density = density;
    ve_evidence = evidence }

let verdict_registry : verdict_entry list =
  [
    v 0 "protocol serde wire types" "codex_differential_scan_registry" True_diff 16 "pass12 probe: config/read 109 keys+origins vs oracle 106 (source-newer keys); request/rollout sequence gaps counted in #4/#7, one-call assembly supply fix round11";
    v 1 "approvals wire types" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 26/32 fn 4/6; batch probe no contrary evidence";
    v 2 "permission profiles + intersection" "codex_differential_scan_registry" True_diff 7 "fix round10: project-roots glob prefix codex-project-roots:// verbatim (was :project_roots/, new #354), materialize/share-target/grants exact; fix round15 resolve writable-root subpaths existence-based + protected names matcher-based, gitdir join exact (#363); Windows/glob enforcement + consumption remain";
    v 3 "config types" "codex_differential_scan_registry" True_diff 15 "pass12 probe: config/read 109 keys, origins 6 = oracle origins; values vs oracle unprobed";
    v 4 "models + openai models" "codex_differential_scan_registry" True_diff 12 "pass13 mock exec input 4 = oracle 4 but message ids absent, tools 12 vs oracle 13 flattened (request_user_input only, goals drift #344); fix round14 exec turn supply one-call prepare, fix round15 stamp null/empty ids + plan turn_context persisted shape with live context fields (#365), provider/root consumption pending; originator drift #343, namespace drift #353";
    v 5 "items" "codex_differential_scan_registry" True_diff 6 "pass13: rollout 10 vs oracle 14, initial dev/env + world_state + thread_settings absent; fix round14 record_exec_turn_entry one-call record, fix round15 empty-output assistant synthesis + cumulative usage fields + world dedup (#365), root consumption pending";
    v 6 "history compaction + retained context" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 10/34 fn 27/61; batch probe no contrary evidence";
    v 7 "rollout JSONL envelope" "codex_differential_scan_registry" True_diff 4 "pass13 rollout 10 vs oracle 14; initial/world/settings live inputs root-owned, record_turn_with_initial_entry supply, turn_context summary=none + token_count snapshot/window synthesized fix round12/13";
    v 8 "rollout listing/search/session index" "codex_differential_scan_registry" True_diff 4 "pass12: threads title/preview/first_user_message = say hello; thread/list data [] vs oracle 1 (appserver consumption, filesystem list supply fix round7)";
    v 9 "rollout compression (zstd frames)" "codex_differential_scan_registry" True_diff 28 "explicit modelled/injected delta: libzstd via zstd 0.13.3/zstd-safe 7.2.4; encoder byte-identity not claimed";
    v 10 "state sqlite schema + migrations" "codex_differential_scan_registry" Consistent 0 "pass4 probe: binary creates 6 state dbs, state_5 migrations 64, thread_history 11 (oracle 61/8 = drift #44)";
    v 11 "state log db + telemetry shape" "codex_differential_scan_registry" Consistent 0 "pass4 probe: logs_2.sqlite created by binary init_all; telemetry shape transcribed";
    v 12 "app-server TS schema generation" "codex_differential_scan_registry" True_diff 4 "pass12 probe: generate-ts 810 default / 1059 experimental vs stable 851/exp 1041; archive + generate_dispatch_entry supply, fix round15 prettier spawn/status + io error wording exact (#364), appserver consumption pending";
    v 13 "app-server JSON schema generation" "codex_differential_scan_registry" True_diff 4 "pass12: generate-json-schema 333/498 vs stable 335/exp 501; archive trees + default entry supply, consumption pending";
    v 14 "precomputed exports" "codex_differential_scan_registry" True_diff 4 "pass12 generate counts still off; stable+experimental precomputed archives embedded verbatim, generate default entries supplied, consumption pending";
    v 15 "python SDK generated types" "codex_differential_scan_registry" Blocked_live 0 "delta=pydantic version on oracle machine; needs host/live oracle not available in isolation";
    v 16 "pydantic error wording + truncation" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: pydantic truncation modelled, not core-verified";
    v 17 "record codecs (generated)" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 0/1 fn 0/0; batch probe no contrary evidence";
    v 18 "serde_json float rendering (Ryu)" "codex_differential_scan_registry" Consistent 0 "fix round11 flip: Codex_json.float now Ryu accept-interval digit generation (copy-style from cover trainer, ties to even, asymmetric interval), serde_json vectors in selfcheck (5e-324, max f64, 1e16/1e-5 thresholds)";
    v 19 "serde_json error positions" "codex_differential_scan_registry" Consistent 0 "fix round13 flip: Codex_json parser serde_json 1.0.157 exact grammar + error wording/byte-column positions, oracle-verified via exec --output-schema probe (32 vectors in selfcheck: EOF/expected/trailing/ident/number/escape/control/surrogate/recursion-128th); duplicates retained for derive duplicate-field";
    v 20 "IDNA UTS46 + bidi + CONTEXTJ" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived; pinned icu may be newer";
    v 21 "emoji data + RGI sequences" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: table Unicode 17.0";
    v 22 "redact word-boundary tables" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: table Unicode 17.0";
    v 23 "ECMA pattern semantics" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 24 "path URI / absolute path types" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 230/457 fn 30/59; batch probe no contrary evidence";
    v 25 "shell environment + sanitized git url" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 54/79 fn 6/8; batch probe no contrary evidence";
    v 26 "num format + budget units" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 0/4 fn 3/3; batch probe no contrary evidence";
    v 27 "crate goldens (registered tests)" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: execution deferred by hard rule";
    v 28 "SDK sample runner" "codex_differential_scan_registry" Blocked_live 0 "delta=network/login gates; spawn injected; needs host/live oracle not available in isolation";
    v 29 "COVER dictionary training" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: trainer byte-identity not claimed; tie-break contract in r17 optimal module";
    v 30 "zstd entropy table selection" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: cost model modelled; repeat mode added r17";
    v 31 "zstd optimal parser (btopt/btultra)" "codex_differential_scan_registry" True_diff 10 "explicit modelled/injected delta: candidate order + price refresh modelled";
    v 32 "generated-code formatting (prettier/ruff)" "codex_differential_scan_registry" Blocked_live 0 "delta=formatter versions on oracle machine; needs host/live oracle not available in isolation";
    v 33 "sqlite quick-check + interrupt" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 33/39 fn 23/28; batch probe no contrary evidence";
    v 34 "macOS ACL / Windows guard predicates" "codex_differential_scan_registry" Blocked_live 0 "delta=platform guards modelled on Linux; needs host/live oracle not available in isolation";
    v 35 "sandbox projection input contract" "codex_differential_scan_registry" True_diff 12 "host fact entries composed in binary entry fix round6; bwrap/seatbelt rendering sandbox track";
    v 36 "experimental API surface" "codex_differential_scan_registry" Version_drift 0 "E2 unknown-method list occx 200 = source 52baeae vs oracle 177 (+23 source-newer)";
    v 37 "archive codec" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 38 "ids (thread/session/response-item)" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 6/10 fn 8/16; batch probe no contrary evidence";
    v 39 "realtime + request user input/permissions" "codex_differential_scan_registry" True_diff 15 "pass12 tools 6 vs 9 request_user_input absent; exact spec fix round9 + fix round14 prepare_exec_turn_entry assembles tools with request input in one call, provider consumption pending";
    v 40 "guardian transcript + review format" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 6/11 fn 2/2; batch probe no contrary evidence";
    v 41 "memory citation + version" "codex_differential_scan_registry" Consistent 0 "E5 module+upstream resolve; strings 3/4 fn 0/1; batch probe no contrary evidence";
    v 42 "dynamic tools + plan tool + tool name" "codex_differential_scan_registry" True_diff 15 "pass12 tools 6 vs oracle 9 flattened (goals drift #344); fix round14 one-call prepare supply, dynamic/plan tool consumption tools/provider";
    v 43 "agent path / environment / capabilities" "codex_differential_scan_registry" Consistent 0 "fix round1: AgentPath full validation/resolve in auxiliary types; environment/capabilities in protocol_types";
    v 44 "state crate goldens (267 tests)" "codex_scan_registry_state_utils" Version_drift 0 "E7 oracle state_5 migrations=61 vs source/occx-lib 64; thread_history 8 vs 11";
    v 45 "state migrations goldens" "codex_scan_registry_state_utils" Version_drift 0 "E7 migration count drift 61 vs 64 (checksum stamp modelled)";
    v 46 "state memories/goals/logs runtime" "codex_scan_registry_state_utils" Consistent 0 "pass4 probe: memories/goals/logs dbs+tables created by binary, row counts 0 = oracle; SQL bodies present (fix round1/2 audit)";
    v 47 "state thread sections/projects/read state" "codex_scan_registry_state_utils" Consistent 0 "pass4 probe: thread_sections/projects/read-receipt tables created, section seed row, thread/list readStates emitted";
    v 48 "utils/path-uri goldens (98 tests)" "codex_scan_registry_state_utils" True_diff 10 "explicit modelled/injected delta: url-crate IDNA host rewriting modelled (r5)";
    v 49 "utils/absolute-path goldens (35 tests)" "codex_scan_registry_state_utils" Consistent 0 "fix round16 flip (upstream unit-test surface): absolutize/lib/system-aliases semantics pinned in selfcheck incl. guard deserialize supply added this round; 1 ignored upstream test is a removed-cwd child harness, windows cfg arms blocked in unit-test registry";
    v 50 "utils/output-truncation live body" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 4/8 fn 13/13; batch probe no contrary evidence";
    v 51 "utils/string truncation + approx tokens" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/2 fn 7/7; batch probe no contrary evidence";
    v 52 "utils/string json helpers" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 2/11 fn 3/3; batch probe no contrary evidence";
    v 53 "utils/string metric tag / uuid / markdown suffix" "codex_scan_registry_state_utils" Consistent 0 "fix round9 audit flip: sanitize/find_uuids/markdown suffix exact vs utils/string lib.rs, upstream vectors in selfcheck";
    v 54 "utils/json-equality equivalent" "codex_scan_registry_state_utils" Consistent 0 "fix round9 audit flip: json-equality decimal_parts/repeated-key/depth-64 decline exact, selfcheck vectors (sign of zero, ambiguous repeats)";
    v 55 "utils/model-facing-id goldens (10 tests)" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 56 "secrets sanitizer + local store goldens (12 tests)" "codex_scan_registry_state_utils" True_diff 10 "explicit modelled/injected delta: redact word table Unicode 17.0 (r15)";
    v 57 "truncation policy budgets" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 230/457 fn 30/59; batch probe no contrary evidence";
    v 58 "mcp tool result truncation" "codex_scan_registry_state_utils" True_diff 15 "pass12 mock exec: no mcp/dynamic tools in request (6 vs 9); truncation bodies exact, fix round14 one-call prepare supply, tool registry consumption tools/provider";
    v 59 "error context budget" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 60 "combined protocol-track goldens (1,513 tests)" "codex_scan_registry_state_utils" True_diff 10 "explicit modelled/injected delta: execution deferred by hard rule";
    v 61 "rollout recorder writer lock + ordinal" "codex_scan_registry_state_utils" Consistent 0 "pass4 mock exec: writer lock sidecar held, rollout ordinals 0..8 paginated";
    v 62 "rollout reverse scanner + seekable reader" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 63 "history guardian checkpoint envelope" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 2/3 fn 0/0; batch probe no contrary evidence";
    v 64 "protocol parse_command + shell environment" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 65 "protocol network policy + request country" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 66 "protocol hooks + guardian transcript" "codex_scan_registry_state_utils" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 67 "app-server protocol experimental derive" "codex_scan_registry_state_utils" Version_drift 0 "E4 schema surface: oracle TS 748/JSON 318 vs source 851/335; occx lib names 849/849,335/335";
    v 68 "generated python SDK model_dump" "codex_scan_registry_state_utils" Blocked_live 0 "delta=pydantic version on oracle machine; needs host/live oracle not available in isolation";
    v 69 "zstd dictionary finalize + shrink" "codex_scan_registry_state_utils" True_diff 10 "explicit modelled/injected delta: trainer byte-identity not claimed";
    v 70 "idna domain_to_ascii checked (bidi+contextj)" "codex_scan_registry_state_utils" True_diff 10 "explicit modelled/injected delta: mapping/NFC/joining 15.1.0, bidi/Mc 15.0.0-derived";
    v 71 "serde strict derive edges" "codex_scan_registry_state_utils" True_diff 5 "fix round13: parse error columns exact (oracle vectors); derive duplicate/missing/unknown-field errors still bare wording without serde line/column suffix in typed decoders";
    v 72 "turn metadata extract dispatch + FORMAT tag" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 0/1 fn 1/1; batch probe no contrary evidence";
    v 73 "turn metadata activity extractor" "codex_scan_registry_turn_metadata" Consistent 0 "fix round1: Pattern_White_Space trim/trim_start/trim_end exact";
    v 74 "turn metadata agents extractor + assignment preview" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 0/0; batch probe no contrary evidence";
    v 75 "turn metadata attachments/steer extractor" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 1/2 fn 0/0; batch probe no contrary evidence";
    v 76 "turn metadata file edits patch budget + finish" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 6/6 fn 2/2; batch probe no contrary evidence";
    v 77 "turn metadata generated image extractor" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 3/4 fn 0/0; batch probe no contrary evidence";
    v 78 "turn metadata web search extractor" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 4/4 fn 0/0; batch probe no contrary evidence";
    v 79 "turn metadata MCP collect + receipt unwrap" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 59/60 fn 0/0; batch probe no contrary evidence";
    v 80 "turn metadata MCP display/requires-full-item" "codex_scan_registry_turn_metadata" Consistent 0 "fix round9 flip: WHATWG web_url gate exact (trim/tab-removal, last-@ userinfo, port/IPv4/IPv6/IDNA host, dot-segment + percent-encode normalization), selfcheck vectors";
    v 81 "turn metadata MCP resources declared + legacy" "codex_scan_registry_turn_metadata" Consistent 0 "fix round9 flip: resource url normalization via exact web_url (Url Display form), selfcheck vectors";
    v 82 "turn metadata provider credits" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 59/60 fn 0/0; batch probe no contrary evidence";
    v 83 "turn metadata native dynamic cards" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 29/29 fn 0/0; batch probe no contrary evidence";
    v 84 "turn metadata pages cards" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 34/34 fn 0/0; batch probe no contrary evidence";
    v 85 "turn metadata drive card" "codex_scan_registry_turn_metadata" Consistent 0 "fix round9 flip: drive card urls via exact web_url gate/normalization";
    v 86 "turn metadata site + site schedule cards" "codex_scan_registry_turn_metadata" Consistent 0 "fix round11 flip: rfc3339_valid chrono exact (offset seconds +-HH:MM:SS, FixedOffset <24h, any fraction digits, leap date), caller T/z/60 pre-checks unchanged, selfcheck vectors";
    v 87 "turn metadata browser/computer-use card" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 85/85 fn 0/0; batch probe no contrary evidence";
    v 88 "turn metadata record/card wire shapes" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 11/18 fn 0/0; batch probe no contrary evidence";
    v 89 "turn metadata list params/entry/page shapes" "codex_scan_registry_turn_metadata" True_diff 10 "explicit modelled/injected delta: paging body is app-server track's";
    v 90 "extractor golden suites (mcp/activity/agents/attachments/images/extraction)" "codex_scan_registry_turn_metadata" True_diff 10 "explicit modelled/injected delta: execution deferred by hard rule";
    v 91 "thread_data SessionSource/ThreadSource/history-mode conversions" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 19/27 fn 1/1; batch probe no contrary evidence";
    v 92 "thread_data Thread compat decoder" "codex_scan_registry_turn_metadata" Consistent 0 "fix round13 flip: thread_of_json_compat decodes turns (turn_of_json/turn_error_of_json, itemsView default Full) and requires required-but-nullable fields + turns, only environments/section/sectionEnteredAt/projectId/historyMode default; selfcheck vectors";
    v 93 "thread_data Turn/TurnError + misalignment redaction" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 19/27 fn 1/1; batch probe no contrary evidence";
    v 94 "realtime history params/response contract" "codex_scan_registry_turn_metadata" True_diff 10 "known delta: projection read path is app-server/state tracks'";
    v 95 "mappers v1 exec-one-off to v2 command/exec" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 96 "serde helpers empty-path/double-option/nullable schema" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 4/4; batch probe no contrary evidence";
    v 97 "rollout image reference token gate" "codex_scan_registry_turn_metadata" Consistent 0 "E5 module+upstream resolve; strings 7/9 fn 4/6; batch probe no contrary evidence";
    v 98 "auth mode wire + backend predicates" "codex_scan_registry_auth_rollout" Consistent 0 "pass4 probe: login status Not logged in/exit 1 exact vs oracle; root calls login_status_entry";
    v 99 "auth plan from_raw_value aliases + case folding" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence";
    v 100 "auth plan serde untagged case sensitivity" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence";
    v 101 "known plan display names" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence";
    v 102 "account plan family predicates" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 12/31 fn 0/6; batch probe no contrary evidence";
    v 103 "account plan serde other + no aliases" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 12/31 fn 0/6; batch probe no contrary evidence";
    v 104 "auth-to-account plan conversion" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 12/31 fn 0/6; batch probe no contrary evidence";
    v 105 "refresh token failed error display" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 47/54 fn 6/7; batch probe no contrary evidence";
    v 106 "legacy user message flatten + rebased elements" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 21/133 fn 23/30; batch probe no contrary evidence";
    v 107 "legacy agent message parts vs moderation" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence";
    v 108 "legacy reasoning summary/raw gating" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence";
    v 109 "legacy command begin/end + in-progress decline" "codex_scan_registry_auth_rollout" Consistent 0 "fix round1: duration default {secs:0,nanos:0} std Duration serde, null/absent zero";
    v 110 "legacy dynamic tool request/response" "codex_scan_registry_auth_rollout" Consistent 0 "fix round1: duration default {secs:0,nanos:0} std Duration serde, null/absent zero";
    v 111 "legacy collab begin/end matrix" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence";
    v 112 "legacy file change + mcp begin/end declines" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence";
    v 113 "legacy turn item + lifecycle dispatch" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence";
    v 114 "legacy web search/image view/image generation/review" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/7; batch probe no contrary evidence";
    v 115 "rollout policy response item gates" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence";
    v 116 "rollout policy event durable/legacy/transient sets" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence";
    v 117 "rollout policy item-completed legacy keep set" "codex_scan_registry_auth_rollout" Consistent 0 "fix round9 flip: legacy keep set Extension kind corrected sleep -> clock.sleep (ext/items envelope), selfcheck vector";
    v 118 "rollout policy paginated command output truncation" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence";
    v 119 "rollout policy mcp arguments projection" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence";
    v 120 "rollout policy mcp result/error truncation" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence";
    v 121 "rollout policy envelope filter" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 5/6 fn 5/5; batch probe no contrary evidence";
    v 122 "history heartbeat origin classification" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 9/10 fn 3/4; batch probe no contrary evidence";
    v 123 "history heartbeat envelope parse bounds" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 9/10 fn 3/4; batch probe no contrary evidence";
    v 124 "history compaction checkpoint latest/usable/compatible" "codex_scan_registry_auth_rollout" Consistent 0 "E5 module+upstream resolve; strings 0/1 fn 4/4; batch probe no contrary evidence";
    v 125 "round20 golden suites registration" "codex_scan_registry_auth_rollout" True_diff 10 "module field fixed to real modules fix round2; golden execution still deferred";
    v 126 "command presentation redaction + shlex join" "codex_scan_registry_item_projection" Consistent 0 "fix round9 flip: shlex crate quoting exact (double-quote fallback for single-quote tokens, upstream resume_command vector), redaction counted #56";
    v 127 "command actions path-uri projection" "codex_scan_registry_item_projection" Consistent 0 "fix round9 flip: command actions Read via transcribed PathUri::join, dropped on join failure, LegacyAppPathString rendering";
    v 128 "file change builders + patch conversion sort" "codex_scan_registry_item_projection" Consistent 0 "fix round9 flip: convert_patch_changes qualify via RegisteredPath::resolve_uri (env://, directory-spelling/owner/link-target rejection), Path component sort";
    v 129 "command execution begin/end builders" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 2/4 fn 15/15; batch probe no contrary evidence";
    v 130 "guardian item synthesis declines" "codex_scan_registry_item_projection" True_diff 10 "explicit modelled/injected delta: execve parse_command classifier modelled";
    v 131 "guardian review notification started/completed" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 2/4 fn 15/15; batch probe no contrary evidence";
    v 132 "file update change display paths/label/diff body" "codex_scan_registry_item_projection" Consistent 0 "fix round9 flip: display_paths env:// owner inheritance, local exact-name shortening, strip_prefix component semantics, Rust debug quoting";
    v 133 "event mapping dynamic + collab arms" "codex_scan_registry_item_projection" True_diff 10 "pass12: model/list 12 picker / 15 includeHidden (catalog drift vs oracle 8/11), single default; dynamic/collab live notification supply fix round7, online refresh remains";
    v 134 "event mapping delta arms" "codex_scan_registry_item_projection" Consistent 0 "pass3 probe: remoteControl/status/changed emitted after initialize (fix1 root adapter); delta mapping surface present";
    v 135 "event mapping item started/completed" "codex_scan_registry_item_projection" True_diff 15 "fix round7: live_notification_entry + observe supply, selfcheck delta accumulation; item notifications root-unwired in binary (pass12)";
    v 136 "event mapping exec/patch/mcp/terminal arms" "codex_scan_registry_item_projection" Consistent 0 "fix round3: String::from_utf8_lossy exact maximal-subpart in event mapping/path_uri; exec_output chardet split to #337";
    v 137 "event mapping unsupported event unreachable" "codex_scan_registry_item_projection" True_diff 12 "fix round7/8: live_notification_entry surfaces unsupported event as Error (upstream unreachable arm); exception-vs-panic internal only, live notifications root-unwired";
    v 138 "thread item payload from turn item" "codex_scan_registry_item_projection" True_diff 10 "pass12: preview projected (say hello) + thread_history items userMessage/agentMessage; thread/list data [] vs oracle 1, appserver consumption pending";
    v 139 "rollout list cursor parse/serialize" "codex_scan_registry_item_projection" Consistent 0 "fix round1: cursor keeps stored offset, renders Z or +-HH:MM; civil date validation";
    v 140 "rollout list anchor skip semantics" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence";
    v 141 "rollout list filesystem cursor sort keys" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence";
    v 142 "rollout list cwd/provider/source filters" "codex_scan_registry_item_projection" True_diff 8 "fix round9: paths_match_after_normalization canonicalize + Path-equality fallback exact; filter composition/consumption appserver";
    v 143 "rollout list head summary scan" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence";
    v 144 "rollout list build item gate + head projection" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence";
    v 145 "rollout list session meta head errors" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence";
    v 146 "rollout list traverse pagination + scan cap" "codex_scan_registry_item_projection" True_diff 8 "fix round7: thread_list_filesystem_entry executes traverse pagination + scan cap on real sessions tree, selfcheck finds synth rollout; appserver consumption pending (pass12 thread/list [])";
    v 147 "rollout list find path decision flow" "codex_scan_registry_item_projection" True_diff 10 "fix round7: find_thread_path_filesystem_entry executes filename decision scan active+archived, selfcheck; db/search composition root pending";
    v 148 "rollout list filename selection + date parts" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 10/31 fn 18/22; batch probe no contrary evidence";
    v 149 "live projection observe delta accumulation" "codex_scan_registry_item_projection" True_diff 15 "fix round7: live observe supply + delta accumulation selfcheck; live notifications root-unwired in binary (pass12)";
    v 150 "live projection retention + eviction" "codex_scan_registry_item_projection" True_diff 15 "fix round7: live retention supply (keep-latest-text) + eviction selfcheck; root unwired (pass12)";
    v 151 "live projection command output cap" "codex_scan_registry_item_projection" True_diff 15 "fix round7: live command output cap supply + 25k delta cap selfcheck; root unwired (pass12)";
    v 152 "turn items view summary projection" "codex_scan_registry_item_projection" Consistent 0 "fix round3 audit: is_prompt set exact vs items.rs (delegation/automation true, toolResult false) in items+live_projection";
    v 153 "thread history projection per line" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 0/1 fn 1/1; batch probe no contrary evidence";
    v 154 "mappers exec one-off params" "codex_scan_registry_item_projection" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 155 "error constructors + debug/downcast/kind" "codex_scan_registry_item_projection" True_diff 6 "fix round16: CodexErr Debug legacy shape exact (PascalCase unit/string-tuple, Stream Duration 2s) per upstream error unit test; fix round10: derived Debug exact for unit/string-tuple/message-struct/simple nested records (selfcheck vectors); foreign-error payloads (io/serde_json/JoinError, SandboxErr, usage-limit snapshots) modelled kind-name";
    v 156 "retained saved retention + source identity" "codex_scan_registry_item_projection" Consistent 0 "fix round10 audit flip: MessageRetention::saved newest-first/None-stop/compacted fallback + RetainedContext::source ptr-identity (OCaml ==) + verified-answer none exact vs retained_context.rs/retained_source.rs, selfcheck vectors";
    v 157 "image dimensions + externalize/hydrate plans" "codex_scan_registry_item_projection" True_diff 8 "fix round8: header dimensions executable (PNG/JPEG/GIF/WebP/BMP + EXIF orientation swap) in codex_image_prompt_loader; externalize/hydrate store IO injected";
    v 158 "permissions materialize path-uris guard" "codex_scan_registry_item_projection" True_diff 8 "fix round10: try-materialize exact (codex-project-roots:// glob arm #354, home-relative deny clear-all, scoped-path rejection, glob-directory validation, deny-root fallback) in codex_permissions_materialization + census JSON via typed policy (clear-all shape fixed); PathUri native-string/windows config validation residual";
    v 159 "filename-norm standing scan" "codex_scan_registry_prompts_state" Consistent 0 "E4 filename scan clean (extractors=semantic, substring false hit)";
    v 160 "sqlite config constructors + runtime db paths" "codex_scan_registry_prompts_state" Consistent 0 "pass4 probe: sqlite config/paths driven by binary, 6 dbs at canonical filenames";
    v 161 "sqlite validate_log_dir conflicts" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 33/39 fn 23/28; batch probe no contrary evidence";
    v 162 "sqlite pool open plans" "codex_scan_registry_prompts_state" Consistent 0 "pass4 probe: init_all pool/open driven at exec/app-server startup";
    v 163 "db telemetry record bodies" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 32/35 fn 9/9; batch probe no contrary evidence";
    v 164 "db telemetry error classification" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 32/35 fn 9/9; batch probe no contrary evidence";
    v 165 "process db telemetry install-once" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 32/35 fn 9/9; batch probe no contrary evidence";
    v 166 "rollout images standalone entry plans" "codex_scan_registry_prompts_state" Consistent 0 "fix round2 audit: rollout_images store/owner/hydrate SQL executable in state_db; binary wiring counted in #10";
    v 167 "protected link paths symlink chains" "codex_scan_registry_prompts_state" Consistent 0 "fix round14 flip: protected_link_paths rewritten as upstream links state machine (remaining-after-symlink walk, absolute target replace, cycle traversed entries, requires-directory tail) + host entry via host_fs_probe, real-symlink selfcheck vectors";
    v 168 "metadata link paths + resolve denied path" "codex_scan_registry_prompts_state" Consistent 0 "fix round14 flip: metadata_link_paths/resolve_denied_path host entries execute on real fs (missing suffix kept, absolute link target, cyclic error wording), selfcheck vectors";
    v 169 "seatbelt allows_grant + denial spellings" "codex_scan_registry_prompts_state" Blocked_live 0 "delta=macOS-only upstream, modelled; needs host/live oracle not available in isolation";
    v 170 "ambient metadata protection fallback" "codex_scan_registry_prompts_state" Consistent 0 "fix round14 flip: protect_metadata_symlink_targets exclusion fold implemented (was injected callback; writable_root protected_entries restored) + protect_ambient cannot_mount take_while root, host entries, selfcheck fold/fallback vectors";
    v 171 "executor context path validation" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 2/7 fn 8/8; batch probe no contrary evidence";
    v 172 "unreadable roots with context" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 2/7 fn 8/8; batch probe no contrary evidence";
    v 173 "approved command entries" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 2/7 fn 8/8; batch probe no contrary evidence";
    v 174 "path access matcher precedence" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 1/1 fn 7/7; batch probe no contrary evidence";
    v 175 "metadata write denial + allows reopening" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 1/1 fn 7/7; batch probe no contrary evidence";
    v 176 "prompts templates verbatim" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 177 "resolved model messages accessors" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 0/4 fn 36/36; batch probe no contrary evidence";
    v 178 "description prefix budget validation" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 0/4 fn 36/36; batch probe no contrary evidence";
    v 179 "guardian policy/classifier composition" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 6/12 fn 2/2; batch probe no contrary evidence";
    v 180 "guardian rejection rendering" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 6/12 fn 2/2; batch probe no contrary evidence";
    v 181 "realtime backend prompt preparation" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 2/10 fn 1/1; batch probe no contrary evidence";
    v 182 "review request resolution" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 10/20 fn 3/3; batch probe no contrary evidence";
    v 183 "without update-plan instructions" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 10/11 fn 1/1; batch probe no contrary evidence";
    v 184 "executed tool call metadata bytes" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 18/22 fn 32/36; batch probe no contrary evidence";
    v 185 "bound executed tool calls shedding" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 18/22 fn 32/36; batch probe no contrary evidence";
    v 186 "tool result sources/body bounds" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 18/22 fn 32/36; batch probe no contrary evidence";
    v 187 "mcp content block projection" "codex_scan_registry_prompts_state" Consistent 0 "E5 module+upstream resolve; strings 12/13 fn 2/2; batch probe no contrary evidence";
    v 188 "filename-norm standing scan" "codex_scan_registry_message_families" Consistent 0 "E4 filename scan clean (extractors=semantic, substring false hit)";
    v 189 "apps usage instructions bound" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 190 "collaboration mode resolution + templates" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 1/1; batch probe no contrary evidence";
    v 191 "auto-review family resolution" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/12 fn 2/2; batch probe no contrary evidence";
    v 192 "guardian classifier family selection" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/12 fn 2/2; batch probe no contrary evidence";
    v 193 "incremental tool messages bounds" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 7/8 fn 1/1; batch probe no contrary evidence";
    v 194 "plugin generic wording validation" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 16/19 fn 3/3; batch probe no contrary evidence";
    v 195 "plugin selected templates validation" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 16/19 fn 3/3; batch probe no contrary evidence";
    v 196 "plugin recommendations intro" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 16/19 fn 3/3; batch probe no contrary evidence";
    v 197 "multi-agent role/mode resolution" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/2; batch probe no contrary evidence";
    v 198 "multi-agent for-roles V3 gating" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 2/2; batch probe no contrary evidence";
    v 199 "approval family resolution" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 3/10 fn 1/1; batch probe no contrary evidence";
    v 200 "permission family resolution" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 3/10 fn 1/1; batch probe no contrary evidence";
    v 201 "tool family selectors" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 0/4 fn 36/36; batch probe no contrary evidence";
    v 202 "multi-agent tool by-name selection" "codex_scan_registry_message_families" Version_drift 0 "E1/E4 model catalog: source 15 slugs vs oracle 11; occx lib has new slugs, debug models unwired";
    v 203 "description prefix budget over maps" "codex_scan_registry_message_families" Consistent 0 "fix round3 audit: Families.trim is exact Unicode White_Space = Rust trim set";
    v 204 "permissions path byte budget" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence";
    v 205 "permissions suppressed roots budget refund" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence";
    v 206 "permissions sandbox section rendering" "codex_scan_registry_message_families" Consistent 0 "fix round11 flip: codex_utils_template parse/render exact in permissions composition (escapes, empty/nested/unterminated/unmatched byte offsets, duplicate/missing/extra wording), bundled sandbox templates render through it, catalog literal replace, upstream vectors in selfcheck";
    v 207 "permissions approval section selection" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence";
    v 208 "permissions full-access never special case" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence";
    v 209 "permissions catalog prefixes alongside approval" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence";
    v 210 "granular approval categories" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 15/28 fn 4/4; batch probe no contrary evidence";
    v 211 "approved prefixes formatting limits" "codex_scan_registry_message_families" Consistent 0 "fix round1 audit: sort/limits exact, JSON quoting = serde_json escape table";
    v 212 "bounded heading validation" "codex_scan_registry_message_families" Consistent 0 "fix round3 audit: contains_control is exact general-category Cc ranges";
    v 213 "writable roots sentence rendering" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 1/4 fn 0/0; batch probe no contrary evidence";
    v 214 "denied reads presentation bounds" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 1/6 fn 0/0; batch probe no contrary evidence";
    v 215 "multi-agent composed role body + markers" "codex_scan_registry_message_families" Consistent 0 "E5 module+upstream resolve; strings 7/11 fn 4/6; batch probe no contrary evidence";
    v 216 "filename-norm standing scan" "codex_scan_registry_policy_records" Consistent 0 "E4 filename scan clean (extractors=semantic, substring false hit)";
    v 217 "sandbox permissions predicates" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 218 "entry legacy writable path" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 219 "grants root write entry form" "codex_scan_registry_policy_records" True_diff 8 "fix round10: file_system_paths_share_target exact (glob equality, inherited-metadata never shares, slash-tmp fold, convention gate) + grants_root_write host arm; PathUri equality canonicalization residual";
    v 220 "denied restrictions convention" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 221 "full disk write narrowing" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 222 "workspace write template" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 223 "workspace write metadata carveouts" "codex_scan_registry_policy_records" True_diff 8 "fix round15: gitdir pointer Path::join exact in all three forms (absolute replaces, ~ literal, #363), writable-root subpaths existence-based; fs probe injected residual";
    v 224 "preserve deny restrictions" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 225 "read deny matcher constructors" "codex_scan_registry_policy_records" Consistent 0 "fix round14 flip: try_new_read_deny_matcher_with_context composition (has_context gate + validate_context_paths + strict ReturnError prepare), relative deny globs resolve against cwd/home, validator strict error propagates; sandbox consumption counted #35/#298, selfcheck vectors";
    v 226 "local read write matchers" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 227 "additional roots widening" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 228 "legacy policy projection" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 229 "semantic equivalence signature" "codex_scan_registry_policy_records" True_diff 10 "fix round15: resolve_for_enforcement writable roots existence subpaths + matcher protected names + explicit carveouts; residual ambient/symlink-target protection in resolve";
    v 230 "direct runtime enforcement need" "codex_scan_registry_policy_records" True_diff 10 "fix round15: protected names matcher-based and legacy subpaths existence-based feed needs_direct exactly; residual ambient/symlink-target protection + fs probe";
    v 231 "profile intersect read only" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 232 "profile legacy label template" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 233 "compatibility sandbox policy" "codex_scan_registry_policy_records" True_diff 8 "fix round15: preserve-temp HashSet dedup, cwd_abs normalized filter, TMPDIR normalized + slash-tmp existence; materialize glob/clear-all residual";
    v 234 "profile snapshot binding" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 0/1 fn 5/8; batch probe no contrary evidence";
    v 235 "response item audio projection" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 236 "response item encrypted clearing" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 237 "response item identity" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 238 "passthrough clearing collapse" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 239 "create time stamping" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 240 "media label tags" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 241 "local image content items" "codex_scan_registry_policy_records" True_diff 18 "fix round8: executable loader core (guess_format, header dimensions, structural validation, preserve-source byte-identical data URL, data-url caps, upstream error shapes) + entry supply; pixel decode/Triangle resize/re-encode modelled residual";
    v 242 "call tool result payload" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 140/273 fn 75/85; batch probe no contrary evidence";
    v 243 "project cursor and list query" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: projects.rs 9/9 pub fns have exact SQL plans in record_stores (E5 string match missed line-continuation formatting); binary wiring counted in #8";
    v 244 "project mutation decisions" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: create/update/move/delete project plans present exact; binary wiring counted in #8";
    v 245 "queue reorder and caps" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: queued_items.rs 7/7 pub fns have plans incl reorder decision; binary wiring counted in #47";
    v 246 "attachment validation cursors" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: thread_attachments.rs 5/5 pub fns have plans + validation/cursors; binary wiring counted in #47";
    v 247 "section ordering arithmetic" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: sections + section_order 7/7 pub fns have plans + position arithmetic; binary wiring counted in #47";
    v 248 "read state publish cas" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: read-state publish/CAS plans present; pass3 probe thread/list readStates={} emitted; binary state creation counted in #10";
    v 249 "remote enrollment upsert" "codex_scan_registry_policy_records" Consistent 0 "fix round2 audit: remote_control.rs 4/4 pub fns have enrollment plans; binary wiring counted in #47";
    v 250 "rollout migration frontier" "codex_scan_registry_policy_records" Consistent 0 "fix round1 audit: frontier/skipped SQL + plans present exact (plan-suffix names)";
    v 251 "external import history records" "codex_scan_registry_policy_records" Consistent 0 "E5 module+upstream resolve; strings 5/7 fn 1/3; batch probe no contrary evidence";
    v 252 "guardian feedback retention" "codex_scan_registry_policy_records" Consistent 0 "fix round1 audit: guardian feedback retention SQL present exact";
    v 253 "filename-norm standing scan" "codex_scan_registry_thread_workers" Consistent 0 "E4 filename scan clean (extractors=semantic, substring false hit)";
    v 254 "build turns from rollout items" "codex_scan_registry_thread_workers" Consistent 0 "fix round4: build_turns_from_rollout_items_default/builder_new_default mint Uuid::now_v7 via Codex_ids, injected forms kept for tests";
    v 255 "builder snapshots positions" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 256 "change set accumulator" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 257 "collect changes item times" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 258 "user message turn routing" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 259 "agent message moderation id" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 260 "reasoning append merging" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 261 "materialized lifecycle gating" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 262 "legacy item times idless" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 263 "web search begin end" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 264 "exec command turn routing" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 265 "guardian assessment status" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 266 "patch and approval routing" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 267 "dynamic tool call lifecycle" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 268 "mcp tool call lifecycle" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 269 "image generation lifecycle" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 270 "collab spawn interaction" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 271 "collab wait terminal guard" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 272 "collab close resume activity" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 273 "review mode upsert" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 274 "error turn status gate" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 275 "turn aborted complete matching" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 276 "thread rollback renumber" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 277 "hook prompt response item" "codex_scan_registry_thread_workers" Consistent 0 "fix round4: default builder mints hook-prompt item ids as Uuid::now_v7 like upstream";
    v 278 "turn item index threshold" "codex_scan_registry_thread_workers" Consistent 0 "E5 module+upstream resolve; strings 5/30 fn 16/16; batch probe no contrary evidence";
    v 279 "goal replace insert budget" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: goal SQL present exact incl RETURNING delete";
    v 280 "goal update arms" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: goal update arms SQL present exact";
    v 281 "goal accounting modes" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: goal accounting SQL present exact";
    v 282 "goal deferral snapshot" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: goal deferral SQL present exact";
    v 283 "log insert prune partitions" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: log insert/prune SQL exact; legacy feedback wrapper added";
    v 284 "log query filters" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: log query filter SQL exact";
    v 285 "feedback logs assembly" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: feedback CTE exact + legacy wrapper decision added";
    v 286 "thread paginated promotion" "codex_scan_registry_thread_workers" Consistent 0 "fix round1: push_list_threads_query/filters/order + paginated promotion exact";
    v 287 "spawn edge graph queries" "codex_scan_registry_thread_workers" Consistent 0 "fix round1: spawn children/descendants with-status + relation listing exact";
    v 288 "thread upsert conflict arms" "codex_scan_registry_thread_workers" Consistent 0 "fix round1 audit: upsert conflict arms exact + observed-metadata wrapper";
    v 289 "thread timestamp allocation" "codex_scan_registry_thread_workers" Consistent 0 "fix round1: allocate recency/updated aliases, saturating arithmetic";
    v 290 "thread delete strict order" "codex_scan_registry_thread_workers" Consistent 0 "fix round1: delete strict order exact, queue/goal/model-session statements wired";
    v 291 "memory startup claim scan" "codex_scan_registry_thread_workers" Consistent 0 "fix round2 audit: claim_stage1_jobs_for_startup + try_claim present executable in state_db (E5 missed Printf-built SQL); binary wiring counted in #46";
    v 292 "filename-norm standing scan" "codex_scan_registry_census_precision" Consistent 0 "E4 filename scan clean (extractors=semantic, substring false hit)";
    v 293 "owning crate census counts" "codex_scan_registry_census_precision" Consistent 0 "fix round2: registry count corrected (334 pass2, 336 pass3 with 2 new findings); census claim aligned";
    v 294 "residual verdict classification" "codex_scan_registry_census_precision" Consistent 0 "fix round2: residual classification completed pass1, accepted pass2/pass3; no not-run verdicts remain";
    v 295 "io error kind naming" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 296 "metadata facts symlink dir file" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 297 "try exists eloop drop" "codex_scan_registry_census_precision" Consistent 0 "pass5 audit: path_try_exists executes real metadata, NotFound->false, ELOOP preserved as FilesystemLoop for the Linux looping-grant drop";
    v 298 "prepare mounts exists filter" "codex_scan_registry_census_precision" True_diff 35 "host FS facts + prepared_entry_kept_entry composed fix round6; sandbox/root not yet calling (pass12)";
    v 299 "read to string utf8 gate" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 300 "absolutize normalize path" "codex_scan_registry_census_precision" Blocked_live 0 "delta=windows arm data; needs host/live oracle not available in isolation";
    v 301 "maybe expand home directory" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 302 "from absolute path checked" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 303 "canonicalize preserving symlinks" "codex_scan_registry_census_precision" Consistent 0 "pass5 audit: realpath + nested-symlink logical preservation + failure yields logical absolute path, matching upstream";
    v 304 "canonicalize existing preserving" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 0/0 fn 0/0; batch probe no contrary evidence";
    v 305 "normalize system aliases" "codex_scan_registry_census_precision" Blocked_live 0 "delta=macos alias shape; needs host/live oracle not available in isolation";
    v 306 "normalize effective absolute path" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 20/44 fn 70/74; batch probe no contrary evidence";
    v 307 "tmpdir slash tmp special facts" "codex_scan_registry_census_precision" True_diff 35 "tmpdir/slash-tmp facts executable + entry supply fix round6; sandbox/root not yet calling (pass12)";
    v 308 "gitdir pointer host facts" "codex_scan_registry_census_precision" True_diff 25 "fix round10: gitdir pointer absolutize exact in both probe and host forms; sandbox/root not yet calling";
    v 309 "default read only subpaths host" "codex_scan_registry_census_precision" True_diff 25 "fix round10: default read-only subpaths carveout order/dedup + gitdir absolutize exact; root/sandbox not yet calling";
    v 310 "ambient nested project facts" "codex_scan_registry_census_precision" True_diff 35 "ambient nested project host facts + entry supply fix round6; root/sandbox not yet calling (pass12)";
    v 311 "host probe wiring" "codex_scan_registry_census_precision" True_diff 30 "host probes + composed fact entries in binary entry fix round6, gitdir fix round10; root/sandbox not yet calling";
    v 312 "missing prefix physical path host" "codex_scan_registry_census_precision" Consistent 0 "E5 module+upstream resolve; strings 2/7 fn 4/4; batch probe no contrary evidence";
    v 313 "service tier request values" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift (source 15 vs oracle 11 slugs)";
    v 314 "preset supports fast mode" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 315 "info supports service tier flex" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 316 "service tier for request" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 317 "filter by auth" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 318 "mark default picker visibility" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 319 "skill catalog layout grouped" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 320 "cost budget effective refresh" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 321 "usable window saturating" "codex_scan_registry_census_precision" Version_drift 0 "catalog drift + older-helper wrap delta";
    v 322 "legacy base promotion" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 323 "preset of model info" "codex_scan_registry_census_precision" Version_drift 0 "catalog content drift";
    v 324 "image decoding verdict" "codex_scan_registry_census_precision" Blocked_live 0 "delta=host codec; needs host/live oracle not available in isolation";
    v 325 "idna ryu zstd ts number verdicts" "codex_scan_registry_census_precision" Blocked_live 0 "delta=version/byte deltas; needs host/live oracle not available in isolation";
    v 326 "session model id aliases (model_ids.rs)" "fix_round_1_new_findings" Consistent 0 "new finding fix round1: lookup/get-or-assign/snapshot/initialize/delete + memory store added";
    v 327 "state audit rows (audit.rs)" "fix_round_1_new_findings" Consistent 0 "new finding fix round1: audit/rollout-path read-only plans added";
    v 328 "String.trim ASCII at other Rust trim sites" "fix_round_1_new_findings" Consistent 0 "fix round2: Codex_json.rust_trim Pattern_White_Space, replaced String.trim in event_payloads/items/live_projection/models (13 sites); selfcheck NBSP check";
    v 329 "rfc3339 invalid civil dates accepted" "fix_round_1_new_findings" Consistent 0 "new finding fix round1: month/day/leap/hour/min/sec/offset validation added";
    v 330 "allocate_thread_timestamp overflow wrap" "fix_round_1_new_findings" Consistent 0 "new finding fix round1: saturating_add semantics restored";
    v 331 "plan renderer numbered placeholders" "fix_round_1_new_findings" Consistent 0 "fix round2: render_statement SQLite ?NNN semantics (repeatable, bare ? next-index); selfcheck ?1 reuse check; workers ?1 plan now renders";
    v 332 "memories_for_version selection" "fix_round_1_new_findings" Consistent 0 "new finding fix round1: v1/v2 decision + cover-existing-v2 rule added";
    v 333 "legacy feedback logs wrapper" "fix_round_1_new_findings" Consistent 0 "new finding fix round1: no-path/empty/missing-file empty-bytes decision added";
    v 334 "binary protocol entry root wiring" "fix_round_2_new_findings" True_diff 2 "fix round14: exec turn supply collapses session/prepare/record to three root calls with wiring contract in module header (base_instructions explicit, permission profile or legacy policy required for settings, history.jsonl append root-owned #345); root/appserver/provider consumption pending";
    v 335 "generate export tree data embedding" "fix_round_2_new_findings" True_diff 5 "pass13 generate-ts 810 vs oracle 748 (source-newer types in archive, stable tree 851); dispatch/default entries + validated-path/prettier-invoke exact fix round12, consumption appserver/root";
    v 336 "state projection threads row after exec" "fix_round_3_new_findings" Consistent 0 "new finding pass4: threads empty/thread-list data [] after exec; fix round3 recorder reconciles rollout into state db on create/turn/close (selfcheck), root already calls recorder, binary rebuild pending";
    v 337 "bytes_to_string_smart encoding detection" "fix_round_3_new_findings" True_diff 10 "fix round4: WHATWG single-byte indexes + windows-1252 punctuation coercion + error-to-lossy fallback verbatim, multibyte via iconv child, detector modelled (BOM/validity/script scoring); upstream exec_output tests + GBK/Shift_JIS selfcheck pass; chardetng trained-table byte identity not claimed";
    v 338 "thread_history projection turns/items" "fix_round_3_new_findings" Consistent 0 "pass8 probe: thread_history 1 turn / 2 items (userMessage, agentMessage) = oracle; item_completed synthesis verified in binary";
    v 339 "String.trim residual user-text sites" "fix_round_3_new_findings" Consistent 0 "new finding fix round3: rust_trim Pattern_White_Space at state_db extract/preview, persistence link_id, thread-list objective, protocol_types source/country, error wording sites; remaining String.trim ASCII/internal contexts audited";
    v 340 "model preset access programs + multi-agent fields" "fix_round_4_new_findings" Consistent 0 "new finding fix round4: ModelPreset lacked available_access_programs/multi_agent_version, so model/list could not carry them; fields + codecs + From<ModelInfo> restored, wire shapes in model catalog entry";
    v 341 "generate stable/experimental tree split" "fix_round_4_new_findings" True_diff 5 "pass12 default generate-ts 810 vs stable 851 (experimental 1059 vs 1041); split supplied by archive/default entries, consumption appserver/root";
    v 342 "projection TurnItem tag strictness" "fix_round_4_new_findings" Consistent 0 "fix round5: PascalCase TurnItem tags everywhere (event mapping/state fold/thread-list/builder/lifecycle), unknown tag raises Unsupported_item_event, projection returns empty change set; selfcheck vectors pass";
    v 343 "request client_metadata shape" "fix_round_5_new_findings" Version_drift 0 "pass8 mock exec: client_metadata = oracle key set + originator; source responses_metadata.rs client_metadata includes originator, oracle 0.164 predates it (CONTRACT s7 drift)";
    v 344 "goals tool namespace shape" "fix_round_5_new_findings" Version_drift 0 "new finding pass6: occx goals namespace tool (create/get/update inside) follows source registry; oracle 0.164 flattens get_goal/create_goal/update_goal as top-level functions";
    v 345 "exec thread row + history.jsonl" "fix_round_5_new_findings" True_diff 10 "pass12: threads row title/preview + thread_source user; approval_mode on-request/model null vs oracle never/gpt-mock, exec writes history.jsonl oracle does not; root turn inputs";
    v 346 "generate-ts experimental flag" "fix_round_5_new_findings" True_diff 5 "pass12 generate-ts --experimental 1059 vs default 810 (flag switches, counts vs exp 1041/stable 851 still off); experimental tree supplied, consumption appserver";
    v 347 "thread readStates wire shape" "fix_round_6_new_findings" Consistent 0 "new finding pass7: entry emitted firstUnreadTurn string vs source/oracle firstUnread {type:threadStart}|{type:turn,turnId}|null + revision; fixed fix round6, selfcheck shape vector, binary rebuild pending";
    v 348 "generate-internal-json-schema execution" "fix_round_7_new_findings" True_diff 5 "pass12: app-server generate-internal-json-schema exits 1 not-yet-implemented; protocol internal tree (1 doc) + generate_dispatch_entry supply fix round11, appserver consumption pending";
    v 349 "session_meta thread_source + context_window" "fix_round_7_new_findings" Consistent 0 "pass9 probe: occx session_meta thread_source user + context_window {window_id uuidv7} = oracle shape, threads.thread_source user; recorder defaults fix round8";
    v 350 "session_meta base_instructions text" "fix_round_8_new_findings" True_diff 6 "pass12: oracle session_meta base_instructions {text} vs occx null; fix round14 exec_session_entry explicit base_instructions_text field (selfcheck meta shape), root/provider text pending";
    v 351 "task_started turn_attribution + model_context_window" "fix_round_9_new_findings" True_diff 6 "pass12: oracle task_started turn_attribution {turn_trigger exec, root_turn_id} + model_context_window 258400 vs occx trigger null/context null; fix round14 prepare fills attribution trigger + window cross-fill (selfcheck), trigger/context values root/provider-owned";
    v 352 "token_usage_record model key" "fix_round_9_new_findings" Version_drift 0 "new finding pass9: occx token_usage_record model key follows source TokenUsageRecord.model (skip if none), oracle 0.164 predates it";
    v 353 "request_user_input namespace shape" "fix_round_9_new_findings" Version_drift 0 "new finding fix round9: source wraps request_user_input in message_user namespace, oracle 0.164 sends flat function; spec supply follows source";
    v 354 "project-roots glob pattern prefix" "fix_round_10_new_findings" Consistent 0 "new finding fix round10 deep scan: occx prefix was :project_roots/ (auxiliary) and :workspace_roots/ (census) vs source codex-project-roots://, so upstream deny globs never materialized/intersected; fixed verbatim, selfcheck vector; sandbox track carries its own materialize copy with the stale spelling, registered for that line";
    v 355 "token_count rate_limits + context window" "fix_round_12_new_findings" True_diff 3 "pass13 probe + fix round13: token_count_entry one-call supply and record_turn synthesis fill default limit_id-codex snapshot when usage info present without snapshot (parse_default_rate_limit always Some) + window cross-fill; root window value pending";
    v 356 "turn_context summary placeholder" "fix_round_12_new_findings" Consistent 0 "new finding pass13 probe: occx turn_context summary absent vs oracle none; source context_item_with_mode always writes Some(None) legacy placeholder, synthesized in Codex_turn_record_defaults fix round12, selfcheck";
    v 357 "request input id prefixes all variants" "fix_round_12_new_findings" Consistent 0 "new finding fix round12: stamp_request_input_ids_entry covered message only vs models.rs id_prefix for 14 variants (at/amsg/rs/lsh/fc/tsc/fco/ctc/ctco/tso/ws/ig/cmp); extended verbatim, selfcheck fco_ vector";
    v 358 "generate export path + prettier invoke" "fix_round_12_new_findings" Consistent 0 "new finding fix round12: validated_export_path rejected inner ./ and // that Rust Path::components normalizes, prettier spawn failure lacked upstream Failed to invoke Prettier context; both exact, selfcheck";
    v 359 "task_complete time_to_first_token_ms" "fix_round_12_new_findings" True_diff 3 "pass13 probe + fix round13: fill_turn_complete_ttft_entry supply (turn_timing saturating first-token minus start) re-exported from binary entry; root/provider instants pending";
    v 360 "serde_json Value semantics (arbitrary_precision + preserve_order)" "fix_round_13_new_findings" Consistent 0 "new finding fix round13 deep scan: strict Value parser modelled number-out-of-range, -0 normalization and last-position dedup, but codex build enables arbitrary_precision (1e999 valid, -0 preserved, oracle probe) + preserve_order (dedup last-wins first position); strict parser now delegates to Codex_json + dedup, selfcheck vectors";
    v 361 "protected link walk remaining/absolute/cycle + missing_prefix first-error" "fix_round_14_new_findings" Consistent 0 "new finding fix round14 deep scan: protected_link_paths never walked components after a symlink, appended absolute targets under link dir, dropped traversed entries on cycle; missing_prefix skipped non-absent prefix errors; ambient cannot_mount probed above root; all exact vs protected_targets.rs, selfcheck";
    v 362 "deny glob relative resolution + strict invalid glob" "fix_round_14_new_findings" Consistent 0 "new finding fix round14 deep scan: relative deny globs returned unresolved (never matched absolute paths), invalid globs silently fail-closed in strict constructor, validator swallowed prepare errors; cwd/home resolution + ReturnError wording + error propagation exact vs permissions.rs/target.rs, selfcheck";
    v 363 "gitdir pointer join absolute and tilde" "fix_round_15_new_findings" Consistent 0 "new finding fix round15 deep scan: host gitdir join concatenated absolute targets under the checkout, probe form expanded ~ that upstream Path::join leaves literal; all three forms exact, selfcheck via writable-root subpaths";
    v 364 "generate io and prettier spawn wording" "fix_round_15_new_findings" Consistent 0 "new finding fix round15 deep scan: mkdir Unix_error escaped uncaught, create/write contexts conflated, prettier shell route collapsed signals and misclassified EACCES as ENOENT with a broken literal; spawn/status/io wording exact, selfcheck";
    v 365 "request stamp null empty id + world dedup + plan context shape" "fix_round_15_new_findings" Consistent 0 "new finding fix round15 deep scan: stamp passed null/empty ids through, world_state kept duplicate section keys, plan turn_context lacked required permission_profile and always-present fields; assign_missing_item_id/BTreeMap/context_item_with_mode shapes exact, selfcheck";
    v 366 "upstream unit-test surface protocol subset" "fix_round_16_new_findings" Consistent 0 "new finding fix round16 (user redirect): 109 upstream unit cases registered in codex_upstream_unit_test_registry (92 consistent / 9 true / 8 blocked / 0 drift); 5 root clusters pinned then fixed (raw wire id object, reply_id extra leak, policy MCP camelCase, symlinked rollout candidates, CodexErr Debug); remaining true = sibling-candidate collect + 8 intersection host-fact cases";
  ]

let verdict_registry_count = List.length verdict_registry (* 367: 326 scan + fix-round new findings; fix round16 unit-test surface *)
let consistent_count = 267 (* 265 + flip #49 + new #366 fix round16 *)
let version_drift_count = 20 (* 18 + 2 new drift #352/#353 *)
let true_diff_count = 70 (* 71 - flip #49 fix round16; density down assemble/record/generate/error/list clusters *)
let blocked_live_count = 10

let true_diffs_by_density =
  verdict_registry
  |> List.filter (fun e -> e.ve_verdict = True_diff)
  |> List.sort (fun a b -> compare b.ve_density a.ve_density)
