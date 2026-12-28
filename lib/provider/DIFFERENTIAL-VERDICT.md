# T4 provider differential loop pass 1 — verdict registry (2026-12-23)

## Fix round 15 + pass 16 acceptance (2026-12-24, provider partition only)

Frozen list from pass 15: the 4 true differences #8/#153
(root render/gates) and #28/#53 (TLS fingerprint); no root
consumption of codex_exec_root_supply landed at a920e208,
so no flip is proposed for them (需 root 接线，不提前翻).
Counts: total 174 (172), 一致 113 (111), 真不同 4 (4, net 0),
版本漂移 18, blocked-live 39. No flip to or from 真不同;
regression review of previously-flipped 一致 entries:
0 regressions (一致 -> 真不同 回退 0; hi/err401 counts and
exit codes re-verified, hi input shape oracle-identical).
New: #173 (include-instruction gates supply, 一致), #174
(personality + model_instructions_file supply, 一致).
Three numbers: new findings 3 clusters (include gates,
personality-none strip, instructions file; severity low,
request-shape only), source = new coverage 3 / recurrence
0, same-root recurrence: root-supply cluster #8/#153 now
7 rounds (provider supply complete, root render pending),
TLS #28/#53 7 rounds (environment-bound). Drift check: no
new drift; persnoneknown base length differs by the
registered source-newer template (#162), section strip
itself matches oracle. Build: provider selftest 178 checks
pass (1 new); main.exe built in shared tree (other-track
WIP present, provider diff only 4 files). Mock pass 16
(evidence ~/.cache/occx-provider-r15-pass16, env-key mock
provider): baseline occx pinned failing on noperm/noenv/
noskill/alloff/noenvtime/persnoneknown/instrfile against
oracle captures, then all 12 scenarios (hi, noperm, noenv,
noskill, alloff, noenvtime, persnoneknown, persnone,
instrfile, instrfileboth, tierbogus, tierdefault) match
oracle input shape + service_tier omission; err401 6 req
exit 1 as oracle. Remaining stdout diffs are the
root-render items under #153 (warning items, bare final
error line, instructions-file error print).

- Include-instruction gates (codex_user_config_defaults
  readers + codex_responses default_prefix_items, config
  mod.rs include_* / world_state.rs sections):
  include_permissions_instructions=false drops the
  permissions part, [skills] include_instructions=false
  drops the skills catalog part,
  include_environment_context=false drops the environment
  item, include_environment_context_time=false drops
  current_date + timezone together, and a second developer
  message with no parts left is omitted entirely (alloff).
  include_apps/collaboration_mode gates are oracle no-ops
  on the exec default surface and match. Shared-layer
  consumers verified: assemble_exec_request prefix only
  splices when input carries no developer item, so later
  turns (old state) are untouched; explicit root supply
  through assemble_exec_request_supplied stays verbatim.
- Personality + model_instructions_file (codex_responses
  base_instructions_for_slug): file contents trimmed and
  winning over config instructions (config mod.rs
  precedence), personality=none strips the "# Personality"
  H1 section from the known-slug catalog template only
  (unknown-slug fallback keeps it, friendly/pragmatic are
  no-ops, all oracle-pinned); strip_personality_section is
  copy-style reuse of the gateway discovery transcription
  of models-manager model_info.rs. Missing/empty file is a
  hard error upstream: supply.instructions_file_error
  carries the exact wording (failed to read ... (os error
  2) / is empty) for root to print with "Error: " prefix
  and exit nonzero before any request -- new step 0 of the
  exec root supply wiring sequence.
- TLS (#28/#53) residual re-probed: OpenSSL 3.0.13 still,
  MLKEM/pss-pss/ec_point_formats/extension-order
  fingerprint stands.
- blocked-live unchanged: no real credentials used.
- Overlap registered only: protocol/cli config resolution
  (include gates, personality, instructions file), gateway
  discovery strip_personality_section; ococ overlap
  unchanged, nothing replaced.

## Fix round 14 + pass 15 acceptance (2026-12-24, provider partition only)

Counts: total 172 (170), 一致 111 (109), 真不同 4 (4, net 0),
版本漂移 18, blocked-live 39. No flip to or from 真不同;
regression review of previously-flipped 一致 entries:
0 regressions (一致 -> 真不同 回退 0). New: #171 (agent-role
listing in spawn_agent agent_type, pinned failing in pass 13
capture, fixed, 一致), #172 (config instructions +
service_tier supply incl. unsupported-tier warning, pinned
by pass 14 unprobed list, fixed, 一致). Three numbers:
new findings 3 (agent-role listing, instructions override,
service_tier + warning; severity low, request-shape only),
source = new coverage 3 / recurrence 0, same-root
recurrence: root-supply cluster #8/#153 now 6 rounds
(provider supply complete, root render pending), TLS
#28/#53 6 rounds (environment-bound). Drift check: no new
drift; #167/#168/#170 are oracle-older （抄源新版）, not
occx-stale. Build: provider selftest 177 checks pass
(1 new); main.exe in clean 4011ee14 worktree + provider
changes only (shared-tree main build blocked by cli-track
WIP record fields, located outside provider, stopped
there). Mock pass 15 (evidence
~/.cache/occx-provider-r14-pass15, env-key mock provider):
hi/err401 counts match oracle (1/6), exit codes match;
agentrole agent_type description byte-identical to oracle;
instr first developer item "Be brief." both sides; tier
fast on unknown slug omitted both sides, tierflex sends
flex both; summary detailed, indexed web_search
{external,indexed}_web_access, agents-off drops
multi_agent_v1, knownverb effort low + verbosity high all
match oracle. Remaining stdout diffs are the root-render
items under #153 (warning items, bare final error line).

- Exec root supply single entry (new
  codex_exec_root_supply, 246 lines): supply record =
  warning_items (unsupported service tier then model
  metadata, ids incrementing from root's first item id,
  oracle tier item_0+item_1 order) + compression gate
  (enable_request_compression feature, default true) +
  unbounded-retry gate (feature default true; off for
  internal/Bedrock/post-turn) bound into retry_options;
  stream_exec_turn applies both gates; final_error_lines
  renders bare error + turn.failed; resolve_sandbox_
  identity takes explicit > CLI > project > config
  (explicit read-only now stampable); engine_frame_
  executor binds the native engine session. Consumers of
  the shared assemble/stream layer: occx/lib/codex_turn.ml
  (exec root), tui session supply/chatwidget/interactive;
  root wiring sequence is in the module header. Overlap
  registered: protocol codex_exec_turn_supply, tools
  spec_plan/multi_agents, cli/protocol config resolution;
  nothing replaced.
- Agent-role listing (codex_user_config_defaults
  agent_roles + codex_default_tool_supply
  agent_type_description, agent/role.rs
  spawn_tool_spec::build): user roles in name order then
  unshadowed built-ins default/explorer/worker verbatim,
  config_file locked-settings note for model/effort.
- Config instructions/service_tier supply
  (codex_user_config_defaults readers, codex_responses
  base override + configured/resolved_service_tier):
  instructions replaces the base developer item,
  service_tier fast/priority -> priority (fast_mode gate),
  flex verbatim, ultrafast gated, catalog filter keeps
  flex/advertised only, default omitted. Bedrock
  advertised-tier arm and model_instructions_file stay
  root supply (#153).
- TLS (#28/#53) residual re-probed: OpenSSL 3.0.13 still,
  MLKEM/pss-pss/ec_point_formats/extension-order
  fingerprint stands.
- blocked-live unchanged: no real credentials used.

## Fix round 13 + pass 14 acceptance (2026-12-24, provider partition only)

Counts: total 170 (168), 一致 109 (108), 真不同 4 (4, net 0),
版本漂移 18 (17 by recount; pass 13 header said 16),
blocked-live 39. No flip to or from 真不同; regression
review of previously-flipped 一致 entries: 0 regressions
(一致 -> 真不同 回退 0). New: #169 (config tool gates /
web_search mode / developer_instructions / reasoning +
verbosity defaults / known-slug catalog tools, discovered
as true diffs in pass 14 and fixed same round, 一致),
#170 (known-slug multi-agent version catalog, 版本漂移).
Build: provider selftest 176 checks pass (1 new); main.exe
in clean 78b76b1c worktree + provider changes only
(TMPDIR under ~/.cache; /tmp tmpfs full, other tracks'
builds OOM-killed several mock runs, retried singly).
Mock pass 14 (evidence ~/.cache/occx-t4-pass14, env-key
mock provider): hi/err401 counts match oracle (1/6), exit
codes match; new scenarios nomulti/nogoals/noweb/liveweb/
noview drop or flip exactly as oracle, effort sends
{effort:high,summary:auto}, devinstr prepends its own
developer part, approval on-request and verbosity-low on
unknown slug match oracle (no-ops), extsbx config error
stderr byte-identical, known gpt-5.5 gains apply_patch +
tool_search (byte-identical objects), web_search
search_content_types, reasoning {effort:medium} without
summary, text verbosity low, skills usage block; residual
known diffs are drift #167/#168/#170 + base/skills text
#162/#166. Extra probes (instructions/summary/indexed/
agents-off/tier/knownverb) were OOM-blocked by other
tracks' builds and remain unprobed, not verdicts.

- Config gates + model defaults supply
  (codex_user_config_defaults readers,
  codex_default_tool_supply gates,
  codex_responses resolved_reasoning_and_text +
  developer_instructions part, codex_skills_catalog
  usage block): [features] multi_agent/goals/view_image
  = false and [agents] enabled = false drop their tools,
  web_search disabled drops the hosted tool, live/indexed
  flip external_web_access (indexed stamps
  indexed_web_access), catalog apply_patch freeform /
  supports_search_tool / text_and_image insert
  apply_patch/tool_search/search_content_types, config
  model_reasoning_effort/summary/verbosity win over
  catalog defaults (unknown slug: summary auto, no
  verbosity), include_skills_usage_instructions appends
  the How-to-use-skills block. Explicit root supply
  through assemble_exec_request_supplied keeps prefix and
  tools verbatim. Overlap registered: tools track
  spec_plan/apply_patch/tool_search transcriptions,
  protocol/cli config resolution; nothing replaced.
