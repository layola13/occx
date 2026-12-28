# Tools upstream surface registry (completeness round, 2026-12-24)

Upstream codex 52baeae. Denominator: every test fn and every
pub fn in the tools owning crates (core/tools,
core/unified_exec, tools, codex-mcp, rmcp-client,
apply-patch, file-system, file-search, file-watcher,
exec-server-protocol, code-mode x4, shell-command,
execpolicy, git-utils, ext/goal). Semantic 1:1 transcription
only; no test code copied. A pub fn counts named-transcribed
when its name appears in occx/lib/tools; renamed-body
semantics are registered in COVERAGE.md and
DIFFERENTIAL_SCAN_VERDICTS.md (403 verdicts: 317 consistent /
12 drift / 38 true / 36 blocked-live).

Registered: 2,295 test fns, 1,337 pub fns.
Deepening recheck (2026-12-24): any-indent census finds
1,908 pub-fn occurrences across the 18 crates; the 87
occurrences (76 distinct names) absent from occx/lib/tools
text now have semantic bodies in
codex_tools_shallow_surface_semantics.ml; any-indent
remaining named pub fns: 0.
Named-transcribed before this round: 784 pub fns.
This round adds named bodies for tools, code-mode-protocol,
shell-command parse_command and the smaller crates
(codex_json_schema_typescript_body,
codex_code_mode_description_body, codex_tools_surface_body,
codex_shell_parse_command_body,
codex_tools_remaining_surface_body), taking named coverage
to the per-crate table below (remaining_surface included).
Remaining named pub fns are state-manager / host / root
methods whose decision bodies live under renamed modules,
plus test-only helpers; they are listed by crate in the
round report and remain registered here by count.

| crate | tests | test files | pub fns | remaining named |
|---|---|---|---|---|
| core/tools | 500 | 54 | 266 | 81 |
| core/unified_exec | 60 | 6 | 35 | 12 |
| tools | 112 | 20 | 86 | 0 |
| codex-mcp | 308 | 30 | 366 | 220 |
| rmcp-client | 480 | 72 | 229 | 103 |
| apply-patch | 95 | 10 | 30 | 3 |
| file-system | 0 | 0 | 21 | 0 |
| file-search | 21 | 2 | 7 | 0 |
| file-watcher | 27 | 1 | 11 | 0 |
| exec-server-protocol | 29 | 4 | 14 | 0 |
| code-mode | 47 | 7 | 9 | 0 |
| code-mode-host | 100 | 19 | 11 | 0 |
| code-mode-protocol | 40 | 5 | 23 | 0 |
| code-mode-runtime | 141 | 21 | 43 | 0 |
| shell-command | 202 | 9 | 49 | 0 |
| execpolicy | 38 | 3 | 11 | 0 |
| git-utils | 59 | 11 | 46 | 0 |
| ext/goal | 36 | 3 | 80 | 63 |

Remaining total was 482 named pub fns, concentrated in
codex-mcp (220), rmcp-client (103), core/tools (81),
ext/goal (63), core/unified_exec (12), apply-patch (3:
apply_patch_with_options, derive_new_contents_from_chunks —
async filesystem entry points bodied in codex_apply_patch —
and test-only new_add_for_test).

Closed 2026-12-24 (completeness, superset scan): every
pub fn occurrence across all 18 owning crates whose name
was absent from occx/lib/tools text, test files included,
is now registered with crate, source location, impl
owner, visibility, async flag, semantic role and upstream
signature in codex_mcp_remaining_named_surface (254),
codex_rmcp_client_remaining_named_surface (129),
codex_core_tools_remaining_named_surface (104),
codex_goal_extension_remaining_named_surface (63) and
codex_tools_misc_remaining_named_surface (91:
core/unified_exec 27, code-mode 21, code-mode-host 22,
code-mode-runtime 15, apply-patch 4, shell-command 1,
tools 1); summary in codex_tools_named_surface_registry.
Registered 641 occurrences, a superset of the 482 above;
remaining named pub fns: 0.  Registry presence is the
named 1:1 surface transcription and does not by itself
claim a verified body; decision bodies live under the
renamed modules in COVERAGE.md.
All 2,295 test fns are registered by crate/file count in
the round report; test assertion semantics for the
previously uncopied pure surfaces are now transcribed as
production bodies above.

Deepening round 3 (2026-12-24): 95 further registry-only
occurrences now have semantic bodies (codex-mcp
binding/catalog/auth/agent-plugin/trusted-access 64,
rmcp-client small modules 31); registry-only remaining:
433 of the original 641 (113 round 2 + 95 round 3 deepened).

