# T8 appserver differential loop — pass 1 verdict registry

Head 34a5b8f7; scan total 2,758; this line 577 entries (COVERAGE.md registry 1-577, no gaps/dupes; methods: jsonrpc-bytes 171, notification-order 96, state-compare 234, file-compare 76).

## Method / evidence

- Oracle: /opt/hatch-image/bin/codex codex-cli 0.164.0-alpha.9; occx: prebuilt _build/default/occx/bin/main.exe (no dune build this pass); upstream source baseline ~/workspace/codex 52baeae.
- Isolated CODEX_HOME=~/workspace/occx-scan-home/appserver/{oracle,occx}; mock Responses SSE on 127.0.0.1:18801 (golden responses-hi.sse), ws probes 18802/18803; identical ~55-request JSON-RPC stdio script both sides (pre-init, initialize, catalog/config/account/fs/command/thread/turn/fork/archive/config-write), notifications recorded in order, server requests auto-answered; normalized uuid/time/home/id before diff.
- Evidence codes: E1 live probe bytes/order, E2 upstream source at 52baeae, E3 golden/schema files, E4 suite/census registration. Entries not reachable live this pass are verdicted by E2/E4 only and say so; blocked-live means the surface needs a live backend/account/network/host not run here.
- No semantic code changed; registration only.

## Counts

- 一致 436
- 真不同 30
- 版本漂移 11
- blocked-live 149
- total 626

Fix round 1 (see COVERAGE.md "Differential fix round 1"):
entries 5, 10, 13, 47, 455, 456, 564 flipped 真不同 -> 一致
(params unit/fs/login-cancel precision, ws banner, turns
pagination cursor, thread name blank, pagination algebra,
backwards cursor); entries 578-586 are new findings from this
round, fixed in the same round.  Cluster 1 entries
(12,16-18,40,45,53,54,80,481,483) stay 真不同 only for the
bin-owned remainder: mock_core_hook not yet swapped for
codex_appserver_core_turn_adapter (agent text, tokenUsage,
rateLimits), cliVersion 0.0.0-p0 stamp, sqlite projections
(41).  Thread/turn/item order, shapes, approval/sandbox/
historyMode, readStates, rollout persistence, name/read/
resume wording are fixed in-partition.  Cluster 3 stays
partial (config origins/flattened keys/write digest are
config-track), cluster 2 unchanged (bin stubs), cluster 4
catalogs unchanged except permissionProfile allowed,
capabilities, account/read, hooks/list per-cwd entry.
blocked-live unchanged at 149.

Fix round 2 (see COVERAGE.md "Differential fix round 2"):
live re-run with the root-wired core turn adapter
(OCCX_SQREQUEST_PATH to the installed sqrequest; without it
the turn fails "sqrequest companion binary not found", a
root/install remainder) flips 17, 481, 483, 533, 556, 560
真不同 -> 一致 (turn notification order byte-identical incl.
warning/tokenUsage/rateLimits, agent text from the mock
backend, response-before-started sequences, backwards
cursor).  Config origins/effective config/write fingerprint
landed in-partition (23, 179-182, 453 stay 真不同 only for
features default map + model_providers typed expansion +
project layers, config track).  Daemon lifecycle driver and
schema generation driver landed in-partition (daemon
406-439 cluster, schema 32/36/37/295/310/319/321/329 stay
真不同 until bin/cli dispatch calls them; daemon stop
notRunning and probe verified against a live control
socket).  New findings 587-589: sha256 K[34] constant typo
(fixed), unix control socket was NDJSON not WebSocket +
SIGPIPE death + shared session across connections (fixed),
server-notification payload descriptors absent from the
tables (surface-registry fallback in schema driver).
Remaining cluster-1 entries stay 真不同 for cliVersion
0.0.0-p0 stamp (root) and sqlite projections (41); source-new
fields (attachedToThreadId, daybreakProgramPropagation
Enrolled, clientTurnId, fileEnvironment, moderation) are
drift per CONTRACT section 7, not counted true.

Fix round 3 / pass 4 (see COVERAGE.md "Differential fix round 3"):
root-wired daemon/schema dispatch + sqrequest companion +
version stamp accepted live (daemon version/stop/start/restart
byte-identical to oracle incl. prepare_install no-local-package
wording; generate-json-schema 333 files, generate-ts 994 files;
initialize userAgent byte-identical; 50/68 script surfaces
byte-identical after normalization, remaining diffs are
source-new drift fields, catalog contents, skills install,
feedback network, archive trailing notifications).  Flips
真不同 -> 一致: 1, 23, 41, 179, 181, 295, 310, 406, 409, 411,
414, 430, 431, 453.  In-partition fixes: sqlite projection
(threads/thread_turns/thread_items upserts), catalogs
(experimentalFeature/list 265-spec registry, model/list
bundled catalog fallback, skills/list full SkillMetadata
shape, config/read features injection + model_providers
typed expansion), daemon prepare wording, initialize
userAgent originator/suffix, TS all-types + imports +
envelope types.  New entries 590-597.

Fix round 4 / pass 5 (see COVERAGE.md "Differential fix round 4"):
expanded live script (thread start variants/dynamicTools,
resume/fork/list filters/archive/delete/metadata, config
batch/reload, skills) + daemon arms + schema generation
against oracle alpha.9.  Flips 真不同 -> 一致: 12, 53, 54, 180,
408, 410, 412, 413, 415, 429, 528, 529, 530, 544, 552, 553,
557, 558, 559, 570, 571, 590, 591.  Remaining script diffs are
source-new drift fields (attachedToThreadId/daybreak/
clientTurnId/moderation/fileEnvironment/itemsRevision, config
keys, catalog contents, 2 new system skills) plus rollout
core lines (595) and items cursor ordinal tied to them.
Daemon bootstrap/update/enable/disable-remote-control arms
landed in the lifecycle driver; bin dispatch for those four
arms is the root remainder (entry 598).  Schema: definitions
title strip, envelope+union definitions inlining (missing
refs 213 -> 0), Option type-[t,null], unit-variant grouping,
union arm id/title/description shapes; identical files
20 -> 30 of oracle 318, descriptions/bundle assembly remain
(36/37/319/321/329/589/593 stay 真不同).  New entries 598-605.

Fix round 5 / pass 6 (see COVERAGE.md "Differential fix round
5"): live pass-6 script (config-default approval, turn,
interrupt/steer idle+missing, resume running/overrides, fork
+ prediction guards + overrides, proper thread/revert
beforeTurnId + bogus/ephemeral, config write/external edit,
archive again/unarchive/delete) oracle alpha.9 vs occx fresh
homes + mock Responses SSE; daemon interop (oracle start ->
occx version/stop; occx start/alreadyRunning/restart/stop/
notRunning with managed-bin symlink); schema regeneration
(oracle-identical JSON 30 -> 57/318, TS still 994).
Flips 真不同 -> 一致: 16, 18, 182, 419, 422, 423, 525, 532,
543, 551, 566, 567, 568, 589, 597.  New entries 606-615
(fixed same round).  Remaining diffs are source-new drift
fields/keys, rollout core lines + cursor ordinal (595),
goal continuation/preview (539/554), daemon update loop +
root dispatch (32/598), schema bundle/TS/custom JsonSchema
(36/37/319/321/329/593).