- TLS (#28/#53) residual re-probed: OpenSSL 3.0.13 still,
  s_client has no ec point-format option; MLKEM/pss-pss/
  ec_point_formats/extension-order fingerprint stands.
- blocked-live unchanged: no real credentials used.

## Fix round 12 + pass 13 acceptance (2026-12-24, provider partition only)

Counts: total 168 (166), 一致 108, 真不同 4 (5, net -1),
版本漂移 16 (14), blocked-live 39. Flip: #1 真不同 ->
版本漂移 (request body assembly now differs from oracle
only by registered source-newer drift: base text #162,
skills description #166, tool namespace wrap #167, tool
spec text/catalog #168, client_metadata/exclude headers
#158). New: #167 (message_user/goals namespace wrap),
#168 (spawn_agent model catalog + exec_command login
description), both 版本漂移. Remaining true: #8/#153 root
render/gates, #28/#53 TLS fingerprint. Build: provider
selftest 175 checks pass (1 new); main.exe in clean
ae71e179 worktree + provider changes only (build dirs
under ~/.cache; /tmp tmpfs full again). Mock pass 13
(evidence ~/.cache/occx-t4-pass13, env-key mock provider):
hi/err401/err500 request counts match oracle (1/6/30),
exit codes match; sandbox scenarios (workspace-write,
danger-full-access, workspace-write + network + roots,
bundled-disabled) tags and permissions/environment
renders as pass 12. hi tools now exec_command,
write_stdin, message_user{request_user_input}, view_image,
multi_agent_v1 (full v1 specs), goals{get,create,update},
web_search vs oracle flat request_user_input + flat goals
(#167); every inner tool object byte-identical to oracle
except spawn_agent description model list (#168) and
exec_command login description (#168). norui scenario
([tools.experimental_request_user_input] enabled = false)
drops request_user_input both sides; agentrole scenario
exposes spawn_agent agent_type both sides (role listing
text root supply).

- Default tool-set supply (new codex_default_tool_supply,
  585 lines): assemble_exec_request completes the exec
  default tool array in place -- inserts request_user_input
  (message_user namespace, Plan-mode description, config
  opt-out and default_mode_request_user_input feature read
  via codex_user_config_defaults) after write_stdin when
  absent, rewrites multi_agent_v1 close/resume/send_input/
  spawn/wait to the full multi_agents_spec.rs v1 specs
  (spawn description with picker-visible bundled-catalog
  model overrides in priority order, agent_type only when
  [agents.*] roles configured), reorders goals to
  get/create/update. Non-exec surfaces and explicit root
  supply (assemble_exec_request_supplied) untouched.
  Overlap registered: tools track spec_plan/multi_agents/
  request_user_input transcriptions (abbreviated specs);
  nothing replaced.
- TLS (#28/#53) residual re-probed: OpenSSL 3.0.13 still,
  no MLKEM; SSL_CONF PointFormats = uncompressed is
  silently ignored (ec_point_formats stays 03 00 01 02 vs
  oracle 01 00, capture ~/.cache/occx-t4-tmp13), extension
  order and rsa-pss-pss trio unchanged. Fingerprint
  residual stands.
- blocked-live unchanged: no real credentials used.

## Fix round 11 + pass 12 acceptance (2026-12-24, provider partition only)

Counts: total 166, 一致 108, 真不同 5 (5, net 0),
版本漂移 14 (13), blocked-live 39. No flip: the five
remaining (#1, #8, #28, #53, #153) narrowed again; the
developer prefix and sandbox tags now match oracle in
every config scenario probed, leaving tool set, warning
render, and TLS fingerprint as the residuals. New: #166
(system skills set/description source-newer, 版本漂移).
Build: provider selftest 174 checks pass (1 new, 1
updated); main.exe in clean 9d95a25a worktree + provider
changes only (build dirs under ~/.cache: /tmp tmpfs was
full with other tracks' build dirs, so the requested
/tmp/occx-build-provider could not be used). Mock pass 12
(evidence ~/.cache/occx-t4-pass12, env-key mock provider):
hi/err401/err500 request counts match oracle (1/6/30),
exit codes match. hi input now developer base + developer
[skills + permissions] + user environment + user on both
sides; permissions and environment parts byte-identical
modulo cwd path, skills part lists the same four system
skills (openai-docs description source-newer, #166),
tools 6 vs 9, base text drift #162. Sandbox config
scenarios: workspace-write, danger-full-access, and
workspace-write + network_access + writable_roots all
stamp oracle-identical sandbox/sandbox_mode tags with
byte-identical permissions/environment renders (danger
approval arm #165 excepted); [skills.bundled] enabled =
false drops the skills part and installs nothing, both
sides. TLS capture: cipher suite order now identical to
oracle; extension set identical, residual MLKEM
group/key-share, rsa-pss-pss sigalg trio, ec_point_formats
value, extension order.

- System skills installation in discovery (new
  codex_system_skills_installer + 7 per-skill asset
  modules, copy-style reuse of the appserver track
  installer/assets at 52baeae, same sha256 marker
  fingerprint so either track's install satisfies the
  other's marker): codex_skills_catalog discover installs
  into $CODEX_HOME/skills/.system before scanning, as
  upstream ensure_system_skills_installed runs inside the
  host skills load path; [skills.bundled] enabled = false
  skips install and drops the System root. Skills with
  agents/openai.yaml allow_implicit_invocation: false
  (review-agent, create-statusline,
  match-settings-to-the-task) stay out of the catalog.
  Plain hi now carries the skills part. Overlap
  registered: appserver installer/assets, protocol
  skills_instructions parsing; nothing replaced.
- Config sandbox default supply (new
  codex_user_config_defaults, small TOML subset reader
  for $CODEX_HOME/config.toml): assemble_exec_request
  stamps config sandbox_mode (+ workspace-write
  network_access) when root left the identity at default
  seccomp/read-only tags; explicit non-default root mode
  wins, explicit read-only over a configured mode and
  project config/trust/CLI overrides remain root supply
  through assemble_exec_request_supplied. Permissions
  writable roots expand cwd + /tmp + $TMPDIR + configured
  roots; environment workspace_roots/write entries/
  protected children include configured roots. Overlap
  registered: protocol/cli full config resolution;
  nothing replaced.
- Context window id fallback is UUIDv7-shaped
  (codex_encoding_utilities uuid_v7), matching oracle
  turn-metadata id shape.
- TLS (#28/#53): TLS 1.2 cipher order corrected to
  oracle ECDSA-then-RSA suites (c02c c02b cca9 c030 c02f
  cca8); RSA-PSS-PSS sigalg spellings probed, OpenSSL 3.0
  SSL_CONF rejects them. Residual fingerprint stands.
- blocked-live unchanged: no real credentials used.

## Fix round 10 + pass 11 acceptance (2026-12-24, provider partition only)

Counts: total 165, 一致 108, 真不同 5 (5, net 0),
版本漂移 13, blocked-live 39. No flip: the five remaining
(#1, #8, #28, #53, #153) narrowed again. No new entries.
Build: provider selftest 173 checks pass (1 new); main.exe
in clean fc540bd5 worktree + provider changes only (shared
tree build blocked by tools/cli WIP outside provider).
Mock pass 11 (evidence ~/.cache/occx-t4-pass11, env-key
mock provider): hi/err401/err500 request counts match
oracle (1/6/30), exit codes match. Skills probe (project
.codex + $CODEX_HOME/skills + ~/.agents + repo .agents
skills planted both sides): occx skills part renders the
four planted skills with oracle-identical intro, root
alias order (r0 project, r1 codex-home, r2 ~/.agents,
r3 repo .agents) and scope/name ordering (repo proj,
repo, user agent, user my); oracle additionally lists the
four system skills from its installed .system cache (r3,
shifting repo .agents to r4) because occx exec startup
does not call install_system_skills (appserver track
carries the installer; root call pending, #153). Plain hi
therefore still lacks the skills part entirely (no skills
discovered, no .system installed) and tools stay 6 vs 9.

- Skills catalog default supply (new codex_skills_catalog,
  353 lines): host discovery in upstream alias order
  (cwd .codex/skills Repo, $CODEX_HOME/skills User,
  ~/.agents/skills User, $CODEX_HOME/skills/.system System,
  repo .agents/skills Repo walking cwd ancestors to the
  nearest .git marker, cwd-only without one), recursive
  scan to depth 6 skipping hidden dirs, SKILL.md
  frontmatter name/description (quoted and folded/literal
  block scalars; missing description rejects, missing name
  falls back to folder), same-path dedup first-root-wins.
  HostAliases render: aliases only for roots contributing
  a skill, entries ordered scope System<Admin<Repo<User
  then name then path. assemble_exec_request splices the
  skills part ahead of permissions in the same developer
  message (oracle part order). Residual root: system
  skills installation call, plugin/cloud/executor skills,
  [[skills.config]] overrides, budget truncation.
  Overlap registered: protocol track carries
  skills_instructions section parsing; nothing replaced.
- TLS (#28/#53) unchanged: VM OpenSSL still 3.0.13, no
  MLKEM; fingerprint residual stands.
- blocked-live unchanged: no real credentials used.

## Fix round 9 + pass 10 acceptance (2026-12-24, provider partition only)

Counts: total 165, 一致 108, 真不同 5 (5, net 0),
版本漂移 13 (12), blocked-live 39. No flip: the five
remaining (#1, #8, #28, #53, #153) narrowed again.
New: #165 (danger-full-access approval text arm is
source-newer, 版本漂移). Build: provider selftest 172
checks pass (1 new, 1 updated); main.exe built in shared
tree at 30d23212 + provider changes (other tracks' WIP
present in tree during build; exec hi path unaffected).
Mock pass 10 (evidence ~/.cache/occx-t4-pass10, env-key
mock provider): hi/err401/err500 request counts match
oracle (1/6/30), exit codes match. hi input now developer
base + developer permissions + user environment + user,
matching oracle item order; permissions text byte-identical
(341 chars), environment text identical modulo cwd path
(475 vs 479 = occx/oracle dir name). Remaining hi diff:
developer skills content part, tools 6 vs 9, base text
drift (#162). Sandbox config scenarios: workspace-write /
danger-full-access oracle tags seccomp/workspace-write and
none/danger-full-access with matching permissions/environment
renders; occx still default seccomp/read-only everywhere
(root with_sandbox_mode call pending, #153) — that one
call now also flips the permissions/environment renders,
since both derive from the identity sandbox_mode.

- Default prefix supply completed (codex_responses):
  assemble_exec_request splices base + permissions
  developer items and the environment user item when input
  has no developer message (environment skipped if already
  present, never duplicated on later rounds).
  permissions_instructions_text transcribes
  prompts/templates/permissions sandbox_mode templates +
  approval never (danger arm per 52baeae, #165);
  workspace-write lists sorted writable roots cwd + /tmp.
  environment_context_text renders cwd/shell ($SHELL
  basename, bash fallback)/current_date/timezone (TZ env
  else /etc/localtime zoneinfo target) + filesystem
  workspace_roots/permission_profile per mode (read-only
  :root read; workspace-write cwd/:slash_tmp/:tmpdir write
  + .git/.agents/.codex/.aws read children; danger disabled
  unrestricted; external). Public for root supply.
  Residual root: skills item, configured writable roots /
  network access / approval policy, multi-environment,
  full tool set, warning render, sandbox override call.
  Overlap registered: protocol track carries full
  permissions composition; this is the exec-default subset.
- blocked-live unchanged: no real credentials used.

## Fix round 8 + pass 9 acceptance (2026-12-24, provider partition only)

Counts: total 164, 一致 108 (107), 真不同 5 (5, net 0),
版本漂移 12, blocked-live 39. No flip to or from 真不同:
the five remaining (#1, #8, #28, #53, #153) narrowed again
but keep root-supply (skills/permissions/environment input,
tool set, non-default sandbox override, warning render) or
TLS-fingerprint residuals provider work cannot close
honestly. New: #164 (socks proxy schemes unsupported
upstream, sqrequest fallback would have dialed them;
fixed, 一致). Build: provider selftest 171 checks pass
(2 new); main.exe in clean 901db8ff worktree + provider
changes only (/tmp full, build dir ~/.cache). Mock pass 9
(evidence ~/.cache/occx-t4-pass9, env-key mock provider):
hi/400/401/429/429+Retry-After/429-usage/500/SSE-error/
SSE-incomplete request counts match oracle
(1/1/6/1/6/1/30/6/6); hi now developer base instructions
+ user (was user-only), sandbox seccomp/read-only present
matching oracle default; remaining hi diff is developer
skills/permissions + user environment items, tools 6 vs 9,
base text drift (#162). Extra pass 9: socks5/socks5h-cred/
socks4 both sides waiting-for-network, proxy never dialed,
0 requests in 60s; socks:// both direct success;
sandbox_mode workspace-write/danger-full-access oracle
tags seccomp/workspace-write and none/danger-full-access
vs occx default seccomp/read-only (root override pending,
#153); known model gpt-5.5 developer template supplied
from bundled catalog both sides (length drift only).

- Sandbox/developer supply defaults (codex_responses):
  exec_identity carries SandboxMode::default tags
  (seccomp/read-only, Linux platform sandbox) like its
  thread_source/turn_trigger defaults; root overwrites via
  with_sandbox_mode/with_sandbox_tags for configured,
  trusted-project, or CLI modes. assemble_exec_request
  splices the base-instructions developer item first when
  input has no developer message (catalog template for
  known slugs, bundled fallback #162 for unknown; never
  duplicated on later rounds); new
  assemble_exec_request_supplied takes explicit
  prefix_items verbatim for root (config override,
  skills/permissions/environment in injection order).
- Socks proxies (#164): upstream reqwest has no socks
  feature (http-client/Cargo.toml) and tungstenite rejects
  socks schemes, so socks4/socks5/socks5h env proxies are
  a connect failure with the proxy never dialed; bare
  socks:// drops to direct. Native route now models
  Unsupported_proxy for http/https/ws/wss instead of
  falling back to sqrequest (Bun would dial socks);
  pass 9 oracle/occx behaviour identical above.
- blocked-live unchanged: no real credentials used; socks
  and sandbox surfaces are local mock verification only.

## Fix round 7 + pass 8 acceptance (2026-12-24, provider partition only)

Counts: total 163, 一致 107 (106), 真不同 5 (5, net 0),
版本漂移 12 (11), blocked-live 39. No flip to or from
真不同: the five remaining (#1, #8, #28, #53, #153) all
narrowed but keep a root-supply or TLS-fingerprint residual
that provider-side work cannot close honestly. New: #162
(bundled fallback base-instructions asset missing, supplied;
oracle text predates source sections, 版本漂移), #163
(proxy CONNECT 407 cadence doubled by h2 downgrade retry,
fixed, 一致). Build: provider selftest 169 checks pass
(3 new); main.exe in clean 039c2599 worktree + provider
changes only. Mock pass 8 (evidence ~/.cache/occx-t4-pass8,
env-key mock provider): hi/400/401/429/429+Retry-After/
429-usage/500/SSE-error/SSE-incomplete request counts match
oracle (1/1/6/1/6/1/30/6/6), final wording byte-identical;
hi still user-only input, 6 tools, sandbox/sandbox_mode
absent (root supply, #153) vs oracle developer+developer+
user+user, 9 tools, seccomp/read-only.

- Proxy CONNECT completed (codex_native_http): CONNECT is
  spoken natively in oracle shape (CONNECT authority
  HTTP/1.1 / Host / Proxy-Authorization, percent-decoded
  credentials, no secret in helper argv) through http
  proxies and inside a TLS channel to https proxies; the
  origin openssl helper dials a loopback relay pumped into
  the tunnel, keeping origin SNI/verification. http targets
  tunnel through https proxies as reqwest does. Local
  harness (self-signed CA, mock SSE): https via http-proxy
  credentialled, https via https-proxy credentialled, http
  via https-proxy, https via http-proxy all complete;
  refusing proxy = 5 CONNECT + waiting-for-network per
  round, matching oracle 407 capture cadence (#163).
  Websocket dialer shares it: ws/wss via https-proxy
  credentialled and wss via http-proxy credentialled echo
  locally; ws 407 wording "HTTP CONNECT failed with status
  407". Socks proxies still fall back to sqrequest.
  ococ overlap registered, not replaced: sqrequest carries
  Bun-shaped proxying for ococ; codex shape is reqwest's.
- TLS ClientHello shaped closer to oracle rustls (pass 8
  captures both): ciphersuite order AES256/AES128/CHACHA,
  sigalgs oracle order (10 of 13; rsa-pss-pss trio has no
  OpenSSL 3.0 spelling), -no_etm drops encrypt_then_mac,
  -status adds status_request. Residual #28/#53: oracle
  offers X25519MLKEM768 key share (1216B) and groups
  [MLKEM768, X25519, P-256, P-384]; OpenSSL 3.0.13 has no
  MLKEM, extension order and ec_point_formats differ, TLS
  1.2 cipher order regroups ECDSA before RSA.
- Root supply expanded, still pending flip (#153):
  Codex_responses.with_sandbox_mode stamps sandbox tags
  from the config mode string in one call (read-only ->
  seccomp/read-only, oracle default; workspace-write,
  danger-full-access, external-sandbox; unknown stamps
  nothing); Codex_instructions.instruction_prefix_items
  resolves base instructions and builds developer/user
  prefix items in one call; bundled fallback template
  (new codex_base_instructions_data, verbatim upstream
  models-manager/prompt.md) backs unknown slugs via
  model_info_from_slug_bundled / construct_model_info_bundled
  (#162). Remaining root: call with_sandbox_mode from
  config profile, prepend instruction prefix + skills/
  environment items, full tool set, model-metadata warning
  item render, final error event, compression gate
  pass-through, unbounded-retry gate inputs, engine-session
  binding.
- blocked-live local deepening: proxy/WS/TLS surfaces above
  are local mock verification only, not real-login or live
  service verification; blocked count unchanged.

## Fix round 6 + pass 7 acceptance (2026-12-24, provider partition only)

Counts: total 161, 一致 106 (100), 真不同 5 (10, net -5),
版本漂移 11 (10), blocked-live 39. Flips to 一致: #140,
#141, #144, #151, #157. New: #160 (SIGPIPE on dead helper,
found+fixed this round, 一致), #161 (CODEX_CA_CERTIFICATE
honoured for custom providers, oracle predates it, 版本漂移).
No flip to 真不同. Build: provider selftest 166 checks pass
(5 new); main.exe in clean a0fd191e worktree + provider
changes only. Mock pass 7 (evidence ~/.cache/occx-t4-pass7,
env-key mock provider): hi/400/401/429/429+Retry-After/
429-usage/500/SSE-error/SSE-incomplete request counts match
oracle (1/1/6/1/6/1/30/6/6), wording byte-identical modulo
root-owned warning item (#8) + final error event (#153) and
oracle partial-item rendering on incomplete; hi header
order oracle-identical modulo source-newer exclude headers
(#158), UA identical. HTTPS local TLS capture (self-signed
CA via CODEX_CA_CERTIFICATE, occx only; oracle rejects the
CA, #161): ALPN h2 negotiated, preface/SETTINGS/WINDOW_UPDATE/
HEADERS/DATA captured, SSE completes; ALPN http/1.1 head
order/casing oracle-shaped; http proxy absolute-form and
https CONNECT both complete; cert failure without CA =
"waiting for network (Connection failed: error sending
request)" as oracle. WS local server: native handshake head
(host/connection/upgrade/version/key/caller/openai-beta),
response.create frame, event sequence to completed.

- Native engine completed (codex_native_http extended,
  codex_http2_codec extracted verbatim from root wiring
  section 5, new codex_http2_engine): https through system
  openssl s_client (SNI, hostname/IP verify, CODEX_CA/
  SSL_CERT_FILE/SSL_CERT_DIR trust, TLS1.2 floor,
  rustls-shaped cipher/curve offer, ALPN [h2; http/1.1],
  CONNECT via http proxy, mTLS client identity -cert/-key),
  h2 session (preface, SETTINGS, HPACK+Huffman dynamic
  table, flow control both directions, CONTINUATION,
  trailers, PING ack, GOAWAY/RST mapping) when the server
  SETTINGS frame speaks first, one http/1.1-only downgrade
  retry on pre-head https failure; http proxy absolute-form
  + Proxy-Authorization; redirects native across schemes.
  Fallback sqrequest: userinfo URLs, https/socks proxies,
  credentialled https/wss proxies (no secret in argv),
  https without openssl. Residual #28: TLS ClientHello
  fingerprint openssl vs rustls, CONNECT head openssl
  shape (HTTP/1.0 Proxy-Connection), 250ms ALPN peek on
  http/1.1-only https servers.
- Native websocket dial (new codex_websocket_client):
  ws socket / wss openssl channel, http proxy CONNECT with
  upstream 407 wording, tungstenite-shaped upgrade head,
  accept-key validation, masked frames, fragmentation,
  ping/pong, close codes; responses websocket uses it
  first, sqrequest --ws fallback where inapplicable.
  Residual #53: wss TLS fingerprint openssl vs rustls,
  https-proxy dial fallback, Windows 407 curl-auth arm
  platform-out.
- Engine capability session (new codex_engine_session):
  monotonic (/proc/uptime) deadline wheel executor thread
  (arm/disarm/expiry order verified), native capability
  set (all four), frame admission + execution through the
  native transport with timeout armed, identity-on-http
  refusal wording, outcome NDJSON lines. sqrequest
  subprocess itself still speaks none of the four; root
  binding of the session remains #153 supply.
- SIGPIPE (#160): writing to a dead openssl helper killed
  the process (exit 141) on cert failure; native/WS entry
  now ignores SIGPIPE and pre-head https write failure
  classifies Connection (waiting-for-network), plain-http
  drop stays Network (pass 6 parity kept).
- Root supply pending flip (#153): with_sandbox_tags call
  from config profile (sandbox/sandbox_mode still absent
  in pass 7 hi), developer input items + full tool set
  (occx 6 tools/user-only vs oracle 9/developer+user),
  model-metadata warning item render, final error event,
  compression gate pass-through, unbounded-retry gate
  inputs, engine-session binding.

## Fix round 5 + pass 6 acceptance (2026-12-24, provider partition only)

Counts: total 159, 一致 100 (97), 真不同 10 (11, net -1),
版本漂移 10 (11), blocked-live 39. Flips: #7 真不同->一致,
#155 版本漂移->一致. New: #159 (unbounded connection
retries + transport error classification, fixed this round).
No flip to 真不同. Build: provider selftest 161 checks pass
(6 new); main.exe built in a clean 3bec1ed1 worktree with
only provider changes applied (shared tree main build blocked
by appserver-partition WIP syntax error). Mock pass 6
(evidence ~/.cache/occx-t4-pass6, env-key mock provider):
hi/400/401/403/408/409/429/429+Retry-After/429-usage/500/
503/SSE-error/SSE-incomplete/drop all match oracle request
counts (1/1/6/6/6/6/1/6/1/30/30/6/6/30) and error wording;
remaining event diffs are root-owned (model-metadata warning
item #8, final error event, stdin notice wording). hi wire:
header order/casing now oracle-identical modulo the two
source-newer exclude headers (#158), UA byte-identical
incl. "(codex_exec; 0.164.0-alpha.9)" suffix,
thread_source=user + turn_trigger=exec present; sandbox/
sandbox_mode still absent pending root supply (below).

- Native plain-HTTP engine (new codex_native_http.ml):
  hyper-shaped request head (caller order/casing, host then
  content-length, nothing synthesized), chunked/length/
  close framing, reqwest redirect policy (301/302/303/307/
  308, 10 hops, sensitive-header strip, Referer), idle
  deadline. https/proxied/userinfo URLs keep sqrequest;
  redirect hops leaving plain HTTP hand back to sqrequest.
  Transport canonicalizes Responses header order to upstream
  construction (provider, exclude, beta, turn-state, window,
  turn-metadata, session, accept, content-type, authorization,
  originator, user-agent) with HeaderMap dedupe. #157 narrows
  to https/proxied wire shape.
- Originator/UA residuals: exec/TUI set_default_originator
  supplies the app-server initialize UA suffix;
  initialize_client_identity exact two-step form
  (non-originating names mutate nothing, suffix overwritten
  even when originator already set); HeaderValue validity
  http-crate semantics (empty valid, DEL invalid);
  is_first_party_chat_originator; terminal-detection token
  full env table (tmux fall-through, Ghostty/WezTerm/iTerm/
  kitty/Alacritty/Konsole/GNOME/VTE/WT probes, whitespace
  rules, sanitize charset) cached; os_info via lsb_release
  Distributor ID/Release with /etc/os-release fallback,
  cached, numeric-release semver normalization only.
- exec_identity defaults thread_source=user,
  turn_trigger=exec; sandbox_tags/with_sandbox_tags supply
  (core sandbox_tags.rs mapping incl.
  should_require_platform_sandbox) for root to stamp from
  config profile.
- Retry residuals (#159): transport error classification
  Connection (is_connect -> ConnectionFailed "error sending
  request") vs Network (-> Stream "stream disconnected
  before completion: error sending request", drop-verified);
  inner request retry covers connection/network/timeout
  pre-head; unbounded connection retries
  (Feature::UnboundedConnectionRetries default on): outer
  "Reconnecting... waiting for network (...)" on a 5s->60s
  ladder without consuming stream_max_retries, shared by
  plain and unauthorized-recovery loops; root disables via
  options.unbounded_connection_retries for internal
  sessions/Bedrock/post-turn compaction.
- Root supply pending flip (#153): with_sandbox_tags call
  from config permission profile (sandbox/sandbox_mode),
  developer input items + full tool set, model-metadata
  warning item render, final error event, compression gate
  pass-through, unbounded-retry gate inputs.

## Fix round 4 + pass 5 acceptance (2026-12-24, provider partition only)

Counts: total 158, 一致 97 (91), 真不同 11 (17, net -6),
版本漂移 11, blocked-live 39. Flips to 一致: #37, #39, #43,
#86, #95, #100. No new entries; no flip to 真不同.
Build: provider library + selftest OK (155 checks, 10 new;
separate --build-dir ~/.cache/occx-build-t4r4). occx/bin/main.exe
build currently blocked by tools/root WIP outside provider
(codex_tools_runtime record field), so mock pass 5 ran the
22:16 main.exe that already contains this round's provider
identity defaults. Mock SSE (evidence ~/.cache/occx-t4-pass5):
occx hi 1 req exit 0, err401 6 req, err500 30 req; oracle hi
1 req. Turn-metadata now matches oracle on agent_name=/root,
distinct context_window_id, auto_review_enabled=false,
node_repl flags false, analytics_enabled=true,
turn_started_at_unix_ms present, extra model=gpt-mock.
Remaining root supply (#153): thread_source=user,
turn_trigger=exec, sandbox/sandbox_mode, UA suffix
(codex_exec; version), developer input items, tools 4 vs
oracle 9, model-metadata warning item (provider supply
byte-matches oracle item_0), final error event.
Reference-decoder verification (dump hook
OCCX_PROVIDER_DUMP_DIR, evidence ~/.cache/occx-t4r4-dump):
system unzstd decodes zstd_compress_full frames byte-exact
(json 27390->979, mixed 352170->72475, random stored-class,
empty); streaming flush payload byte-exact (frame left
unfinished as upstream, unzstd reports premature end after
full payload); rollouts.tar.gz members via tarfile
(rollout-a.jsonl, custom-rollout-1.jsonl, images.db);
feedback.zip via zipfile (report.json,
attachments/0000|0001/same.log, manifest.json, deflate).

- #43/#86 FIXED: full zstd encoder activated
  (Codex_zstd_fse.zstd_compress_full: sequence blocks +
  Huffman literals, repeat offsets/weights carried across
  blocks; content checksum corrected to low-32 XXH64 after
  libzstd rejection of the >>11 spelling). Transport
  compression encoding (content-encoding: zstd, caller-set
  conflict is the upstream preparation error) +
  responses_request_compression gate predicate
  (enable && codex-backend auth && OpenAI provider); root
  passes the gate result. WS stream encoder (level -7 class,
  windowLog 20, flush per message, fresh on reconnect) bound
  in message-board remote client with TX stats.
- #37 FIXED: rollout archive packing transcribed
  (rollout_archive.rs: GNU tar mode 0600 mtime 0, gzip,
  custom-rollout-{n}.jsonl renaming, optional-images retry
  ladder, budget framing) + local feedback ZIP export
  (archive.rs: report/attachments/{index:04}/manifest,
  128-attachment and byte budgets, optional omission note,
  no-clobber atomic publish, already-exists wording).
- #39 FIXED: prost unknown-field retention asymmetry
  executable (typed re-encode drops unknown tags, declaration
  order, canonical spellings; raw envelopes verbatim).
- #95 FIXED: cached-str packed inline atoms (<=7 bytes,
  tag/length/data u64 layout), shared dynamic storage,
  packed-word hash/equality, Rust escape_debug Debug.
- #100 FIXED: blocking LRU real Mutex guard
  (blc_blocking_lock/blc_guard_release), factory under guard
  for get_or_insert_with, Arc<OnceLock> get_or_init with
  condition wait outside the cache lock.
- #1/#153 provider supply: turn-metadata payload completed
  to upstream declaration order (guardian flag, fork/parent/
  root, sampling/predecessor lineage, workspaces,
  tool_namespaces_info header-vs-client_metadata split,
  compaction), 8096-byte bound with predecessor/sampling
  drop order and whole-URL workspace fitting; exec_identity
  defaults (agent /root, own context_window_id, execution
  booleans, turn stamp, analytics on); assemble_exec_request
  stamps extra model/reasoning_effort.
- #8 provider supply: model-metadata warning message/event
  JSON + synthetic-origin predicate; root renders the item.

## Fix round 3 + pass 4 acceptance (2026-12-24, provider partition only)

Counts: total 158 (was 157), 一致 91 (85), 真不同 17 (26, net -9),
版本漂移 11 (10), blocked-live 39 (36). Flips to 一致: #6, #97,
#129, #134, #150, #154. Reclassified 真不同 -> blocked-live
(root wiring landed, live surface remains): #10, #12, #13.
New: #158 (client_metadata originator + x-codex-exclude headers
are source-52baeae-correct, oracle predates them). No flip to
真不同. Build: dune build occx/bin/main.exe + provider
selftest OK (all self-checks passed, 3 new checks).
Mock SSE pass 4 (evidence ~/.cache/occx-t4-pass4, env-key mock
provider, no real credentials): hi 1 req both, exit 0, identical
message/usage; originator codex_exec on wire; beta/window/
turn-metadata/session/thread/client-request headers present;
client_metadata + prompt_cache_key present; reasoning
summary=auto. err401 6 req both, Reconnecting 1/5..5/5 wording
byte-identical; err429 1 req both, wording identical;
err500 30 req both; sse_error 6 req both, wording identical;
partial_then_ok 2 req both, partial text not duplicated
(accumulator reset verified), Reconnecting 1/5 identical.
login status/logout match oracle (stderr + exit codes);
debug models wired (catalog is source-newer, cf. #88).
Remaining exec diffs are root identity completeness (#153):
UA suffix absent, agent_name empty (oracle /root),
context_window_id = thread_id, turn-metadata optional fields
unset, developer input items + 9 tools (occx 5) from
session/tools tracks, model-metadata warning item absent,
final error event before turn.failed absent (exec rendering).

- #97 FIXED: fuzzy_match fold binds full Unicode tables
  (Codex_unicode_case_folding.fold_codepoint); Deseret/micro
  sign corners in selftest. Unicode 15.0.0 pin stays #108.
- #129 FIXED: PDEATHSIG armed pre-exec via python3 prctl shim
  exec'ing the backend in place (same pid; verified child
  dies with parent); PATH pre-check keeps NotFound silent;
  direct spawn fallback when python3 absent.
- #134/#150 FIXED: OTLP proto3 JSON enum tables
  (severity/kind/status/temporality) + enum_of_json accepting
  numeric and name spellings; encode stays numeric (SDK
  struct serialization); pairing note cleared.
- #6/#154 acceptance flips: root on_retry landed; counts,
  Reconnecting wording and partial-reset match oracle.
- #10/#12/#13: root wiring verified (login status/logout
  match oracle; recovery routed when stored ChatGPT auth);
  live IdP/keyring/stored-auth surfaces blocked (no creds).

## Fix round 2 + pass 3 acceptance (2026-12-24, provider partition only)

Counts: total 157 (was 156), 一致 85 (81), 真不同 26 (29, net -3),
版本漂移 10, blocked-live 36. Flips to 一致: #16, #52, #121, #156.
New: #157 (sqrequest wire header order/casing). No flip to 真不同;
no blocked change. Build: dune build occx/bin/main.exe OK
(--build-dir ~/.cache/occx-build-t4, TMPDIR=~/.cache/tmp; one
transient failure was cli-partition WIP, not provider);
provider selftest all pass incl. 5 new checks. Mock SSE pass 3
(ports 18411-18416, evidence /tmp/occx-t4-pass3): occx hi 1 req
exit 0 identical message/usage; err401 6 req, err429 6 req
(oracle err429 also 6, wording byte-identical "exceeded retry
limit, last status: 429 Too Many Requests, request id: ..."),
err500 30 req, sse_error 6 req wording identical to oracle.
Remaining exec diffs are root wiring (#153): originator still
codex_cli_rs (not codex_exec), no client_metadata, 1 tool,
no Reconnecting events, no model-metadata warning item.

- #156 FIXED: usage-limit Display all arms (limit_name /
  workspace reached-type / promo / plan), bridge stamps
  snapshot+reached-type+promo from headers, gateway spend
  limit carries filtered snapshot, plan spellings corrected
  prolite/promax (was pro_lite/pro_max, never matched).
  RefreshTokenFailed no longer maps to Fatal (no prefix).
- #16 FIXED: pretty JSON byte-matches serde_json (spacing,
  ryu-shortest float respelling incl. parsed "1e2"->100.0);
  J.float shortest round-trip (1.0 not 1, 0.1 not
  0.10000000000000001); duplicate keys last-wins (serde Value).
- #121 FIXED: history append/lookup/batch lock is flock(2)
  via flock(1) helper holder (lockf fallback only when
  flock(1) absent); selftest proves exclusion vs flock holder.
- #52 FIXED: JWT segments strict unpadded base64url,
  duplicate known header/claims fields rejected; all decode
  failures still collapse to "invalid websocket jwt".
- Request assembly: turn-metadata payload gains optional
  fields (thread_source/turn_trigger/sandbox/sandbox_mode/
  auto_review/node_repl x2/turn_started_at/analytics/extra
  flattened sorted) in upstream declaration order, ASCII
  JSON; exec_identity constructor with defaults.
- Headers: compat order beta/window/turn-metadata,
  x-codex-exclude-stream-fields provider default added,
  accept before content-type, caller accept/content-type not
  duplicated. Wire order/casing still sqrequest's (#157).
  UA arch fixed (procfs length-0 read made it "unknown").
- Retry/auth: inner request retry extracted and shared by
  unauthorized-recovery path (500 via recovery now 30 req,
  was 6); inner transport retry only pre-head (no duplicate
  partial output); retry_429/5xx/transport flags in options;
  recovery outer reconnect honours Retry-After.
- Login: Codex_auth_modes.run_login_status / run_logout
  one-call storage effects with exact lines/exit codes
  (#10/#12 now root-call only).

## Fix round 1 (2026-12-24, provider partition only)

Provider-side fixes landed in occx/lib/provider (root/bin wiring
is another partition; items that still need it stay 真不同 with
the remaining step named). Build: dune build provider selftest
OK (separate --build-dir, shared _build locked by other tracks);
selftest run: new checks pass, 2 pre-existing failures fixed
along the way (rate-limit header whitespace parse, discovery
gate expectation vs upstream).

- #4 API error wording FIXED provider-side: transport maps
  non-2xx through the api_bridge ladder to Protocol errors;
  401 = "unexpected status 401 Unauthorized: mock error 401,
  url: ..., request id: req_mock_1", 500 = high-demand line.
  codex_api_error gains unexpected_response record (url/cf-ray/
  preferred request-id/identity fields), protocol Display for
  all codex_err arms, retry_policy/retry_delay transcription.
- #3 SSE error mapping FIXED provider-side: stream failures
  surface as "stream disconnected before completion: ...".
- #6 Retry schedule FIXED provider-side: inner request retry
  (5xx/transport, max 4, 200ms base, retry_429=false) x outer
  stream reconnect (max 5, policy-gated, "Reconnecting...
  n/5 (error)" via on_retry). 500 -> 30 requests, 401/SSE -> 6,
  matching oracle counts. unauthorized_recovery path gets the
  same outer loop. Root must pass on_retry to emit the
  Reconnecting events and reset partial accumulators (#154).
- #1 Request assembly PARTIAL: default_request reasoning
  summary=auto; Codex_responses.assemble_exec_request builds
  client_metadata + prompt_cache_key + full header set from an
  exec_request_identity. Developer/context input items and the
  9-tool array remain session/tools/root-owned.
- #7 Headers PARTIAL: transport injects originator/User-Agent
  default-client headers (sqrequest Bun UA no longer leaks)
  and derives x-codex-window-id/x-codex-turn-metadata/
  x-codex-beta-features from client_metadata. Root must call
  Codex_auth.set_default_originator "codex_exec" and supply
  installation_id (Codex_auth.resolve_installation_id) via
  assemble_exec_request identity (#153).
- #13 Unauthorized recovery PARTIAL: outer reconnect wraps
  recovery; root still routes exec through plain
  Transport.stream_responses without auth recovery.
- MCP/OAuth effect: oauth_session refresh + authorization-code
  exchange effects added (Codex_oauth_session_store
  refresh_stored_token / exchange_code_and_store_with):
  gateway endpoint preset, persist, 400 invalid_grant/
  unauthorized_client/unsupported_grant_type -> login-required,
  redacted endpoint diagnostics. Tools-partition MCP items
  (329-372) still need main wiring.
- New findings: #153 root integration steps (originator,
  installation_id, assemble_exec_request, on_retry);
  #154 partial-output duplication on reconnect if root does
  not reset accumulators in on_retry; #155 UA OS version
  normalization (os-release 24.04 -> os_info 24.4.0) done
  provider-side, terminal token env-subset only;
  #156 usage-limit Display snapshot arms (limit_name/
  reached_type/promo) not carried by bridge record yet.


Head 34a5b8f7; provider registry items 1-152 of 2,758 total. Oracle: codex-cli 0.164.0-alpha.9 (/opt/hatch-image/bin/codex), which predates transcribed source baseline 52baeae — oracle/source disagreements attributable to that gap are 版本漂移, not occx defects. occx binary: existing _build/default/occx/bin/main.exe (no dune build this pass). Isolated CODEX_HOME=~/workspace/occx-scan-home/provider/{occx,oracle}, mock ports 18401-18410 (within 18401-18420), evidence captures in ~/workspace/occx-scan-home/provider/evidence/. No real credentials used or recorded; statsig key value not recorded. Verdict registration only; no semantic code changed.

## Counts

- 一致: 79
- 版本漂移: 9
- 真不同: 28
- blocked-live: 36
- total: 152

## Evidence summary

- Mock SSE replay (occx/conformance/mock_responses.py shapes, fixed-port capture variant): hi / err401 / err500 / sse_error / sse_incomplete against both binaries, exec --json, custom mock provider. occx hi exit 0 with identical agent_message+usage; request/header/error/retry diffs under items 1,3,4,6,7,13.
- Oracle surfaces: --version identical (codex-cli 0.164.0-alpha.9); login status/logout/debug models real in oracle, vertical-slice stubs in occx binary (items 8,10,12); oracle debug-models catalog 11 slugs vs source models.json 15 slugs (drift, item 88); occx models.json diff vs upstream = 0 lines.
- Source/census: 19 scope crates non-test .rs sum 231, 14 adjacent sum 180, voice-host 17 + realtime-webrtc 8 (items 145,148,152); provider .ml 95 files, 88,660 lines, STUB markers 0.
- OTLP/statsig wire goldens: source-level only this pass (encoders/decoders transcribed, precision checks registered not executed — no dune build); byte-exact vs external SDKs remains blocked-live (items 19,38,136,138,146,147).
- 一致 below means source-level consistency against 52baeae with no registered behavioural deviation, unless live evidence is cited; it does not claim live execution of unwired modules.

## True differences, density-sorted (fix order suggestion)

1. #1 Responses request body assembly — live mock: occx body 1842B, input=user only, no client_metadata, reasoning=null, tools=[exec_command]; oracle 39290B developer+user input, client_metadata, reasoning summary=auto, 9 tools. Provider modules carry assembly (codex_turn_assembly client_metadata) but bin path does not wire it
2. #7 Transport headers/auth injection — live headers: occx User-Agent Bun/1.4.4 (sqrequest), no originator/x-codex-turn-metadata/x-codex-window-id/x-codex-beta-features; oracle codex_exec UA + all four. session/thread/x-client-request-id match
3. #6 Retry/backoff schedule — live: occx 1 request on 401/500/SSE-error; oracle 6 (401/SSE) and 30 (500, inner+outer retry) requests, Reconnecting 1/5..5/5 events absent in occx exec path
4. #4 API error taxonomy/wording — live 401/500: occx 'api error 401: {raw json}'; oracle 'unexpected status 401 Unauthorized: mock error 401, url:..., request id:...' / 500 high-demand wording. codex_api_error.ml:62 wording is the gap
5. #3 SSE error/refusal mapping — live SSE error replay: occx single attempt, message 'stream error: stream closed before response.completed' (error code/message lost); oracle retries 5x with 'stream disconnected before completion: ...'
6. #13 Unauthorized recovery sequence — live 401 with env-key provider: occx no recovery/retry attempt (1 request); unauthorized-recovery module not in exec path
7. #8 Models list/refresh merge — occx 'debug models' and model-metadata fallback warning unwired in binary (vertical-slice stub, exit 1; no item_0 error event in exec --json); oracle emits warning + catalog. models.json itself byte-identical to upstream 52baeae (diff 0 lines); oracle catalog older (see drift)
8. #10 Login OAuth authorize/token exchange — occx 'login status'/'logout' binary stub exit 1 vs oracle 'Not logged in' exit 1/0; OAuth module transcribed, live IdP additionally blocked (no credentials)
9. #12 Auth storage/keyring fallback — same binary stub for login/logout; OS keyring absent in VM so keyring fallback arm unexercised
10. #28 HTTP client proxy/TLS policy — registered+source: sqrequest speaks HTTP/1.1, h2 preference degrades to h1; TLS fingerprint is sqrequest (Bun) surface, cf. item 7 UA
11. #43 Zstd request compression — registered+source: zstd encoder emits stored blocks (valid frame, no ratio); sequence+Huffman not activated, wire bytes differ from upstream level-3
12. #140 Engine capability frame admission — registered: sqrequest engine process does not speak capability frames; admission codec only
13. #151 sqrequest four-capability clearance — registered: sqrequest four-capability clearance verdicts only; engine process absent
14. #37 Sentry/feedback upload shape — registered: rollout archive packing not transcribed
15. #86 WS compression negotiation/framing — registered: WS compression zstd stream bytes engine-bound (stored blocks, cf. 43)
16. #53 Websocket client proxy dial — registered: WS dial TLS fingerprint sqrequest surface; Windows 407 arm untestable in VM
17. #52 Websocket auth upgrade gate — registered: JWT library error collapse in websocket-auth gate
18. #121 History append lock and trim — registered: history lock lockf vs upstream flock lock domain
19. #129 Linux sleep inhibitor backend fallback — registered: Linux sleep inhibitor PDEATHSIG pre-exec shim pending
20. #144 HTTP/2 settings ping goaway codec — registered: HTTP/2 codec present, HPACK in root wiring, no h2 wire engine (cf. 28)
21. #141 Timeout deadline wheel expiry — registered: timeout wheel monotonic clock injected, engine expiry absent (cf. 140)
22. #39 Cloud gRPC wire bodies — registered: prost unknown-field retention asymmetry
23. #16 Connector runtime disk cache — registered: pretty-JSON spacing of disk cache may differ (source-level)
24. #134 OTLP proto3 JSON mapping — registered: OTLP proto3 JSON enum numeric spelling
25. #150 OTLP encode/decode pairing — registered: OTLP encode/decode pairing enum numeric spelling (cf. 134)
26. #95 Cached str interning — registered: cached-str inline threshold engine-bound
27. #97 Fuzzy match indices/scores — registered: fuzzy-match full fold tables engine-bound (see also 108)
28. #100 Blocking LRU cache gate — registered: blocking LRU tokio block_in_place timing not modelled

## Per-item verdicts

| # | Surface | Verdict | Evidence / deviation |
|---|---|---|---|
| 1 | Responses request body assembly | 版本漂移 | pass13 mock: developer base + developer [skills + permissions] + user environment + user both sides, permissions byte-identical, environment identical modulo cwd, sandbox tags oracle-identical in all config scenarios; tools completed by default supply (request_user_input + full multi_agent_v1 + goals order), inner tool objects byte-identical except drift #167/#168; base/skills text drift #162/#166 |
| 2 |  Responses SSE event parsing  | 一致 | live mock SSE replay both binaries: agent_message 'Hello from mock', usage 11/3/0/5/2 identical, turn.completed; occx lacks only model-metadata warning item (item 8) |
| 3 |  SSE error/refusal mapping  | 一致 | fix round 1 provider-side: Protocol(Err_stream) Display 'stream disconnected before completion: ...' + outer reconnect x5; not live-rerun (no toolchain) |
| 4 |  API error taxonomy/wording  | 一致 | fix round 1 provider-side: api_bridge ladder + protocol Display (401 unexpected-status w/ url+request-id, 500 high-demand); selftest checks added, not live-rerun |
| 5 |  Rate-limit header parsing  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 6 | Retry/backoff schedule | 一致 | pass6 matrix: 400/429/429-usage 1 req, 401/403/408/409/429+Retry-After/SSE 6 req, 500/503/drop 30 req, wording byte-identical to oracle; connection-refused unbounded waiting-for-network ladder cf. #159 |
| 7 | Transport headers/auth injection | 一致 | pass6 hi: header order/casing oracle-identical modulo source-newer exclude headers (#158), originator/authorization/session/thread/client-request present, UA byte-identical incl. exec suffix; https wire shape remains #157 |
| 8 | Models list/refresh merge | 真不同 | pass9: debug models wired (catalog source-newer, #88); model-metadata + unsupported-service-tier warning supply byte-matches oracle item_0/item_1 (pass15 tier), root rendering still absent in pass15 hi (#153); unknown-slug fallback + known-slug catalog template spliced by assemble_exec_request (#162) |
| 9 |  Provider info/builtin providers  | 一致 | source: builtin provider registry transcribed; live exec used custom mock provider successfully both binaries |
| 10 | Login OAuth authorize/token exchange | blocked-live | pass4: login status/logout wired, match oracle stderr/exit; live IdP blocked (no credentials) |
| 11 |  Device-code login polling  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 12 | Auth storage/keyring fallback | blocked-live | pass4: storage effects wired via login/logout; keyring fallback unexercised (no OS keyring) |
| 13 | Unauthorized recovery sequence | blocked-live | root routes exec through recovery when stored ChatGPT auth; live stored-auth 401/refresh blocked (no credentials) |
| 14 |  Backend client endpoints  | blocked-live | backend endpoints need ChatGPT credentials; none available, not attempted |
| 15 |  ChatGPT connectors directory  | blocked-live | connectors directory needs ChatGPT credentials |
| 16 | Connector runtime disk cache | 一致 | fix round 2: pretty JSON byte-matches serde_json incl. float respelling; duplicate keys last-wins |
| 17 |  Connector publish/generation order  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 18 |  App tool policy evaluation  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 19 |  Statsig bootstrap/evaluation defaults  | blocked-live | statsig external SDK internals + live evaluation need service/key; wire shape transcribed, key value not recorded |
| 20 |  Statsig HTTP adapter limits  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 21 |  Cloud config bundle fetch/retry  | blocked-live | cloud-config bundle fetch needs live service/credentials |
| 22 |  Cloud config signed cache file  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 23 |  Config-server OAuth discovery  | blocked-live | config-server discovery needs live gateway/IdP |
| 24 |  Realtime websocket protocol v1/v2  | blocked-live | realtime media path (ICE/DTLS/SRTP, audio) native/helper-side; protocol transcribed |
| 25 |  Realtime call SDP exchange  | blocked-live | realtime call SDP exchange needs live service; ICE credentials volatile |
| 26 |  Voice helper frame protocol  | blocked-live | voice helper binary absent |
| 27 |  Responses websocket connector  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 28 | HTTP client proxy/TLS policy | 真不同 | pass12 capture: cipher suite order identical to oracle (TLS1.3 trio + c02c c02b cca9 c030 c02f cca8 + SCSV), extension set identical (SNI/ec_point_formats/groups/session_ticket/status/ALPN/EMS/sigalgs/versions/psk_modes/key_share), socks/CONNECT/407 matched (#163/#164); residual TLS fingerprint openssl vs rustls: no X25519MLKEM768 group/key-share (VM OpenSSL 3.0.13), rsa-pss-pss sigalg trio unspellable, ec_point_formats value, extension order |
| 29 |  Headers helper execution  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 30 |  Response debug context extraction  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 31 |  AWS/Bedrock signing chain  | blocked-live | AWS/Bedrock live credential chain (IMDS/ECS/SSO) no credentials/endpoints in VM; signing source-checked |
| 32 |  Agent identity sealed box/JWKS  | blocked-live | agent identity live registration/JWKS needs service |
| 33 |  Workload identity token exchange  | blocked-live | workload identity live token exchange needs IdP/SPIFFE socket |
| 34 |  Files upload flow  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 35 |  Images/search/memories endpoints  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 36 |  Guardian reviewer call  | 版本漂移 | guardian prompt text versioned vs oracle 0.164.0-alpha.9; live guardian call needs credentials |
| 37 | Sentry/feedback upload shape | 一致 | fix round 4: rollout tar.gz packing + feedback ZIP export transcribed, tarfile/zipfile verified; live upload blocked under feedback service surfaces |
| 38 |  OTEL export payloads  | blocked-live | OTEL byte-exactness vs external SDK pending; no collector/SDK differential run |
| 39 | Cloud gRPC wire bodies | 一致 | fix round 4: prost unknown-field retention asymmetry executable + selftest (typed drop/canonical vs raw verbatim) |
| 40 |  TCP tunnel admission/relay  | blocked-live | TCP tunnel QUIC/HTTP3 engine excluded; live gateway absent |
| 41 |  Attachment store/diagnostics  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 42 |  Direct tool timing segments  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 43 | Zstd request compression | 一致 | fix round 4: sequence+Huffman encoder reference-decoder verified (unzstd byte-exact), transport encoding + gate predicate; root passes gate result (#153) |
| 44 |  Secrets/age local store  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 45 |  Plugin fetch/materialization calls  | blocked-live | plugin archive verification/materialization is plugin track; live catalog needs credentials |
| 46 |  Gateway discovery  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 47 |  Remote control pairing/session  | blocked-live | remote-control pairing needs live service + pairing code |
| 48 |  Crate goldens (all provider-adjacent)  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 49 |  LM Studio OSS ready flow  | blocked-live | LM Studio daemon/lms CLI absent in VM |
| 50 |  Ollama probe/models/version  | blocked-live | Ollama daemon absent in VM |
| 51 |  Ollama pull NDJSON stream  | blocked-live | Ollama daemon absent in VM (pull stream) |
| 52 | Websocket auth upgrade gate | 一致 | fix round 2: strict unpadded base64url segments + duplicate known fields rejected; single collapsed error wording as upstream |
| 53 | Websocket client proxy dial | 真不同 | socks schemes unsupported as tungstenite (#164), ws/wss via https/http proxy credentialled local echo verified, CONNECT head oracle-shaped, 407 wording; residual wss TLS fingerprint openssl vs rustls as #28 (MLKEM, OpenSSL 3.0.13), Windows 407 curl-auth arm platform-out |
| 54 |  Happy-eyeballs address race  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 55 |  Network policy types serde  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 56 |  Turn milestone watches  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 57 |  Runtime registration request/response  | blocked-live | runtime registration needs live register endpoint |
| 58 |  Runtime assertion headers  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 59 |  Runtime binding cache/recovery  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 60 |  Installation id file  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 61 |  User verification status/guard  | blocked-live | user verification macOS provider excluded on Linux |
| 62 |  User verification key encoding  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 63 |  Message board calls  | blocked-live | message board service absent |
| 64 |  Message board notifications SSE  | blocked-live | message board service absent (SSE) |
| 65 |  Backend OpenAPI models decode  | 版本漂移 | generated backend OpenAPI models drift with backend schema; oracle predates 52baeae |
| 66 |  Message-board tool schemas/budgets  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 67 |  Message-board in-memory board ops  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 68 |  Message-board local board storage  | 版本漂移 | SQLite version page layout differs by library version |
| 69 |  Message-board JSON search  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 70 |  Message-board export  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 71 |  Board host install/notify  | blocked-live | board host runtime absent |
| 72 |  Voice helper control/hello  | 版本漂移 | voice helper build commit stamp differs by build |
| 73 |  Voice ingress/playback bounds  | blocked-live | native audio device timing excluded/absent |
| 74 |  Voice processing deadlines  | blocked-live | APM/resampler internals external native |
| 75 |  Voice track pacing/playout shape  | 版本漂移 | GStreamer element versions differ by environment |
| 76 |  Install context resolution  | blocked-live | install context live package tree is environment-specific; source-checked only |
| 77 |  Crate goldens (message_board crates)  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 78 |  Message-board MCP adapter calls  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 79 |  Message-board MCP HTTP auth/metadata  | blocked-live | message-board MCP HTTP live axum/rmcp session internals |
| 80 |  Message-board MCP local registry  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 81 |  Board app-server notification inject  | blocked-live | mock app-server inject not run against live app-server |
| 82 |  Persisted board membership  | 版本漂移 | SQLite version page layout (cf. 68) |
| 83 |  Remote client initialize handshake  | 版本漂移 | remote client metadata fields versioned vs oracle |
| 84 |  Remote client worker routing  | blocked-live | remote client worker routing timing vs live worker |
| 85 |  Remote client progress coalescing  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 86 | WS compression negotiation/framing | 一致 | fix round 4: zstd stream encoder flush-per-message payload byte-exact vs unzstd, bound in remote client; negotiation framing pre-existing |
| 87 |  Codex home instructions provider  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 88 |  Build info / redacted string / rustls gate  | 版本漂移 | build-info target/version stamp: occx reports codex-cli 0.164.0-alpha.9 matching oracle, source baseline 52baeae is newer (models catalog oracle 11 slugs vs source 15) |
| 89 |  Crate goldens (board_mcp crates)  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 90 |  Agent graph store edges/descendants  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 91 |  Model-facing ID sequence  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 92 |  Model ID bindings/env parse  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 93 |  JSON equality comparison  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 94 |  JSON to TOML conversion  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 95 | Cached str interning | 一致 | fix round 4: packed inline atoms <=7B, shared dynamic storage, packed hash/equality, escape_debug Debug; selftest |
| 96 |  Head-tail buffer summaries  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 97 |  Fuzzy match indices/scores  | 一致 | fix round 3: full Unicode fold tables bound (Codex_unicode_case_folding); selftest Deseret/micro-sign; Unicode pin cf. 108 |
| 98 |  Approval presets table  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 99 |  Elapsed formatting  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 100 | Blocking LRU cache gate | 一致 | fix round 4: real Mutex guard + OnceLock condition wait; selftest guard/once |
| 101 |  OSS ready dispatch  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 102 |  Crate goldens (agent_graph crates)  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 103 |  Middle truncation markers/budgets  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 104 |  Token-budget truncation plan  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 105 |  UUID finding / markdown location  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 106 |  Metric tag sanitization  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 107 |  Bounded/ascii JSON serialization  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 108 |  Unicode simple case fold  | 版本漂移 | Unicode case-fold tables pinned 15.0.0; later codepoints are deviation surface |
| 109 |  char lowercase expansion  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 110 |  Crate goldens (string utilities)  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 111 |  Inline hidden tag extraction  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 112 |  Citation stripping  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 113 |  Proposed-plan segments  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 114 |  Assistant text one pass  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 115 |  UTF-8 stream rollback/errors  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 116 |  Formatted truncation header/boundaries  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 117 |  Mixed item budgeting/omissions  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 118 |  MCP result preview truncation  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 119 |  ToolCallId wire/ordering  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 120 |  Backoff/cancel verdicts  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 121 | History append lock and trim | 一致 | fix round 2: flock(2) via flock(1) helper holder for append/lookup/batch, selftest exclusion proven; lockf fallback only without flock(1) |
| 122 |  History metadata identity and count  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 123 |  History single lookup offset  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 124 |  History batch forward suffix caps  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 125 |  History batch backward continuation  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 126 |  Git root ancestor discovery  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 127 |  Git root probe sharing and capacity  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 128 |  Sleep inhibitor turn toggling  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 129 |  Linux sleep inhibitor backend fallback  | 一致 | fix round 3: PDEATHSIG prctl shim execs backend in place, parent-death verified; NotFound stays silent |
| 130 |  Cargo bin env resolution  | blocked-live | assert_cmd crate internals external |
| 131 |  Runfile resource and repo root  | blocked-live | runfiles crate internals external |
| 132 |  Executable fixture write and copy  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 133 |  OTLP protobuf decode round trip  | 一致 | source: OTLP decode round-trip; explicit false/0 asymmetry closed by item 149 encoder |
| 134 |  OTLP proto3 JSON mapping  | 一致 | fix round 3: enum name tables + numeric/name acceptance; encode numeric per SDK structs |
| 135 |  OTLP gRPC framing and partial success  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 136 |  Statsig initialize request shape  | blocked-live | statsig initialize vs live SDK endpoint; SDK metadata members external, key not recorded |
| 137 |  Statsig bootstrap unwrap and tier  | 一致 | source: statsig bootstrap unwrap/tier transcribed; live bootstrap blocked under item 19 |
| 138 |  Statsig exposure batching  | blocked-live | statsig exposure flush timing is SDK-internal/live |
| 139 |  Statsig HTTP adapter limits  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 140 |  Engine capability frame admission  | 一致 | round 6: Codex_engine_session admits + executes frames through native engine (all four capabilities), selftest frame execution; sqrequest subprocess unchanged, root binding #153 |
| 141 |  Timeout deadline wheel expiry  | 一致 | round 6: monotonic (/proc/uptime) wheel executor thread, arm/disarm/expiry-order selftest; frame timeout also transport idle deadline |
| 142 |  WebSocket accept-head validation  | 一致 | source-level: upstream source at 52baeae vs occx module transcribed, registered deviation none/minor-volatile (ids/timestamps/jitter masked); not live-executed this pass (no dune build) |
| 143 |  Client identity presentation  | blocked-live | client identity TLS stack in engine; live handshake not run |
| 144 |  HTTP/2 settings ping goaway codec  | 一致 | round 6: Codex_http2_engine wire session (HPACK/Huffman, flow control, CONTINUATION/trailers, PING/GOAWAY/RST), ALPN h2 local TLS capture + socketpair selftest |
| 145 |  Provider scope census set equality  | 一致 | census re-measured: 19 scope crates, non-test .rs counts sum 231 = COVERAGE [x] list |
| 146 |  Statsig evaluation runtime rounds  | blocked-live | statsig evaluation rounds vs live SDK; flush timing external |
| 147 |  Statsig gate/config read reasons  | blocked-live | statsig gate/config SDK-internal hashing external |
| 148 |  Native media file classification  | 一致 | census: voice-host 17 + realtime-webrtc 8 non-test files match classification counts |
| 149 |  OTLP anyvalue oneof exact encode  | 一致 | source: exact AnyValue oneof encode closing registered asymmetry (codex_provider_clearance_census) |
| 150 |  OTLP encode/decode pairing  | 一致 | fix round 3: proto3 json pairing deviation cleared (cf. 134); byte-exact vs external SDK stays #38 blocked |
| 151 |  sqrequest four-capability clearance  | 一致 | round 6: four capabilities executable in native engine (timeout/ws proxy+head/client identity/h2 ALPN) with admission refusal wording; clearance verdicts now backed by execution |
| 152 |  Adjacent crate census totals  | 一致 | census re-measured: 14 adjacent crates, non-test .rs counts sum 180 |

| 153 | Root integration for provider fixes | 真不同 | landed: originator+suffix, assemble_exec_request (base + skills/permissions developer message + environment, system-skills install in discovery, config sandbox default supply, default tool-set supply), on_retry+reset, recovery, login, debug models, identity defaults. Supply ready one-call: codex_exec_root_supply.supply (warning_items + compression + unbounded-retry gates bound into retry_options) + stream_exec_turn + final_error_lines + resolve_sandbox_identity (explicit/CLI/project/config) + engine_frame_executor; agent-role listing landed provider-side (#171). Remaining root: print supply.instructions_file_error and exit nonzero before any request (pass16), call supply and render warning_items before turn.started, print final_error_lines on Error, pass internal/post-turn flags and explicit/CLI/project sandbox mode, bind engine_frame_executor; Bedrock service-tier arm |
| 154 |  Partial output on reconnect  | 一致 | pass4 partial_then_ok: 2 req both, partial text not duplicated, Reconnecting 1/5 identical |
| 155 | User-Agent OS/terminal shape | 一致 | pass6 hi UA byte-identical to oracle incl. (codex_exec; version) suffix; terminal-detection env table + lsb_release os_info + caching transcribed round 5 |
| 156 | Usage-limit Display snapshot arms | 一致 | fix round 2: all Display arms + bridge header snapshot/promo/reached-type + prolite/promax spellings; selftest |
| 157 |  Transport wire header order/casing  | 一致 | round 6: http+https http/1.1 head order/casing oracle-shaped (pass7 hi + TLS capture), h2 pseudo-header order; CONNECT head residual under #28 |
| 158 | client_metadata originator + exclude headers | 版本漂移 | new pass4: occx sends client_metadata.originator and x-codex-exclude/-stream-fields per source 52baeae (responses_metadata.rs, client.rs); oracle 0.164.0-alpha.9 predates both; keep source spelling per CONTRACT §7 |
| 159 | Unbounded connection retries + transport error class | 一致 | new pass6: connection-refused oracle/occx both "Reconnecting... waiting for network (Connection failed: error sending request)" 5s->60s ladder, budget not consumed; drop 30 req both "stream disconnected before completion: error sending request"; sqrequest https connect classification remains engine surface (#28) |
| 160 | SIGPIPE on dead transport helper | 一致 | new pass7: cert-failure write to dead openssl helper exited 141; SIGPIPE ignored at native/WS entry, pre-head https failure = Connection (waiting-for-network, oracle-shaped), plain drop stays Network |
| 161 | CODEX_CA_CERTIFICATE for custom providers | 版本漂移 | new pass7: occx honours CODEX_CA_CERTIFICATE/SSL_CERT_FILE for custom https provider per source 52baeae (custom_ca.rs); oracle 0.164.0-alpha.9 rejects self-signed CA for the same config (certificate unknown, waiting-for-network) |
| 162 | Bundled fallback base instructions | 版本漂移 | new pass8: models-manager/prompt.md asset was absent from provider (unknown-slug developer item would be empty vs oracle 16979 chars); embedded verbatim at 52baeae (20903 bytes, codex_base_instructions_data) + bundled supply, selftest; oracle 0.164.0-alpha.9 text predates Planning/update_plan sections, source spelling kept per CONTRACT §7; root prepend still #153 |
| 163 | Proxy CONNECT 407 retry cadence | 一致 | new pass8: oracle refusing-proxy capture 5 CONNECT per waiting-for-network round; occx doubled to 10 via h2->http/1.1 downgrade retry after CONNECT refusal; Proxy_connect_failed now skips downgrade, local harness 5 CONNECT + waiting wording, ws 407 wording preserved |
| 164 | Socks proxy scheme handling | 一致 | new pass9: oracle socks5/socks5h-cred/socks4 env proxy = waiting-for-network, proxy never dialed, 0 req/60s (reqwest built without socks feature, http-client/Cargo.toml; tungstenite UnsupportedProxyScheme for ws); occx previously fell back to sqrequest which would dial socks; native Unsupported_proxy route for http/https/ws/wss + bare socks:// direct now matches oracle on all four schemes |
| 165 | Danger-full-access approval text arm | 版本漂移 | new pass10: source 52baeae prompts permissions_instructions renders never_full_access ("Approval policy is currently never.") for danger-full-access + network enabled + approval never; oracle 0.164.0-alpha.9 sends the long never text (362-char permissions item); provider default follows source per CONTRACT §7, root-supplied prefix can match either |
| 166 | System skills set/description | 版本漂移 | new pass12: provider installs source 52baeae system skills (7 dirs incl explicit-only create-statusline/match-settings-to-the-task) and renders source openai-docs description; oracle 0.164.0-alpha.9 installs 5 dirs with older openai-docs description; listed four skills identical, source spelling kept per CONTRACT §7 |
| 167 | Tool namespace wrap (message_user/goals) | 版本漂移 | new pass13: source 52baeae wraps request_user_input in message_user namespace (request_user_input_spec.rs) and goal tools in goals namespace (tools goal_spec.rs); oracle 0.164.0-alpha.9 sends both flat; inner tool objects byte-identical, source spelling kept per CONTRACT §7 |
| 168 | Tool spec text/catalog drift | 版本漂移 | new pass13: spawn_agent description lists source bundled catalog picker models (12, priority order, gpt-6.3-astra first) vs oracle older catalog (5, gpt-6.1-sol first, cf. #88); exec_command login description source "Request login-shell startup. Omit to inherit." vs oracle older wording; source spelling kept per CONTRACT §7 |
| 169 | Config gates and model defaults supply | 一致 | new pass14: [features] multi_agent/goals/view_image=false, web_search disabled/live, developer_instructions part, model_reasoning_effort, known-slug apply_patch/tool_search/search_content_types/reasoning-medium-no-summary/verbosity-low/skills-usage all match oracle after provider supply; approval on-request + unknown-slug verbosity are oracle no-ops and match; extsbx error byte-identical |
| 170 | Known-slug multi-agent version catalog | 版本漂移 | new pass14: oracle gpt-5.5 sends no multi_agent_v1 (older catalog multi-agent version, deferred via tool_search listing); source 52baeae catalog multi_agent_version null + multi_agent feature default true resolves V1, occx keeps multi_agent_v1; source spelling kept per CONTRACT §7 |
| 171 | Agent-role listing in spawn_agent | 一致 | new pass15: pinned failing pass13 agentrole capture (occx agent_type description lacked Available roles); user roles name-order + unshadowed builtin default/explorer/worker verbatim (agent/role.rs spawn_tool_spec::build) + config_file locked-settings note; pass15 mock agent_type description byte-identical to oracle |
| 172 | Config instructions + service_tier supply | 一致 | new pass15: pass14 unprobed instr/tier pinned against oracle; instructions replaces base developer item both sides, service_tier fast omitted on unknown slug + flex sent both sides, summary/indexed/agents-off/knownverb also match; unsupported-tier warning supply byte-matches oracle item_0, root render #153 |
| 173 | Include-instruction gates supply | 一致 | new pass16: pinned failing baseline (occx kept permissions/skills/environment parts); include_permissions_instructions/[skills] include_instructions/include_environment_context=false each drop their part, include_environment_context_time=false drops current_date+timezone, all-off omits the second developer item entirely, apps/collaboration gates oracle no-ops; pass16 mock input shapes byte-shape-identical to oracle |
| 174 | Personality + model_instructions_file supply | 一致 | new pass16: pinned failing baseline (personality section kept, file ignored); personality=none strips # Personality from known-slug template only (unknown fallback keeps it, friendly/pragmatic no-ops), model_instructions_file trimmed and wins over instructions; missing/empty hard-error wording supplied as supply.instructions_file_error for root print+exit (#153) |