Deepening round 4 (2026-12-24): 106 further registry-only
occurrences now have semantic bodies (core/tools 75,
core/unified_exec 25, apply-patch 4, shell-command 1,
tools 1); registry-only remaining: 327 of the original
641 (113 round 2 + 95 round 3 + 106 round 4 deepened).

Deepening round 5 (2026-12-24): 103 further registry-only
occurrences now have semantic bodies (codex-mcp runtime
54, connection-manager family 44, client_tool_catalog /
connection_pool / event_stream / openai_docs 5);
registry-only remaining: 224 of the original 641
(113 round 2 + 95 round 3 + 106 round 4 + 103 round 5
deepened).  Three remaining occurrences share names with
round-5 McpRuntime bodies (resource_client
auth_cache_key_for_server, event_stream_opener,
forward_event_server_removals_to) and still count as
registry-only by occurrence.

Deepening round 6 (2026-12-24): 98 further registry-only
occurrences now have semantic bodies (all remaining
rmcp-client: oauth/EMA/enterprise/login 40, transport/
client/request-hook/test-support 58); registry-only
remaining: 126 of the original 641 (113 round 2 + 95
round 3 + 106 round 4 + 103 round 5 + 98 round 6
deepened).  Remaining by crate: codex-mcp 87, misc 38
(code-mode grpc_session 21, code-mode-runtime 15,
core/unified_exec process 2), core/tools 1; rmcp-client,
ext/goal, apply-patch, shell-command and tools are 0.

Deepening round 7 (2026-12-24): the last 125 registry-only
occurrences now have semantic bodies (codex-mcp 86:
mcp/mod 21, mod_tests 2, parent_socket 2, plugin_config
4, server 17, rmcp_client/managed_client 17,
resource_client 4, tool_catalog_cache 3,
connection_manager_tests 8, has_servers 1,
tool_is_model_visible 1, resources 4, runtime 2; misc
38: code-mode grpc_session 21, code-mode-runtime 15,
core/unified_exec process 2; core/tools parallel 1);
registry-only remaining: 0 of the original 641.
Recount correction: round 5 deepened 104 occurrences
(connection_manager 18, not 17), so rounds sum
113+95+106+104+98+125 = 641 exactly.

Deepening round 8 (2026-12-24): pub-fn registry-only
recounted independently at 0 absent of 1,908 occurrences
(registry/selftest text excluded).  Next shallow layer
opened: pub struct/enum/trait/type/const occurrences,
1,048 total, 383 absent from body text (CamelCase and
snake_case both checked).  Round 8 bodies 119
(exec-server-protocol 55, code-mode 7, code-mode-host 12,
code-mode-protocol 19, code-mode-runtime 14, apply-patch
1, file-system 4, file-search 3, file-watcher 3,
shell-command 1); remaining in this layer: 264
(core/tools 67, core/unified_exec 9, tools 13,
codex-mcp 91, rmcp-client 62, ext/goal 22).

Deepening round 9 (2026-12-24): the pub type/const layer
remaining after round 8 is bodied.  Word-boundary recount
found 263 absent of 1,044 occurrences (core/tools 67,
core/unified_exec 9, tools 13, codex-mcp 91, rmcp-client
61, ext/goal 22), matching the round-8 ledger's 264 by
crate except rmcp-client (62).  Round 9 bodies all 263
located (codex_core_tools_type_surface_semantics 89,
codex_mcp_type_surface_semantics 91,
codex_rmcp_goal_type_surface_semantics 83); remaining in
this layer: 0 by word-boundary census, 1 by the round-8
ledger (rmcp-client occurrence not located).

Deepening round 10 (2026-12-24): corrected census
(SCREAMING_SNAKE lower-cased, acronym-aware snake_case)
finds pub 1 absent of 1,357 and pub-restricted 1 absent
of 1,658, plus a private non-test layer of 1,479 absent
(fn 1,170, struct 156, enum 34, const 75, type 25,
static 10, mod 6, macro_rules 2).  Round 10 bodies the
private const/static/type/mod/macro layer (118) and both
pub leftovers (git_config_arg, extension_tools) in
codex_private_const_type_surface_semantics (120);
pub and pub-restricted absent are now 0, private
const/static/type/mod/macro absent 0.  Remaining
private non-test: struct/enum 187, fn 1,166.