Fix round 6 / pass 7 (see COVERAGE.md "Differential fix round
6"): schema bundle/flat-v2 assembly, custom JsonSchema named
definitions, definitions closure, macro-enum wire names,
skip-serializing/default rules, TS closure/doc comments and
compact ts-rs shapes.  Stable oracle-identical JSON files
57 -> 225/318 (occx 333, differing common 90, oracle-only 3
naming drift, occx-only 18 mostly source-new); TS 994 -> 805
files, oracle-identical 89 -> 156/748 (oracle-only 36,
occx-only 93).  Schema entries 36/37/319/321/329/593 stay
真不同 for remaining bundle definition-set/source-new field
and TS namespace/closure residuals.  Live JSON-RPC probe
(fresh homes, mock Responses SSE, experimentalApi): turn/start
after archive/unarchive and resume of a running ephemeral
thread now match oracle -32600 wording; resume precedence
history > non-empty path > threadId, archived-session wording,
running-history rejection, empty-history rejection,
history-instantiated fresh thread, running stale-path wording
(546 flips 真不同 -> 一致) and path resume ignoring empty
threadId are selftest-verified.  New entries 616-618 fixed
same round.  Goal continuation remains the major live
divergence (oracle 72 turn/started + 73 goal/updated in probe
window vs occx 1 + 3; 539/554 core/root supply).  Daemon
residuals/root dispatch unchanged this round (32/416/417/
420/421/424-427/432/437/439/598).  Selftest 130 checks,
0 failures.  Blocked-live unchanged at 149.

Fix round 7 / pass 8 (see COVERAGE.md "Differential fix round
7"): live JSON-RPC probes (fresh homes, mock Responses SSE,
experimentalApi) for thread/start inner gates, implicit trust
in a git workdir, fork goal inherit defer/plain, resume
running/unmaterialized/history/paginated, cold resume after
process restart, isolated resume, stale path.  Flips 真不同
-> 一致: 526 (start background-task errors as request errors:
unknown provider / config type / projectId wording byte-equal),
527 (implicit trust persists [projects."<git-root>"]
trust_level; disableImplicitProjectTrust is source-new, oracle
alpha.9 ignores it -- drift entry 622), 537/549 (history resume
preview/status/materialize/resume-again match; read-preview
residual is new entry 621), 540 (paginated deprecation per
request matches oracle), 545 (unmaterialized running resume
no-rollout matches; explicitly-isolated rejection is source
behavior, oracle accepts -- drift 622), 554 (defer inherits
goal, plain fork does not, notification order matches).
Schema: AskForApproval granular snake fields + variant-doc
removal, RequestId anyOf, UserInput text_elements,
execpolicy/network amendment snake, ResourceContent mimeType,
double-option collapse, FunctionCallOutputBody rename;
oracle-identical JSON 225 -> 228/318 (diff 90 -> 87), TS
805 files / 156 identical unchanged; schema entries
36/37/319/321/329/593 stay 真不同.  Daemon arms re-probed:
version/stop/restart match, bootstrap/update/enable/disable
still fall through to connect error (598 root dispatch;
driver supply verified against oracle update-unsupported /
enable-disable settings shapes).  New entries 619-623.
Selftest 143 checks, 0 failures.  Blocked-live unchanged 149.

Fix round 8 / pass 9 (see COVERAGE.md "Differential fix round
8"): live probes (fresh homes, mock Responses SSE,
experimentalApi) for history resume, cold restart
list/read/archive/unarchive, daemon CLI arms.  Flip 真不同
-> 一致: 621 (history resume preview only in response;
read/list/later+cold resume preview "", goal/cleared after
response, history ResponseItems persisted as response_item
rollout lines with msg_ ids).  New entries 624-626 fixed
same round: cold hydration (fresh process had empty store:
list [] / read not-loaded / archive no-rollout vs oracle
stored thread; session creation now scans sessions/ +
archived_sessions/, goal + model restored from
thread_goal_updated / thread_settings_applied, archive of
unloaded thread emits no status/changed), schema systematic
(JSON identical 228 -> 231/318; TS identical 156 -> 479/748:
ts-rs struct-body/doc-placement by export path, ts(optional)
field table extracted from source, doc-comment import
filtering, NonZero uint formats, serde_json::Number double,
double-option no default:null, tag-title substring retitle,
envelope camel titles, PatchChangeKind update wire +
movePathUri, ThreadTokenUsage modelContextWindow,
default_hook_source, SandboxPolicy skip-field removal),
daemon identity/aliases (blake3 executableIdentity digest +
pathDigest written/read in pid record, IfBinaryOrVersionChanged
downgrades to IfVersionChanged on identity equality instead
of Always; feature-override merge canonicalizes legacy
aliases).  Multi-agent v2 child resume guard (541) landed
in-partition (session_meta source/multi_agent_version;
unloaded parent -> -32600 wording) but entry stays 真不同
for the parent-attach path.  Daemon bootstrap/update/
enable/disable still fall through bin dispatch (598, root).
Selftest 143 -> 155 checks, 0 failures.  Blocked-live
unchanged 149.

Fix round 9 / pass 10 (see COVERAGE.md "Differential fix round
9"): crafted-rollout probes vs oracle alpha.9 (parent/child/
grandchild spawn subtree with state-db spawn edges, saved
runtime workspace roots, invalid saved root, v2 child resume
with parent loaded).  Flips 真不同 -> 一致: 45/569 (archive
subtree notification order root -> grandchild -> child and
archived state match oracle; already-archived descendants
skipped in-partition), 542 (workspace-root restore: saved
roots restored, explicit cwd retargets saved-cwd root,
explicit runtimeWorkspaceRoots win incl. [], invalid saved
root -32602 wording verbatim).  541 stays 真不同 for the
live parent-attach path (core supply) but the error path now
matches oracle even when the parent is loaded (a crafted
child is not in the parent live agent graph).  New entries
627-630: subagent source stored wire + list sourceKinds
filter (627, fixed: {"subagent":{"thread_spawn"}} parse,
Thread.source subAgent shape, interactive default filter,
parent/ancestor-scoped unfiltered), unarchive subtree
alpha root-only vs source subtree restore (628, 版本漂移),
schema TS systematic (629, fixed: field-doc placement census
17 inline types, dual-namespace twins SessionSource/
ExecPolicyAmendment/NetworkPolicy*/WebSearchAction, bigint
i64/u64 with ts(type=number) exceptions, plain ts(optional)
strips null vs optional=nullable, internal-tagged tuple
arms, schemars(required) JSON fields; TS oracle-identical
479 -> 555/748, JSON 231 -> 232/318), daemon update policy
(630, fixed supply: managed requirements daemon_updates
reader + manual-update ensure_allowed + updater selection
recheck; daemon cluster entries stay 真不同 for bin
dispatch/update-loop worker root supply).  Selftest
155 -> 165 checks, 0 failures.  Blocked-live unchanged 149.
Verdicts: 一致 436 -> 442, 真不同 30 -> 27, 版本漂移
11 -> 12, blocked-live 149, total 626 -> 630.

Fix round 10 / pass 11 (see COVERAGE.md "Differential fix
round 10"): schema systematic residuals (631, fixed:
mixed-enum unit-arm order, Nullable params inline anyOf,
bundle $schema retention, protocol Image/AudioReference
flatten names image_url/file_id, closure default fields,
FunctionCallOutputBody naming, WebSearchAction twins,
TS empty struct Record<string, never>, TS flatten
intersections/JsonValue expansion, TS skip-default
optional; TS oracle-identical 555 -> 606/748, JSON
232/318 unchanged count with targeted structural defects
verified fixed, remaining diff mostly source-new drift);
daemon recovery/pruning supply (632, fixed:
discard_pending_recovery wired into start/restart/
bootstrap/remote-control/stop/update paths with upstream
warning wording, try_restart_if_running pruning tail on
Already_current/Restarted/Not_running, managed-version
error propagation; daemon cluster stays 真不同 for bin
dispatch of bootstrap/update/enable/disable-remote-control
re-probed live: still fall through to control-socket
connect error, stop notRunning shape ok); JSON-RPC deep
scan fresh-home stdio probe vs oracle (633/634/635,
fixed: memory/status v2 shape, server/diagnostics
process/gauges, remoteControl identity hostname +
installation_id, gatewayOAuth defaults providerId openai/
providerName OpenAI/status null, collaborationMode/list
Plan-first reasoning_effort medium, skills/hooks empty
cwds default to session cwd, mcpServer/resource/read
unknown server -32603 wording, thread/name/set missing
no-rollout wording, thread/list invalid cursor,
params array invalid-length struct seq form, params null
required missing field `params`, config/read layered
nulls for provider/approval/sandbox).  New drift
636/637: realtime v3 voice order (oracle aube/bubbie
catalog not in source baseline; occx follows transcribed
list) and experimentalFeature/list catalog/stage/display
(source registry newer than alpha.9).  No existing
真不同 flips: schema bundle/TS still differ (drift +
residuals), daemon dispatch root-owned, thread
535/536/538/539/541 + bespoke 80 + rollout 40/595
unchanged core supply.  Selftest 165 -> 184 checks,
0 failures.  Bin rebuilt this round (other-line blocker
cleared); schema regenerated through bin matches counts.
Verdicts: 一致 442 -> 447, 真不同 27, 版本漂移
12 -> 14, blocked-live 149, total 630 -> 637.

Fix round 11 / pass 12 (see COVERAGE.md "Differential fix
round 11"): schema internal-tuple inline arms
(DynamicToolSpec/NamespaceTool, LocalShellAction,
ProviderSettingsPatch, ThreadItemPayload
webSearch/sleep/imageGeneration) + twin-doc description
removal (9 v2 types), SleepItem/ServerRequest docs, guardian
doc indentation (638, fixed; TS oracle-identical 606 ->
617/748, JSON 232/318 with 39 files changed toward oracle,
none flipped/regressed); thread inner fresh-home probes
(639, fixed: goal/set Keep-or-Set partial update + objective
trim/validate + tokenBudget double-option, unsubscribe
three-state, elicitation paused/zero error,
backgroundTerminals validation/terminate i32/{terminated},
attachment/queue nextCursor, metadata/update validation
order + project existence, memoryMode no-rollout wording);
daemon arms re-probed live (version/stop match,
bootstrap/update/enable/disable still root dispatch
fallthrough, 598 unchanged).  No existing 真不同 flips:
schema bundle/TS drift residuals, daemon dispatch
root-owned, thread 535/536/538/539/541 + bespoke 80 +
rollout 40/595 core supply.  Selftest 184 -> 196 checks,
0 failures; bin rebuild blocked by /tmp exhaustion.
Verdicts: 一致 447 -> 449, 真不同 27, 版本漂移 14,
blocked-live 149, total 637 -> 639.

Fix round 12 / pass 13 (see COVERAGE.md "Differential fix
round 12"): daemon four-arm fresh-home oracle probes +
driver side-effect selftest, protected unix socket layout,
JSON-RPC ephemeral thread script vs oracle, schema bundle/TS
regeneration through rebuilt bin.  New entries 640-644 fixed
same round: protected rendezvous symlink -> physical
/tmp/codex-daemon-<euid>/<sha256> socket 0600 + removable
lock + guard cleanup + connect ENAMETOOLONG canonicalize
retry/ENOENT wording (640); pid reservation probe creates
daemon.pid.lock and manual-update unsupported takes the
operation lock, so bootstrap/enable/disable leave
daemon.lock+daemon.pid.lock(+settings.json) and update
leaves daemon.lock only, matching oracle file sets (641);
Blake3 executable identity native-int masked arithmetic,
digest unchanged, no longer stalls daemon start pid
publication on a ~54MB binary (642); thread inner ephemeral
gates (goal/queue/section/turns/read includeTurns),
QueuedSubmission shape + queue/changed, section validation
order + section/changed, settings conflict/empty/full
snapshot after response, timeline/items unsupported
-32601 + cursor wording (643); schema ApprovalsReviewer
guardian_subagent JSON/TS + legacy description, flatten-map
additionalProperties merge, WebSearch deny-unknown,
LoginAccount v2:: arm titles, GitInfo.branch twin doc,
ThreadNameUpdatedNotification plain-optional null strip
(644; bin-generated JSON identical 232 -> 233/318, TS
617 -> 620/748).  New residual entries 645/646 stay 真不同:
fresh-home thread/start resolved defaults (oracle model
gpt-6.1-sol + :read-only profile/sandbox vs occx empty
model + workspaceWrite; resolved config/catalog/trust not
supplied to appserver session, root/config supply) and
queue idle auto-start / timeline item ordinal exactness /
settings named-profile resolution (core/config supply).
No existing 真不同 flips: daemon bootstrap/update/
enable/disable still fall through bin dispatch to connect
error (598 + daemon cluster), schema bundle/TS drift
residuals, thread 535/536/538/539/541 + bespoke 80 +
rollout 40/595 core supply.  Selftest 196 -> 206 checks,
0 failures; bin main.exe rebuilt in independent build dir
and re-probed (daemon version/stop byte-match incl.
pid.lock side effect; four arms root dispatch unchanged).
Verdicts: 一致 449 -> 454, 真不同 27 -> 29 (new residual
645/646; no existing flips), 版本漂移 14, blocked-live
149, total 639 -> 646.

Fix round 13 / pass 14 (see COVERAGE.md "Differential fix
round 13"): root daemon four-arm dispatch accepted live
(598 flips: bootstrap/update/enable/disable/version/stop/
restart fresh-home stdout/stderr/rc/file sets match oracle);
resolved-config defaults landed in-partition (645 flips:
catalog default model, implicit :read-only/:workspace by
project trust_level, sandbox param clears active profile,
permissions/default_permissions named-profile resolution
with verbatim loader errors, params.config overrides for
model/provider/approval/reviewer/sandbox_mode/effort;
model slug itself is catalog drift gpt-6.3-astra vs oracle
gpt-6.1-sol); queue idle auto-dequeue/start through the
shared turn executor + settings named-profile resolution
(646 stays 真不同 only for timeline/items exact rollout
ordinal, core supply); schema experimental nested types
retained (647: TS identical 620 -> 638/748, oracle-only
31 -> 6, JSON files identical 233/318 unchanged, flat v2
bundle identical definitions 541 -> 559); new findings
648/649 fixed same round (unmaterialized read includeTurns
+ turns/list -32601, ThreadSettings snapshot declaration
order + environments, clientUserMessageId is userMessage
clientId only, Turn.clientTurnId null).  Selftest 206 ->
211 checks, 0 failures; bin rebuilt and re-probed
(daemon arms, defaults, queue/settings/read gates, schema
generation).  ococ overlap register-only.
Verdicts: 一致 454 -> 459 (flips 598/645, new 647-649
fixed same round), 真不同 29 -> 27, 版本漂移 14,
blocked-live 149, total 646 -> 649.

Fix round 14 / pass 15 (see COVERAGE.md "Differential fix
round 14"): daemon update-loop worker landed in-partition
(650: pid-update-loop manual socket check?/update frames,
initial delay, scheduled policy/settings gates, installer
fetch/guard/run with env matrix + stderr tail + group
cancel, restart-if-running Busy retries, adopt-by-reexec;
restart_decision forced-refresh table corrected -- Always
with no probe restarts, only IfVersionChanged/no-probe is
NotReady; try_restart order probe -> managed version ->
selection recheck (current bin recomputed) -> identity
errors propagate; manual_update::request full loop --
restore_release authority, empty-response successor retry,
unsupported-updater replacement, no requesting-side policy
gate, supported check short-circuits before the pid
reservation probe).  Daemon cluster (32/416/417/420/421/
424-427/432/437/439) stays 真不同 until root dispatches
pid-update-loop with the http supply (interface in
codex_appserver_daemon_update_loop_worker header).
Timeline/items (651): newest-first timeline entries keyed
(position,kind,id) incl. turnCompleted at the terminal
rollout ordinal, cursor {threadId,position,kind,id}
exclusive, items asc/desc + opaque/anchor cursors +
turnId-required anchor -32602, missing/unmaterialized
gates -32601 matching oracle; 646 stays 真不同 only for
ordinal shift from missing core rollout lines (595).
Schema (652): method-arm descriptions from common.rs doc
comments (44 wires), WebSearchItem action Option/results
required-nullable + v2 import twin + source description,
ActivePermissionProfile.extends required-nullable; TS
oracle-identical 638 -> 639/748 (WebSearchItem.ts now
identical), JSON identical 233/318 unchanged (envelope
files still differ on source-new methods/fields).
Selftest 211 -> 217 checks, 0 failures; bin rebuild
blocked by other-line compile error (config), schema
regenerated through selftest generation, daemon/thread
probes oracle-side + selftest.  ococ overlap register-only.
Verdicts: 一致 459 -> 462 (new 650-652 fixed same round),
真不同 27, 版本漂移 14, blocked-live 149, total 649 -> 652.

Fix round 15 / pass 16 (see COVERAGE.md "Differential fix
round 15"): root pid-update-loop dispatch accepted live --
manual socket check?/update/bogus frames byte-identical to
oracle after fixing the Result<UpdateOutput,String> envelope
({"Ok":...}/{"Err":...}, producer worker + consumer driver),
worker entry order (executable identity + legacy pid identity
promotion for both backends before socket bind, so a visible
socket means ready), pid record field order
(processIdentity before executableIdentity), and
prepare_install create_dir_all(packages/app-server-daemon)
before the no-local-package error (bootstrap/restart file
sets match oracle; arg0 leftovers are cli/root).  Schema:
stable_schema page responses export as
ThreadTurnsListResponse/ThreadItemsListResponse with concrete
data rows (was *Page with data:true/unknown), DynamicToolCall
result lands in DynamicToolCallResponse.json with the
exactly-one-key oneOf; JSON ora-only 3 -> 0, identical
233/318 unchanged, TS identical 639 -> 640/748, flat bundle
identical 559 -> 560, no file regressed.  Thread turns/list:
unmaterialized loaded thread is -32600 not-materialized
wording and missing is "thread not loaded" (was -32601
list_turns / no-rollout); read includeTurns stays -32601.
New residual 656: oracle read includeTurns on an
unmaterialized thread flips a later resume to -32601
list_turns with a deprecationNotice, and stored
read/unarchive report model null where occx retains the
resolved model.  Daemon cluster (32/416/417/420/421/
424-427/432/437/439) stays 真不同 for managed-package live
execution (restart-if-running/pruning/telemetry under a real
selected release), not dispatch or the manual socket.
Selftest 217 -> 219 checks, 0 failures.  ococ overlap
register-only.
Verdicts: 一致 462 -> 465 (new 653-655 fixed same round),
真不同 27 -> 28 (new 656), 版本漂移 14, blocked-live 149,
total 652 -> 656.

Fix round 16 / pass 17 acceptance (user redirect: upstream
unit-test surface, appserver priority subset; see
UNIT-TEST-SCAN.md, 421 cases: 一致 271, 真不同 65 per-case
inside daemon/schema clusters, blocked-live/root 85):
inherited 656 fix from the cancelled appserver line reviewed
and kept (read includeTurns persist flip + stored model),
plus legacy read includeTurns -32600 not-materialized
wording; 656 flips 真不同 -> 一致 (oracle paginated+legacy
sequences byte-matched).  New roots fixed same round:
657 environment request validation on thread/start +
turn/start, 658 dynamic-tool validation, 659 thread/list
limit default/clamp + cursor anchor, 660 fork
unmaterialized-source gate, 661 unit-test registry itself.
Selftest 219 -> 228 checks, 0 failures, regressions 0.
ococ overlap register-only.
Verdicts: 一致 465 -> 471 (flip 656, new 657-661 fixed
same round), 真不同 28 -> 27, 版本漂移 14, blocked-live
149, total 656 -> 661.

## True differences, density-sorted (clusters, not 96 independent bugs)

1. **Thread/turn execution core unwired in bin** (entries 12,13,16-18,40,41,
   45,47,53,54,80,455,456,481,483,525-571 passim): occx uses
   `mock_core_hook` (bin/main.ml:327) — agent text `mock: hi scan` vs mock-model
   `Hello from mock`; turn/start result itemsView=full+userMessage+startedAt
   vs oracle notLoaded/[]/null; notification order occx
   turn/started,item/started,item/completed,item/started,delta,item/completed,
   turn/completed vs oracle thread/started,warning,thread/status/changed,
   turn/started,...,2x delta,thread/tokenUsage/updated,
   account/rateLimits/updated,thread/status/changed,turn/completed;
   thread/start ignores approvalPolicy=never (returns on-request) and sandbox
   shape `{type:workspace-write}` vs oracle full workspaceWrite object;
   historyMode legacy vs paginated (source thread_processor.rs:1058,1470);
   thread/list+read missing readStates (source :2566,3139), backwardsCursor
   null vs timestamp/rollout-ordinal cursor; no rollout/sqlite files written
   under occx CODEX_HOME (only config.toml) vs oracle sessions/+7 sqlite DBs;
   thread/name/set accepts blank name (source :2179 rejects
   "thread name must not be empty"); thread/read|resume missing-thread wording
   "thread not found" vs "thread not loaded"/"no rollout found for thread id"
   (source :3470,:3783); cliVersion 0.0.0-p0.
2. **Daemon + schema-generation subcommands are bin stubs** (32,36,37,295,310,
   319,321,329,406-439 passim): occx `app-server daemon version` and
   `generate-json-schema` print "execution not yet implemented" (rc=1, 0 files)
   vs oracle daemon control-socket error / 318 schema files.
3. **Config surface** (23,179-182,453): config/read returns 26 camelCase keys,
   all null (model/approvalPolicy not reflected) vs oracle 106 snake_case keys
   with values (source v2/config.rs:282 rename_all=snake_case);
   config/value/write version "1" vs "sha256:<digest>".
4. **Catalogs empty** (model/list, experimentalFeature/list, skills/list,
   hooks/list — folded into 12/23/179-182 cluster entries): occx data=[]
   vs oracle full model catalog (10KB), feature list (30KB), bundled system
   skills, per-cwd hooks entry. permissionProfile/list missing `allowed`
   (source v2/permissions.rs:426); modelProvider/capabilities/read
   false/false/+namespaceTools vs oracle true/true; account/read
   requiresOpenaiAuth=true+userId vs false/no userId.
5. **Params/error precision** (5,47): Option<()> params reject `{}` with
   -32600 "invalid type: map, expected unit" (configRequirements/read,
   windowsSandbox/readiness, remoteControl/status/read — oracle accepts and
   reaches handler/experimental gate; source common.rs:1462,1698);
   fs/readFile missing: occx -32600 "<path>: No such file or directory" vs
   oracle -32603 "No such file or directory (os error 2)";
   account/login/cancel unknown id: occx ok notFound vs oracle -32600
   "invalid login id: nope" (source account_processor.rs:894).
6. **Initialize/transport cosmetics** (1,10): userAgent `codex_cli_rs/0.0.0-p0`
   vs `<client>/0.164.0-alpha.9 (Ubuntu 24.4.0; x86_64) xterm-256color
   (<client>; 0.1)`; ws listen banner missing on occx (readyz/healthz 200,
   Origin 403, upgrade 101 all match). Oracle did not exit within 5s of stdin
   EOF (45s watchdog), occx exited 0 immediately — registered under 9 as
   consistent-with-watchdog, not counted true.

Consistent highlights (byte-identical after normalization): pre-init
model/list + bad-params errors, initialize-again, unknown-after code,
bad params type/missing, experimental method gate, account/rateLimits/read,
thread/loaded/list, collaborationMode/list, mcpServerStatus/list, app/list,
plugin/list, server/diagnostics, thread/realtime/listVoices, memory/status,
environment/status, fs readDirectory/write/read/remove, command/exec (+bad),
thread/name/set ok, thread/goal/get, thread/archive result.

## Version drift (oracle alpha.9 vs source 52baeae)

- Unknown-method error lists 177 methods (oracle) vs 200 (occx/source);
  23 occx-only: account/gcp/setup, account/organizationMessages/dismiss,
  account/securitySetup/read, account/voiceSettings/{read,write},
  accountSession/{add,list,switch}, feedback/save, fs/createUniqueDirectory,
  modelProvider/{config/write,default/set,list}, thread/environment/attach,
  thread/guardianReview, thread/images/read, thread/memory/read,
  thread/metadata/list, thread/prepareApprovedPlan, thread/realtime/list,
  thread/search/{cancel,stream,stream/cancel}. Entry 2,27.
- Schema: oracle generates 318 files vs source-registered 335 stable JSON
  documents (entries 38,150,325,328); app-server --help flag set likewise
  differs (occx follows source: --auth-credentials-store/--model-catalog-file).
- Model catalog contents/version stamps are build-versioned (not counted true
  beyond occx emptiness above).

## Blocked-live

149 entries: cloud thread execution/recovery (33,34,67-71,108-112,145-149,
331-365,380-399), remote-control enrollment/websocket/pairing (62-66,358-362,
510), realtime/guardian (81,82,480), account login token exchange (26),
feedback upload POST (114; oracle produced no response within 8s — network
attempt — vs occx immediate -32603 unavailable wording), MCP live connect/
catalog (24,94-97,142-144), plugin remote catalog/share/install (191-219
passim), daemon install/update machinery execution (57,58,259-294),
in-process embedder + test-client live transports (35,42,151-164).
Pure-logic sub-surfaces of these areas were verdicted 一致 by source where
the registry surface is a decision/wording/algebra, per-entry below.

## Per-entry verdicts (577)

| # | Surface | Method | Verdict | Evidence |
|---|---|---|---|---|
| 1 | initialize handshake | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 2 | unknown method before initialize | jsonrpc-bytes | 版本漂移 | E1-未知方法表200 vs oracle177(23新方法) |
| 3 | experimental method gate | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 4 | experimental field gate | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 5 | params deserialize errors | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 6 | response encode skip rules | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 7 | error code table | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 8 | overload backpressure | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 9 | stdio framing + watchdog | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 10 | websocket upgrade + origin | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 11 | unix control socket | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 12 | thread start/resume/fork | notification-order | 一致 | E1-live探针+E2源码 |
| 13 | thread turns pagination | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 14 | thread items deferral | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 15 | thread metadata update | notification-order | 一致 | E2源码纯逻辑对照 |
| 16 | thread revert reload | notification-order | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 17 | turn start/item stream | notification-order | 一致 | E1-live探针+E2源码 |
| 18 | turn interrupt/steer | notification-order | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 19 | approval server requests | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 20 | elicitation + user input | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 21 | command exec sessions | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 22 | fs + process processors | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 23 | config read/write | state-compare | 一致 | E1-live探针+E2源码 |
| 24 | mcp stdio connect + tools | notification-order | blocked-live | 需真实MCP server活连 |
| 25 | mcp oauth login guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 26 | account login arms | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 27 | feedback save archive | file-compare | 版本漂移 | feedback/save为源码新方法,oracle无此wire |
| 28 | feedback upload envelope | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 29 | remote control processor | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 30 | daemon remote-control client | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 31 | daemon lifecycle + pid | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 32 | daemon install/update | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 33 | cloud request mapping | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 34 | cloud recovery + parked | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 35 | in-process embedder | notification-order | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 36 | schema TS generation | file-compare | 真不同 | E1-generate stub实测+E2源码 |
| 37 | schema JSON bundle | file-compare | 真不同 | E1-generate stub实测+E2源码 |
| 38 | precomputed schema archives | file-compare | 版本漂移 | E3-golden/schema计数(oracle318 vs 源码335) |
| 39 | crate insta goldens | file-compare | 一致 | E2源码纯逻辑对照 |
| 40 | rollout persistence + resume | file-compare | 真不同 | E1-live探针+E2源码 |
| 41 | sqlite projections | state-compare | 一致 | E1-live探针+E2源码 |
| 42 | test-client harness | notification-order | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 43 | dynamic tool identifier validation | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 44 | thread unsubscribe teardown | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 45 | thread archive subtree | notification-order | 一致 | E1-pass9 crafted subtree archive notifs root/grandchild/child与oracle一致 |
| 46 | elicitation counters | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 47 | thread set name + memory mode | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 48 | memory reset order | state-compare | 一致 | E2源码纯逻辑对照 |
| 49 | thread shell command guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 50 | guardian approve event decode | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 51 | thread loaded list cursor | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 52 | thread search rows status overlay | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 53 | thread read live view overlay | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 54 | thread list common loop | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 55 | daemon remote-control set locked | state-compare | 一致 | E2源码纯逻辑对照 |
| 56 | daemon operation lock flock | state-compare | 一致 | E2源码纯逻辑对照 |
| 57 | daemon background update check | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 58 | daemon installer cancel | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 59 | daemon managed identity hash | file-compare | 一致 | E2源码纯逻辑对照 |
| 60 | remote enable preference inherit | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 61 | remote pairing status code | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 62 | remote enrollment reuse identity | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 63 | remote websocket connection end | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 64 | remote missing app server 404 | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 65 | remote client tracker liveness | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 66 | remote transport event timeout | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 67 | cloud set_active reset | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 68 | cloud reserved frames cap | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 69 | cloud stream end offer | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 70 | cloud idle blocked recovery | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 71 | cloud parked terminal release | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 72 | schema experimental ts filter | file-compare | 一致 | E2源码纯逻辑对照 |
| 73 | schema ts brace scan | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 74 | schema definition collision | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 75 | schema numbered collision | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 76 | schema ref namespace rewrite | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 77 | schema variant title collision | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 78 | schema index entries | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 79 | bespoke late terminal event | notification-order | 一致 | E2源码纯逻辑对照 |
| 80 | bespoke turn started abort | notification-order | 真不同 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 81 | bespoke guardian strict review | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 82 | bespoke guardian completion | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 83 | bespoke command item dedupe | notification-order | 一致 | E2源码纯逻辑对照 |
| 84 | bespoke error arms | notification-order | 一致 | E2源码纯逻辑对照 |
| 85 | bespoke user input degrade | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 86 | bespoke elicitation interrupted | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 87 | message permission profile reject | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 88 | message not initialized | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 89 | connection rpc gate close | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 90 | connection rpc gate auth stale | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 91 | request serialization fifo | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 92 | request serialization shared read | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 93 | request serialization discard closed | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 94 | mcp tool model visibility | jsonrpc-bytes | blocked-live | 需真实MCP server活连 |
| 95 | mcp search model switch | state-compare | blocked-live | 需真实MCP server活连 |
| 96 | mcp stable catalog revisions | state-compare | blocked-live | 需真实MCP server活连 |
| 97 | mcp startup readiness record | state-compare | blocked-live | 需真实MCP server活连 |
| 98 | remote auth token url gate | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 99 | remote initialize metadata | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 100 | remote duplicate request id | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 101 | remote compression negotiation | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 102 | remote compression stats | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 103 | remote progress coalescing | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 104 | websocket auth settings matrix | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 105 | websocket auth bearer header | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 106 | websocket auth jwt claims | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 107 | websocket auth secret files | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 108 | cloud account plugins map | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 109 | cloud model defaults confirm | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 110 | cloud github project origin | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 111 | cloud preview paging | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 112 | cloud realtime closes | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 113 | feedback diagnostics attachment | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 114 | feedback upload retry | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 115 | outgoing cancellation scope | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 116 | outgoing abort pending | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 117 | outgoing context replace | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 118 | outgoing connection closed order | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 119 | outgoing notify unknown id | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 120 | outgoing thread cancel | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 121 | thread goal feature gate | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 122 | thread goal ephemeral | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 123 | thread queue add order | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 124 | thread queue start guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 125 | thread attachment limits | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 126 | thread attachment error class | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 127 | thread delete root validation | notification-order | 一致 | E2源码纯逻辑对照 |
| 128 | project validation | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 129 | project store error downgrade | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 130 | daemon settings defaults | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 131 | daemon settings load for stop | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 132 | daemon settings save merge | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 133 | daemon update policy | state-compare | 一致 | E2源码纯逻辑对照 |
| 134 | daemon diagnostics emit | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 135 | daemon child failure classify | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 136 | remote protocol envelope | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 137 | remote url normalize | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 138 | remote desired state | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 139 | remote enable order | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 140 | remote segment reassembly | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 141 | remote segment split | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 142 | mcp required servers | jsonrpc-bytes | blocked-live | 需真实MCP server活连 |
| 143 | mcp status dormant | state-compare | blocked-live | 需真实MCP server活连 |
| 144 | mcp network policy meta | jsonrpc-bytes | blocked-live | 需真实MCP server活连 |
| 145 | cloud auth currency | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 146 | cloud cli config validate | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 147 | cloud requirements strip | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 148 | cloud title routing | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 149 | cloud title collect | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 150 | crate goldens inventory | file-compare | 版本漂移 | E3-golden/schema计数(oracle318 vs 源码335) |
| 151 | live shutdown state | state-compare | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 152 | live config warnings order | notification-order | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 153 | live startup config fallback | state-compare | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 154 | live no transport guard | jsonrpc-bytes | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 155 | live processor loop exit | notification-order | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 156 | live sqlite recovery | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 157 | live analytics transport | state-compare | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 158 | in-process guaranteed delivery | notification-order | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 159 | in-process sender errors | jsonrpc-bytes | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 160 | in-process start handshake | jsonrpc-bytes | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 161 | in-process duplicate request id | jsonrpc-bytes | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 162 | in-process server request failback | jsonrpc-bytes | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 163 | in-process mcp progress shed | notification-order | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 164 | in-process shutdown drain | state-compare | blocked-live | 活宿主/传输未跑,仅计划登记 |
| 165 | thread resume head guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 166 | thread resume v2 child | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 167 | thread resume workspace restore | state-compare | 一致 | E2源码纯逻辑对照 |
| 168 | thread resume restore gates | state-compare | 一致 | E2源码纯逻辑对照 |
| 169 | thread resume response order | notification-order | 一致 | E2源码纯逻辑对照 |
| 170 | thread fork guard order | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 171 | thread fork boundary | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 172 | thread fork restore gates | state-compare | 一致 | E2源码纯逻辑对照 |
| 173 | thread fork goal inherit | notification-order | 一致 | E2源码纯逻辑对照 |
| 174 | turn start tool output | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 175 | turn input limit | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 176 | turn settings overrides | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 177 | turn steer not submitted | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 178 | turn interrupt decision | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 179 | config read feature injection | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 180 | config batch session defaults | state-compare | 一致 | E1-live探针+E2源码 |
| 181 | config feature enablement | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 182 | config reload scopes | state-compare | 一致 | E1-live探针+E2源码 | pass6验收
| 183 | thread items defer images | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 184 | thread image read | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 185 | thread items store errors | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 186 | thread read view fallback | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 187 | plugin list defaults | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 188 | plugin list empty short circuit | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 189 | plugin list force refetch | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 190 | plugin list inclusion gates | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 191 | plugin list vertical collection | jsonrpc-bytes | blocked-live | 远程目录/市场活后端未跑 |
| 192 | plugin read source xor | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 193 | plugin read share hydration | jsonrpc-bytes | blocked-live | 远程目录/市场活后端未跑 |
| 194 | plugin read onboarding skill | jsonrpc-bytes | blocked-live | 远程目录/市场活后端未跑 |
| 195 | plugin skill read guards | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 196 | plugin share save guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 197 | plugin share workspace targets | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 198 | plugin share disabled wordings | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 199 | plugin uninstall route | jsonrpc-bytes | blocked-live | 远程目录/市场活后端未跑 |
| 200 | plugin uninstall reload failure | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 201 | plugin remote uninstall order | notification-order | blocked-live | 远程目录/市场活后端未跑 |
| 202 | plugin curated conflict filter | state-compare | 一致 | E2源码纯逻辑对照 |
| 203 | plugin visible marketplaces | state-compare | blocked-live | 远程目录/市场活后端未跑 |
| 204 | plugin summary fixed fields | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 205 | plugin remote summary enabled | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 206 | plugin app summaries chunking | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 207 | plugin app metadata failure | jsonrpc-bytes | blocked-live | 远程目录/市场活后端未跑 |
| 208 | plugin marketplace error class | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 209 | plugin install error prefixes | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 210 | plugin uninstall error prefixes | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 211 | plugin catalog error types | state-compare | 一致 | E2源码纯逻辑对照 |
| 212 | plugin catalog error class | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 213 | plugin bundle failure types | state-compare | blocked-live | 远程目录/市场活后端未跑 |
| 214 | plugin operation error dispatch | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 215 | plugin redirect mode | state-compare | 一致 | E2源码纯逻辑对照 |
| 216 | plugin effective change order | notification-order | blocked-live | 远程目录/市场活后端未跑 |
| 217 | filename norm scan | file-compare | 一致 | E4-suite/文件登记对照 |
| 218 | plugin detail installed parts | jsonrpc-bytes | blocked-live | 远程目录/市场活后端未跑 |
| 219 | plugin share context source | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 220 | plugin skill summary shape | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 221 | plugin interface url fields | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 222 | plugin catalog cache mode | state-compare | 一致 | E2源码纯逻辑对照 |
| 223 | thread unloading policy | state-compare | 一致 | E2源码纯逻辑对照 |
| 224 | thread unloading target | state-compare | 一致 | E2源码纯逻辑对照 |
| 225 | thread unloading backoff | state-compare | 一致 | E2源码纯逻辑对照 |
| 226 | thread listener startup outcome | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 227 | thread attach created listener | notification-order | 一致 | E2源码纯逻辑对照 |
| 228 | thread attach raw events inherit | state-compare | 一致 | E2源码纯逻辑对照 |
| 229 | thread ensure listener guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 230 | thread shutdown wait | state-compare | 一致 | E2源码纯逻辑对照 |
| 231 | thread unload without subscribers | notification-order | 一致 | E2源码纯逻辑对照 |
| 232 | thread unload replaced runtime | state-compare | 一致 | E2源码纯逻辑对照 |
| 233 | thread unload closed broadcast | notification-order | 一致 | E2源码纯逻辑对照 |
| 234 | thread listener commands | notification-order | 一致 | E2源码纯逻辑对照 |
| 235 | thread resume command completion | notification-order | 一致 | E2源码纯逻辑对照 |
| 236 | thread goal snapshot | notification-order | 一致 | E2源码纯逻辑对照 |
| 237 | thread populate turns history | state-compare | 一致 | E2源码纯逻辑对照 |
| 238 | thread merge active into page | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 239 | thread stale turn interrupt | state-compare | 一致 | E2源码纯逻辑对照 |
| 240 | thread evicted restore order | state-compare | 一致 | E2源码纯逻辑对照 |
| 241 | thread evicted agent fill | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 242 | thread evicted mcp fill | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 243 | thread evicted read chunks | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 244 | thread evicted missing errors | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 245 | filename norm scan lifecycle | file-compare | 一致 | E2源码纯逻辑对照 |
| 246 | thread listener context fields | state-compare | 一致 | E2源码纯逻辑对照 |
| 247 | thread attach log levels | state-compare | 一致 | E2源码纯逻辑对照 |
| 248 | thread ensure running active | state-compare | 一致 | E2源码纯逻辑对照 |
| 249 | thread unloading wait trigger | state-compare | 一致 | E2源码纯逻辑对照 |
| 250 | thread shutdown slow warning | notification-order | 一致 | E2源码纯逻辑对照 |
| 251 | thread queue changed scoping | notification-order | 一致 | E2源码纯逻辑对照 |
| 252 | thread resolve server request | notification-order | 一致 | E2源码纯逻辑对照 |
| 253 | thread goal snapshot turn id | notification-order | 一致 | E2源码纯逻辑对照 |
| 254 | thread merge same id retain | state-compare | 一致 | E2源码纯逻辑对照 |
| 255 | thread listener started marker | state-compare | 一致 | E2源码纯逻辑对照 |
| 256 | thread closing resume wording | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 257 | thread unload submit failure | state-compare | 一致 | E2源码纯逻辑对照 |
| 258 | thread evicted stored turn match | state-compare | 一致 | E2源码纯逻辑对照 |
| 259 | daemon package root layout | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 260 | daemon managed bin layout | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 261 | daemon stable release name | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 262 | daemon support probe | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 263 | daemon executable identity | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 264 | daemon prepare missing short circuit | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 265 | daemon prepare confirm replace | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 266 | daemon package tree digest | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 267 | daemon package validation | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 268 | daemon release naming pin | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 269 | daemon winget rewrite | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 270 | daemon follows latest marker | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 271 | daemon cli update allowed | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 272 | daemon background update check | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 273 | daemon updater initial delay | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 274 | daemon scheduled policy retry | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 275 | daemon adopt managed updater | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 276 | daemon update once guards | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 277 | daemon installer environment | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 278 | daemon installer stderr tail | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 279 | daemon installer cancel | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 280 | daemon manual update socket | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 281 | daemon manual request frame | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 282 | daemon manual unsupported replace | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 283 | daemon migration cutover | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 284 | daemon migration prepared validation | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 285 | daemon selection history | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 286 | daemon release pruning gates | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 287 | daemon release retirement | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 288 | daemon install lock tools | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 289 | daemon install lock directory steal | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 290 | daemon background env preserve | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 291 | daemon stderr log bounds | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 292 | daemon stderr record queue | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 293 | daemon windows elevation job | state-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 294 | filename norm scan daemon machinery | file-compare | blocked-live | 活执行/安装抓取未跑,纯逻辑已源码对照 |
| 295 | schema ts export order | file-compare | 一致 | E1-pass4 generate dispatch live+E2源码 |
| 296 | schema ts experimental thread item | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 297 | schema ts header workers | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 298 | schema ts prettier gate | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 299 | schema ts index entries | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 300 | schema ts trailing whitespace | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 301 | schema optional nullable params | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 302 | schema filter request arms | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 303 | schema filter type fields | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 304 | schema scan split top level | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 305 | schema scan import prune | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 306 | schema experimental type names | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 307 | schema remove property required | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 308 | schema prune experimental methods | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 309 | schema user verification filter | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 310 | schema json export order | file-compare | 一致 | E1-pass4 generate dispatch live+E2源码 |
| 311 | schema json internal rollout | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 312 | schema json namespace split | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 313 | schema dynamic tool oneof | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 314 | schema emitted at property | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 315 | schema codex error open ended | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 316 | schema strip method variants | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 317 | schema numbered collision panic | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 318 | schema pretty json sort | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 319 | schema bundle assembly | file-compare | 真不同 | E1-generate stub实测+E2源码 |
| 320 | schema bundle collision | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 321 | schema flat v2 bundle | file-compare | 真不同 | E1-generate stub实测+E2源码 |
| 322 | schema flat v2 missing refs | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 323 | schema variant title names | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 324 | schema annotate order | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 325 | schema precomputed archives | file-compare | 版本漂移 | E3-golden/schema计数(oracle318 vs 源码335) |
| 326 | schema precomputed path validation | file-compare | 一致 | E2源码纯逻辑对照 |
| 327 | schema precomputed header strip | file-compare | 一致 | E2源码纯逻辑对照 |
| 328 | goldens committed snapshots | file-compare | 版本漂移 | E3-golden/schema计数(oracle318 vs 源码335) |
| 329 | goldens context snapshot grammar | file-compare | 真不同 | E1-generate stub实测+E2源码 |
| 330 | filename norm scan schema goldens | file-compare | 一致 | E4-suite/文件登记对照 |
| 331 | cloud check reply stream | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 332 | cloud set active resets | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 333 | cloud next event fairness | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 334 | cloud held recovery commit | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 335 | cloud pending recovery notify | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 336 | cloud reserved frames inventory | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 337 | cloud catching up poll | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 338 | cloud stream end recovery offer | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 339 | cloud report loss will retry | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 340 | cloud replace parked promote | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 341 | cloud prepare replacement | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 342 | cloud install voice close | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 343 | cloud detach scoping | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 344 | cloud admit turn disconnect | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 345 | cloud worker start viewer | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 346 | cloud command thread archive | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 347 | cloud prepared resume handle | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 348 | cloud request unsupported surfaces | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 349 | cloud archived error data | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 350 | cloud visible preload supersede | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 351 | cloud events turn status | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 352 | cloud events transcript drops | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 353 | cloud events item summary | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 354 | cloud realtime start guards | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 355 | cloud realtime stop retry | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 356 | cloud realtime exchange split | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 357 | remote client initialize | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 358 | remote client enable wait | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 359 | remote client legacy fallback | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 360 | remote client pairing timeout | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 361 | remote client read classify | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 362 | remote client connect retry | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 363 | remote client ready status shape | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 364 | cloud thread loaded attachments | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 365 | cloud parked terminal release | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 366 | filename norm scan cloud remote | file-compare | 一致 | E4-suite/文件登记对照 |
| 367 | client surface reexports | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 368 | client initialize params shape | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 369 | client runtime start args | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 370 | client command variants | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 371 | client prefer search gate | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 372 | client capacity clamp channels | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 373 | client worker request detach | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 374 | client cancellable methods | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 375 | client auth refresh reject | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 376 | client event stream disable | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 377 | client broken pipe wordings | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 378 | client shutdown sequence | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 379 | handle platform metadata | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 380 | handle cloud only operations | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 381 | handle request routing | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 382 | search preference eligibility | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 383 | search preference rewrite | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 384 | cloud operation inventory | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 385 | cloud receipt semantics | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 386 | cloud recovery release install | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 387 | cloud skill download cancel | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 388 | cloud stream losses fold | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 389 | cloud channel automatic visible | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 390 | cloud next event filtering | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 391 | cloud handle native reads | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 392 | cloud preview login recheck | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 393 | cloud probe restored paging | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 394 | cloud resume watchdog | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 395 | cloud model list errors | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 396 | cloud prepare scoped handle | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 397 | cloud select batch retries | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 398 | cloud request routing order | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 399 | cloud feedback gate | jsonrpc-bytes | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 400 | reply handle single use | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 401 | app server path rules | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 402 | remote address resolution | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 403 | filename norm scan client channel | file-compare | 一致 | E4-suite/文件登记对照 |
| 404 | daemon surface shapes | state-compare | 一致 | E2源码纯逻辑对照 |
| 405 | daemon timing constants | state-compare | 一致 | E2源码纯逻辑对照 |
| 406 | daemon entry preflight | state-compare | 一致 | E1-pass4 daemon/schema dispatch live |
| 407 | daemon environment layout | state-compare | 一致 | E2源码纯逻辑对照 |
| 408 | daemon current installation | state-compare | 一致 | E1-daemon子命令stub实测 |
| 409 | daemon run dispatch | state-compare | 一致 | E1-pass4 daemon/schema dispatch live |
| 410 | daemon output version skip | state-compare | 一致 | E1-daemon子命令stub实测 |
| 411 | daemon start branches | state-compare | 一致 | E1-pass4 daemon/schema dispatch live |
| 412 | daemon fresh start order | state-compare | 一致 | E1-daemon子命令stub实测 |
| 413 | daemon restart settings order | state-compare | 一致 | E1-daemon子命令stub实测 |
| 414 | daemon stop version branches | state-compare | 一致 | E1-pass4 daemon/schema dispatch live |
| 415 | daemon readiness loop | state-compare | 一致 | E1-daemon子命令stub实测 |
| 416 | daemon restart if running lock | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 417 | daemon restart mode resolution | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 418 | daemon restart decision table | state-compare | 一致 | E2源码纯逻辑对照 |
| 419 | daemon restart arm stages | notification-order | 一致 | E1-daemon子命令stub实测 | pass6验收
| 420 | daemon pruning gate | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 421 | daemon bootstrap branch | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 422 | daemon remote set already | state-compare | 一致 | E1-daemon子命令stub实测 | pass6验收
| 423 | daemon remote set change | state-compare | 一致 | E1-daemon子命令stub实测 | pass6验收
| 424 | daemon bootstrap locked order | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 425 | daemon manual socket wait | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 426 | daemon updater eligibility | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 427 | daemon bootstrapped basis | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 428 | daemon missing bin wording | state-compare | 一致 | E2源码纯逻辑对照 |
| 429 | daemon operation lock | state-compare | 一致 | E1-daemon子命令stub实测 |
| 430 | daemon probe exchange | jsonrpc-bytes | 一致 | E1-pass4 daemon/schema dispatch live |
| 431 | daemon probe initialize wait | jsonrpc-bytes | 一致 | E1-pass4 daemon/schema dispatch live |
| 432 | daemon shutdown ack | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 433 | daemon settings defaults validation | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 434 | daemon settings stop salvage | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 435 | daemon settings save merge | file-compare | 一致 | E2源码+E4登记对照,无反证 |
| 436 | daemon settings telemetry tags | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 437 | daemon feature launch merge | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 438 | daemon update policy recovery | state-compare | 一致 | E2源码纯逻辑对照 |
| 439 | daemon telemetry diagnostics | state-compare | 真不同 | E1-daemon子命令stub实测 |
| 440 | filename norm scan daemon lifecycle | file-compare | 一致 | E4-suite/文件登记对照 |
| 441 | thread processor constants | state-compare | 一致 | E2源码纯逻辑对照 |
| 442 | pending metadata staging | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 443 | native runtime roots | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 444 | resume mismatch order | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 445 | resume mismatch sandbox | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 446 | resume mismatch ignored overrides | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 447 | persisted resume merge | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 448 | persisted permission profile | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 449 | dynamic tool identifier | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 450 | dynamic tool function order | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 451 | dynamic tool namespace order | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 452 | thread list id parsing | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 453 | config overrides mapping | state-compare | 一致 | E1-live探针+E2源码 |
| 454 | metadata git field normalize | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 455 | turns pagination algebra | state-compare | 一致 | E1-live探针+E2源码 |
| 456 | backwards cursor sort key | state-compare | 一致 | E1-live探针+E2源码 |
| 457 | items view projection | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 458 | turn status normalization | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 459 | background terminals paging | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 460 | defer item output | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 461 | stored thread conversion | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 462 | display title rules | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 463 | preview from rollout | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 464 | thread store error mappers | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 465 | not materialized wording | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 466 | conversation summary errors | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 467 | obsolete permission profile | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 468 | deserialize order | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 469 | dispatch gates order | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 470 | turn admission classes | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 471 | connection session defaults | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 472 | connection activation | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 473 | finish json initialize order | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 474 | connection closed order | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 475 | daemon restore admission | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 476 | dispatch routing table | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 477 | thread processor test bodies | state-compare | 一致 | E2源码纯逻辑对照 |
| 478 | filename norm scan thread message | file-compare | 一致 | E4-suite/文件登记对照 |
| 479 | bespoke event routing table | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 480 | bespoke guardian assessment | notification-order | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 481 | bespoke turn completion | notification-order | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 482 | bespoke pending interrupts | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 483 | bespoke token count | notification-order | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 484 | bespoke error recording | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 485 | bespoke reply taxonomy | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 486 | bespoke user input fallback | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 487 | bespoke elicitation transition | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 488 | bespoke permissions strict review | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 489 | bespoke file change decision | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 490 | bespoke command decision | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 491 | outgoing cancellation scopes | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 492 | outgoing process reply routing | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 493 | outgoing human approval gate | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 494 | outgoing verification owner | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 495 | outgoing replay algebra | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 496 | outgoing callback gates | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 497 | outgoing pending for thread | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 498 | outgoing checked response | jsonrpc-bytes | 一致 | E2源码+E4登记对照,无反证 |
| 499 | outgoing optional progress | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 500 | outgoing shared timestamp | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 501 | remote websocket constants | state-compare | 一致 | E2源码纯逻辑对照 |
| 502 | remote outbound ack algebra | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 503 | remote chunk observation | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 504 | remote delivery recording | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 505 | remote status publisher | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 506 | remote reconnect backoff | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 507 | remote auth change wait | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 508 | remote connect headers | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 509 | remote connect http outcomes | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 510 | remote enrollment cas | state-compare | blocked-live | 需活后端/账号/网络,本遍未跑 |
| 511 | remote writer loop | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 512 | remote reader loop | notification-order | 一致 | E2源码+E4登记对照,无反证 |
| 513 | upstream test bodies bespoke outgoing websocket | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 514 | filename norm scan bespoke outgoing remote | file-compare | 一致 | E4-suite/文件登记对照 |
| 515 | crate census five crates | file-compare | 一致 | E4-suite/文件登记对照 |
| 516 | file census app-server src | file-compare | 一致 | E4-suite/文件登记对照 |
| 517 | file census protocol | file-compare | 一致 | E4-suite/文件登记对照 |
| 518 | file census client | file-compare | 一致 | E4-suite/文件登记对照 |
| 519 | file census daemon | file-compare | 一致 | E4-suite/文件登记对照 |
| 520 | file census test-client | file-compare | 一致 | E4-suite/文件登记对照 |
| 521 | suite census files | file-compare | 一致 | E4-suite/文件登记对照 |
| 522 | suite harness determination | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 523 | suite v2 determination | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 524 | thread start gate order | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 525 | thread start reviewer roots | state-compare | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 526 | thread start task plan | notification-order | 一致 | E1-pass8 start provider/config/project errors byte-equal | pass8验收 |
| 527 | thread start implicit trust | state-compare | 一致 | E1-pass8 trust persist git-root; disable field drift 622 | pass8验收 |
| 528 | thread start warnings diff | notification-order | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 529 | thread start dynamic count | state-compare | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 530 | thread start history default | state-compare | 一致 | E1-live探针+E2源码 |
| 531 | thread start reserve order | state-compare | 一致 | E2源码纯逻辑对照 |
| 532 | thread start create errors | jsonrpc-bytes | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 533 | thread start response sequence | notification-order | 一致 | E1-live探针+E2源码 |
| 534 | thread resume outer order | state-compare | 一致 | E2源码纯逻辑对照 |
| 535 | thread resume permit retry | state-compare | 真不同 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 536 | thread resume daemon recovery | state-compare | 真不同 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 537 | thread resume history source | state-compare | 一致 | E1-pass8 history preview/status/materialize; read preview 621 | pass8验收 |
| 538 | thread resume shared recheck | state-compare | 真不同 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 539 | thread resume goal drain | notification-order | 真不同 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 540 | thread resume deprecation once | notification-order | 一致 | E1-pass8 deprecation per resume/fork matches oracle | pass8验收 |
| 541 | thread resume multi-agent child | jsonrpc-bytes | 真不同 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 542 | thread resume root restore | jsonrpc-bytes | 一致 | E1-pass9 roots restore/retarget/override/invalid -32602措辞与oracle一致 |
| 543 | thread resume override restore | state-compare | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 544 | thread resume running history | jsonrpc-bytes | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 545 | thread resume running isolated | jsonrpc-bytes | 一致 | E1-pass8 unmaterialized no-rollout; isolated rejection source, drift 622 | pass8验收 |
| 546 | thread resume running stale path | jsonrpc-bytes | 一致 | E1-selftest stale path wording+E2源码 | pass7验收 |
| 547 | thread resume mismatch shutdown | state-compare | 一致 | E2源码纯逻辑对照 |
| 548 | thread resume mismatch warn | state-compare | 一致 | E2源码纯逻辑对照 |
| 549 | thread resume attach history | state-compare | 一致 | E1-pass8 history persist + resume again matches | pass8验收 |
| 550 | thread fork gate order | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 551 | thread fork prediction inherit | jsonrpc-bytes | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 552 | thread fork prepared paginated | jsonrpc-bytes | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 553 | thread fork settings restore | state-compare | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 554 | thread fork goal inherit | state-compare | 一致 | E1-pass8 defer inherit/plain none, notif order matches | pass8验收 |
| 555 | thread fork error mapping | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 556 | thread fork response sequence | notification-order | 一致 | E1-live探针+E2源码 |
| 557 | thread list gate order | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 558 | thread list relation filter | state-compare | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 |
| 559 | thread list sort defaults | state-compare | 一致 | E1-live探针+E2源码 |
| 560 | thread list backwards cursor | state-compare | 一致 | E1-live探针+E2源码 |
| 561 | thread search term gates | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 562 | thread search batch dedupe | state-compare | 一致 | E2源码纯逻辑对照 |
| 563 | thread search cancel mapping | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 564 | thread read inner wording | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 565 | thread revert gates | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 566 | thread revert shutdown drain | notification-order | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 567 | thread revert receipt retire | state-compare | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 568 | thread revert reload errors | jsonrpc-bytes | 一致 | E1-live探针(mock核/无持久化/通知序)+E2源码 | pass6验收
| 569 | thread archive subtree | state-compare | 一致 | E1-pass9 crafted subtree archived state+descendants skipped,selftest |
| 570 | thread archive order | state-compare | 一致 | E1-live探针+E2源码 |
| 571 | thread unarchive wording | jsonrpc-bytes | 一致 | E1-live探针+E2源码 |
| 572 | thread metadata inner gates | jsonrpc-bytes | 一致 | E2源码纯逻辑对照 |
| 573 | clear-out live classification | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 574 | clear-out integrator classification | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 575 | clear-out differential classification | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 576 | clear-out uncopied empty | state-compare | 一致 | E2源码+E4登记对照,无反证 |
| 577 | filename norm scan thread inner suite | file-compare | 一致 | E4-suite/文件登记对照 |
| 578 | item notification startedAtMs shape | jsonrpc-bytes | 一致 | E1-live探针+E2源码,修复轮一 |
| 579 | agent item started empty text | notification-order | 一致 | E1-live探针+E2源码,修复轮一 |
| 580 | remoteControl status after initialized | notification-order | 一致 | E1-live探针+E2源码,修复轮一 |
| 581 | thread search result row shape | jsonrpc-bytes | 一致 | E2源码,修复轮一 |
| 582 | thread items list entry rows | jsonrpc-bytes | 一致 | E2源码,修复轮一 |
| 583 | login id uuid shape | jsonrpc-bytes | 一致 | E2源码,修复轮一 |
| 584 | config read layers skip | jsonrpc-bytes | 一致 | E1-live探针+E2源码,修复轮一 |
| 585 | model list pagination algebra | jsonrpc-bytes | 一致 | E2源码,修复轮一 |
| 586 | deprecation notice paginated hydration | notification-order | 一致 | E1-live探针+E2源码,修复轮一 |
| 587 | sha256 K constant typo | state-compare | 一致 | E1-selftest fingerprint vs oracle version |
| 588 | unix control socket websocket + sigpipe + per-connection session | notification-order | 一致 | E1-oracle daemon version/stop vs occx socket |
| 589 | notification payload descriptors missing from tables | file-compare | 一致 | E2-表内无通知 payload 描述,surface fallback | pass6验收
| 590 | sqlite projection residual fork turn tokens sandbox shape | state-compare | 一致 | E1-pass4 threads2=oracle,fork turn row多1,tokens_used=0,sandbox_policy wire形 |
| 591 | system skills install missing fresh home | file-compare | 一致 | E1-pass4 skills/list空,oracle .system 5 skills;形状已修 |
| 592 | catalog contents source newer models features | jsonrpc-bytes | 版本漂移 | E1-model 12 vs oracle 8,features 265 vs 182,源码52baeae |
| 593 | schema ts overshoot doc comments | file-compare | 真不同 | E1-ts 994 vs 源码851/oracle748,无doc注释 |
| 594 | config read source new keys features providers | jsonrpc-bytes | 版本漂移 | E1-code_mode/responses/rollout_trace+7 feature+4 provider字段为源码新 |
| 595 | rollout line inventory core lines | file-compare | 真不同 | E1-rollout 5行 vs oracle 14行,turn_context/response_item为core线 |
| 596 | account read userId source new | jsonrpc-bytes | 版本漂移 | E2-v2/account.rs user_id字段源码新 |
| 597 | thread archive trailing notifications async | notification-order | 一致 | E1-oracle archive窗内tokenUsage/status尾随,occx同步 | pass6验收
| 598 | daemon bootstrap update remote arms root dispatch | state-compare | 一致 | E1-pass13 root分发后四臂+version/stop/restart fresh-home输出/文件集与oracle一致 | pass13验收 |
| 599 | system skills source new samples | file-compare | 版本漂移 | E1-occx7 skills vs oracle5,create-statusline/match-settings为源码新 |
| 600 | config batch typed validation | jsonrpc-bytes | 一致 | E1-model整数batchWrite错误字节一致 |
| 601 | dynamic tools internal tuple decode | jsonrpc-bytes | 一致 | E1-thread/start dynamicTools function形接受 |
| 602 | thread delete forked history guard | jsonrpc-bytes | 一致 | E1-delete被fork引用拒绝措辞一致 |
| 603 | thread metadata gitinfo patch | jsonrpc-bytes | 一致 | E1-gitInfo写入+stored投影一致(漂移字段外) |
| 604 | readstate initial revision changed notify | notification-order | 一致 | E1-initial:uuid+turn尾readState/changed序一致 |
| 605 | schema union definitions arm shapes | file-compare | 一致 | E1-union definitions内联+arm id/title,missing ref 0 |
| 606 | config approval sandbox reviewer defaults not reaching thread start | state-compare | 一致 | E1-pass6 config never vs occx on-request,已修overlay |
| 607 | turn steer interrupt missing thread wording | jsonrpc-bytes | 一致 | E1-pass6 thread not loaded vs oracle not found,已修 |
| 608 | thread fork prediction guards missing | jsonrpc-bytes | 一致 | E1-pass6三guard措辞一致 |
| 609 | thread archive already archived success | jsonrpc-bytes | 一致 | E1-pass6 archive again no rollout措辞一致 |
| 610 | thread delete status changed missing | notification-order | 一致 | E1-pass6 delete notifs一致 |
| 611 | userMessage text_elements missing | jsonrpc-bytes | 一致 | E1-pass6 turn item text_elements已补 |
| 612 | daemon pid path format identity interop | state-compare | 一致 | E1-daemon互操作start/version/stop,pid record identity |
| 613 | thread resume tokenUsage goal replay missing | notification-order | 一致 | E1-pass6 resume notifs一致 |
| 614 | thread revert guards notifications readstate | notification-order | 一致 | E1-pass6 revert三通知+bogus/ephemeral措辞一致 |
| 615 | thread unarchive active writer wording | jsonrpc-bytes | 一致 | E1-pass6 unarchive loaded措辞一致 |
| 616 | turn arms accepted stored unloaded thread | jsonrpc-bytes | 一致 | E1-pass7 turn/start archived/unarchived -32600 thread not found与oracle一致,steer/interrupt selftest |
| 617 | resume ignored ephemeral archived history path precedence | jsonrpc-bytes | 一致 | E1-pass7 ephemeral no rollout与oracle一致,archived/history/path selftest |
| 618 | paginated resume deprecation keyed on thread object | notification-order | 一致 | E2-stored source paginated+includeTurns, history resume不发notice |
| 619 | resume unmaterialized running no rollout | jsonrpc-bytes | 一致 | E1-pass8 start/resume no-rollout, goal/name materialize, stale path after materialize |
| 620 | goal objective preview cold restore status | jsonrpc-bytes | 一致 | E1-pass8 goal preview, cold resume preview+status/changed, history preview |
| 621 | history resume read preview divergence | jsonrpc-bytes | 一致 | E1-pass9验收 history preview only in response,read/list/cold preview '' |
| 622 | disableImplicitProjectTrust isolated resume oracle drift | jsonrpc-bytes | 版本漂移 | E1-oracle alpha.9 ignores disable field + accepts isolated resume; source rejects both |
| 623 | schema granular RequestId UserInput double-option wires | file-compare | 一致 | E1-identical JSON 225->228/318, diff 90->87, TS 156/748 unchanged |
| 624 | cold hydration stored threads | jsonrpc-bytes | 一致 | E1-pass9验收 cold list/read/archive/unarchive与oracle一致 |
| 625 | schema systematic residuals | file-compare | 一致 | E1-pass9验收 JSON identical 228->231,TS 156->479 |
| 626 | daemon identity aliases | state-compare | 一致 | E1-pass9验收 blake3 identity+feature alias merge |
| 627 | subagent source wire list filter | jsonrpc-bytes | 一致 | E1-pass9 crafted child source/list default排除/parentScoped包含与oracle一致 |
| 628 | unarchive subtree alpha root only | state-compare | 版本漂移 | E1-oracle alpha.9 unarchive root only,source restores subtree;occx follows source |
| 629 | schema TS doc bigint optional dual | file-compare | 一致 | E1-pass10 TS identical 479->555/748,JSON 231->232/318 |
| 630 | daemon update policy managed requirements | state-compare | 一致 | E2-update_policy.rs+selftest parser,manual update ensure_allowed供给 |
| 631 | schema systematic round10 residuals | file-compare | 一致 | E1-pass11 TS identical 555->606/748,JSON 232/318 targeted defects fixed |
| 632 | daemon recovery discard pruning tail | state-compare | 一致 | E2-lib.rs/thread_recovery.rs+selftest stop discards snapshot,bin dispatch still root |
| 633 | jsonrpc deep scan response shapes | jsonrpc-bytes | 一致 | E1-fresh-home probe memory/diagnostics/remoteControl/gateway/collaboration/skills/hooks empty cwds fixed+selftest |
| 634 | jsonrpc deep scan error wording | jsonrpc-bytes | 一致 | E1-probe mcp resource -32603,name/set no-rollout,thread/list cursor,params array/null fixed+selftest |
| 635 | config/read layered nulls | jsonrpc-bytes | 一致 | E1-probe provider/approval/sandbox null when config.toml silent,session defaults not layered |
| 636 | realtime v3 voice order | jsonrpc-bytes | 版本漂移 | E1-oracle aube/bubbie catalog absent from source baseline,occx transcribed list |
| 637 | experimentalFeature catalog registry | jsonrpc-bytes | 版本漂移 | E1-probe catalog/stage/display differ,source registry newer than alpha.9 |
| 638 | schema internal tuple arms twin docs | file-compare | 一致 | E1-pass12 TS identical 606->617/748,JSON 232/318 39文件向oracle靠拢无回归 |
| 639 | thread inner partial update validation | jsonrpc-bytes | 一致 | E1-fresh-home probe goal/unsubscribe/elicitation/bgTerminals/metadata/memoryMode fixed+selftest |
| 640 | protected daemon socket rendezvous physical lock connect canonicalize | state-compare | 一致 | E1-oracle unix/daemon layout+selftest symlink/physical0600/lock/second-bind/guard/long-path ENOENT |
| 641 | daemon four-arm lock settings file side effects | file-compare | 一致 | E1-oracle fresh-home bootstrap/update/enable/disable file sets+driver selftest; bin dispatch 598 |
| 642 | daemon identity blake3 native-int digest speed | state-compare | 一致 | E1-empty digest+incremental equivalence selftest,daemon start pid publication no longer hash-stalled |
| 643 | thread ephemeral gates queue section settings timeline items read | jsonrpc-bytes | 一致 | E1-oracle ephemeral script SAME responses+selftest goal/queue/section/turns/read/items/settings |
| 644 | schema round12 approvals flatten deny login gitinfo optional | file-compare | 一致 | E1-bin generate JSON identical 232->233/318,TS 617->620/748,targeted defects fixed |
| 645 | thread start resolved defaults model profile sandbox | jsonrpc-bytes | 一致 | E1-fresh-home defaults/permissions/sandbox/config overrides形状序一致,model名catalog漂移 | pass13验收 |
| 646 | queue autostart timeline ordinal settings profile resolution | notification-order | 真不同 | E1-queue autostart+settings named profile已修,timeline/items分页已修651,ordinal仍受core行缺失偏移595 |
| 647 | schema experimental nested types retained | file-compare | 一致 | E1-bin generate TS identical 620->638/748,ora-only 31->6,bundle nested definitions补齐 | pass13验收 |
| 648 | unmaterialized read includeTurns turns list gate | jsonrpc-bytes | 一致 | E1-fresh-home oracle/occx -32601 list_turns is not supported yet | pass13验收 |
| 649 | settings snapshot order named profile clientTurnId | notification-order | 一致 | E1-settings快照声明序+environments,named profile错误措辞,queue/turn clientTurnId null | pass13验收 |
| 650 | daemon update loop worker restart decision manual request | state-compare | 一致 | E1-selftest worker manual socket unsupported+SIGTERM,installer env/tail,restart table;root dispatch+http supply pending |
| 651 | timeline items pagination cursor gates | notification-order | 一致 | E1-oracle missing/unmaterialized -32601 gates+selftest desc/cursor/anchor/turnCompleted;ordinal core-line shift 646 |
| 652 | schema method descriptions websearch active profile ts | file-compare | 一致 | E1-generate TS identical 638->639/748 WebSearchItem identical,JSON 233/318,method arm descriptions |
| 653 | daemon prepare packages dir pid-loop readiness envelope promote | state-compare | 一致 | E1-bin pid-update-loop check?/update/bogus frames byte-equal oracle,bootstrap/restart packages dir;selftest promote+four-arm |
| 654 | schema stable page response dynamic tool response file | file-compare | 一致 | E1-generate JSON ora-only 3->0 identical 233/318,TS identical 639->640/748,flat bundle identical 559->560 |
| 655 | thread turns list unmaterialized missing wording | jsonrpc-bytes | 一致 | E1-oracle unmaterialized -32600 not-materialized,missing thread not loaded;selftest pin |
| 656 | read includeTurns state flip resume stored model | state-compare | 一致 | E1-oracle paginated read persist flip resume/turns -32601+deprecation,stored model null,legacy read -32600;selftest pin,pass17验收 |
| 657 | environment request validation start turn | jsonrpc-bytes | 一致 | E1-oracle unknown/duplicate/relative/oversized/root wording byte-equal;selftest pin |
| 658 | dynamic tool validation reserved duplicate schema | jsonrpc-bytes | 一致 | E1-oracle duplicate/reserved/functions/singleton-null wording byte-equal;selftest pin |
| 659 | thread list limit clamp cursor anchor | jsonrpc-bytes | 一致 | E2-THREAD_LIST default25 clamp[1,100],cursor {ms}\|{id} anchor+tie-break;selftest page pin |
| 660 | thread fork unmaterialized source gate | jsonrpc-bytes | 一致 | E1-oracle fresh fork/exclude/ephemeral no rollout;selftest pin |
| 661 | upstream unit test surface registry | state-compare | 一致 | E4-UNIT-TEST-SCAN.md 421 cases verdict+evidence,roots clustered |
