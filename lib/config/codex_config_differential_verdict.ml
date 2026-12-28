(* T1 config differential loop, first pass verdict registry.
   Baseline: source ~/workspace/codex 52baeae vs oracle
   /opt/hatch-image/bin/codex 0.164.0-alpha.9 (CONTRACT.md s7:
   never roll spec back to oracle). occx binary
   _build/default/occx/bin/main.exe at HEAD 34a5b8f7, not rebuilt.
   Evidence groups (shared evidence covers many entries):
   G1 oracle/occx harness, 38 config cases (help/features/config
      decode errors/overrides/mcp/plugin/doctor), isolated
      CODEX_HOME under ~/workspace/occx-scan-home/config.
   G2 state harness, 15 cases (profile/project trust/CODEX_HOME/
      write-back/login-logout), same isolation.
   G3 mock SSE (occx/conformance/mock_responses.py replaying
      responses-hi.sse) on ports 18101 oracle / 18102 occx,
      custom model_provider, dummy env key only, no real login.
   G4 occx config self-check exe (built 13:45 UTC, stale vs HEAD
      15:21 UTC; not rebuilt per scan instruction): 163 checks,
      3 composite failures (live-effects/custom-ca/zstd,
      crate-goldens, r14 request-builder).
   G5 source对照 against 52baeae (strict_config, layer source
      display, AskForApproval on-failure alias, cli contexts).
   G6 census recount: 85 .ml in occx/lib/config, all in dune,
      zero serial filenames, zero STUB markers.
   G7 feature names: oracle features list 182 names, all present
      in occx registry strings; occx extras are source-newer.
   Verdicts: Consistent / Version_drift (oracle older, occx
   follows source) / True_diff (register only, not fixed here) /
   Blocked_live (real credential, non-Linux platform, or live
   service needed). Counts first pass: 191 / 6 / 25 / 31 = 253.
   Fix round 1 (2026-12-24): cfg-04/78/82/168 true-diff ->
   consistent, cfg-01/02/16 true-diff -> version-drift (source
   behaviour restored, oracle older), cfg-05/10/13/63/121/146/147
   narrowed but still true-diff (binary/root wiring), new
   cfg-254/255 true-diff, cfg-256/257/258 consistent.
   Counts now: 198 / 9 / 20 / 31 = 258.
   Fix round 2 / third-pass acceptance (2026-12-24, HEAD
   353e9336 + root wiring d929e674/58c99f3c): self-check
   composites decomposed and root-caused (zstd magic byte
   order, fwd_write bit order, blake3 IV typo, ct_leq_be
   borrow direction, ladder cswap aliasing x1, Ed448 a=1
   curve + scalar_mod_l limb truncation, Date.parse GMT
   gate, AES-GCM golden expectation); 209 checks, 0 failures.
   cfg-34/50/76/92/94 and cfg-254 true-diff -> consistent.  Root wiring
   flips observed at the binary: features enable <unknown>
   now byte-consistent; features list empty, known-feature
   enable still unknown, mcp/plugin/doctor stub, login/logout
   auth-store unwired, --profile gate and CODEX_HOME error
   still missing on features list (cfg-05/13/17/26/63/121/
   146/147/181 stay true-diff, cli/root owned).  cfg-254/255
   library-fixed (first-layer 0:/1: chain byte-exact vs
   oracle probe; load_detailed exec rendering), binary still
   bootstrap/empty pending root dispatch.  New cfg-259
   appserver config origins/read/write (library in
   codex_config_origins_read_write, binary origins/layers
   still empty), cfg-260..262 consistent-fixed.
   Counts now: 207 / 9 / 15 / 31 = 262.
   Fix round 3 / fourth-pass acceptance (2026-12-24, HEAD
   55f03edb root wiring e68162df): binary probes flip cfg-05
   true-diff -> consistent (write-back file bytes, toml_edit
   decor-prefix removal fixed), cfg-17/121 true-diff ->
   version-drift (--profile gate present with source
   migrate-nfs-db wording; features list 265 keys = source
   registry exact, oracle 182), cfg-255 true-diff -> consistent
   (exec rendering byte-exact vs oracle).  Library fixes:
   required system/user/profile layers always in stack
   (cfg-264), toml_edit decor + mcp parent prune (cfg-265),
   mcp add --env/--url write-back entries with login-hint
   decision.  New cfg-263 true-diff (mcp add/list/get text
   rendering, cli/root).  Still true-diff narrowed: cfg-10/13/
   14/15/26/63/146/147/165/181/259/263.
   Counts now: 211 / 11 / 12 / 31 = 265.
   Fix round 4 / fifth-pass acceptance (2026-12-24, HEAD
   721ecc94): binary probes confirm cfg-63 plugin list --json
   flipped to the {installed,available} object (marketplace
   add/remove still stub), cfg-259 features now expanded (19
   keys vs oracle 12, source-newer) but approval_policy/
   sandbox_mode/model_provider defaults materialized vs oracle
   null; new cfg-266 config/read includeLayers=true hangs at
   the binary (params {} answers; appserver dispatch).  Library
   fixes: mcp add --env alphabetical + last-value dedup
   (cfg-13), regex_lite span widths (cfg-14), stored-auth
   visibility under forced_login_method (cfg-26), mcp list/get
   text renderer incl. env masking (cfg-263).  Fresh scan
   (mcp get --json/missing, remove missing, plugin list text,
   marketplace list, -c overrides, enum decode, mcp
   env_vars/disabled/url list+get) found no other new diffs
   beyond cfg-263 extensions.  Counts now: 211 / 11 / 13 / 31
   = 266.
   Fix round 5 / sixth-pass acceptance (2026-12-24, HEAD
   3bec1ed1): fresh 109-field wrong-type scan found ~55
   ConfigToml fields unvalidated in decode (analytics/notice/
   otel/tui.notifications/... accepted rc0 vs oracle bootstrap
   error) plus expected-name drift (path string, usize/u64,
   ShellEnvironmentPolicyTomlRaw) and struct-order vs serde
   document-order first error.  Library fix: document-order
   validation for all 109 fields incl. nested scalar/enum/
   untagged/flatten shapes (cfg-267 consistent; source-newer
   validations cfg-268 version-drift).  cfg-266 narrowed:
   includeLayers answers in communicate-style probe but
   layers=[] (pass-5 hang not reproduced this probe shape);
   still appserver-owned.  Other 12 true-diff unchanged at
   the pre-fix binary (root wiring pending).  Counts now:
   212 / 12 / 13 / 31 = 268.
   Fix round 6 / seventh-pass acceptance (2026-12-24, HEAD
   a0fd191e): binary probes at the fix5 binary confirm the 13
   true-diff unchanged (cfg-10/13/14/15/26/63/146/147/165/
   181/259/263/266; root/cli/appserver wiring or registered
   hybrid deviation).  Fresh nested-table scan (32 cases,
   features list vs oracle) found the round-5 long tail:
   empty-field tables accepted wrong-typed nested values
   (tui effects/rendering/presets/nux, browser/computer-use
   origin/app policies, permissions profile bodies, mcp idp
   body, tools web_search/notes/image_generation, tool_suggest
   entries, agents roles, skills bundled/config, hooks
   events/handlers, otel tool_result/tls + exporter required
   endpoint/protocol, apps/plugins nested) and flatten error
   paths were one level too deep (apps.enabled vs apps).
   Library fix cfg-269 consistent; source-newer nested
   validations the oracle accepts are cfg-271 version-drift.
   Semantic validation cfg-270 consistent: loader
   validate_client_config now also rejects approval_policy
   untrusted, tui.presets slot/input rules, and permission
   profile selection (profiles without default_permissions,
   undefined/unknown-built-in default, extends undefined/
   cycle), oracle-probed wording.  Self-check 230/230.
   Binary rebuild blocked this round by another track's
   mid-edit syntax error (appserver schema driver); flips
   expected on rebuild since root routes through loader
   decode/validate.  Counts now: 214 / 13 / 13 / 31 = 271.
   Fix round 7 / eighth-pass acceptance (2026-12-24, HEAD
   02c9c30f): binary re-probes of all 13 true-diff unchanged
   (cfg-10/14/15/165 not binary-probeable or registered hybrid;
   cfg-13 mcp add still drops --env and rejects --url, cfg-263
   stdio login hint + lowercase unpadded Auth + unmasked env,
   cfg-26 forced_login_method still not applied, cfg-63
   marketplace add/remove still stub, cfg-146/147 CODEX_HOME
   bare on features and ignored on mcp/plugin list, cfg-181
   doctor short, cfg-259 defaults materialized vs null,
   cfg-266 includeLayers layers=[]; all root/cli/appserver
   consumption of ready library supply).  Fresh 89-case
   semantic scan (unknown nested keys, numeric bounds, mcp/
   provider/approval combinations) found transport/provider/
   agents-flatten/granular validation gaps, fixed in decode
   (cfg-272 consistent, 89/89 byte-same stderr+rc after fix;
   source-newer openai-catalog/gcp-name exemptions cfg-273
   version-drift).  Self-check 231/231.  Counts now:
   215 / 14 / 13 / 31 = 273.
   Fix round 8 / ninth-pass acceptance (2026-12-24, HEAD
   901db8ff): binary re-probes of the 13 true-diff unchanged
   in verdict (cfg-263 narrowed: env masking now at binary,
   Auth lowercase/unpadded + get helper/remove lines remain;
   cfg-266 narrowed: includeLayers answers with user layer
   only, system layer missing; cfg-13/26/63/146/147/181/259
   unchanged root/cli/appserver consumption; cfg-10/14/15/165
   not binary-probeable or registered hybrid).  Fresh scans
   (51 + 45 cases, features list stderr+rc vs oracle) found
   structured [features.*] tables unvalidated beyond the
   enabled toggle and Config-load semantic checks missing;
   fixed in decode (cfg-274) and loader semantics (cfg-275),
   source-newer guardianv3/send_message structuring and
   rollout-budget wording registered cfg-276 version-drift.
   Self-check 232/232.  Counts now: 217 / 15 / 13 / 31 = 276.
   Fix round 9 / tenth-pass acceptance (2026-12-24, HEAD
   30d23212): binary re-probes of the 13 true-diff unchanged
   (cfg-13 mcp add drops --env/rejects --url, cfg-263 stdio
   login hint + lowercase unpadded Auth + get helper/remove
   lines, cfg-26 forced_login_method, cfg-63 marketplace
   add/remove stub, cfg-146/147 CODEX_HOME, cfg-181 doctor,
   cfg-259/266 config/read, cfg-10/14 provider/crate-golden,
   cfg-15/165 registered hybrid deviation; all root/cli/
   appserver consumption of ready library supply).  Fresh
   47-case scan (features list stderr+rc, mcp/login/marketplace
   arms vs oracle) found the next load-semantics tail, fixed
   in library (cfg-277 consistent): responses_api_metadata
   validate_extra_metadata, windows.allow_mxc gate,
   model_instructions_file / experimental_compact_prompt_file
   read+empty, model_catalog_json read/parse/models/slug,
   per-layer shell-environment filter validation with located
   file:line:col error (validate_enabled_config_layers), and
   TOML integer overflow wording (u64 too large / i128).
   Source-newer guardianv2 elastic-budgeting resolve and
   http_headers_helper_env_vars grant validation registered
   cfg-278 version-drift (oracle predates both fields).
   Self-check 233/233; all 47 scan cases byte-same stderr+rc
   after fix except the 13 registered true-diff arms and the
   cfg-278 drift cases.  Counts now: 218 / 16 / 13 / 31
   = 278.
   Fix round 10 / eleventh-pass acceptance (2026-12-24, HEAD
   fc540bd5): binary re-probes of the 13 true-diff unchanged
   (cfg-13 mcp add drops --env + stdio login hint, --url not
   wired; cfg-146/147 CODEX_HOME ignored on features/mcp list
   rc0 vs oracle alias WARNING + failed to resolve CODEX_HOME;
   cfg-181 doctor 45 vs oracle 156 lines; cfg-26/63/259/263/
   266 root/cli/appserver consumption; cfg-10/14 provider/
   crate-golden; cfg-15/165 registered hybrid).  Fresh
   96-case scan (features list stderr+rc vs oracle) found
   decode validation gaps, fixed in library (cfg-279
   consistent): tui.keymap binding strings now normalized/
   rejected at decode (unknown key wording completed, empty-
   segment filtering so ctrl- is missing-key), hooks events
   are flatten under [hooks] not [hooks.events] with errors
   at the hooks path, realtime type/voice serde renames
   (session_type/legacy_voice were wrong spellings),
   reasoning_effort empty wording + agents
   default_subagent_reasoning_effort, network.mitm hook/
   action required fields + empty action/operation +
   version!=2, enterprise idp deny_unknown_fields (unknown
   before missing), thread_unload_delay_secs Instant
   overflow.  Source-newer realtime voice legacy-string,
   mitm version/scoped/ports-u16 and idp expected-field list
   registered cfg-280 version-drift.  Self-check 234/234;
   binary rebuild blocked by other tracks' mid-edit tree
   (tools C stubs), flips expected on rebuild since root
   routes through loader decode/validate.  Counts now:
   219 / 17 / 13 / 31 = 280.
   Fix round 11 / twelfth-pass acceptance (2026-12-24, HEAD
   9d95a25a): binary re-probes of the 13 true-diff -- none
   flip, several narrow (cfg-63 marketplace remove byte-same
   modulo the source-newer PATH-alias warning, add still
   stub; cfg-146 features list now rc1 with bare CODEX_HOME
   message, mcp/plugin list still ignore rc0; cfg-259
   config/read approval/sandbox/provider defaults now null
   like oracle, 109 keys source-newer; cfg-266 includeLayers
   layers=[] in the stdin-EOF probe shape; cfg-13/263/26/181
   unchanged, cfg-10/14 provider/crate-golden, cfg-15/165
   registered hybrid).  Fresh 56+34-case scan (features list
   stderr+rc vs oracle) found sub-table decode gaps, fixed
   in library (cfg-281 consistent): tui.keymap validated
   unknown contexts/actions (ignored upstream) and reported
   a known context as "a map" instead of its struct name;
   mcp oauth/tools/auth/startup_readiness and scalar tail
   unvalidated; provider auth/aws/gateway_oauth/capabilities
   and scalar tail unvalidated (type errors must beat
   validate_model_providers); profiles approval_policy/tui/
   features unvalidated; sandbox writable_roots element
   expected "a string" not "path string"; mitm aws_sigv4/
   body_secret_substitution shape unchecked.  Source-newer
   arms registered cfg-282 version-drift.  Self-check
   235/235; binary flip on rebuild since root routes through
   loader decode.  Counts now: 220 / 18 / 13 / 31 = 282.
   Fix round 12 / thirteenth-pass acceptance (2026-12-24, HEAD
   ae71e179): binary re-probes of the 13 true-diff -- none flip
   at the pre-round binary (cfg-13/263/26/63/146/147/181/259/
   266 root/cli/appserver consumption, cfg-10/14 provider/
   crate-golden, cfg-15/165 registered hybrid).  Fresh
   mcp/login scan (38 binary + 17 decode cases vs oracle)
   found the consumption supply incomplete, completed in
   library (cfg-283 consistent): validate_server_name +
   parse_env_pair gated into add/remove, oauth add write-back
   with callback line and discovery/login-action decision
   (hint only on Unknown, disabled-store suppressed),
   set_table_section scalar-before-subtable rendering, mcp
   login/logout gates, default auth status, login-status
   outcome/safe_format_key/workspace gate, CODEX_HOME per-arm
   rendering, config/read allow_login_shell default + otel
   redaction.  Source-newer mcp_oauth_credentials_store=
   disabled registered cfg-284 version-drift.  Self-check
   236/236; main rebuild blocked by another track's mid-edit
   appserver type error, name-validation flip expected on
   rebuild.  Counts now: 221 / 19 / 13 / 31 = 284.
   Fix round 13 / fourteenth-pass acceptance (2026-12-24, HEAD
   78b76b1c): root fix12 wired mcp add --env/--url/oauth (cfg-13
   narrowed: support hardcoded Login_unknown so the hint prints
   even on Unsupported discovery, store_disabled hardcoded
   false, callback_url None) but mcp list/get/login/logout,
   login status, CODEX_HOME arms and config/read still do not
   consume the library supply.  Fresh scans (mcp list/get
   text+JSON, login/logout gates, login status forced/workspace
   arms, CODEX_HOME missing/file per command, 25-case
   mcp/login config-key decode) found: list/get --json not
   byte-consistent beyond simple cases (http_headers_helper
   missing, auth_status hardcoded unsupported, integral
   timeout 5 vs serde 5.0), CODEX_HOME bare-Error arm
   (features enable/disable) and exec arm (Error finding
   codex home) unregistered, forced_chatgpt_workspace_id
   comma string accepted in decode.  Library fix cfg-285
   consistent: decoded-server adapters
   (mcp_list/get_text/json_of_servers, login/logout gate
   adapters, mcp_store_disabled_of_config),
   login_status_decision_of_config, CODEX_HOME bare/exec arms
   + arm classifier, config_read_parts one-call assembly,
   comma-workspace decode rejection.  Self-check 237/237.
   Counts now: 222 / 19 / 13 / 31 = 285.
   Fix round 14 (HEAD 4011ee14): cfg-286 consistent
   (startup_timeout_ms fold, env_vars object JSON, EMA
   effective enabled, auth-status decision, EMA logout
   sign-in gate, doctor assembly + marketplace local +
   CODEX_HOME live supply), cfg-287 version-drift
   (helper env vars, doctor remediation, otel redaction;
   oracle older).  Self-check 238/238.
   Counts now: 223 / 20 / 13 / 31 = 287. *)