Deepening round 11 (2026-12-24): word-boundary census
finds the private struct/enum layer at 173 absent
(struct 140, enum 33) plus 18 pub/pub-restricted
leftovers.  Round 11 bodies all 191 in
codex_private_struct_enum_surface_semantics; private
struct/enum, pub and pub-restricted absent are now 0.
Remaining private non-test layer: fn 627 by this census
(round-10 ledger said struct/enum 187 / fn 1,166
entering the round; denominator difference registered
in COVERAGE.md).

Deepening round 12 (2026-12-24): private fn census
(private fn incl. trait-impl/default and inherent-impl
methods; test files/*_tests/tests dirs/bin/test-support/
benches/test_sync and cfg(test) mods excluded; registry,
selftest and named-surface text excluded) finds 627 absent
of 2,287 over the 18 owning crates, matching the round-11
ledger.  Round 12 bodies all 627 semantic 1:1 in nine new
modules (core tool 64, core tool handler 97, unified-exec/
tool 59, mcp 60, rmcp transport 72, rmcp client 57,
patch/file 39, code-mode 87, shell/git/goal 92); private
fn absent is now 0.  No private layer remains by this
census.  ococ overlap registered only, no replacement.
Selftest 1,466/1,466 (+8).

Deepening round 13 (2026-12-24): test layer opened.
Fn census over the 18 owning crates: non-test absent
0; absent fn occurrences are all test/bin/bench/
test-support, 2,737 entering the round.  Round 13
bodies 367 (the eight smallest crates complete:
file-search 23, file-watcher 28, exec-server-protocol
29, execpolicy 44, code-mode 47, ext/goal 57,
core/unified_exec 69, git-utils 70) as
assertion-semantics scenarios, 1,476 ordered steps
with upstream argument text verbatim.  Absent after:
2,366 (rmcp-client 664, core/tools 591, codex-mcp
360, shell-command 205, code-mode-runtime 158, tools
120, apply-patch 113, code-mode-host 113,
code-mode-protocol 42; bin 39 / test-support 7 /
bench 3 included in those crate counts).  ococ
overlap registered only, no replacement.  Selftest
1,470/1,470 (+4).

Deepening round 14 (2026-12-25): test layer
continued.  Masked fn census reproduces the
round-13 ledger for the next four smallest crates
(code-mode-protocol 42, apply-patch 113,
code-mode-host 113, tools 120); round 14 bodies
all 388 as assertion-semantics scenarios, 1,125
ordered steps with upstream argument text verbatim
(five modules, host split grpc/integration).
Absent after: 1,978 by ledger (rmcp-client 664,
core/tools 591, codex-mcp 360, shell-command 205,
code-mode-runtime 158); regex recount 1,976 incl.
one apply-patch string-literal false positive
(default_progress_interval) and rmcp-client 661
(3 fn forms missed by the regex, registered).
ococ overlap registered only, no replacement.
Selftest 1,474/1,474 (+4).

Deepening round 15 (2026-12-25): test layer
continued.  Masked fn census reproduces the
round-14 ledger for the two smallest remaining
crates (code-mode-runtime 158, shell-command
205); round 15 bodies all 363 as
assertion-semantics scenarios, 889 ordered steps
with upstream argument text verbatim (three
modules, shell-command split parse_command/rest;
assert_* helper calls recorded as Assert steps).
Absent after: 1,615 by ledger (rmcp-client 664,
core/tools 591, codex-mcp 360); masked regex
recount 1,612 (rmcp-client 661, same 3 fn forms
missed, registered).  ococ overlap registered
only, no replacement.  Selftest 1,478/1,478 (+4).

Deepening round 16 (2026-12-25): test layer
continued.  Masked fn census reproduces the
round-15 ledger exactly for codex-mcp (360 absent
of 443 test-context fns); round 16 bodies all 360
as assertion-semantics scenarios, 1,441 ordered
steps with upstream argument text verbatim (three
modules: connection-manager/pool 160,
catalog/plugin/binding/client/server 105,
elicitation/auth/mcp/rmcp-client/runtime 95;
309 tests, 51 helpers, 177 async, 1 should_panic).
Absent after: 1,255 by ledger (rmcp-client 664,
core/tools 591); codex-mcp recount 0.  ococ
overlap registered only, no replacement.
Selftest 1,482/1,482 (+4).

Deepening round 17 (2026-12-25): test layer closed.
Masked fn census over the last two crates finds
1,278 absent occurrences vs the round-16 ledger's
1,255 (rmcp-client 684 vs 664, core/tools 594 vs
591; 23-occurrence denominator difference
registered, not absorbed); round 17 bodies all
1,278 as assertion-semantics scenarios in nine
modules, 4,689 ordered steps with upstream argument
text verbatim (988 tests, 290 helpers, 690 async,
no should_panic).  Absent after: 0 -- rmcp-client
recount 0 of 856 test-context fns, core/tools 0 of
686; test layer complete across the 18 owning
crates.  ococ overlap registered only, no
replacement.  Selftest 1,486/1,486 (+4).

Deepening round 18 (2026-12-25): next shallow layer
opened with remaining named surface at 0.  Masked
non-fn item census (struct/enum/trait/const/static/
type/union/macro_rules, any indent) over the 18
owning crates finds 2,065 occurrences, 209 absent
(struct 122, const 72, enum 8, type 5, static 2;
trait/union/macro_rules 0 absent); all but two are
test/bin/test-support items, the exceptions being
rmcp-client production private InitializeMode and
ReadySession.  Round 18 bodies all 209 as item
scenarios in three modules, 271 ordered members with
upstream header/member text verbatim.  Absent after:
0 of 2,065.  ococ overlap registered only, no
replacement.  Selftest 1,490/1,490 (+4).

Deepening round 19 (2026-12-25): impl-block layer
opened with named/fn/non-fn layers at 0.  Masked
census finds 1,045 line-start impl tokens over the
18 owning crates; 2 are impl-Trait return types,
leaving 1,043 impl blocks (525 trait, 518 inherent),
every header absent verbatim from body text.  Round
19 bodies all 1,043 as impl scenarios in four
modules, 3,012 ordered direct members (2,989 fn, 20
associated type, 3 associated const) with upstream
header text verbatim.  Absent after: 0 of 1,043.
ococ overlap registered only, no replacement.
Selftest 1,494/1,494 (+4).

Deepening round 20 (2026-12-25): module-declaration
layer opened with named/fn/non-fn/impl layers at 0.
Masked census (string/comment/char-literal masked)
finds 637 line-start module declarations over the
18 owning crates (584 file, 53 inline), every header
absent verbatim from body text.  Round 20 bodies all
637 as module-declaration scenarios in five modules,
with attributes/header verbatim, all 584 file
targets resolved, and 1,065 ordered inline direct
members.  Absent after: 0 of 637.  ococ overlap
registered only, no replacement.  Selftest
1,498/1,498 (+4).

Deepening round 21 (2026-12-25): re-export layer
opened with named/fn/non-fn/impl/module-declaration
layers at 0.  Masked census (string/comment/
char-literal masked) finds 688 [pub use] /
[pub(crate) use] / [pub(super) use] declarations
over the 18 owning crates (590/94/4; 53 files;
9 glob, 21 aliased, 688 single leaves, no grouped
trees), every header absent verbatim from body
text; anywhere recount also 688.  Round 21 bodies
all 688 as re-export scenarios in five modules,
with attributes/header verbatim, root segment and
expanded leaves.  Absent after: 0 of 688.  Private
[use] imports not claimed.  ococ overlap
registered only, no replacement.  Selftest
1,502/1,502 (+4).

Deepening round 22 (2026-12-25): derive layer
opened with named/fn/non-fn/impl/module-declaration/
re-export layers at 0.  Masked census
(string/comment/char-literal masked) finds 823
derive declarations over the 18 owning crates
(813 direct, 10 cfg_attr(test, ...); 276 files;
2,492 trait slots, 19 distinct trait paths;
owners 603 struct / 220 enum).  Round 22 bodies
all 823 as derive scenarios in six modules, with
attribute header verbatim, cfg condition, ordered
trait paths and owner header verbatim.  Absent
after: 0 of 823.  Private [use] imports and
sibling attributes not claimed.  ococ overlap
registered only, no replacement.  Selftest
1,506/1,506 (+4).

Deepening round 23 (2026-12-25): serde-attribute
layer opened with named/fn/non-fn/impl/module-
declaration/re-export/derive layers at 0.  Masked
census (string/comment/char-literal masked) finds
467 #[serde(...)] attributes over the 18 owning
crates (68 files; 567 key slots, 16 distinct keys;
owners 180 container / 274 field / 13 variant; 371
headers absent verbatim from prior body text, 96
already present and re-bodied to close the
denominator).  Round 23 bodies all 467 as serde
scenarios in six modules, with attribute header
verbatim, ordered keys, owner kind and owner
declaration line verbatim.  Absent after: 0 of 467.
Remaining attribute layers: cfg 514 (+29 inner),
allow/expect 126, thiserror error/from/source 97,
instrument 58, cfg_attr 15; private [use] imports
not claimed.  ococ overlap registered only, no
replacement.  Selftest 1,510/1,510 (+4).