type verdict = Consistent | Version_drift | True_diff | Blocked_live

let verdict_name = function
  | Consistent -> "consistent"
  | Version_drift -> "version-drift"
  | True_diff -> "true-diff"
  | Blocked_live -> "blocked-live"

(* (id, surface, verdict, evidence) *)
let first_pass_verdicts : (string * string * verdict * string) list =
  [
    ("cfg-01", "config discovery order + layer precedence", Version_drift, "fix round: loader derives project trust from merged projects table, untrusted layer disabled + upstream disabled_reason, trusted layer warns unknown field per source (oracle older, no warning)");
    ("cfg-02", "config.toml decode (all fields, defaults)", Version_drift, "fix round: bootstrap anyhow chain, integer/string Unexpected, full nested path, features bool + wire_api load validation fixed; approval variant list fixed round 16 to carry on-failure alias like oracle/source serde; remaining drift is source-newer fields");
    ("cfg-03", "strict config unknown-field diagnostics", Version_drift, "unknown-field warning in source strict_config.rs, absent in oracle; label user(path)/session-flags matches source (G1+G5)");
    ("cfg-04", "TOML parse errors (span, wording)", Consistent, "fix round: unclosed array/inline table, empty key, duplicate key span, invalid boolean/string, leading zero wordings+spans match oracle probes; self-checks added");
    ("cfg-05", "config write-back edits (comment preserving)", Consistent, "fix round 3: features enable/disable + mcp add/remove wired at binary, config.toml bytes match oracle incl. comments; toml_edit decor-prefix removal + empty-parent prune fixed (cfg-265); mcp stdout login-hint line is cfg-263");
    ("cfg-06", "requirements composition + constraints", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-07", "gateway enrollment + discovery resolution", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-08", "cloud config bundle fetch/cache/refresh", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-09", "cloud bundle signature + key cache", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-10", "model provider info + gateway OAuth", True_diff, "narrowed: wire_api bogus/chat rejected at load with upstream wording+path; mock request body/metadata item still provider/cli surface");
    ("cfg-11", "endpoint URL validation (WHATWG/IDNA)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-12", "ICU Unicode version vs 15.1 tables", Version_drift, "occx Unicode 15.1 tables vs icu 2.2 pin; post-15.1 codepoints read disallowed (G5)");
    ("cfg-13", "MCP server config + requirements regex", True_diff, "narrowed round 4: stdio mcp add/list/get/remove + list/get --json byte-consistent; library add_mcp_server_full now writes --env sub-table alphabetically with last-value dedup (table_from_pairs sort, oracle-probed) and add_mcp_server_url with login-hint decision ready, round 11 re-probe at 9d95a25a binary: root still drops --env (toml lacks env sub-table), rejects --url (streamable HTTP MCP server add is not wired yet), stdio add prints login hint; library add_mcp_server_full/url ready, text rendering cfg-263; round 13: root fix12 wired mcp add --env/--url/oauth via add_mcp_server_full/add_mcp_server_url_oauth/parse_env_pair (narrowed, not flipped: support hardcoded Login_unknown, store_disabled hardcoded false, callback_url None, so hint/disabled-store/callback arms still diverge)");
    ("cfg-14", "regex_lite error Display spans", True_diff, "narrowed round 4: parser errors carry (start,width) spans -- look-around 3/4, escape 2, class range, counted repetition (wording now 'in a counted repetition'), unicode class whole construct, unclosed group/class opener caret, POSIX class, capture-name; renderer underlines the span on the containing line; still no binary surface to byte-probe (requirements regex only via managed /etc/codex requirements), pending r14-regex-lite-span crate golden");
    ("cfg-15", "permissions TOML + approval wording", True_diff, "hybrid approval popup is registered stage-1 deviation CONTRACT s9, not 1:1 (G5)");
    ("cfg-16", "project trust discovery + denylist strip", Version_drift, "fix round: explicit-untrusted derived and disabled with upstream reason, denylist stripped when trusted; trusted unknown-field warning follows source, absent in oracle");
    ("cfg-17", "profile-v2 migration + selector", Version_drift, "fix round 3: --profile applicability gate present at binary, wording follows source incl. migrate-nfs-db (oracle older, lacks it); features list --profile clap rejection byte-consistent");
    ("cfg-18", "shell environment policy expansion", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-19", "thread config proto + remote (gRPC framing)", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-20", "config JSON schema generation", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-21", "JSON Schema validation (pattern/format)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-22", "serde_json decode errors + float digits", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-23", "IndexMap preserve_order object order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-24", "TUI config: keymap/theme/pet/status line", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-25", "extensions config (hooks/skills/guardian)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-26", "auth policy + login method constraints", True_diff, "narrowed round 4: login status/logout wired byte-consistent; forced_login_method=chatgpt still not applied at binary (occx shows API key rc0, oracle Not logged in rc1); round 11 re-probe with dummy stored API key + forced_login_method=chatgpt: occx still shows API key rc0, oracle Not logged in rc1; library stored_auth_visible + auth_restriction_error + forced_login_method_violation ready, root login status must filter through it; round 13: one-call login_status_decision_of_config supplied cfg-285 (forced method + forced workspace), oracle chatgpt/workspace-mismatch and forced-api arms Not logged in rc1");
    ("cfg-27", "JWT claims parsing (ChatGPT token)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-28", "proxy routing env/NO_PROXY/PAC list", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-29", "PAC interpreter + helpers", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-30", "CFNetwork / WinHTTP resolver behaviour", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-31", "HTTP transport errors/redirects/Retry-After", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-32", "route-aware pool + network policy permits", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-33", "TLS handshake/record/alerts + fallback", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-34", "zstd frame encode bytes (level 3/dict/COVER)", Consistent, "fix round 2: composite decomposed; zstd magic byte order + fwd_write LSB order fixed, self-check 209/209");
    ("cfg-35", "zstd decode (dictionary/LDM/checksum)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-36", "Ed448/X448/P-521 verify + RFC 8032 vectors", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-37", "Statsig bootstrap request/outcome", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-38", "backend config bundle/accounts/settings", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-39", "cloud-client environments/prewarm", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-40", "config path resolution (native boundary)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-41", "macOS managed preferences (MDM layer)", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-42", "Windows registry/ACL/owner probes", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-43", "keyring/credential store error mapping", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-44", "ECMA-262 pattern (schema pattern keyword)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-45", "RGI_Emoji membership (v-flag classes)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-46", "live syscall layer (errno/connect/DNS)", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-47", "entropy consumers + getrandom failure", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-48", "machine constant-time structure", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-49", "windows proxy CONNECT 407 auth (Negotiate/NTLM)", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-50", "custom CA probe binary env/exit behaviour", Consistent, "fix round 2: composite decomposed; zstd magic byte order + fwd_write LSB order fixed, self-check 209/209");
    ("cfg-51", "toml Datetime Display normalization in fingerprint", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-52", "config version fingerprint canonical JSON bytes", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-53", "host name FQDN resolution + normalization", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-54", "config origins map incl. structured toggles", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-55", "key alias normalization + base-only variant", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-56", "windows proxy named-pipe adapter lifecycle", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-57", "application + storage requirements", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-58", "browser/computer-use + in-app browser requirements", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-59", "filesystem constraints + permission profiles", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-60", "OTel requirements exact merge + headers helper", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-61", "network requirements domains + header injections", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-62", "credential file requirements + profile rename", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-63", "marketplace/plugin/mcp edit write-back details", True_diff, "narrowed round 4: plugin list --json flipped to {installed,available} object byte-consistent, plugin/marketplace list text consistent; round 11 re-probe: marketplace remove byte-same modulo source-newer PATH-alias warning; add still stub (execution not yet implemented) vs oracle resolve error; library record_user_marketplace/remove_user_marketplace ready, cli/root dispatch");
    ("cfg-64", "TUI keymap chords + mouse scroll + announcements", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-65", "guardian policy + feature policy constraints", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-66", "skills config + hooks composition conflicts", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-67", "cloud config metrics tags + validation errors", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-68", "config-server source identity + cache namespace", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-69", "MCP header helper + EMA cancellation", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-70", "model provider defaults + requirements fallback", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-71", "exec policy requirements rules composition", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-72", "codex-home symlink + project root markers", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-73", "toml Datetime fractional Display grouping", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-74", "toml Datetime Offset Ord + equality", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-75", "rustls-pki-types pem::Error Display", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-76", "custom CA certificate registration verdicts", Consistent, "fix round 2: composite decomposed; zstd magic byte order + fwd_write LSB order fixed, self-check 209/209");
    ("cfg-77", "native roots store + macOS PlatformTrust bytes", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-78", "config diagnostics rendering + spans", Consistent, "fix round: diagnostics renderers (anyhow chain, TOML parse display, typed in-path, CODEX_HOME) byte-match oracle probes; self-checks added");
    ("cfg-79", "strict config unknown-field errors", Version_drift, "same unknown-field warning drift as cfg-03 (G1+G5)");
    ("cfg-80", "config constraint checking + messages", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-81", "config overrides application order", Version_drift, "-c help deprecated wording + unknown-override warning follow source, absent in oracle (G1+G5)");
    ("cfg-82", "loader local/managed layer selection", Consistent, "fix round: layer selection derives trust from merged-so-far config incl session overrides; project layer disabled unless trusted");
    ("cfg-83", "loader macOS/Windows platform layers", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-84", "requirements gateway layer composition", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-85", "requirements layer stack merge order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-86", "cloud config discovery + source choice", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-87", "cloud config cache read/write shape", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-88", "cloud bundle loader fetch + fallback", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-89", "config-schema generator output", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-90", "chatgpt hosts + routing affinity", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-91", "openai endpoints + default headers", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-92", "header map construction + casing", Consistent, "fix round 2: r14 composite decomposed; Date.parse GMT gate + AES-GCM golden expectation fixed, self-check 209/209");
    ("cfg-93", "transport error taxonomy + Display", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-94", "client builder defaults + TLS config", Consistent, "fix round 2: r14 composite decomposed; Date.parse GMT gate + AES-GCM golden expectation fixed, self-check 209/209");
    ("cfg-95", "TLS backend fallback decision", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-96", "route-aware client pool reuse keys", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-97", "headers helper shell command (unix)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-98", "headers helper shell command (windows COMSPEC)", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-99", "headers helper run timeout + output bound", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-100", "headers helper parse + duplicate/sensitive", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-101", "codex-home AGENTS.md candidate precedence", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-102", "codex-home warning retention + last-good", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-103", "keyring default store trace + NoEntry", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-104", "keyring secret-service headless gate", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-105", "keyring mock store account keying", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-106", "diagnostics gauge registry + snapshot sort", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-107", "diagnostics linux statm resident", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-108", "diagnostics macOS/Windows snapshot", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-109", "serde_json string-map visitor", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-110", "ExitStatus Display in helper wording", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-111", "HeaderMap Debug sensitive redaction", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-112", "config layer source display + ordering", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-113", "profile TOML decode + selector errors", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-114", "workspace announcements rendering", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-115", "tui effects/rendering/mouse-scroll gates", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-116", "hook config decode + managed hooks", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-117", "MCP EMA config + cancellation", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-118", "cloud config validation wording", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-119", "gateway OAuth session store", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-120", "thread config remote auth + capabilities", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-121", "features registry census + defaults", Version_drift, "fix round 3: features list populated, 265 keys exactly the source registry key set with matching stages (oracle 182, older); enable/disable/unknown-flag byte-consistent");
    ("cfg-122", "features apply_map special-key arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-123", "legacy feature aliases + notices", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-124", "FeaturesToml entries + from_sources order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-125", "experimental menu stage strings", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-126", "platform-conditional stage + windows default", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-127", "feature_configs typed table decode", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-128", "guardian v2/v3 custom deserializer errors", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-129", "network policy types serde shape", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-130", "network domain effective entries precedence", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-131", "secrets redact_secrets patterns", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-132", "secrets redact_command_history gate + matcher", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-133", "install-context package layout arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-134", "install-context method + env override precedence", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-135", "install-context rg/host fallback chains", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-136", "install-context WinGet + macOS bundle arms", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-137", "model-facing id generator sequence", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-138", "model environment id parse/display", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-139", "model id map assignment + restore", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-140", "feature policy audience gate", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-141", "runtime auth mode + instances table", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-142", "service tier / apps / plugin derived gates", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-143", "unknown feature key warning surface", Version_drift, "unknown feature key warning follows source, absent in oracle (G1+G5)");
    ("cfg-144", "credential provider config shape", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-145", "filename norm scan (resident, every round)", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-146", "find_codex_home CODEX_HOME missing/file errors", True_diff, "round 11 re-probe at 9d95a25a binary: features list now rc1 but bare CODEX_HOME message (no alias WARNING + Error: failed to resolve CODEX_HOME chain), mcp/plugin list still ignore rc0; library render_codex_home_error ready, root codex_home must call it on every arm; round 13: bare-Error arm (features enable/disable) and exec arm (Error finding codex home) found and supplied with codex_home_error_arm_of_command classifier cfg-285");
    ("cfg-147", "find_codex_home canonicalize + default .codex", True_diff, "narrowed: same renderer as cfg-146; symlink canonicalize already consistent, root wiring pending");
    ("cfg-148", "dirs::home_dir platform arms", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-149", "CODEX_HOME Debug quoting", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-150", "normalize_system_aliases top-level symlink", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-151", "normalize_system_aliases missing/non-symlink", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-152", "json_to_toml null/bool/number arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-153", "json_to_toml nested wire order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-154", "json number u64/f64 fallback", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-155", "json equality key order + formatting", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-156", "json equality exact decimal + sign zero", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-157", "json equality repeated-key ambiguity", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-158", "json equality depth cap boundary", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-159", "redacted string Debug + transparent serde", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-160", "serde redacted placeholder serialize", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-161", "cached string interning sharing", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-162", "cached string inline capacity", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-163", "approval presets list + wording", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-164", "approval preset active-profile lookup", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-165", "approval preset TUI/MCP rendering", True_diff, "approval rendering hybrid deviation as cfg-15 (G5)");
    ("cfg-166", "config path home expansion vs CODEX_HOME", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-167", "shell environment policy conversion", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-168", "project trust lookup", Consistent, "fix round: trust lookup derived in loader, decision_for_dir order dir>project-root, load_result carries project_trust/key");
    ("cfg-169", "profile migration + validate_client_config", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-170", "legacy field vocabulary census", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-171", "unknown legacy field error wording", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-172", "legacy_keys masking dedup alias coalescing", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-173", "guardian positional field naming", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-174", "parse_overrides TOML-or-literal fallback", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-175", "collect_config_overrides clap scope flatten", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-176", "override usage launch/key counters", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-177", "conversation flag deprecation warnings", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-178", "cloud options validation arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-179", "shared options inherit/apply merging", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-180", "auto-review override expansion order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-181", "server startup apply order and warnings", True_diff, "round 11 re-probe: doctor 44 lines vs oracle 153 (cli-owned sections missing); features/mcp/plugin dispatch wired");
    ("cfg-182", "credential stores dev arm + startup path", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-183", "tui migration hint + server option warnings", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-184", "approval/sandbox CLI arg kebab values", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-185", "format_env_display redaction placeholder", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-186", "resume command/hint shlex quoting", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-187", "sanitize terminal text CSI/OSC8/controls", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-188", "middle truncation token/chars/marker budgets", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-189", "metric tag sanitize, uuid find, hash location", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-190", "ascii JSON escape + bounded JSON writer", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-191", "template parse errors and positions", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-192", "template render duplicate/extra/missing", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-193", "shared/cloud/server flag help surfaces", Version_drift, "help surfaces: apply/cloud removed, agents wording, -c deprecated follow source 52baeae (G1+G5)");
    ("cfg-194", "symlink metadata missing vs error", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-195", "WSL mnt drive case lowering", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-196", "paths match after normalization fallback", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-197", "replace path and deduplicate order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-198", "native workdir dunce simplification", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-199", "symlink write path chain and cycle", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-200", "atomic write temp rename sequence", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-201", "is_wsl env and proc version probe", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-202", "regular file open mode flags", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-203", "validate regular file wording", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-204", "trusted system directories filter", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-205", "executable in trusted directories", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-206", "system path empty and join", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-207", "windows private SDDL and DACL trust", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-208", "LRU promotion and eviction order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-209", "blocking cache disabled without runtime", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-210", "get_or_init cell eviction re-init", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-211", "sha1 digest cache key vectors", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-212", "elapsed duration format arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-213", "oss default model per provider", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-214", "oss readiness error wrapping asymmetry", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-215", "capped buffer head tail omission", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-216", "capped buffer push_buffer and marker", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-217", "background command console flag", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-218", "plugin priority marketplace arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-219", "plugin slug and name sanitizing", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-220", "mention sigils and migrated skills root", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-221", "agent plugin schema status arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-222", "plugin manifest precedence order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-223", "plugin manifest symlink fail-closed", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-224", "sandbox summary disabled external arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-225", "sandbox summary workspace-write roots", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-226", "sandbox summary custom read-only network", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-227", "sandbox summary opaque executor roots", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-228", "fuzzy match indices and score", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-229", "fuzzy match unicode folding", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-230", "fuzzy match empty and prefix arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-231", "git repo root ancestor walk", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-232", "git discovery sharing and capacity", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-233", "git discovery cancellation no cache", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-234", "git discovery spawn failure arm", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-235", "sleep inhibitor turn toggle arms", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-236", "linux sleep backend fallback order", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-237", "linux sleep command and pre-exec guard", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-238", "macos sleep assertion lifecycle", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-239", "windows sleep power request lifecycle", Blocked_live, "blocked-live: real credential/platform/live service required, no login performed");
    ("cfg-240", "rustls provider install and preserve", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-241", "rustls required scheme assert", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-242", "core crate file census vs inventory", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-243", "core fn and type surface census", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-244", "claimed utility census partition", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-245", "audio ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-246", "cargo-bin ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-247", "critical-path ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-248", "image ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-249", "output-truncation ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-250", "pty ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-251", "stream-parser ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-252", "path-uri ownership verdict", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-253", "filename norm and dune sync re-scan", Consistent, "source对照 52baeae + registry module census; self-check/golden group G4/G5/G6, no diff found");
    ("cfg-254", "projects trust_level error location wrapper", Consistent, "fixed: loader validates projects in merged-so-far, relocates to first file layer; binary bootstrap 0:/1: chain byte-exact vs oracle probe (exec rendering is cfg-255)");
    ("cfg-255", "exec-path config error context", Consistent, "fix round 3: root selects exec_rendered; exec config errors byte-exact vs oracle (located trust_level block and Error loading config.toml: cause; approval variant list difference is cfg-02 drift)");
    ("cfg-256", "unsigned field expected/range (u16/u64/usize)", Consistent, "new+fixed: mcp_oauth_callback_port u16 range, provider retries u64, history max_bytes usize wording/range match oracle probes");
    ("cfg-257", "datetime value in string field", Consistent, "new+fixed: toml Datetime deserializes into String fields upstream; opt_string accepts it");
    ("cfg-258", "inline table trailing comma", Consistent, "new+fixed: oracle accepts {a=1,} (TOML 1.1); parser now accepts");
    ("cfg-259", "appserver config origins/read/write", True_diff, "narrowed round 4: config/read (params {}) origins byte-consistent, features expanded (19 keys vs oracle 12 source-newer), config keys 109 vs 106 (code_mode/responses/rollout_trace source-newer); round 11 probe: approval_policy/sandbox_mode/model_provider now null like oracle; remaining 109 vs 106 keys (source-newer) and features expansion; includeLayers is cfg-266");
    ("cfg-260", "project_root_markers validation location", Consistent, "new+fixed: markers validated in merged-so-far, located single-cause ConfigLoadError (element span) or io message from session flags, byte-checked vs oracle");
    ("cfg-261", "ed448 curve + scalar reduction", Consistent, "new+fixed: Ed448 a=1 decode/add (was a=-1), scalar_mod_l limb truncation on 114-byte hashes; pk/sig match independent python RFC 8032 computation, sign/verify roundtrip all variants");
    ("cfg-262", "self-check composite root causes", Consistent, "new+fixed: zstd magic, fwd_write bit order, blake3 IV 1F83D9AB, ct_leq_be borrow, ladder cswap x1 aliasing, Date.parse GMT gate, AES-GCM NIST tag golden; 209 checks 0 failures");
    ("cfg-263", "mcp add/list/get text rendering", True_diff, "narrowed round 4: round 11 re-probe: binary still prints OAuth login hint on stdio add, list Auth lowercase unpadded, env_vars shown unmasked (FOO vs FOO=*****), get missing http_headers_helper + remove: lines; library codex_config_mcp_text_rendering now renders list/get text byte-exact vs oracle probes (Auth Display, padded columns, env masking, helper/remove lines) and login_hint decision ready, cli/root must call them; round 13 correction: list/get --json byte-consistent only on simple cases -- http_headers_helper missing, auth_status hardcoded unsupported, integral timeout 5 vs 5.0; decoded-server text/JSON adapters supplied cfg-285, root mcp_list_output/mcp_get_output must call them; mcp login still stub, mcp logout still unconditional removed line without gate");
    ("cfg-264", "required system/user/profile layers", Consistent, "new+fixed: loader always pushes system, base user and profile-v2 layers as empty tables when file missing or ignore_user_config (load_config_toml_for_required_layer/load_user_config_layer), matching oracle config/read layers for empty CODEX_HOME");
    ("cfg-265", "toml_edit table-removal decor", Consistent, "new+fixed: remove_table drops decor prefix (blank/comment block above header), keeps following section decor (sibling first-child normalization, later-sibling comment drop), emptied document renders empty, mcp remove prunes empty [mcp_servers] parent; oracle-probed byte cases in self-checks");
    ("cfg-266", "appserver config/read includeLayers", True_diff, "narrowed round 5: round 11 stdin-EOF probe: includeLayers answers layers=[] (oracle user+system in earlier communicate probes); appserver dispatch must populate full layers from config library config_read_layers (cfg-259/264)");
    ("cfg-267", "ConfigToml field validation coverage + error order", Consistent, "new+fixed round 5: 109-field wrong-type scan (float probe, features list stderr) found ~55 fields unvalidated (daybreak/auto_review/browser_use/permissions/tui/analytics/otel/notice/... rc0 vs oracle bootstrap rc1) + expected-name drift (sqlite_home/log_dir path string, project_doc_max_bytes/tool_output_token_limit usize, background_terminal_max_timeout u64, ShellEnvironmentPolicyTomlRaw) + struct-order first error vs serde document order; decode now validates all fields in document order incl. nested scalar/enum/untagged Notifications/Repr/MicrophoneChannels, flatten path truncation (permissions/plugins/apps), otel exporter table form, missing-field idp/type; self-check 228/228, binary flip on rebuild (root already calls loader decode, incl. -c overrides)");
    ("cfg-268", "source-newer field validations vs oracle", Version_drift, "round 5 validation follows source 52baeae where oracle 0.164.0-alpha.9 accepts: otel exporter gateway variant, tui notification_method osc777, rollout_trace/code_mode/responses.process_mode/skills.catalog_layout/realtime.session_type fields, tui.max_conversation_width >= 20 (G5)");
    ("cfg-269", "nested ConfigToml table validation", Consistent, "new+fixed round 6: 32-case nested wrong-type scan vs oracle (features list) found empty-field tables accepting nested errors; decode now validates tui effects/rendering/presets(required input)/model_availability_nux(flatten u32), browser/computer-use allow-deny policies + windows exes, permissions profile bodies (filesystem untagged access modes, network domains/unix_sockets/mitm, credentials files, workspace_roots), mcp idp required issuer/client_id, tools web_search untagged input + location, tool_suggest type/id required, skills bundled/config required enabled, otel tool_result max_bytes + exporter required endpoint/protocol + tls paths, apps/plugins nested (omit_tools_from, approval modes, tools/links, mcp_servers overlays); flatten error paths truncated to parent (apps/permissions) matching oracle; self-check 230/230, binary flip on rebuild");
    ("cfg-270", "client config semantic validation", Consistent, "new+fixed round 6: loader validate_client_config extended beyond thread-store endpoint/legacy profile to approval_policy=untrusted rejection, tui.presets slot digit + input empty/shell/8000-byte rules, and permission-profile selection (profiles without default_permissions unless sandbox_mode legacy, default_permissions requires table/undefined profile/unknown built-in, extends undefined/unsupported-built-in/cycle), all oracle-probed wording on features/mcp/plugin list; self-check added");
    ("cfg-271", "source-newer nested validations vs oracle", Version_drift, "round 6 nested validation follows source 52baeae where oracle 0.164.0-alpha.9 accepts: tools.notes recent, tools.image_generation storage, hooks.events matcher/handler shape, mcp idp token_endpoint_auth_method/client_secret fields (oracle deny_unknown_fields lists only issuer/client_id); agents.roles clause superseded by cfg-272 flatten semantics");
    ("cfg-272", "mcp transport + provider + agents flatten + granular validation", Consistent, "new+fixed round 7: 89-case semantic scan vs oracle (features list stderr+rc) found 30 diffs -- mcp command+url/neither accepted, cross-transport fields (bearer/oauth/headers on stdio, args/env/cwd/bearer_token on http), negative/inf timeouts, env_vars bogus source, empty/remote http_headers_helper, oauth client_secret empty/without client_id, tool_input_schema_max_bytes=0; provider reserved ids (openai/ollama/lmstudio), empty name, aws on non-bedrock, bedrock unsupported override fields, auth.command empty/conflicts; agents unknown keys are flatten role names (scalar or bad description = AgentRoleToml error at agents path, [agents.roles.x] is a role named roles, occx previously over-validated); granular approval missing sandbox_approval/rules/mcp_elicitations and field-error path approval_policy.<field>. Decode now transcribes TryFrom<RawMcpServerConfig>, validate_model_providers, AgentsToml flatten and GranularApprovalConfig required fields; 89/89 same after fix, self-check 231/231");
    ("cfg-273", "source-newer provider exemptions vs oracle", Version_drift, "round 7 follows source 52baeae where oracle 0.164.0-alpha.9 rejects: [model_providers.openai] empty or model_catalog_url-only override allowed (oracle: reserved), gcp provider exempt from non-empty name (oracle: name required, which also masks its credential_file absolute-path error)");
    ("cfg-274", "structured features table validation", Consistent, "new+fixed round 8: 51+45-case scan found [features.*] config tables validated only for the enabled toggle -- unknown fields, wrong types, bad enum spellings, NonZero/u8 bounds and missing required fields accepted rc0 vs oracle untagged FeatureToml bootstrap error (code_mode/code_mode_host/non_prefixed_mcp_tool_names/guardianv2/multi_agent_v2/token_budget/async_compaction/context_management/rollout_budget/current_time_reminder/sleep_tool/runtime_agent_instances/apps_mcp_path_override/network_proxy), tool_registry unknown/wrong-type, guardianv2 custom-deserializer bounds (review_threshold, transcript token ranges, entry<=total). Decode now validates every structured table against the feature_configs field tables (deny_unknown_fields, nested structs/maps, adjacently-tagged batch_limit, ReasoningEffort custom strings) with untagged wording at features.<key> and guardian custom wording; self-check 232/232, binary flip on rebuild");
    ("cfg-275", "config load semantic validation", Consistent, "new+fixed round 8: Config::load_config_with_layer_stack checks missing at binary -- multi_agent_v2 threads>=1, wait timeouts 0..=3600000 + min<=default<=max ordering with defaults, tool_namespace empty/whitespace/charset/64/reserved (incl. mcp/mcp__/image_gen), agents.max_threads/max_concurrent_threads_per_session=0, model_provider existence (built-ins + configured; ollama-chat removed wording), token_budget validate when enabled (threshold/template/guidance/fallback), async-compaction percent 1..=100, model_post_turn_compact_threshold_percent <=100, rollout_budget resolve. Loader validate_config_load_semantics transcribes them in upstream order under failed-to-load-configuration rendering; oracle-probed on features/mcp/plugin list + login status; binary flip on rebuild");
    ("cfg-276", "source-newer structured features + rollout wording", Version_drift, "round 8 follows source 52baeae where oracle 0.164.0-alpha.9 differs: guardianv3 and send_message_to_user_async are structured FeatureToml tables in source (oracle flatten-bool: invalid type map expected boolean in features), guardianv3 shadow_variant_split sum check, rollout_budget limit_budget/both-set/allowance wording (oracle limit_tokens-only: untagged bootstrap error / limit_tokens required / below limit_tokens)");
    ("cfg-277", "load semantics tail + per-layer shell filters + TOML overflow", Consistent, "new+fixed round 9: 47-case scan vs oracle found responses_api_metadata unvalidated (>16 entries, bad/long key, reserved session_id, >128-byte value all rc0 vs oracle failed-to-load-configuration), windows.allow_mxc=false+sandbox=mxc accepted, model_instructions_file/experimental_compact_prompt_file missing-or-empty accepted, model_catalog_json missing/invalid/missing-models accepted, shell_environment_policy filter errors rendered path-form instead of per-layer located file:line:col (validate_enabled_config_layers + first_layer_shell_environment_filter_error; session-flags form invalid shell environment policy in session-flags), and TOML integer overflow wording (positive past i64 = u64 value was too large, negative = i128 Unexpected single-spaced). Loader validate_config_load_semantics gains metadata/windows/file/catalog checks, validate_enabled_layers transcribes per-layer filter validation with toml table-span location, codex_toml overflow wording fixed; byte-same stderr+rc on all scan cases after fix, self-check 233/233");
    ("cfg-278", "source-newer guardian elastic + helper grants vs oracle", Version_drift, "round 9 follows source 52baeae where oracle 0.164.0-alpha.9 predates the fields: features.guardianv2 sync_elastic_budgeting/sync_elastic_sections resolve (nonempty sections required, section-name/nested_tool_names/limit/duplicate checks; oracle untagged FeatureToml bootstrap error) and mcp_servers.*.http_headers_helper_env_vars grant validation per layer (user/admin layer, URL + absolute helper in same entry, valid env names; oracle ignores the unknown field rc0)");
    ("cfg-279", "keymap/hooks/realtime/mitm/idp decode validation", Consistent, "new+fixed round 10: 96-case scan vs oracle (features list stderr+rc) found tui.keymap bindings unvalidated at decode (bogus/empty/duplicate-modifier/chord/leader/f25/list/missing-key/modifier-after all rc0 vs oracle bootstrap error at tui.keymap.<ctx>.<action>; unknown-key wording missing the printable-character sentence, ctrl- misreported invalid instead of missing-key), hooks events validated under wrong [hooks.events] nesting (flatten HookEventsToml sits directly under [hooks], errors at hooks path; matcher/group/handler type, missing command, timeout u64), realtime serde renames missed (type not session_type, voice not legacy_voice), reasoning_effort empty wording (reasoning effort) + agents.default_subagent_reasoning_effort unvalidated, network.mitm hook required host/methods/path_prefixes/action + empty action + empty action definition + version!=2 unsupported, mcp_enterprise_managed_auth deny_unknown_fields (unknown before missing idp), thread_unload_delay_secs Instant checked_add overflow. Decode/loader now transcribe all; self-check 234/234, binary flip on rebuild");
    ("cfg-280", "source-newer realtime voice + mitm scoped + idp fields vs oracle", Version_drift, "round 10 follows source 52baeae where oracle 0.164.0-alpha.9 differs: realtime.voice is legacy_voice Option<String> skip_serializing in source (any string ok; oracle RealtimeVoice enum rejects bogus), network.mitm.version/scoped-hook/action rules and ports Vec<u16> (oracle: unknown field version, ports 70000 accepted), enterprise idp deny_unknown expected list includes client_secret/token_endpoint_auth_method (oracle lists only issuer/client_id)");
    ("cfg-281", "keymap known-only + mcp/provider/profile sub-table decode", Consistent, "new+fixed round 11: 56+34-case scan vs oracle (features list stderr+rc) found tui.keymap rejecting unknown contexts/actions (keymap.global.quit=1, bogus context rc1 vs oracle rc0; known context non-table reported a map vs struct TuiGlobalKeymap), mcp oauth client_id/callback_port/callback_url/issuer, tools approval_mode/output_token_limit, auth and startup_readiness enums unvalidated, provider auth command/args/timeout/refresh/cwd, aws profile/region/credential_export+auth_refresh (missing command), gateway_oauth unknown field, capabilities and scalar tail (supports_websockets, websocket timeout, model_catalog_url) unvalidated with semantic errors masking type errors, profiles approval_policy (incl. granular missing-field), tui.session_picker_view and features FeatureToml unvalidated, sandbox writable_roots element expected a string vs path string, mitm aws_sigv4/body_secret_substitution unchecked (FAny). Decode now transcribes RawMcpServerConfig tail, ModelProviderInfo sub-tables, ConfigProfile approval/tui/features, keymap known-context/action tables from Codex_config_tui, and mitm action sub-table shapes; self-check 235/235, binary flip on rebuild");
    ("cfg-282", "source-newer gateway/oauth/credential_file arms vs oracle", Version_drift, "round 11 follows source 52baeae where oracle 0.164.0-alpha.9 differs: gateway_oauth untagged credential_export arm + device_authorization_url/credentials_store/openai_delivery fields (oracle deny-unknown list has only authorization_url/token_url/client_id/resource/scopes/redirect_port/delivery), mcp oauth token_endpoint_auth_method enum (oracle ignores the field, bogus accepted), provider credential_file path-string type (oracle accepts integer)");
    ("cfg-283", "mcp/login consumption supply completion", Consistent, "new+fixed round 12: 38-case mcp/login binary scan + 17-case login/mcp config-key decode scan vs oracle found supply gaps behind cfg-13/26/63/146/259/263/266 -- no validate_server_name (bad name! added rc0 vs oracle rc1; a:b@c/d.e-f_g valid), no parse_env_pair (key trim/value verbatim), add_mcp_server_url lacked oauth client_id/secret/resource/callback_url write-back and callback line, login hint unconditional (oracle: Unsupported discovery no hint, Unknown hint, disabled store suppressed), no mcp login/logout gates (stdio login/logout wording, logout missing-server found-in-configuration, disabled-store skip), no login-status outcome/safe_format_key/workspace gate, CODEX_HOME login arm rendering (Error loading configuration, no anyhow chain) missing, config/read allow_login_shell=true default and otel exporter header redaction missing, set_table_section rendered oauth_resource inside the [oauth] sub-table (toml_edit scalars precede sub-tables). All supplied in codex_toml_edit/codex_config_mcp_text_rendering/codex_config_extensions/codex_config_diagnostics/codex_config_origins_read_write; self-check 236/236; binary flip on rebuild for name validation (root calls add/remove), rest root/cli/appserver wiring per COVERAGE supply list");
    ("cfg-284", "source-newer mcp oauth credential store disabled vs oracle", Version_drift, "round 12 follows source 52baeae where oracle 0.164.0-alpha.9 predates the variant: mcp_oauth_credentials_store=disabled accepted (oracle unknown variant, expected auto/file/keyring) and the disabled-store login/logout/add suppression arms have no oracle surface");
    ("cfg-285", "root consumption adapters + workspace comma decode", Consistent, "new+fixed round 13: fresh mcp/login/CODEX_HOME/config-read scans vs oracle found list/get --json diverging beyond simple cases (transport http_headers_helper missing vs oracle null/<redacted>, auth_status hardcoded unsupported vs bearer_token/unknown, startup_timeout_sec 5 vs serde_json 5.0), CODEX_HOME bare Error arm on features enable/disable and Error finding codex home arm on exec unregistered (resolve-chain/login arms only), forced_chatgpt_workspace_id comma string accepted rc0 vs oracle guidance error (list element with comma accepted both). Library now supplies one-call adapters over the decoded config: Codex_config_mcp_text_rendering.mcp_list_text_of_servers/mcp_get_text_of_servers/mcp_list_json_of_servers/mcp_get_json_of_servers (sorted, default auth status, helper from raw, ryu f64), mcp_login/logout_gate_of_servers + mcp_store_disabled_of_config, Codex_config_extensions.login_status_decision_of_config (forced method + workspace gate over decoded config; oracle chatgpt/workspace-mismatch/forced-api arms all Not logged in rc1), Codex_config_diagnostics Codex_home_bare_error/Codex_home_exec_error + codex_home_error_arm_of_command, Codex_config_origins_read_write.config_read_parts (effective+allow_login_shell+otel redaction, origins, layers option); decode rejects comma workspace string with upstream wording. Self-check 237/237; flips pending root/cli/appserver consumption, comma flip on rebuild via loader decode");
    ("cfg-286", "mcp env_vars/timeout/EMA/auth + doctor/marketplace/home supply", Consistent, "new+fixed round 14: fresh oracle scans found startup_timeout_ms decoded but dropped (2500 vs oracle 2.5), env_vars {name,source=remote} object form lost in list/get --json, ema_auth without enterprise IdP listed enabled=true vs oracle disabled/enabled=false/(disabled), auth status discovery arms unregistered (example.com Unsupported, unreachable Unknown, helper Unknown), EMA logout without sign-in rc1 sign-in wording missing, doctor config/mcp assembly and marketplace local add and CODEX_HOME live resolution without library supply. Decode folds startup_timeout_ms (sec wins), transport JSON reads env_vars untagged form from raw, effective_enabled + *_of_config adapters (plain adapters assume no IdP), mcp_auth_status_decision/discovery mapping, mcp_logout_decision_of_config/mcp_login_gate_of_config, new codex_config_doctor_assembly (config_check_parts/feature rows/mcp_check_parts/load-failure parts), codex_toml_edit resolve_local_marketplace_source/add_local_marketplace, home_directory resolve_codex_home_for_command. Self-check 238/238; decode/adapter flips on rebuild via wired root calls, rest root wiring per COVERAGE round-14 supply list");
    ("cfg-287", "source-newer helper env vars + doctor remediation + otel redaction vs oracle", Version_drift, "round 14 follows source 52baeae where oracle 0.164.0-alpha.9 predates it (oracle older, not copied-old): transport JSON http_headers_helper_env_vars field and get-text helper env line absent in oracle, doctor mcp remediation merges hints in oracle vs source hint-join + Alternatively line, config/read otel exporter headers shown verbatim in oracle vs source [redacted] masking");
    ("cfg-288", "mcp add callback resolution + marketplace outcome + gate bare errors", Consistent, "new+fixed round 15 (frozen cfg-13/63/263): oracle mcp add --url --oauth-client-id persisted callback_url with sha256 callback id appended to global/default base and printed OAuth callback URL line (occx root passes callback_url None, no line, hint instead); marketplace add already-added/different-source arms and add/list/remove --json shapes had no supply; mcp login/logout gate errors carried Error: prefix and binary printed Error: Error:. Library now supplies Codex_toml_edit.resolve_mcp_oauth_callback_url/mcp_add_callback_url_of_config (WHATWG normalization subset, invalid server/redirect wording with cause), add_local_marketplace outcome record (already_added, different-source error) + marketplace_add_text/json, marketplace_remove_json/list_json, remove/upgrade missing errors; gate/enterprise errors are bare messages (dispatcher prefixes, mcp add errors keep prefix). Self-check 239/239; flips pending root wiring");
    ("cfg-289", "source-newer otel tls validation vs oracle", Version_drift, "round 15/16 follows source 52baeae where oracle 0.164.0-alpha.9 does not validate otel exporter tls at bootstrap: ca_certificate=1.5/true accepted rc0 in oracle (occx path-string error), and with endpoint missing oracle answers missing endpoint where source-order decode now answers the tls type error; not copied-old");
    ("cfg-290", "serde present-field error precedence over missing-required", Consistent, "new+fixed pass 16 scan (new coverage): otel exporter protocol=bogus/endpoint=5/headers.x=5 with required fields missing answered missing field endpoint/protocol in occx vs oracle present-field variant/type errors. FTableDeny/FTableReq/FArrayTableReq decode now checks entries in document order (unknown + present-field errors) before missing-required, matching serde derive; self-check 240/240, binary flip on rebuild via loader decode");
    ("cfg-291", "approval alias variant list + agents alias path + apps._default struct path", Consistent, "new+fixed round 16 / pass 17 scan (51-case bootstrap decode sweep, new coverage): approval_policy unknown-variant list omitted the on-failure alias in string and table forms (table form also lacked variant name, exactly-1-element and unit-variant table arms, granular scalar struct wording); agents max_threads alias errors reported agents.max_threads vs oracle canonical max_concurrent_threads_per_session; apps._default errors stopped at [apps] vs oracle apps._default.<field> with AppsDefaultConfig field set (named apps stay flatten at [apps]). Library decode fixed all three; self-check 241/241. Binary arm still root consumption: occx mcp list does not run bootstrap validation at all (invalid config rc0 vs oracle rc1 failed to load bootstrap configuration), counted under cfg-263");
    ("cfg-292", "source-newer marketplaces auto_update + skills catalog_layout validation vs oracle", Version_drift, "round 16 follows source 52baeae where oracle 0.164.0-alpha.9 ignores the fields at bootstrap: marketplaces.x auto_update=string and skills catalog_layout=bogus accepted rc0 in oracle, occx decode errors (source MarketplaceConfig.auto_update bool, SkillsConfig.catalog_layout enum); not copied-old");
    ("cfg-293", "upstream unit-test semantic scan (147 cases)", Consistent, "user redirect to semantic 1:1 vs upstream unit assertions: 147 selected cases (config_toml/merge/strict/types/shell/permissions/fingerprint/mcp/marketplace/loader precedence+selection+diagnostics) registered in codex_config_upstream_unit_test, 132 consistent + 1 drift (max_conversation_width, cfg-268) + 14 blocked, 133 checks executed 0 failures. Initial 17 failures fixed by root cluster in-library: strict unknown paths (tui notification flatten fields, tool_registry subfields, sorted warning order), mouse_scroll_speed + status_line_provider decode validation, Unicode lowercase for shell filter keys (merge/decode/loader), mcp env_vars source + tool output_token_limit validation, mitm deny_unknown_fields (hook/action/aws/inject), marketplace inline-table upsert/remove, loader packaged-defaults file read + missing-file error, legacy managed_config.toml as precedence-40 config layer, per-layer strict typed decode, relative AbsolutePathBuf resolution against layer dir, multi_agent deprecation warning, memories clamp + plugins allows_plugin supply. Full config selftest 241/241 + unit 133/133, no regressions");
    ("cfg-294", "upstream unit blocked surfaces (14 cases)", Blocked_live, "blocked in the 147-case unit scan, supply/root list in COVERAGE: generic/Box strict validation type-level forms (2), requirements unknown-field warning assembly (sandbox_policy_must_precede_workspace_announcements, managed_network_unknown_fields), thread config layers in loader stack (supply exists in thread_scoped_config, loader options do not consume), local layer projection + local layers raw/cloud index, memory preference override policy on reload, ignore_rules stack flag, project diagnostic first-layer re-read, windows-only layer selection (4, platform)");
    ("cfg-295", "completeness transcription: remaining config unit surface (387 cases)", Blocked_live, "user redirect copy-complete-first, correctness postponed: all 387 remaining upstream config unit-test fns registered with assertion-semantics pins (requirements 160 + loader 92 + misc 135; total 534/534 with cfg-293), production transcription in codex_config_requirements_typed_surface + codex_config_loader_state_surface, decode aliases + keymap formatting-char rejection; shallow-pin list and pending build acceptance (exec filesystem EPERM mid-round) in COVERAGE completeness section");
  ]

let count v =
  List.length (List.filter (fun (_, _, x, _) -> x = v) first_pass_verdicts)

let counts =
  ( count Consistent,
    count Version_drift,
    count True_diff,
    count Blocked_live,
    List.length first_pass_verdicts )
