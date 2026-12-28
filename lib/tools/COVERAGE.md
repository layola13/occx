# T5 tools coverage (vertical-depth + long-tail + precision rounds, 2026-12-23)

Equivalent-deduction recensus (2026-12-26, user
decision): old occurrence series sealed unchanged
(64,250 total; 40,974 remaining after round 74,
40,521 after round 75, 40,065 after round 76,
39,623 after round 77, 39,182 after round 78,
38,707 after round 79,
38,266 after round 80,
37,774 after round 81,
37,264 after round 82,
36,720 after round 83,
36,212 after round 84,
35,701 after round 85,
35,178 after round 86); new
caliber in EQUIVALENT_DEDUCTION_CENSUS.md deducts
inner occurrences inside bodied verbatim spans
(15,390) and assert-family assertion steps (about
5,620), giving a true residual of about 19,800
(range 19,781-19,979 incl. closure approx
uncertainty).  Future tools rounds report both
calibers; no cross-track sums.

Unit-test surface round 22 (2026-12-27, tools line):
core/src/tools/runtimes/apply_patch_tests.rs all 7 named
cases truly run in
codex_apply_patch_runtime_upstream_unit_test_selftest 43/43
(upstream assertions + resident probes); tools unit-test
registry 814 -> 821 named, pinned 821/821 in this
denominator.  Blocked 0 named (the cfg(windows) arm of the
executor-workspace case is a host-conditional expectation:
the posix-cwd Disabled branch is pinned here and the
windows-cwd RestrictedToken selection by the sibling case
and probes).  New production module
codex_apply_patch_runtime.ml: runtimes/apply_patch.rs
(request approval_action preserving foreign PathUris,
wants_no_sandbox_approval granular flag, request-owned
exec_approval_requirement, sandbox_cwd, executor-managed
remote check, file_system_sandbox_context_for_attempt),
sandboxing.rs executor/configured windows selection, and
policy_transforms effective file-system/network/permission
profile merging (restricted-only entry merge with dedup and
glob-depth merge, network enable-only merge, enforcement
preserved so Disabled/External never resurrect/widen).
Fail-open fixes: PermissionRequestPayload tool_name was a
flattened string -- apply_patch lost its Write/Edit matcher
aliases (hook configs matching Write/Edit never selected
the permission-request hook) and bash carried the wrong
canonical name ("bash" instead of HookToolName::bash()
"Bash"); tool_name is now the structured HookToolName, and
the two older suites that pinned "bash" were corrected to
the upstream HookToolName::bash() value.  ApprovalAction
ApplyPatch now carries the changes map (part of upstream
action equality).  Wiring gap registered: the assembly
apply_patch handler still runs its own sandbox-violation
check and approve_patch host callback; this runtime's
approval/sandbox-context derivation is not yet threaded
into the orchestrator path there (fail-closed meanwhile).
Occurrence long tail frozen (equivalent-deduction
residual about 14,714).  Detail in
DIFFERENTIAL_SCAN_VERDICTS.md round 22.

Unit-test surface round 21 (2026-12-27, tools line):
core/src/safety_tests.rs 10 of 11 named cases plus
core/src/tools/handlers/apply_patch_tests.rs all 11 named
cases truly run in
codex_patch_safety_upstream_unit_test_selftest 70/70
(upstream assertions + resident probes); tools unit-test
registry 793 -> 814 named, pinned 814/814 in this
denominator.  Blocked 1 named frozen (cfg-macos
local_system_aliases_do_not_change_remote_patch_
permissions; the macOS system-alias / case-alias matching
arms in local_aliases.rs stay platform-blocked, not
fake-pinned).  New production module
codex_patch_safety_permissions.ml: safety.rs
(PatchSandboxRoute / PatchPolicyMatcher /
assess_patch_safety / writable-paths constraint /
rejection reasons), handlers/apply_patch.rs
(file_paths_for_action incl. move destination,
write_permissions_for_paths, argument diff consumer with
500ms buffering, hunk-to-protocol conversion, pre/post
hook payloads) and the protocol filesystem-policy matcher
behind them (workspace_write/read_only/external policies,
resolved entries, PathAccessMatcher resolve_access with
deny > write > read equal-specificity precedence,
protected-metadata write denial, full-disk-write narrowing
with same-target write override, configured writable
roots), none of which had a production body before -- the
patch approval path had no assess/write-permission
derivation to call.  Fail-open surface now pinned:
already-writable targets never widen to their parent,
read-only subpaths and missing .codex block
auto-approval, granular sandbox_approval=false rejects
out-of-root patches, executor convention mismatches grant
nothing.  Wiring gaps registered: the assembly
apply_patch handler still runs its own sandbox-violation
check and approve_patch host callback; assess_patch_
safety / write_permissions_for_paths / the diff consumer
are not yet threaded into prepare_verified_patch /
streaming events there (fail-closed: the existing check
denies outside/protected writes pending approval).
Occurrence long tail frozen (equivalent-deduction
residual about 14,714).  Detail in
DIFFERENTIAL_SCAN_VERDICTS.md round 21.

Unit-test surface round 20 (2026-12-27, tools line):
handlers/multi_agents_spec_tests.rs all 10 named cases
(11 expansions) truly run in
codex_multi_agent_spec_upstream_unit_test_selftest
107/107 (upstream assertions + resident probes); tools
unit-test registry 783 -> 793 named, pinned 793/793 in
this denominator.  Fixes: multi_agents_spec.rs was a
stale partial transcription -- SpawnAgentToolOptions now
carries available_models / expose_spawn_agent_model_
overrides / multi_agent_version / hide_model_catalog_in_
context with upstream defaults, create_spawn_agent_tool_v2
takes description_override, model/reasoning/service_tier
are gated on override exposure (previously always
advertised), message is encrypted on v2 spawn/send/
followup, every spec carries its upstream output_schema
(spawn v1/v2 incl. hidden-metadata narrowing, send_input,
resume, wait v1/v2, list_agents status enum, close/
interrupt previous_status), spawn descriptions are the
upstream v1 delegation text and v2 task-name text with
catalog/guidance/usage-hint composition, collab items,
send_input interrupt, wait v1 required targets + number
timeout and sibling descriptions are upstream-verbatim.
Wiring gaps registered: assembly still supplies
default_spawn_agent_tool_options and description_override
None, so turn-context model overrides / available models /
catalog description are not yet threaded (fail-closed:
no model controls advertised by default).  Occurrence
long tail frozen (equivalent-deduction residual about
14,714).  Detail in DIFFERENTIAL_SCAN_VERDICTS.md
round 20.

Unit-test surface round 19 (2026-12-27, tools line):
handlers/shell_spec_tests.rs all 4 named cases,
request_user_input_spec_tests.rs all 5,
apply_patch_spec_tests.rs all 2 and
test_sync_spec_tests.rs the 1 named case truly run in
codex_tool_spec_upstream_unit_test_selftest 22/22
(upstream assertions + resident probes); tools unit-test
registry 771 -> 783 named, pinned 783/783 in this
denominator.  Fixes: create_test_sync_tool parameters
were an empty object -- the barrier (id/participants
required, additionalProperties false), sleep_before_ms,
sleep_after_ms and wait_for_git_enrichment properties
are now transcribed from test_sync_spec.rs, so the
internal sync tool no longer advertises a schema that
rejects every argument its handler parses; spec_plan
executor environment descriptions were placeholder
strings ("environment_id" / "environment_id (legacy)")
and are now the upstream ENVIRONMENT_ID_DESCRIPTION /
LEGACY_ENVIRONMENT_ID_DESCRIPTION texts.  Wiring gaps
registered: assembly exec options always carry
environment_id_description=None and apply_patch always
include_environment_id=false (multi-environment supply
not threaded), and create_test_sync_tool has no assembly
handler caller (upstream registers TestSyncHandler only
when the tool is listed).  Occurrence long tail frozen
(equivalent-deduction residual about 14,714).
Detail in DIFFERENTIAL_SCAN_VERDICTS.md round 19.

Unit-test surface round 18 (2026-12-27, tools line):
handlers/mcp_resource_tests.rs all 10 named cases plus
mcp_resource_spec_tests.rs all 3 named cases truly run in
codex_mcp_resource_upstream_unit_test_selftest 20/20
(upstream assertions + resident probes); tools unit-test
registry 758 -> 771 named, pinned 771/771 in this
denominator.  New production module
codex_mcp_resource_payload.ml (McpServerKey ordering,
exposure, ResourceWithServer/list/deferred/read payload
constructors with from_all_servers sorting,
parse_arguments, List/ReadResourceArgs normalization with
serde field typing).  Fail-open fixes: the assembly
resource host truncate seam was the identity, so oversized
resource payloads reached the model unbounded -- replaced
by a required truncation_policy (host mcp_truncation_policy)
and serialize_function_output bounding at
with_serialization_allowance(policy), with the completed
event carrying the bounded text, not the full payload;
aggregate list now filters codex_apps unless
orchestrator.mcp.enabled (named access already did) and
sorts by McpServerKey; single-server templates payload
used the resources field name; a non-string server/cursor
argument was silently dropped to None (numeric server
widened into an aggregate list) and is now a serde type
error.  Wiring gaps registered: deferred (not-yet-started)
servers have no assembly catalog, orchestrator.mcp.enabled
has no host supply (false, fail-closed), catalog
ToolMessage overrides (messages) not supplied to the spec
constructors.  Occurrence long tail frozen
(equivalent-deduction residual about 14,714).
Detail in DIFFERENTIAL_SCAN_VERDICTS.md round 18.

Unit-test surface round 17 (2026-12-27, tools line):
core/src/tools/context_tests.rs all 16 named cases
(17 expansions) truly run in
codex_tool_output_context_upstream_unit_test_selftest
28/28 (upstream assertions + resident probes); tools
unit-test registry 742 -> 758 named, pinned 758/758 in
this denominator.  New production module
codex_tool_output_context.ml (Function/ApplyPatch/
Aborted/ToolSearch/Exec output shapes +
function_tool_response, previously no production body).
Fail-open fixes: McpToolOutput.response_payload now
sanitizes original image detail and truncates to
with_serialization_allowance(truncation_policy) --
before, oversized MCP output reached history unbounded
and original detail reached unsupported models;
truncation_policy is a required field wired from the
assembly host (model_info policy seam, default
Bytes 10_000; prepared-call output_token_limit override
registered as not yet supplied), and the assembly now
passes can_request_original_image_detail through
instead of hardcoding false.  content_items_to_text
drops blank segments and is None when empty, as
upstream; resource_link retention no longer requires
a string uri.  Audio truncation charge uses the
encoded-size fallback (decoded-duration probe cache is
a host seam).  Occurrence long tail frozen
(equivalent-deduction residual about 14,714).
Detail in DIFFERENTIAL_SCAN_VERDICTS.md round 17.

Unit-test surface round 16 (2026-12-27, tools line):
core/src/tools/runtimes/mod_tests.rs 27 of 35 named
cases (28 expansions) plus inline prepare_powershell_
command_tests 8 named (13 expansions) truly run in
codex_runtime_snapshot_upstream_unit_test_selftest
77/77 (rewritten shell commands really executed);
tools unit-test registry 707 -> 742 named, pinned
742/742 in this denominator.  Blocked 8 named frozen
(live NetworkProxy/sandbox stack 5, cfg-macos
GIT_SSH_COMMAND 3), not fake-pinned.  New production
module codex_network_proxy_env.ml (PROXY_ENV_KEYS /
CUSTOM_CA_ENV_KEYS / strip_managed_proxy_env /
brokered marker+value derivation, previously caller
seams whose empty lists silently dropped proxy-env
restore and escalation stripping); RuntimePathPrepends
and PowerShell -NoProfile/fallback bodies transcribed
from seams; managed CA bundle path now also verifies
the file SHA-256 against the bundle name, as upstream.
Wiring gaps registered: no assembly/root caller yet
for maybe_wrap / exec_env_for_sandbox_permissions /
prepare_brokered_shell_snapshot_env / prepare_
powershell; provider-registry brokered keys,
managed_ca_dir resolution and fallback-shell discovery
stay host seams.  Occurrence long tail frozen
(equivalent-deduction residual about 14,714, not
cleared per family).  Detail in
DIFFERENTIAL_SCAN_VERDICTS.md round 16.

Completeness deepening round 86 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-85 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens, let families through the computed-
initializer heads of round 82, every [format!]
partition through round 84 and the production-
file [vec!] partition of round 85, 35,701
remaining); this round bodies the core/src/tools
and codex-mcp share of the test-file [vec!]
partition, 523 occurrences.  Only the invocation
itself is bodied -- the text runs from [vec!] to
its closing bracket, never the assertion, binding
or call it feeds, whose inner occurrences stay in
their own lens remainders in the old caliber.
Elements evaluate left to right exactly as
written and the vector holds exactly those values
in that order: a fallible element propagates its
error before any later element runs, so an
expected tool list, catalog page or plugin path
vector is never built from a defaulted element;
the repeat form clones its value the written
number of times, never a truncated or padded
count; the empty form is an empty vector, never a
fabricated tool, scope or argument.  Masked
census as in round 30 (string/comment/char-
literal masked for detection, original text kept
for verbatim excerpts; 636 files, reproducing
round 30's [vec!] 1,588 and round 85's 511
production-file registry exactly as a multiset of
source, line, end_line, element_count, form,
context and reference): production-file 511
bodied round 85, test-file 1,077, of which
core/src/tools 311 and codex-mcp 212 are bodied
here and the remaining 554 in other crates
(rmcp-client 114, code-mode-runtime 109,
code-mode-host 71, tools 60, execpolicy 42,
file-watcher 37, file-search 28, shell-command
24, core/unified_exec 21, git-utils 19, code-mode
14, ext/goal 9, exec-server-protocol 5,
code-mode-protocol 1) stay for their own
partition, under the round 81 test-source
definition (basename carries [test], or under
[tests/] / [benches/]).  Forms: list 503, empty
17, repeat 3; element counts zero 17, one 352,
two 79, three 59, four 6, five 7, six 2, seven 1
(765 elements in all).  Contexts: call-argument
282, field 118, binding-or-assignment 106,
statement 9, array-element 4, match-arm 3,
closure-body 1; a leading [&] / [&mut] reference
on 7.  325 single-line, spans total 1,652 lines,
longest 43.  This round bodies all 523 semantic
1:1 (source, line, end_line, element_count, form,
context, reference, invocation text verbatim with
whitespace outside string literals collapsed and
comments dropped, since collapsing would let a
line comment swallow the following code; shared
core codex_body_test_vec_semantics.ml derives
[element_count] / [form] (agreeing with every
registry field), [is_test_vec] / [question_count]
/ [macro_count] / [await_count] on the bodied
text, with string literals (raw strings included)
masked before any bracket scan so a bracket or
comma inside an element string cannot move a
boundary; host effects via run's check callback):

- codex_core_test_vec_handlers_runtimes_
  semantics.ml: core handlers/runtimes 110.

- codex_core_test_vec_executed_tool_calls_
  semantics.ml: core executed-tool-calls/code-mode
  64.

- codex_core_test_vec_top_level_semantics.ml:
  core top-level test files 137.

- codex_mcp_test_vec_semantics.ml: codex-mcp 212.

Recount after this round: core/src/tools and
codex-mcp test-file [vec!] absent 0 of 523 bodied
here (the 554 test-file invocations in other
crates remain in the macro remainder for their
own partition); body primary-lens remaining
35,178 of 64,250 registered by lens (let 603,
macro 8,603, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 0, break 0,
continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and
the unpartitioned expression-statement layer from
round 30.  Equivalent-deduction caliber, synced
not re-censused (deduction rules frozen as
registered in EQUIVALENT_DEDUCTION_CENSUS.md; the
old occurrence series above is the trend caliber
and this true-residual series is the decision
caliber, reported side by side, never mixed or
ratioed against each other): of the 523 heads,
288 already lay inside an earlier bodied registry
span and were already deducted there (span
extraction reproduces round 85's registered 142
exactly), so the true residual falls by the other
235 heads; the bodied invocation texts carry 39
unique inner primary-lens occurrences beyond the
heads themselves (macro 37, [?] 2; nested [vec!]
heads are this family's own heads, not counted
again), of which 8 were not already inside an
earlier bodied span (all [json!], none
assert-family) and are newly deducted; newly
deducted therefore 235 + 8 = 243, and the true
residual is about 14,714 (range about
14,684-15,056, the round 85 range less the 243
newly deducted), with the assert 30-60, closure
168 and unclassified-bucket about-180
uncertainties still visible, never allocated
away.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted in the old caliber.  Sampled decisions
(oversized catalog page [vec![();
MAX_MCP_CATALOG_ITEMS + 1]] and exact-limit page
[vec![(); MAX_MCP_CATALOG_ITEMS]] in codex-mcp/
src/pagination_tests.rs, differing by exactly one
element with the oversized page failing; verified-
access chunk [vec![b' ';
MAX_VERIFIED_ACCESS_RESPONSE_BYTES]] in codex-mcp/
src/trusted_access_tests.rs, sized to push the
response over one mebibyte so it is rejected,
never truncated into acceptance; plugin path
argument [&vec![format!("{}:{}",
plugin_root.display(), plugin_data_root.display
())]] in codex-mcp/src/plugin_config_tests.rs,
naming exactly the expanded plugin root and data
root) match the bodied texts and fail closed; no
production deviation found this round.  Negative
probes added: a production-file invocation, a
test-file invocation in another crate, a [vec]
path with no [!], a path-qualified [std::vec!], a
parenthesized [vec!(..)] form, a form merely
mentioned in a string, a registry field
disagreeing with the text and an unknown context
are rejected by [is_test_vec], the repeat, empty,
trailing-comma and string-element (comma and
bracket inside element strings) shapes are
accepted, the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder]
even under an allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml list literals have no Rust [vec!] repeat,
move or [Clone] semantics to reuse; registered
only, no replacement.  Selftest +12 checks added
(2,135 total).

Completeness deepening round 85 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-84 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens, let families through the computed-
initializer heads of round 82 and every [format!]
partition through round 84, 36,212 remaining);
this round opens the [vec!] macro family and
bodies its production-file partition, 511
occurrences.  Only the invocation itself is
bodied -- the text runs from [vec!] to its
closing bracket, never the binding, field or
call it feeds, whose inner occurrences stay in
their own lens remainders in the old caliber.
Elements evaluate left to right exactly as
written and the vector holds exactly those
values in that order: a fallible element
propagates its error before any later element
runs, so a scope list, approval key or command
vector is never built from a defaulted element;
the repeat form clones its value the written
number of times, never a truncated or padded
count; the empty form is an empty vector, never
a fabricated hunk, scope or argument.  Masked
census as in round 30 (string/comment/char-
literal masked for detection, original text kept
for verbatim excerpts; 636 files, reproducing
round 30's [vec!] 1,588 exactly):
production-file 511 (this round), test-file
1,077 left for its own round, under the round 81
test-source definition (basename carries [test],
or under [tests/] / [benches/]); a production
file may still carry an inline [cfg(test)]
module, which this file-level partition does not
split, exactly as the [format!] partitions
before it.  Forms: list 495, empty 13, repeat 3;
element counts zero 13, one 368, two 62, three
46, four 17, seven 4, eight 1 (734 elements in
all).  Contexts: call-argument 284, field 132,
binding-or-assignment 60, array-element 16,
statement 9, return 4, closure-body 4, match-arm
2; a leading [&] / [&mut] reference on none.
15 of 18 crates carry any: shell-command 171,
core/tools 137, apply-patch 94, git-utils 28,
codex-mcp 23, rmcp-client 16, tools 15,
exec-server-protocol 12, code-mode-protocol 6,
code-mode-runtime 4, execpolicy 1, ext/goal 1,
file-search 1, file-system 1, file-watcher 1
(core/unified_exec, code-mode and code-mode-host
none).  238 single-line, spans total 2,002
lines, longest 52.  This round bodies all 511
semantic 1:1 (source, line, end_line,
element_count, form, context, reference,
invocation text verbatim with whitespace outside
string literals collapsed and comments dropped,
since collapsing would let a line comment
swallow the following code; shared core
codex_body_production_vec_semantics.ml derives
[element_count] / [form] (agreeing with every
registry field), [is_production_vec] /
[question_count] / [macro_count] / [await_count]
on the bodied text, with string literals (raw
strings included) masked before any bracket scan
so a bracket or comma inside an element string
cannot move a boundary; host effects via run's
check callback):

- codex_core_body_production_vec_semantics.ml:
  core 137 (core/tools 137, core/unified_exec 0).

- codex_mcp_body_production_vec_semantics.ml:
  codex-mcp 23.

- codex_rmcp_client_body_production_vec_
  semantics.ml: rmcp-client 16.

- codex_shell_command_body_production_vec_
  semantics.ml: shell-command 171.

- codex_tools_body_production_vec_semantics.ml:
  remaining crates 164 (apply-patch 94, git-utils
  28, tools 15, exec-server-protocol 12,
  code-mode-protocol 6, code-mode-runtime 4,
  execpolicy 1, ext/goal 1, file-search 1,
  file-system 1, file-watcher 1).

Recount after this round: production-file
[vec!] absent 0 of 511 bodied here (the 1,077
test-file invocations remain in the macro
remainder for their own round); body primary-
lens remaining 35,701 of 64,250 registered by
lens (let 603, macro 9,126, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.
Equivalent-deduction caliber, synced not
re-censused (deduction rules frozen as registered
in EQUIVALENT_DEDUCTION_CENSUS.md; the old
occurrence series above is the trend caliber and
this true-residual series is the decision
caliber, reported side by side, never mixed or
ratioed against each other): of the 511 heads,
142 already lay inside an earlier bodied registry
span and were already deducted there, so the
true residual falls by the other 369 heads; the
bodied invocation texts carry 41 unique inner
primary-lens occurrences beyond the heads
themselves (macro 38, [?] 2, [if] 1; nested
[vec!] heads are this family's own heads, not
counted again), of which 12 were not already
inside an earlier bodied span (macro 11, all
[json!], and [if] 1) and none is assert-family,
so a further 12 are newly deducted; newly
deducted therefore 369 + 12 = 381, and the true
residual is about 14,957 (range about
14,927-15,299, the round 84 range less the 381
newly deducted), with the assert 30-60, closure
168 and unclassified-bucket about-180
uncertainties still visible, never allocated
away.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted in the old caliber.  Sampled
decisions (dangerous-command shell vector
[vec!["sh".to_string(), "-c".to_string(),
action.clone()]] in shell-command/src/
command_safety/is_dangerous_command.rs, carrying
exactly the written shell, flag and action, never
a defaulted command; approval cache key vector
in core/src/tools/approvals.rs holding exactly
the one exec-command key built from the actual
environment and command; execpolicy amendment
arguments naming [{host}] / [{protocol}] /
[{decision}] in execpolicy/src/amend.rs, never a
defaulted allow; shlex fallback vector
[vec![script.to_string()]] in shell-command/src/
parse_command.rs, holding exactly the script
being parsed) match the bodied texts and fail
closed; no production deviation found this
round.  Negative probes added: a test-file
invocation, a [vec] path with no [!], a
path-qualified [std::vec!], a parenthesized
[vec!(..)] form, a form merely mentioned in a
string, a registry field disagreeing with the
text and an unknown context are rejected by
[is_production_vec], the list, empty, repeat,
trailing-comma and string-element (comma and
bracket inside element strings) shapes are
accepted, the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder]
even under an allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml list literals have no Rust [vec!] repeat,
move or [Clone] semantics to reuse; registered
only, no replacement.  Selftest +13 checks added
(2,123 total).

Completeness deepening round 84 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-83 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens, let families through the computed-
initializer heads of round 82, the explicit-
argument [format!] invocations of round 81 and
the production-file captured-identifier-only
[format!] invocations of round 83, 36,720
remaining); this round bodies the last [format!]
partition, every test-file captured-identifier-
only invocation, 508 occurrences.  Only the
invocation itself is bodied -- the text runs from
[format!] to its closing parenthesis, never the
assertion, binding or call it feeds, whose inner
occurrences stay in their own lens remainders.
The format literal is fixed text; every
placeholder names an in-scope identifier and
reads exactly that binding, with its written
format spec: a name that is not in scope, an
empty [{}] or indexed [{0}] placeholder with no
explicit argument to read, or a spec-only [{:?}]
is a compile error upstream, never a defaulted
expected value, policy source, credential header
or pipe name at run time, and no argument
evaluates at all, so nothing fallible can be
smuggled past the literal.  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files).  The unqualified
parenthesized [format!] recount is 1,541,
reproducing round 81's registered figure
exactly: the 492 explicit-argument invocations
bodied in round 81 (reproduced exactly, source
and line) and 1,049 captured-identifier-only
invocations, of which 540 production-file were
bodied in round 83, 508 are test-file (basename
carries [test], or under [tests/] / [benches/],
the round 81 test-source definition; this round)
and one production-file invocation,
codex-mcp/src/agent_plugin_config.rs:490
([format!(r"\\{path}")], a hashless raw literal),
was missed by round 83's recount (which
registered 1,537 / 1,045 / 505 test) and stays
registered as a one-occurrence residual in the
macro remainder, not silently absorbed into this
test-file family.  The context / reference
classifier reproduces round 83's 540 registry
fields exactly.  Placeholder counts: one 427,
two 59, three 21, four 1; 612 placeholders in
all, every one named, 73 of them carrying a
format spec ([?] 33, [#] 32, [#?] 3, zero-pad 5)
across 61 invocations; 34 raw-string literals, 4
of them hashless.  Contexts: call-argument 196,
binding-or-assignment 82, macro-argument 79,
field 67, array-element 60, statement 11,
closure-body 9, comparison 4; a leading [&] /
[&mut] reference on 81.  16 of 18 crates carry
any: rmcp-client 178, core/tools 88,
shell-command 79, codex-mcp 29, code-mode-host
28, code-mode-runtime 22, apply-patch 16,
execpolicy 12, tools 12, code-mode-protocol 11,
git-utils 10, ext/goal 7, file-search 5,
code-mode 4, exec-server-protocol 4,
core/unified_exec 3 (file-system and
file-watcher none).  428 single-line, spans total
748 lines, longest 12.  This round bodies all
508 semantic 1:1 (source, line, end_line,
placeholder_count, capture_kind, context,
reference, invocation text verbatim with
whitespace outside string literals collapsed and
comments dropped, since collapsing would let a
line comment swallow the following code; shared
core codex_body_test_captured_format_semantics.ml
derives [placeholder_count] / [capture_kind]
(agreeing with every registry field),
[captured_names] / [format_literal] and the empty
/ indexed / named / spec-only / spec-bearing
placeholder splits, [is_test_captured_format] /
[argument_count] / [question_count] /
[macro_count] on the bodied text, with string
literals (raw strings included) masked before
any bracket scan so a parenthesis or comma
inside the literal cannot move a boundary; host
effects via run's check callback):

- codex_core_body_test_captured_format_
  semantics.ml: core 91 (core/tools 88,
  core/unified_exec 3).

- codex_mcp_body_test_captured_format_
  semantics.ml: codex-mcp 29.

- codex_rmcp_client_body_test_captured_format_
  semantics.ml: rmcp-client 178.

- codex_tools_body_test_captured_format_
  semantics.ml: remaining crates 210
  (shell-command 79, code-mode-host 28,
  code-mode-runtime 22, apply-patch 16,
  execpolicy 12, tools 12, code-mode-protocol
  11, git-utils 10, ext/goal 7, file-search 5,
  code-mode 4, exec-server-protocol 4).

Recount after this round: test-file captured-
identifier-only [format!] absent 0 of 508 bodied
here (the one registered production-file hashless
residual at agent_plugin_config.rs:490 remains in
the macro remainder); body primary-lens
remaining 36,212 of 64,250 registered by lens
(let 603, macro 9,637, if 4,867, match 1,502,
for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer
from round 30.  Equivalent-deduction caliber,
synced not re-censused (deduction rules frozen
as registered in EQUIVALENT_DEDUCTION_CENSUS.md;
the old occurrence series above is the trend
caliber and this true-residual series is the
decision caliber, reported side by side, never
mixed or ratioed against each other): of the 508
heads, 252 already lay inside an earlier bodied
registry span and were already deducted there
(the span-extraction method reproduces round
83's registered 342 exactly), so the true
residual falls by the other 256 heads; the
bodied invocation texts are literal-only, so
they carry no inner primary-lens occurrences
beyond the heads themselves and nothing further
is deducted; true residual therefore about
15,338 (range about 15,308-15,680, the round 83
range less the 256 newly deducted), with the
assert 30-60, closure 168 and
unclassified-bucket about-180 uncertainties
still visible, never allocated away.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion
steps in earlier rounds, not subtracted in the
old caliber.  Sampled decisions (execpolicy
forbidden-rule source naming [{path}] /
[{insensitive}] in execpolicy/tests/basic.rs,
building the policy under test from the actual
bindings, never a defaulted allow; Windows
parent-socket pipe names naming [{id}] in
rmcp-client/src/parent_socket_windows_tests.rs;
WWW-Authenticate Bearer challenge naming
[{pointer}] in rmcp-client/src/
www_authenticate_tests.rs; shell snapshot
[readonly CODEX_THREAD_ID] ahead of [{script}]
in shell-command/src/shell_snapshot_tests.rs;
apply-patch CLI patch text naming [{file}] in
apply-patch/tests/suite/cli.rs) match the bodied
texts and fail closed; no production deviation
found this round.  Negative probes added: a
production-file invocation, an explicit-argument
invocation, an empty, indexed and spec-only
placeholder, a placeholder-free literal,
[format_args!] / [write!], a path-qualified
[std::format!], a brace-delimited form, a
non-literal first argument, a form merely
mentioned in a string, a registry field
disagreeing with the text and an unknown context
are rejected by [is_test_captured_format], the
single, multiple, spec-bearing, raw-literal
(hashless included) and trailing-comma shapes are
accepted, the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder]
even under an allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml [Printf] has no Rust captured-identifier
or [Display] placeholder surface to reuse;
registered only, no replacement.  Selftest +13
checks added (2,110 total).

Completeness deepening round 83 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-82 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens, let families through the computed-
initializer heads of round 82 and the explicit-
argument [format!] invocations of round 81,
37,264 remaining); this round bodies the next
[format!] partition, every production-file
captured-identifier-only invocation, 540
occurrences.  Only the invocation itself is
bodied -- the text runs from [format!] to its
closing parenthesis, never the statement, field
or call it feeds, whose inner occurrences stay
in their own lens remainders.  The format
literal is fixed text; every placeholder names
an in-scope identifier and reads exactly that
binding, with its written format spec: a name
that is not in scope, an empty [{}] or indexed
[{0}] placeholder with no explicit argument to
read, or a spec-only [{:?}] is a compile error
upstream, never a defaulted host, approval
target, credential warning or policy reason at
run time, and no argument evaluates at all, so
nothing fallible can be smuggled past the
literal.  Masked census as in round 30
(string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files).  The unqualified
parenthesized [format!] recount is 1,537: the
492 explicit-argument invocations bodied in
round 81 (reproduced exactly, source and line)
and 1,045 captured-identifier-only invocations,
of which 540 are production-file (this round)
and 505 test-file (basename carries [test], or
under [tests/] / [benches/], the round 81
test-source definition; left for their own
round).  Round 81 registered 1,541 / 1,049
against its census; the 4-occurrence gap is the
same few-over registered-figure gap round 42
registered for the macro total, kept visible,
not allocated away, and registered figures are
kept for the lens arithmetic.  One invocation
round 81's partition boundary turns on is
corrected here, not silently absorbed:
apply-patch/src/lib.rs:196 carries only a
trailing comma after its raw literal, so it is
captured-only and bodied now.  Placeholder
counts: one 401, two 105, three 20, four 9,
five 1, six 2, eleven 1, thirteen 1; 748
placeholders in all, every one named, 49 of
them carrying a format spec ([?] 21, [#] 13,
precision 10, [x]/[X] 3, zero-pad 2) across 45
invocations; 15 raw-string literals.  Contexts:
call-argument 268, statement 90,
binding-or-assignment 53, closure-body 52,
field 35, array-element 15, macro-argument 13,
match-arm 10, return 3, comparison 1; a leading
[&] / [&mut] reference on 37.  17 of 18 crates
carry any: core/tools 186, rmcp-client 79,
codex-mcp 52, code-mode 31, code-mode-protocol
25, shell-command 25, git-utils 24, ext/goal
23, apply-patch 21, code-mode-runtime 21,
code-mode-host 17, tools 12, execpolicy 11,
core/unified_exec 9, exec-server-protocol 2,
file-search 1, file-system 1 (file-watcher
none).  373 single-line, spans total 990 lines,
longest 42.  This round bodies all 540 semantic
1:1 (source, line, end_line, placeholder_count,
capture_kind, context, reference, invocation
text verbatim with whitespace outside string
literals collapsed and comments dropped, since
collapsing would let a line comment swallow the
following code; shared core
codex_body_captured_format_semantics.ml derives
[placeholder_count] / [capture_kind] (agreeing
with every registry field), [captured_names] /
[format_literal] and the empty / indexed / named
/ spec-only / spec-bearing placeholder splits,
[is_captured_format] / [argument_count] /
[question_count] / [macro_count] on the bodied
text, with string literals (raw strings
included) masked before any bracket scan so a
parenthesis or comma inside the literal cannot
move a boundary; host effects via run's check
callback):

- codex_core_body_captured_format_semantics.ml:
  core 195 (core/tools 186, core/unified_exec 9).

- codex_mcp_body_captured_format_semantics.ml:
  codex-mcp 52.

- codex_rmcp_client_body_captured_format_
  semantics.ml: rmcp-client 79.

- codex_tools_body_captured_format_semantics.ml:
  remaining crates 214 (code-mode 31,
  code-mode-protocol 25, shell-command 25,
  git-utils 24, ext/goal 23, apply-patch 21,
  code-mode-runtime 21, code-mode-host 17,
  tools 12, execpolicy 11,
  exec-server-protocol 2, file-search 1,
  file-system 1).

Recount after this round: production-file
captured-identifier-only [format!] absent 0 of
540 bodied here (the 505 test-file captured-only
invocations remain in the macro remainder);
body primary-lens remaining 36,720 of 64,250
registered by lens (let 603, macro 10,145, if
4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?]
5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the
secondary expression lenses and the
unpartitioned expression-statement layer from
round 30.  Equivalent-deduction caliber, synced
not re-censused: of the 540 heads, 342 already
lay inside an earlier bodied registry span and
were already deducted there, so the true
residual falls by the other 198 heads; the
bodied invocation texts are literal-only, so
they carry no inner primary-lens occurrences
beyond the heads themselves and nothing further
is deducted; true residual therefore about
15,594 (range about 15,564-15,936, the round 82
range less the 198 newly deducted), with the
assert 30-60, closure 168 and
unclassified-bucket about-180 uncertainties
still visible, never allocated away.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion
steps in earlier rounds, not subtracted in the
old caliber.  Sampled decisions (approval-policy
rejection naming [{approval_policy:?}] in
core/src/tools/handlers/mod.rs, rejecting the
command and granting no additional permissions
unless the policy is OnRequest; policy block
naming [{target}] in core/src/tools/
network_approval.rs, reporting the target
actually blocked; credential-masking warnings
naming [{environment_id}] in core/src/tools/
runtimes/unified_exec.rs, warning instead of
silently running unmasked; denied-reads
escalation failure surfacing [{err}] in
core/src/tools/sandboxing.rs, never escalating
unverified; write_stdin approval failure
[{err}] in core/src/tools/handlers/
unified_exec/write_stdin.rs, never fabricating
approval) match the bodied texts and fail
closed; no production deviation found this
round.  Negative probes added: an
explicit-argument invocation, a test-file
invocation, an empty, indexed and spec-only
placeholder, a placeholder-free literal,
[format_args!] / [write!], a path-qualified
[std::format!], a brace-delimited form, a
non-literal first argument, a form merely
mentioned in a string, a registry field
disagreeing with the text and an unknown
context are rejected by [is_captured_format],
the single, multiple, spec-bearing, raw-literal
and trailing-comma shapes are accepted, the
production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error
before the name is bound (sandbox/approval
standing probes, resident in selftest).  ococ
overlap: OCaml [Printf] has no Rust captured-
identifier or [Display] placeholder surface to
reuse; registered only, no replacement.
Selftest +13 checks added (2,097 total).

Completeness deepening round 82 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-81 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens, let families through the conditional
[Some]-pattern heads of round 80 and the
explicit-argument [format!] invocations of
round 81, 37,774 remaining); this round bodies
the next let family, the remaining statement
let bindings whose initializer head is computed
rather than a place, call, literal or struct:
a closure ([let f = |x| ..;], [move] / [async]
forms included), a top-level operator
expression or a macro invocation, 510
occurrences.  Only the statement is bodied --
the text runs from [let] to its closing [;],
never the code that later reads the binding,
whose inner occurrences stay in their own lens
remainders in the old caliber.  The initializer
evaluates first, in full, and the pattern binds
only after it completes: a closure captures its
environment without running its body, so no
approval, grant or error mapping inside it can
fire at binding time; [&&] / [||] short-circuit,
so a false network-approval or discovery gate
never evaluates the right-hand side that would
widen it; a comparison binds exactly the
boolean the operands decide, never a defaulted
[true]; a macro initializer expands to exactly
its written arms, so a [select!] cancellation
arm binds the cancellation error, never the
tool output; and a fallible [?] inside any of
these propagates its error before any name
exists.  Masked census as in round 30
(string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's
[let] 21,822, [if let] 1,036, [while let] 56
and [let mut] 2,851 exactly as census checks).
Of the 21,822 lets, 20,709 were bodied by the
earlier let families (22 source lines bodied
twice in the early rounds, registered since
round 71); the uncovered heads are 1,084 on
lines no earlier let registry covers plus 51
conditional heads sharing a line with an
earlier statement span, which rounds 79-80
expressly did not re-body and which stay
registered, not deducted twice.  The uncovered
statement heads are 727: this family 510
(closure 166, operator 216, macro 128), and
217 left for their own rounds (plain/other
initializer 66, [None] literal 46, async block
30, reference 18, unsafe block 15, no-[=] macro
argument or declaration 13, cast-only 11, loop
10, parenthesized 8); the uncovered conditional
heads are 357 ([Err] / [Ok] / nested-[Some] /
path / tuple / slice patterns), left likewise,
so the let remainder after this round reconciles
as 357 + 217 + 51 - 22 = 603.  A conditional
[if let] / [while let] / let-chain head, a plain
call or place initializer, an async-block, loop,
reference, cast-only, parenthesized or [None]
initializer, a declaration with no initializer
and a form merely mentioned in a string are not
this family; head shape wins over what the head
contains, so a closure body or macro arm holding
an operator is still a closure / macro
initializer, and the one [cfg!(..) && matches!(..)]
head reads as its macro head.  Operator leaves:
[&&] 69, [==] 52, [+] 29, [||] 21, [/] 13,
[-] 12, [!=] 8, [>] 4, [*] 3, [<<] 2, [|] 1,
[%] 1, [<=] 1; macro leaves: [matches] 44
(2 negated [!matches!]), [select] 36, [join] 20,
[pin] 17, [info_span] 6, [anyhow] 2, [enabled] 1,
[trace_span] 1, [cfg] 1; closures: plain 158,
[async] 4, [move] 3, [async move] 1, parameter
counts zero 36, one 87, two 28, three 13,
four 1, five 1.  Patterns: ident 474, tuple 21,
[mut] ident 15.  Test-file 183, production-file
327; 16 of 18 crates carry any: core/tools 143,
rmcp-client 108, codex-mcp 99,
code-mode-runtime 37, core/unified_exec 23,
git-utils 17, shell-command 17, code-mode-host
15, code-mode-protocol 11, code-mode 10,
ext/goal 10, file-search 10,
exec-server-protocol 3, file-watcher 3,
apply-patch 2, tools 2 (execpolicy and
file-system none).  176 single-line, spans total
3,165 lines, longest 53.  This round bodies all
510 semantic 1:1 (source, line, end_line,
initializer_kind, head_leaf, pattern_kind,
statement text verbatim with whitespace outside
string literals collapsed and comments dropped,
since collapsing would let a line comment
swallow the following code; shared core
codex_body_let_computed_initializer_semantics.ml
derives [initializer_kind] / [head_leaf] /
[pattern_kind] (agreeing with every registry
field), [pattern_text] / [initializer_text] /
[binding_name] / [is_mutable] /
[is_computed_initializer_let] / [question_count]
/ [await_count] / [macro_count] on the bodied
text, with string literals (raw strings
included) masked before any bracket or operator
scan so an operator or bracket inside a string
cannot move a boundary, turbofish [::<..>]
skipped so its angle brackets are never read as
comparison operators, and a cast [as &dyn]
reference never read as a bitwise [&]; host
effects via run's check callback):

- codex_core_body_let_computed_initializer_
  semantics.ml: core 166 (core/tools 143,
  core/unified_exec 23).

- codex_mcp_body_let_computed_initializer_
  semantics.ml: codex-mcp 99.

- codex_rmcp_client_body_let_computed_
  initializer_semantics.ml: rmcp-client 108.

- codex_tools_body_let_computed_initializer_
  semantics.ml: remaining crates 137
  (code-mode-runtime 37, git-utils 17,
  shell-command 17, code-mode-host 15,
  code-mode-protocol 11, code-mode 10,
  ext/goal 10, file-search 10,
  exec-server-protocol 3, file-watcher 3,
  apply-patch 2, tools 2).

Recount after this round: computed-initializer
statement let heads absent 0 of 510 bodied here
(the 217 other statement heads and 357
conditional heads above remain in the let
remainder); body primary-lens remaining 37,264
of 64,250 registered by lens (let 603, macro
10,689, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 0, break 0,
continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and
the unpartitioned expression-statement layer
from round 30.  Equivalent-deduction caliber,
synced not re-censused: of the 510 heads, 55
already lay inside an earlier bodied registry
span and were already deducted there, so the
true residual falls by at least the other 455
let heads; the closure / macro heads among
those not already inside an earlier span are a
further 266 closure/macro-lens occurrences now
bodied verbatim; the bodied statement texts
carry inner occurrences beyond the heads
(let 128, macro 98, [if] 55, [?] 40, [.await]
35, [return] 28, async 23, [match] 14, [break]
2, [for] 1, [while] 1, [continue] 1; nested
closure occurrences inside the texts are not
counted, keeping the estimate conservative),
of which not already inside an earlier bodied
span are 175 (macro 67, [if] 36, [?] 24, async
15, [.await] 14, [match] 9, let 7, [for] 1,
[while] 1, [continue] 1), and 9 of those macro
occurrences are assert-family, already deducted
as assertion steps and not deducted again;
newly deducted therefore 455 + 266 + 175 - 9 =
887, and the true residual is about 15,792
(range about 15,762-16,134, the round 81 range
less the 887 newly deducted), with the assert
30-60, closure 168 and unclassified-bucket
about-180 uncertainties still visible, never
allocated away.  Note the macro remainder still
contains the assert-family occurrences already
bodied as test assertion steps in earlier
rounds, not subtracted in the old caliber;
likewise the inner occurrences inside these 510
statement texts stay in their own lens
remainders there.  Sampled decisions
(network-approval [matches!(action,
ApprovalAction::NetworkAccess { .. })] in
core/src/tools/approvals.rs, binding [true]
only for a network-access action; cell phase
gate [matches!( *self.phase.lock()..,
CellPhase::Running | CellPhase::Completed
{ .. })] in code-mode-runtime/src/cell_actor/
types.rs, accepting work only in a running or
completed phase; Codex-apps server equality
[server_name == CODEX_APPS_MCP_SERVER_NAME] in
codex-mcp/src/rmcp_client.rs, exact equality
never a prefix or default; re-offer gate
[is_discovery_request &&
handshake.modern_version_offered] in
rmcp-client/src/http_client_adapter.rs,
short-circuiting closed when the request is not
a discovery request; optional-discovery gate
[first_page && ..is_some_and(..)] in
rmcp-client/src/rmcp_client.rs, binding [false]
on any later page without probing the peer;
delegate [tokio::select!] in
code-mode-host/src/grpc/delegate.rs, binding
the cancellation error when cancellation wins,
never a fabricated tool output; change-directory
error closure in apply-patch/src/invocation.rs,
building its [IoError] only when later called
with the actual source error) match the bodied
texts and fail closed; no production deviation
found this round.  Negative probes added: a
conditional [Some] head, a plain call, a place,
an async-block, loop, reference, cast-only
([as &dyn]), parenthesized and [None]
initializer, a declaration with no initializer,
a form merely mentioned in a string and a
registry field disagreeing with the text are
rejected by [is_computed_initializer_let], the
operator, macro, negated-macro, [select!],
closure, [move] closure, tuple-pattern and
[mut] shapes are accepted, the production
[policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error
before the name is bound (sandbox/approval
standing probes, resident in selftest).  ococ
overlap: OCaml [let] / [fun] has no Rust
capture, [move] / [async] closure or
macro-expansion ([select!] / [matches!])
surface to reuse; registered only, no
replacement.  Selftest +13 checks added
(2,084 total).

Completeness deepening round 81 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-80 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the conditional
[Some]-pattern heads of round 80, 38,266
remaining); this round bodies every explicit-
argument [format!] invocation, 492 occurrences,
the first [format!] partition.  Only the
invocation itself is bodied -- the text runs from
[format!] to its closing parenthesis, never the
statement, field or call it feeds, whose inner
occurrences stay in their own lens remainders.
The format literal is fixed text; every explicit
argument evaluates left to right, in full, before
formatting, and the placeholders read those
values (or a captured identifier) exactly as
written: a placeholder with no argument is a
compile error upstream, never a defaulted host,
approval id or policy reason at run time, and a
fallible [?] argument propagates its error
before any string exists.  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's
[let] 21,822, [if let] 1,036, [while let] 56,
[let mut] 2,851 and [matches!] 703 exactly as
census checks; [format!] recounts 1,541 against
the registered 1,539, the same few-over gap
round 42 registered for the macro total, so
registered figures are kept for the lens
arithmetic and the 2 are not allocated away).
Of the 1,541, 492 carry at least one explicit
argument and are this round; the 1,049
captured-identifier-only / argument-free
invocations stay in the macro remainder for
their own round.  A captured-only
[format!("{host}")], a [format_args!] / [write!]
form, a path-qualified [std::format!], a
brace-delimited [format!{..}], a non-literal
first argument and a form merely mentioned in a
string are not this family.  Argument counts:
one 435, two 42, three 12, four 3; kinds:
positional 491, named 1, mixed 0.  Contexts:
call-argument 202, binding-or-assignment 135,
field 57, statement 45, closure-body 36,
match-arm 8, array-element 7, macro-argument 1,
comparison 1; a leading [&] / [&mut] reference
on 73.  Placeholders: 648 (empty [{}] 550,
named/captured 78, indexed 13, spec-only 7);
21 raw-string literals; [.display()] arguments
in 97.  Test-file 287, production-file 205; 15
of 18 crates carry any: rmcp-client 226,
core/tools 65, apply-patch 49, codex-mcp 41,
git-utils 27, shell-command 20, code-mode-host
12, code-mode-runtime 12, code-mode 11,
execpolicy 9, code-mode-protocol 8,
core/unified_exec 6, tools 4, ext/goal 1,
file-search 1.  309 single-line, spans total
1,228 lines, longest 19.  This round bodies all
492 semantic 1:1 (source, line, end_line,
argument_count, argument_kind, context,
reference, invocation text verbatim with
whitespace outside string literals collapsed
and comments dropped, since collapsing would
let a line comment swallow the following code;
shared core codex_body_explicit_argument_format_
semantics.ml derives [argument_count] /
[argument_kind] (agreeing with every registry
field), [format_literal] / [placeholder_count]
and its empty / indexed / named / spec-only
splits, [is_explicit_argument_format] /
[question_count] / [macro_count] /
[has_display_argument] on the bodied text, with
string literals (raw strings included) masked
before any bracket scan so a parenthesis or
comma inside the literal cannot move a
boundary; host effects via run's check
callback):

- codex_core_body_explicit_argument_format_
  semantics.ml: core 71 (core/tools 65,
  core/unified_exec 6).

- codex_mcp_body_explicit_argument_format_
  semantics.ml: codex-mcp 41.

- codex_rmcp_client_body_explicit_argument_
  format_semantics.ml: rmcp-client 226.

- codex_tools_body_explicit_argument_format_
  semantics.ml: remaining crates 154
  (apply-patch 49, git-utils 27, shell-command
  20, code-mode-host 12, code-mode-runtime 12,
  code-mode 11, execpolicy 9, code-mode-protocol
  8, tools 4, ext/goal 1, file-search 1).

Recount after this round: explicit-argument
[format!] absent 0 of 492 bodied here (the 1,049
captured-only / argument-free invocations remain
in the macro remainder); body primary-lens
remaining 37,774 of 64,250 registered by lens
(let 1,113, macro 10,689, if 4,867, match 1,502,
for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer
from round 30.  Equivalent-deduction caliber,
synced not re-censused: of the 492 heads, 304
already lay inside an earlier bodied registry
span and were already deducted there, so the
true residual falls by at least the other 188
heads; the bodied invocation texts carry inner
occurrences [?] 21, macro 12 and [if] 2 beyond
the heads, of which not already inside an
earlier bodied span are [?] 5, macro 2 and [if]
1 (8 in all, no assert macro among them); true
residual therefore about 16,679 (range about
16,649-17,021, the round 80 range less the 196
newly deducted), with the assert 30-60, closure
168 and unclassified-bucket about-180
uncertainties still visible, never allocated
away.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted in the old caliber; likewise the
inner occurrences inside these 492 invocation
texts stay in their own lens remainders there.
Sampled decisions (network-approval host
[request.host] in core/src/tools/
network_approval.rs, naming the host actually
requesting access; policy-block host
[network_approval_context.host] in
core/src/tools/orchestrator.rs, reporting the
blocked host as the policy gate decided it;
sandbox retry approval id
[{SANDBOX_RETRY_APPROVAL_PREFIX}{}] with a fresh
[uuid::Uuid::new_v4()] in core/src/tools/
approvals.rs, so a late reply to the first
prompt can never authorize the retry;
credential-masking warning naming
[prepared.resolved.shell.shell.name()] in
core/src/tools/runtimes/unified_exec.rs, warning
instead of silently running unmasked; OAuth
issuer change for [tokens.server_name] in
rmcp-client/src/oauth/issuer_binding.rs, failing
closed to re-authorization) match the bodied
texts and fail closed; no production deviation
found this round.  Negative probes added: a
captured-only invocation, [format_args!] /
[write!] / [writeln!], a path-qualified
[std::format!], a brace-delimited form, a
non-literal first argument, a form merely
mentioned in a string, a registry field
disagreeing with the text and an unknown
context are rejected by
[is_explicit_argument_format], the positional,
named, mixed, raw-literal, captured-plus-
explicit and [?] shapes are accepted, the
production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error
before the name is bound (sandbox/approval
standing probes, resident in selftest).  ococ
overlap: OCaml [Printf] has no Rust captured-
identifier, named-argument or [Display]
placeholder surface to reuse; registered only,
no replacement.  Selftest +13 checks added
(2,071 total).

Completeness deepening round 80 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-79 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the conditional
[Some]-pattern method-call heads of round 79,
38,707 remaining); this round bodies every
remaining conditional [Some(<name>)] /
[Some(mut <name>)] let head, 441 occurrences,
closing that pattern surface.  Only the binding
head is bodied -- the text runs from [let] to the
then-block [{], the chain [&&] or the match-guard
[=>] that follows the scrutinee, never the
guarded block itself, whose inner occurrences
stay in their own lens remainders, as do the
[if] / [while] lens heads themselves.  The
scrutinee evaluates first, in full; the name
binds only on [Some], and only inside the
guarded block (or the rest of the chain): a
[None] -- no permission profile resolved, no
policy rejection reason, no guardian or session
host decision, no EMA lease -- takes the else
path, ends the [while] loop or short-circuits
the chain, and can never leave a half-bound
name, a default grant or a fabricated decision
behind; a fallible [?] tail propagates its error
before any binding at all.  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's
[let] 21,822, [if let] 1,036, [while let] 56 and
[let mut] 2,851 exactly as census checks).  The
conditional [Some(<ident>)] / [Some(mut
<ident>)] heads occur 953 times (if-let,
while-let and let-chain contexts); round 79
bodied 475 method-call heads and 15 further
method-call heads already lay on the same line
as an earlier conditional-initializer statement
span, so they were not deducted twice.  Of the
463 heads round 79's partition left, 22 more lay
on the same line as such a statement span (place
or reference 18, plain call 2, [.await] tail 2)
and are likewise not re-bodied here; the
remaining 441 are this round, checked by source
and line against every earlier let registry so
no occurrence is deducted twice.  Two heads
round 79's terminators misread are corrected
here, not silently absorbed: a match-guard
method-call head closed by [=>] (rmcp-client
http_client_adapter.rs:1310, counted as a place
scrutinee there) and a [tokio::select!] macro
scrutinee (core unified_exec
process_manager.rs:768, counted as a place
there); both are bodied now under their true
scrutinee kinds, so the 953 partition still
reconciles exactly.  A nested, tuple, struct,
discard, type-ascribed or [Ok]/[Err] pattern, a
string-literal scrutinee, a macro callee in call
form, a top-level operator in or around the
scrutinee, a method-call scrutinee closed by a
then-block or chain [&&] (round 79's family) and
a statement [let Some(..) = ..;] are not this
family.  Scrutinee kinds: place-ref 316,
plain-call 58, [.await] tail 27, path-call 21,
[?] tail 17, macro-call 1, method-call guard 1.
Contexts: if-let 366, let-chain 50, while-let
25; terminators then-block 372, chain-and 68,
guard-arrow 1.  Patterns: [Some(<ident>)] 436,
[Some(mut <ident>)] 5.  Place forms: ident 200,
reference 76, field 30, ref-mut 10.  Plain/path
argument counts: zero 5, one 43, two 22, three
3, four 6.  Callee leaves led by [var_os] 9,
[next] 6, [join_next] /
[run_git_command_with_timeout] / [map_err] 4;
bound names led by [path] 15, [value] 10,
[description] 8.  Test-file 72, production-file
369; all 18 crates carry any: rmcp-client 111,
core/tools 85, codex-mcp 72, shell-command 35,
git-utils 30, code-mode-runtime 22,
core/unified_exec 19, tools 15, ext/goal 12,
code-mode-host 11, apply-patch 6, code-mode 5,
execpolicy 4, file-watcher 4, code-mode-protocol
3, exec-server-protocol 3, file-search 2,
file-system 2.  322 single-line, spans total 689
lines, longest 16.  This round bodies all 441
semantic 1:1 (source, line, end_line,
pattern_kind, scrutinee_kind, context,
terminator, head text verbatim with whitespace
outside string literals collapsed and comments
dropped, since collapsing would let a line
comment swallow the following code; shared core
codex_body_let_conditional_some_remaining_
semantics.ml derives [pattern] / [binding_name]
/ [scrutinee_text], [pattern_kind] and
[scrutinee_kind] (agreeing with every registry
field), [place_kind] / [leaf_name] /
[argument_count] / [is_conditional_some_
remaining] / [question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked
before any bracket scan so a parenthesis, comma
or [?] inside a string cannot move a boundary;
host effects via run's check callback):

- codex_core_body_let_conditional_some_remaining_
  semantics.ml: core 104 (core/tools 85,
  core/unified_exec 19).

- codex_mcp_body_let_conditional_some_remaining_
  semantics.ml: codex-mcp 72.

- codex_rmcp_client_body_let_conditional_some_
  remaining_semantics.ml: rmcp-client 111.

- codex_tools_body_let_conditional_some_
  remaining_semantics.ml: remaining crates 154
  (shell-command 35, git-utils 30,
  code-mode-runtime 22, tools 15, ext/goal 12,
  code-mode-host 11, apply-patch 6, code-mode 5,
  execpolicy 4, file-watcher 4,
  code-mode-protocol 3, exec-server-protocol 3,
  file-search 2, file-system 2).

Recount after this round: conditional [Some]
ident let heads absent 0 of 441 bodied here (the
37 same-line statement-span heads of rounds
79-80 remain registered inside those spans, not
re-deducted); body primary-lens remaining
38,266 of 64,250 registered by lens (let 1,113,
macro 11,181, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 0, break 0,
continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and
the unpartitioned expression-statement layer
from round 30.  Equivalent-deduction caliber,
synced not re-censused: of the 441 heads, 73
already lay inside an earlier bodied registry
span and were already deducted there, so the
true residual falls by at least the other 368
heads; the bodied head texts carry inner
occurrences [?] 17, [.await] 35 and macro 5
beyond the heads, of which not already inside
an earlier bodied span are [?] 13, [.await] 29
and macro 4 (46 in all, no assert macro among
them); true residual therefore about 16,875
(range about 16,845-17,217, the round 79 range
less the 414 newly deducted), with the assert
30-60, closure 168 and unclassified-bucket
about-180 uncertainties still visible, never
allocated away.  Note the macro remainder still
contains the assert-family occurrences already
bodied as test assertion steps in earlier rounds,
not subtracted in the old caliber; likewise the
inner occurrences inside these 441 head texts
and the guarded blocks behind them stay in their
own lens remainders there.  Sampled decisions
(permission profile [permission_profile =
permission_profile] in
codex-mcp/src/connection_manager.rs, attaching
sandbox metadata only when a profile actually
resolved for the server; policy rejection reason
[reason = prompt_is_rejected_by_policy(..)] in
core/src/tools/approvals.rs, rejecting the
prompt only when policy names a reason,
otherwise approval proceeds to its next gate,
never to a fabricated approval; guardian
decision [decision =
self.request_guardian_approval(..).await], same
file, taken only when the guardian actually
decides, otherwise the user prompt runs; session
host decision [decision =
self.session_host_decision(&key).await] in
core/src/tools/network_approval.rs, returning
only a recorded decision, otherwise policy
denial and approval flow decide; EMA lease
[lease = ..lease_account_oauth_grant().await
.map_err(..)?] in
codex-mcp/src/ema_token_source.rs, binding only
a lease actually granted, a credential read
failure propagating as an error before any
binding) match the bodied texts and fail closed;
no production deviation found this round.
Negative probes added: an [Ok]/[Err], nested,
tuple or discard pattern, a string-literal
scrutinee, a macro callee in call form, a
top-level operator in or around the scrutinee, a
method-call scrutinee closed by a then-block or
chain [&&], a statement [let Some(..) = ..;], a
form merely mentioned in a string and a let-else
form are rejected by
[is_conditional_some_remaining], the place,
reference, [mut]-reference, plain-call,
path-call, [.await]-tail, [?]-tail, macro-block
and match-guard method shapes are accepted, the
production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml [match] on an [option] has no Rust borrow,
let-chain short-circuit or match-guard surface
to reuse; registered only, no replacement.
Selftest +14 checks added (2,058 total).

Completeness deepening round 79 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-78 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the remaining
method-call statement bindings of round 78, 39,182
remaining); this round opens the conditional-let
heads the statement partitions expressly excluded
and bodies the first coherent family at the
registered round size, the [Some]-pattern
method-call conditional bindings
[if let Some(<name>) = <receiver>.<method>(<args>)]
with its [while let] and let-chain ([&& let])
forms, 475 occurrences.  Only the binding head is
bodied -- the text runs from [let] to the
then-block [{] or the chain [&&] that follows the
scrutinee, never the guarded block itself, whose
inner occurrences stay in their own lens
remainders, as do the [if] / [while] lens heads
themselves.  The scrutinee method call evaluates
first, in full; the name binds only when the call
returns [Some], and only inside the guarded block
(or the rest of the chain): a [None] -- no
decision recorded yet, no grant pinned, no sandbox
registered for the environment, no ready
environment -- takes the else path, ends the
[while] loop or short-circuits the chain, and can
never leave a half-bound name, a default grant or
a fabricated environment behind.  Masked census
as in round 30 (string/comment/char-literal masked
for detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's [let]
21,822, [if let] 1,036, [while let] 56 and
[let mut] 2,851 exactly as census checks).  The
conditional [Some(<ident>)] / [Some(mut <ident>)]
heads occur 953 times (if-let, while-let and
let-chain contexts); 478 are not this family: a
place or reference scrutinee (336), a plain or
path callee (81), an [.await] tail (29), a
fallible [?] tail (17) and 15 heads already bodied
inside an earlier conditional-initializer
statement span on the same line, so this round
bodies the remaining 475 and no occurrence is
deducted twice (checked by source and line against
every earlier let registry).  A nested, tuple,
struct, discard, type-ascribed or [Ok]/[Err]
pattern, a string-literal receiver (none occur), a
top-level operator in or around the scrutinee and
a statement [let Some(..) = ..;] are not this
family; a turbofish outer call ([get::<T>()],
[downcast_ref::<E>()], 17) is, the type argument
being part of the one method resolution the
receiver selects.  Contexts: if-let 362, let-chain
90, while-let 23; terminators then-block 380,
chain-and 95 (a chain head may itself end at the
then-block).  Patterns: [Some(<ident>)] 472,
[Some(mut <ident>)] 3.  Receiver kinds: ident 283,
field 109, call 79, index 2, await 2.  Argument
counts: zero 249, one 219, two 6, five 1.  Method
leaves led by [as_ref] 56, [get] 41, [and_then]
35, [get_mut] 25, [remove] 24, [strip_prefix] 24,
[take] 19, [as_mut] 18; bound names led by
[value] 13, [state] 12, [c] / [owner_call] /
[cell] 10.  Test-file 20, production-file 455; 16
of 18 crates carry any: core/tools 102, codex-mcp
72, rmcp-client 65, shell-command 41, git-utils
32, tools 25, code-mode-runtime 24,
core/unified_exec 20, code-mode 19, ext/goal 18,
code-mode-host 18, apply-patch 17,
code-mode-protocol 13, execpolicy 3, file-watcher
3, file-search 2, exec-server-protocol 1
(file-system none).  288 single-line, spans total
890 lines, longest 55.  This round bodies all 475
semantic 1:1 (source, line, end_line,
pattern_kind, context, terminator, head text
verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing
would let a line comment swallow the following
code; shared core
codex_body_let_conditional_some_method_call_
semantics.ml derives [pattern] / [binding_name] /
[scrutinee_text], [pattern_kind] (agreeing with
every registry field), [receiver_text] /
[leaf_name] / [receiver_kind] / [argument_count] /
[is_turbofish] / [is_conditional_some_method_call]
/ [question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked
before any bracket scan so a parenthesis, comma or
[?] inside a string cannot move a boundary; host
effects via run's check callback):

- codex_core_body_let_conditional_some_method_call_
  semantics.ml: core 122 (core/tools 102,
  core/unified_exec 20).

- codex_mcp_body_let_conditional_some_method_call_
  semantics.ml: codex-mcp 72.

- codex_rmcp_client_body_let_conditional_some_
  method_call_semantics.ml: rmcp-client 65.

- codex_tools_body_let_conditional_some_method_
  call_semantics.ml: remaining crates 216
  (shell-command 41, git-utils 32, tools 25,
  code-mode-runtime 24, code-mode 19, ext/goal 18,
  code-mode-host 18, apply-patch 17,
  code-mode-protocol 13, execpolicy 3,
  file-watcher 3, file-search 2,
  exec-server-protocol 1).

Recount after this round: conditional [Some]
method-call let heads absent 0 of 475; body
primary-lens remaining 38,707 of 64,250 registered
by lens (let 1,554, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return
0, break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer
from round 30.  Equivalent-deduction caliber,
synced not re-censused: of the 475 heads, 53
already lay inside earlier bodied spans and were
already deducted there, so the true residual
falls by at least the other 422 heads; the bodied
head texts carry inner occurrences [let] 11, macro
8, [if] 5, [match] 4, [?] 4, [.await] 3, [return]
3 and [while] 1 beyond the heads, of which not
already inside an earlier bodied span are [if] 4,
[match] 4, inner [let] 3, macro 3, [?] 2,
[.await] 2 and [while] 1 (19 in all, no assert
macro among them); true residual therefore about
17,289 (range about 17,259-17,631, the round 78
range less the 441 newly deducted), with the
assert 30-60, closure 168 and unclassified-bucket
about-180 uncertainties still visible, never
allocated away.  Note the macro remainder still
contains the assert-family occurrences already
bodied as test assertion steps in earlier rounds,
not subtracted in the old caliber; likewise the
inner occurrences inside these 475 head texts and
the guarded blocks behind them stay in their own
lens remainders there.  Sampled decisions (network
approval decision [decision = self.decision.get()]
in core/src/tools/network_approval.rs, returning a
decision only once one is recorded, otherwise the
waiter keeps waiting; pinned EMA grant [grant =
self.local_grant.get()] in
codex-mcp/src/ema_auth.rs, reused only when
already pinned; environment sandbox [sandbox =
environment_sandboxes.get(..)] in
codex-mcp/src/mcp/mod.rs, granting environment
permissions only for a registered sandbox, a
non-local server without one being dropped, not
defaulted; ready environment [environment =
self.ready_environments.get(..).cloned()
.or_else(..)] in codex-mcp/src/runtime.rs, binding
only a ready or registered environment) match the
bodied texts and fail closed; no production
deviation found this round.  Negative probes
added: an [Ok]/[Err], nested, tuple or discard
pattern, a place scrutinee, a plain or path
callee, a macro callee, a string-literal receiver,
a top-level operator in or around the scrutinee,
an [.await] or [?] tail, a statement
[let Some(..) = ..;], a form merely mentioned in a
string and a let-else form are rejected by
[is_conditional_some_method_call], the if-let,
while-let, let-chain, [mut], turbofish,
field-receiver and nested-[?] receiver shapes are
accepted, the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder]
even under an allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml [match] on an [option] has no Rust
receiver-resolution, borrow or let-chain
short-circuit surface to reuse; registered only,
no replacement.  Selftest +13 checks added (2,044
total).

Completeness deepening round 78 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-77 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the explicit-
disambiguation bindings of round 77, 39,623
remaining); this round bodies the next coherent
family at the registered round size, the remaining
method-call let bindings
[let <pattern> = <receiver>.<method>(<args>);] and
its fallible form [<receiver>.<method>(<args>)?;]
-- the method-call bindings the earlier partitions
expressly deferred: a fallible [?] tail on any
receiver (the plain [recv.method(..)?] form rounds
67-68 left as its own later family), a field, path,
parenthesized, macro, async-block, index or
unary-[!] receiver, and the zero-argument fallible
tails the remaining zero-argument round excluded,
441 occurrences.  The receiver evaluates first, in
full, the method then runs on exactly that
receiver, and the pattern binds only after the call
completes; a fallible tail propagates the error
before any name exists, so a failed
[command.output()?], a missing environment from
[resolve_env(..)?] or a denied feature gate can
never leave a half-bound name or a default grant.
Masked census as in round 30 (string/comment/
char-literal masked for detection, original text
kept for verbatim excerpts; 636 files, reproducing
round 30's [let] 21,822, [if let] 1,036,
[while let] 56 and [let mut] 2,851 exactly as
census checks); if-let / while-let / let-chain
heads excluded from this family as in earlier
rounds, and a discard, type-ascribed, constructor
or struct pattern, a plain or path callee, a macro
callee, a string-literal receiver (48 further
statement bindings), a receiver carrying a
top-level operator (140, chiefly [match]/[if]
scrutinees feeding a method tail), a turbofish in
the receiver or outer call (27), an [.await] tail,
a let-else form and a top-level operator around
the call are not this family.  The shape occurs
6,955 times as a statement binding; 6,514 were
already bodied in rounds 40-77 under their
receiver, pattern, combinator, extraction or
explicit-disambiguation partitions, so this round
bodies the remaining 441 and no occurrence is
deducted twice (checked by source and line against
every earlier let registry).  Patterns: plain
identifier 404, [mut] identifier 23, tuple 14.
Fallible tail 282, plain tail 159.  Receiver
kinds: call 181, field 112, plain identifier 99,
parenthesized 21, async-block 9, unary-[!] 7,
path 6, macro 3, index 2, fallible-place 1.
Argument counts: zero 217 (chiefly the fallible
[output()?]), one 192, two 21, three 4, four 2,
five 3, six 1, seven 1.  Method leaves led by
[output] 72, [ok] 29, [then] 15, [get] 14,
[ready_mut] 13, [join] 11, [filter] 10; bound
names led by [output] 40, [environment] 13,
[replay] 11, [child] 10.  Test-file 152,
production-file 289; 17 of 18 crates carry any:
core/tools 98, shell-command 82, rmcp-client 69,
codex-mcp 59, git-utils 45, code-mode-host 18,
ext/goal 13, code-mode-runtime 11, apply-patch 11,
core/unified_exec 9, code-mode 7, tools 7,
file-search 3, file-system 3, file-watcher 2,
code-mode-protocol 2, exec-server-protocol 2
(execpolicy none).  Contexts: after [;] 280,
block head after [{] 110, after [}] 49, after []]
2.  Terminator [;] throughout; 237 single-line,
spans total 1,526 lines, longest 68.  This round
bodies all 441 semantic 1:1 (source, line,
end_line, pattern_kind, context, terminator,
binding text verbatim with whitespace outside
string literals collapsed and comments dropped,
since collapsing would let a line comment swallow
the following code; shared core
codex_body_let_remaining_method_call_semantics.ml
derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [receiver_text] /
[leaf_name] / [receiver_kind] / [argument_count] /
[is_fallible] / [is_remaining_method_call] /
[question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked
before any bracket scan so a parenthesis, comma or
[?] inside a string cannot move a boundary; host
effects via run's check callback):

- codex_core_body_let_remaining_method_call_
  semantics.ml: core 107 (core/tools 98,
  core/unified_exec 9).

- codex_mcp_body_let_remaining_method_call_
  semantics.ml: codex-mcp 59.

- codex_rmcp_client_body_let_remaining_method_call_
  semantics.ml: rmcp-client 69.

- codex_tools_body_let_remaining_method_call_
  semantics.ml: remaining crates 206
  (shell-command 82, git-utils 45, code-mode-host
  18, ext/goal 13, code-mode-runtime 11,
  apply-patch 11, code-mode 7, tools 7,
  file-search 3, file-system 3, file-watcher 2,
  code-mode-protocol 2, exec-server-protocol 2).

Recount after this round: remaining method-call
let bindings absent 0 of 441; body primary-lens
remaining 39,182 of 64,250 registered by lens
(let 2,029, macro 11,181, if 4,867, match 1,502,
for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer
from round 30.  Equivalent-deduction caliber,
synced not re-censused: of the 441 heads, 53
already lay inside earlier bodied spans and were
already deducted there, so the true residual
falls by at least the other 388 heads, from about
18,460 to at most about 18,072 before counting
inner occurrences newly inside these spans; the
bodied texts carry [?] 338, macro 42, [let] 34
beyond the heads, [.await] 16, [if] 11, [async]
11 and [match] 3, of which not already inside an
earlier bodied span are [?] 311 (chiefly the
fallible tails themselves), macro 32, [.await] 3,
[if] 3, inner [let] 2 and [async] 2, part of the
macro inner already bodied as predicate/error
macro families; true residual therefore about
17,730 (range about 17,700-18,072 by how much of
the inner macro layer was already deducted), with
the assert 30-60 and closure 168 uncertainties
still visible, never allocated away.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted in the old
caliber; likewise the inner occurrences inside
these 441 binding texts stay in their own lens
remainders there.  Sampled decisions (granted
permissions [grants = tool_ctx.step_context.turn
.granted_permissions(..)] in
core/src/tools/handlers/apply_patch.rs, binding
exactly the permissions the turn granted for that
environment, never a wider default; resolved
environment [env = invocation.step_context
.environments.resolve_env(id.as_deref())?] in
core/src/tools/handlers/extension_tools.rs,
binding nothing when the environment is absent;
feature gate [verify =
turn.config.features.enabled(
Feature::GuardianApproval)] in
core/src/tools/handlers/request_user_input.rs,
binding the configured verdict as read, a disabled
feature staying disabled; command output [output =
command.output()?] in git-utils/src/operations.rs,
binding only a completed process output, a spawn
failure propagating instead of an empty success)
match the bodied texts and fail closed; no
production deviation found this round.  Negative
probes added: a discard, type-ascribed or
constructor pattern, a plain or path callee, a
macro callee, a string-literal receiver, a
top-level operator in or around the receiver
(including a [match] scrutinee), a turbofish outer
call, an [.await] tail, a double [??], a form
merely mentioned in a string, an [if let] head and
a let-else form are rejected by
[is_remaining_method_call], the fallible,
field-receiver, tuple, parenthesized, unary-[!]
and nested-[?] receiver shapes are accepted, the
production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml method invocation is object dispatch with no
Rust receiver-resolution or [?] propagation
surface to reuse; registered only, no
replacement.  Selftest +13 checks added (2,031
total).

Completeness deepening round 77 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-76 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the remaining
path-call bindings of round 76, 40,065 remaining);
this round bodies the next coherent family at the
registered round size, the explicit-disambiguation
let bindings rounds 75-76 expressly deferred --
[let x = Arc::clone(&value);] reference-count
construction (257, the [::clone] leaf excluded
from both path-call rounds) and let bindings whose
initializer carries a top-level turbofish
[::<...>] explicit type argument (185, the
turbofish path calls likewise excluded), 442
occurrences.  Both forms spell out what inference
or method resolution would otherwise leave
implicit: [Arc::clone] names the reference-count
construction instead of a deep [Clone] of the
pointee, and a turbofish names the type a generic
callee produces instead of letting the binding
context infer it.  Neither form decides anything
by itself: the clone shares exactly the allocation
it was given and the turbofish only fixes the type
of the value the callee already produced, so an
absent session, gate, credential or sandbox entry
is never defaulted into existence by the binding.
Masked census as in round 30 (string/comment/
char-literal masked for detection, original text
kept for verbatim excerpts; 636 files, reproducing
round 30's [let] 21,822, [if let] 1,036,
[while let] 56 and [let mut] 2,851 exactly as
census checks); if-let / while-let / let-chain
heads excluded from this family as in earlier
rounds, and a discard, type-ascribed or
constructor pattern, a method-tail [value.clone()]
(round 51), a bare [clone(value)], a non-[Arc]
[::clone] path (none occurs), a turbofish nested
only inside a closure, async block or argument
list (25 further statement bindings, left to the
closure/async families), a string merely
mentioning either form and a let-else form are not
this family.  The [Arc::clone] form occurs 257
times as a statement binding and the top-level-
turbofish form 185 times; none was already bodied
in rounds 40-76 under another partition (checked
by source and line against every earlier let
registry), so this round bodies all 442 and no
occurrence is deducted twice.  Patterns: plain
identifier 360 (all 257 clones, 103 turbofish),
[mut] identifier 71 and tuple 11 (turbofish only).
Clone paths: [Arc::clone] 253,
[std::sync::Arc::clone] 4; clone argument by
reference 229, by value 28.  Turbofish leaves led
by [collect] 123, [IntoTransport] 12, [channel] 8,
[HashMap] 7, [BTreeMap] 6; exactly one top-level
turbofish per turbofish binding.  Bound names led
by [recorded] 14, [session] 13, [inner] 12,
[server] 12.  Test-file 252, production-file 190;
16 of 18 crates carry any: rmcp-client 114,
codex-mcp 111, core/tools 81, code-mode-host 32,
core/unified_exec 24, code-mode 15, git-utils 15,
shell-command 15, code-mode-runtime 14, ext/goal
5, tools 5, code-mode-protocol 3, file-watcher 3,
execpolicy 2, file-search 2,
exec-server-protocol 1 (apply-patch and
file-system none).  Contexts: after [;] 306, block
head after [{] 108, after [}] 28.  Terminator [;]
throughout; 322 single-line, spans total 1,474
lines, longest 156.  This round bodies all 442
semantic 1:1 (source, line, end_line,
pattern_kind, context, terminator, binding text
verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing
would let a line comment swallow the following
code; shared core
codex_body_let_explicit_disambiguation_
semantics.ml derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [callee_path] / [leaf_name]
/ [path_segments] / [argument_count] for an exact
path call, [is_arc_clone] /
[clone_argument_is_ref] /
[has_top_level_turbofish] / [turbofish_count] /
[turbofish_leaf] / [family_kind] /
[is_explicit_disambiguation] / [question_count] /
[await_count] / [has_closure_argument] on the
bodied text, with string literals (raw strings
included) masked before any bracket or turbofish
scan so a parenthesis, comma or [::<] inside a
string cannot move a boundary; host effects via
run's check callback):

- codex_core_body_let_explicit_disambiguation_
  semantics.ml: core 105 (core/tools 81,
  core/unified_exec 24).

- codex_mcp_body_let_explicit_disambiguation_
  semantics.ml: codex-mcp 111.

- codex_rmcp_client_body_let_explicit_
  disambiguation_semantics.ml: rmcp-client 114.

- codex_tools_body_let_explicit_disambiguation_
  semantics.ml: remaining crates 112
  (code-mode-host 32, code-mode 15, git-utils 15,
  shell-command 15, code-mode-runtime 14,
  ext/goal 5, tools 5, code-mode-protocol 3,
  file-watcher 3, execpolicy 2, file-search 2,
  exec-server-protocol 1).

Recount after this round: remaining explicit-
disambiguation let bindings absent 0 of 442; body
primary-lens remaining 39,623 of 64,250
registered by lens (let 2,470, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?]
5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the
secondary expression lenses and the unpartitioned
expression-statement layer from round 30.
Equivalent-deduction caliber, synced not
re-censused: of the 442 heads, 81 already lay
inside earlier bodied spans and were already
deducted there, so the true residual falls by at
least the other 361 heads, from about 18,860 to
at most about 18,499 before counting inner
occurrences newly inside these spans (the bodied
texts carry let 45 beyond the heads, macro 30,
[if] 32, [match] 15, [?] 20, [.await] 3, [async]
1, [return] 19, part already bodied or
step-deducted; 11 of the inner lets were not yet
bodied); true residual therefore about 18,460,
with the assert 30-60 and closure 168
uncertainties still visible, never allocated
away.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted in the old caliber; likewise the inner
occurrences inside these 442 binding texts stay
in their own lens remainders there.  Sampled
decisions (network-approval handle
[network_approval = Arc::clone(&network_approval)]
in core/src/tools/network_approval.rs, sharing
the one approval state, never a fresh unapproved
or pre-approved copy; execution gate
[execution_gate =
Arc::clone(&runtime.parallel_execution)] in
core/src/tools/parallel.rs, sharing the one
parallel-execution gate so cloned handles cannot
bypass its limit; pinned credential store
[pinned_credential_store =
Arc::clone(pinned_credential_store)] in
rmcp-client/src/rmcp_client.rs, sharing the
pinned store, never an unpinned fallback;
environment sandboxes [collect::<HashMap<_, _>>()]
in codex-mcp/src/mcp/mod.rs, collecting exactly
the sandboxes given; absent-config clone
[Arc::clone(current.config.as_ref().ok_or_else(
..)?)] in codex-mcp/src/runtime/status.rs binding
nothing when the config is absent) match the
bodied texts and fail closed; no production
deviation found this round.  Negative probes
added: a discard, type-ascribed or constructor
pattern, a method-tail [value.clone()], a bare
[clone(value)], a non-[Arc] [::clone] path, a
multi-argument [Arc::clone], a nested-only
turbofish, a string merely mentioning either
form, an [if let] head and a let-else form are
rejected by [is_explicit_disambiguation], the
[Arc::clone] by-reference and by-value shapes,
the [std::sync::Arc::clone] path and the [mut]
and tuple turbofish shapes are accepted, the
production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml has no Rust [Arc::clone] / turbofish
disambiguation surface to reuse; registered only,
no replacement.  Selftest +13 checks added (2,018
total).

Completeness deepening round 76 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-75 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the single-argument
plain-identifier path-call bindings of round 75,
40,521 remaining); this round bodies the next
coherent family at the registered round size, the
remaining path-call let bindings
[let <pattern> = Path::callee(<args>);] -- one
qualified-path callee (at least one [::]), at
least one argument (a sole string argument counts
one, never zero; a trailing comma does not make
another), no turbofish, no method chain, fallible
or [.await] tail, and the [::clone] leaf excluded
as its own later family (the path form
[Arc::clone(&value)] is reference-count
construction, distinct from the clone-tail
[recv.clone()] bindings of round 51), 456
occurrences.  These are the path-call bindings the
earlier partitions did not take: [mut]
single-argument bindings, multi-argument plain
bindings, tuple-pattern channel and split
bindings and one struct-pattern binding.  Every
argument evaluates first, in full and left to
right, the path callee then runs, and the pattern
binds only after the call completes, so an
approval payload, a launch permission set or a
channel pair cannot be observed half-bound, and
an absent grant or exposure is decided inside the
callee, never defaulted by the binding.  Masked
census as in round 30 (string/comment/char-literal
masked for detection, original text kept for
verbatim excerpts; 636 files, reproducing round
30's [let] 21,822, [if let] 1,036, [while let] 56
and [let mut] 2,851 exactly as census checks);
if-let / while-let / let-chain heads excluded
from this family as in earlier rounds, and a
discard, type-ascribed or constructor pattern, a
bare-identifier callee, a macro callee, a
zero-argument path call, a turbofish path call, a
[::clone] leaf, a method chain, a fallible [?]
tail, an [.await] tail, a let-else form and a
top-level operator expression around the call are
not this family.  The shape occurs 3,621 times as
a statement binding; 3,165 were already bodied in
rounds 40-75 under their pattern, constructor,
combinator or message-extraction partitions, so
this round bodies the remaining 456 and no
occurrence is deducted twice (checked by source
and line against every earlier let registry; the
[::clone] form occurs a further 257 times, none
yet bodied, and stays its own family, as do the
turbofish path-call bindings).  Patterns: [mut]
identifier 232, plain identifier 151, tuple 72,
struct 1.  Argument counts: one 233, two 106,
three 85, four 13, five 9, six 5, seven 4,
eleven 1.  Callee leaves led by [with_capacity]
43, [pin] 42, [new_uninitialized] 31, [channel]
28, [test_mcp_config] 24, [duplex] 22,
[namespaced] 22; bound names led by [manager] 46,
[config] 18, [result] 14, [observation] 14.
Path segments: two 371, three 57, four 28.
Test-file 290, production-file 166; 15 of 18
crates carry any: codex-mcp 168, rmcp-client 99,
core/tools 82, core/unified_exec 29,
code-mode-runtime 27, code-mode-host 11, tools 9,
git-utils 7, shell-command 7, code-mode 5,
exec-server-protocol 4, apply-patch 3,
code-mode-protocol 2, ext/goal 2, file-system 1
(execpolicy, file-search and file-watcher none).
Contexts: after [;] 316, block head after [{]
118, after [}] 22.  Terminator [;] throughout;
277 single-line, spans total 1,332 lines, longest
26.  This round bodies all 456 semantic 1:1
(source, line, end_line, pattern_kind, context,
terminator, binding text verbatim with whitespace
outside string literals collapsed and comments
dropped, since collapsing would let a line
comment swallow the following code; shared core
codex_body_let_remaining_path_call_semantics.ml
derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [callee_path] / [leaf_name]
/ [path_segments] / [argument_count] /
[is_remaining_path_call] / [question_count] /
[await_count] / [has_closure_argument] on the
bodied text, with string literals (raw strings
included) masked to an [S] placeholder before any
bracket or comma scan so a parenthesis, comma or
[?] inside a string cannot move an argument
boundary; host effects via run's check callback):

- codex_core_body_let_remaining_path_call_
  semantics.ml: core 111 (core/tools 82,
  core/unified_exec 29).

- codex_mcp_body_let_remaining_path_call_
  semantics.ml: codex-mcp 168.

- codex_rmcp_client_body_let_remaining_path_call_
  semantics.ml: rmcp-client 99.

- codex_tools_body_let_remaining_path_call_
  semantics.ml: remaining crates 78
  (code-mode-runtime 27, code-mode-host 11, tools
  9, git-utils 7, shell-command 7, code-mode 5,
  exec-server-protocol 4, apply-patch 3,
  code-mode-protocol 2, ext/goal 2, file-system
  1).

Recount after this round: remaining non-[clone]
path-call let bindings absent 0 of 456; body
primary-lens remaining 40,065 of 64,250
registered by lens (let 2,912, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?]
5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the
secondary expression lenses and the unpartitioned
expression-statement layer from round 30.
Equivalent-deduction caliber, synced not
re-censused: of the 456 heads, 28 already lay
inside earlier bodied spans and were already
deducted there, so the true residual falls by at
least the other 428 heads, from about 19,300 to
at most about 18,872 before counting inner
occurrences newly inside these spans (the bodied
texts carry macro 22, [.await] 5, [async] 6,
[if] 3, [match] 1, part already bodied or
step-deducted); true residual therefore about
18,860, with the assert 30-60 and closure 168
uncertainties still visible, never allocated
away.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted in the old caliber; likewise the inner
occurrences inside these 456 binding texts stay
in their own lens remainders there.  Sampled
decisions (approval payload [mut payload =
PermissionRequestPayload::bash(hook_command.clone(),
justification.clone(), cwd.clone())] in
core/src/tools/approvals.rs, binding exactly the
given command, justification and cwd with
escalated marking applied after; launch
permissions [permissions =
TerminalPermissions::for_launch(..)] in
core/src/tools/runtimes/unified_exec.rs, binding
the executor/native source and escalated/default
sandbox mode decided from the attempt with no
wider default; split declaration [(text,
declaration) =
codex_code_mode_protocol::split_tool_declaration(
..)] in code-mode-runtime/src/runtime/globals.rs,
binding both halves of the one split) match the
bodied texts; no production deviation found this
round.  Negative probes added: a discard, type-
ascribed or constructor pattern, a bare-
identifier or macro callee, a zero-argument path
call, a turbofish path call, a [::clone] leaf, a
method chain, a fallible [?] tail, an [.await]
tail, a top-level operator around the call, a
let-else form and a string merely mentioning a
path call are rejected by
[is_remaining_path_call], the [mut], tuple,
struct, multi-argument, sole-string-argument and
trailing-comma shapes are accepted, the
production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml qualified calls are module-path applications
with no Rust associated-function / path-resolution
surface to reuse; registered only, no
replacement.  Selftest +12 checks added (2,005
total).

Completeness deepening round 75 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250; rounds 30-74 bodied
predicate/error/panic/runtime macros, loop
transfer, async move blocks, the whole [return]
lens and let families through the remaining
zero-argument method-call bindings of round 74,
40,974 remaining); this round bodies the next
coherent family at the registered round size, the
single-argument path-call let bindings
[let x = Path::callee(arg);] binding a plain
identifier -- one qualified-path callee (at least
one [::]), exactly one argument (a trailing comma
does not make a second, and two string arguments
are two, never one masked comma), no turbofish,
no method chain, fallible or [.await] tail, and
the [::clone] leaf excluded as its own later
family (the path form [Arc::clone(&value)] is
reference-count construction, distinct from the
clone-tail [recv.clone()] bindings of round 51),
453 occurrences.  The single argument evaluates
first, in full, the path callee then runs, and
the plain name binds only after the call
completes, so a taken invocation id, a downgraded
session handle or a spawned shutdown task cannot
be observed half-bound, and an absent grant or
exposure is decided inside the callee, never
defaulted by the binding.  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's [let]
21,822, [if let] 1,036, [while let] 56 and
[let mut] 2,851 exactly as census checks);
if-let / while-let / let-chain heads excluded
from this family as in earlier rounds, and a
[mut], tuple, struct, discard or type-ascribed
pattern, a bare-identifier callee, a macro
callee, a zero- or multi-argument path call, a
turbofish path call, a [::clone] leaf, a method
chain, a fallible [?] tail, an [.await] tail, a
let-else form and a top-level operator expression
around the call are not this family.  The shape
occurs 1,429 times as a statement binding; 976
were already bodied in rounds 40-74 under their
pattern, constructor, combinator or
message-extraction partitions, so this round
bodies the remaining 453 and no occurrence is
deducted twice (checked by source and line
against every earlier let registry; the [::clone]
form occurs a further 257 times, none yet bodied,
and stays its own family, as do the patterned and
multi-argument path-call bindings).  Patterns:
plain identifier 453 throughout.  Callee leaves
led by [spawn] 98, [allow_any] 52, [for_test]
35, [make_mut] 23, [downgrade] 20, [plain] 18,
[keyring] 15; bound names led by
[approval_policy] 26, [permission_profile] 26,
[step_context] 20, [provider] 19, [step] 14.
Path segments: two 395, three 52, four 3, five
3.  Test-file 338, production-file 115; 15 of 18
crates carry any: core/tools 146, codex-mcp 123,
rmcp-client 70, code-mode-runtime 32,
code-mode-host 29, core/unified_exec 15, tools
9, code-mode 8, ext/goal 5, git-utils 5,
exec-server-protocol 3, file-watcher 3,
code-mode-protocol 2, file-search 2, apply-patch
1 (shell-command, execpolicy and file-system
none).  Contexts: after [;] 338, block head after
[{] 99, after [}] 16.  Terminator [;] throughout;
297 single-line, spans total 1,627 lines, longest
59.  This round bodies all 453 semantic 1:1
(source, line, end_line, pattern_kind, context,
terminator, binding text verbatim with whitespace
outside string literals collapsed and comments
dropped, since collapsing would let a line comment
swallow the following code; shared core
codex_body_let_single_arg_path_call_semantics.ml
derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [callee_path] / [leaf_name]
/ [path_segments] / [argument_count] /
[is_single_arg_path_call] / [question_count] /
[await_count] / [has_closure_argument] on the
bodied text, with string literals (raw strings
included) masked to an [S] placeholder before any
bracket or comma scan so a parenthesis, comma or
[?] inside a string cannot move the argument
boundary; host effects via run's check callback):

- codex_core_body_let_single_arg_path_call_
  semantics.ml: core 161 (core/tools 146,
  core/unified_exec 15).

- codex_mcp_body_let_single_arg_path_call_
  semantics.ml: codex-mcp 123.

- codex_rmcp_client_body_let_single_arg_path_call_
  semantics.ml: rmcp-client 70.

- codex_tools_body_let_single_arg_path_call_
  semantics.ml: remaining crates 99
  (code-mode-runtime 32, code-mode-host 29, tools
  9, code-mode 8, ext/goal 5, git-utils 5,
  exec-server-protocol 3, file-watcher 3,
  code-mode-protocol 2, file-search 2, apply-patch
  1).

Recount after this round: remaining
single-argument non-[clone] path-call plain-
identifier bindings absent 0 of 453; body
primary-lens remaining 40,521 of 64,250
registered by lens (let 3,368, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?]
5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the
secondary expression lenses and the unpartitioned
expression-statement layer from round 30.
Equivalent-deduction caliber, synced not
re-censused: of the 453 heads, 25 already lay
inside earlier bodied spans and were already
deducted there, so the true residual falls by at
least the other 428 heads, from about 19,800 to
at most about 19,372 before counting inner
occurrences newly inside these spans (the bodied
texts carry [.await] 87, [async] 77, macro 55,
inner [let] 53, [?] 22, [if] 8, [match] 5,
[for] 3, [while] 2, part already bodied or
step-deducted); true residual therefore about
19,300, with the assert 30-60 and closure 168
uncertainties still visible, never allocated
away.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted in the old caliber; likewise the inner
occurrences inside these 453 binding texts stay
in their own lens remainders there.  Sampled
decisions (taken invocation id
[invocation_id = std::mem::take(&mut
call.invocation_id)] in grpc_session/callbacks.rs,
consuming the id exactly once and leaving the
empty default behind so a replayed callback cannot
bind it twice; downgraded session handle
[session = Arc::downgrade(self)] in
grpc/routing.rs, binding a weak handle that never
keeps the session alive past shutdown; plain tool
name [name = ToolName::plain(
LIST_AGENT_MODELS_TOOL_NAME)] in router.rs,
binding exactly the constant name with no
namespace invented) match the bodied texts; no
production deviation found this round.  Negative
probes added: a [mut], tuple, discard or
type-ascribed pattern, a bare-identifier or macro
callee, a zero- or multi-argument path call (two
string arguments counted two), a turbofish path
call, a [::clone] leaf, a method chain, a
fallible [?] tail, an [.await] tail, a top-level
operator around the call, a let-else form and a
string merely mentioning a path call are rejected
by [is_single_arg_path_call], the plain,
trailing-comma, string-argument and [async move]
spawn shapes are accepted, the production
[policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on
success with a missing directory an error before
the name is bound (sandbox/approval standing
probes, resident in selftest).  ococ overlap:
OCaml qualified calls are module-path applications
with no Rust associated-function / path-resolution
surface to reuse; registered only, no
replacement.  Selftest +11 checks added (1,993
total).

Completeness deepening round 74 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async move]
blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-
constructor returns 619 round 38, plain-value returns
575 round 39 closing the [return] lens, Option/Result
constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings
514 round 42, type-ascribed let bindings 457 round
43, discard-pattern let bindings 453 round 44,
struct-literal let bindings 534 round 45, Arc::new
let bindings 547 round 46, conversion-constructor let
bindings 490 round 47, remaining let-else destructure
bindings 336 round 48 closing the let-else lens,
literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail
let bindings 631 round 51, literal-value let bindings
476 round 52, plain place-expression let bindings 495
round 53, panic-variant extraction let bindings 517
round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56,
zero-argument associated-constructor let bindings 603
round 57, argument-carrying associated-constructor
let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round
59, remaining zero-argument call let bindings 525
round 60, non-plain-pattern await let bindings 504
round 61, plain-call await let bindings 633 round
62, receiver-expression await let bindings 757 round
63 closing the plain-identifier await lens, await-
chain let bindings 517 round 64, plain/path-call
message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66
closing the message-extraction family, fallible non-
method-call let bindings 469 round 67, plain-
identifier-receiver argument-carrying method-call let
bindings 496 round 68, plain-identifier-pattern zero-
argument plain-identifier-receiver method-call let
bindings 522 round 69, argument-carrying chained-
receiver method-call let bindings 527 round 70,
multi-argument plain-identifier call let bindings 508
round 71, single-argument plain-identifier call let
bindings 456 round 72, patterned plain-identifier
call let bindings 466 round 73 closing the plain-
identifier call bindings, 41,519 remaining); this
round bodies the next coherent family at the
registered round size, the remaining zero-argument
method-call let bindings [let x = recv.method();]
outside the round 69 plain-identifier-pattern /
plain-identifier-receiver partition -- one
zero-argument method call, no turbofish, binding a
plain identifier (receiver then necessarily a call,
field, index, path, literal or mixed chain), a [mut]
identifier, a tuple pattern or a struct pattern, 545
occurrences, closing the plain zero-argument
method-call bindings (the turbofish form
[recv.collect::<Vec<_>>()] stays its own later
family).  The receiver place is evaluated first
(including every call, field load or index inside
the chain), autoref/autoderef then selects the
method, and the pattern matches only after the call
completes, so an approval policy, a catalog exposure
or a taken additional-permissions record cannot be
observed half-bound, and an absent grant or exposure
is decided inside the receiver chain, never
defaulted by the binding.  Masked census as in round
30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts;
636 files, reproducing round 30's [let] 21,822,
[if let] 1,036 and [while let] 56 exactly as census
checks); if-let / while-let / let-chain heads
excluded from this family as in earlier rounds, and
a plain identifier pattern on a plain identifier
receiver (round 69), a type ascription, a discard
pattern, a plain or path callee, a macro callee, an
argument-carrying method call, a turbofish method
call, a fallible [?] tail, an [.await] tail, a
let-else form and a top-level operator expression
around the call are not this family.  The shape
occurs 2,492 times as a statement binding; 1,947
were already bodied in rounds 40-73 under their
pattern, clone-tail, combinator, message-extraction
or round 69 partitions, so this round bodies the
remaining 545 and no occurrence is deducted twice
(checked by source and line against every earlier
registry).  Patterns: plain identifier 375, [mut]
identifier 133, tuple 36, struct 1.  Receivers: call
chain 279, plain identifier 123 (only under a
[mut]/tuple/struct pattern), field chain 109,
string/byte-string literal 18, index 8, mixed
call/field chain 6, path 2.  Bound names led by
[cursor] 21, [tool_name] 13, [bytes] 11, [builder]
11, [path] 9; method leaves led by [to_string] 59,
[collect] 27, [add_subscriber] 23, [walk] 22, [abs]
21.  Test-file 200, production-file 345; all 18
crates carry any: core/tools 168, codex-mcp 81,
rmcp-client 61, shell-command 48, code-mode-runtime
30, file-watcher 29, git-utils 27, core/unified_exec
26, apply-patch 12, code-mode 12, ext/goal 11,
code-mode-host 10, tools 10, file-search 9,
code-mode-protocol 4, exec-server-protocol 3,
execpolicy 3, file-system 1.  Contexts: after [;]
361, block head after [{] 125, after [}] 57, after
an attribute 2.  Terminator [;] throughout; 457
single-line, spans total 1,096 lines, longest 74.
This round bodies all 545 semantic 1:1 (source,
line, end_line, pattern_kind, context, terminator,
binding text verbatim with whitespace outside string
literals collapsed and comments dropped, since
collapsing would let a line comment swallow the
following code; shared core
codex_body_let_remaining_zero_arg_method_call_
semantics.ml derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [method_name] /
[receiver_kind] /
[is_remaining_zero_arg_method_call] /
[question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked before
any bracket scan; host effects via run's check
callback):

- codex_core_body_let_remaining_zero_arg_method_
  call_semantics.ml: core 194 (core/tools 168,
  core/unified_exec 26).

- codex_mcp_body_let_remaining_zero_arg_method_
  call_semantics.ml: codex-mcp 81.

- codex_rmcp_client_body_let_remaining_zero_arg_
  method_call_semantics.ml: rmcp-client 61.

- codex_tools_body_let_remaining_zero_arg_method_
  call_semantics.ml: remaining crates 209
  (shell-command 48, code-mode-runtime 30,
  file-watcher 29, git-utils 27, apply-patch 12,
  code-mode 12, ext/goal 11, code-mode-host 10,
  tools 10, file-search 9, code-mode-protocol 4,
  exec-server-protocol 3, execpolicy 3,
  file-system 1).

Recount after this round: remaining plain
zero-argument method-call bindings absent 0 of 545,
and the plain zero-argument method-call lens is
closed apart from the turbofish form, with the
path-call and remaining argument-carrying
method-call bindings still in the [let] remainder as
their own later families; body primary-lens
remaining 40,974 of 64,250 registered by lens (let
3,821, macro 11,181, if 4,867, match 1,502,
for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from round
30.  Note the macro remainder still contains the
assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted,
since this census registers occurrences, not
renamed-body equivalence; likewise the inner
[let]/[match]/[.await]/[?] and other occurrences
inside these 545 binding texts stay in their own
lens remainders.  Sampled decisions (approvals
policy [policy = ctx.review_context.turn().
approval_policy()] in approvals.rs, binding the
turn's actual policy with a sandbox-override
write-stdin request under [AskForApproval::Never]
without preapproval rejected before any prompt;
unified-exec additional-permissions record
[requested_additional_permissions =
args.additional_permissions.take()] in
preparation.rs, consuming the request exactly once
with an unpreapproved override under a
prompt-rejecting policy an error before any command
runs; MCP resource exposure [exposure =
mcp.config().mcp_server_catalog.exposure()] in
list_mcp_resources.rs, binding the catalog's computed
exposure, never a default-visible fallback) match
the bodied texts; no production deviation found this
round.  Negative probes added: the round 69
plain-identifier pattern on a plain identifier
receiver, a type ascription, a discard pattern, a
plain or path callee, a macro callee, an
argument-carrying or turbofish method call, a
fallible [?] tail, an [.await] tail, a top-level
operator around the call, a let-else form and a
string merely mentioning a method call are rejected
by [is_remaining_zero_arg_method_call], the
call-chain, field-chain, literal, [mut], tuple and
struct shapes are accepted, the production
[policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an
allow-all heuristic callback, and
[checked_directory] yields its value only on success
with a missing directory an error before the name is
bound (sandbox/approval standing probes, resident in
selftest).  ococ overlap: OCaml method calls are
object syntax ([obj#method]) with no Rust
receiver/autoref surface to reuse; registered only,
no replacement.  Selftest +12 checks added (1,982
total).

Completeness deepening round 73 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async move]
blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-
constructor returns 619 round 38, plain-value returns
575 round 39 closing the [return] lens, Option/Result
constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings
514 round 42, type-ascribed let bindings 457 round
43, discard-pattern let bindings 453 round 44,
struct-literal let bindings 534 round 45, Arc::new
let bindings 547 round 46, conversion-constructor let
bindings 490 round 47, remaining let-else destructure
bindings 336 round 48 closing the let-else lens,
literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail
let bindings 631 round 51, literal-value let bindings
476 round 52, plain place-expression let bindings 495
round 53, panic-variant extraction let bindings 517
round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56,
zero-argument associated-constructor let bindings 603
round 57, argument-carrying associated-constructor
let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round
59, remaining zero-argument call let bindings 525
round 60, non-plain-pattern await let bindings 504
round 61, plain-call await let bindings 633 round
62, receiver-expression await let bindings 757 round
63 closing the plain-identifier await lens, await-
chain let bindings 517 round 64, plain/path-call
message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66
closing the message-extraction family, fallible non-
method-call let bindings 469 round 67, plain-
identifier-receiver argument-carrying method-call let
bindings 496 round 68, plain-identifier-pattern zero-
argument plain-identifier-receiver method-call let
bindings 522 round 69, argument-carrying chained-
receiver method-call let bindings 527 round 70,
multi-argument plain-identifier call let bindings 508
round 71, single-argument plain-identifier call let
bindings 456 round 72, 41,985 remaining); this round
bodies the next coherent family at the registered
round size, the remaining patterned plain-identifier
call let bindings [let mut x = callee(..);] /
[let (a, b) = callee(..);] / [let [a, ..] =
callee(..);] -- one call of a bare-identifier callee
carrying any number of arguments, binding a [mut]
identifier, a tuple pattern or a slice pattern, 466
occurrences, closing the plain-identifier call
bindings (plain identifier pattern: zero-argument
round 60, multi-argument round 71, single-argument
round 72).  The callee place is read first, the
arguments evaluate left to right, then the call runs;
the pattern matches only after the call completes, so
a destructured namespace/name pair, a granted-
permissions record or a parsed applied/skipped/
conflicted triple cannot be observed half-bound, and
an absent grant, name or path is decided inside the
callee, never defaulted by the binding.  Masked
census as in round 30 (string/comment/char-literal
masked for detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's [let]
21,822, [if let] 1,036 and [while let] 56 exactly as
census checks); if-let / while-let / let-chain heads
excluded from this family as in earlier rounds, and a
plain identifier pattern, a type ascription, a path
callee, a method callee, a macro callee, a turbofish
callee, a fallible [?] tail, an [.await] tail, a
let-else form and a top-level operator expression
around the call are not this family.  The shape
occurs 534 times as a statement binding; 68 were
already bodied in rounds 40-72 under their pattern or
combinator partitions (zero-argument fixtures and
channel pairs), so this round bodies the remaining
466 and no occurrence is deducted twice (checked by
source and line against every earlier registry; the
plain-identifier-pattern plain call recounts 1,172
with 0 fresh, confirming the lens closes).  Patterns:
[mut] identifier 283, tuple 182, slice 1.  Argument
counts: 1 x300, 2 x68, 3 x64, 4 x9, 5 x3, 6 x9, 11
x13, and no zero-argument binding remains (a
string-literal argument counts even though masking
blanks it, and a trailing comma is not another
argument).  [mut] bound names led by [config] 25,
[request] 17, [status] 17, [pending] 13, [tool] 13;
callees led by [expect_text_output] 44, [request] 34,
[shell_with_snapshot] 29,
[create_gated_async_managed_client] 26, [output] 23.
Test-file 379, production-file 87; 13 of the 18
crates carry any: core/tools 156, codex-mcp 122,
rmcp-client 53, code-mode-host 49, code-mode-runtime
26, code-mode-protocol 17, code-mode 13, git-utils
9, tools 8, core/unified_exec 7, execpolicy 2,
file-watcher 2, shell-command 2 (apply-patch,
ext/goal, exec-server-protocol, file-search and
file-system none).  Contexts: after [;] 336, block
head after [{] 115, after [}] 15.  Terminator [;]
throughout; 328 single-line, spans total 1,118 lines,
longest 34.  This round bodies all 466 semantic 1:1
(source, line, end_line, pattern_kind, context,
terminator, binding text verbatim with whitespace
outside string literals collapsed and comments
dropped, since collapsing would let a line comment
swallow the following code; shared core
codex_body_let_patterned_plain_call_semantics.ml
derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [callee_name] /
[argument_count] / [is_patterned_plain_call] /
[question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked before
any bracket scan; host effects via run's check
callback):

- codex_core_body_let_patterned_plain_call_
  semantics.ml: core 163 (core/tools 156,
  core/unified_exec 7).

- codex_mcp_body_let_patterned_plain_call_
  semantics.ml: codex-mcp 122.

- codex_rmcp_client_body_let_patterned_plain_call_
  semantics.ml: rmcp-client 53.

- codex_tools_body_let_patterned_plain_call_
  semantics.ml: remaining crates 128 (code-mode-host
  49, code-mode-runtime 26, code-mode-protocol 17,
  code-mode 13, git-utils 9, tools 8, execpolicy 2,
  file-watcher 2, shell-command 2).

Recount after this round: remaining patterned
plain-identifier call bindings absent 0 of 466, and
the whole plain-identifier call lens is closed, with
the path-call and remaining method-call bindings
still in the [let] remainder as their own later
families; body primary-lens remaining 41,519 of
64,250 registered by lens (let 4,366, macro 11,181,
if 4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence;
likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 466 binding texts
stay in their own lens remainders.  Sampled decisions
(codex-mcp callable-name pair [(callable_namespace,
callable_name) = unique_callable_parts(.., &mut
used_names, ..)] in tools.rs, binding only a name
the callee has already inserted into [used_names]
and retrying with a hash suffix on collision, so a
duplicate callable name never reaches the catalog;
unified-exec permissions record [mut permissions =
apply_granted_turn_permissions(..)] in
preparation.rs, binding the merged granted profile
with its preapproved flag decided inside the callee
and a sandbox override without preapproval rejected
by the approval policy before any command runs;
git-apply triple [(mut applied_paths, mut
skipped_paths, mut conflicted_paths) =
parse_git_apply_output(..)] in apply.rs, binding the
three path sets as parsed, each sorted and
deduplicated before the result is returned, so a
conflicted path is never reported applied) match the
bodied texts; no production deviation found this
round.  Negative probes added: a plain identifier
pattern, a type ascription, a path callee, a method
callee, a macro callee, a turbofish callee, a
fallible [?] tail, an [.await] tail, a top-level
operator around the call, a let-else form and a
string merely mentioning a plain call are rejected
by [is_patterned_plain_call], the [mut], tuple and
slice shapes, a string argument carrying commas and
a trailing comma are accepted, the production
[unique_callable_parts] never rebinds a name already
in [used_names] (hash-suffix retry, new name
inserted), the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder] even
under an allow-all heuristic callback, and
[checked_directory] yields its value only on success
with a missing directory an error before the name is
bound (sandbox/approval standing probes, resident in
selftest).  ococ overlap: OCaml plain function
application is juxtaposition ([callee arg]) with
labelled and optional arguments, and its
[let (a, b) = ..] / [let mut] surface has no
parenthesised argument list to reuse; registered
only, no replacement.  Selftest +12 checks added
(1,970 total).

Completeness deepening round 72 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async move]
blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-
constructor returns 619 round 38, plain-value returns
575 round 39 closing the [return] lens, Option/Result
constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings
514 round 42, type-ascribed let bindings 457 round
43, discard-pattern let bindings 453 round 44,
struct-literal let bindings 534 round 45, Arc::new
let bindings 547 round 46, conversion-constructor let
bindings 490 round 47, remaining let-else destructure
bindings 336 round 48 closing the let-else lens,
literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail
let bindings 631 round 51, literal-value let bindings
476 round 52, plain place-expression let bindings 495
round 53, panic-variant extraction let bindings 517
round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56,
zero-argument associated-constructor let bindings 603
round 57, argument-carrying associated-constructor
let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round
59, remaining zero-argument call let bindings 525
round 60, non-plain-pattern await let bindings 504
round 61, plain-call await let bindings 633 round
62, receiver-expression await let bindings 757 round
63 closing the plain-identifier await lens, await-
chain let bindings 517 round 64, plain/path-call
message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66
closing the message-extraction family, fallible non-
method-call let bindings 469 round 67, plain-
identifier-receiver argument-carrying method-call let
bindings 496 round 68, plain-identifier-pattern zero-
argument plain-identifier-receiver method-call let
bindings 522 round 69, argument-carrying chained-
receiver method-call let bindings 527 round 70,
multi-argument plain-identifier call let bindings 508
round 71, 42,441 remaining); this round bodies the
next coherent family at the registered round size,
the remaining single-argument plain-identifier call
let bindings [let x = callee(arg);] -- one call of a
bare-identifier callee carrying exactly one argument,
binding a plain identifier name, 456 occurrences,
closing the plain-identifier-pattern plain-call
bindings (zero-argument round 60, multi-argument
round 71).  The callee place is read first, the
single argument evaluates, then the call runs; the
returned value binds only after the call completes,
so a sanitized tool name, a parsed shell script or a
redirect guard cannot be observed half-bound, and an
absent grant, category or header is decided inside
the callee, never defaulted by the binding.  Masked
census as in round 30 (string/comment/char-literal
masked for detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's [let]
21,822, [if let] 1,036 and [while let] 56 exactly as
census checks); if-let / while-let / let-chain heads
excluded from this family as in earlier rounds, and a
[mut] or tuple pattern (199 and 110 fresh, still
their own later families), a type ascription, a
multi-argument or zero-argument call, a path callee,
a method callee, a macro callee, a turbofish callee,
a fallible [?] tail, an [.await] tail, a let-else
form and a top-level operator expression around the
call are not this family.  The shape occurs 493 times
as a statement binding; 37 were already bodied in
rounds 40-71 under their pattern or combinator
partitions, so this round bodies the remaining 456
and no occurrence is deducted twice (checked by
source and line against every earlier registry).
Patterns: plain identifier 456 throughout.  Bound
names led by [recorder] 34, [patch] 18, [config] 13,
[name] 11, [args] 9; callees led by [new_recorder]
34, [wrap_patch] 18, [Some] 16, [host_absolute_path]
16, [starlark_string] 14.  Argument count 1
throughout (a string-literal argument counts even
though masking blanks it, and a trailing comma after
the single argument is not a second argument).
Test-file 245, production-file 211; 16 of the 18
crates carry any: core/tools 114, codex-mcp 74,
apply-patch 40, execpolicy 40, shell-command 36,
code-mode-runtime 28, rmcp-client 26,
core/unified_exec 21, ext/goal 20, git-utils 15,
code-mode-protocol 10, code-mode 9, tools 9,
file-search 8, code-mode-host 5, exec-server-protocol
1 (file-watcher and file-system none).  Contexts:
after [;] 282, block head after [{] 154, after [}] 19,
after an attribute 1.  Terminator [;] throughout; 404
single-line, spans total 781 lines, longest 39.  This
round bodies all 456 semantic 1:1 (source, line,
end_line, pattern_kind, context, terminator, binding
text verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing
would let a line comment swallow the following code;
shared core
codex_body_let_single_arg_plain_call_semantics.ml
derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [callee_name] /
[argument_count] / [is_single_arg_plain_call] /
[question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked before
any bracket scan; host effects via run's check
callback):

- codex_core_body_let_single_arg_plain_call_
  semantics.ml: core 135 (core/tools 114,
  core/unified_exec 21).

- codex_mcp_body_let_single_arg_plain_call_
  semantics.ml: codex-mcp 74.

- codex_rmcp_client_body_let_single_arg_plain_call_
  semantics.ml: rmcp-client 26.

- codex_tools_body_let_single_arg_plain_call_
  semantics.ml: remaining crates 221 (apply-patch 40,
  execpolicy 40, shell-command 36, code-mode-runtime
  28, ext/goal 20, git-utils 15, code-mode-protocol
  10, code-mode 9, tools 9, file-search 8,
  code-mode-host 5, exec-server-protocol 1).

Recount after this round: remaining single-argument
plain-identifier call [let x = callee(arg);] absent 0
of 456, with the [mut]/tuple-pattern single-argument
plain call, path call and remaining method-call
bindings still in the [let] remainder as their own
later families; body primary-lens remaining 41,985 of
64,250 registered by lens (let 4,832, macro 11,181,
if 4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence;
likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 456 binding texts
stay in their own lens remainders.  Sampled decisions
(codex-apps callable name [tool_name =
sanitize_name(tool_name)] in codex_apps.rs,
sanitizing before any connector prefix is stripped
so an unsanitized name never reaches the catalog;
tool-registry shell parse [parsed =
parse_shell_script(&command)] in registry.rs,
deriving command categories from the parse with
mixed or empty parses binding [mixed] / [unknown],
never a granted category; rmcp redirect guard
[prevent_proxy_authorization_redirect =
needs_redirect_check(&params)] in http_headers.rs,
binding [true] only when a redirect was stopped, the
scheme is plain http and a proxy-authorization
header is present, so the credential is rejected
rather than forwarded) match the bodied texts; no
production deviation found this round.  Negative
probes added: a [mut] pattern, a tuple pattern, a
type ascription, a multi-argument call, a
zero-argument call, a path callee, a method callee,
a macro callee, a turbofish callee, a fallible [?]
tail, an [.await] tail, a top-level operator around
the call, a let-else form and a string merely
mentioning a plain call are rejected by
[is_single_arg_plain_call], the plain
single-argument shape, a string argument carrying
commas and a trailing comma after the single
argument are accepted, and the production
[policy_check] binds [Forbidden] for [rm -rf
/some/important/folder] even under an allow-all
heuristic callback, with [checked_directory]
yielding its value only on success and a missing
directory an error before the name is bound
(sandbox/approval standing probes, resident in
selftest).  ococ overlap: OCaml plain function
application is juxtaposition ([callee arg]) with
labelled and optional arguments; there is no
parenthesised argument list surface to reuse;
registered only, no replacement.  Selftest +11 checks
added (1,958 total).

Completeness deepening round 71 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async move]
blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-
constructor returns 619 round 38, plain-value returns
575 round 39 closing the [return] lens, Option/Result
constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings
514 round 42, type-ascribed let bindings 457 round
43, discard-pattern let bindings 453 round 44,
struct-literal let bindings 534 round 45, Arc::new
let bindings 547 round 46, conversion-constructor let
bindings 490 round 47, remaining let-else destructure
bindings 336 round 48 closing the let-else lens,
literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail
let bindings 631 round 51, literal-value let bindings
476 round 52, plain place-expression let bindings 495
round 53, panic-variant extraction let bindings 517
round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56,
zero-argument associated-constructor let bindings 603
round 57, argument-carrying associated-constructor
let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round
59, remaining zero-argument call let bindings 525
round 60, non-plain-pattern await let bindings 504
round 61, plain-call await let bindings 633 round
62, receiver-expression await let bindings 757 round
63 closing the plain-identifier await lens, await-
chain let bindings 517 round 64, plain/path-call
message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66
closing the message-extraction family, fallible non-
method-call let bindings 469 round 67, plain-
identifier-receiver argument-carrying method-call let
bindings 496 round 68, plain-identifier-pattern zero-
argument plain-identifier-receiver method-call let
bindings 522 round 69, argument-carrying chained-
receiver method-call let bindings 527 round 70,
42,949 remaining); this round bodies the next
coherent family at the registered round size, the
remaining multi-argument plain-identifier call let
bindings [let x = callee(<args>);] -- one call of a
bare-identifier callee carrying at least two
arguments, binding a plain identifier name, 508
occurrences.  The callee place is read first, the
arguments evaluate left to right, then the call
runs; the returned value binds only after the call
completes, so a wrapped shell command, a normalized
tool list or a tool mode cannot be observed
half-bound, and an absent snapshot, prefix flag or
model capability is decided inside the callee, never
defaulted by the binding.  Masked census as in round
30 (string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636 files,
reproducing round 30's [let] 21,822, [if let] 1,036
and [while let] 56 exactly as census checks);
if-let / while-let / let-chain heads excluded from
this family as in earlier rounds, and a [mut] or
tuple pattern, a type ascription, a single-argument
or zero-argument call, a path callee, a method
callee, a macro callee, a turbofish callee, a
fallible [?] tail, an [.await] tail, a let-else form
and a top-level operator expression around the call
are not this family.  The shape occurs 517 times as
a statement binding; 9 were already bodied in rounds
40-70 under their pattern or combinator partitions,
so this round bodies the remaining 508 and no
occurrence is deducted twice (checked by source and
line against every earlier registry; a recount also
found 22 occurrences bodied twice across the
earliest let rounds, registered here without
changing the lens arithmetic, as with the macro
assert caveat below).  Patterns: plain identifier
508 throughout.  Bound names led by [invocation] 41,
[rewritten] 37, [result] 18, [create_tool] 17,
[tool] 14; callees led by [invocation] 35,
[maybe_wrap_shell_lc_with_snapshot] 31,
[tool_by_name] 20,
[normalize_tools_for_model_with_prefix] 14,
[rewrite_snapshot_credentials] 11.  Argument counts:
2 in 221, 3 in 119, 4 in 106, 5 in 19, 6 in 41, 7
in 1, 11 in 1.  Test-file 327, production-file 181;
16 of the 18 crates carry any: core/tools 212,
codex-mcp 105, rmcp-client 62, ext/goal 32,
shell-command 27, code-mode-runtime 18, tools 11,
code-mode 10, git-utils 9, core/unified_exec 8,
code-mode-protocol 7, code-mode-host 2, file-search
2, apply-patch 1, execpolicy 1, file-system 1
(file-watcher and exec-server-protocol none).
Contexts: after [;] 391, block head after [{] 95,
after [}] 22.  Terminator [;] throughout; 238
single-line, spans total 2,181 lines, longest 40.
This round bodies all 508 semantic 1:1 (source,
line, end_line, pattern_kind, context, terminator,
binding text verbatim with whitespace outside string
literals collapsed and comments dropped, since
collapsing would let a line comment swallow the
following code; shared core
codex_body_let_multi_arg_plain_call_semantics.ml
derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with
every registry field), [callee_name] /
[argument_count] / [is_multi_arg_plain_call] /
[question_count] / [await_count] /
[has_closure_argument] on the bodied text, with
string literals (raw strings included) masked before
any bracket scan; host effects via run's check
callback):

- codex_core_body_let_multi_arg_plain_call_
  semantics.ml: core 220 (core/tools 212,
  core/unified_exec 8).

- codex_mcp_body_let_multi_arg_plain_call_
  semantics.ml: codex-mcp 105.

- codex_rmcp_client_body_let_multi_arg_plain_call_
  semantics.ml: rmcp-client 62.

- codex_tools_body_let_multi_arg_plain_call_
  semantics.ml: remaining crates 121 (ext/goal 32,
  shell-command 27, code-mode-runtime 18, tools 11,
  code-mode 10, git-utils 9, code-mode-protocol 7,
  code-mode-host 2, file-search 2, apply-patch 1,
  execpolicy 1, file-system 1).

Recount after this round: remaining multi-argument
plain-identifier call [let x = callee(.., ..);]
absent 0 of 508, with the single-argument plain
call, path call and remaining method-call bindings
still in the [let] remainder as their own later
families; body primary-lens remaining 42,441 of
64,250 registered by lens (let 5,288, macro 11,181,
if 4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence;
likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 508 binding texts
stay in their own lens remainders.  Sampled
decisions (unified-exec snapshot wrap [wrapped =
maybe_wrap_shell_lc_with_snapshot(&command, shell,
shell_snapshot_location.as_ref(), ..)] in
runtimes/unified_exec.rs, binding the unwrapped
command when there is no snapshot or it does not
exist, so no snapshot environment is synthesized;
tool-catalog normalization [tools =
normalize_tools_for_model_with_prefix(tools,
self.prefix_mcp_tool_names,
&self.non_prefixed_mcp_tool_servers, exposure)] in
connection_manager/tool_catalog.rs, prefixing MCP
tool names only under the explicit flag and the
non-prefixed server list, never by default; spec-
plan tool mode [mode = effective_tool_mode(
turn_context, model_info)] in spec_plan.rs, deriving
the mode from turn and model together so neither
alone grants a mode) match the bodied texts; no
production deviation found this round.  Negative
probes added: a [mut] pattern, a tuple pattern, a
type ascription, a single-argument call, a
zero-argument call, a path callee, a method callee,
a macro callee, a turbofish callee, a fallible [?]
tail, an [.await] tail, a top-level operator around
the call, a let-else form and a string merely
mentioning a plain call are rejected by
[is_multi_arg_plain_call], the plain multi-argument
shape and a string argument carrying commas are
accepted, and the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder] even
under an allow-all heuristic callback, with
[checked_directory] yielding its value only on
success and a missing directory an error before the
name is bound (sandbox/approval standing probes,
resident in selftest).  ococ overlap: OCaml plain
function application is juxtaposition ([callee arg1
arg2]) with labelled and optional arguments; there
is no parenthesised comma argument list surface to
reuse; registered only, no replacement.  Selftest
+11 checks added (1,947 total).

Completeness deepening round 70 (2026-12-26, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async move]
blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-
constructor returns 619 round 38, plain-value returns
575 round 39 closing the [return] lens, Option/Result
constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings
514 round 42, type-ascribed let bindings 457 round
43, discard-pattern let bindings 453 round 44,
struct-literal let bindings 534 round 45, Arc::new
let bindings 547 round 46, conversion-constructor let
bindings 490 round 47, remaining let-else destructure
bindings 336 round 48 closing the let-else lens,
literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail
let bindings 631 round 51, literal-value let bindings
476 round 52, plain place-expression let bindings 495
round 53, panic-variant extraction let bindings 517
round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56,
zero-argument associated-constructor let bindings 603
round 57, argument-carrying associated-constructor
let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round
59, remaining zero-argument call let bindings 525
round 60, non-plain-pattern await let bindings 504
round 61, plain-call await let bindings 633 round
62, receiver-expression await let bindings 757 round
63 closing the plain-identifier await lens, await-
chain let bindings 517 round 64, plain/path-call
message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66
closing the message-extraction family, fallible non-
method-call let bindings 469 round 67, plain-
identifier-receiver argument-carrying method-call let
bindings 496 round 68, plain-identifier-pattern zero-
argument plain-identifier-receiver method-call let
bindings 522 round 69, 43,476 remaining); this round
bodies the next coherent family at the registered
round size, the remaining argument-carrying chained-
receiver method-call let bindings
[let x = recv.inner(..).method(<args>);] -- one method
call carrying at least one argument whose receiver is
itself a call expression, binding a plain or [mut]
name, 527 occurrences.  The receiver chain is
evaluated first, inner call before outer, then the
arguments left to right, then the outer method runs
with the chain's value as [self]; the returned value
binds only after the whole chain completes, so a
joined path, an approval reason or a writable-root
verdict cannot be observed half-bound, and an absent
approval source binds [false] / [None], never a
default grant.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636 files,
reproducing round 30's [let] 21,822, [if let] 1,036
and [while let] 56 exactly as census checks); if-let /
while-let / let-chain heads excluded from this family
as in earlier rounds, a bare-identifier receiver is
the round 68/69 family, and a field receiver, a
parenthesized receiver, a macro receiver, a zero-
argument outer call, a fallible [?] tail or in-chain
[?], an [.await] tail or in-chain [.await], a
top-level operator expression around the chain and a
turbofish outer call are not this family (a turbofish
inner call such as [collect::<Vec<_>>().join(..)] is).
The shape occurs 1,699 times as a statement binding;
1,172 were already bodied in rounds 40-69 under their
pattern, await, combinator or message-extraction
partitions, so this round bodies the remaining 527
and no occurrence is deducted twice (checked by source
and line against every earlier registry).  Patterns:
plain identifier 509, [mut] identifier 18.  Bound
names led by [path] 30, [snapshot_path] 26, [app] 12,
[root] 10, [policy_path] 8; outer method leaves led by
[join] 247, [is_some_and] 36, [filter] 22, [any] 21,
[or_else] 10; inner call leaves led by [path] 217,
[as_ref] 35, [new] 27, [iter] 20, [clone] 14.
Argument counts: 1 in 489, 2 in 37, 3 in 1.  Test-
file 263, production-file 264; all 18 crates carry
any: core/tools 131, rmcp-client 116, codex-mcp 54,
git-utils 49, apply-patch 44, shell-command 42,
code-mode-host 22, file-watcher 15, core/unified_exec
13, code-mode 9, execpolicy 8, file-search 8,
code-mode-runtime 5, ext/goal 5, code-mode-protocol
2, tools 2, exec-server-protocol 1, file-system 1.
Contexts: after [;] 423, block head after [{] 72,
after [}] 31, after []] 1.  Terminator [;] throughout;
289 single-line, spans total 2,060 lines, longest 63.
This round bodies all 527 semantic 1:1 (source, line,
end_line, pattern_kind, context, terminator, binding
text verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing
would let a line comment swallow the following code;
shared core
codex_body_let_chained_receiver_method_call_
semantics.ml derives [pattern] / [binding_name] /
[initializer_text], [pattern_kind] (agreeing with every
registry field), [receiver_text] / [method_leaf] /
[inner_call_leaf] / [argument_count] /
[is_chained_receiver_method_call] / [question_count] /
[await_count] / [has_closure_argument] on the bodied
text, with string literals (raw strings included)
masked before any bracket scan; host effects via run's
check callback):

- codex_core_body_let_chained_receiver_method_call_
  semantics.ml: core 144 (core/tools 131,
  core/unified_exec 13).

- codex_mcp_body_let_chained_receiver_method_call_
  semantics.ml: codex-mcp 54.

- codex_rmcp_client_body_let_chained_receiver_method_
  call_semantics.ml: rmcp-client 116.

- codex_tools_body_let_chained_receiver_method_call_
  semantics.ml: remaining crates 213 (git-utils 49,
  apply-patch 44, shell-command 42, code-mode-host 22,
  file-watcher 15, code-mode 9, execpolicy 8,
  file-search 8, code-mode-runtime 5, ext/goal 5,
  code-mode-protocol 2, tools 2, exec-server-protocol
  1, file-system 1).

Recount after this round: remaining argument-carrying
chained-receiver [let x = recv.inner(..).method(..);]
absent 0 of 527, with the zero-argument chained-
receiver, field-receiver and fallible method-call
bindings still in the [let] remainder as their own
later families; body primary-lens remaining 42,949 of
64,250 registered by lens (let 5,796, macro 11,181,
if 4,867, match 1,502, for-loop 1,233, while 117,
loop 101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary expression
lenses and the unpartitioned expression-statement
layer from round 30.  Note the macro remainder still
contains the assert-family occurrences already bodied
as test assertion steps in earlier rounds, not
subtracted, since this census registers occurrences,
not renamed-body equivalence; likewise the inner
[let]/[match]/[.await]/[?] and other occurrences
inside these 527 binding texts stay in their own lens
remainders.  Sampled decisions (orchestrator
[writable_root_metadata = file_system_root(..)
.is_some_and(|root| file_system.can_write_path(..))]
in orchestrator.rs, binding [false] when there is no
filesystem root so no root is writable by default;
network-approval [permission_profile = owner_call
.as_ref().map(..).or_else(|| review_environments
.turn_environments().find(..))] in network_approval.rs,
deriving the profile only from an owner call or a
reviewed environment, never a synthesized grant;
plugin-install [user_confirmed = response.as_ref()
.is_some_and(|response| response.action ==
ElicitationAction::Accept)] in
handlers/request_plugin_install.rs, binding [true]
only on an explicit accept) match the bodied texts; no
production deviation found this round.  Negative
probes added: a bare-identifier receiver, a field
receiver, a parenthesized receiver, a macro receiver,
a zero-argument outer call, a tuple pattern, a plain
call, a path call, a fallible [?] tail, an in-chain
[?], an [.await] tail, an in-chain [.await], a
top-level operator around the chain, a let-else form
and a string merely mentioning a chained call are
rejected by [is_chained_receiver_method_call], the
plain chained shape and a turbofish inner call are
accepted, and the production [policy_check] binds
[Forbidden] for [rm -rf /some/important/folder] even
under an allow-all heuristic callback, with
[checked_directory] yielding its value only on success
and a missing directory an error before the name is
bound (sandbox/approval standing probes, resident in
selftest).  ococ overlap: OCaml method calls go
through objects ([recv#method ()]) or module
functions; there is no Rust dot-method receiver
surface to reuse; registered only, no replacement.
Selftest +11 checks added (1,936 total).

Completeness deepening round 69 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
receiver-expression await let bindings 757 round 63 closing the
plain-identifier await lens, await-chain let bindings 517 round 64,
plain/path-call message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66 closing the
message-extraction family, fallible non-method-call let bindings 469
round 67, plain-identifier-receiver argument-carrying method-call let
bindings 496 round 68, 43,998 remaining); this round bodies the next
coherent family at the registered round size, the remaining
plain-identifier-pattern zero-argument plain-identifier-receiver
method-call let bindings [let x = recv.method();] -- one
zero-argument method call on a bare identifier receiver binding one
plain name, 522 occurrences.  The receiver is evaluated first, then
the method runs with the receiver as [self] and no arguments; the
returned value binds only after the call completes, so a permission
profile, a filesystem sandbox policy or a preapproval flag cannot be
observed half-bound, and an absent preapproval binds [false], never
a default grant.  Masked census as in round 30 (string/comment/
char-literal masked for detection, original text kept for verbatim
excerpts; 636 files, reproducing round 30's [let] 21,822, [if let]
1,036 and [while let] 56 exactly as census checks); if-let /
while-let / let-chain heads excluded from this family as in earlier
rounds, a [self] receiver is the round 50 family, and an
argument-carrying call (round 68), a [mut] or tuple pattern (122
fresh, still their own later family), a chained or field receiver, a
fallible [recv.method()?;] tail, an [.await] tail and a turbofish
call are not this family.  The shape occurs 775 times as a statement
binding; 253 were already bodied in rounds 40-68 under their
pattern, await, combinator or message-extraction partitions, so this
round bodies the remaining 522 and no occurrence is deducted twice
(checked by source and line against every earlier registry).
Patterns: plain identifier 522 throughout.  Bound names led by
[tools] 21, [root] 19, [policy] 18, [catalog] 16, [snapshot] 12;
receivers led by [builder] 23, [harness] 20, [parser] 18, [process]
17, [runtime] 13; method leaves led by [build] 47, [path] 31, [trim]
29, [to_string] 24, [tools] 21.  Argument count 0 throughout.
Test-file 206, production-file 316; 16 of 18 crates carry any:
core/tools 110, codex-mcp 89, rmcp-client 67, git-utils 45, ext/goal
35, code-mode-runtime 34, core/unified_exec 31, execpolicy 21,
shell-command 18, apply-patch 17, file-search 17, file-watcher 12,
tools 8, code-mode-host 6, code-mode-protocol 6, code-mode 6
(exec-server-protocol and file-system none).  Contexts: after [;]
358, block head after [{] 130, after [}] 34.  Terminator [;]
throughout; 522 single-line, spans total 522 lines, longest 1.  This
round bodies all 522 semantic 1:1 (source, line, end_line,
pattern_kind, context, terminator, binding text verbatim with
whitespace outside string literals collapsed and comments dropped,
since collapsing would let a line comment swallow the following
code; shared core codex_body_let_zero_arg_method_call_semantics.ml
derives [pattern] / [binding_name] / [initializer_text],
[pattern_kind] (agreeing with every registry field),
[receiver_text] / [method_leaf] / [argument_count] /
[is_zero_arg_method_call] / [question_count] / [await_count] /
[has_closure_argument] on the bodied text, with string literals (raw
strings included) masked before any bracket scan; host effects via
run's check callback):

- codex_core_body_let_zero_arg_method_call_semantics.ml:
  core 141 (core/tools 110, core/unified_exec 31).

- codex_mcp_body_let_zero_arg_method_call_semantics.ml:
  codex-mcp 89.

- codex_rmcp_client_body_let_zero_arg_method_call_semantics.ml:
  rmcp-client 67.

- codex_tools_body_let_zero_arg_method_call_semantics.ml:
  remaining crates 225 (git-utils 45, ext/goal 35,
  code-mode-runtime 34, execpolicy 21, shell-command 18,
  apply-patch 17, file-search 17, file-watcher 12, tools 8,
  code-mode-host 6, code-mode-protocol 6, code-mode 6).

Recount after this round: remaining plain-identifier-pattern
zero-argument [let x = recv.method();] absent 0 of 522, with the
[mut]/tuple-pattern zero-argument method-call bindings (122 fresh)
still in the [let] remainder as their own later family; body
primary-lens remaining 43,476 of 64,250 registered by lens (let
6,323, macro 11,181, if 4,867, match 1,502, for-loop 1,233, while
117, loop 101, return 0, break 0, continue 0, [?] 5,795, [.await]
6,995, async block 302, closure approx 5,012, unsafe block 48), plus
the secondary expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the macro remainder
still contains the assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence; likewise the
inner [let]/[match]/[.await]/[?] and other occurrences inside these
522 binding texts stay in their own lens remainders.  Sampled
decisions (orchestrator [permission_profile =
environment.permission_profile()] then [file_system_sandbox_policy =
permissions.file_system_sandbox_policy()] in orchestrator.rs,
deriving the profile and sandbox policy before the approval
requirement is computed from them; apply-patch [policy_context =
sandbox_context.policy_context()] in apply_patch.rs, deriving the
policy context from the granted sandbox before the patch paths are
checked against it; additional-permissions gate
[permissions_preapproved = preapproved_permissions.is_some()] in
handlers/mod.rs, binding [false] when no preapproval was stored so
an absent grant never preapproves) match the bodied texts; no
production deviation found this round.  Negative probes added: an
argument-carrying call, a [mut] pattern, a tuple pattern, a chained
receiver, a field receiver, a [self] receiver, a plain call, a path
call, a fallible [?] tail, an [.await] tail, a let-else form and a
string merely mentioning a method call are rejected by
[is_zero_arg_method_call], the plain zero-argument shape is accepted,
and the production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an allow-all heuristic
callback, with [checked_directory] yielding its value only on
success and a missing directory an error before the name is bound
(sandbox/approval standing probes, resident in selftest).  ococ
overlap: OCaml method calls go through objects ([recv#method ()]) or
module functions; there is no Rust dot-method receiver surface to
reuse; registered only, no replacement.  Selftest +11 checks added
(1,925 total).

Completeness deepening round 68 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
receiver-expression await let bindings 757 round 63 closing the
plain-identifier await lens, await-chain let bindings 517 round 64,
plain/path-call message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66 closing the
message-extraction family, fallible non-method-call let bindings 469
round 67, 44,494 remaining); this round bodies the next coherent
family at the registered round size, the remaining plain-identifier-
receiver argument-carrying method-call let bindings
[let x = recv.method(<args>);] -- one method call on a bare
identifier receiver carrying at least one argument, 496
occurrences.  The receiver is evaluated first, then the arguments
left to right, then the method runs with the receiver as [self];
the returned value binds only after the call completes, so a policy
check, a sandbox-context derivation or a pending-approval
registration cannot be observed half-bound.  Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, reproducing round 30's
[let] 21,822, [if let] 1,036 and [while let] 56 exactly as census
checks); if-let / while-let / let-chain heads excluded from this
family as in earlier rounds, a [self] receiver is the round 50
family, and a chained or field receiver, a zero-argument call, a
fallible [recv.method(..)?;] tail (287 fresh, still its own later
family), an [.await] tail and a turbofish call are not this
family.  A string-literal argument counts as an argument even
though masking blanks it, so [root.join("x")] is in the family.
The shape occurs 690 times as a statement binding; 194 were already
bodied in rounds 40-67 under their pattern, await, combinator or
message-extraction partitions, so this round bodies the remaining
496 and no occurrence is deducted twice (checked by source and line
against every earlier registry).  Patterns: plain identifier 454,
tuple 25, [mut] identifier 17.  Bound names led by [sender] 14,
[remaining] 12, [evaluation] 11, [response] 10, [first] 10;
receivers led by [policy] 23, [root] 19, [manager] 19, [service]
17, [cache] 16; method leaves led by [join] 72, [make_sender] 19,
[get_or_create_pending_approval] 15, [check] 14, [get_or_build]
12.  Argument counts: 1 in 321, 2 in 111, 3 in 26, 4 in 24, 5 in
7, 6 in 7.  Test-file 265, production-file 231; 15 of 18 crates
carry any: core/tools 137, codex-mcp 96, rmcp-client 82, git-utils
33, code-mode-runtime 31, file-watcher 25, execpolicy 24,
code-mode-host 15, shell-command 13, file-search 12, apply-patch
11, core/unified_exec 7, code-mode 4, code-mode-protocol 3,
ext/goal 3 (tools, exec-server-protocol and file-system none).
Contexts: after [;] 388, block head after [{] 87, after [}] 20,
after []] 1.  Terminator [;] throughout; 365 single-line, spans
total 1,097 lines, longest 24.  This round bodies all 496 semantic
1:1 (source, line, end_line, pattern_kind, context, terminator,
binding text verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing would let a line
comment swallow the following code; shared core
codex_body_let_ident_receiver_method_call_semantics.ml derives
[pattern] / [binding_name] / [initializer_text], [pattern_kind]
(agreeing with every registry field), [receiver_text] /
[method_leaf] / [argument_count] /
[is_ident_receiver_method_call] / [question_count] /
[await_count] / [has_closure_argument] on the bodied text, with
string literals (raw strings included) masked before any bracket
scan; host effects via run's check callback):

- codex_core_body_let_ident_receiver_method_call_semantics.ml:
  core 144 (core/tools 137, core/unified_exec 7).

- codex_mcp_body_let_ident_receiver_method_call_semantics.ml:
  codex-mcp 96.

- codex_rmcp_client_body_let_ident_receiver_method_call_
  semantics.ml: rmcp-client 82.

- codex_tools_body_let_ident_receiver_method_call_semantics.ml:
  remaining crates 174 (git-utils 33, code-mode-runtime 31,
  file-watcher 25, execpolicy 24, code-mode-host 15, shell-command
  13, file-search 12, apply-patch 11, code-mode 4,
  code-mode-protocol 3, ext/goal 3).

Recount after this round: remaining plain-identifier-receiver
argument-carrying [let x = recv.method(<args>);] absent 0 of 496,
with the fallible plain method-call bindings (287 fresh) still in
the [let] remainder as their own later family; body primary-lens
remaining 43,998 of 64,250 registered by lens (let 6,845, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 496 binding texts stay in their own
lens remainders.  Sampled decisions (execpolicy [evaluation =
policy.check(&tokens(&["rm", "-rf", ..]), &allow_all)] in
execpolicy/tests/basic.rs, yielding [Forbidden] from the prefix
rule even under an allow-all heuristic; apply-patch [sandbox =
turn_environment.sandbox_context(grants)] in apply_patch.rs,
deriving the sandbox from the granted permissions before the patch
cwd is checked against it; network-approval [(first,
first_is_owner) = service.get_or_create_pending_approval(key
.clone())] in network_approval_tests.rs, handing ownership to
exactly one waiter per pending key) match the bodied texts; no
production deviation found this round.  Negative probes added: a
zero-argument call, a chained receiver, a field receiver, a [self]
receiver, a plain call, a path call, a fallible [?] tail, an
[.await] tail, a let-else form and a string argument merely
mentioning a method call are rejected by
[is_ident_receiver_method_call], a string-literal argument, a
[mut] pattern, a tuple pattern and a closure argument are
accepted, and the production [policy_check] binds [Forbidden] for
[rm -rf /some/important/folder] even under an allow-all heuristic
callback, with [checked_directory] yielding its value only on
success and a missing directory an error before the name is bound
(sandbox/approval standing probes, resident in selftest).  ococ
overlap: OCaml method calls go through objects ([recv#method arg])
or module functions; there is no Rust dot-method receiver surface
to reuse; registered only, no replacement.  Selftest +10 checks
added (1,914 total).

Completeness deepening round 67 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
receiver-expression await let bindings 757 round 63 closing the
plain-identifier await lens, await-chain let bindings 517 round 64,
plain/path-call message-extraction let bindings 482 round 65, chained-
receiver message-extraction let bindings 410 round 66 closing the
message-extraction family, 44,963 remaining); this round bodies the
next coherent family, the remaining fallible let bindings whose
initializer is not a plain method call -- a [let] statement whose
initializer ends in a single [?] propagation step over a plain call
[let x = f(<args>)?;] (240), an associated-function call
[let x = Path::f(<args>)?;] (166), a turbofish call
[let x = Path::f::<T>(<args>)?;] /
[let x = <chain>.collect::<Result<..>>()?;] (32), a macro call
[let x = tokio::try_join!(..)?;] (4), a bare place [let x = value?;]
(26) or the one [unsafe] block [let server = unsafe { .. }?;], 469
occurrences.  The [?] unwraps inside the binding: success binds the
payload, failure returns from the enclosing function (error converted
through [From]) before the name exists, so a failed call cannot leave
a half-bound name or a default value.  Masked census as in round 30
(string/comment/char-literal masked for detection, original text kept
for verbatim excerpts; 636 files, reproducing round 30's [let] 21,822
exactly as a census check); if-let / while-let / let-chain heads
excluded from this family as in earlier rounds, and a plain
method-call receiver ([let x = recv.method(..)?;], 287 fresh) is not
this family -- it stays in the [let] remainder as its own later
family.  The shape occurs 805 times as a statement binding; 336 were
already bodied in rounds 40-66 under their pattern, await,
zero-argument or message-extraction partitions, so this round bodies
the remaining 469 and no occurrence is deducted twice (checked by
source and line against every earlier registry).  Patterns: plain
identifier 407, tuple 34, [mut] identifier 22, struct destructure 6.
Bound names led by [key] 31, [arguments] 16, [args] 10, [server] 10,
[program] 9; callee leaves led by [compute_store_key] 35, [parse] 29,
[cargo_bin] 20, [to_value] 13, [collect] 12.  Argument counts: 0 in
20, 1 in 227, 2 in 122, 3 in 37, 4 in 22, 5 or more in 14; place and
block carry none.  Test-file 148, production-file 321; 17 of 18
crates carry any: rmcp-client 191, core/tools 71, shell-command 42,
git-utils 34, code-mode-host 22, apply-patch 21, codex-mcp 21,
code-mode-runtime 17, exec-server-protocol 14, tools 8, code-mode 7,
execpolicy 7, code-mode-protocol 5, file-search 4, file-system 3,
file-watcher 1, core/unified_exec 1 (ext/goal none).  Contexts: after
[;] 290, block head after [{] 153, after [}] 26.  Terminator [;]
throughout; exactly one trailing [?] each, 388 single-line, spans
total 832 lines, longest 18.  This round bodies all 469 semantic 1:1
(source, line, end_line, pattern_kind, call_kind, context, terminator,
binding text verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing would let a line
comment swallow the following code; shared core
codex_body_let_fallible_call_semantics.ml derives [pattern] /
[binding_name] / [initializer_text], [pattern_kind] and [call_kind]
(agreeing with every registry field), [callee_text] / [callee_leaf] /
[argument_count] / [try_tail_count] / [is_fallible_call] /
[question_count] / [has_closure_argument] and the kind predicates on
the bodied text, with string literals (raw strings included) masked
before any bracket scan; host effects via run's check callback):

- codex_core_body_let_fallible_call_semantics.ml: core 72
  (core/tools 71, core/unified_exec 1).

- codex_mcp_body_let_fallible_call_semantics.ml: codex-mcp 21.

- codex_rmcp_client_body_let_fallible_call_semantics.ml:
  rmcp-client 191.

- codex_tools_body_let_fallible_call_semantics.ml: remaining crates
  185 (apply-patch 21, code-mode 7, code-mode-host 22,
  code-mode-protocol 5, code-mode-runtime 17, exec-server-protocol
  14, execpolicy 7, file-search 4, file-system 3, file-watcher 1,
  git-utils 34, shell-command 42, tools 8).

Recount after this round: remaining fallible non-method-call
[let x = f(..)?;] / [Path::f(..)?;] / [value?;] absent 0 of 469, with
the plain method-call fallible bindings (287 fresh) still in the
[let] remainder as their own later family; body primary-lens
remaining 44,494 of 64,250 registered by lens (let 7,341, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 469 binding texts stay in their own
lens remainders, and the [?] lens remainder is not reduced by this
round beyond the [let] lens, since these propagations were already
counted there as occurrences.  Sampled fallible decisions
(environment-info [EnvironmentInfoArgs { environment_id } =
parse_arguments(arguments)?] in environment_info.rs, propagating a
malformed payload rather than selecting a default environment; OAuth
[key = compute_store_key(server_name, url)?] in oauth.rs, propagating
rather than keying credentials under a fallback identity; MCP
resource [server_key = resolve_resource_server(..)?] in
mcp_resource.rs, propagating rather than reading from an unresolved
server) match the bodied texts; no production deviation found this
round.  Negative probes added: a plain method call, an [.await] tail,
an [.expect(..)] extraction, a double [??], a let-else form, an
infallible call with no [?] and a string argument merely mentioning
[?] are rejected by [is_fallible_call], a turbofish method chain and
a bare place are accepted with their own call kinds, a string
argument still counts as an argument, and the production
[checked_directory] yields its value only on success, with a missing
directory an error before the name is bound (sandbox/approval
standing probe).  ococ overlap: OCaml [let x = f ()] binds a
synchronously produced value and raises or returns a result
explicitly; there is no [?] propagation operator that exits the
enclosing function before the name binds; registered only, no
replacement.  Selftest +10 checks added (1,904 total).

Completeness deepening round 66 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
receiver-expression await let bindings 757 round 63 closing the
plain-identifier await lens, await-chain let bindings 517 round 64,
plain/path-call message-extraction let bindings 482 round 65, 45,373
remaining); this round bodies the next coherent family, the remaining
message-annotated extraction let bindings whose receiver is a chained
expression -- a [let] statement whose initializer ends in
[.expect(msg)] (351, panics with the message on the opposite variant),
[.context(msg)?] (54, annotates and propagates; 1 binds the annotated
error itself with no [?]) or [.with_context(|| format!(..))?] (5,
lazily builds the message only on the error path), where the receiver
is a method call [let x = recv.method(..).expect(msg);] (319, turbofish
method calls included), a fallible receiver [let x = recv()?.expect(msg);]
(56, the inner [?] propagates before the extraction runs), a field
[let x = recv.field.expect(msg);] (18), a plain place
[let x = value.expect(msg);] (12), a macro call
[let x = tokio::try_join!(..).expect(msg);] (3) or a turbofish
associated call [let x = Path::f::<T>(..).expect(msg);] (2), 410
occurrences, closing the message-extraction family.  Masked census as
in round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, reproducing round 30's
[let] 21,822 exactly as a census check); if-let / while-let /
let-chain heads excluded from this family as in earlier rounds, and a
plain or path call receiver (round 65) or an [.await] receiver (the
await families) is not this family.  The shape occurs 1,573 times as a
statement binding; 1,163 were already bodied in rounds 40-65 under
their pattern, await or plain/path-call initializer partitions, so
this round bodies the remaining 410 and no occurrence is deducted
twice (checked by source and line against every earlier registry).
Three lookalikes stay unbodied: [cache.context(identity, config)?] in
connection_manager.rs (2) and its test (1) call an ordinary [context]
method with several arguments, not anyhow's single-message [context],
so the family requires exactly one message argument.  Patterns: plain
identifier 379, [mut] identifier 22, tuple 9.  Bound names led by
[output] 23, [stored] 15, [method] 12, [requests] 11, [properties] 10;
receiver leaves led by [output] 29, [as_ref] 23, [lock] 18,
[prepare_call] 17, [load_oauth_tokens_from_file] 14.  Message kinds:
string literal 404, [with_context] closure 5, annotated-error value 1.
Test-file 306, production-file 104; 14 of 18 crates carry any:
rmcp-client 126, core/tools 96, codex-mcp 81, code-mode-host 29,
git-utils 28, core/unified_exec 15, file-watcher 9, code-mode-runtime
7, exec-server-protocol 4, ext/goal 4, file-search 4, apply-patch 3,
tools 3, code-mode 1.  Contexts: after [;] 340, block head after [{]
51, after [}] 16, after an attribute [#[expect(..)]] 3.  Terminator
[;] throughout; 58 end in a fallible [?;] tail, 140 single-line, spans
total 1,528 lines, longest 26.  This round bodies all 410 semantic 1:1
(source, line, end_line, pattern_kind, receiver_kind, tail_kind,
context, terminator, binding text verbatim with whitespace outside
string literals collapsed and comments dropped, since collapsing would
let a line comment swallow the following code; shared core
codex_body_let_chained_message_extraction_semantics.ml derives
[pattern] / [binding_name] / [initializer_text], [pattern_kind] /
[receiver_kind] / [tail_kind] (agreeing with every registry field),
[receiver_text] / [receiver_leaf] / [message_text] / [message_kind] /
[message_argument_count] / [try_tail_count] /
[is_chained_message_extraction] / [expect_count] /
[has_closure_argument] and the kind predicates on the bodied text,
with string literals (raw strings included) masked before any bracket
scan; host effects via run's check callback):

- codex_core_body_let_chained_message_extraction_semantics.ml: core 111
  (core/tools 96, core/unified_exec 15).

- codex_mcp_body_let_chained_message_extraction_semantics.ml: codex-mcp
  81.

- codex_rmcp_client_body_let_chained_message_extraction_semantics.ml:
  rmcp-client 126.

- codex_tools_body_let_chained_message_extraction_semantics.ml:
  remaining crates 92 (apply-patch 3, code-mode 1, code-mode-host 29,
  exec-server-protocol 4, ext/goal 4, file-search 4, file-watcher 9,
  git-utils 28, tools 3).

Recount after this round: remaining chained-receiver
message-extraction [let x = recv.method(..).expect(msg);] /
[recv()?.context(msg)?;] absent 0 of 410, and the message-extraction
family closed; body primary-lens remaining 44,963 of 64,250 registered
by lens (let 7,810, macro 11,181, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the macro remainder
still contains the assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence; likewise the
inner [let]/[match]/[.await]/[?] and other occurrences inside these
410 binding texts stay in their own lens remainders.  Sampled
extraction decisions (MCP network-policy capture
[self.network_policy_metadata.as_ref().context("MCP network policy
metadata source is unavailable")?] and [permission_profile.context("MCP
server has no captured permission authority")?] in network_policy.rs,
both propagating rather than binding a default permission profile;
OAuth store update [read_fallback_file_unlocked()?.context("OAuth file
disappeared")?] in resolved_store.rs, propagating rather than
recreating a vanished credential file) match the bodied texts; no
production deviation found this round.  Negative probes added: a plain
call receiver, a path call receiver, an [.await] receiver, an ordinary
multi-argument [cache.context(identity, config)?] method, an [unwrap]
tail, an [expect] that is not the tail, a let-else form and a message
mentioning [.expect] are rejected by [is_chained_message_extraction],
[with_context] is not read as [context], a [context] tail without [?]
binds the annotated error itself, a turbofish method receiver stays a
method call while a turbofish associated call is its own receiver
kind, and the production [checked_directory] yields its value only on
success, with a missing directory an error before the name is bound
(sandbox/approval standing probe).  ococ overlap: OCaml
[let x = f ()] binds a synchronously produced value and raises or
returns a result explicitly; there is no [.expect(msg)] / anyhow
[context] extraction convention; registered only, no replacement.
Selftest +10 checks added (1,894 total).

Completeness deepening round 65 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
receiver-expression await let bindings 757 round 63 closing the
plain-identifier await lens, await-chain let bindings 517 round 64,
45,855 remaining); this round bodies the next coherent family, the
message-annotated extraction let bindings whose receiver is a plain
or path call -- a [let] statement whose initializer is exactly a
free-function call [let x = f(<args>).expect(msg);] (240) or an
associated-function call [let x = Path::f(<args>).expect(msg);]
(242), where the tail step carries a message: [.expect(msg)] (450,
panics with the message on the opposite variant), [.context(msg)?]
(20, annotates and propagates; 2 bind the annotated error itself
with no [?]) or [.with_context(|| format!(..))?] (12, lazily builds
the message only on the error path), 482 occurrences.  Masked census
as in round 30 (string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636 files, reproducing
round 30's [let] 21,822 exactly as a census check); if-let /
while-let / let-chain heads excluded from this family as in earlier
rounds (none carries this shape), and a method-call or place
receiver ([<recv>.method(..).expect(msg)], [<place>.expect(msg)]) is
not this family -- the receiver must be exactly one plain or
[::]-path call.  The shape occurs 637 times as a statement binding;
155 were already bodied in rounds 40-64 under their pattern or
initializer partitions, so this round bodies the remaining 482 and
no occurrence is deducted twice (checked by source and line against
every earlier registry).  Patterns: plain identifier 463, [mut]
identifier 14, tuple 5.  Bound names led by [schema] 42, [dir] 28,
[outcome] 25, [temp_dir] 23, [codex_home] 21; receiver leaves led by
[tempdir] 106, [new] 53, [parse_tool_input_schema] 44, [parse] 35,
[to_value] 25.  Receiver argument counts: 0 in 143, 1 in 237, 2 in
35, 3 in 34, 4 or more in 33.  Test-file 340, production-file 142;
15 of 18 crates carry any: core/tools 133, codex-mcp 69, git-utils
65, tools 64, rmcp-client 53, shell-command 20,
exec-server-protocol 20, execpolicy 15, file-search 14,
file-watcher 13, core/unified_exec 6, code-mode-runtime 4,
code-mode-host 4, apply-patch 1, code-mode-protocol 1.  Contexts:
after [;] 266, block head after [{] 208, after [}] 8.  Terminator
[;] throughout; 30 end in a fallible [?;] tail, 271 single-line,
spans total 1,869 lines, longest 49.  This round bodies all 482
semantic 1:1 (source, line, end_line, pattern_kind, receiver_kind,
tail_kind, context, terminator, binding text verbatim with
whitespace outside string literals collapsed and comments dropped,
since collapsing would let a line comment swallow the following
code; shared core codex_body_let_message_extraction_semantics.ml
derives [pattern] / [binding_name] / [initializer_text],
[pattern_kind] / [receiver_kind] / [tail_kind] (agreeing with every
registry field), [receiver_text] / [receiver_leaf] /
[argument_count] / [message_text] / [try_tail_count] /
[is_message_extraction] / [expect_count] / [has_closure_argument]
and the kind predicates on the bodied text, with string literals
(raw strings included) masked before any bracket scan; host effects
via run's check callback):

- codex_core_body_let_message_extraction_semantics.ml: core 139
  (core/tools 133, core/unified_exec 6).

- codex_mcp_body_let_message_extraction_semantics.ml: codex-mcp 69.

- codex_rmcp_client_body_let_message_extraction_semantics.ml:
  rmcp-client 53.

- codex_tools_body_let_message_extraction_semantics.ml: remaining
  crates 221 (apply-patch 1, code-mode-host 4, code-mode-protocol
  1, code-mode-runtime 4, exec-server-protocol 20, execpolicy 15,
  file-search 14, file-watcher 13, git-utils 65, shell-command 20,
  tools 64).

Recount after this round: remaining plain/path-call
message-extraction [let x = f(..).expect(msg);] /
[Path::f(..).context(msg)?;] absent 0 of 482; body primary-lens
remaining 45,373 of 64,250 registered by lens (let 8,220, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 482 binding texts stay in their own
lens remainders.  Sampled extraction decisions (OAuth callback
[parsed = Url::parse(server_url).with_context(..)?] in
oauth_callback.rs and issuer [authorization_endpoint =
Url::parse(..).context("OAuth authorization endpoint must be a valid
URL")?] in issuer_binding.rs, both failing closed before the name
binds; merged permissions [effective_permissions =
merge_permission_profiles(..).expect("merged permissions")] in
handlers/mod.rs, panicking rather than binding a partial profile)
match the bodied texts; no production deviation found this round.
Negative probes added: a method-call receiver, a place receiver, an
[unwrap] tail, an [expect] that is not the tail, a let-else form and
a message mentioning [.expect] are rejected by
[is_message_extraction], [with_context] is not read as [context], a
[context] tail without [?] binds the annotated error itself, and
the production [checked_directory] yields its value only on success,
with a missing directory an error before the name is bound
(sandbox/approval standing probe).  ococ overlap: OCaml
[let x = f ()] binds a synchronously produced value and raises or
returns a result explicitly; there is no [.expect(msg)] / anyhow
[context] extraction convention; registered only, no replacement.
Selftest +10 checks added (1,884 total).

Completeness deepening round 64 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
receiver-expression await let bindings 757 round 63 closing the
plain-identifier await lens, 46,372 remaining); this round bodies the
next coherent family, the await-chain let bindings -- a [let]
statement whose initializer has a top-level [.await] that is not the
tail, so the awaited value is chained further before anything binds:
[let x = <expr>.await.expect(..);] (393), [.await.context(..)?] (41),
[.await.err()...] (27), [.await.ok()] (12), [.await.unwrap()] (11)
and the remaining first chain steps ([map_err] 5, [into_inner] 4,
[with_context] 3, fields 5, one each of several), each optionally
preceded by [?] propagations on the await itself ([.await?.<chain>]
30, [.await??.<chain>] 7), 517 occurrences.  Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, reproducing round 30's
[let] 21,822 exactly as a census check); if-let / while-let /
let-chain heads and let-else forms excluded from this family as in
earlier rounds, and an [.await] buried inside a closure, an [async]
block argument or a [match] scrutinee is not this family -- the
[.await] must sit at bracket depth zero in the initializer and be
followed by a chain step.  None of the 517 was already bodied in
rounds 40-63 (checked by source and line against every earlier
registry), so no occurrence is deducted twice.  Patterns: plain
identifier 461, [mut] identifier 35, tuple 21.  Bound names led by
[output] 40, [root] 39, [event] 20, [error] 17, [response] 16.
Test-file 423, production-file 94; 9 of 18 crates carry any:
core/tools 176, rmcp-client 104, code-mode-host 96, codex-mcp 61,
git-utils 34, file-watcher 19, code-mode-runtime 13,
core/unified_exec 11, code-mode 2, apply-patch 1.  Contexts: after
[;] 457, block head after [{] 41, after [}] 19.  Terminator [;]
throughout; 61 end in a fallible [?;] tail, 78 single-line, spans
total 3,157 lines, longest 52.  This round bodies all 517 semantic
1:1 (source, line, end_line, pattern_kind, chain_kind, context,
terminator, binding text verbatim with whitespace outside string
literals collapsed and comments dropped, since collapsing would let
a line comment swallow the following code; shared core
codex_body_let_await_chain_semantics.ml derives [pattern] /
[binding_name] / [initializer_text], [pattern_kind] and [chain_kind]
(agreeing with every registry field), [chain_text] /
[try_before_chain_count] / [is_await_chain] / [await_count] /
[expect_count] / [is_fallible_tail] / [has_closure_argument] and the
kind predicates on the bodied text, with string literals masked
before any bracket scan; host effects via run's check callback):

- codex_core_body_let_await_chain_semantics.ml: core 187
  (core/tools 176, core/unified_exec 11).

- codex_mcp_body_let_await_chain_semantics.ml: codex-mcp 61.

- codex_rmcp_client_body_let_await_chain_semantics.ml:
  rmcp-client 104.

- codex_tools_body_let_await_chain_semantics.ml: remaining
  crates 165 (apply-patch 1, code-mode 2, code-mode-host 96,
  code-mode-runtime 13, file-watcher 19, git-utils 34).

Recount after this round: remaining await-chain
[let x = <expr>.await.<chain>;] absent 0 of 517; body primary-lens
remaining 45,855 of 64,250 registered by lens (let 8,702, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 517 binding texts stay in their own
lens remainders, and the [.await] lens remainder is not reduced by
this round beyond the [let] lens, since these awaits were already
counted there as occurrences.  Sampled await decisions (core
[network_proxy = environment().info().await.map_err(..)?.capabilities
.network_proxy()] in network_approval.rs, failing closed before the
name binds; apply-patch [deleted_content =
read_file_text(.., sandbox).await.ok()] in lib.rs, folding the read
error to [None] and marking the delta inexact rather than swallowing
it; unified_exec [exit_code = exit_rx.await.ok()]) match the bodied
texts; no production deviation found this round.  Negative probes
added: an await tail, a synchronous [expect] chain, an [.await]
buried inside a closure argument, a [match]-scrutinee [.await], a
let-else form and a message mentioning [.await.expect] are rejected
by [is_await_chain], a [?] directly on the [.await] is counted
before the chain, and the production [checked_directory] yields its
value only on success, with a missing directory an error before the
name is bound (sandbox/approval standing probe).  ococ overlap: OCaml
[let x = f ()] binds a synchronously produced value with no [.await]
suspension point or post-await chain convention; registered only, no
replacement.  Selftest +10 checks added (1,874 total).

Completeness deepening round 63 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, plain-call await let bindings 633 round 62,
47,129 remaining); this round bodies the remaining plain-identifier
await let bindings, those whose awaited receiver is an expression
rather than a bare in-scope call -- a method call
[let x = <recv>.<method>(<args>).await;] (384), a [::]-path call
[let x = <Path>::<fn>(<args>).await;] (335), a bare place
[let x = <place>.await;] (37, 16 of them an [async] block) or the one
parenthesised-callee form [(reconnect.factory)().await], each with an
optional trailing [?] (335 fallible, 11 double [??]), 757 occurrences,
closing the plain-identifier await lens.  Masked census as in round 30
(string/comment/char-literal masked for detection, original text kept
for verbatim excerpts; 636 files, reproducing round 30's [let] 21,822
within one occurrence as a census check); if-let / while-let /
let-chain heads and let-else forms excluded from this family as in
earlier rounds.  Round 62's census found 1,542 plain-identifier await
bindings, 152 already bodied under earlier partitions and 633
plain-call bodied there, leaving exactly these 757 fresh (checked by
source and line against every earlier registry, so no occurrence is
deducted twice).  Bound names led by [server] 105, [result] 100,
[client] 39, [response] 34, [host] 29; receiver leaves led by [start]
176, [new] 32, [timeout] 20, [read] 17, [bind] 16, [list_all_tools] /
[list_tools] / [call_tool] 16 each.  Argument counts: 0 in 370, 1 in
120, 2 in 124, 3 in 48, 4 or more in 95 (longest 15); 63 pass a
closure or [async move] block argument.  Test-file 562,
production-file 195; 9 of 18 crates carry any: rmcp-client 383,
codex-mcp 119, core/tools 93, code-mode-host 54, ext/goal 46,
core/unified_exec 32, code-mode-runtime 14, code-mode 14, apply-patch
2.  Contexts: after [;] 498, block head after [{] 227, after [}] 32.
Terminator [;] throughout; 426 single-line, spans total 4,065 lines,
longest 108 (a code-mode-host [async] block place).  This round bodies
all 757 semantic 1:1 (source, line, end_line, pattern_kind,
await_kind, context, terminator, binding text verbatim with
whitespace outside string literals collapsed and comments dropped,
since collapsing would let a line comment swallow the following code;
shared core codex_body_let_await_receiver_semantics.ml (546) derives
[pattern] / [binding_name] / [initializer_text], [pattern_kind] and
[await_kind] (agreeing with every registry field), [receiver_text] /
[receiver_leaf] / [argument_count] / [is_await_receiver] /
[is_fallible] / [try_suffix_count] / [has_closure_argument] /
[is_async_block_place] and the kind predicates on the bodied text,
with string literals masked before any bracket scan; host effects via
run's check callback):

- codex_core_body_let_await_receiver_semantics.ml (777): core 125
  (core/tools 93, core/unified_exec 32).

- codex_mcp_body_let_await_receiver_semantics.ml (801): codex-mcp 119.

- codex_rmcp_client_body_let_await_receiver_semantics.ml (1125):
  rmcp-client src 200.

- codex_rmcp_tests_body_let_await_receiver_semantics.ml (1135):
  rmcp-client tests 183.

- codex_tools_body_let_await_receiver_semantics.ml (845): remaining
  crates 130 (apply-patch 2, code-mode 14, code-mode-host 54,
  code-mode-runtime 14, ext/goal 46).

Recount after this round: remaining plain-identifier await
[let x = <receiver>.await;] absent 0 of 757, closing that lens; body
primary-lens remaining 46,372 of 64,250 registered by lens (let 9,219,
macro 11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 757 binding texts stay in their own
lens remainders.  Sampled await decisions (core
[approval = tool_ctx.session.request_approval(..).await] in
orchestrator.rs, [store = services.tool_approvals.lock().await] in
sandboxing.rs, rmcp [mcp = MockServer::start().await], codex-mcp
[result = (reconnect.factory)().await] in rmcp_client.rs) match the
bodied texts; no production deviation found this round.  Negative
probes added: a plain-call await receiver, a tuple await pattern, a
[mut] await binding, a synchronous method call, an await buried inside
the initializer and a let-else await form are rejected by
[is_await_receiver], a parenthesised message inside the awaited call
does not move the receiver boundary, a trailing comma does not mint an
extra argument, and the production [checked_directory] yields its
value only on success, with a missing directory an error before the
name is bound (sandbox/approval standing probe).  ococ overlap: OCaml
[let x = f ()] binds a synchronously produced value with no [.await]
suspension point or receiver-minting convention; registered only, no
replacement.  Selftest +10 checks added (1,864 total).

Completeness deepening round 62 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, non-plain-pattern await let
bindings 504 round 61, 47,762 remaining); this round bodies the next
coherent family, the plain-identifier await let bindings whose awaited
receiver is a plain in-scope call -- [let x = <callee>(<args>).await;]
and its fallible twin [.await?;], 633 occurrences.  Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, reproducing round 30's
[let] 21,822 within one occurrence as a census check); if-let /
while-let / let-chain heads and let-else forms excluded from this
family as in earlier rounds.  The census finds 1,542 plain-identifier
await bindings, of which 152 were already bodied under earlier
partitions (discard [_]/[_x], self-receiver, conversion constructors)
and are not deducted twice, leaving 1,390 fresh: plain-call receiver
633 (this round), method-call 384, path-call 335, place 37 and one
parenthesised-callee form, which stay in the [let] remainder as later
families.  A plain-call await let occurrence is a [let] statement
binding one plain identifier (not [_]/[_x], not [mut], no type
ascription) whose whole initializer, after stripping trailing [?]s,
ends in [.await] over a call whose callee is a bare in-scope
identifier: 633 in all, none of them already bodied in rounds 40-61
(checked by source and line against every earlier registry), so this
round bodies all 633 and no occurrence is deducted twice.  Fallible
299 (one double [??], the [timeout(..).await??] in rmcp
user-verification cancellation tests), infallible 334.  Bound names
led by [client] 93, [response] 49, [plan] 43, [actual] 36, [runtime]
36, [result] 31; callees led by [execute] 79, [create_client] 69,
[probe] 43, [probe_with] 39, [test_runtime] 27, [server] 17.
Argument counts: 0 in 43, 1 in 202, 2 in 202, 3 in 131, 4 or more in
55 (longest 9); 117 pass a closure or [async move] block argument (the
[collect_paginated] fetch closures).  Test-file 554, production-file
79; 10 of 18 crates carry any: rmcp-client 215, core/tools 131,
codex-mcp 81, code-mode-host 54, code-mode-runtime 40, git-utils 35,
ext/goal 32, core/unified_exec 28, apply-patch 10, file-watcher 6,
code-mode 1.  Contexts: after [;] 460, block head after [{] 158, after
[}] 15.  Terminator [;] throughout; 335 single-line, spans total 3,376
lines, longest 58 (the codex-mcp [collect_paginated_with_limit]
tools/list fetch).  This round bodies all 633 semantic 1:1 (source,
line, end_line, pattern_kind, await_kind, context, terminator, binding
text verbatim with whitespace outside string literals collapsed and
comments dropped, since collapsing would let a line comment swallow
the following code; shared core
codex_body_let_await_plain_call_semantics.ml (522) derives [pattern] /
[binding_name] / [initializer_text], [pattern_kind] and [await_kind]
(agreeing with every registry field), [receiver_text] /
[receiver_leaf] / [argument_count] / [is_await_plain_call] /
[is_fallible] / [try_suffix_count] / [has_closure_argument] and the
kind predicates on the bodied text, with string literals masked before
any bracket scan; host effects via run's check callback):

- codex_core_body_let_await_plain_call_semantics.ml (1211): core 159
  (core/tools 131, core/unified_exec 28).

- codex_mcp_body_let_await_plain_call_semantics.ml (501): codex-mcp 81.

- codex_rmcp_client_body_let_await_plain_call_semantics.ml (1170):
  rmcp-client 215.

- codex_tools_body_let_await_plain_call_semantics.ml (1029): remaining
  crates 178 (apply-patch 10, code-mode 1, code-mode-host 54,
  code-mode-runtime 40, ext/goal 32, file-watcher 6, git-utils 35).

Recount after this round: remaining plain-identifier plain-call await
[let x = <callee>(<args>).await;] absent 0 of 633; body primary-lens
remaining 47,129 of 64,250 registered by lens (let 9,976, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async block
302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 633 binding texts stay in their own
lens remainders, and the 757 fresh plain-identifier await bindings
with method/path/place/parenthesised receivers stay in the [let]
remainder as their own later families.  Sampled await decisions
(rmcp [client = create_client(&server, ..).await?] in
mcp_2026_discovery.rs, apply-patch [start =
checked_directory(..).await?] in invocation.rs, git-utils [remotes =
get_git_remotes(cwd).await?] in info.rs, code-mode-host [listener =
bind_tcp_listener(..).await?] in grpc_transport.rs) match the bodied
texts; no production deviation found this round.  Negative probes
added: a tuple await pattern, a [mut] await binding, method/path/place
receivers, a synchronous plain call, an await buried inside the
initializer and a let-else await form are rejected by
[is_await_plain_call], a parenthesised message inside the awaited call
does not move the receiver boundary, a trailing comma does not mint an
extra argument, and the production [checked_directory] yields its
value only on success, with a missing directory an error before the
name is bound.  ococ overlap: OCaml [let x = f ()] binds a
synchronously produced value with no [.await] suspension point or
harness-minting convention; registered only, no replacement.  Selftest
+10 checks added (1,854 total).

Completeness deepening round 61 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain place-
expression let bindings 495 round 53, panic-variant extraction let
bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, zero-argument
associated-constructor let bindings 603 round 57, argument-carrying
associated-constructor let bindings 562 round 58, single-binding zero-
argument associated-factory let bindings 517 round 59, remaining zero-
argument call let bindings 525 round 60, 48,266 remaining); this round
bodies the next coherent family, the non-plain-pattern await let
bindings -- the pattern partition of the [.await]-tail [let] bindings
where the pattern does work beyond naming the awaited value: a tuple
destructure [let (a, b) = <expr>.await;] (382), a mutable binding
[let mut x = <expr>.await;] (110) or a struct destructure
[let S { f, .. } = <expr>.await;] (12), each with an optional trailing
[?] (164 fallible), 504 occurrences. The plain-identifier await
bindings (1,351 by the same census) are their own later family.
Masked census as in round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts; 636 files,
reproducing round 30's [let] 21,822 within one occurrence as a census
check); if-let / while-let / let-chain heads and let-else forms
excluded from this family as in earlier rounds. A non-plain-pattern
await let occurrence is a [let] statement whose whole initializer,
after stripping a trailing [?], ends in [.await], the pattern a tuple,
a [mut] identifier or a struct pattern: 504 in all, none of them
already bodied in rounds 40-60 under their pattern or initializer
partitions (checked by source and line against every earlier let
registry), so this round bodies all 504 and no occurrence is deducted
twice. Patterns: tuple 382 (arity 2 in 318, 3 in 64; 156 carry a [mut]
element, 157 a discard or discard-prefixed element), [mut] identifier
110, struct 12 (the [AppliedPatch] / [ApplyPatchFileUpdate] patch
results, the [StreamingOutputHarness] and [PreparedProcessHandles]
exec rigs and the rmcp [EmaIdpIdentity] / [EmaResource] identities;
4 carry a [..] rest field). Tuple elements led by [turn] 183,
[session] 160, [_] 49, [server] 29, [_server] 28; [mut] names led by
[fixture] 12, [client] 10, [child] 8. Test-file 421, production-file
83; 7 of 18 crates carry any: core/tools 222, rmcp-client 120,
code-mode-host 55, codex-mcp 55, core/unified_exec 46, apply-patch 5,
code-mode 1. Contexts: block head after [{] 279, after [;] 207, after
[}] 18. Terminator [;] throughout; 368 single-line, spans total 1,079
lines, longest 23 (the codex-mcp EMA token exchange). Awaited
receivers: plain call 368, method call 78, path call 54, place 4
([waiting.await], [startup.await?], [list.await?] and the field future
[request.idp_identity.await?]); receiver leaves led by
[make_session_and_context] 158, [test_context] 28, [lock] 26,
[open_session] 21, [spawn_streamable_http_server] 19. The 164 fallible
sites split tuple 102, [mut] 50 and all 12 struct destructures. This
round bodies all 504 semantic 1:1 (source, line, end_line,
pattern_kind, await_kind, context, terminator, binding text verbatim
with whitespace outside string literals collapsed and comments
dropped, since collapsing would let a line comment swallow the
following code; shared core
codex_body_let_await_pattern_semantics.ml (572) derives [pattern] /
[binding_name] / [tuple_elements] / [tuple_arity] / [struct_name] /
[struct_fields] / [initializer_text], [pattern_kind] and [await_kind]
(agreeing with every registry field), [receiver_text] /
[receiver_leaf] / [is_await_pattern] / [is_fallible] /
[try_suffix_count] / [has_mutable_element] / [has_discard_element] /
[is_lock_guard] and the kind predicates on the bodied text, with
string literals masked before any bracket scan; host effects via
run's check callback):

- codex_core_body_let_await_pattern_semantics.ml (1326): core 268
  (test-file 231; core/tools 222, core/unified_exec 46).

- codex_mcp_body_let_await_pattern_semantics.ml (325): codex-mcp 55.

- codex_rmcp_client_body_let_await_pattern_semantics.ml (613):
  rmcp-client 120.

- codex_tools_body_let_await_pattern_semantics.ml (314): remaining
  crates 61 (apply-patch 5, code-mode 1, code-mode-host 55).

Recount after this round: remaining non-plain-pattern await
[let (a, b) / mut x / S { .. } = <expr>.await;] absent 0 of 504; body
primary-lens remaining 47,762 of 64,250 registered by lens (let
10,609, macro 11,181, if 4,867, match 1,502, for-loop 1,233, while
117, loop 101, return 0, break 0, continue 0, [?] 5,795, [.await]
6,995, async block 302, closure approx 5,012, unsafe block 48), plus
the secondary expression lenses and the unpartitioned expression-
statement layer from round 30. Note the macro remainder still
contains the assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence; likewise the
inner [let]/[match]/[.await]/[?] and other occurrences inside these
504 binding texts stay in their own lens remainders, and the 1,351
plain-identifier await bindings stay in the [let] remainder as their
own later family. Sampled await decisions (core
[(session, turn) = make_session_and_context().await] in
delegate_tests.rs, apply-patch [(cwd, physical_cwd) =
checked_patch_cwd(..).await?] in invocation.rs and the [AppliedPatch]
struct destructure in file_update.rs, code-mode [mut cached =
client.lock().await] in transport.rs, codex-mcp [(tools, meta) =
list.await?] in rmcp_client.rs) match the bodied texts; no production
deviation found this round. Negative probes added: a plain-identifier
await binding, a synchronous tuple destructure, an await buried
inside the initializer, a [mut] binding with no await and a let-else
await form are rejected by [is_await_pattern], a parenthesised
message inside the awaited call does not move the receiver boundary,
and the production [checked_directory] returns the (given, resolved)
pair the [(cwd, physical_cwd)] binding splits, with a missing
directory an error before either half is bound. ococ overlap: OCaml
destructures or mutates a synchronously produced value with no
[.await] suspension point or session/turn harness convention;
registered only, no replacement. Selftest +10 checks added (1,844
total).

Completeness deepening round 60 (2026-12-26, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round 47,
remaining let-else destructure bindings 336 round 48 closing the let-
else lens, literal-construction macro let bindings 586 round 49, self-
receiver let bindings 465 round 50, clone-tail let bindings 631 round
51, literal-value let bindings 476 round 52, plain place-expression let
bindings 495 round 53, panic-variant extraction let bindings 517 round
54, error-supplying combinator let bindings 501 round 55, value-
combinator let bindings 486 round 56, zero-argument associated-
constructor let bindings 603 round 57, argument-carrying associated-
constructor let bindings 562 round 58, single-binding zero-argument
associated-factory let bindings 517 round 59, 48,791 remaining); this
round bodies the next coherent family, the remaining zero-argument
call let bindings -- the rest of the zero-input call partition of the
[let] primary lens, where the bound value is obtained from a call
taking no inputs at all but the callee is a plain in-scope function or
the pattern destructures a tuple: single-binding plain calls
[let <pat> = <fn>();] (236) and their fallible form
[let <pat> = <fn>()?;] (109), tuple-destructure associated calls
[let (<a>, <b>) = <Path>::<fn>();] (155, the channel-pair family round
59 deferred) and tuple-destructure plain calls
[let (<a>, <b>) = <fn>();] (25), 525 occurrences, closing the
zero-argument call partition the single-binding [<Path>::<factory>();]
form of rounds 57/59 opened. Masked census as in round 30
(string/comment/char-literal masked for detection, argument emptiness
checked on the original text since a masked string argument would also
read as empty, original text kept for verbatim excerpts; 636 files,
reproducing round 30's [let] 21,822 exactly as a census check); if-let
/ while-let / let-chain heads excluded from this family as in earlier
rounds. A remaining zero-argument call let occurrence is a [let]
statement whose whole initializer, after stripping a trailing [?] try
operator, is exactly [<callee>()] with no arguments, the pattern either
a plain or [mut] identifier with a plain (unqualified) callee, or a
tuple pattern with a plain or [::]-path callee: 525 in all, none of
them already bodied in rounds 40-59 under their pattern or initializer
partitions, so this round bodies all 525 and no occurrence is deducted
twice. Patterns: plain identifier 300, [mut] identifier 45, tuple 180
(arity 2 in 159, 3 in 12, 4 in 9; 50 tuple patterns carry a [mut]
element, 17 a discard-prefixed element); no struct, slice, discard,
type-ascribed or let-else form remains in the family. Binding names led
by [manager] 55, [tokens] 41, [thread_id] 27, [dir] 23,
[runtime_context] 22; tuple elements led by [tx] 23, [response_tx] 16,
[rx] 15, [response_rx] 15. Test-file 415, production-file 110; 15 of 18
crates carry any: rmcp-client 154, codex-mcp 102, core/tools 86,
code-mode-runtime 58, ext/goal 28, apply-patch 20, git-utils 18,
code-mode-host 17, shell-command 16, file-watcher 7, core/unified_exec
6, file-search 5, tools 4, code-mode 3, code-mode-protocol 1
(exec-server-protocol, execpolicy and file-system none). Contexts:
after [;] 297, block head after [{] 206, after [}] 19, after an
attribute 3. Terminator [;] throughout; all 525 single-line. Callee
leaves: 62 distinct, led by [channel] 84, [tempdir] 57,
[sample_tokens] 57, [thread_manager] 55, [unbounded_channel] 43,
[test_thread_id] 27, [plugin_root] 21,
[reusable_server_runtime_context] 19; 370 callees are plain, 129 carry
one [::] qualifier and 26 carry three. Call kinds: fixture 234,
channel-pair 149, temporary 70, identity 30, environment 19,
constructor-pair 15, guard 7, entry 1. The 109 fallible sites are all
single-binding plain calls, led by [tempdir()?] 57 and
[test_thread_id()?] 27; no tuple destructure in the family is
fallible. This round bodies all 525 semantic 1:1 (source, line,
end_line, pattern_kind, call_kind, context, terminator, binding text
verbatim with whitespace outside string literals collapsed and comments
dropped, since collapsing would let a line comment swallow the
following code; shared core codex_body_let_zero_arg_call_semantics.ml
(523) derives [pattern] / [binding_name] / [tuple_elements] /
[tuple_arity], [initializer_text], [pattern_kind] and [call_kind]
(agreeing with every registry field), [callee_path] / [callee_leaf] /
[path_segments] / [is_plain_callee] / [is_path_callee] /
[is_zero_arg_call] / [is_fallible] / [try_suffix_count] /
[has_mutable_element] / [has_discard_element] and the kind predicates
on the bodied text; host effects via run's check callback):

- codex_core_body_let_zero_arg_call_semantics.ml (396): core 92
  (test-file 74; core/tools 86, core/unified_exec 6).

- codex_mcp_body_let_zero_arg_call_semantics.ml (436): codex-mcp 102.

- codex_rmcp_client_body_let_zero_arg_call_semantics.ml (644):
  rmcp-client 154.

- codex_tools_body_let_zero_arg_call_semantics.ml (739): remaining
  crates 177 (apply-patch 20, code-mode 3, code-mode-host 17,
  code-mode-protocol 1, code-mode-runtime 58, ext/goal 28, file-search
  5, file-watcher 7, git-utils 18, shell-command 16, tools 4).

Recount after this round: remaining zero-argument call
[let <pat> = <fn>();] / [<fn>()?;] and tuple-destructure
[let (<a>, <b>) = <callee>();] absent 0 of 525, closing the
zero-argument call partition; body primary-lens remaining 48,266 of
64,250 registered by lens (let 11,113, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return 0, break 0,
continue 0, [?] 5,795, [.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from round 30. Note the macro
remainder still contains the assert-family occurrences already bodied
as test assertion steps in earlier rounds, not subtracted, since this
census registers occurrences, not renamed-body equivalence; likewise
the inner [let]/[match]/[.await]/[?] and other occurrences inside
these 525 binding texts stay in their own lens remainders. Sampled
call decisions (code-mode-host [(response, receiver) =
oneshot::channel()] then delegate reply in delegate.rs, apply-patch
[tmp = tempdir()?] in cli.rs, core [manager = thread_manager()] in
multi_agents_tests.rs, code-mode-runtime [_time_guard =
hold_virtual_time()] in service_tests.rs) match the bodied texts; no
production deviation found this round. Negative probes added: a
single-binding path factory, argument-carrying plain and tuple calls
and a method chained or awaited after the call are rejected by
[is_zero_arg_call], and the production [generate_chunk_id] identity
call mints a fresh 6-digit lowercase hex id on every call. ococ
overlap: OCaml [let x = f ()] and [let (a, b) = f ()] bind the same
zero-input results with no channel-pair or test-fixture convention;
registered only, no replacement. Selftest +11 checks added (1,834
total).

Completeness deepening round 59 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round 47,
remaining let-else destructure bindings 336 round 48 closing the let-
else lens, literal-construction macro let bindings 586 round 49, self-
receiver let bindings 465 round 50, clone-tail let bindings 631 round
51, literal-value let bindings 476 round 52, plain place-expression let
bindings 495 round 53, panic-variant extraction let bindings 517 round
54, error-supplying combinator let bindings 501 round 55, value-
combinator let bindings 486 round 56, zero-argument associated-
constructor let bindings 603 round 57, argument-carrying associated-
constructor let bindings 562 round 58, 49,308 remaining); this round
bodies the next coherent family, the remaining single-binding zero-
argument associated-factory let bindings -- the initializer partition
of the [let] primary lens where the bound value is obtained from a
type or module with no inputs at all, through a named factory other
than [new]: [let <pat> = <Path>::<factory>();] (467) and its fallible
form [let <pat> = <Path>::<factory>()?;] (50), 517 occurrences, the
pattern a plain or [mut] identifier. The tuple-destructure zero-
argument factories (140, the [channel] / [unbounded_channel] /
[unbounded] / [pending] pair constructors) are their own later family.
Masked census as in round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts; 636 files,
reproducing round 30's [let] 21,822 exactly as a census check); if-let
/ while-let / let-chain heads excluded from this family as in earlier
rounds. A single-binding zero-argument-factory let occurrence is a
[let] statement with an identifier pattern whose whole initializer,
after stripping a trailing [?] try operator, is exactly
[<Path>::<factory>()] with [<factory>] other than [new]: 517 in all,
none of them already bodied in rounds 40-58 under their pattern or
initializer partitions, so this round bodies all 517 and no occurrence
is deducted twice. Patterns: plain identifier 302, [mut] identifier
215; no tuple, struct, slice, discard, type-ascribed or let-else form
remains in the family. Binding names led by [parser] 30, [catalog] 27,
[state] 24, [builder] 21, [keyring] 21. Test-file 341, production-file
176; 17 of 18 crates carry any: core/tools 126, rmcp-client 125,
codex-mcp 122, apply-patch 37, core/unified_exec 27, code-mode-host 22,
code-mode 16, code-mode-runtime 10, ext/goal 7, exec-server-protocol 5,
execpolicy 5, git-utils 5, shell-command 4, file-watcher 3, code-mode-
protocol 1, file-search 1, tools 1 (file-system none). Contexts: after
[;] 279, block head after [{] 207, after [}] 27, after an attribute 4.
Terminator [;] throughout; all 517 single-line. Factory names: 36
distinct, led by [default] 273, [now] 75, [builder] 50, [tempdir] 43,
[new_v4] 11, [current] 8, [create_dummy_chatgpt_auth_for_testing] 6,
[empty] 5, [read_only] 4; type segments 96 distinct, led by [Instant]
75, [ResolvedMcpCatalog] 51, [tempfile] 44, [MockKeyringStore] 40,
[StreamingPatchParser] 30, [NetworkApprovalService] 23; 455 paths are
a bare type name, 33 carry one [::] qualifier, 27 carry two and 2 carry
three. Factory kinds: default 273, clock 77, builder 50, temporary 44,
preset 22, environment 17, identity 13, current-context 9, test-
fixture 8, empty-handle 4. The 50 fallible sites are
[tempfile::tempdir()?] 43 and [tempfile::tempfile()?] 1 (the temporary
kind entire) plus the environment reads [super::fallback_file_path()?]
3, [std::env::current_dir()?] 2 and [std::env::current_exe()?] 1. This
round bodies all 517 semantic 1:1 (source, line, end_line,
pattern_kind, factory_kind, context, terminator, binding text verbatim
with whitespace outside string literals collapsed and comments dropped,
since collapsing would let a line comment swallow the following code;
shared core codex_body_let_zero_arg_factory_semantics.ml (495) derives
[pattern] / [binding_name], [initializer_text], [pattern_kind] and
[factory_kind] (agreeing with every registry field), [factory_path] /
[factory_name] / [type_name] / [path_segments] /
[is_zero_arg_factory] / [is_fallible] / [try_suffix_count] /
[is_mutable_accumulator] and the kind predicates on the bodied text;
host effects via run's check callback):

- codex_core_body_let_zero_arg_factory_semantics.ml (641): core 153
  (test-file 101; core/tools 126, core/unified_exec 27).

- codex_mcp_body_let_zero_arg_factory_semantics.ml (516): codex-mcp 122.

- codex_rmcp_client_body_let_zero_arg_factory_semantics.ml (529):
  rmcp-client 125.

- codex_tools_body_let_zero_arg_factory_semantics.ml (500): remaining
  crates 117 (apply-patch 37, code-mode-host 22, code-mode 16, code-
  mode-runtime 10, ext/goal 7, exec-server-protocol 5, execpolicy 5,
  git-utils 5, shell-command 4, file-watcher 3, code-mode-protocol 1,
  file-search 1, tools 1).

Recount after this round: remaining single-binding zero-argument
associated-factory [let <pat> = <Path>::<factory>();] /
[<Path>::<factory>()?;] absent 0 of 517; body primary-lens remaining
48,791 of 64,250 registered by lens (let 11,638, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995, async block 302,
closure approx 5,012, unsafe block 48), plus the secondary expression
lenses and the unpartitioned expression-statement layer from round 30.
Note the macro remainder still contains the assert-family occurrences
already bodied as test assertion steps in earlier rounds, not
subtracted, since this census registers occurrences, not renamed-body
equivalence; likewise the inner [let]/[match]/[.await]/[?] and other
occurrences inside these 517 binding texts stay in their own lens
remainders, and the tuple-destructure zero-argument factories (140)
stay in the [let] remainder as their own later family. Sampled factory
decisions (apply-patch [mut parser = StreamingPatchParser::default()]
then push_delta/finish in parser.rs, codex-mcp [mut executor =
ResolvedMcpCatalog::builder()] then register/build in catalog_tests.rs,
apply-patch [temp = tempfile::tempdir()?] in no_follow.rs, codex-mcp
[profile = PermissionProfile::read_only()] in network_policy_tests.rs)
match the bodied texts and the corresponding production surfaces (the
catalog builder starts empty in codex_mcp_agent_body, the read-only /
workspace preset ids resolve in
codex_approval_network_process_utils_body); no production deviation
found this round. Negative probes added: a [::new()] construction, an
argument-carrying factory, a tuple-pattern channel pair, a plain
function call and a method chained or awaited after the factory are
rejected by [is_zero_arg_factory], and the production catalog builder
starts with no actions or disabled servers while a built-in preset id
with an [extends] override does not resolve to the built-in profile.
ococ overlap: OCaml [create]/[make] functions and module-level values
build the same starting values but there is no [Default] trait or
associated-factory convention; registered only, no replacement.
Selftest +11 checks added (1,823 total).

Completeness deepening round 58 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round 47,
remaining let-else destructure bindings 336 round 48 closing the let-
else lens, literal-construction macro let bindings 586 round 49, self-
receiver let bindings 465 round 50, clone-tail let bindings 631 round
51, literal-value let bindings 476 round 52, plain place-expression let
bindings 495 round 53, panic-variant extraction let bindings 517 round
54, error-supplying combinator let bindings 501 round 55, value-
combinator let bindings 486 round 56, zero-argument associated-
constructor let bindings 603 round 57, 49,870 remaining); this round
bodies the next coherent family, the remaining argument-carrying
associated-constructor let bindings -- the initializer partition of the
[let] primary lens where the bound value is built by a [Type::new(..)]
call taking at least one argument: [let <pat> = <Path>::new(<args>);]
(548) and its fallible form [let <pat> = <Path>::new(<args>)?;] (14),
562 occurrences. The [::default()] constructions are their own later
family. Masked census as in round 30 (string/comment/char-literal masked
for detection, original text kept for verbatim excerpts and to verify
the argument list is really non-empty, since a lone masked string
argument would also read as empty; 636 files); if-let / while-let / let-
chain heads excluded from this family as in earlier rounds. An argument-
carrying-new let occurrence is a [let] statement whose whole
initializer, after stripping a trailing [?] try operator, is exactly
[<Path>::new(<args>)] with a non-empty argument list in the original
text: 1,129 in all, of which 567 were already bodied in rounds 40-57
under their pattern or initializer partitions; this round bodies the
remaining 562 and no occurrence is deducted twice. Patterns: plain
identifier 394, [mut] identifier 155, tuple destructure 13; no struct,
slice, discard, type-ascribed or let-else form remains in the family.
Binding names led by [provider] 33, [cell] 30, [client] 21, [context]
19, [runtime_context] 18. Test-file 414, production-file 148; 16 of 18
crates carry any: rmcp-client 158, core/tools 139, codex-mcp 84, code-
mode-host 42, code-mode-runtime 39, code-mode 19, core/unified_exec 18,
ext/goal 13, file-watcher 13, file-search 10, git-utils 9, shell-command
5, tools 5, code-mode-protocol 3, execpolicy 3, apply-patch 2 (file-
system and exec-server-protocol none). Contexts: after [;] 397, block
head after [{] 142, after [}] 23. Terminator [;] throughout; 355 single-
line, the widest span 112 lines (a [Tool::new] in file_params_tests.rs).
Constructor paths: 143 distinct type names, led by [CellId] 63,
[GrpcCodeModeSessionProvider] 29, [McpRuntimeContext] 21, [Tool] 18,
[Command] 17, [ExecutedToolCall] 16, [ElicitationRequestManager] 14,
[ExecutedToolCalls] 13, [ExtensionData] 12, [SseEventSizeLimit] 12; 487
are a bare type name, 50 carry one [::] qualifier, 22 carry two and 3
carry three. Argument counts: 1 argument 267, 2 arguments 147, 3
arguments 72, 4 arguments 47, 5 arguments 6, 6 arguments 17, and 7 / 11
/ 14 / 15 / 25 arguments once or twice each (the wide tail is the MCP
connection-identity and managed-client constructors threading server,
store, keyring and runtime state). Constructor kinds: service 205,
protocol-value 107, identity 69, context 53, credential 49,
synchronization 47, process 24, path 8. The 14 fallible sites are led by
[ConfigLayerStack::new(..)?] 3 and [Hooks::new(..)?] 2, with
[WaitRegistration], [v8::PromiseResolver], [v8::String],
[regex_lite::Regex], [ExecServerRuntimeOptions], [ToolCatalogIdentity],
[ToolCatalogTransportIdentity], [ConfigState] and [HttpHeadersProvider]
once each. This round bodies all 562 semantic 1:1 (source, line,
end_line, pattern_kind, ctor_kind, context, terminator, binding text
verbatim with whitespace outside string literals collapsed and comments
dropped, since collapsing would let a line comment swallow the following
code; shared core codex_body_let_arg_new_semantics.ml (602) derives
[pattern] / [binding_name], [initializer_text], [pattern_kind] and
[ctor_kind] (agreeing with every registry field), [ctor_path] /
[ctor_name] / [path_segments] / [arg_text] / [argc] / [is_arg_new] /
[is_fallible] / [try_suffix_count] / [is_mutable_builder] and the kind
predicates on the bodied text, with [argc] counting top-level commas
only and skipping string, char and raw-string literals; host effects via
run's check callback):

- codex_core_body_let_arg_new_semantics.ml (655): core 157 (test-file
  111; core/tools 139, core/unified_exec 18).

- codex_mcp_body_let_arg_new_semantics.ml (362): codex-mcp 84.

- codex_rmcp_client_body_let_arg_new_semantics.ml (658): rmcp-client
  158.

- codex_tools_body_let_arg_new_semantics.ml (681): remaining crates 163
  (code-mode-host 42, code-mode-runtime 39, code-mode 19, ext/goal 13,
  file-watcher 13, file-search 10, git-utils 9, shell-command 5, tools
  5, code-mode-protocol 3, execpolicy 3, apply-patch 2).

Recount after this round: remaining argument-carrying-new [let <pat> =
<Path>::new(<args>);] / [<Path>::new(<args>)?;] absent 0 of 562; body
primary-lens remaining 49,308 of 64,250 registered by lens (let 12,155,
macro 11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30. Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 562 binding texts stay in their own lens
remainders. Sampled argument-carrying-new decisions (apply-patch [mut
cmd = Command::new(..)] with PATH search for a separator-free program in
codex_exec.ml, code-mode [cell_id = CellId::new(outcome.cell_id)], rmcp-
client [limit = SseEventSizeLimit::new(Some(8))], git-utils [scans =
AtomicUsize::new(0)]) match the bodied texts and the corresponding
production surfaces; no production deviation found this round. Negative
probes added: a zero-argument [::new()], a [::default()] construction, a
nested [::new(..)] inside another call and a method chained after the
construction are rejected by [is_arg_new], commas inside
string/char/raw-string literals or nested calls never inflate [argc] and
a trailing comma adds no argument, and the fallible-validation
production check rejects a configured cwd escaping the plugin root while
accepting one inside it. ococ overlap: OCaml record literals and
[create]/[make] functions with labelled arguments build the same values
but there is no [::new(..)] convention or move-into-constructor
ownership transfer; registered only, no replacement. Selftest +11 checks
added (1,812 total).

Completeness deepening round 57 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619 round
38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain
place-expression let bindings 495 round 53, panic-variant extraction
let bindings 517 round 54, error-supplying combinator let bindings 501
round 55, value-combinator let bindings 486 round 56, 50,473
remaining); this round bodies the next coherent family, the remaining
zero-argument associated-constructor let bindings -- the initializer
partition of the [let] primary lens where the bound value is built by
a [Type::new()] call taking no arguments: [let <pat> = <Path>::new();]
(578) and its fallible form [let <pat> = <Path>::new()?;] (25), 603
occurrences. The argument-carrying [::new(..)] constructions and the
[::default()] constructions are their own later families. Masked
census as in round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts and to verify the
argument list is really empty, since a masked string argument would
also read as empty; 636 files); if-let / while-let / let-chain heads
excluded from this family as in earlier rounds (none carries a
zero-argument [::new()] initializer). A zero-argument-new let
occurrence is a [let] statement whose whole initializer, after
stripping a trailing [?] try operator, is exactly [<Path>::new()]
with an empty argument list in the original text: 662 in all, of
which 59 were already bodied in rounds 40-56 under their pattern or
initializer partitions; this round bodies the remaining 603 and no
occurrence is deducted twice. Patterns: plain identifier 222, [mut]
identifier 366, tuple destructure 15; no struct, slice, discard,
type-ascribed or let-else form remains in the family. Binding names
led by [service] 52 (the in-process code-mode sessions), [parser] 30,
[host] 23, [env] 20. Test-file 313, production-file 290; all 18
crates carry any: rmcp-client 111, core/tools 110, code-mode-runtime
85, codex-mcp 68, code-mode-host 48, shell-command 44, apply-patch
40, execpolicy 31, git-utils 18, tools 15, code-mode-protocol 13,
core/unified_exec 6, ext/goal 3, code-mode 3, exec-server-protocol 3,
file-watcher 3, file-search 1, file-system 1. Contexts: after [;]
328, block head after [{] 235, after [}] 40. Terminator [;]
throughout and every occurrence is single-line. Constructor paths:
68 distinct, led by [Vec] 158, [InProcessCodeModeSession] 57,
[CancellationToken] 51, [HashMap] 50, [PolicyParser] 27, [String] 24,
[GrpcCodeModeHost] 23, [BTreeMap] 19, [TempCodexHome] 18, [TempDir]
17, [HashSet] 13, [HeaderMap] 10; 577 are a bare type name, 11 carry
one [::] qualifier and 15 carry two. Constructor kinds: collection
289, service 123, synchronization 62, temporary 39, parser 30,
delegate 26, buffer 25, hasher 9. The 25 fallible sites are
[TempDir::new()?] 17, [TestExecutableEnv::new()?] 4,
[PipeSecurity::new()?] 2, [IsolateExecutionWatchdog::new()?] and
[tokio::runtime::Runtime::new()?]. This round bodies all 603 semantic
1:1 (source, line, end_line, pattern_kind, ctor_kind, context,
terminator, binding text verbatim with whitespace outside string
literals collapsed and comments dropped, since collapsing would let
a line comment swallow the following code; shared core
codex_body_let_zero_arg_new_semantics.ml (454) derives [pattern] /
[binding_name], [initializer_text], [pattern_kind] and [ctor_kind]
(agreeing with every registry field), [ctor_path] / [ctor_name] /
[path_segments] / [is_zero_arg_new] / [is_fallible] /
[try_suffix_count] / [is_mutable_accumulator] and the kind predicates
on the bodied text; host effects via run's check callback):
- codex_core_body_let_zero_arg_new_semantics.ml (492): core 116
  (test-file 58; core/tools 110, core/unified_exec 6).
- codex_mcp_body_let_zero_arg_new_semantics.ml (300): codex-mcp 68.
- codex_rmcp_client_body_let_zero_arg_new_semantics.ml (472):
  rmcp-client 111.
- codex_tools_body_let_zero_arg_new_semantics.ml (1,264): remaining
  crates 308 (code-mode-runtime 85, code-mode-host 48, shell-command
  44, apply-patch 40, execpolicy 31, git-utils 18, tools 15,
  code-mode-protocol 13, ext/goal 3, code-mode 3,
  exec-server-protocol 3, file-watcher 3, file-search 1, file-system
  1).
Recount after this round: remaining zero-argument-new [let <pat> =
<Path>::new();] / [<Path>::new()?;] absent 0 of 603; body
primary-lens remaining 49,870 of 64,250 registered by lens (let
12,717, macro 11,181, if 4,867, match 1,502, for-loop 1,233, while
117, loop 101, return 0, break 0, continue 0, [?] 5,795, [.await]
6,995, async block 302, closure approx 5,012, unsafe block 48), plus
the secondary expression lenses and the unpartitioned
expression-statement layer from round 30. Note the macro remainder
still contains the assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence; likewise the
inner [let]/[match]/[.await]/[?] and other occurrences inside these
603 binding texts stay in their own lens remainders. Sampled
zero-argument-new decisions (apply-patch [mut stdout = Vec::new()],
execpolicy [mut parser = PolicyParser::new()], rmcp-client
[temp_dir = TempDir::new()?], core approvals [review_cancel =
CancellationToken::new()], code-mode-runtime tuple delegate pair)
match the bodied texts and the corresponding production surfaces; no
production deviation found this round. Negative probes added: an
argument-carrying [::new(..)] (including a string argument, which
the masked census alone would read as empty) and a [::default()]
construction are rejected by [is_zero_arg_new], and a fresh
[PolicyParser::new()] accumulates no rules, so an empty policy file
matches nothing while a malformed one is rejected. ococ overlap:
OCaml [[]] / [Buffer.create] / [Hashtbl.create] build the same empty
values but there is no [::new()] convention or element-type
inference from later pushes; registered only, no replacement.
Selftest +10 checks added (1,801 total).

Completeness deepening round 56 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain
place-expression let bindings 495 round 53, panic-variant extraction
let bindings 517 round 54, error-supplying combinator let bindings 501
round 55, 50,959 remaining); this round bodies the next coherent
family, the remaining value-combinator let bindings -- the
initializer-tail partition of the [let] primary lens where the bound
value is produced by a tail combinator that transforms the success
value or supplies the absent-variant value: [let <pat> =
<expr>.map(f);] (139), [.and_then(f);] (87), [.unwrap_or_else(f);]
(123), [.unwrap_or(v);] (86) and [.unwrap_or_default();] (51), 486
occurrences. The [.filter] / [.ok] / [.then] tails are their own
later families. Masked census as in round 30 (string/comment/char-
literal masked for detection, original text kept for verbatim
excerpts; 636 files); if-let / while-let / let-chain heads excluded
from this family as in earlier rounds. A value-combinator let
occurrence is a [let] statement whose whole initializer, after
stripping trailing [?] try operators, ends in a [.map(...)] /
[.and_then(...)] / [.unwrap_or(...)] / [.unwrap_or_else(...)] /
[.unwrap_or_default()] method call: 533 in all, of which 47 were
already bodied in rounds 40-55 under their pattern or initializer
partitions; this round bodies the remaining 486 and no occurrence is
deducted twice. Patterns: plain identifier 405, [mut] identifier 75,
tuple destructure 4, slice 2; no struct, discard, type-ascribed or
let-else form remains in the family. Binding names led by [state] 22
(the poisoned-lock recoveries), [result] 13, [path] 9. Test-file 63,
production-file 423; 17 of 18 crates carry any: core/tools 121,
rmcp-client 106, codex-mcp 94, shell-command 31, code-mode-runtime
22, core/unified_exec 21, code-mode-protocol 16, git-utils 15,
ext/goal 11, file-watcher 11, code-mode-host 10, code-mode 9, tools
7, apply-patch 4, file-search 4, execpolicy 3, exec-server-protocol
1; file-system none. Contexts: after [;] 272, block head after [{]
156, after [}] 56, after a [#[cfg(..)]] attribute 2. Terminator [;]
throughout. Argument forms: closure 230 (115 of the [map] sites, 64
of [and_then], 51 of [unwrap_or_else]; closure parameters [||] 37,
[|_|] 15), function/constructor path passed as a function pointer
123 (72 of them [PoisonError::into_inner] / [std::sync::PoisonError::
into_inner] on [unwrap_or_else], [map(PathBuf::from)],
[map(str::to_owned)]), plain identifier 40, empty 51 (every
[unwrap_or_default]), expression 18 ([unwrap_or(&default_guidance)]
and kin), quoted literal 12 (10 string, 2 char), number literal 9,
tuple 3. Suffixes: no suffix 480, [?] propagation 6. Bodies: 149
single-line, spans total 2,123 lines, longest 48; the initializer
itself awaits in 24 and carries a [?] in 18. This round bodies all
486 semantic 1:1 (source, line, end_line, pattern_kind, tail_kind,
context, terminator, binding text verbatim with whitespace outside
string literals collapsed and comments dropped, since collapsing
would let a line comment swallow the following code; shared core
codex_body_let_value_combinator_semantics.ml (635) derives [pattern]
/ [binding_name], [initializer_text], [pattern_kind] and [tail_kind]
(agreeing with every registry field), [transforms_success] /
[supplies_default] / [is_lazy_default] / [is_eager_default] /
[uses_type_default] / [argument_text] / [argument_form] /
[closure_param] / [try_suffix_count] / [has_await] / [has_try] on
the masked initializer; host effects via run's check callback):
- codex_core_body_let_value_combinator_semantics.ml (865): core 142
  (test-file 15; core/tools 121, core/unified_exec 21).
- codex_mcp_body_let_value_combinator_semantics.ml (584): codex-mcp
  94.
- codex_rmcp_client_body_let_value_combinator_semantics.ml (625):
  rmcp-client 106.
- codex_tools_body_let_value_combinator_semantics.ml (806): remaining
  crates 144 (shell-command 31, code-mode-runtime 22,
  code-mode-protocol 16, git-utils 15, ext/goal 11, file-watcher 11,
  code-mode-host 10, code-mode 9, tools 7, apply-patch 4,
  file-search 4, execpolicy 3, exec-server-protocol 1).
Recount after this round: remaining value-combinator [let <pat> =
<expr>.map(..)/and_then(..)/unwrap_or(..)/unwrap_or_else(..)/
unwrap_or_default();] absent 0 of 486; body primary-lens remaining
50,473 of 64,250 registered by lens (let 13,320, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995, async block 302,
closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer
from round 30. Note the macro remainder still contains the
assert-family occurrences already bodied as test assertion steps in
earlier rounds, not subtracted, since this census registers
occurrences, not renamed-body equivalence; likewise the inner
[let]/[match]/[.await]/[?] and other occurrences inside these 486
binding texts stay in their own lens remainders. Sampled
value-combinator decisions (apply-patch stem [unwrap_or(basename)],
code-mode-host poisoned-lock [unwrap_or_else(PoisonError::
into_inner)], session-limits [unwrap_or_default()], Windows
powershell [map(PathBuf::from)] and traceparent [and_then(|trace|
trace.traceparent)]) match the bodied texts and the corresponding
production surfaces; no production deviation found this round.
Negative probes added: a shell name with no stem separator (or only
a leading dot) keeps the whole basename while a dotted name strips
its extension, and missing session limits take the proto default
while an oversized heap is rejected. ococ overlap: OCaml
[Option.map] / [Option.bind] / [Option.value] supply the same values
but there is no method-tail combinator grammar, eager [unwrap_or]
argument or [Default] trait surface; registered only, no
replacement. Selftest +10 checks added (1,791 total).

Completeness deepening round 55 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain
place-expression let bindings 495 round 53, panic-variant extraction
let bindings 517 round 54, 51,460 remaining); this round bodies the
next coherent family, the remaining error-supplying combinator let
bindings -- the initializer-tail partition of the [let] primary lens
where the bound value is produced by a tail combinator that supplies
or remaps the error channel and passes the success value through
untouched: [let <pat> = <expr>.map_err(f)?;] (310), [.ok_or_else(f)?;]
(163) and [.ok_or(e)?;] (28), 501 occurrences. The success-side
combinators [.map] / [.and_then] and the defaulting [.unwrap_or*]
tails are their own later families. Masked census as in round 30
(string/comment/char-literal masked for detection, original text kept
for verbatim excerpts; 636 files), reproducing round 30's [let]
21,822 exactly as a census check (if-let 1,036, while-let 56 and
let-chain heads 232 inside it, excluded from this family as in earlier
rounds). An error-combinator let occurrence is a [let] statement whose
whole initializer, after stripping trailing [?] try operators, ends in
a [.map_err(...)] / [.ok_or_else(...)] / [.ok_or(...)] method call:
551 in all, of which 50 were already bodied in rounds 40-54 under
their pattern or initializer partitions; this round bodies the
remaining 501 and no occurrence is deducted twice. Patterns: plain
identifier 473, [mut] identifier 17, tuple destructure 11; no struct,
slice, discard, type-ascribed or let-else form remains in the family.
Binding names led by [session] 36, [goal] 25, [response] / [started] /
[actual] 16. Test-file 136, production-file 365 -- the most
production-heavy let family so far; 15 of 18 crates carry any:
rmcp-client 105, code-mode-host 100, core/tools 93, code-mode-runtime
62, codex-mcp 46, ext/goal 35, code-mode 20, core/unified_exec 15,
execpolicy 12, shell-command 4, apply-patch 3, exec-server-protocol
3, tools 1, code-mode-protocol 1, file-watcher 1; git-utils,
file-search and file-system none. Contexts: after [;] 328, block head
after [{] 130, after [}] 43. Terminator [;] throughout. Error argument
forms: closure 310 (every [ok_or_else] bar 5 and 152 of the [map_err]
sites; closure parameters [||] 158 on the [ok_or_else] side, [|err|]
56, [|_|] 53, [|error|] 32, [|source|] 9 on the [map_err] side),
function/constructor path passed as a function pointer 163
([map_err(io::Error::other)], [map_err(anyhow::Error::msg)],
[map_err(FunctionCallError::RespondToModel)] and the unit-variant
[ok_or] paths), plain identifier 23, struct literal 3 (the
unified-exec [ok_or(UnifiedExecError::UnknownProcessId { process_id })]
sites), string literal 2 (both [ok_or("schema omits an encrypted
parameter")]). Suffixes: [?] propagation 492, [??] double propagation
3, no suffix 6 (the binding takes the [Result] itself). Bodies: 31
single-line, spans total 2,751 lines, longest 66; the initializer
itself awaits in 212 and carries a [?] in 497. Verbatim full-text
presence in prior body text (whitespace-normalised): 3 of 501 already
present inside earlier bodies and re-bodied here so the cluster
denominator closes. This round bodies all 501 semantic 1:1 (source,
line, end_line, pattern_kind, tail_kind, context, terminator, binding
text verbatim with whitespace outside string literals collapsed and
comments dropped, since collapsing would let a line comment swallow
the following code; shared core
codex_body_let_error_combinator_semantics.ml (627) derives [pattern] /
[binding_name], [initializer_text], [pattern_kind] and [tail_kind]
(agreeing with every registry field), [remaps_error] /
[supplies_error_from_option] / [is_lazy_error] /
[error_argument_text] / [argument_form] / [closure_param] /
[try_suffix_count] / [has_await] / [has_try] on the masked
initializer; host effects via run's check callback):
- codex_core_body_let_error_combinator_semantics.ml (810): core 108
  (test-file 13; core/tools 93, core/unified_exec 15).
- codex_mcp_body_let_error_combinator_semantics.ml (296): codex-mcp 46.
- codex_rmcp_client_body_let_error_combinator_semantics.ml (702):
  rmcp-client 105.
- codex_tools_body_let_error_combinator_semantics.ml (1,421):
  remaining crates 242 (code-mode-host 100, code-mode-runtime 62,
  ext/goal 35, code-mode 20, execpolicy 12, shell-command 4,
  apply-patch 3, exec-server-protocol 3, tools 1,
  code-mode-protocol 1, file-watcher 1).
Recount after this round: remaining error-supplying combinator
[let <pat> = <expr>.map_err(..)/ok_or_else(..)/ok_or(..);] absent 0 of
501; body primary-lens remaining 50,959 of 64,250 registered by lens
(let 13,806, macro 11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the unpartitioned
expression-statement layer from round 30. Note the macro remainder
still contains the assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence; likewise the
inner [let]/[match]/[.await]/[?] and other occurrences inside these
501 binding texts stay in their own lens remainders. Sampled
error-supply decisions (registry rewritten-arguments
[ok_or_else(|| FunctionCallError::RespondToModel("expected an object
for rewritten tool arguments"))], multi-agent encrypted-parameter
[ok_or("schema omits an encrypted parameter")], unified-exec
[ok_or(UnifiedExecError::UnknownProcessId { process_id })],
code-mode-host delegate [ok_or_else(|| "code-mode session is
closed".to_string())] and process-metrics
[map_err(|_| Status::resource_exhausted("process metrics collector is
busy"))]) match the bodied texts and the corresponding production
surfaces; no production deviation found this round. Negative probes
added: a rewritten hook input that is not an object is rejected with
the bodied wording while an object repeating its selector is accepted
and one changing it is rejected, and a dead code-mode session is
rejected as closed while a live one upgrades. ococ overlap: OCaml
[Result.map_error] / [Option.to_result] supply the same error value
but there is no method-tail combinator grammar or eager [ok_or]
argument surface; registered only, no replacement. Selftest +10 checks
added (1,781 total).

Completeness deepening round 54 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, plain
place-expression let bindings 495 round 53, 51,977 remaining); this
round bodies the next coherent family, the remaining panic-variant
extraction let bindings -- the initializer-tail partition of the [let]
primary lens where the bound value is extracted from an
[Option]/[Result] by a tail call that panics on the opposite variant:
[let <pat> = <expr>.unwrap();] (342), [.unwrap_err();] (41) and
[.expect_err(msg);] (134), 517 occurrences. The message-carrying
success-side [.expect(msg)] tail (1,198 remaining) and the defaulting
[.unwrap_or*] tails are their own later families. Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files), reproducing round 30's
[let] 21,822 exactly as a census check (if-let 1,036 and while-let 56
inside it; let-chain heads excluded from this family as in earlier
rounds). A panic-extraction let occurrence is a [let] statement whose
whole initializer, after stripping a trailing [?] (2, both
[.await?.unwrap()?]) or [.await], ends in a [.unwrap()] /
[.unwrap_err()] / [.expect_err(...)] method call: 585 in all, of
which 67 were already bodied in rounds 40-53 under their pattern or
initializer partitions and 1 is a let-chain head; this round bodies
the remaining 517 and no occurrence is deducted twice. Patterns: plain
identifier 488, [mut] identifier 15, tuple destructure 14; no struct,
slice, discard, type-ascribed or let-else form remains in the family.
Binding names led by [error] 128, [dir] 31, [response] 18, [err] 14.
Test-file 435, production-file 82 (mostly inline test modules in
production files); 16 of 18 crates carry any: rmcp-client 131,
code-mode-runtime 75, core/tools 62, codex-mcp 59, apply-patch 52,
code-mode-host 37, shell-command 34, file-search 23, code-mode 10,
core/unified_exec 10, tools 8, execpolicy 6, exec-server-protocol 5,
code-mode-protocol 2, file-watcher 2, ext/goal 1; git-utils and
file-system none. Contexts: after [;] 394, block head after [{] 108,
after [}] 11, after an attribute 4 (the file-search
[#[allow(clippy::unwrap_used)]] lock sites). Terminator [;]
throughout. Bodies: 266 single-line, spans total 2,080 lines, longest
34. The initializer itself awaits in 246, carries a [?] in 33 and an
inner [.expect(...)] in 14; 14 bind a [.lock().unwrap()] mutex guard,
where the panic is lock poisoning, not a variant mismatch. Verbatim
full-text presence in prior body text (whitespace-normalised): 6 of
517 already present inside earlier bodies and re-bodied here so the
cluster denominator closes. This round bodies all 517 semantic 1:1
(source, line, end_line, pattern_kind, tail_kind, context, terminator,
binding text verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing would let a line
comment swallow the following code; shared core
codex_body_let_unwrap_semantics.ml (534) derives [pattern] /
[binding_name], [initializer_text], [pattern_kind] and [tail_kind]
(agreeing with every registry field), [extracts_error] /
[message_text] / [has_await] / [has_try] / [is_lock_guard] on the
masked initializer; host effects via run's check callback):
- codex_core_body_let_unwrap_semantics.ml (382): core 72
  (core/tools 62, core/unified_exec 10).
- codex_mcp_body_let_unwrap_semantics.ml (400): codex-mcp 59.
- codex_rmcp_client_body_let_unwrap_semantics.ml (749):
  rmcp-client 131.
- codex_tools_body_let_unwrap_semantics.ml (1,397): remaining
  crates 255 (code-mode-runtime 75, apply-patch 52, code-mode-host
  37, shell-command 34, file-search 23, code-mode 10, tools 8,
  execpolicy 6, exec-server-protocol 5, code-mode-protocol 2,
  file-watcher 2, ext/goal 1).
Recount after this round: remaining panic-variant extraction
[let <pat> = <expr>.unwrap()/unwrap_err()/expect_err(msg);] absent 0
of 517; body primary-lens remaining 51,460 of 64,250 registered by
lens (let 14,307, macro 11,181, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 0, break 0, continue 0, [?]
5,795, [.await] 6,995, async block 302, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from round 30. Note the
macro remainder still contains the assert-family occurrences already
bodied as test assertion steps in earlier rounds, not subtracted,
since this census registers occurrences, not renamed-body
equivalence; likewise the inner [let]/[match]/[.await]/[?] and other
occurrences inside these 517 binding texts stay in their own lens
remainders. Sampled extraction decisions (rmcp protocol-mode
[let error = McpProtocolMode::V20260728.stdio_mode(Some("1999-01-01"))
.expect_err(...)], execpolicy amend wildcard network-rule
[expect_err("wildcards should be rejected")], file-search
[let mut completed = mutex.lock().unwrap();] poison-panic guard and
[let json = serde_json::to_string(file_match).unwrap();] stdio
reporter) match the bodied texts and the corresponding production
surfaces; no production deviation found this round. Negative probes
added: an unknown stdio protocol marker [1999-01-01] is rejected
under the modern mode while the legacy mode ignores it and the
modern marker selects modern, and a wildcard network-rule host
[*.example.com] is rejected by the amend line builder while a
specific host is accepted. ococ overlap: OCaml [Option.get] /
[Result.get_ok] panic on the wrong variant too but there is no
[expect_err] message surface or method-tail extraction grammar;
registered only, no replacement. Selftest +10 checks added (1,771
total).

Completeness deepening round 53 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, literal-value let bindings 476 round 52, 52,472 remaining);
this round bodies the next coherent family, the remaining plain
place-expression let bindings [let <pat> = <place>;] -- the initializer
partition of the [let] primary lens where the bound value is read
straight out of an existing place (a bare identifier, a [::] path, a
field chain, or an index/slice place), optionally under a [&] / [&mut]
borrow, a [&*] reborrow or a [*] dereference, with no call, operator,
macro or literal producing it -- 495 occurrences. Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, hashless raw strings and
byte-char literals masked as corrected in rounds 42/53), reproducing
round 30's [matches!] 703, [loop] 101, [break] 135, [continue] 304,
[let] 21,822, [while] 117, [.await] 6,995, [?] 5,795 and unsafe blocks
48 exactly as census checks ([if] recounts 4,868 and [match] 1,504,
each a few off the registered figure, so registered figures are kept
for the lens arithmetic). A place-expression let occurrence is a [let]
statement (not an [if let] / [while let] / let-chain head) whose whole
initializer matches the place grammar [(&mut | &* | & | *)? ident
(::ident | .field | .0 | [index])*] on the masked text, excluding the
unit constructor [None] (46 remaining, its own family) and [.await]
tails (a future poll, not a field): 577 in all, of which 82 were
already bodied in rounds 40-52 under their pattern or initializer
partitions; this round bodies the remaining 495 and no occurrence is
deducted twice. Prefixes: plain 322, [&] borrow 157, [&mut] borrow 6,
[&*] reborrow 6, [*] dereference 4. Shapes: field chain 245, bare
identifier 173, index/slice place 49 (slice range 12, index expression
itself calling 7, tuple field [.0] 11), [::] path 28. Patterns: plain
identifier 339, struct destructure 77, [mut] identifier 67, tuple
destructure 9, constructor destructure 2, slice destructure 1; no
type-ascribed, discard or let-else form remains in the family. Binding
names led by [manager] 13, [turn] 10, [expected] 8, [agent_id] 8,
[process_id] 8; same-name shadow rebinds [let mut x = x;] 20, [self]
places 36. Test-file 129, production-file 366; 16 of 18 crates carry
any: core/tools 203, rmcp-client 84, codex-mcp 56, core/unified_exec
54, code-mode-runtime 27, shell-command 25, ext/goal 7,
exec-server-protocol 6, apply-patch 5, code-mode 5, file-search 5,
file-watcher 5, tools 5, code-mode-host 4, git-utils 3, file-system 1;
code-mode-protocol and execpolicy none. Contexts: after [;] 273, block
head after [{] 190, after [}] 30, after an attribute 2. Terminator [;]
throughout. Bodies: 426 single-line, spans total 929 lines, longest
21. Verbatim full-text presence in prior body text (OCaml-escaped,
whitespace-normalised): 43 of 495 already present inside earlier
bodies and re-bodied here so the cluster denominator closes. This
round bodies all 495 semantic 1:1 (source, line, end_line,
pattern_kind, place_kind, context, terminator, binding text verbatim
with whitespace outside string literals collapsed and comments
dropped, since collapsing would let a line comment swallow the
following code; shared core codex_body_let_place_semantics.ml (560)
derives [pattern] / [binding_name], [initializer_text], [pattern_kind]
and [place_kind] (agreeing with every registry field), [prefix_kind] /
[shape_kind] / [root_name] / [is_self_place] / [is_shadow_rebind] /
[has_index] / [is_slice_index] / [has_tuple_field] / [segment_count] on
the masked initializer; host effects via run's check callback):
- codex_core_body_let_place_semantics.ml (1,121): core 257
  (test-file 77; core/tools 203, core/unified_exec 54).
- codex_mcp_body_let_place_semantics.ml (273): codex-mcp 56
  (test-file 11).
- codex_rmcp_client_body_let_place_semantics.ml (371): rmcp-client 84
  (test-file 30).
- codex_tools_body_let_place_semantics.ml (443): remaining crates 98
  (test-file 11; code-mode-runtime 27, shell-command 25, ext/goal 7,
  exec-server-protocol 6, apply-patch 5, code-mode 5, file-search 5,
  file-watcher 5, tools 5, code-mode-host 4, git-utils 3, file-system
  1).
Recount after this round: remaining plain place-expression
[let <pat> = <place>] absent 0 of 495; body primary-lens remaining
51,977 of 64,250 registered by lens (let 14,824, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995, async block 302,
closure approx 5,012, unsafe block 48), plus the secondary expression
lenses and the unpartitioned expression-statement layer from round 30.
Note the macro remainder still contains the assert-family occurrences
already bodied as test assertion steps in earlier rounds, not
subtracted, since this census registers occurrences, not renamed-body
equivalence; likewise the inner [let]/[match]/[.await]/[?] and other
occurrences inside these 495 binding texts stay in their own lens
remainders. Sampled place decisions (apply-patch heredoc
[let inner_lines = &original_lines[1..len - 1];] wrapper slice,
code-mode output eviction [let tail = &text[prefix_len..];] /
[let mut suffix = &tail[omitted..];] pair, watchdog
[let (lock, changed) = &*self.observer.0;] reborrow, registry
[let Self { .. } = self;] ownership destructure, windows
dangerous-command [let arg = &args[idx];] scan) match the bodied texts
and the corresponding production surfaces; no production deviation
found this round. Negative probes added: a heredoc wrapper whose last
line is [EOFjunk] keeps the strict boundary error while the upstream
[ends_with] quirk accepts [xxEOF] and strips the wrapper, and a
powershell [-Command] dangerous script with a trailing argument is
not flagged while the same script as the final argument is. ococ
overlap: OCaml rebinds values and record fields with [let] too but has
no Rust place/borrow distinction, [&mut] exclusive reborrow or
index-place surface; registered only, no replacement. Selftest +10
checks added (1,737 total).

Completeness deepening round 52 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, clone-tail let bindings 631
round 51, 52,948 remaining); this round bodies the next coherent family,
the remaining literal-value let bindings [let <pat> = <literal>;] -- the
initializer partition of the [let] primary lens where the bound value is
spelled out at the binding site as a string, byte-string, array, tuple,
numeric or boolean literal, with no call, operator or macro producing it
(the round 49 literal-macro family is the macro-spelled sibling) -- 476
occurrences. Masked census as in round 30 (string/comment/char-literal
masked for detection, original text kept for verbatim excerpts; 636
files, hashless raw strings masked as raw strings as corrected in round
42), reproducing round 30's [matches!] 703, [loop] 101, [break] 135,
[continue] 304 and unsafe blocks 48 exactly as census checks ([let]
recounts 21,821, [while] 120, [if] 4,875, [match] 1,504, [.await] 6,990
and [?] 5,794, each a few off the registered figure, so registered
figures are kept for the lens arithmetic). A literal-value let
occurrence is a [let] statement (not an [if let] / [while let] /
let-chain head) whose whole initializer is one literal: a string or
byte-string literal alone (masked initializer empty), an array literal
[[..]] (repeat form [[value; count]] included), a tuple literal
[(a, b, ..)] with a top-level comma and a non-closure head, a numeric
literal, or [true] / [false]: 493 in all, of which 17 were already
bodied in rounds 40-51 under their pattern or initializer partitions;
this round bodies the remaining 476 and no occurrence is deducted twice.
Literal kinds: string 240 (raw strings 56 of them), array 116 (repeat
form 10, empty 1), numeric 54 (led by [0] 40 and [0usize] 6), bool 47
([false] 40, [true] 7), tuple 15, byte-string 4. Patterns: plain
identifier 327, [mut] identifier 148, tuple destructure 1; no
type-ascribed, discard or let-else form remains in the family. Binding
names led by [inner] 33, [patch] 16, [real] 14, [policy_src] 13,
[source] 11. Test-file 273, production-file 203; 17 of 18 crates carry
any: core/tools 111, shell-command 101, rmcp-client 76, apply-patch 41,
codex-mcp 33, code-mode-runtime 26, execpolicy 16, git-utils 15,
code-mode-host 13, code-mode-protocol 10, core/unified_exec 10, tools 9,
file-search 5, code-mode 3, exec-server-protocol 3, ext/goal 3,
file-system 1; file-watcher none. Contexts: after [;] 293, block head
after [{] 154, after [}] 24, after an attribute 5. Terminator [;]
throughout. Bodies: 379 single-line, spans total 1,699 lines, longest
96. Verbatim full-text presence in prior body text (OCaml-escaped,
whitespace-normalised): 15 of 476 already present inside earlier bodies
and re-bodied here so the cluster denominator closes. This round bodies
all 476 semantic 1:1 (source, line, end_line, pattern_kind,
literal_kind, context, terminator, binding text verbatim with
whitespace outside string literals collapsed and comments dropped, since
collapsing would let a line comment swallow the following code; shared
core codex_body_let_literal_value_semantics.ml (509) derives [pattern] /
[binding_name], [initializer_text], [literal_kind] (agreeing with every
registry [literal_kind]), [is_raw_string] / [is_repeat_array] /
[array_element_count] / [tuple_arity] / [bool_value] / [numeric_text] on
the masked initializer; host effects via run's check callback):
- codex_core_body_let_literal_value_semantics.ml (595): core 121
  (test-file 82; core/tools 111, core/unified_exec 10).
- codex_mcp_body_let_literal_value_semantics.ml (200): codex-mcp 33
  (test-file 21).
- codex_rmcp_client_body_let_literal_value_semantics.ml (416):
  rmcp-client 76 (test-file 54).
- codex_tools_body_let_literal_value_semantics.ml (1,363): remaining
  crates 246 (test-file 116; shell-command 101, apply-patch 41,
  code-mode-runtime 26, execpolicy 16, git-utils 15, code-mode-host 13,
  code-mode-protocol 10, tools 9, file-search 5, code-mode 3,
  exec-server-protocol 3, ext/goal 3, file-system 1).
Recount after this round: remaining literal-value
[let <pat> = <literal>] absent 0 of 476; body primary-lens
remaining 52,472 of 64,250 registered by lens (let 15,319, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async block
302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30. Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/[match]/[.await]/[?]
and other occurrences inside these 476 binding texts stay in their own
lens remainders. Sampled literal-value decisions (execpolicy raw-string
[policy_src] network rules with [blocked.example.com] denied, shell-
snapshot byte-string startup marker
[b"\0CODEX_SNAPSHOT_POSIX_STARTUP\0"] with its NUL framing,
[let mut generation = [0; 32];] zeroed epoch array, elicitation
[let key = (server_name, id);] composite map key) match the bodied texts
and the corresponding production surfaces; no production deviation found
this round. Negative probes added: the bodied network policy literal
compiles to allowed [google.com; api.github.com] and denied
[blocked.example.com] with the prompt-only host in neither list, a
wildcard allow host [network_rule(host="*", ..)] is rejected with
"wildcards are not allowed", and a forbidden [rm] prefix-rule literal
evaluates [rm -rf ..] to Forbidden even under an allow-all heuristic.
ococ overlap: OCaml spells these values with its own string, array,
tuple, numeric and boolean literals and has no Rust byte-string or
raw-string surface; registered only, no replacement. Selftest +11
checks added (1,724 total).

Completeness deepening round 51 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
self-receiver let bindings 465 round 50, 53,579 remaining); this round
bodies the next coherent family, the remaining clone-tail let bindings
[let <pat> = <receiver>.clone();] -- the initializer-tail partition of
the [let] primary lens where the bound value is a snapshot copy
produced by the terminal [Clone] call, whatever the receiver
expression is -- 631 occurrences. Masked census as in round 30
(string/comment/char-literal masked for detection, original text kept
for verbatim excerpts; 636 files, hashless raw strings masked as raw
strings as corrected in round 42), reproducing round 30's [matches!]
703, [while] 117, [loop] 101, [.await] 6,995, [break] 135, [continue]
304, unsafe blocks 48 and [if] 4,867 exactly as census checks ([let]
recounts 21,815, [?] 5,797 and [match] 1,504, each a few off the
registered figure, so registered figures are kept for the lens
arithmetic). A clone-tail let occurrence is a [let] statement (not an
[if let] / [while let] / let-chain head) whose masked initializer ends
in [.clone()]: 689 in all, of which 58 were already bodied in rounds
43 and 50 under their type-ascribed (2) and self-receiver (56)
partitions; this round bodies the remaining 631 and no occurrence is
deducted twice. Receiver kinds: plain identifier 348, field chain 159,
parenthesised deref [(*x).clone()] 54, call result 53, index 9,
call/try chain ending in a field 7, path 1
([Dialect::Extended.clone()]). Patterns: plain identifier 380, [mut]
identifier 251; no tuple, struct, discard, type-ascribed or let-else
form remains in the family. 91 bindings reuse the receiver's own name
([let config = config.clone();] shadowing). Initializers: 2 contain an
[.await] suspension, 3 a [?] try operator, 3 a [.lock()] guard
acquisition, none a second nested [.clone()]. Binding names led by
[config] 64, [expected] 28, [turn] 23, [cell_id] 13, [original] 10.
Test-file 399, production-file 232; 16 of 18 crates carry any:
core/tools 230, rmcp-client 137, codex-mcp 109, code-mode-host 39,
core/unified_exec 24, code-mode-runtime 18, shell-command 17, tools
17, file-search 8, git-utils 8, exec-server-protocol 7, execpolicy 4,
ext/goal 4, file-watcher 4, code-mode 3, code-mode-protocol 2;
apply-patch and file-system none. Contexts: after [;] 488, block head
after [{] 120, after [}] 18, after an attribute 5. Terminator [;]
throughout. Bodies: 608 single-line, spans total 733 lines, longest
14. Verbatim full-text presence in prior body text (OCaml-escaped,
whitespace-normalised): 69 of 631 already present inside earlier
bodies and re-bodied here so the cluster denominator closes. This
round bodies all 631 semantic 1:1 (source, line, end_line,
pattern_kind, receiver_kind, context, terminator, binding text
verbatim with whitespace outside string literals collapsed and
comments dropped, since collapsing would let a line comment swallow
the following code; shared core
codex_body_let_clone_tail_semantics.ml (465) derives [pattern] /
[binding_name], [initializer_text], [receiver_text] / [receiver_kind]
(agreeing with every registry [receiver_kind]), [is_same_name],
[has_await] / [has_question_mark] / [has_lock] on the masked
initializer; host effects via run's check callback):
- codex_core_body_let_clone_tail_semantics.ml (1,066): core 254
  (test-file 179; core/tools 230, core/unified_exec 24).
- codex_mcp_body_let_clone_tail_semantics.ml (481): codex-mcp 109
  (test-file 55).
- codex_rmcp_client_body_let_clone_tail_semantics.ml (578):
  rmcp-client 137 (test-file 79).
- codex_tools_body_let_clone_tail_semantics.ml (552): remaining
  crates 131 (test-file 86; code-mode-host 39, code-mode-runtime 18,
  shell-command 17, tools 17, file-search 8, git-utils 8,
  exec-server-protocol 7, execpolicy 4, ext/goal 4, file-watcher 4,
  code-mode 3, code-mode-protocol 2).
Recount after this round: remaining clone-tail
[let <pat> = <receiver>.clone()] absent 0 of 631; body primary-lens
remaining 52,948 of 64,250 registered by lens (let 15,795, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async block
302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30. Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/[match]/[.await]/[?]
and other occurrences inside these 631 binding texts stay in their own
lens remainders. Sampled clone-tail decisions (client-capabilities
[let mut settings = settings.clone();] with [userVerification] removed
from the copy only, file-params cloned tool schema rewritten for local
file paths, runtime [let mut env = env.clone();] with managed proxy
keys stripped from the copy, oauth [let mut tokens = tokens.clone();]
with derived [expires_in] cleared on the copy, execpolicy
[Dialect::Extended.clone()] before enabling f-strings) match the
bodied texts and the corresponding production surfaces, which model
the copy immutably; no production deviation found this round. ococ
overlap: OCaml values are immutable by default and spell copying
without a Rust [Clone] surface; no counterpart to reuse, registered
only, no replacement. Selftest +9 checks added (1,713 total).

Completeness deepening round 50 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, literal-construction macro let bindings 586 round 49,
54,044 remaining); this round bodies the next coherent family, the
remaining self-receiver let bindings [let <pat> = self.<member>...;] --
the initializer-head partition of the [let] primary lens where the
bound value is read off the method receiver, through a field chain, a
method call on [self], a [self.clone()] snapshot or a tuple-struct
field -- 465 occurrences. Masked census as in round 30
(string/comment/char-literal masked for detection, original text kept
for verbatim excerpts; 636 files, hashless raw strings masked as raw
strings as corrected in round 42), reproducing round 30's [matches!]
703, [while] 117, [loop] 101, [.await] 6,995, [break] 135, [continue]
304, unsafe blocks 48 and [if] 4,867 exactly as census checks ([let]
recounts 21,815, [?] 5,797 and [match] 1,504, each a few off the
registered figure, so registered figures are kept for the lens
arithmetic). A self-receiver let occurrence is a [let] statement (not
an [if let] / [while let] / let-chain head) whose initializer head is
[self.]: 553 in all, of which 88 were already bodied in rounds 40-49
under their pattern or initializer partitions; this round bodies the
remaining 465 and no occurrence is deducted twice. Member kinds: field
chain 288, method call on [self] 160, [self.clone()] snapshot 12,
tuple-struct field 5. First members led by [inner] 59, [state] 37,
[current] 21, [lock_state] 13, [client] 12, [clone] 12. Patterns:
plain identifier 338, [mut] identifier 108, tuple destructure 18,
struct destructure 1; no type-ascribed, discard or let-else form
remains in the family. Initializers: 104 contain an [.await]
suspension, 95 a [?] try operator, 65 a [.clone()] (56 terminal, so
the binding is a snapshot copy), 74 a [.lock()] guard acquisition.
Binding names led by [state] 35, [current] 26, [inner] 22, [result]
16, [session] 11. Test-file 41, production-file 424; 17 of 18 crates
carry any: rmcp-client 140, codex-mcp 98, core/tools 77, ext/goal 31,
code-mode-host 28, core/unified_exec 24, code-mode 19,
code-mode-protocol 13, code-mode-runtime 13, file-watcher 6,
file-search 3, file-system 3, tools 3, apply-patch 2, git-utils 2,
shell-command 2, execpolicy 1; exec-server-protocol none. Contexts:
block head after [{] 237, after [;] 179, after [}] 48, after an
attribute 1. Terminator [;] throughout. Bodies: 432 single-line,
spans total 788 lines, longest 68. Verbatim full-text presence in
prior body text (OCaml-escaped, whitespace-normalised): 27 of 465
already present inside earlier bodies and re-bodied here so the
cluster denominator closes. This round bodies all 465 semantic 1:1
(source, line, end_line, pattern_kind, member_kind, context,
terminator, binding text verbatim with whitespace outside string
literals collapsed and comments dropped, since collapsing would let a
line comment swallow the following code; shared core
codex_body_let_self_receiver_semantics.ml (481) derives [pattern] /
[binding_name], [initializer_text], [member_name] / [member_kind]
(agreeing with every registry [member_kind]), [has_await] /
[has_question_mark] / [has_clone] / [is_clone_tail] / [has_lock] on
the masked initializer; host effects via run's check callback):
- codex_core_body_let_self_receiver_semantics.ml (474): core 101
  (test-file 1; core/tools 77, core/unified_exec 24).
- codex_mcp_body_let_self_receiver_semantics.ml (469): codex-mcp 98
  (test-file 17).
- codex_rmcp_client_body_let_self_receiver_semantics.ml (680):
  rmcp-client 140 (test-file 19).
- codex_tools_body_let_self_receiver_semantics.ml (575): remaining
  crates 126 (test-file 4; ext/goal 31, code-mode-host 28, code-mode
  19, code-mode-protocol 13, code-mode-runtime 13, file-watcher 6,
  file-search 3, file-system 3, tools 3, apply-patch 2, git-utils 2,
  shell-command 2, execpolicy 1).
Recount after this round: remaining self-receiver
[let <pat> = self.<member>...] absent 0 of 465; body primary-lens
remaining 53,579 of 64,250 registered by lens (let 16,426, macro
11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop 101,
return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async block
302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30. Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/[match]/[.await]/[?]
and other occurrences inside these 465 binding texts stay in their own
lens remainders. Production deviation found and fixed:
network_approval.rs [let approved_hosts =
self.session_approved_hosts.lock().await.clone();] feeds
sync_session_approved_hosts_to, which replaces the target session's
approval cache (clone source set, clear target, extend from clone;
upstream test session_policy_readers_wait_for_commit_and_replace_
stale_grants) -- codex_approval_policy_objects.ml implemented a union,
so a stale target grant the source never held would keep approving
after sync. The OCaml sync now replaces the target cache with a copy
of the source set, with an adversarial selftest probe: a stale
stale.example.com:8443 grant in the target is denied after syncing
from a source holding only source.example.com:443, and re-syncing
from an emptied source clears the target cache entirely. Sampled
self-receiver decisions (approvals [let source = self.source;] Copy
field, [let config = self.get_config().await;], stdin-approval
[let mut context = self.sandbox.clone();] narrowed to Restricted on
the clone, codex-mcp [let Self { .. } = self.clone();] snapshot
destructure) match the bodied texts and the corresponding production
surfaces. ococ overlap: OCaml records and objects spell receiver
access without a Rust [self] surface; no counterpart to reuse,
registered only, no replacement. Selftest +9 checks added (1,704
total).

Completeness deepening round 49 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, remaining let-else destructure bindings 336 round 48 closing the
let-else lens, 54,630 remaining); this round bodies the next coherent
family, the remaining literal-construction macro let bindings
[let <pat> = format!(..) / vec![..] / json!(..) / concat!(..);] -- the
initializer-head partition of the [let] primary lens where the bound
value is spelled out literally at the binding site by one of the four
std/serde_json literal macros -- 586 occurrences. Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, hashless raw strings masked
as raw strings as corrected in round 42), reproducing round 30's
[matches!] 703, [while] 117, [loop] 101, [.await] 6,995, [break] 135,
[continue] 304, unsafe blocks 48 and [if] 4,867 exactly as census
checks ([let] recounts 21,815, [?] 5,797 and [match] 1,504, each a few
off the registered figure, so registered figures are kept for the lens
arithmetic). A literal-macro let occurrence is a [let] statement (not
an [if let] / [while let] / let-chain head) whose initializer head is
[format!] / [vec!] / [json!] / [serde_json::json!] / [concat!]: 592 in
all, of which 6 were already bodied as type-ascribed bindings in round
43 (the [let args: Vec<String> = vec![..]] form); this round bodies
the remaining 586 and no occurrence is deducted twice. Macro kinds:
[format!] 258, [vec!] 181, [json!] 142 (bare [json!] 107, qualified
[serde_json::json!] 35), [concat!] 5. Patterns: plain identifier 474,
[mut] identifier 112; no tuple, discard, type-ascribed or let-else form
remains in the family. Delimiters: [(..)] 405, [[..]] 181 (every
[vec!]). [format!] explicit-argument top-level commas: none 126
(captured identifiers only), one 108, two 17, three 5, four 1, five 1.
[vec!] bodies: element lists 178, repeat form [vec![value; count]] 3,
empty none. [json!] bodies: object literals 137, array literals 5.
Postfix after the macro invocation: none 581, method chain 5
([.to_string()] 3, [.into_bytes()] 1, [.as_bytes().to_vec()] 1).
Initializers: 49 contain a nested macro invocation, 22 a [.clone()],
13 a [?] try operator, 1 an [.await] suspension. Binding names led by
[command] 42, [metadata] 20, [schema] 19, [expected] 16, [tools] 14.
Test-file 434, production-file 152; 17 of 18 crates carry any:
rmcp-client 176, core/tools 142, codex-mcp 55, shell-command 54,
apply-patch 26, code-mode-runtime 25, tools 20, code-mode-protocol 19,
execpolicy 15, code-mode-host 12, git-utils 12, exec-server-protocol
10, core/unified_exec 6, code-mode 5, ext/goal 4, file-search 4,
file-watcher 1; file-system none. Contexts: after [;] 415, block head
after [{] 158, after [}] 13. Terminator [;] throughout. Bodies: 309
single-line, spans total 2,166 lines, longest 68. Verbatim full-text
presence in prior body text (OCaml-escaped, whitespace-normalised): 1
of 586 already present inside earlier bodies and re-bodied here so the
cluster denominator closes. This round bodies all 586 semantic 1:1
(source, line, end_line, pattern_kind, macro_kind, context, terminator,
binding text verbatim with whitespace outside string literals
collapsed and comments dropped, since collapsing would let a line
comment swallow the following code; shared core
codex_body_let_literal_macro_semantics.ml (580) derives [pattern] /
[binding_name], [initializer_text], [macro_head] / [macro_kind]
(agreeing with every registry [macro_kind]), [delimiter] /
[argument_text] / [postfix_text] / [postfix_kind], [top_level_commas],
[is_repeat_vec] / [json_value_kind], [has_nested_macro] / [has_await] /
[has_question_mark] / [has_clone] on the masked initializer; host
effects via run's check callback):
- codex_core_body_let_literal_macro_semantics.ml (904): core 148
  (test-file 104; core/tools 142, core/unified_exec 6).
- codex_mcp_body_let_literal_macro_semantics.ml (329): codex-mcp 55
  (test-file 39).
- codex_rmcp_client_body_let_literal_macro_semantics.ml (954):
  rmcp-client 176 (test-file 156).
- codex_tools_body_let_literal_macro_semantics.ml (1,209): remaining
  crates 207 (test-file 135; shell-command 54, apply-patch 26,
  code-mode-runtime 25, tools 20, code-mode-protocol 19, execpolicy
  15, code-mode-host 12, git-utils 12, exec-server-protocol 10,
  code-mode 5, ext/goal 4, file-search 4, file-watcher 1).
Recount after this round: remaining literal-macro
[let <pat> = format!/vec!/json!/concat!(..)] absent 0 of 586; body
primary-lens remaining 54,044 of 64,250 registered by lens (let 16,891,
macro 11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30. Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/[match]/[.await]/[?]
and other occurrences inside these 586 binding texts stay in their own
lens remainders. Sampled literal-macro decisions (execpolicy
[format!("[{}]", tokens.join(", "))] prefix-rule pattern and
[vec![format!("host={host}"), ..]] network-rule args, code-mode-runtime
[concat!(include_str!("settled.js"), "\n", include_str!("content.js"))]
helpers, git-utils [format!("refs/remotes/{remote}/{branch}")] remote
ref, core [format!("Wall time: {wall_time_seconds:.4} seconds\nOutput:")]
header) match the bodied texts and the corresponding production
surfaces; no production deviation found this round. ococ overlap:
OCaml spells these values with [Printf.sprintf], list literals, its
own JSON constructors and [^] concatenation; no Rust literal-macro
surface to reuse, registered only, no replacement. Selftest +8 checks
added (1,695 total).


Completeness deepening round 48 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, conversion-constructor let bindings 490 round
47, 54,966 remaining); this round bodies the next coherent family, the
remaining let-else bindings [let <pat> = <expr> else { <diverge> };]
whose pattern is not a bare [Some]/[Ok]/[Err] constructor -- the
residual partition of the let-else subset lens inside the [let] primary
lens, so this round closes the let-else lens round 40 opened -- 336
occurrences. Masked census as in round 30 (string/comment/char-literal
masked for detection, original text kept for verbatim excerpts; 636
files, hashless raw strings masked as raw strings as corrected in round
42), reproducing round 30's [matches!] 703, [while] 117, [loop] 101,
[.await] 6,995, [break] 135, [continue] 304 and unsafe blocks 48 exactly
as census checks ([let] recounts 21,822, [?] 5,795, [if] 4,868 and
[match] 1,504, each within a few of the registered figure, so registered
figures are kept for the lens arithmetic). A let-else occurrence is a
[let] statement (not an [if let] / [while let] / let-chain head after
[&&], and not a block-scrutinee [let x = if .. else ..] whose [else]
belongs to the [if]) with a top-level [else] diverging block: 818 in
all, of which 482 were bodied in round 40 under their [Some]/[Ok]/[Err]
constructor; this round bodies the remaining 336 and no occurrence is
deducted twice. The recount is 2 over round 40's registered 816 / 334
residual: two bare [Some] let-else bindings the round 40 census missed
([let Some(m) = matches.next()] in apply-patch invocation and
[let Some(ip) = loopback_ip(..)] in rmcp-client oauth login) are bodied
here with the residual, so the lens closes at zero by recount rather
than by the registered figure. Patterns: constructor 187 (led by
[ToolPayload::Function] 23, [RuntimeResponse::Result] 21,
[ToolSpec::Namespace] 17, [ToolSpec::Function] 16 and
[ToolSpec::Freeform] 15; the two bare [Some] above included), struct
113 (led by [McpServerTransportConfig::Stdio] 13 and
[::StreamableHttp] 11), slice 27, tuple 9; 103 distinct pattern heads.
106 patterns carry a [..] rest, 3 a [mut] sub-binding, none a [ref].
Else-block first-statement divergence heads: [panic!] 216, [return] 74,
[bail!] 19, [unreachable!] 17, [continue] 8, other statement sequences
that still diverge by their end 2. Scrutinees: 69 are references, 16
contain an [.await] suspension, 8 a [?] try operator, 6 a [.clone()],
1 a macro invocation. Test-file 220, production-file 116; 14 of 18
crates carry any: core/tools 136, codex-mcp 66, code-mode-runtime 44,
rmcp-client 37, code-mode-host 16, code-mode 9, core/unified_exec 9,
tools 7, shell-command 4, ext/goal 2, file-search 2, git-utils 2,
apply-patch 1, file-system 1; code-mode-protocol,
exec-server-protocol, execpolicy and file-watcher none. Contexts (what
immediately precedes the binding): after [;] 226, block head after [{]
91, after [}] 19. Terminator [;] throughout. Bodies: none single-line,
spans total 1,514 lines, longest 18. Verbatim full-text presence in
prior body text (OCaml-escaped, whitespace-normalised): 1 of 336 already
present inside earlier bodies and re-bodied here so the cluster
denominator closes. This round bodies all 336 semantic 1:1 (source,
line, end_line, pattern_kind, divergence_kind, context, terminator,
binding text verbatim with whitespace outside string literals collapsed
and comments dropped, since collapsing would let a line comment swallow
the following code; shared core
codex_body_let_else_destructure_semantics.ml (567) derives [pattern] /
[scrutinee] / [else_block] split at the binding [=] and top-level
[else], [pattern_head], [pattern_kind] / [divergence_kind] (agreeing
with every registry field), [has_rest] / [has_mut],
[is_reference_scrutinee] / [has_await] / [has_question_mark] /
[has_macro] / [has_clone] on the masked scrutinee; host effects via
run's check callback):
- codex_core_body_let_else_destructure_semantics.ml (870): core 145
  (test-file 92; core/tools 136, core/unified_exec 9).
- codex_mcp_body_let_else_destructure_semantics.ml (405): codex-mcp 66
  (test-file 48).
- codex_rmcp_client_body_let_else_destructure_semantics.ml (243):
  rmcp-client 37 (test-file 16).
- codex_tools_body_let_else_destructure_semantics.ml (518): remaining
  crates 88 (test-file 64; code-mode-runtime 44, code-mode-host 16,
  code-mode 9, tools 7, shell-command 4, ext/goal 2, file-search 2,
  git-utils 2, apply-patch 1, file-system 1).
Recount after this round: remaining let-else bindings absent 0 of 336
(the let-else lens is closed); body primary-lens remaining 54,630 of
64,250 registered by lens (let 17,477, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return 0, break 0,
continue 0, [?] 5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer from round 30. Note
the macro remainder still contains the assert-family occurrences
already bodied as test assertion steps in earlier rounds, not
subtracted, since this census registers occurrences, not renamed-body
equivalence; likewise the inner [let]/[match]/[.await]/[?] and other
occurrences inside these 336 binding texts stay in their own lens
remainders. Sampled let-else decisions (config handler
[ToolPayload::Function] expected-function-arguments rejection,
parent-socket [McpServerTransportConfig::Stdio] env extraction,
git-utils [owner, repo, ..] slice arity) match the bodied texts and the
corresponding production surfaces; no production deviation found this
round. ococ overlap: OCaml has no Rust let-else surface (its refutable
bindings go through [match] and exceptions); registered only, no
replacement. Selftest +8 checks added (1,687 total).


Completeness deepening round 47 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, Arc::new let
bindings 547 round 46, 55,456 remaining); this round bodies the next
coherent family, the remaining conversion-constructor let bindings
[let <pat> = <Path>::from..(<args>);] -- the initializer-head partition
of the [let] primary lens where the bound value is produced by a
[from]-family associated constructor, so the binding site is where one
representation is converted into the bound type -- 490 occurrences.
Masked census as in round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts; 636 files,
hashless raw strings masked as raw strings as corrected in round 42),
reproducing round 30's [matches!] 703, [while] 117, [loop] 101,
[.await] 6,995, [break] 135, [continue] 304, unsafe blocks 48 and [if]
4,867 exactly as census checks ([let] recounts 21,815, [?] 5,797 and
[match] 1,504, each a few off the registered figure, so registered
figures are kept for the lens arithmetic). A conversion-constructor
let occurrence is a [let] statement (not an [if let] / [while let] /
let-chain head) whose initializer head is [<Path>::from..(] with
constructor name [from] or [from_<suffix>]: 674 in all, of which 184
were already bodied under their pattern in rounds 40-46 (chiefly the
type-ascribed [let config: McpServerConfig = serde_json::from_value(..)]
bindings of round 43); this round bodies the remaining 490 and no
occurrence is deducted twice. Patterns: plain identifier 415, [mut]
identifier 71, tuple 3, struct-pattern 1; no discard, type-ascribed or
let-else form remains in the family. Constructor families: named domain
[from_<suffix>] 166, plain [From::from] 161 (HashMap::from 62,
BTreeMap::from 45, PathBuf forms 8, OsString::from 8, usize::from 4),
path constructors 48 (PathUri::from_host_native_path 30, from_abs_path
9, from_absolute_path 7), [from_utf8] 40 (String::from_utf8 36,
std::str::from_utf8 4), duration units 34 (from_secs 20, from_millis
13, from_nanos 1), serde_json deserialisation 26 (from_value 18,
from_slice 4, from_str 4), [from_utf8_lossy] 15; 117 distinct heads
over 95 type paths. Arguments (masked): array literal 121 (the
map-from-array entries), expression 105, bare path 82, reference 70,
call 44, macro 25, numeric 19, string/byte literal 13, struct literal
10, parenthesised 1. Postfix after the constructor call: none 325,
method chain 57, [.expect(..)] 39, [?] 39, [.unwrap()] 25,
[?]-then-chain 3, arithmetic 2. Initializers: 54 contain a macro
invocation, 41 a [.clone()], 83 a [?] try operator, 14 an [.await]
suspension. Binding names are led by [properties] 32, [cwd] 25, [env]
18 and [original] 13. Test-file 287, production-file 203; 17 of 18
crates carry any: core/tools 177, rmcp-client 72, codex-mcp 58,
shell-command 49, apply-patch 30, tools 20, core/unified_exec 19,
git-utils 16, exec-server-protocol 13, code-mode 11, code-mode-host 9,
code-mode-protocol 4, code-mode-runtime 4, ext/goal 3, file-search 2,
file-system 2, execpolicy 1; file-watcher none. Contexts (what
immediately precedes the binding): after [;] 346, block head after [{]
109, after [}] 35. Terminators: plain [;] 490. Bodies: 272
single-line, spans total 1,961 lines, longest 75 (a HashMap::from
server table). Verbatim full-text presence in prior body text
(OCaml-escaped, whitespace-normalised): 1 of 490 already present inside
earlier bodies and re-bodied here so the cluster denominator closes.
This round bodies all 490 semantic 1:1 (source, line, end_line,
pattern_kind, ctor_kind, context, terminator, binding text verbatim
with whitespace outside string literals collapsed and comments
dropped, since collapsing would let a line comment swallow the
following code; shared core
codex_body_let_from_conversion_semantics.ml (624) derives [pattern],
[binding_name], [initializer_text], [head_path] / [ctor_name] /
[ctor_kind] (agreeing with every registry [ctor_kind]),
[argument_text] / [argument_kind], [postfix_text] / [postfix_kind],
[is_mutable], [has_await] / [has_question_mark] / [has_macro] /
[has_clone] on the masked initializer; host effects via run's check
callback):
- codex_core_body_let_from_conversion_semantics.ml (1,230): core 196
  (test-file 127; core/tools 177, core/unified_exec 19).
- codex_mcp_body_let_from_conversion_semantics.ml (373): codex-mcp 58
  (test-file 44).
- codex_rmcp_client_body_let_from_conversion_semantics.ml (395):
  rmcp-client 72 (test-file 37).
- codex_tools_body_let_from_conversion_semantics.ml (880): remaining
  crates 164 (test-file 79; shell-command 49, apply-patch 30, tools 20,
  git-utils 16, exec-server-protocol 13, code-mode 11, code-mode-host
  9, code-mode-protocol 4, code-mode-runtime 4, ext/goal 3, file-search
  2, file-system 2, execpolicy 1).
Recount after this round: remaining conversion-constructor
[let <pat> = <Path>::from..(..)] absent 0 of 490; body primary-lens
remaining 54,966 of 64,250 registered by lens (let 17,813 including
the 334 other-pattern let-else bindings, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return 0, break 0,
continue 0, [?] 5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer from round 30. Note
the macro remainder still contains the assert-family occurrences
already bodied as test assertion steps in earlier rounds, not
subtracted, since this census registers occurrences, not renamed-body
equivalence; likewise the inner [let]/[match]/[.await]/[?] and other
occurrences inside these 490 binding texts stay in their own lens
remainders. Sampled conversion decisions (apply-patch runtime
[String::from_utf8_lossy(&stdout).into_owned()] output capture,
code-mode-runtime [Duration::from_millis(yield_time_ms)] yield timeout
with grace saturating-add, code-mode-host serde_json::from_slice
[map_err] invalid code-mode tool output JSON wording, HashMap::from
tool-spec [properties] tables, PathUri::from_host_native_path
absolute-path expectation) match the bodied texts and the
corresponding production surfaces; no production deviation found this
round. ococ overlap: OCaml conversions are plain functions with no
[From] trait, [from_utf8] error type or [::from..] constructor
convention to transcribe; registered only, no replacement. Selftest
+8 checks added (1,679 total).


Completeness deepening round 46 (2026-12-25, tools line): body-level
surface opened in round 30 (primary-lens total 64,250, predicate macros
769 bodied round 30, anyhow error macros 391 round 31, panic macros 509
round 32, runtime macros 553 round 33, loop-transfer keywords 439 round
34, [async move] blocks 417 round 35, success-constructor returns 463
round 36, empty returns 541 round 37, error-constructor returns 619
round 38, plain-value returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482 round 40, let-match
bindings 532 round 41, let conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, discard-pattern let bindings
453 round 44, struct-literal let bindings 534 round 45, 56,003
remaining); this round bodies the next coherent family, the remaining
shared-ownership constructor let bindings [let <name> =
Arc::new(<inner>);] -- the initializer-head partition of the [let]
primary lens where the bound value is moved into a fresh atomically
reference-counted allocation, so the binding site is where shared
ownership of that value begins -- 547 occurrences. Masked census as in
round 30 (string/comment/char-literal masked for detection, original
text kept for verbatim excerpts; 636 files, hashless raw strings masked
as raw strings as corrected in round 42), reproducing round 30's
[matches!] 703, [while] 117, [loop] 101, [.await] 6,995, [break] 135,
[continue] 304 and unsafe blocks 48 exactly as census checks ([let]
recounts 21,815, [?] 5,797 and [match] 1,504, each a few off the
registered figure, so registered figures are kept for the lens
arithmetic). An Arc::new let occurrence is a [let] statement (not an [if
let] / [while let] / let-chain head) whose initializer head is
[Arc::new(]: 561 in all, of which 14 were already bodied under their
pattern in rounds 40-45; this round bodies the remaining 547 and no
occurrence is deducted twice. Patterns: plain identifier 546, [mut]
identifier 1; no destructuring, discard, type-ascribed or let-else form
remains in the family. Inner values (what is moved into the Arc): call
181, sync-primitive constructor 154 (AtomicUsize::new 41, Mutex::new 41,
Notify::new 35, AtomicBool::new 12, tokio::sync::Mutex::new 6,
tokio::sync::Notify::new 5, std::sync::Mutex::new 3, OnceLock::new 3,
Barrier::new 3, Semaphore::new 2, RwLock forms 2,
tokio::sync::OnceCell::new 1), bare path 140 (an already-built value
moved in: [turn] 58, [session] 35, [manager] 20), struct literal 58,
closure 5 (all [move]), method call 5, macro 2, array literal 1,
parenthesised tuple 1. Call heads are led by FileWatcher::noop 16,
RecordingDelegate::default 15, ReleasableToolDelegate::default 11 and
RecordingHttpClient::default 8. Binding names are led by [turn] 58,
[session] 36, [delegate] 32, [client] 23, [manager] 23 and [watcher] 21.
9 bindings cast the result ([as Arc<dyn CoreToolRuntime>]), 17 nest
another [Arc::new] inside the inner value. Initializers: 26 contain a
macro invocation, 40 a [.clone()], 24 an [.await] suspension, 19 a [?]
try operator. Test-file 449, production-file 98; 13 of 18 crates carry
any: core/tools 162, codex-mcp 143, rmcp-client 91, code-mode-host 39,
code-mode-runtime 32, file-watcher 23, core/unified_exec 15, file-search
15, code-mode 13, git-utils 6, ext/goal 5, tools 2, code-mode-protocol
1; apply-patch, exec-server-protocol, execpolicy, file-system and shell-
command none. Contexts (what immediately precedes the binding): after
[;] 443, block head after [{] 91, after [}] 13. Terminators: plain [;]
547. Bodies: 433 single-line, spans total 1,288 lines, longest 26.
Verbatim full-text presence in prior body text (OCaml-escaped,
whitespace-normalised): 9 of 547 already present inside earlier bodies
and re-bodied here so the cluster denominator closes. This round bodies
all 547 semantic 1:1 (source, line, end_line, pattern_kind, inner_kind,
context, terminator, binding text verbatim with whitespace outside
string literals collapsed and comments dropped, since collapsing would
let a line comment swallow the following code; shared core
codex_body_let_arc_new_semantics.ml (566) derives [pattern],
[binding_name], [initializer_text], [inner_text] / [inner_head] /
[inner_kind] (agreeing with every registry [inner_kind]), [postfix_text]
/ [has_dyn_cast], [is_mutable], [has_nested_arc_new] / [has_await] /
[has_question_mark] / [has_macro] / [has_clone] / [has_move_closure] on
the masked initializer; host effects via run's check callback):
- codex_core_body_let_arc_new_semantics.ml (811): core 177 (test-file
  134; core/tools 162, core/unified_exec 15).
- codex_mcp_body_let_arc_new_semantics.ml (732): codex-mcp 143 (test-
  file 120).
- codex_rmcp_client_body_let_arc_new_semantics.ml (452): rmcp-client 91
  (test-file 78).
- codex_tools_body_let_arc_new_semantics.ml (627): remaining crates 136
  (test-file 117; code-mode-host 39, code-mode-runtime 32, file-watcher
  23, file-search 15, code-mode 13, git-utils 6, ext/goal 5, tools 2,
  code-mode-protocol 1).
Recount after this round: remaining Arc::new [let <name> = Arc::new(..)]
absent 0 of 547; body primary-lens remaining 55,456 of 64,250 registered
by lens (let 18,303 including the 334 other-pattern let-else bindings,
macro 11,181, if 4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned expression-statement layer from
round 30. Note the macro remainder still contains the assert-family
occurrences already bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers occurrences, not renamed-
body equivalence; likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 547 binding texts stay in their own lens
remainders. Sampled construction decisions (transport cached client
wrapped then downgraded into the cache, runtime connections
[Arc::new(Box::pin(McpConnectionSet::new(..)))] keeping startup off the
caller's future, failure-handler [move] closure upgrading a Weak
session, [Arc<dyn CoreToolRuntime>] handler casts, watchdog [(Mutex,
Condvar)] pair) match the bodied texts and the corresponding production
surfaces; no production deviation found this round, and the
sandbox/authorization fix ad5509ab was not touched. ococ overlap: OCaml
values are already heap-allocated and shared by reference, the GC
replaces the strong count, and there is no Arc/Weak distinction or [dyn]
cast at a binding site; registered only, no replacement. Selftest +8
checks added (1,671 total).


Completeness deepening round 45 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, plain-value
returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482
round 40, let-match bindings 532 round 41, let
conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43,
discard-pattern let bindings 453 round 44, 56,537
remaining); this round bodies the next coherent
family, the remaining struct-literal let bindings
[let <name> = <Path> { <fields> };] -- the
initializer-head partition of the [let] primary lens
where the bound value is constructed field by field
in place, so the statement fixes the whole
record/variant shape at the binding site -- 534
occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636 files,
hashless raw strings masked as raw strings as
corrected in round 42), reproducing round 30's
[matches!] 703, [while] 117, [loop] 101, [.await]
6,995, [?] 5,795, [break] 135, [continue] 304,
unsafe blocks 48 and [let] 21,822 exactly as census
checks ([if] recounts 4,868, [match] 1,504 and the
macro total 13,406 over 70 distinct paths after the
3 [macro_rules!] definitions, each a few over the
registered figure, so registered figures are kept
for the lens arithmetic).  A struct-literal let
occurrence is a [let] statement (not an [if let] /
[while let] / let-chain head) whose initializer head
is a struct or struct-variant literal path
[<Path> { .. }] (one turbofish [Buffer::<8> { .. }]),
keyword heads ([loop]/[async]/[unsafe] blocks)
excluded: 537 in all, of which 3 were already bodied
under their pattern in rounds 43-44 (the type-ascribed
[let mut output: Buffer = Buffer { .. }] and the
discard guards [let _pending_request =
ElicitationRequestGuard { .. }] / [let _lease =
CredentialLease { .. }]); this round bodies the
remaining 534 and no occurrence is deducted twice.
Patterns: plain identifier 493, [mut] identifier 41;
no destructuring, discard, type-ascribed or let-else
form remains in the family.  Heads: plain path 396,
qualified path 128, [Self] 9, turbofish 1, over 244
distinct paths (ToolPayload::Function 20, ToolCall
16, ToolCallSource::CodeMode 14, ResponsesApiTool
14, ExecCommandToolOutput 11, ToolInvocation 11,
StoredOAuthTokens 11, ToolDefinition 10, Self 9,
HostApprovalKey 9, ApplyGitRequest 9).  Fields:
2,401 top-level entries (named-value 2,098,
shorthand 239, spread [..] 64; 120 bindings use
shorthand, 64 use a spread, 49 are single-field, the
widest 20 fields); 6 bindings chain a postfix call
after the literal ([.to_response_item(..)],
[.code_mode_result(..)], [.handle(..).await],
[.deserialize(..)?],
[.refresh_if_needed().await.expect_err(..)]).
Initializers: 127 contain a macro invocation, 113 a
[.clone()], 19 a [?] try operator, 5 an [.await]
suspension.  Test-file 315, production-file 219; 17
of 18 crates carry any: core/tools 229, codex-mcp
60, rmcp-client 50, core/unified_exec 33, tools 28,
code-mode-runtime 24, code-mode 24,
exec-server-protocol 20, code-mode-host 17,
git-utils 15, code-mode-protocol 10, file-watcher 7,
apply-patch 6, file-search 5, ext/goal 4, execpolicy
1, shell-command 1; file-system none.  Contexts
(what immediately precedes the binding): after [;]
373, block head after [{] 145, after [}] 16.
Terminators: plain [;] 533, the try operator [?;]
1.  Bodies: 6 single-line, spans total 4,590 lines,
longest 36.  Verbatim full-text presence in prior
body text (OCaml-escaped, whitespace-normalised): 1
of 534 already present inside earlier bodies and
re-bodied here so the cluster denominator closes.
This round bodies all 534 semantic 1:1 (source,
line, end_line, pattern_kind, head_kind, context,
terminator, binding text verbatim with whitespace
outside string literals collapsed and comments
dropped, since collapsing would let a line comment
swallow the following code; shared core
codex_body_let_struct_literal_semantics.ml (690)
derives [pattern], [binding_name],
[initializer_text], [struct_path] / [struct_name] /
[head_kind] (agreeing with every registry
[head_kind]), [field_entries] / [field_names] /
[field_count] / [named_count] / [shorthand_count] /
[spread_count] / [has_spread] / [has_postfix_chain],
[is_mutable], [has_await] / [has_question_mark] /
[has_macro] / [has_clone] on the masked initializer;
host effects via run's check callback):
- codex_core_handlers_body_let_struct_literal_
  semantics.ml (589): core/tools handlers 72
  (test-file 28).
- codex_core_body_let_struct_literal_semantics.ml
  (1,461): remaining core 190 (test-file 123;
  core/tools 157, core/unified_exec 33).
- codex_mcp_body_let_struct_literal_semantics.ml
  (473): codex-mcp 60 (test-file 42).
- codex_rmcp_client_body_let_struct_literal_
  semantics.ml (358): rmcp-client 50 (test-file 27).
- codex_tools_body_let_struct_literal_semantics.ml
  (1,149): remaining crates 162 (test-file 95; tools
  28, code-mode-runtime 24, code-mode 24,
  exec-server-protocol 20, code-mode-host 17,
  git-utils 15, code-mode-protocol 10, file-watcher
  7, apply-patch 6, file-search 5, ext/goal 4,
  execpolicy 1, shell-command 1).
Recount after this round: remaining struct-literal
[let <name> = <Path> { .. }] absent 0 of 534; body
primary-lens remaining 56,003 of 64,250 registered
by lens (let 18,850 including the 334 other-pattern
let-else bindings, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return
0, break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from round
30.  Note the macro remainder still contains the
assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted,
since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/
[match]/[.await]/[?] and other occurrences inside
these 534 binding texts stay in their own lens
remainders.  Sampled construction decisions
(apply-patch [GetMetadataOptions { follow_symlinks:
false }] invocation options, [ExecToolCallOutput {
exit_code: 1, ..Default::default() }] failure output,
[ExecToolCallOutput { exit_code: -1, .., timed_out:
false }] async-watcher failure, [ApplyGitRequest]
revert/preflight combinations, [StoredOAuthTokens]
issuer carried from the previous credentials,
[ResponsesApiTool] strict/defer_loading spec fields)
match the bodied texts and the corresponding
production surfaces; no production deviation found
this round.  ococ overlap: OCaml record construction
[{ field = value; .. }] has no struct-update spread
(the functional update [{ base with .. }] copies
rather than partially moves) and no struct-variant
literal; registered only, no replacement.  Selftest
+8 checks added (1,663 total).

Completeness deepening round 44 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, plain-value
returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482
round 40, let-match bindings 532 round 41, let
conditional/block bindings 514 round 42,
type-ascribed let bindings 457 round 43, 56,990
remaining); this round bodies the next coherent
family, the remaining discard-pattern let bindings
[let _ = <initializer>;] / [let _<name> =
<initializer>;] -- the partition of the [let]
primary lens where the pattern binds nothing usable,
so the statement's point is the initializer's effect
and the value's drop timing (immediate for [_],
scope-end for [_<name>], the RAII-guard hold) -- 453
occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636 files,
hashless raw strings masked as raw strings as
corrected in round 42), reproducing round 30's
[matches!] 703, [while] 117, [loop] 101, [.await]
6,995, [?] 5,795, [break] 135, [continue] 304,
unsafe blocks 48 and [let] 21,822 exactly as census
checks ([if] recounts 4,868, [match] 1,504 and the
macro total 13,406 over 70 distinct paths after the
3 [macro_rules!] definitions, each a few over the
registered figure, so registered figures are kept
for the lens arithmetic).  A discard-pattern let
occurrence is a [let] statement (not an [if let] /
[while let] / let-chain head, not a let-else, not
type-ascribed) whose pattern is [_] or an
underscore-prefixed identifier (optionally [mut]):
458 in all, of which 5 were already bodied under
their right-hand-side head in rounds 41-42
([match]-headed 2, [if]-headed 2, block-headed 1);
this round bodies the remaining 453 and no
occurrence is deducted twice.  Patterns: bare [_]
228, underscore identifier 225 (one [mut],
[let mut _queued_registration = None;]).  The split
carries the semantics: all 92 channel-send
initializers sit under a bare [_] (the ignored
[Result] of a send to a possibly-closed receiver),
while 138 underscore bindings are named for a held
guard/permit/lock/env/home/registration/cancel.
Initializers by head form: method call 258, function
call 156, plain path 15, field access 12, macro 3,
reference 3, tuple/paren 2, struct literal 2,
literal 1, deref 1; 114 contain an [.await]
suspension, 66 a [?] try operator, 8 a macro
invocation, 33 a [.clone()].  Test-file 205,
production-file 248; 15 of 18 crates carry any:
rmcp-client 153, core/tools 61, code-mode-runtime
52, code-mode-host 38, codex-mcp 38,
core/unified_exec 27, git-utils 22, file-watcher
18, ext/goal 15, code-mode 10, file-search 10,
shell-command 4, apply-patch 2, file-system 2,
code-mode-protocol 1; tools, exec-server-protocol
and execpolicy none.  Contexts (what immediately
precedes the binding): after [;] 229, block head
after [{] 200, after [}] 22, after an attribute 2.
Terminators: plain [;] 388, the try operator [?;]
65.  Bodies: 334 single-line, spans total 994
lines, longest 44.  Verbatim full-text presence in
prior body text (OCaml-escaped,
whitespace-normalised): 54 of 453 already present
inside earlier bodies and re-bodied here so the
cluster denominator closes.  This round bodies all
453 semantic 1:1 (source, line, end_line,
pattern_kind, init_kind, context, terminator,
binding text verbatim with whitespace outside string
literals collapsed and comments dropped, since
collapsing would let a line comment swallow the
following code; shared core
codex_body_let_discard_semantics.ml (533) derives
[pattern], [binding_name], [initializer_text],
[drop_timing] ([immediate] / [scope-end]),
[init_kind] (agreeing with every registry
[init_kind]), [is_mutable], [is_guard_like_name],
[has_await] / [has_question_mark] / [has_macro] /
[has_send] / [has_clone] on the masked initializer;
host effects via run's check callback):
- codex_core_body_let_discard_semantics.ml (517):
  core/tools + core/unified_exec 88 (test-file 45).
- codex_mcp_body_let_discard_semantics.ml (273):
  codex-mcp 38 (test-file 10).
- codex_rmcp_client_body_let_discard_semantics.ml
  (881): rmcp-client 153 (test-file 85).
- codex_tools_body_let_discard_semantics.ml (1023):
  remaining crates 174 (test-file 65;
  code-mode-runtime 52, code-mode-host 38, git-utils
  22, file-watcher 18, ext/goal 15, code-mode 10,
  file-search 10, shell-command 4, apply-patch 2,
  file-system 2, code-mode-protocol 1).
Recount after this round: remaining discard-pattern
[let _ = ..] / [let _<name> = ..] absent 0 of 453;
body primary-lens remaining 56,537 of 64,250
registered by lens (let 19,384 including the 334
other-pattern let-else bindings, macro 11,181, if
4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 0, break 0, continue 0, [?] 5,795,
[.await] 6,995, async block 302, closure approx
5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence;
likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 453 binding texts
stay in their own lens remainders.  Sampled discard
decisions (code-mode-host delegate/request/control
[_permit] scope holds, [AbsolutePathBufGuard] held
across [parse_arguments], file-system streaming
write discarding its arguments and returning
Unsupported without consuming the input, ext/goal
ignoring the [record_token_usage] result) match the
bodied texts and the corresponding production
surfaces; no production deviation found this round.
ococ overlap: OCaml spells the immediate form
[let _ = ..] / [ignore (..)] and the held form
[let _name = ..], but has no deterministic drop, so
a held guard needs an explicit release or
[Fun.protect] where Rust drops at scope end;
registered only, no replacement.  Selftest +8 checks
added (1,655 total).

Completeness deepening round 43 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, plain-value
returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482
round 40, let-match bindings 532 round 41, let
conditional/block bindings 514 round 42, 57,447
remaining); this round bodies the next coherent
family, the remaining type-ascribed let bindings
[let <pattern>: <type> = <initializer>;] -- the
explicit-type partition of the [let] primary lens,
where the annotation fixes the bound type and
drives coercion, generic instantiation and
deserialization target selection -- 457
occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636
files, hashless raw strings masked as raw strings
as corrected in round 42), reproducing round 30's
[matches!] 703, [while] 117, [loop] 101, [.await]
6,995, [?] 5,795, [break] 135, [continue] 304,
unsafe blocks 48 and [let] 21,822 exactly as census
checks ([if] recounts 4,868, [match] 1,504 and the
macro total 13,406 over 70 distinct paths after the
3 [macro_rules!] definitions, each a few over the
registered figure, so registered figures are kept
for the lens arithmetic).  A type-ascribed let
occurrence is a [let] statement (not an [if let] /
[while let] / let-chain head) whose pattern carries
a top-level [: <type>] ascription before the
top-level [=]: 485 in all, of which 28 were already
bodied under their right-hand-side head in rounds
41-42 ([match]-headed 14, [if]-headed 12,
block-headed 2); no type-ascribed let-else binding
and no deferred-initialization [let x: T;] form
exists, so this round bodies the remaining 457 and
no occurrence is deducted twice.  Patterns: plain
identifier 372, [mut] identifier 83, tuple
destructuring 1, slice destructuring 1.  Ascribed
types by head: named struct/enum 184, collection
103, JSON value ([Value]/[JsonObject]) 97,
[Option]/[Result] 25, [dyn] trait object 16,
reference 8, smart pointer 8, scalar/string/path
8, array 7, tuple 1; 166 carry generic arguments,
56 a qualified path, 41 an inference placeholder
[_].  Test-file 268, production-file 189; 17 of 18
crates carry any: rmcp-client 160, core/tools 112,
codex-mcp 40, shell-command 30, git-utils 25,
exec-server-protocol 19, code-mode-runtime 18,
tools 9, apply-patch 8, core/unified_exec 7,
execpolicy 7, code-mode-protocol 5, code-mode-host
4, file-search 4, file-watcher 4, ext/goal 3,
code-mode 2; file-system none.  Contexts (what
immediately precedes the binding): after [;] 251,
block head after [{] 153, after [}] 33, after an
attribute 19, file head 1.  Terminators: plain [;]
367, the try operator [?;] 90.  Initializers: 102
contain a macro invocation, 101 a [?] try operator,
73 a [.collect()] whose container/element type the
ascription selects, 14 an [.await] suspension.
Bodies: 216 single-line, spans total 1,510 lines,
longest 35.  Verbatim full-text presence in prior
body text (OCaml-escaped, whitespace-normalised):
4 of 457 already present inside earlier bodies and
re-bodied here so the cluster denominator closes.
This round bodies all 457 semantic 1:1 (source,
line, end_line, pattern_kind, type_kind, context,
terminator, binding text verbatim with whitespace
outside string literals collapsed and comments
dropped, since collapsing would let a line comment
swallow the following code; shared core
codex_body_let_typed_semantics.ml (535) derives
[pattern], [type_ascription], [initializer_text],
[type_head] / [type_category] (agreeing with every
registry [type_kind]), [is_mutable],
[has_placeholder_type], [has_await] /
[has_question_mark] / [has_macro] / [has_collect]
on the masked initializer; host effects via run's
check callback):
- codex_core_body_let_typed_semantics.ml (776):
  core/tools + core/unified_exec 119 (test-file 71).
- codex_mcp_body_let_typed_semantics.ml (335):
  codex-mcp 40 (test-file 31).
- codex_rmcp_client_body_let_typed_semantics.ml
  (1137): rmcp-client 160 (test-file 137).
- codex_tools_body_let_typed_semantics.ml (905):
  remaining crates 138 (test-file 29;
  shell-command 30, git-utils 25,
  exec-server-protocol 19, code-mode-runtime 18,
  tools 9, apply-patch 8, execpolicy 7,
  code-mode-protocol 5, code-mode-host 4,
  file-search 4, file-watcher 4, ext/goal 3,
  code-mode 2).
Recount after this round: remaining type-ascribed
[let <pattern>: <type> = ..] absent 0 of 457; body
primary-lens remaining 56,990 of 64,250 registered
by lens (let 19,837 including the 334 other-pattern
let-else bindings, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return
0, break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from round
30.  Note the macro remainder still contains the
assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted,
since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/
[match]/[.await]/[?] and other occurrences inside
these 457 binding texts stay in their own lens
remainders.  Sampled ascription decisions
(apply-patch [&[String]] slice coercion from
[&chunk.old_lines], [Vec<&str>] collect of patch
lines, [BTreeMap<_, _>] sorted-properties collect,
single-element [[block]: [Object; 1]] mcp-result
destructuring, [McpServerConfig] from_value target
over [json!]) match the bodied texts and the
corresponding production surfaces; no production
deviation found this round.  ococ overlap: OCaml
spells this [let (x : t) = ..] with the annotation
inside the pattern parentheses and has no [dyn]
trait-object or [_] placeholder surface in this
position; registered only, no replacement.
Selftest +8 checks added (1,647 total).

Completeness deepening round 42 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, plain-value
returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482
round 40, let-match bindings 532 round 41, 57,961
remaining); this round bodies the next coherent
family, the let conditional/block bindings
[let <pattern> = if <condition> { .. } else { .. };]
and [let <pattern> = { .. };] -- the block-headed
value-selection partition of the [let] primary lens,
where the bound value is produced by a conditional
expression or a bare block (the [match]-headed
sibling was bodied in round 41) -- 514 occurrences
(if-headed 440, block-headed 74).  Masked census as
in round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts;
636 files), with one masking correction: a hashless
raw string [r".."] (and [br".."]) is now masked as a
raw string instead of an escaped string, which had
let one [r"C:\"] in execpolicy tests swallow the
following code.  Census checks reproduce round 30's
[matches!] 703, [while] 117, [loop] 101, [.await]
6,995, [?] 5,795, [break] 135, [continue] 304 and
unsafe blocks 48 exactly, and [let] recounts 21,822,
exactly the registered figure (round 41's mask had
it one under); the same correction moves [if] to
4,868, [return] to 2,198, [match] to 1,504 and the
macro total to 13,406 over 70 distinct paths after
the 3 [macro_rules!] definitions, each a few over
the registered figure, so registered figures are
kept for the lens arithmetic.  A let conditional/
block occurrence is a [let] statement whose
right-hand side head is the [if] keyword or an
opening brace, whatever the pattern: plain
identifier 442, tuple destructuring 41, [mut]
identifier 16, type-ascribed identifier 14, struct
destructuring 1; no constructor-pattern
([Some]/[Ok]/[Err]) occurrence exists, so this
family does not overlap the let-else family bodied
in round 40, and its right-hand side head differs
from round 41's [match], so no occurrence is
deducted twice.  Every if-headed occurrence carries
an [else] (a value-producing [if] must), 53 open
with an [if let] condition (let-chains included),
42 [else if] links join the chains: two-branch
410, three-branch 25, four-branch 3, five-branch 1,
ten-branch 1, plus the 74 single block bodies.
Test-file 132, production-file 382; 17 of 18 crates
carry any: core/tools 146, rmcp-client 134,
codex-mcp 73, shell-command 36, code-mode-runtime
31, core/unified_exec 29, git-utils 15,
code-mode-host 13, ext/goal 9, code-mode-protocol
8, code-mode 7, file-watcher 4, apply-patch 3,
exec-server-protocol 2, file-search 2, execpolicy
1, file-system 1; tools none.  Contexts (what
immediately precedes the binding): after [;] 339,
block head after [{] 121, after [}] 45, after a
[#[cfg(..)]] attribute 9.  What follows the
conditional/block: plain [;] 504, a method chain
([.unwrap_or_else(..)], [.ok_or_else(..)] and kin)
8, the try operator [?;] 2.  Conditions: 7 contain
an [.await] suspension, 2 a [?] try operator; 11
occurrences nest inside another such binding's
branches and are counted as their own occurrences,
as the census counts them.  Bodies: 23 single-line,
spans total 6,214 lines, longest 112.  Verbatim
full-text presence in prior body text
(OCaml-escaped, whitespace-normalised): 30 of 514
already present inside earlier bodies and re-bodied
here so the cluster denominator closes.  This round
bodies all 514 semantic 1:1 (source, line, end_line,
kind, pattern_kind, context, terminator, binding
text verbatim with whitespace outside string
literals collapsed and comments dropped, since
collapsing would let a line comment swallow the
following code; shared core
codex_body_let_conditional_semantics.ml (626)
derives [pattern], [condition],
[first_branch_block], [suffix], [branch_count],
[else_if_count], [has_else], [is_if_let],
[is_mutable] / [is_typed], [has_await] /
[has_question_mark] on the condition, trying each
candidate then-brace and accepting only a parse
whose then/else chain plus suffix reaches the
statement end; host effects via run's check
callback):
- codex_core_body_let_conditional_semantics.ml
  (1754): core/tools + core/unified_exec 175
  (test-file 23).
- codex_mcp_body_let_conditional_semantics.ml (830):
  codex-mcp 73 (test-file 8).
- codex_rmcp_client_body_let_conditional_semantics.ml
  (1153): rmcp-client 134 (test-file 68).
- codex_tools_body_let_conditional_semantics.ml
  (1276): remaining crates 132 (test-file 33;
  shell-command 36, code-mode-runtime 31, git-utils
  15, code-mode-host 13, ext/goal 9,
  code-mode-protocol 8, code-mode 7, file-watcher 4,
  apply-patch 3, exec-server-protocol 2, file-search
  2, execpolicy 1, file-system 1).
Recount after this round: [let <pattern> = if ..]
and [let <pattern> = { .. }] absent 0 of 514; body
primary-lens remaining 57,447 of 64,250 registered
by lens (let 20,294 including the 334 other-pattern
let-else bindings, macro 11,181, if 4,867, match
1,502, for-loop 1,233, while 117, loop 101, return
0, break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from round
30.  Note the macro remainder still contains the
assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted,
since this census registers occurrences, not
renamed-body equivalence; likewise the inner [let]/
[if]/[.await]/[?] and other occurrences inside
these 514 binding texts stay in their own lens
remainders.  Sampled let-conditional decisions
(plugin plural/separator/ending provenance note,
brokered zsh [-lc] -> [-lfc] flag, incremental-tools
[true]/[false] label) match the bodied texts and
the corresponding production surfaces; no
production deviation found this round.  ococ
overlap: OCaml spells the conditional [let .. = if
.. then .. else ..] with no branch braces and the
block [let .. = begin .. end], and has no [if let]
condition form; registered only, no replacement.
Selftest +8 checks added (1,639 total).

Completeness deepening round 41 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, plain-value
returns 575 round 39 closing the [return] lens,
Option/Result constructor let-else bindings 482
round 40, 58,493 remaining); this round bodies the
next coherent family, the let-match bindings
[let <pattern> = match <scrutinee> { <arms> };] --
the value-selection partition of the [let] primary
lens, where the bound value is produced by
exhaustively matching a scrutinee -- 532
occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636
files), reproducing round 30's [matches!] 703,
[while] 117, [loop] 101, [.await] 6,995, [?] 5,795,
[if] 4,867, [break] 135, [continue] 304, unsafe
blocks 48, the [return] total 2,197 and the macro
total 13,403 over 70 distinct paths exactly as
census checks ([let] recounts 21,821, one under the
registered 21,822, and [match] 1,503, one over the
registered 1,502; registered figures kept for the
lens arithmetic).  A let-match occurrence is a
[let] statement whose right-hand side head is the
[match] keyword, whatever the pattern: plain
identifier 424, tuple destructuring 72, [mut]
identifier 22, type-ascribed identifier 12, struct
destructuring 2; no constructor-pattern
([Some]/[Ok]/[Err]) let-match exists outside the
let-else family bodied in round 40, so the two
families do not overlap and no occurrence is
deducted twice.  Test-file 74, production-file 458;
16 of 18 crates carry any: rmcp-client 146,
core/tools 142, codex-mcp 80, code-mode-runtime 28,
shell-command 24, code-mode 18, apply-patch 17,
ext/goal 15, git-utils 12, core/unified_exec 11,
code-mode-protocol 10, code-mode-host 9, file-search
8, tools 6, execpolicy 5, file-system 1;
file-watcher and exec-server-protocol none.
Contexts (what immediately precedes the binding):
after [;] 307, block head after [{] 170, after [}]
51, after a [#[cfg(..)]] attribute 4.  What follows
the match block: plain [;] 525, a method chain
([.unwrap_or_else(..)], [.filter(..)], [.ok_or] and
kin) 6, the try operator [?;] 1.  Arms: 1,373 in
all (two-arm 338, three-arm 118, four-arm 44,
five-arm 19, six-arm 7, one-arm 3, seven-arm 2,
thirteen-arm 1), 65 bindings carry a plain [_]
wildcard arm at the top level; 13 occurrences nest
inside another let-match binding's arms and are
counted as their own occurrences, as the census
counts them.  Scrutinees: 36 contain an [.await]
suspension (one is itself an [async] block handed
to [.or_cancel(..).await], whose braces are not the
match body), 15 a [?] try operator.  Bodies: none
single-line, spans total 6,769 lines, longest 201.
Verbatim full-text presence in prior body text
(OCaml-escaped, whitespace-normalised): 39 of 532
already present inside earlier bodies and re-bodied
here so the cluster denominator closes.  This round
bodies all 532 semantic 1:1 (source, line, end_line,
kind, context, terminator, binding text verbatim
with whitespace outside string literals collapsed
and comments dropped, since collapsing would let a
line comment swallow the following code; shared core
codex_body_let_match_semantics.ml (535) derives
[pattern], [scrutinee], [match_block], [suffix],
[arm_count], [has_wildcard_arm], [is_mutable] /
[is_typed], [has_await] / [has_question_mark] on the
scrutinee; host effects via run's check callback):
- codex_core_body_let_match_semantics.ml (1631):
  core/tools + core/unified_exec 153 (test-file 11).
- codex_mcp_body_let_match_semantics.ml (733):
  codex-mcp 80 (test-file 6).
- codex_rmcp_client_body_let_match_semantics.ml
  (1475): rmcp-client 146 (test-file 41).
- codex_tools_body_let_match_semantics.ml (1252):
  remaining crates 153 (test-file 16;
  code-mode-runtime 28, shell-command 24, code-mode
  18, apply-patch 17, ext/goal 15, git-utils 12,
  code-mode-protocol 10, code-mode-host 9,
  file-search 8, tools 6, execpolicy 5,
  file-system 1).
Recount after this round: [let <pattern> = match
..] absent 0 of 532; body primary-lens remaining
57,961 of 64,250 registered by lens (let 20,808
including the 334 other-pattern let-else bindings,
macro 11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 0, break 0, continue 0,
[?] 5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence;
likewise the inner [let]/[match]/[.await]/[?] and
other occurrences inside these 532 binding texts
stay in their own lens remainders.  Sampled
let-match decisions (file-search cwd fallback to
current_dir, execpolicy missing decision defaults to
Allow, parent-socket array-or-single entries,
approvals review-id unwrap_or_else fallback) match
the bodied texts and the corresponding production
surfaces; no production deviation found this round.
ococ overlap: OCaml spells this [let .. = match ..
with] and checks exhaustiveness with different
surface (guards are [when], no [mut]/type-ascription
in the same positions); registered only, no
replacement.  Selftest +8 checks added (1,631
total).

Completeness deepening round 40 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, plain-value
returns 575 round 39 closing the [return] lens,
58,975 remaining); this round bodies the next
coherent family, the Option/Result constructor
let-else bindings [let Some/Ok/Err(..) = <expr> else
{ <diverge> };] -- the unwrap-or-diverge partition
of the let-else subset lens inside the [let] primary
lens -- 482 occurrences.  Masked census as in round
30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts;
636 files), reproducing round 30's [matches!] 703,
[while] 117, [loop] 101, [.await] 6,995, [?] 5,795,
[if] 4,867, [break] 135, [continue] 304, unsafe
blocks 48 and the [return] total 2,197 exactly as
census checks ([let] recounts 21,821, one under the
registered 21,822, and [match] 1,503, one over the
registered 1,502; registered figures kept for the
lens arithmetic).  The full let-else recount is 816,
well over round 30's approx 643 subset estimate:
condition-position lets ([if let]/[while let] and
let-chains after [&&]/[||]) and block-scrutinee lets
([let x = if .. else ..], whose [else] belongs to
the [if]) are excluded, leaving true let-else
statements only.  Of the 816, the constructor
partition bodied here is 482 ([Some] 397, [Ok] 43,
[Err] 42); the remaining 334 other-pattern let-else
bindings (other constructor 185, struct 113, slice
27, tuple 9) stay in the [let] remainder.  Test-file
82, production-file 400; all 18 crates carry any:
core/tools 116, rmcp-client 83, codex-mcp 70,
code-mode-runtime 36, ext/goal 33, shell-command 32,
git-utils 28, code-mode-host 24, tools 14, code-mode
13, file-watcher 12, core/unified_exec 7, apply-patch
3, execpolicy 3, file-search 3, code-mode-protocol
2, exec-server-protocol 2, file-system 1.  Contexts
(what immediately precedes the binding): after [;]
226, block head after [{] 181, after [}] 75.
Terminator [;] throughout.  Else-block
first-statement divergence heads: [return] 276,
panic macro 65, [continue] 59, [bail!] 20, [break]
9, [throw_*] 5, other statement sequences that still
diverge by their end 48.  Scrutinees: 62 contain an
[.await] suspension, 19 a [?] try operator.  Bodies:
6 single-line.  Verbatim full-text presence in prior
body text: 16 of 482 already present inside earlier
bodies and re-bodied here so the cluster denominator
closes.  This round bodies all 482 semantic 1:1
(source, line, end_line, kind, context, terminator,
binding text verbatim (line comments in 8
occurrences dropped, since whitespace collapsing
would let them swallow the following code); shared
core
codex_body_let_else_semantics.ml (432) derives
[pattern], [scrutinee], [else_block],
[missing_variant] ([None]/[Err]/[Ok] complementary
variant), [divergence], [has_await] /
[has_question_mark] on the scrutinee; host effects
via run's check callback):
- codex_core_body_let_else_semantics.ml (584):
  core/tools + core/unified_exec 123 (test-file 35).
- codex_mcp_body_let_else_semantics.ml (746):
  codex-mcp + rmcp-client 153 (test-file 21).
- codex_tools_body_let_else_semantics.ml (943):
  remaining crates 206 (test-file 26;
  code-mode-runtime 36, ext/goal 33, shell-command
  32, git-utils 28, code-mode-host 24, tools 14,
  code-mode 13, file-watcher 12, apply-patch 3,
  execpolicy 3, file-search 3, code-mode-protocol 2,
  exec-server-protocol 2, file-system 1).
Recount after this round: [let Some/Ok/Err(..) ..
else] absent 0 of 482; body primary-lens remaining
58,493 of 64,250 registered by lens (let 21,340
including the 334 other-pattern let-else bindings,
macro 11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 0, break 0, continue 0,
[?] 5,795, [.await] 6,995, async block 302, closure
approx 5,012, unsafe block 48), plus the secondary
expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence.
Sampled let-else decisions (allows_resource_link
None returns false, apply-patch workdir fallback to
start, goal live-thread await skip, network-approval
commit-permit denial) already match production
bodies; no production deviation found this round.
ococ overlap: ococ is OCaml with no Rust let-else
surface (its refutable bindings go through [match]
and exceptions); registered only, no replacement.
Selftest +8 checks added (1,623 total).

Completeness deepening round 39 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
error-constructor returns 619 round 38, 59,549
remaining); this round bodies the next coherent
family, the plain-value early returns
[return <expr>] -- the last partition of the
abrupt-transfer [return] lens, closing it to zero --
575 occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636
files), reproducing round 30's [matches!] 703,
[while] 117, [loop] 101, [.await] 6,995, [?] 5,795
and rounds 36-38's [return Ok] 372 (370 plain + 2
turbofish) / [return Some(] 91 / [return None] 277 /
bare [return] 264 / [return Err(..)] 619 sub-counts
exactly as census checks; the recount finds 575
plain-value returns, one more than the 574 the
registered lens arithmetic carried (return total
2,198 recounted vs 2,197 registered), and all 575
are bodied here so the denominator closes by
recount, not by the registered figure.  Test-file
47, production-file 528; 17 of 18 crates carry any:
rmcp-client 122, core/tools 111, shell-command 81,
codex-mcp 76, code-mode-protocol 46,
core/unified_exec 25, code-mode-runtime 23,
git-utils 20, tools 18, apply-patch 12,
code-mode-host 11, code-mode 8, file-watcher 8,
file-search 6, ext/goal 3, file-system 3,
execpolicy 2; exec-server-protocol none.  Contexts
(what immediately precedes the return): block head
after [{] 448, after [;] 65, match/select arm after
[=>] 41, after [}] 21.  Terminators: [;] 532,
match-arm [,] 41, enclosing [}] 2 (let-else guards
in code-mode grpc_session/mod.rs:234 and codex-mcp
tools.rs:86).  Payload forms: call/method
expression 241, boolean literal 163 ([false] 116,
[true] 47 -- the guard-decision half of this
family), plain identifier 49, path/field 41, struct
literal 22, tuple/parenthesised 21, macro
invocation 18, control expression ([if]/[match]) 8,
integer literal 6 (the apply-patch standalone exit
codes), string literal 4, other 2 ([*decision],
[remaining / 2]).  Bodies: 496 single-line, 3
contain a [?] try operator, 38 contain an [.await]
suspension inside the payload.  Verbatim full-text
presence in prior body text: 154 of 575 already
present inside earlier bodies and re-bodied here so
the cluster denominator closes.  This round bodies
all 575 semantic 1:1 (source, line, end_line, kind,
context, terminator, return text verbatim; shared
core codex_body_value_return_semantics.ml (424)
derives [payload], [payload_form], [bool_value],
[caller_observes] value throughout,
[has_question_mark] / [has_await]; host effects via
run's check callback):
- codex_core_body_value_return_semantics.ml (483):
  core/tools + core/unified_exec 136.
- codex_mcp_body_value_return_semantics.ml (697):
  codex-mcp + rmcp-client 198.
- codex_tools_body_value_return_semantics.ml
  (800): remaining crates 241 (shell-command 81,
  code-mode-protocol 46, code-mode-runtime 23,
  git-utils 20, tools 18, apply-patch 12,
  code-mode-host 11, code-mode 8, file-watcher 8,
  file-search 6, ext/goal 3, file-system 3,
  execpolicy 2).
Recount after this round: plain-value [return
<expr>] absent 0 of 575 and the whole [return] lens
absent 0 of 2,198 recounted; body primary-lens
remaining 58,975 of 64,250 registered by lens (let
21,822, macro 11,181, if 4,867, match 1,502,
for-loop 1,233, while 117, loop 101, return 0,
break 0, continue 0, [?] 5,795, [.await] 6,995,
async block 302, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses and
the unpartitioned expression-statement layer from
round 30.  The remaining figure is the registered
59,549 less the registered return remainder 574;
the one extra recounted occurrence was bodied
without inflating the registered denominator, so
the lens closes at zero either way.  Note the macro
remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this
census registers occurrences, not renamed-body
equivalence.  Sampled value-return decisions
(allows_resource_link let-else false and catalog
link-id trim, apply-patch standalone exit codes
1/2, registry reserved-external-name false,
network-approval deny reason) already match
production bodies; no production deviation found
this round.  ococ overlap: ococ is OCaml with no
Rust [return] keyword surface; registered only, no
replacement.  Selftest +8 checks added (1,615
total).

Completeness deepening round 38 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, empty returns 541 round 37,
60,168 remaining); this round bodies the next
coherent family, the error-constructor early returns
[return Err(..)] -- the failure half of the
abrupt-transfer [return] lens (2,197), completing
the constructor/empty partition of rounds 36-37 and
leaving only the 574 plain-value returns -- 619
occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636
files), reproducing round 30's [matches!] 703,
[while] 117, [loop] 101, unsafe blocks 48,
[.await] 6,995, [?] 5,795, the async-block total
719 and [return] 2,197, and rounds 36-37's
[return Ok(] 370 / [return Some(] 91 / [return
None] 277 / [return;] 245 sub-counts exactly as
census checks (the 2 further [Ok] carry a turbofish
and no [Err] does).  Test-file 35, production-file
584; 16 of 18 crates carry any: rmcp-client 161,
core/tools 155, codex-mcp 60, code-mode-runtime
53, code-mode 39, code-mode-host 35, apply-patch
26, core/unified_exec 26, shell-command 23,
execpolicy 13, git-utils 7, tools 7,
code-mode-protocol 6, ext/goal 5,
exec-server-protocol 2, file-system 1; file-search
and file-watcher none.  Contexts (what immediately
precedes the return): block head after [{] 500,
after [;] 62, match/select arm after [=>] 45,
after [}] 12.  Terminators: [;] 574, match-arm
[,] 45.  15 carry a chained [.context(..)] (7) or
[.with_context(..)] (8) anyhow context suffix on
the [Err(..)] result, all in codex-mcp/rmcp-client,
and the registry text includes the full chained
return expression.  Payload forms (the constructor
argument): constructor call 214, call/method
expression 130, string literal 88 (mostly
["..".to_string()]), macro invocation 67
([format!] 40, [anyhow!] 24, [anyhow::anyhow!] 2,
[concat!] 1), path/field 51, plain identifier 48,
struct literal 19, unit [()] 2.  Bodies: 320
single-line, none contains a [?] try operator, 4
contain an [.await] (all core/tools registry.rs
[fail_before_execution(..).await] arms).  Verbatim
full-text presence in prior body text: 69 of 619
already present inside earlier bodies and re-bodied
here so the cluster denominator closes.  This round
bodies all 619 semantic 1:1 (source, line,
end_line, kind, context, terminator, return text
verbatim; shared core
codex_body_error_return_semantics.ml (451) derives
[payload], [context_chain], [payload_form],
[caller_observes] error throughout,
[has_question_mark] / [has_await] /
[has_context_chain]; host effects via run's check
callback):
- codex_core_body_error_return_semantics.ml (730):
  core/tools + core/unified_exec 181 (test-file 5).
- codex_mcp_body_error_return_semantics.ml (869):
  codex-mcp + rmcp-client 221 (test-file 30; all 15
  context chains).
- codex_tools_body_error_return_semantics.ml
  (833): remaining crates 217 (test-file 0;
  code-mode-runtime 53, code-mode 39,
  code-mode-host 35, apply-patch 26, shell-command
  23, execpolicy 13, git-utils 7, tools 7,
  code-mode-protocol 6, ext/goal 5,
  exec-server-protocol 2, file-system 1).
Recount after this round: [return Err(..)] absent 0
of 619; body primary-lens remaining 59,549 of
64,250 registered by lens (let 21,822, macro
11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 574, break 0,
continue 0, [?] 5,795, [.await] 6,995, async block
302, closure approx 5,012, unsafe block 48), plus
the secondary expression lenses and the
unpartitioned expression-statement layer from round
30.  Note the macro remainder still contains the
assert-family occurrences already bodied as test
assertion steps in earlier rounds, not subtracted,
since this census registers occurrences, not
renamed-body equivalence.  Sampled error-return
decisions (registry fail_before_execution await
arms, elicitation delivery-context chain,
code-mode-host frame-limit macro rejection,
unified_exec stdin denied-read rejection) already
match production bodies.  ococ overlap: ococ is
OCaml with no Rust [Result::Err]
constructor-return surface; registered only, no
replacement.  Selftest +8 checks added (1,607
total).

Completeness deepening round 37 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, success-constructor
returns 463 round 36, 60,709 remaining); this round
bodies the next coherent family, the empty early
returns [return None] and bare [return] -- the
no-payload half of the abrupt-transfer [return] lens,
the [return Err(..)] (619) and plain-value returns
staying their own remainder -- 541 occurrences (None
277, bare 264).  Round 36 registered bare as
[return;] 245; the further 19 bare returns terminated
by a match-arm [,] (18) or the enclosing [}] (1) sat
in its plain-value remainder and are bodied here so
the bare denominator closes.  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts;
636 files), reproducing round 30's [matches!] 703,
[while] 117, [loop] 101, unsafe blocks 48, [.await]
6,995, [?] 5,795 and the async-block total 719, and
round 36's [return None] 277 / [return;] 245
sub-counts exactly as census checks.  Test-file 8
(all bare; every [None] is production),
production-file 533; 16 of 18 crates carry any:
core/tools 114, codex-mcp 79, git-utils 66,
shell-command 61, ext/goal 49, code-mode-runtime 46,
rmcp-client 42, code-mode 22, tools 16,
core/unified_exec 15, file-watcher 15, code-mode-host
5, file-search 4, code-mode-protocol 4, apply-patch
2, exec-server-protocol 1; execpolicy and file-system
none.  Contexts (what immediately precedes the
return): block head after [{] 421, after [;] 80,
match/select arm after [=>] 35, after [}] 5.
Terminators: [;] 505 (None 260, bare 245), match-arm
[,] 35 (None 17, bare 18), enclosing [}] 1 (bare,
code-mode-runtime ui/failures.rs:79).  Every
occurrence is single-line with no payload expression.
Verbatim full-text presence in prior body text: all
541 already present inside earlier bodies (the short
[return None]/[return] texts occur trivially) and
re-bodied here so the cluster denominator closes.
This round bodies all 541 semantic 1:1 (source, line,
end_line, kind, context, terminator, return text
verbatim; shared core
codex_body_empty_return_semantics.ml (155) derives
[caller_observes] absent/unit, [has_payload] false
throughout and [exits_immediately]; host effects via
run's check callback):
- codex_core_body_empty_return_semantics.ml (410):
  core/tools + core/unified_exec 129 (None 55, bare
  74, test-file 4).
- codex_mcp_body_empty_return_semantics.ml (385):
  codex-mcp + rmcp-client 121 (None 77, bare 44,
  test-file 1).
- codex_tools_body_empty_return_semantics.ml (900):
  remaining crates 291 (None 145, bare 146, test-file
  3; git-utils 66, shell-command 61, ext/goal 49,
  code-mode-runtime 46, code-mode 22, tools 16,
  file-watcher 15, code-mode-host 5, file-search 4,
  code-mode-protocol 4, apply-patch 2,
  exec-server-protocol 1).
Recount after this round: [return None]/bare
[return] absent 0 of 541; body primary-lens
remaining 60,168 of 64,250 registered by lens (let
21,822, macro 11,181, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 1,193, break 0,
continue 0, [?] 5,795, [.await] 6,995, async block
302, closure approx 5,012, unsafe block 48), plus the
secondary expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence.
Production deviation found and fixed: code-mode-runtime
callbacks.rs tool_callback's exit_requested bare
return (line 47) fires before the enabled_tools
lookup, so an exit() during input serialization drops
the call silently even when tool_index is out of
range -- codex_code_mode_v8 dispatch_tool_call checked
the range first and threw "tool callback data is out
of range"; the exit check now precedes the range
check.  Sampled empty-return decisions (auth
elicitation is_error/is_auth_failure/connector-id
absent guards, git canonicalize remote-url None
guards, goal record_tool_outcome empty-turn reset
before the bare return, file-watcher
refresh_excluded_event_roots empty-roots return)
already match production bodies.  ococ overlap: ococ
is OCaml with no Rust [Option::None]/unit
early-return surface; registered only, no
replacement.  Selftest +8 checks added (1,599 total).

Completeness deepening round 36 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, [async
move] blocks 417 round 35, 61,172 remaining); this
round bodies the next coherent family, the
success-constructor early returns [return Ok(..)]
and [return Some(..)] -- the success/present half of
the abrupt-transfer [return] lens (2,197), the
[return Err(..)] (619), [return None] (277), bare
[return;] (245) and plain-value returns staying
their own remainder -- 463 occurrences (Ok 372, Some
91).  Masked census as in round 30 (string/comment/
char-literal masked for detection, original text
kept for verbatim excerpts; 636 files), reproducing
round 30's [matches!] 703, the 70 distinct macro
paths, the async-block total 719, [while] 117,
[loop] 101, unsafe blocks 48, [return] 2,197,
[.await] 6,995 and [?] 5,795 exactly as census
checks.  Test-file 51 (all [Ok]; every [Some] is
production), production-file 412; all 18 crates
carry any: rmcp-client 151, codex-mcp 70, core/tools
48, shell-command 41, apply-patch 29,
code-mode-runtime 24, ext/goal 24, code-mode 21,
git-utils 17, code-mode-host 9, core/unified_exec 8,
execpolicy 6, file-watcher 4, code-mode-protocol 3,
exec-server-protocol 3, file-search 3, file-system
1, tools 1.  Contexts (what immediately precedes the
return): block head after [{] 306, after [;] 94,
match/select arm after [=>] 41, after [}] 22.
Terminators: [;] 422, match-arm [,] 41; no return is
terminated by the enclosing [}].  Payload forms:
plain identifier 150, unit [()] 139, call/method
expression 62, constructor call 59, struct literal
28, path/field 21, string literal 2, other 2
([Some(124)], [Some(*process_id)]); 2 carry a
turbofish (both test-file).  Bodies: 406
single-line, 4 contain a [?] try operator, 4 an
[.await], 6 a [format!], 8 a [json!] and 6 a closure
bar.  Verbatim full-text presence in prior body
text: 222 of 463 already present inside earlier
bodies (mostly the short [return Ok(())]/[return
Ok(x)] forms) and re-bodied here so the cluster
denominator closes.  This round bodies all 463
semantic 1:1 (source, line, end_line, kind, context,
terminator, return text verbatim with whitespace
outside string literals collapsed; shared core
codex_body_success_return_semantics.ml (395) derives
[payload] (turbofish-aware), [payload_form],
[is_unit_payload]/[has_turbofish]/
[has_question_mark]/[has_await] over the masked
text; host effects via run's check callback):
- codex_core_body_success_return_semantics.ml (214):
  core/tools + core/unified_exec 56 (test-file 2).
- codex_mcp_body_success_return_semantics.ml (764):
  codex-mcp + rmcp-client 221 (test-file 38).
- codex_tools_body_success_return_semantics.ml
  (605): remaining crates 186 (test-file 11;
  shell-command 41, apply-patch 29,
  code-mode-runtime 24, ext/goal 24, code-mode 21,
  git-utils 17, code-mode-host 9, execpolicy 6,
  file-watcher 4, code-mode-protocol 3,
  exec-server-protocol 3, file-search 3, file-system
  1, tools 1).
Recount after this round: [return Ok]/[return Some]
absent 0 of 463; body primary-lens remaining 60,709
of 64,250 registered by lens (let 21,822, macro
11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 1,734, break 0, continue
0, [?] 5,795, [.await] 6,995, async block 302,
closure approx 5,012, unsafe block 48), plus the
secondary expression lenses and the unpartitioned
expression-statement layer from round 30.  Note the
macro remainder still contains the assert-family
occurrences already bodied as test assertion steps
in earlier rounds, not subtracted, since this census
registers occurrences, not renamed-body equivalence.
Production deviation found and fixed:
ema_account.rs account_configuration_issue's two
[return Some(..)] points (lines 104/110) fire only
for a missing login owner with matching provenance
issuer or OIDC hint (sign-in-again), resp. a
provenance issuer differing only by trailing slashes
(align-issuers), with no token data, an owner
present, an unrelated issuer or no provenance all
returning None -- codex_rmcp_ema_auth_body
account_configuration_issue collapsed this to
issuer-matches/trailing-slash-only booleans, which
returned sign-in-again for unrelated issuers and
None for the missing-owner matching case; it now
takes has_token_data/has_login_owner/
provenance_issuer/idp_issuer/oidc_issuer_hint and
follows the upstream order.  Sampled success-return
decisions (elicitation strict-auto-review decline
arm, oauth missing-store [return Ok(false)],
code-mode CallbackAdmission::Rejected reasons,
auth-status LoggedOut(Reauthentication)) already
match production bodies.  ococ overlap: ococ is
OCaml with no Rust [Result]/[Option]
constructor-return surface; registered only, no
replacement.  Selftest +9 checks added (1,591 total,
green 1591/1591).

Completeness deepening round 35 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, loop-transfer keywords 439 round 34, 61,589
remaining); this round bodies the next coherent
family, the [async move] blocks -- the move-capture
half of the async-block lens (719), the plain
[async] blocks (302) staying their own remainder --
417 occurrences.  Masked census as in round 30
(string/comment/char-literal masked for detection,
original text kept for verbatim excerpts; 636
files), reproducing round 30's [matches!] 703, the
70 distinct macro paths and the async-block total
719 (417 move + 302 plain) exactly as census
checks.  Test-file 196, production-file 221; 12 of
18 crates carry any: rmcp-client 124, codex-mcp 91,
core/tools 58, code-mode-host 35,
code-mode-runtime 24, git-utils 24,
core/unified_exec 20, code-mode 19, ext/goal 12,
file-system 6, code-mode-protocol 3, file-watcher
1; apply-patch, exec-server-protocol, execpolicy,
file-search, shell-command and tools none.
Contexts (what immediately precedes the block):
[Box::pin(] 109, [tokio::spawn(] 108, tail position
after [;] 97, closure body 40, bound by [=] 23,
[spawn(] 19, argument after [,] 8, block head 5,
[push(] 3, [AssertUnwindSafe(] 2,
[Ok(]/[spawn_on(]/[Some(] 1 each.  Suffixes (what
immediately follows): [)] 275, [}] 64, [.boxed()]
48, [;] 13, [,] 11, [.instrument(..)] 3,
[.map(..)] 3; no block is immediately [.await]ed --
every one is handed off (spawned, pinned, boxed,
returned or bound) before it runs.  Bodies: 343
contain an [.await] (539 in all), 74 a [return],
111 a [?] (try operator or [?Sized] bound), 36 nest
a further async block (40 in all); 55 single-line.
Verbatim full-text presence in prior body text: 7
of 417 already present inside earlier bodies and
re-bodied here so the cluster denominator closes.
This round bodies all 417 semantic 1:1 (source,
line, end_line, context, suffix, block text
verbatim with whitespace outside string literals
collapsed, line comments keeping their terminating
newline; shared core
codex_body_async_move_block_semantics.ml (408)
derives [call_target]/[disposition]
(spawned 128, pinned 109, boxed 48, tail 66,
closure 40, bound 14, argument 8, call 4),
[await_count]/[has_return]/[has_question_mark]/
[nested_async_count] over the masked body; host
effects via run's check callback):
- codex_core_body_async_move_block_semantics.ml
  (910): core/tools + core/unified_exec 78
  (test-file 23).
- codex_mcp_body_async_move_block_semantics.ml
  (1,722): codex-mcp + rmcp-client 215
  (test-file 114).
- codex_tools_body_async_move_block_semantics.ml
  (876): remaining crates 124 (test-file 59;
  code-mode-host 35, code-mode-runtime 24,
  git-utils 24, code-mode 19, ext/goal 12,
  file-system 6, code-mode-protocol 3,
  file-watcher 1).
Recount after this round: [async move] blocks
absent 0 of 417; body primary-lens remaining
61,172 of 64,250 registered by lens (let 21,822,
macro 11,181, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 2,197, break 0,
continue 0, [?] 5,795, [.await] 6,995, async
block 302, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted, since this census registers
occurrences, not renamed-body equivalence.
Production deviation found and fixed: elicitation.rs
make_sender's [async move] body (line 501) answers a
user-verification elicitation whose route the host
did not enable with Cancel plus meta
UserVerificationReason::ApprovalUnavailable
.into_meta() ({"openai/userVerificationReason":
"approvalUnavailable"}) -- codex_guardian_elicitation
sender_decision returned the bare cancel_response
with meta None; approval_unavailable_cancel_response
now carries the reason meta.  Sampled async-move
decisions (eager-worker boxed client waits,
shutdown_before_retry spawn, git change-probe
closure) already match production bodies.  ococ
overlap: ococ is OCaml with no Rust [async move]
surface; registered only, no replacement.
Selftest +7 checks added (1,582 total; two runs
1581/1582 with a watcher timing check flaky under
parallel load, green 1582/1582 on rerun).

Completeness deepening round 34 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, runtime macros 553 round
33, 62,028 remaining); this round bodies the next
coherent family, the loop-transfer keywords
[break]/[continue] -- the whole abrupt-transfer
sub-lens for loops, [return] staying its own lens --
439 occurrences (break 135, continue 304), exactly
the round-30 census sub-counts.  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim excerpts;
636 files), reproducing round 30's [matches!] 703
and the 70 distinct macro paths exactly as census
checks.  Test-file 57, production-file 382; 13 of 18
crates carry any: shell-command 95, core/tools 77,
rmcp-client 62, git-utils 46, codex-mcp 42,
code-mode-runtime 34, core/unified_exec 31,
code-mode-host 16, tools 11, file-watcher 10,
apply-patch 7, code-mode-protocol 5, file-search 3;
code-mode, exec-server-protocol, execpolicy,
ext/goal and file-system none.  Forms: bare 402,
[break] with a value expression 35 ([continue]
never carries one), labelled 2 (both
[break 'history] in seen_ids.rs, the census's only
labelled loop); terminators [;] 388, match/select
arm [,] 48, block-end [}] 3.  Verbatim full-text
presence in prior body text: 412 of 439 already
present, but 402 of those are the bare keywords
themselves, present trivially, and re-bodied here
so the cluster denominator closes.  This round
bodies all 439 semantic 1:1 (source, line, kind,
transfer text verbatim with whitespace collapsed,
terminator excluded; shared core
codex_body_loop_transfer_semantics.ml derives
[label]/[value_expression]/[form],
[exits_loop]/[next_iteration]; host effects via
run's check callback):
- codex_core_body_loop_transfer_semantics.ml (139):
  core/tools + core/unified_exec 108 (break 36,
  continue 72, test-file 9).
- codex_mcp_body_loop_transfer_semantics.ml (136):
  codex-mcp + rmcp-client 104 (break 30, continue
  74, test-file 14).
- codex_tools_body_loop_transfer_semantics.ml
  (257): remaining crates 227 (break 69, continue
  158, test-file 34; shell-command 95, git-utils
  46, code-mode-runtime 34, code-mode-host 16,
  tools 11, file-watcher 10, apply-patch 7,
  code-mode-protocol 5, file-search 3).
Recount after this round: break/continue absent 0
of 439; body primary-lens remaining 61,589 of
64,250 registered by lens (let 21,822, macro
11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 2,197, break 0,
continue 0, [?] 5,795, [.await] 6,995, async
block 719, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted, since this census registers
occurrences, not renamed-body equivalence.
Production deviation found and fixed: rmcp-client
utils.rs build_default_headers [continue]-skips any
static/env header whose name fails
HeaderName::from_bytes (utils.rs:116,141) before
checking the value -- codex_mcp_http_client
default_headers only rejected the empty name, so
names with spaces/colons were inserted and sent;
Adapter.header_name_valid (RFC 7230 token) now
gates the insert, and the pure
build_default_headers is split out of
default_headers for the selftest.  Sampled transfer
decisions (seen_ids 'history budget break,
process_manager StopReason break values,
file-watcher channel-closed breaks) already match
production bodies.  ococ overlap: ococ is OCaml
with no Rust [break]/[continue] surface;
registered only, no replacement.  Selftest +7
checks added (1,575 total).

Completeness deepening round 33 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 round 31,
panic macros 509 round 32, 62,581 remaining); this
round bodies the next two coherent macro families
inside the macro lens -- the runtime macros: the
tracing observability macros (level events
[warn!]/[debug!]/[info!]/[error!]/[trace!] bare or
[tracing::]-qualified 206, span constructors
[info_span!]/[trace_span!] 23, [tracing::event!] 7,
[tracing::enabled!] 2; 238) and the async
coordination macros ([tokio::select!] 118 plus the
one crossbeam [select!], [tokio::join!] 29/
[try_join!] 5, [tokio::pin!]/[std::pin::pin!]/
[pin!] 69, [futures::pin_mut!] 3,
[futures::poll!]/[poll!] 90; 315), 553 in all.
The round-30 census registered tracing 229 (level
+ span) and select/join/pin 314 (excluding the
crossbeam [select!]); the 10 further occurrences
([event!] 7, [enabled!] 2, crossbeam [select!] 1)
sat in the census macro remainder, so the whole
553 subtracts from the macro lens.  Masked census
as in round 30 (string/comment/char-literal masked
for detection, original text kept for verbatim
excerpts; 636 files), reproducing round 30's
[matches!] 703 and the 70 distinct macro paths
exactly as census checks (13,406 raw invocations,
13,403 after the 3 [macro_rules!] definitions).
Test-file 211, production-file 342; 12 of 18
crates carry any: codex-mcp 159, rmcp-client 151,
core/tools 76, core/unified_exec 42,
code-mode-host 30, code-mode-runtime 29, ext/goal
23, code-mode 20, git-utils 16, file-watcher 5,
tools 1, file-search 1; apply-patch,
code-mode-protocol, exec-server-protocol,
execpolicy, file-system and shell-command none.
Forms: 229 of 238 tracing occurrences carry a
message/span-name string, 16 an explicit
[target:], 213 emit events, 23 create spans; 56
of 119 selects are [biased;], 270 select branches
in all.  Verbatim full-text presence in prior
body text (OCaml-escaped form): 92 of 553 already
present inside earlier bodies (mostly short
[futures::poll!(&mut x)] test steps) and re-bodied
here so the cluster denominator closes.  This
round bodies all 553 semantic 1:1 (source, line,
macro path, invocation text verbatim with
whitespace outside string literals collapsed;
shared core codex_body_runtime_macro_semantics.ml
derives kind/level/target/message_format/
field_names, [emits_event]/[creates_span],
[is_biased]/[branch_count], join
[argument_count]/[short_circuits_on_error] and
pin/poll [inner_expression]; host effects via
run's check callback):
- codex_core_body_runtime_macro_semantics.ml
  (268): core/tools + core/unified_exec 118
  (test-file 45).
- codex_mcp_body_runtime_macro_semantics.ml (577):
  codex-mcp + rmcp-client 310 (test-file 127).
- codex_tools_body_runtime_macro_semantics.ml
  (344): remaining crates 125 (test-file 39;
  code-mode-host 30, code-mode-runtime 29,
  ext/goal 23, code-mode 20, git-utils 16,
  file-watcher 5, tools 1, file-search 1).
Recount after this round: runtime macros absent 0
of 553; body primary-lens remaining 62,028 of
64,250 registered by lens (let 21,822, macro
11,181, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 2,197, break 135,
continue 304, [?] 5,795, [.await] 6,995, async
block 719, closure approx 5,012, unsafe block
48), plus the secondary expression lenses and the
unpartitioned expression-statement layer from
round 30.  Note the macro remainder still contains
the assert-family occurrences already bodied as
test assertion steps in earlier rounds, not
subtracted, since this census registers
occurrences, not renamed-body equivalence.
Production deviation found and fixed: four
codex_mcp_connection_set_semantics trace_event
sites passed the event message as the event name
and dropped the tracing level (and, for the
startup warning, the [codex_mcp_startup] target;
for the tool-call error, the [tool] field) --
tool_catalog.rs warn!(target: "codex_mcp_startup",
..., "MCP server unavailable"), trace!(...,
"omitting MCP server without an exact ready
client"), connection_manager.rs
tracing::error!(server, tool, "MCP tool call
failed during startup") and resources.rs
tracing::error!(server, "MCP resource operation
failed during startup") now emit level-first
trace_event with target/tool/message fields,
matching the sibling warn sites in the same
module.  Sampled runtime decisions (biased
initialized-client select, enabled!-guarded
startup readiness, info_span binding waits)
already match production bodies.  ococ overlap:
ococ is OCaml with no Rust tracing/tokio macro
surface; registered only, no replacement.
Selftest +7 checks added (1,568 total).

Completeness deepening round 32 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied round 30, anyhow error macros 391 bodied
round 31, 63,090 remaining); this round bodies the
next coherent macro family inside the macro lens --
the panic macros [panic!]/[unreachable!], 509
occurrences, exactly the round-30 census
panic-family sub-count (panic 463, unreachable 46;
[todo!]/[unimplemented!] none; no path-qualified
form; test-file 430, production-file 79; 14 of 18
crates carry any: core/tools 168, rmcp-client 105,
codex-mcp 89, code-mode-runtime 65, code-mode-host
29, code-mode 12, ext/goal 12, apply-patch 11,
core/unified_exec 9, tools 3, execpolicy 2,
git-utils 2, exec-server-protocol 1, file-search
1; file-system, file-watcher, code-mode-protocol
and shell-command none).  Masked census as in
round 30 (string/comment/char-literal masked for
detection, original text kept for verbatim
excerpts; 636 files), reproducing round 30's
[matches!] 703 exactly as a census check.  Forms:
message form (format string first) 497, empty
[unreachable!()] 12, [panic!()] none; only 2
occurrences carry a positional format argument,
the rest capture named variables; 149 occurrences
carry 156 format placeholders.  Verbatim full-text
presence in prior body text (OCaml-escaped form):
6 of 509 already present inside earlier bodies
and re-bodied here so the cluster denominator
closes.  This round bodies all 509 semantic 1:1
(source, line, kind, invocation text verbatim
with whitespace outside string literals
collapsed; shared core
codex_body_panic_macro_semantics.ml (294) derives
arguments/message_format/format_arguments/
placeholders, [render_message] positional/named
capture substitution and [panic_payload] std
payload text -- [unreachable!] prefixes "internal
error: entered unreachable code"; host effects
via run's check callback):
- codex_core_body_panic_macro_semantics.ml (199):
  core/tools + core/unified_exec 177 (panic 170,
  unreachable 7, test-file 154).
- codex_mcp_body_panic_macro_semantics.ml (216):
  codex-mcp + rmcp-client 194 (panic 169,
  unreachable 25, test-file 169).
- codex_tools_body_panic_macro_semantics.ml (163):
  remaining crates 138 (panic 124, unreachable 14,
  test-file 107; code-mode-runtime 65,
  code-mode-host 29, code-mode 12, ext/goal 12,
  apply-patch 11, tools 3, execpolicy 2, git-utils
  2, exec-server-protocol 1, file-search 1).
Recount after this round: panic/unreachable
absent 0 of 509; body primary-lens remaining
62,581 of 64,250 registered by lens (let 21,822,
macro 11,734, if 4,867, match 1,502, for-loop
1,233, while 117, loop 101, return 2,197, break
135, continue 304, [?] 5,795, [.await] 6,995,
async block 719, closure approx 5,012, unsafe
block 48), plus the secondary expression lenses
and the unpartitioned expression-statement layer
from round 30.  Note the macro remainder still
contains the assert-family occurrences already
bodied as test assertion steps in earlier rounds,
not subtracted, since this census registers
occurrences, not renamed-body equivalence.
Production deviation found and fixed: tools
tool_search.rs [ToolSearchEntry::tool_names]
unreachable!("search entries contain only
loadable tools") for ToolSearch/WebSearch specs --
codex_tool_search entry_tool_names silently
returned [] for those specs; now raises
Invalid_argument with the upstream message
verbatim, matching the sibling
entry_to_loadable_spec branch.  Sampled panic
decisions (spec_plan direct/deferred unreachable,
apply-patch expected-body panic) already match
production bodies.  ococ overlap: ococ is OCaml
with no Rust panic macro surface; registered
only, no replacement.  Selftest +7 checks added
(1,561 total).

Completeness deepening round 31 (2026-12-25, tools
line): body-level surface opened in round 30
(primary-lens total 64,250, predicate macros 769
bodied, 63,481 remaining); this round bodies the
next coherent macro family inside the macro lens --
the anyhow error-construction macros [bail!]/
[anyhow!]/[ensure!], 391 occurrences, exactly the
round-30 census sub-count (bail 161, anyhow 203,
ensure 27; path-qualified [anyhow::...] 172, bare
219; test-file 126; only 8 of 18 crates carry any:
rmcp-client 216, codex-mcp 121, code-mode-host 24,
ext/goal 22, core/tools 4, git-utils 2, apply-patch
1, file-search 1; the other 10 none).  Masked census
as in round 30 (string/comment/char-literal masked
for detection, original text kept for verbatim
excerpts; 636 files), reproducing round 30's
[matches!] 703 exactly as a census check.  Forms:
message form (format string first, second for
[ensure!]) 354, error-expression form wrapping an
existing error 37, [ensure!] with message 27 of 27;
94 occurrences carry 109 format placeholders.
Verbatim full-text presence in prior body text: 4 of
391 already present inside earlier bodies and
re-bodied here so the cluster denominator closes.
This round bodies all 391 semantic 1:1 (source,
line, kind, qualified flag, invocation text verbatim
with whitespace outside string literals collapsed;
shared core codex_body_error_macro_semantics.ml
(325) derives arguments/condition/message_format/
error_expression/format_arguments/placeholders,
[render_message] positional/named capture
substitution and [ensure_outcome] pass/bail; host
effects via run's check callback):
- codex_mcp_body_error_macro_semantics.ml (144):
  codex-mcp 121 (bail 29, anyhow 86, ensure 6,
  qualified 38, test-file 26).
- codex_rmcp_client_body_error_macro_semantics.ml
  (239): rmcp-client 216 (bail 109, anyhow 90,
  ensure 17, qualified 80, test-file 52).
- codex_tools_body_error_macro_semantics.ml (77):
  remaining crates 54 (bail 23, anyhow 27, ensure 4,
  all qualified, test-file 48; code-mode-host 24,
  ext/goal 22, core/tools 4, git-utils 2,
  apply-patch 1, file-search 1).
Recount after this round: bail/anyhow/ensure absent
0 of 391; body primary-lens remaining 63,090 of
64,250 registered by lens (let 21,822, macro
12,243, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 2,197, break 135,
continue 304, [?] 5,795, [.await] 6,995, async
block 719, closure approx 5,012, unsafe block 48),
plus the secondary expression lenses and the
unpartitioned expression-statement layer from round
30.  Production deviation found and fixed:
elicitation.rs ensure!(phase == Open, "elicitation
request router closed") -- codex_guardian_elicitation
register_pending returned the lock-poison message
"elicitation request router unavailable" for a
non-open phase; now returns "elicitation request
router closed" verbatim.  Sampled error decisions
(validate_tool_call unknown/disabled messages,
http_headers helper ensure with cfg!(windows)
wording, catalog-changed rejection, request_hook
protected-header/parameters ensures) already match
production bodies.  ococ overlap: ococ is OCaml with
no Rust anyhow macro surface; registered only, no
replacement.  Selftest +7 checks added (1,554 total).

Completeness deepening round 30 (2026-12-25, tools
line): declaration surface closed in round 29, so
this round opens the body-level surface and defines
its census.  Definition: masked census over the 18
owning crates (upstream 52baeae; string/comment/
char-literal masked for detection, original text
kept for verbatim excerpts; 636 files, 235,882
lines); a body occurrence is one masked-source
occurrence of a primary body lens -- let binding,
macro invocation, control-flow head
(if/match/for-loop/while/loop), abrupt transfer
(return/break/continue/[?]), async/closure head
([.await]/async block/closure), unsafe block.
Subset lenses (let mut, if-let, while-let, let-else,
individual macro families, move closures) register
inside their primary lens, not double-counted.
Primary total 64,250: let 21,822 (mut 2,851, if-let
1,036, while-let 56, let-else approx 643), macro
invocations 13,403 over 70 distinct paths (assert
family 5,997, vec 1,588, format 1,539, json 1,895,
matches 703, panic family 509, bail/anyhow/ensure
391, tracing 229, cfg 66, select/join/pin 314), if
4,867, match 1,502, for-loop 1,233, while 117, loop
101, return 2,197, break 135, continue 304, [?]
5,795, [.await] 6,995, async block 719, closure
approx 5,012, unsafe block 48.  Secondary
overlapping expression lenses registered, not in
the total: method calls 53,698, call expressions
113,138, semicolons 53,821, match arms 4,466,
line-start assignments 2,979, [.expect] 2,939,
[.unwrap] 1,213, [.clone] 3,628, [.to_string]
5,617; expression statements as a partitioned layer
remain the next census, not claimed.  First bodied
cluster: predicate macros [matches!]/[cfg!], the
boolean-decision macro surface, 769 occurrences
(matches 703, cfg 66 -- windows 44, unix 9,
target_os linux 9, macos 1, target_env musl 1, test
1, any(linux,macos) 1; negated 88; test-file 253;
guards 112, multi-arm or-patterns 166, [..] rest
147; 17 of 18 crates, file-system none).
Verbatim-prefix presence in prior body text:
matches 177 of 703, cfg 44 of 66 already present
inside earlier assertion/production bodies and
re-bodied here so the cluster denominator closes;
the rest absent/shallow.  This round bodies all 769
semantic 1:1 (source, line, kind, invocation text
verbatim with whitespace outside string literals
collapsed, negated flag; shared core
codex_body_predicate_macro_semantics.ml (332)
derives scrutinee/pattern/guard/alternatives/
has_rest and [eval_cfg] all/any/not evaluation;
host effects via run's check callback):
- codex_core_body_predicate_macro_semantics.ml
  (267): core/tools + core/unified_exec 243
  (matches 220, cfg 23, negated 32).
- codex_mcp_body_predicate_macro_semantics.ml (313):
  codex-mcp + rmcp-client 289 (matches 276, cfg 13,
  negated 33).
- codex_tools_body_predicate_macro_semantics.ml
  (261): remaining crates 237 (matches 207, cfg 30,
  negated 23; shell-command 71, code-mode-runtime
  57, code-mode-host 25, code-mode 19,
  exec-server-protocol 16, ext/goal 14, git-utils
  11, tools 9, apply-patch 7, code-mode-protocol 4,
  file-search 2, file-watcher 1, execpolicy 1).
Recount after this round: predicate macros absent 0
of 769; body primary-lens remaining 63,481 of
64,250 registered by lens (let 21,822, macro
12,634, if 4,867, match 1,502, for-loop 1,233,
while 117, loop 101, return 2,197, break 135,
continue 304, [?] 5,795, [.await] 6,995, async
block 719, closure approx 5,012, unsafe block 48;
assert-family macros already bodied as test
assertion steps in earlier rounds are inside the
macro remainder count, not subtracted, since this
census registers occurrences, not renamed-body
equivalence), plus the secondary expression lenses
and the unpartitioned expression-statement layer
above.  Production deviation found and fixed:
shell_spec.rs cfg!(windows) yield_time_ms
description -- codex_exec.ml carried only the
non-Windows wording; options now carry [cfg_windows]
(host-supplied compile-time predicate, default
false) and [yield_time_ms_description] selects the
upstream Windows text (10000-30000 ms) or the
non-Windows text (250-30000 ms) verbatim.  Sampled
matches decisions (approval Never, exec-requirement
NeedsHumanApproval, tool exposure Direct/
DeferredModelOnly, image detail Original) already
match production bodies.  ococ overlap: ococ is
OCaml with no Rust [matches!]/[cfg!] surface;
registered only, no replacement.  Selftest +7
checks added (1,547 total).

Completeness deepening round 29 (2026-12-25, tools
line): the attribute surface closed in round 28, so
this round bodies the largest remaining declaration
layer -- private [use] imports.  Masked census over
the 18 owning crates (string/comment/char-literal
masked; 636 files) finds 11,648 [use] statements:
pub 590, pub(crate) 94, pub(super) 4 (re-export
layer, closed earlier) and private 10,960,
reproducing the rough-grep denominator registered
since round 25.  Every private import is one
unbraced path (0 braced groups): plain 10,638, glob
167, alias 155 (24 [as _]); origins external 6,274
(169 distinct roots), crate 2,322, std 1,514,
super 808, self 29, type-path 13; 612 files carry
imports, 176 (source, statement) pairs repeat in
distinct scopes.  This round bodies all 10,960
semantic 1:1 (source, line, statement verbatim with
whitespace collapsed; shared core
codex_private_use_import_semantics.ml (141) derives
segments/root/leaf/alias/kind, [bound_name] -- None
for glob and [as _] -- and [origin]; host effects
via run's check callback):
- codex_core_tools_handler_private_use_import_semantics.ml
  (1,564): core/tools handlers subtree 1,542.
- codex_core_tools_private_use_import_semantics.ml
  (1,507): core/tools rest 1,485.
- codex_core_unified_exec_private_use_import_semantics.ml
  (424): core/unified_exec 402.
- codex_mcp_private_use_import_semantics.ml (1,511):
  codex-mcp 1,489.
- codex_rmcp_client_private_use_import_semantics.ml
  (1,908): rmcp-client src/ top-level 1,886.
- codex_rmcp_client_oauth_stdio_test_private_use_import_semantics.ml
  (1,213): rmcp-client nested src/ (oauth/, bin/,
  local_stdio_io/) plus tests/ 1,191.
- codex_code_mode_private_use_import_semantics.ml
  (1,529): code-mode x4 1,507.
- codex_tools_private_use_import_semantics.ml
  (1,480): remaining crates 1,458.
Recount after this round: private [use] imports
absent 0 of 10,960 across all 18 owning crates; the
registered declaration surface (named/fn/non-fn/
impl/module-declaration/re-export/attribute/use
layers) is closed.  Remaining, not yet censused or
claimed: body-level surface (let bindings, macro
invocations, expression statements).  ococ overlap:
ococ is OCaml with no Rust [use] surface (one [open]
in lib/); registered only, no replacement.  No
production deviation found in this layer (imports
are declarations; sampled leaves such as
canonicalize_command_for_approval and
GuardianNetworkAccessTrigger live under renamed
production bodies).  Selftest +6 checks added
(1,540 total, 1540/1540; first run 1539/1540 with
the pre-existing watch_missing timing check flaky
under parallel load, green on rerun; separate build
dir /tmp/occx-build-tools29 because the shared
_build was locked by another line, and the OCaml
toolchain disappeared mid-round in a runtime
restart and was restored via the cached-debs
restore script).

Completeness deepening round 28 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export/derive/serde/cfg/allow/expect/thiserror/
instrument layers are closed, so this round clears
#[cfg_attr(...)] and the next sibling-attribute
layer -- every remaining residual attribute path.
Masked census over the 18 owning crates (string/
comment/char-literal masked; 636 files) finds 4,837
attributes over 33 paths, reproducing every prior
denominator (derive 813, cfg 543, serde 467, path
220, allow 81, expect 45, error/from/source 97,
instrument 58); outside the test-marker layer
(test 1,136, tokio::test 1,172, test_case::test_case
91, test_case 20, closed in earlier rounds) the
residual is cfg_attr 15 (5 non-derive -- allow x2,
ignore, test_case::test_case, serde -- plus the 10
derive ones bodied in round 22, re-bodied here so
the cfg_attr denominator closes), default 21,
ignore 10, arg 10, traced_test 6 +
tracing_test::traced_test 1, serial 5, tokio::main
5, clap 4, must_use 3, track_caller 3, divan::bench
2, link 2, command 2, serde_as 2, should_panic 1,
starlark_module 1, recursion_limit 1 (the only
inner); owners fn 38, variant 21, field 16, struct
11, enum 5, extern block 2, inner 1; 59 source
files, no duplicate (source, header, owner) triples.
This round bodies all 94 semantic 1:1 (source,
header verbatim with whitespace outside string
literals collapsed, path, argument text verbatim,
ordered top-level argument keys, cfg_attr condition
and applied attribute, named string value where
carried -- must_use/ignore message, link/command
name, should_panic expected, serde_as conversion,
tokio::main flavor, recursion_limit -- owner kind
and owner declaration line verbatim with whitespace
collapsed, inner owning its file; [category]
classifies each path, [applies] evaluates cfg_attr
conditions under a caller-supplied leaf predicate as
rustc does, [runs_by_default]/[serial_group]/
[recursion_limit] are the test/compiler decisions;
host effects via run's check callback):
- codex_core_residual_attribute_semantics.ml (381):
  core/tools + core/unified_exec 10 (cfg_attr 4,
  default 3, must_use 2, tracing_test::traced_test 1).
- codex_mcp_residual_attribute_semantics.ml (313):
  codex-mcp 6 (default 5, should_panic 1).
- codex_rmcp_client_residual_attribute_semantics.ml
  (707): rmcp-client 32 (ignore 9, traced_test 6,
  serial 5, default 5, tokio::main 3, cfg_attr 2,
  link 2).
- codex_code_mode_residual_attribute_semantics.ml
  (508): code-mode x4 21 (cfg_attr 9, arg 4,
  default 4, serde_as 2, tokio::main 1, ignore 1;
  code-mode none).
- codex_tools_residual_attribute_semantics.ml (564):
  remaining crates 25 (arg 6, default 4, clap 4,
  track_caller 3, divan::bench 2, command 2,
  must_use/tokio::main/starlark_module/
  recursion_limit 1 each; shell-command/git-utils/
  file-watcher none).
Recount after this round: cfg_attr attributes absent
0 of 15 and residual attributes absent 0 of 79
across all 18 owning crates; the attribute surface
is closed outside the already-closed test-marker
layer.  Remaining declaration layer: private [use]
imports (~10,960 rough grep), the largest later
layer, not claimed.  ococ overlap: ococ has no
cfg_attr or residual-attribute surface; registered
only, no replacement.  No production deviation
found in this layer (sampled file-search CLI
defaults limit 64/threads 2/json+compute-indices
false, execpolicy CLI name codex-execpolicy and
check args, code-mode-host listen arg, must_use
guard messages, default variants Legacy -- all
already match production bodies).  Selftest +6
checks added (1,534 total).

Completeness deepening round 27 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export/derive/serde/cfg/allow/expect layers are
closed, so this round opens the next two
sibling-attribute layers -- thiserror
#[error]/#[from]/#[source] and tracing
#[instrument]/#[tracing::instrument].  Masked census
over the 18 owning crates (string/comment/char-literal
masked) finds 97 thiserror attributes (error 77,
from 12, source 8; 16 source files; 12 transparent,
5 with extra format args; owners variant 73,
field 20, struct 4) and 58 instrument attributes
(instrument 36, tracing::instrument 22; 24 source
files; all fn owners, all skip_all; levels trace 33,
info 13 explicit + 11 default, debug 1; 26 named,
4 err, 27 with fields / 73 field slots, 2 explicit
parent, 0 ret).  This round bodies all 155 semantic
1:1 (source, header verbatim with whitespace
collapsed, owner kind and owner declaration line
verbatim with whitespace collapsed; thiserror adds
kind, Display template unescaped or transparent
delegation and extra format arguments -- [render] is
the derived Display impl, [generates_from]/
[exposes_source] the From/Error::source surface;
instrument adds path, optional span name/level/
parent, skip_all/skip, ordered field names and
err/ret flags -- [effective_level]/[span_name] apply
the tracing defaults INFO/fn name; host effects via
run's check callback):
- codex_core_thiserror_semantics.ml (207): core 10
  (all error, unified_exec/errors.rs).
- codex_mcp_thiserror_semantics.ml (142): codex-mcp 2.
- codex_rmcp_client_thiserror_semantics.ml (469):
  rmcp-client 39 (error 29, from 5, source 5).
- codex_tools_thiserror_semantics.ml (525): remaining
  crates 46 (error 36, from 7, source 3; apply-patch,
  execpolicy, git-utils, tools).
- codex_core_instrument_semantics.ml (423): core 31
  (instrument 23, tracing::instrument 8).
- codex_mcp_instrument_semantics.ml (238): codex-mcp
  14 (instrument 10, tracing::instrument 4).
- codex_rmcp_client_instrument_semantics.ml (148):
  rmcp-client 6 (3 + 3).
- codex_code_mode_instrument_semantics.ml (162):
  code-mode x4 7 (all tracing::instrument;
  code-mode-protocol none).
Recount after this round: thiserror attributes absent
0 of 97, instrument attributes absent 0 of 58 across
all 18 owning crates.  Remaining attribute layer by
the same census: cfg_attr 5 non-derive (10 derive
ones bodied in round 22); private [use] imports
(~10,960 rough grep) remain the largest later layer
and are not claimed.  ococ overlap: ococ formats
errors ad hoc and has no tracing-instrument surface;
registered only, no replacement.  No production
deviation found in this layer (sampled Display
templates -- unified-exec, apply-patch, execpolicy,
function-call Fatal, MCP startup/task -- already
match production bodies verbatim).  Selftest +6
checks added (1,528 total).

Completeness deepening round 26 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export/derive/serde/cfg/allow layers are closed, so
the next sibling-attribute layer opened -- #[expect(...)]
lint expectations, the surface each owning-crate fn,
statement, expression, field and module declares.
Masked census over the 18 owning crates (string/comment/
char-literal masked) finds 45 expect attributes (all
outer, no inner, 22 source files; lints
clippy::expect_used 24,
clippy::await_holding_invalid_type 16,
clippy::too_many_arguments 2, clippy::unwrap_used 2,
dead_code 1; owners statement 20, fn 18, expression 4,
field 2, module 1; 20 carry a reason, 25 do not; 19
multiline at line start after indent, 26 single-line;
all 45 headers absent verbatim from prior body text; 3
duplicate (source, header, owner) triples bodied as
separate bindings).  This round bodies all 45 semantic
1:1 as expect scenarios (source, header verbatim with
whitespace collapsed, ordered expected lints, optional
reason, owner kind and owner declaration line verbatim
with whitespace collapsed; [suppresses] is the
lint-level decision at that scope,
[fulfilled]/[warns_unfulfilled] the expectation check
#[allow] does not make -- fulfilled only when the lint
actually fires; host effects via run's check callback):
- codex_core_expect_semantics.ml (100):
  core/tools 2 (core/unified_exec none; both fn, both
  await_holding_invalid_type with reason).
- codex_mcp_expect_semantics.ml (112):
  codex-mcp 3 (2 fn too_many_arguments, 1 statement
  expect_used; all with reason).
- codex_rmcp_client_expect_semantics.ml (343):
  rmcp-client 31 (17 statement, 13 fn, 1 expression;
  expect_used 18 in the test-server bins,
  await_holding_invalid_type 13 with reason).
- codex_code_mode_expect_semantics.ml (102):
  code-mode x4 2 (code-mode-host 1 module dead_code,
  code-mode-runtime 1 fn await_holding_invalid_type;
  code-mode/code-mode-protocol none).
- codex_tools_expect_semantics.ml (153):
  remaining crates 7 (apply-patch 3, file-search 2,
  shell-command 1, execpolicy 1; tools/file-system/
  file-watcher/exec-server-protocol/git-utils/ext-goal
  none; 3 expression, 2 statement, 2 field; none with
  a reason).
Recount after this round: expect attributes absent
0 of 45 across all 18 owning crates.  Remaining
attribute layers by the same census (re-verified this
round): error/from/source (thiserror) 97 (error 77,
from 12, source 8), instrument 58 (instrument 36,
tracing::instrument 22), cfg_attr 5 non-derive (10
derive ones bodied in round 22); private [use] imports
(~10,960 rough grep) remain the largest later layer
and are not claimed.  ococ overlap: ococ has no
expect-attribute surface; registered only, no
replacement.  No production deviation found in this
layer (lint expectation only; owners already bodied in
earlier layers, e.g. file-search limit 20 / threads 2
defaults match).  Selftest +4 checks added (1,522
total; dune not run this round per instruction; the
five new modules compile standalone under ocamlc).

Completeness deepening round 25 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export/derive/serde/cfg layers are closed, so the
next sibling-attribute layer opened -- #[allow(...)]
and #![allow(...)] lint suppressions, the surface
each owning-crate fn, item, module, import,
statement, block, expression, variant, field and
file declares.  Masked census over the 18 owning
crates (string/comment/char-literal masked) finds
81 allow attributes (70 outer + 11 inner, 44 source
files; lints clippy::too_many_arguments 35,
deprecated 15, clippy::expect_used 9,
clippy::unwrap_used 8, dead_code 7,
clippy::large_enum_variant 2, clippy::enum_variant_names/
clippy::double_must_use/clippy::module_inception/
clippy::result_large_err/clippy::items_after_test_module
1 each; owners fn 41, statement 14, inner 11, block
4, item 3, module 2, use 2, expression 2, variant
1, field 1; every attribute single-line at line
start after indent, one with a trailing comment
(code-mode-protocol grpc/mod.rs), one carrying a
reason (rmcp-client session_expiry_transport); 76
headers absent verbatim from prior body text, 5
already present in production bodies and re-bodied
here so the layer denominator closes; 4 duplicate
(source, header, owner) triples bodied as separate
bindings).  This round bodies all 81 semantic 1:1
as allow scenarios (source, header verbatim with
whitespace collapsed, ordered suppressed lints,
optional reason, owner kind and owner declaration
line verbatim with whitespace collapsed, inner
attributes owning their file; [suppresses] is the
lint-level decision at that scope, [scope] is file
for inner attributes; host effects via run's check
callback):
- codex_core_allow_semantics.ml (312):
  core/tools 12 + core/unified_exec 15 = 27
  (14 fn, 8 statement, 3 block, 1 inner).
- codex_mcp_allow_semantics.ml (154):
  codex-mcp 8 (all fn, all too_many_arguments).
- codex_rmcp_client_allow_semantics.ml (241):
  rmcp-client 19 (15 fn, 2 use, 1 field, 1 inner).
- codex_code_mode_allow_semantics.ml (140):
  code-mode x4 6 (code-mode-host 3,
  code-mode-protocol 2, code-mode-runtime 1,
  code-mode none; 4 fn, 2 inner).
- codex_tools_allow_semantics.ml (280):
  remaining crates 21 (file-search 9, tools 5,
  ext/goal 3, shell-command 2, apply-patch 1,
  execpolicy 1; file-system/file-watcher/
  exec-server-protocol/git-utils none; 7 inner,
  6 statement, 3 item, 2 module).
Recount after this round: allow attributes absent
0 of 81 across all 18 owning crates.  Remaining
attribute layers by the round-23 census (re-verified
this round): expect 45, error/from/source
(thiserror) 97, instrument 58, cfg_attr 5
non-derive (10 derive ones bodied in round 22);
private [use] imports (~10,960 rough grep) remain
the largest later layer and are not claimed.  ococ
overlap: ococ has no allow-attribute surface;
registered only, no replacement.  No production
deviation found in this layer (lint suppression
only; owners already bodied in earlier layers).
Selftest +4 checks added (1,518 total; dune not run
this round per instruction).

Completeness deepening round 24 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export/derive/serde layers are closed, so the next
sibling-attribute layer opened -- #[cfg(...)] and
#![cfg(...)] gates, the conditional-compilation
surface each owning-crate module, fn, import, item,
field and statement declares.  Masked census over
the 18 owning crates (string/comment/char-literal
masked) finds 543 cfg attributes (514 outer + 29
inner, 258 source files; conditions test 272,
unix 118, windows 83, not(windows) 19,
target_os = "macos" 15, target_os = "linux" 10,
not(any(unix, windows)) 7, not(unix) 6, the rest
nested all/any/not or codex_bazel 2; 558 leaf
predicate slots -- test 277, unix 135, windows 111,
target_os macos/linux/windows 18/12/3,
codex_bazel 2; combinators leaf 500, not 37,
all 5, any 1; owners module 222, fn 120, use 48,
statement 47, inner 29, item 26, block 20,
expression 14, field 13, arm 3, variant 1; every
attribute single-line at line start after indent,
no inline remainder; 94 headers absent verbatim
from prior body text, 449 already present in
production bodies and re-bodied here so the layer
denominator closes; 1 duplicate (source, header,
owner) triple bodied as separate bindings;
ext/goal has none).  This round bodies all 543
semantic 1:1 as cfg-gate scenarios (source, header
verbatim with whitespace outside string literals
collapsed, condition, ordered leaf predicates, top
combinator, owner kind and owner declaration line
verbatim with whitespace collapsed, inner gates
owning their file; [eval] evaluates all/any/not
conditions under a caller-supplied leaf predicate,
as rustc does; host effects via run's check
callback):
- codex_core_cfg_semantics.ml (1,422):
  core/tools 102 + core/unified_exec 19 = 121
  (60 module, 33 fn, 10 use, 5 inner).
- codex_mcp_cfg_semantics.ml (691):
  codex-mcp 48 (28 module, 8 fn, 5 inner).
- codex_rmcp_client_cfg_semantics.ml (1,724):
  rmcp-client 168 (46 module, 33 fn, 24 statement,
  19 use, 17 item, 10 inner).
- codex_code_mode_cfg_semantics.ml (770):
  code-mode x4 54 (code-mode-runtime 25,
  code-mode-host 14, code-mode 8,
  code-mode-protocol 7; 33 module, 7 inner).
- codex_tools_cfg_semantics.ml (1,640):
  remaining crates 152 (git-utils 56,
  shell-command 31, tools 19, apply-patch 14,
  file-search 10, file-system 7,
  exec-server-protocol 7, file-watcher 6,
  execpolicy 2; 55 module, 43 fn, 2 inner).
Recount after this round: cfg attributes absent
0 of 543 across all 18 owning crates.  Remaining
attribute layers by the round-23 census: allow
70 + inner 11, expect 45, error/from/source
(thiserror) 97, instrument 58, cfg_attr 5
non-derive (10 derive ones bodied in round 22);
private [use] imports (~10,960 rough grep) remain
the largest later layer and are not claimed.  ococ
overlap: ococ has no cfg-attribute surface;
registered only, no replacement.  No production
deviation found in this layer.  Selftest +4 checks
(1,514/1,514).

Completeness deepening round 23 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export/derive layers are closed, so the next
sibling-attribute layer opened -- #[serde(...)]
attributes, the wire-format surface each owning-crate
type, variant and field declares.  Masked census over
the 18 owning crates (string/comment/char-literal
masked) finds 467 serde attributes (68 source files;
567 key slots over 16 distinct keys -- default 172,
rename_all 147, skip_serializing_if 133, rename 41,
deny_unknown_fields 20, tag 12, untagged 9,
skip_serializing 7, skip/flatten 6 each, alias 5,
deserialize_with 3, transparent/with 2 each,
borrow/from 1 each; owners 180 container / 274 field
/ 13 variant; one multiline attribute in
tools json_schema/types.rs, one inline tuple-field
attribute in exec-server-protocol ByteChunk, the rest
single-line at line start after indent; 371 headers
absent verbatim from prior body text, 96 already
present in production bodies and re-bodied here so
the layer denominator closes; 24 duplicate
(source, header, owner) triples bodied as separate
bindings).  This round bodies all 467 semantic 1:1
as serde scenarios (source, attribute header verbatim
with whitespace outside string literals collapsed,
ordered serde keys, owner kind and owner declaration
line verbatim with whitespace collapsed; host effects
via run's check callback):
- codex_core_serde_semantics.ml (606):
  core/tools 73 (core/unified_exec none; 19 container,
  54 field, 77 keys).
- codex_mcp_serde_semantics.ml (352):
  codex-mcp 40 (13 container, 24 field, 3 variant,
  47 keys).
- codex_rmcp_client_serde_semantics.ml (341):
  rmcp-client 36 (11 container, 24 field, 1 variant,
  44 keys).
- codex_code_mode_serde_semantics.ml (201):
  code-mode x4 18 (protocol 17, runtime 1, code-mode
  and host none; 3 container, 15 field, 25 keys).
- codex_exec_server_protocol_serde_semantics.ml
  (1,199): exec-server-protocol 197 (107 container,
  90 field, 243 keys).
- codex_tools_serde_semantics.ml (706):
  remaining crates 103 (tools 56, file-system 35,
  execpolicy/git-utils/ext-goal 3 each, file-search 2,
  shell-command 1; apply-patch/file-watcher none;
  27 container, 67 field, 9 variant, 131 keys).
Recount after this round: serde attributes absent
0 of 467 across all 18 owning crates.  Remaining
attribute layers by the same census: cfg 514 (+29
inner), path 220 (already bodied with module
declarations in round 20), test/tokio::test/
test_case (test layer, closed in earlier rounds),
allow 70 + inner 11, expect 45, error/from/source
(thiserror) 97, instrument 58, cfg_attr 15 (10 derive
ones bodied in round 22); private [use] imports
(~10,960 rough grep) remain the largest later layer
and are not claimed.  ococ overlap: ococ has no
serde-attribute surface; registered only, no
replacement.  Selftest +4 checks (1,510/1,510).

Completeness deepening round 22 (2026-12-25, tools
line): named/fn/non-fn/impl/module-declaration/
re-export layers are closed, so the next type
layer opened -- derive attributes, the trait
surface each owning-crate type declares.  Masked
census over the 18 owning crates (string/comment/
char-literal masked) finds 823 derive declarations
(813 direct #[derive(...)], 10 #[cfg_attr(test,
derive(...))]; 276 source files; 2,492 trait slots
over 19 distinct trait paths -- Clone 526, Debug
523, PartialEq 368, Eq 277, Deserialize 254,
Serialize 203, Default 148, Copy 142, Hash 16,
serde::Serialize/thiserror::Error/Error 9 each,
serde::Deserialize 7, PartialOrd/Ord 5 each,
Parser 4, ProvidesStaticType/JsonSchema/TS 1
each; owners 603 struct / 220 enum; every
declaration single-line at line start after
indent, so no inline remainder; nine identical
(source, header, owner) triples for test-local
SpawnAgentResult in multi_agents_tests.rs).  This
round bodies all 823 semantic 1:1 as derive
scenarios (source, attribute header verbatim, cfg
condition, ordered trait paths, owner kind and
owner declaration header verbatim with whitespace
collapsed; host effects via run's check callback):
- codex_core_derive_semantics.ml (1,317):
  core/tools + core/unified_exec 165 (136 struct,
  29 enum, 370 trait slots).
- codex_mcp_derive_semantics.ml (913):
  codex-mcp 122 (92 struct, 30 enum, 280 slots).
- codex_rmcp_client_derive_semantics.ml (1,143):
  rmcp-client 141 (91 struct, 50 enum, 314 slots,
  1 cfg_attr).
- codex_code_mode_derive_semantics.ml (804):
  code-mode x4 97 (57 struct, 40 enum, 285 slots,
  9 cfg_attr).
- codex_exec_server_protocol_derive_semantics.ml
  (715): exec-server-protocol 116 (104 struct,
  12 enum, 627 slots).
- codex_tools_derive_semantics.ml (1,408):
  remaining 9 crates 182 (123 struct, 59 enum,
  616 slots).
Recount after this round: derive declarations
absent 0 of 823 across all 18 owning crates.
Private [use] imports (~10,960 line-start
occurrences by rough grep) and sibling attributes
(serde/cfg) remain later, larger layers and are
not claimed.  ococ overlap: ococ has no derive
surface; registered only, no replacement.
Selftest +4 checks (1,506/1,506).

Completeness deepening round 21 (2026-12-25, tools
line): remaining named surface is 0 and the fn,
non-fn item, impl-block and module-declaration
layers are closed, so the next shallow/type layer
opened -- re-exports ([pub use] / [pub(crate) use]
/ [pub(super) use]), the public name/type surface
each owning crate presents.  Masked census over
the 18 owning crates (registry/selftest/
named-surface text excluded; string/comment/
char-literal masked) finds 688 re-export
declarations, every header absent verbatim from
body text (590 pub, 94 pub(crate), 4 pub(super);
53 source files; 9 glob, 21 aliased, no grouped
use trees -- rustfmt split every group into
single-leaf declarations, 688 leaves; 3 with an
immediately preceding attribute/doc line; an
anywhere, not only line-start, recount also finds
688, so no inline remainder).  This round bodies
all 688 semantic 1:1 as re-export scenarios
(source, visibility, attributes and header verbatim
with whitespace collapsed, use-tree root segment,
expanded leaf paths with alias/glob kept; host
effects via run's check callback):
- codex_core_reexport_semantics.ml (654):
  core/tools + core/unified_exec 81 (34 pub,
  47 pub(crate), 1 glob, 13 aliased).
- codex_mcp_reexport_semantics.ml (972):
  codex-mcp 140 (137 pub, 3 pub(crate)).
- codex_rmcp_client_reexport_semantics.ml (786):
  rmcp-client 111 (94 pub, 17 pub(crate),
  17 self-rooted).
- codex_code_mode_reexport_semantics.ml (798):
  code-mode x4 105 (76 pub, 25 pub(crate),
  4 pub(super), 3 glob).
- codex_tools_reexport_semantics.ml (1,686):
  remaining 10 crates 251 (249 pub, 2 pub(crate),
  5 glob).
Recount after this round: re-export header absent
0 of 688 across all 18 owning crates.  Private
[use] imports remain the next, much larger layer
and are not claimed.  ococ overlap: ococ has no
re-export surface; registered only, no
replacement.  Selftest +4 checks (1,502/1,502).

Completeness deepening round 20 (2026-12-25, tools
line): remaining named surface is 0 and the fn,
non-fn item and impl-block layers are closed, so the
next shallow layer opened -- module declarations.
Masked census over the 18 owning crates
(registry/selftest/named-surface text excluded;
string/comment/char-literal masked, which recovers 3
inline `mod tests {` a naive string mask swallows
behind '"' char literals) finds 637 line-start
module declarations, every header absent verbatim
from body text (584 file, 53 inline all private;
558 private, 68 pub(crate), 9 pub, 2 pub(super);
275 with attributes -- 446 total, 222 #[cfg],
220 #[path], 2 #[allow], 1 #[expect], 1 doc line;
3 nested inside an inline module).  This round
bodies all 637 semantic 1:1 as module-declaration
scenarios (source, name, visibility, kind,
attributes and header verbatim with whitespace
collapsed, enclosing inline modules, resolved target
file for file modules via Rust 2018 path rules plus
#[path] and crate-root tests/benches/bin handling --
all 584 resolve -- and ordered direct members for
inline modules, 1,065 total: 556 fn, 482 use,
13 impl, 10 struct, 3 mod, 1 trait; host effects
via run's check callback):
- codex_core_module_decl_semantics.ml (1,925):
  core/tools + core/unified_exec 170 (154 file,
  16 inline, 272 members).
- codex_mcp_module_decl_semantics.ml (879):
  codex-mcp 77 (72 file, 5 inline, 69 members).
- codex_rmcp_client_module_decl_semantics.ml
  (1,529): rmcp-client 126 (115 file, 11 inline,
  246 members, incl. the 3 nested oauth test mods).
- codex_code_mode_module_decl_semantics.ml (1,248):
  code-mode x4 112 (110 file, 2 inline, 49 members).
- codex_tools_module_decl_semantics.ml (1,894):
  remaining 10 crates 152 (133 file, 19 inline,
  429 members).
Recount after this round: module-declaration header
absent 0 of 637 across all 18 owning crates.  ococ
overlap: ococ has no module-declaration surface;
registered only, no replacement.  Selftest +4 checks
(1,498/1,498).

Completeness deepening round 19 (2026-12-25, tools
line): remaining named surface is 0 and the fn and
non-fn item layers are closed, so the next shallow
layer opened -- impl blocks.  Masked census over the
18 owning crates (registry/selftest/named-surface text
excluded) finds 1,045 line-start impl tokens; 2 are
impl-Trait return types (core code_mode/mod.rs,
code-mode-runtime cell_actor/mod.rs), leaving 1,043
impl blocks, every header absent verbatim from body
text (525 trait, 518 inherent, 10 where clauses, 6
cfg-gated, 35 empty marker/default impls, one
macro_rules template pair in exec-server-protocol).
This round bodies all 1,043 semantic 1:1 as impl
scenarios (source, kind, trait, self type, where
clause, attributes, header verbatim with whitespace
outside string literals collapsed, and ordered direct
members with visibility/qualifiers -- 2,989 fn, 20
associated type, 3 associated const; member bodies
were bodied in earlier fn rounds; host effects via
run's check callback):
- codex_core_impl_block_semantics.ml (1,849):
  core/tools 313 + core/unified_exec 31 = 344,
  944 members, 181 trait.
- codex_mcp_impl_block_semantics.ml (965):
  codex-mcp 158, 561 members, 67 trait.
- codex_rmcp_client_impl_block_semantics.ml (1,297):
  rmcp-client 224, 626 members, 116 trait.
- codex_tools_impl_block_semantics.ml (1,830):
  remaining 14 crates 317, 881 members, 161 trait.
Recount after this round: impl-block header absent
0 of 1,043 across all 18 owning crates.  ococ
overlap: ococ has no impl-block surface; registered
only, no replacement.  Selftest +4 checks
(1,494/1,494).

Completeness deepening round 18 (2026-12-25, tools
line): remaining named surface is 0, so the next
shallow layer opened -- non-fn items (struct/enum/
trait/const/static/type/union/macro_rules) at any
indent.  Masked census over the 18 owning crates
(registry/selftest/named-surface text excluded;
CamelCase, acronym-aware snake_case and lower-case
tokens checked) finds 2,065 occurrences, 209 absent
from body text (struct 122, const 72, enum 8, type 5,
static 2; trait/union/macro_rules 0 absent).  All but
two are test/bin/test-support items earlier non-test
type rounds excluded; the exceptions are rmcp-client
production private InitializeMode and ReadySession.
This round bodies all 209 semantic 1:1 as item
scenarios (kind, source, visibility, attributes,
declaration header and ordered members -- struct
fields / enum variants with field attributes inline
-- upstream text verbatim, whitespace outside string
literals collapsed; const/static/type headers carry
full type and initializer/alias; host effects via
run's check callback; 271 members total):
- codex_core_tools_test_item_semantics.ml (493):
  core/tools 33, core/unified_exec 2, tools 3,
  shell-command 3, git-utils 6, ext/goal 2,
  file-watcher 1, exec-server-protocol 1; 51 items,
  70 members.
- codex_mcp_code_mode_test_item_semantics.ml (374):
  codex-mcp 20, code-mode-host 7, code-mode-runtime
  10; 37 items, 62 members.
- codex_rmcp_client_test_item_semantics.ml (1,007):
  rmcp-client 121 (incl. test-server bins and the two
  production private items), 139 members.
Recount after this round: non-fn item absent 0 of
2,065 across all 18 owning crates.  ococ overlap:
ococ has no test-item surface; registered only, no
replacement.  Selftest +4 checks (1,490/1,490).

Completeness deepening round 17 (2026-12-25, tools
line): test layer closed.  Independent masked fn
census (registry/selftest/named-surface text
excluded, string/comment-masked) over the last two
crates finds 1,278 absent occurrences vs the
round-16 ledger's 1,255 (rmcp-client 684 vs 664,
core/tools 594 vs 591; the 23-occurrence denominator
difference is registered, not absorbed).  This round
bodies all 1,278, semantic 1:1 as assertion-semantics
scenarios (each upstream test/helper fn a real
binding returning source, test/async/should_panic
flags, subject calls in first-use order capped at
20, and ordered assertion steps --
assert/assert_eq/assert_ne/assert_matches/
assert_snapshot/panic/expect plus assert_* helper
calls as Assert steps and unreachable!/todo! as
Panic steps -- with upstream argument text verbatim,
whitespace outside string literals collapsed; host
effects via run's check callback; 988 tests, 290
helpers, 690 async, no should_panic in these crates;
the two upstream `new` helpers bind as `new_`, an
OCaml keyword, with a class probe keeping the
keyword surface real):
- codex_rmcp_oauth_login_test_semantics.ml (1,283):
  rmcp-client oauth login/EMA/enterprise 130,
  523 steps.
- codex_rmcp_oauth_store_test_semantics.ml (1,084):
  oauth credential store/persistor/lock 123,
  373 steps.
- codex_rmcp_transport_test_semantics.ml (1,520):
  transport/http/stdio/user-verification 169,
  538 steps.
- codex_rmcp_streamable_integration_test_semantics.ml
  (1,251): streamable/stdio integration + test-server
  bins 154, 254 steps.
- codex_rmcp_discovery_integration_test_semantics.ml
  (1,082): MCP 2026 discovery/MRTR integration 108,
  460 steps.
- codex_core_tools_plan_registry_test_semantics.ml
  (1,949): core/tools spec-plan/registry/router/
  approval/sandboxing 209, 795 steps.
- codex_core_tools_runtime_test_semantics.ml
  (1,567): runtime/context/executed-calls/code-mode
  161, 656 steps.
- codex_core_tools_handler_test_semantics.ml
  (1,191): handlers 128, 430 steps.
- codex_core_tools_multi_agent_test_semantics.ml
  (1,191): multi-agent handlers 96, 660 steps.
Total 1,278 occurrences, 4,689 assertion steps.
Recount after this round: rmcp-client 0 (856
test-context fns), core/tools 0 (686); test-layer
absent fn remaining 0 across all 18 owning crates.
ococ overlap: ococ has no test-scenario surface;
registered only, no replacement.  Selftest +4 checks
(1,486/1,486).

Completeness deepening round 16 (2026-12-25, tools
line): test layer continued.  Independent masked fn
census (registry/selftest/named-surface text
excluded, string/comment-masked) reproduces the
round-15 ledger exactly for codex-mcp: 360 absent
occurrences of 443 test-context fns.  This round
bodies all 360, semantic 1:1 as assertion-semantics
scenarios (each upstream test/helper fn a real
binding returning source, test/async/should_panic
flags, subject calls in first-use order capped at
20, and ordered assertion steps --
assert/assert_eq/assert_ne/assert_matches/
assert_snapshot/panic/expect plus assert_* helper
calls as Assert steps -- with upstream argument
text verbatim, whitespace outside string literals
collapsed; host effects via run's check callback;
309 tests, 51 helpers, 177 async, 1 should_panic):
- codex_mcp_connection_manager_test_semantics.ml
  (1,602): connection_manager_tests 144 +
  connection_manager network_policy/startup_wait 7 +
  connection_pool_tests 9 = 160, 740 steps.
- codex_mcp_catalog_plugin_test_semantics.ml (964):
  catalog/plugin_config/binding/client/server/
  trusted_access/pagination and small test files
  = 105, 358 steps.
- codex_mcp_elicitation_runtime_test_semantics.ml
  (901): elicitation/auth/mcp/rmcp_client/runtime
  = 95, 343 steps.
Total 360 occurrences, 1,441 assertion steps.
Recount after this round: codex-mcp is 0; absent fn
remaining 1,255 by the round-15 ledger
(rmcp-client 664, core/tools 591).  ococ overlap:
ococ has no test-scenario surface; registered
only, no replacement.  Selftest +4 checks
(1,482/1,482).

Completeness deepening round 15 (2026-12-25, tools
line): test layer continued.  Independent masked fn
census over the 18 owning crates (registry/selftest/
named-surface text excluded, string/comment-masked)
reproduces the round-14 ledger exactly for the two
smallest remaining crates: code-mode-runtime 158,
shell-command 205 = 363 occurrences.  This round
bodies all 363, semantic 1:1 as assertion-semantics
scenarios (each upstream test/helper fn a real
binding returning source, test/async/should_panic
flags, subject calls in first-use order capped at
20, and ordered assertion steps --
assert/assert_eq/assert_ne/assert_matches/
assert_snapshot/panic/expect plus assert_* helper
calls as Assert steps -- with upstream argument
text verbatim, whitespace outside string literals
collapsed; host effects via run's check callback;
338 tests, 25 helpers, 110 async, no should_panic
in these crates):
- codex_shell_command_parse_test_semantics.ml (769):
  shell-command parse_command 86, 129 steps (100
  assert_parsed helper steps carry the expected
  ParsedCommand values).
- codex_shell_command_test_semantics.ml (1,231):
  shell-command rest 119 (bash, command_safety,
  powershell, shell_detect, shell_snapshot_tests),
  278 steps.
- codex_code_mode_runtime_test_semantics.ml (1,822):
  code-mode-runtime 158, 482 steps.
Total 363 occurrences, 889 assertion steps.
Recount after this round: both crates are 0;
absent fn remaining 1,615 by the round-14 ledger
(rmcp-client 664, core/tools 591, codex-mcp 360);
masked regex recount 1,612 (rmcp-client 661, the
same 3 fn forms the regex misses, registered not
absorbed).  ococ overlap: ococ has no test-scenario
surface; registered only, no replacement.
Selftest +4 checks (1,478/1,478).

Completeness deepening round 14 (2026-12-25, tools
line): test layer continued.  Independent fn census
over the 18 owning crates (registry/selftest/
named-surface text excluded, string/comment-masked)
reproduces the round-13 ledger exactly for the next
four smallest crates: code-mode-protocol 42,
apply-patch 113, code-mode-host 113, tools 120 =
388 occurrences (an unmasked regex recount shows
apply-patch 114; the extra is default_progress_interval
inside a patch-text string literal in
streaming_parser.rs, not a fn).  This round bodies
all 388, semantic 1:1 as assertion-semantics
scenarios (each upstream test/helper fn a real
binding returning source, test/async/should_panic
flags, subject calls in first-use order capped at
20, and ordered assertion steps --
assert/assert_eq/assert_ne/assert_matches/
assert_snapshot/panic/expect -- with upstream
argument text verbatim, whitespace outside string
literals collapsed; host effects via run's check
callback; 342 tests, 46 helpers/bench fns, 150
async, no should_panic in these crates):
- codex_code_mode_protocol_test_semantics.ml (465):
  code-mode-protocol 42, 81 steps.
- codex_apply_patch_test_semantics.ml (1,258):
  apply-patch 113, 189 steps.
- codex_code_mode_host_grpc_test_semantics.ml
  (1,324): code-mode-host grpc 82, 343 steps.
- codex_code_mode_host_integration_test_semantics.ml
  (580): code-mode-host integration 31, 227 steps.
- codex_tools_test_semantics.ml (1,355): tools 120
  (incl. 3 bench fns), 285 steps.
Total 388 occurrences, 1,125 assertion steps.
Recount after this round: the four crates are 0;
absent fn remaining 1,978 by the round-13 ledger
(rmcp-client 664, core/tools 591, codex-mcp 360,
shell-command 205, code-mode-runtime 158).  This
round's regex recount finds 1,976 incl. the
apply-patch string-literal false positive, i.e.
rmcp-client 661 vs ledger 664 (3 fn forms the regex
misses; pre-existing denominator difference,
registered not absorbed).  ococ overlap: ococ has
no test-scenario surface; registered only, no
replacement.  Selftest +4 checks (1,474/1,474).

Completeness deepening round 13 (2026-12-24, tools
line): test layer opened.  Independent fn census over
the 18 owning crates (registry/selftest/named-surface
text excluded) confirms non-test fn absent 0; the only
absent fn occurrences are test/bin/bench/test-support:
2,737 (test-file 2,152, cfg(test)-mod 536, bin 39,
test-support 7, bench 3).  This round bodies the eight
smallest crates completely, 367 occurrences, semantic
1:1 as assertion-semantics scenarios (each upstream
test/helper fn a real binding returning source,
test/async/should_panic flags, subject calls in
first-use order capped at 20, and ordered assertion
steps -- assert/assert_eq/assert_ne/assert_snapshot/
panic/expect -- with upstream argument text verbatim,
whitespace outside string literals collapsed; host
effects via run's check callback):
- codex_file_search_watcher_test_semantics.ml (1,150):
  file-search 23 + file-watcher 28, 201 steps.
- codex_exec_protocol_policy_test_semantics.ml (1,372):
  exec-server-protocol 29 + execpolicy 44, 298 steps.
- codex_code_mode_test_semantics.ml (965): code-mode
  47, 190 steps.
- codex_goal_extension_test_semantics.ml (1,137):
  ext/goal 57, 105 steps.
- codex_unified_exec_test_semantics.ml (1,474):
  core/unified_exec 69, 265 steps.
- codex_git_utils_test_semantics.ml (1,604): git-utils
  70, 417 steps.
Total 367 occurrences, 1,476 assertion steps.  Recount
after this round: absent fn 2,366 (test-file 1,841,
cfg(test)-mod 476, bin 39, test-support 7, bench 3;
4 incidental name matches beyond the 367 bodied).
Remaining by crate: rmcp-client 664, core/tools 591,
codex-mcp 360, shell-command 205, code-mode-runtime
158, tools 120, apply-patch 113, code-mode-host 113,
code-mode-protocol 42; the eight crates above are 0.
ococ overlap: ococ has no test-scenario surface
(credential/tool_loop assertion mentions only);
registered only, no replacement.  Selftest +4 checks
(1,470/1,470).

Completeness deepening round 12 (2026-12-24, tools line):
private fn layer, final private layer.  Census (private
fn = fn without pub/pub(...), incl. trait-impl, trait
default and inherent-impl methods and free fns; test
files, *_tests.rs, /tests/, bin, test-support, benches,
test_sync.rs and #[cfg(test)] mods excluded; name counted
bodied when the full token appears in occx/lib/tools/*.ml
excluding registry, selftest and *named_surface*) over the
18 owning crates: 2,287 private fn total, 627 absent
(core/tools 173, rmcp-client 129, codex-mcp 60,
code-mode-runtime 38, ext/goal 32, shell-command 30,
tools 25, code-mode 24, core/unified_exec 22, git-utils
22, exec-server-protocol 18, code-mode-host 18,
apply-patch 11, execpolicy 8, code-mode-protocol 7,
file-search 5, file-watcher 4, file-system 1), matching
the round-11 ledger exactly.  This round bodies all 627
occurrences, semantic 1:1 (host effects as callbacks;
decision order, literals, error text and state transitions
upstream-verbatim, codex 52baeae; same-name fns kept in
owner submodules so the upstream name is a real binding;
the few non-cfg(test) #[test] fns transcribed as
assertion-semantics tables):
- codex_core_tool_private_fn_semantics.ml (64):
  core/tools non-handler (approvals, context, events,
  executed_tool_calls, request_metadata, network_approval,
  orchestrator, registry, router, sandboxing, spec_plan,
  tool_dispatch_trace, code_mode).
- codex_core_tool_handler_private_fn_semantics.ml (97):
  core/tools/handlers incl. multi_agents_spec schemas and
  the spawn description templates verbatim.
- codex_unified_exec_tool_private_fn_semantics.ml (59):
  core/tools/runtimes 12 + core/unified_exec 22 + tools 25.
- codex_mcp_private_fn_semantics.ml (60): codex-mcp.
- codex_rmcp_transport_private_fn_semantics.ml (72) +
  codex_rmcp_client_private_fn_semantics.ml (57):
  rmcp-client auth/transport/oauth-store and
  client/launcher/oauth-aux.
- codex_patch_file_private_fn_semantics.ml (39):
  apply-patch 11 + file-system 1 + file-search 5 +
  file-watcher 4 + exec-server-protocol 18.
- codex_code_mode_private_fn_semantics.ml (87):
  code-mode 24 + code-mode-host 18 + code-mode-protocol 7
  + code-mode-runtime 38.
- codex_shell_git_goal_private_fn_semantics.ml (92):
  shell-command 30 + execpolicy 8 + git-utils 22 +
  ext/goal 32.
Remaining after this round by this census: private fn 0
of 2,287.  ococ overlap: registered only, no replacement.
Selftest +8 checks (1,466/1,466).

Completeness deepening round 11 (2026-12-24, tools line):
registry-only shallow surface, next layer.  Word-boundary
census (CamelCase or acronym-aware snake_case token;
registry/selftest excluded; test files, *_tests mods,
cfg(test) mods and bin test servers excluded) over the 18
owning crates: private struct/enum 173 absent (struct 140,
enum 33) plus pub/pub-restricted leftovers 18 (pub struct
6, pub fn 2, pub(crate) fn 9, pub(crate) const 1).  This
round bodies all 191 occurrences:
- codex_private_struct_enum_surface_semantics.ml (1,866):
  core/tools 66 (executed-call recorder/retained state,
  network-approval attribution state, registry pub(crate)
  registration machine incl. RESERVED_EXTERNAL_TOOL_NAMES,
  reserved/duplicate collision rules, mcp/deferred
  namespaces, dispatch admission; handler arg/output
  shapes with serde aliases, deny_unknown_fields, flatten
  and skip-None wire order; multi-agent v1/v2 args),
  core/unified_exec 6, tools 2 (OutputSchemaStorage,
  log_payload), codex-mcp 39 (agent-plugin tagged server,
  connection view/pool slot states, elicitation guards,
  EMA leases/receipts, plugin file untagged shape, startup
  params, catalog cache identity, trusted-access wire
  enums), rmcp-client 34 (auth-status check, EMA metadata
  flatten, OAuth resource untagged, headers cache epochs,
  stdio transport variants, keyring-load fallback classes,
  callback guard/result, unix/windows terminators, poll
  schedule, verification request params), apply-patch 3
  (ParseMode lenient heredoc strip, streaming state),
  file-system 2, file-search 3, file-watcher 3,
  exec-server-protocol 1 (bounded value seed), code-mode
  6, code-mode-host 4, code-mode-protocol 2 (exec pragma
  deny-unknown, schema renderer budgets), code-mode-
  runtime 6 (cell context, retained/head-tail output),
  shell-command 4, execpolicy 2, git-utils 3, ext/goal 5
  (accounting inner/turn/wall-clock, runtime inner,
  update-goal args).
Remaining after this round by this census: private
struct/enum 0, pub 0, pub-restricted 0, private fn 627
(629 before; 2 incidental).  Note: this census does not
reproduce the round-10 ledger's struct/enum 187 / fn
1,166 (it finds 173 / 629 entering the round); the
difference is registered here, not silently absorbed --
the fn layer is the only remaining private layer either
way.  ococ overlap: registered only, no replacement.
Selftest +8 checks.

Completeness deepening round 10 (2026-12-24, tools line):
registry-only shallow surface, next layer.  Corrected
word-boundary census (SCREAMING_SNAKE consts lower-cased,
acronym types acronym-aware snake_case; registry/selftest
excluded) over the 18 owning crates: pub 1 absent of
1,357, pub-restricted 1 absent of 1,658, private
non-test 1,479 absent (fn 1,170, struct 156, enum 34,
const 75, type 25, static 10, mod 6, macro_rules 2;
test files/*_tests mods/test_sync/bin test servers
excluded).  This round bodies the whole private
const/static/type/mod/macro layer (118) plus both
pub-layer leftovers = 120 occurrences:
- codex_private_const_type_surface_semantics.ml (1,023):
  git-utils git_config_arg, core/tools extension_tools
  adapter environment selection, executed-call caps/cache,
  log_tool_call event fields, exposure labels/counts,
  handler messages/descriptions, unified-exec grace
  periods + deterministic-id static, history/compaction
  aliases, codex-mcp schema URI/timeouts/pagination
  errors/live gauge/elicitation ids + user-verification
  route/catalog TTL/trusted access/UI visibility, rmcp
  line caps/recovery timeouts/cached headers/program
  resolver/tool-list revision/callback-input check/
  reserved-header sets/trace task-local/lock targets,
  apply-patch strict flag, file-system probe caps,
  wire-filesystem macro table + conversion, base64_bytes
  serde, serde_json synthetic tokens, code-mode/host/
  protocol/runtime timeouts, stream/future aliases,
  subscription cap, description render, yield grace,
  V8 OnceLock, helper messages, shell allowed kinds/
  punct, powershell_parser.ps1 embedded verbatim
  (9,439 bytes, roundtrip-verified), cmd/segment
  separators, git timeout + shared status runs, goal
  LazyLock template statics over the verified
  Goal_steering embeddings.
Remaining private non-test layer: struct/enum 187,
fn 1,166 (name-presence recount after this round;
const/static/type/mod/macro 0, pub 0, pub-restricted 0).
Selftest +8 checks (1,450/1,450).

Completeness deepening round 9 (2026-12-24, tools line):
pub type/const layer remaining after round 8 bodied.
Word-boundary recount (CamelCase or snake_case token,
registry/selftest text excluded): 263 absent of 1,044
occurrences before this round, matching the round-8
ledger's 264 by crate except rmcp-client (61 vs 62; one
occurrence not located by this census pattern).  This
round bodies all 263 located, remaining 0 by this census
(1 by the round-8 ledger):
- codex_core_tools_type_surface_semantics.ml (929):
  core/tools 67, core/unified_exec 9, tools 13 (handlers,
  multi-agent serde payloads incl. deny_unknown_fields and
  untagged spawn result, runtimes/approval keys, guards
  with one-shot drop semantics, Windows yield floor,
  head/tail OutputBuffers, JsonSchemaType untagged,
  web-search skip-None wire shapes).
- codex_mcp_type_surface_semantics.ml (878): codex-mcp 91
  (auth provider/elicitation meta keys, binding/catalog
  sources + authority admission, connection pool weak
  entries, elicitation authority, resource/event shapes
  with camelCase wire, startup policies, credential
  policy, LRU tool-catalog cache, timeout/backoff consts,
  trusted-access admission).
- codex_rmcp_goal_type_surface_semantics.ml (667):
  rmcp-client 61 (EMA exchange/policy errors verbatim,
  enterprise login handle drop, OAuth store/generation/
  lock shapes, callback/registration/refresh defaults,
  request hook identity, user-agent) + ext/goal 22
  (accounting snapshots, service error/objective/budget
  updates with budget cap, extension/runtime/tool shapes,
  CreateGoalRequest snake_case).
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Selftest +7 checks (1,442/1,442).

Completeness deepening round 8 (2026-12-24, tools line):
registry-only (pub fn) independently recounted at 0 of
1,908 occurrences, so this round opens the next shallow
layer: pub struct/enum/trait/type/const occurrences,
any-indent census over the 18 owning crates = 1,048
occurrences, 383 absent from body text under either the
upstream CamelCase name or its snake_case form.  This
round bodies 119, remaining in this layer 264
(core/tools 67, core/unified_exec 9, tools 13,
codex-mcp 91, rmcp-client 62, ext/goal 22):
- codex_exec_server_protocol_types_semantics.ml (1,008):
  exec-server-protocol 55 (capabilities 4, environment
  config 1, network policy 4, protocol exec/fs/capability/
  http/notification shapes 42, JSONRPC envelopes 4; serde
  camelCase order, default/skip/null Option semantics,
  bodyBase64/deltaBase64 renames, empty structs) +
  apply-patch AppliedPatch, file-system 4 (result/future
  aliases, read stream, EnvironmentAccessExt UTF-8
  InvalidData mapping), file-search 3 (reporter/session/
  recording reporter), file-watcher 3 (sorted deduped
  event, subscriber register/dedupe, RAII registration),
  shell-command DangerousCommandPlatform host selection.
- codex_code_mode_type_surface_semantics.ml (644):
  code-mode 7 (disabled provider rejection, generation
  delegate cell-id prefix/stale error, GrpcCallKind,
  WaitSlot, SharedTransport cache, provider counter,
  ReconnectableSession negotiated-mode retention),
  code-mode-host 12 (metrics collector, weak-session
  delegate, bounded EventSender, host, execution/
  subscription/invocation, waits, test-support delegates),
  code-mode-protocol 19 (catalog format/tool kind defaults
  and snake_case wire, process metrics/sample, tagged
  content items, pending outcomes, future aliases, limits/
  truncation/options defaults, delegate/provider trait
  defaults verbatim, buffered-ns metadata const),
  code-mode-runtime 14 (preload, cell host/delegate,
  command, collected output, event channel ends, pending/
  observe modes, create-cell request, output reservation,
  watchdog).
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Selftest +8 checks (1,435/1,435; one watcher timing
flake under parallel load, green on rerun).

Completeness deepening round 7 (2026-12-24, tools line):
all remaining registry-only shallow pins deepened to
semantic 1:1 bodies, 125 occurrences, remaining
registry-only in scope 0.  Recount: round 5 bodied 18
connection_manager occurrences (not 17), so the true
remainder entering this round was 125, not the ledger's
126; 113+95+106+104+98+125 = 641, the full registry.
- codex_mcp_config_server_semantics.ml (1,499):
  mcp/mod 21 (qualified prefix, auto-approve, server
  permissions, threadless clone, plugin context, trusted
  ChatGPT origin incl. staging, effective servers with
  auth downgrade, status snapshot collect + auth-failure
  downgrade, Codex Apps/hosted-plugin config + URL
  normalization), mod_tests fixtures 2, parent_socket 2
  (launcher gate, exactly-one registration match),
  plugin_config 4 (wrapped/plain declarations, type/oauth
  normalization, environment cwd containment, env-var
  source binding, ema_auth rejection), server 17
  (EffectiveMcpServer builders, stdio protocol mode,
  explicit authorization, connection identity equality /
  fixed credentials / oauth-credentials-changed).
- codex_mcp_client_catalog_semantics.ml (1,169):
  rmcp_client 15 + managed_client 2 (reconnect backoff
  state machine, startup measurement, ready client/
  transport, failed-predecessor wait, cached/listed
  catalog, lease gate, list-tools model-meta injection,
  apps/regular provenance preparation, discovery tags,
  make_rmcp_client admission gates in upstream order),
  resource_client 4, tool_catalog_cache 3, connection_
  manager_tests fixtures 8, has_servers,
  tool_is_model_visible, resources 4, runtime
  resource_cache_key/prepare_call 2.
- codex_code_mode_grpc_session_semantics.ml (1,042):
  grpc_session 21 (session state admission machine:
  begin/admit/mark-ready/invocation/notification with
  UUID + recent-id + pending-limit gates, cancel/finish/
  remove, conversion inline instructions, deadline
  session_request route-lost/NotFound invalidation,
  generation cell-id mapping, spawn streams),
  code-mode-runtime 15 (cell_actor spawn_notification,
  runtime text/content/audio/image/generated-image/
  store/load/notify/clear-timeout/yield/exit callbacks,
  ui transport blocking reader/writer + ensure_open),
  unified_exec terminate_confirmed/fail_and_terminate,
  core/tools parallel create_diff_consumer.
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Selftest +13 checks (1,427/1,427).

Completeness deepening round 6 (2026-12-24, tools line):
rmcp-client remaining registry-only shallow pins deepened
to semantic 1:1 bodies, 98 occurrences, remaining
registry-only in scope 126 (224 - 98); rmcp-client is
now 0:
- codex_rmcp_oauth_ema_semantics.ml (1,762): ema_auth_
  policy 1, ema_http_client is_revoked 1, ema_identity 6
  (account/stored identity, discovery + client-auth
  resolution, ID-JAG capability gate), enterprise_oauth_
  login 5 (logout guard, generation-guarded delete,
  return-url start with generation recheck), oauth.rs 4,
  credential_store 1, oauth/ema_identity 4 (pin/acquire/
  invalidate/load with sanitized errors), enterprise_
  generation 1, refresh_lock 1, refresh_transaction 3,
  resolved_store try-policy 1, oauth/runtime 2,
  test_support 1, persistor tests 2, oauth_callback 1,
  oauth_http_client 1, oauth_refresh_telemetry 1,
  parent_socket_windows binding_field 1, perform_oauth_
  login 3.
- codex_rmcp_transport_client_semantics.ml (1,681):
  bounded_stdio 1, event_notification 2, executor
  next_process_id 1, http_client_adapter 3, local_stdio
  2, recovery_handshake_cleanup 5, request_hook 2
  (prepare_message + apply_headers reserved sets),
  rmcp_client 20 (constructors, list_tools_with_
  connector_ids, read/call with elicitation+admission,
  custom notification/request/event-stream, managed
  credentials), session_expiry 2, stdio_handshake
  restart_mode 1, stdio_server_launcher 5,
  user_verification into_meta 1, streamable_http test
  support 13.
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Remaining registry-only by crate: codex-mcp 87,
misc (code-mode grpc_session 21 + code-mode-runtime 15
+ unified_exec process 2) 38, core/tools 1.
Selftest +12 checks (1,414/1,414).

Completeness deepening round 5 (2026-12-24, tools line):
codex-mcp runtime + connection-manager registry-only
shallow pins deepened to semantic 1:1 bodies, 103
occurrences, remaining registry-only in scope 224
(327 - 103):
- codex_mcp_connection_set_semantics.ml (1,698):
  connection_manager 17, tool_catalog 13 (stable
  revisions, capture/rebind binding, prepare call/app
  hook, apps refresh), startup 5 (failure reason +
  init-error display verbatim), resources 4, status 3,
  network_policy 1 (once-captured policy snapshot),
  required 1, client_tool_catalog block_catalog_reads,
  connection_pool wait_for_shutdown/server_lease.
- codex_mcp_runtime_semantics.ml (908): runtime 52
  (resource origins, EMA revoke/quiesce, retry-failed-
  HTTP publish, auth matching, app-hook admission /
  apps-refresh capture, latest_* call attribution with
  post-dispatch revision recheck, event-stream opener/
  forwarding, headers-helper gating, McpRuntimeContext
  environment/HTTP-client resolution, emit_duration),
  runtime/status 2, event_stream cancellation sender,
  openai-docs source attribution wrapper.
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Note: resource_client auth_cache_key_for_server /
event_stream_opener / forward_event_server_removals_to
remain registry-only occurrences (same names bodied
here for McpRuntime).  Selftest +8 checks
(1,402/1,402).

Completeness deepening round 4 (2026-12-24, tools line):
core/tools + unified_exec + apply-patch/shell/tools tail
registry-only shallow pins deepened to semantic 1:1
bodies, 106 occurrences, remaining registry-only in
scope 327 (433 - 106):
- codex_core_tools_executed_calls_semantics.ml (719):
  context 6, executed_tool_calls 12 (begin_turn provider
  gates, exec_output_matches, invalidate_wire_inventory_loss,
  record_accepted_result/record_tool_call,
  finish_cell_recording, input_call_id/
  is_matching_tool_output), request_metadata 5, seen_ids 5
  (SipHash-1-3 bloom filter, history budgets),
  connector_result_turn fixture, capture_delivery.
- codex_core_tools_handler_lifecycle_semantics.ml (706):
  into_guardian_request, code_mode 3, handlers apply_patch
  intercept/prepare 3, dynamic 1, mcp 3, handlers/mod
  permissions 4, tool_search get_or_build, lifecycle 4,
  spec_plan 3, test_invocation fixture.
- codex_core_tools_sandbox_runtime_semantics.ml (1,126):
  network_approval 5 (handle_inline_policy_request full
  decision sequence), committed_delta, runtimes/mod 5
  (brokered snapshot env + maybe_wrap_shell_lc_with_snapshot
  with override/proxy export builders), launch failure
  events, sandboxing 8, broker proxy fixture.
- codex_unified_exec_process_semantics.ml (717):
  async_watcher 4, errors 2, publish_process, process 9
  (sandbox-denial classification, from_spawned/
  from_exec_server_started), process_manager 5 (env policy,
  open_session x3, collect_one_shot_output), process
  fixtures 2, stdin_approval 2, apply-patch 4,
  parse_with_powershell_ast, for_each_schema_child_mut.
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Selftest +7 checks (1,394/1,394).

Completeness deepening round 3 (2026-12-24, tools line):
codex-mcp binding/catalog/auth + rmcp-client registry-only
shallow pins deepened to semantic 1:1 bodies, 95 occurrences,
remaining registry-only in scope 433 (528 - 95):
- codex_mcp_binding_catalog_auth_semantics.ml (1,750):
  codex-mcp 60 (agent-plugin excluded below): auth session,
  auth elicitation 6, binding 17 + binding_clients 2,
  catalog 8 (environment-authority gating + full build
  resolution/conflicts/disabled vetoes/EMA gate), codex_apps
  normalization 3 + file_params 2, ema_account 3, ema_auth 5,
  ema_token_source initial token fallback, mcp/auth 6
  (callback-id SHA-256, scopes, login support, auth-status
  fan-out), sandbox probe/metadata 3, ToolInfo link gates 3.
- codex_mcp_agent_plugin_trusted_semantics.ml (784):
  parse_agent_plugin_mcp_config (schema/stdio/http/SSE
  validation, placeholder expansion, contained paths) +
  trusted_access 3 (entitlement gate, from_runtime,
  add_context/fetch_status identity + grants mapping).
- codex_rmcp_client_surface_semantics.ml (1,280): rmcp 31
  (auth_status 2, http_headers helper client, oauth callback
  input parse/flow, protocol_mode 2, request_cancellation 3,
  request_input 4, service/startup errors 4,
  streamable_http_retry 5, tool_task cancel_on_drop,
  trace_context 6, env utils 2).
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Selftest +14 checks (1,387/1,387).

Completeness deepening round 2 (2026-12-24, tools line):
dispatch/goal/multi-agent/host registry-only shallow pins
deepened to semantic 1:1 bodies, 113 occurrences (111
distinct names), remaining in scope 0:
- codex_dispatch_goal_agent_host_semantics.ml (1,562):
  dispatch registry 14 + router 7 + code-mode delegate/
  service start_turn_worker + host-duration telemetry,
  multi-agent handlers 4, ext/goal accounting 24 (full
  state machine: tool outcome, execution-failure and
  empty-response thresholds, token/descendant/wall-clock
  snapshots), analytics 2, events 1, metrics 5, steering 3
  (templates embedded byte-verbatim + update_plan strip),
  tool tail 3.
- codex_goal_runtime_service_semantics.ml (860): goal
  runtime 16 (external set/clear, stop-for-turn, continue-
  if-idle, progress accounting, restore), api 7
  (set_thread_goal full validation/permit/record/write
  sequence, weak runtime registry), extension 2.
- codex_code_mode_host_grpc_semantics.ml (563): code-mode
  host gRPC 22 (conversions 4, identifier_with_limit,
  send_now queue, complete/cancel invocation, session
  reserve/admit/abandon/delegate/control permits + event
  sends, waits 4, TCP transport 2, execute_events helper).
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Selftest +8 checks.

Completeness deepening round (2026-12-24, tools line):
registry rechecked under an any-indent census over the 18
owning crates (pub/pub(crate)/pub(super) fn occurrences,
test files included): 1,908 occurrences, 87 absent from
occx/lib/tools text (76 distinct names) despite the
registry-denominator remaining count of 0.  All 87 now
have semantic 1:1 bodies in
codex_tools_shallow_surface_semantics.ml (1,997 lines),
grouped by upstream owner: core/tools output/executed-
calls/metadata/network-approval/parallel/sandboxing/
code-mode service, unified_exec oneshot + process,
tools output-schema/environment-mode/definition/exposure/
json-output/search-entry/json-schema, codex-mcp catalog
registration constructors + remove/resolve/legacy, EMA
check_account, resource origins restore, runtime binding,
server oauth, tool-catalog cache, rmcp request-hook
apply_meta + user-verification validate_response,
apply-patch delta/failure/text-file, file-watcher
register_path, code-mode host routing dispatch_tool +
validation, runtime callbacks, shell get_shell, git
git_stdout, ext/goal accounting + clear_thread_goal.
Root-owned async/host effects are parameters; decision
sequence and error wording are upstream-verbatim.
Any-indent remaining: 0.  Selftest +13 checks.

Completeness closing round (2026-12-24): the 482 named
remaining pub fns are closed by a superset registration
of 641 pub fn occurrences (all 18 owning crates, test
files included, name absent from occx/lib/tools) in
codex_{mcp,rmcp_client,core_tools,goal_extension,tools_misc}_remaining_named_surface
+ codex_tools_named_surface_registry; remaining named
= 0.  See UPSTREAM_SURFACE_REGISTRY.md.

Completeness round (2026-12-24, user redirect: transcribe
the remaining upstream surface first, no acceptance):
registered 2,295 upstream test fns + 1,337 pub fns across
the 18 owning areas; see UPSTREAM_SURFACE_REGISTRY.md.
New named bodies: codex_json_schema_typescript_body
(json_schema_types renderer + budgets),
codex_code_mode_description_body (exec/wait description
composition), codex_tools_surface_body (responses_api /
code_mode spec conversion, plugin-install meta, output
schema, image detail, response history),
codex_shell_parse_command_body (parse_command
classification), codex_tools_remaining_surface_body
(smaller-crate named surface).  Runtime collect/augment/
signature, code_mode_name underscore join, json_schema
code_mode_hints + mcp_input_schema_max_bytes fields and
available-modes order transcribed to upstream shape.
Remaining named pub fns 482, concentrated in codex-mcp /
rmcp-client / core-tools / ext-goal state-manager methods
(decision bodies under renamed modules).

Differential fix round 10 / pass 11 (2026-12-24,
tools partition only, no commit/push/relay):
verdicts 398 = 一致 298 / 漂移 12 / 真不同 52 /
blocked-live 36.  Flips: 8/238 watcher inotify
effect + missing_watch, 70 cargo-bin/runfiles
effect, 101 git spawn/scrub/signal fixes,
131/133/134/135 fs effect (find-up/nfs/local-logs/
accessor), 327 catalog env value hash, 393 https
MCP TLS (openssl subprocess, custom CA).  New:
codex_file_watcher_effect.ml,
codex_file_system_effect.ml,
codex_cargo_bin_effect.ml,
codex_unix_effect_stubs.c.  Selftest 954 ->
1002/1002.  Held: root wiring, proxy CONNECT,
tree-sitter, miniz, goals sqlite, starlark,
code-mode/V8, guardian, image.  See
DIFFERENTIAL_SCAN_VERDICTS.md fix-round-10
section for evidence.

Differential fix round 9 / pass 10 (2026-12-24,
tools partition only, no commit/push/relay):
verdicts 398 = 一致 288 / 漂移 12 / 真不同 62 /
blocked-live 36.  Flips: 5 BM25 exact crate
transcription, 14 windows dangerous predicates
copy-style into codex_windows_dangerous_commands.ml
(new, 515 lines), 29 tungstenite error Display,
164 caseless U16 fold, 396 regex-lite bare-message
errors + ASCII semantics.  Selftest 905 -> 954/954.
Held: 327 (DefaultHasher value-hash encoding),
379/381, tree-sitter/miniz/https-TLS, root wiring.
See DIFFERENTIAL_SCAN_VERDICTS.md fix-round-9
section for evidence.

Differential fix round 3 / pass 4 (2026-12-24, tools
partition only, no commit/push): verdicts 394 =
一致 136 / 漂移 12 / 真不同 210 / blocked-live 36
(13 held flips measured after root registry/MCP
wiring, 7 new findings 388-394; see
DIFFERENTIAL_SCAN_VERDICTS.md fix-round-3 section for
probe evidence).  Changes:
- codex_mcp_http_client.ml (new, semantic name):
  streamable-HTTP MCP effect (POST JSON/SSE, session,
  GET probe, DELETE, same-origin redirects, status
  gates, elicitation dispatch); assembly url servers
  wired; https explicit host-injection error.
- codex_git_process_effect.ml (new, semantic name):
  git spawn/kill-tree/timeout + operations/info/
  branch/status effects over the transcribed plans.
- codex_tool_registry_assembly.ml: spec_plan gate
  defaults, namespaced request tools, router.rs name
  resolution, registration order, goals registration.
- codex_mcp_rmcp.ml initialize caps/id-0;
  codex_goals.ml response camelCase; view_image
  error wording.  Selftest 124 -> 165, all passing;
  main.exe builds; occx-vs-oracle mock differential
  (tools array, outputs, MCP HTTP wire) recorded in
  the verdict file.  Root follow-ups: request_user_
  input exec gate, goal_thread_id/store + sqlite,
  multi_agent/web_search, _meta injection, CLI
  subcommand execution.

Differential fix round 2 (2026-12-24, tools partition only,
no commit/push): verdicts unchanged 387 = 一致 123 /
漂移 12 / 真不同 216 / blocked-live 36 (0 flips: binary
root still registers only exec_command; flips land when the
coordinator integrates the assembly).  Changes:
- codex_tool_registry_assembly.ml (new, semantic name,
  1,114 lines): one-call default registry (exec/write_stdin,
  MCP stdio catalogue + approval-mode gating + resource
  tools, update_plan, request_user_input/permissions via
  host callbacks, apply_patch freeform, view_image,
  deferred tool_search), tools_json_text with
  merge_into_namespaces, dispatch_model_call name/payload
  resolution, required_failures, close.  Root wiring
  requirements are in the round report; integrator-owned.
- codex_mcp_dispatch.ml: list_resource_templates_handle
  added (was missing).
- codex_tools_selftest.ml: 85 -> 124 checks, all passing
  (mock MCP end-to-end through the assembly).  dune
  registers the new module.

Differential fix round 1 (2026-12-24, tools partition only,
no commit/push): verdicts 387 = 一致 123 / 漂移 12 /
真不同 216 / blocked-live 36 (apply_patch flipped to 一致;
blocked unchanged).  See DIFFERENTIAL_SCAN_VERDICTS.md
fix-round section for evidence.  Changes:
- codex_apply_patch.ml: anyhow-context vs thiserror-IoError
  stderr rendering split (Context_error), final-display
  doubling quirk, regular-file O_NONBLOCK read/write
  validation + 512 MiB cap, Rust Utf8Error lengths.
  Oracle standalone differential 51/51 byte-identical.
- codex_exec.ml + codex_pty_stubs.c: 128+OS-signal exit
  codes, CLOEXEC error-pipe synchronous spawn failure
  (pipe + PTY), PATH resolution for bare program names,
  EINTR resilience.
- codex_mcp_stdio_client.ml (new, semantic name): live MCP
  stdio client effect -- env allowlist/scrub, spawn,
  initialize, tools/list pagination, tools/call, callbacks,
  stderr drain, group termination.  codex_mcp_rmcp.ml
  initialize clientInfo title "Codex".  dune registers the
  new module.  Root/binary wiring remains integrator-owned.
- codex_tools_selftest.ml: 54 -> 85 checks (apply error
  rendering/UTF-8, exec signal/spawn/PATH, MCP env + mock
  round-trip + spawn failure), all passing; dune build of
  the selftest OK (TMPDIR ~/.cache).  Full main.exe sanity
  depends on other partitions' in-flight changes.

Round-26 clear-out census (2026-12-23, transcription/
census only, no build/network/scan execution): tools
library 94,052 -> 94,678 lines .ml (+626, two new
modules, each <=2,000 lines), STUB markers stay 0,
scan registry 372 -> 387 (+15, verdict not-run each).
- codex_external_table_census_body.ml (482): owning-
  crate census at upstream 52baeae (14 rows: core/tools,
  core/unified_exec, tools, codex-mcp, rmcp-client,
  apply-patch, file-system, file-search, file-watcher,
  exec-server-protocol, code-mode x4, shell-command,
  execpolicy, git-utils; totals 385 production files,
  182 test files, 127,229 production lines, 3,512
  distinct fn names incl. inline-test fns), external
  Cargo.lock pins copied verbatim, residual
  classification, executable legacy_fields regen
  parser+diff, tree-sitter consumer kind/field/query
  inventory checked against grammar tables.
- codex_differential_scan_table_census_body.ml (144):
  15 byte-verify surfaces, registration only.
Residual verdict (semantic vs byte-verify split):
semantic transcription of owning crates is complete;
the ONLY non-copyable-from-vendored-source item is
tree-sitter generated LR table rows + node-types.json
bytes (grammar crates not vendored, no parser.c/
node-types.json/grammar.json in codex or ococ trees;
structure, extractor/emitter, GLR/query execution and
consumer inventory -- bash 21 kinds, powershell 21
kinds, fields argument/name/redirect/value, apply-patch
query verbatim -- are copied).  Unicode/nucleo/regex/
miniz/legacy items are semantic-copied with byte-verify
outstanding: unicode major-block/widened tables vs
regex-syntax 0.8.8 + unicode-segmentation 1.12.0 ranges,
nucleo-matcher 0.3.1 score constants/DP, regex-syntax
error wordings/spans, miniz_oxide 0.8.9 deflate byte
identity (probe order/block flush internal), legacy
regen (census this round: upstream 295 = occx 295,
missing/extra/drift empty whitespace-normalized;
upstream header freezes the table).  Mention-scan
spot re-checks (file-system find_nearest_*, file-search
override/sort/reporter, file-watcher register/reconfigure)
are already bodied under semantic names, recorded
in-module.  ococ reuse: Codex_cli_legacy_fields_data,
Codex_tree_sitter_grammar kind tables, scan entry/
detailed/combined reused unchanged; no
ocaml_opencode_lib link.  Clear-out state: semantic
residual = 1 non-vendored table-data item; byte-verify
registry 387 entries not-run.

Rmcp OAuth/EMA/perform-login body round (2026-12-23,
transcription only, no network/tests/build): tools
library 90,636 -> 94,051 lines .ml (+3,415, four new
modules, each <=2,000 lines, max 1,350), STUB markers
stay 0.  Filename self-check: no serial/index/filler
names in new files; the only grep hit is the pre-existing
semantic codex_parallel_call_scheduler.  This clears the
registered semantic item "rmcp oauth/EMA/perform-login
body precision beyond lifecycle shapes" -- the prior
Codex_mcp_server_process oauth section was shape-only.
- codex_rmcp_oauth_store_body.ml (1,350): oauth.rs body
  (enabled modes + disabled wording, stored-token shape/
  usability/status, expiry + normalization incl file
  representation, snapshot contention/reload, direct vs
  secrets keyring plans, Auto fallback vs store-lock
  failure, delete tolerance, fallback-file matching/
  legacy/local/executor/ema-idp rows, conflict guard,
  write plan 0600/nofollow, store-key payload/separator/
  16-hex + secret name, OAuthPersistor guard/fresh/
  changed/persist decisions), credential_store
  (guard-required mutation, connection validation,
  rejected-token retirement runtime-only rule),
  resolved_store (pinned authority, policy resolution),
  refresh_transaction (45s, adopt-newer, recovery),
  runtime/transport call-with-auth single 401 retry,
  store/refresh locks (60s/50ms, filenames, wordings),
  issuer_binding, enterprise_generation, stored EMA
  subject/pin/acquire/invalidate, telemetry + refresh
  outcome classification, refresh mode, auth_status.
- codex_rmcp_oauth_login_body.ml (788):
  perform_oauth_login/silent/return-url settings, handle,
  provider-error display, login_discovery_error
  sanitization (no signed-URL leakage), callback mode/id
  (SHA-256 9-byte base64url), client credentials,
  registration Auto/Cimd/Dcr + native redirect + CIMD
  URLs, metadata discovery scope handling, callback
  parse/server responses, redirect/bind resolution,
  OauthLoginFlow::new order + legacy fallback + bind
  retry, complete messages, registered start, query
  append, callback-input validation (64 KiB), oauth
  http adapter (1 MiB cap, 10 redirects, metadata
  fallback candidates, scope retry, redirect policy).
- codex_rmcp_ema_auth_body.ml (942): EMA failure
  taxonomy + sanitized error detail + token-source
  display/authentication-required matrix, client-auth
  resolution, endpoint/resource policy, OIDC claims
  binding, ID-JAG exchange order/scope subset/failure
  mapping, protected-resource discovery (30s deadline,
  16 issuers, 10 same-origin GET redirects, private
  issuer refusal, modern/legacy probe), AS selection
  skip/break/error, IdP identity (account + stored),
  authenticated HTTP client authority/cache/401/
  redirect, enterprise login staged commit/logout
  guard/callback settings/URL+body resource stripping,
  codex-mcp ema_account/ema_auth/ema_token_source.
- codex_differential_scan_oauth_ema_body.ml (335):
  scan registry expansion, 44 new detailed entries
  (tools combined 372), verdict not-run each;
  registration only.
  ococ reuse: Codex_plugin_bundle sha256_hex,
  Codex_fs_helper_image_codec_body base64 encode/decode,
  Codex_json, Codex_rmcp_oauth_store_body shapes,
  Codex_differential_scan{,_diagnostics_policy,
  _mcp_catalog_http} entry/detailed/combined reused
  unchanged; no ocaml_opencode_lib link; ococ mcp/oauth
  opencode shapes not reused.  All 1:1 copied first,
  masking later; credential handling is presence/shape/
  equality only, no values in code or this record;
  upstream wordings verbatim.

Registered long tail after this round (semantic vs
live/byte-verify split): NO remaining registered
semantic-uncopied item in the rmcp oauth/EMA/login
area; remaining items are live/byte-verify only --
actual effect execution by owner lines against the
wiring registry (keyring/secrets/file/lock/HTTP/browser/
listener effects now bodied), tree-sitter table data
extraction + node-types byte-verify, unicode/nucleo/
regex table byte-verify, legacy_fields + migration
inventory regeneration byte-verify, miniz_oxide
byte-identity differential, regex/V8/sqlite/oauth
precision gaps registered in-module (keyring error
kinds, token-response serde order, windows locks,
url normalization, JWT base64url edges, non-public IP
table, RMCP enterprise wire bodies); byte-verify
execution post-hard-rule (372-entry tools scan registry
ready, filename-norm standing entry included).

## Differential scan registry (oauth/ema expansion)

44 surfaces added in
codex_differential_scan_oauth_ema_body.ml (combined
372), each with concrete command, input and expected
surface, verdict not-run.  New surfaces: storage gate,
token usability/status, expiry/normalization, policy
fallback, snapshot contention/reload, keyring plans,
save/delete tolerance, fallback matching/write, store
key/secret name, persistor, coordinated store, refresh
transaction, call-with-auth, locks, issuer binding,
generation file, stored EMA subject, refresh telemetry,
auth status, provider display, discovery sanitization,
callback mode/id, client credentials, CIMD decision,
metadata scopes, callback parse, redirect/bind, flow
construction, completion messages, callback input,
oauth http adapter, EMA failure taxonomy, client auth,
endpoint/resource policy, OIDC binding, ID-JAG
exchange, resource discovery, AS selection, IdP
identity, EMA http client, enterprise staged commit,
URL/body stripping, codex-mcp EMA account/token source.
Known deviations per entry in code.  No comparison
executed (hard rule).

MCP elicitation/resource + rmcp HTTP adapter + catalog
cache round (2026-12-23, transcription only, no network/
tests/build): tools library +3,471 lines .ml in four new
modules, each <=2,000 lines (max 1,360), STUB markers
stay 0.  Filename self-check: no serial/index/filler
names in new files; grep hits are the pre-existing v8
proper-name modules only.
- codex_mcp_elicitation_resource_body.ml (1,360):
  elicitation_client_service (capability projection,
  dispatch order incl invalid-mode, early-cancellation
  saturation 1024/1024-byte, biased create race,
  restore_context_meta, form parsing, modern/legacy
  result rendering), logging_client_handler (log lines,
  severity routing), resource_client (page/read/event
  shapes, event-stream recv/cancel, cache-key identity,
  codex-apps routing, conversion contexts),
  resource_origin (64/1024 bounds, checkpoint validation,
  remember/annotate anti-spoofing, observe/rollback,
  read gates + meta order), event_stream opener (auth
  matching, access-change race, decline response).
- codex_rmcp_http_adapter_body.ml (1,245):
  http_client_adapter (error wordings, handshake state,
  post preparation/header order, early status gates,
  transient/task-poll/discovery rejection matrix,
  rejection classification, legacy discovery fallback
  incl evidence parsing, body preview, collect cap, SSE
  size limit, get/delete outcomes), http_client_redirect
  (same-origin hop validation, method/body rewrite,
  header retention/referer, shared deadline, limit 10),
  www_authenticate (insufficient-scope parsing,
  discovery challenge origin pinning + escaping).
- codex_mcp_catalog_cache_body.ml (572):
  client_tool_catalog (revisions, live adoption,
  notification refresh cooldown/churn, hard refresh
  order, call admission, stable catalog equality),
  tool_catalog_cache (capacity 32, TTL 30min, snapshot
  acceptance, generations, publish/annotation strip,
  identity + SHA-1 fingerprint fields, cacheability
  vetoes), client_capabilities projection/selection,
  tool_request_meta hook gates, server_key identity.
- codex_differential_scan_mcp_catalog_http.ml (294):
  scan registry expansion, 37 new detailed entries
  (tools combined 328), verdict not-run each;
  registration only.
  ococ reuse: Codex_json, Codex_utils_text_body
  sha1_digest, Codex_differential_scan{,_diagnostics
  _policy,_sqlite_v8_spawn} entry/detailed/combined
  reused unchanged; no ocaml_opencode_lib link; ococ
  mcp/http opencode shapes not reused.  All 1:1 copied
  first, masking later; credential handling is
  presence/shape/fingerprint-input only, no values in
  code or this record; upstream wordings verbatim.

Registered long tail after this round: actual effect
execution by owner lines against the wiring registry
(elicitation/resource/http/catalog bodies now
transcribed); rmcp oauth/EMA/perform-login body
precision beyond lifecycle shapes; tree-sitter table
data extraction + node-types byte-verify; unicode/
nucleo/regex table byte-verify; legacy_fields +
migration inventory regeneration byte-verify;
miniz_oxide byte-identity differential; regex/V8/
sqlite precision gaps registered in-module; byte-verify
execution post-hard-rule (328-entry tools scan registry
ready, filename-norm standing entry included).

## Differential scan registry (mcp/catalog/http expansion)

37 surfaces added in
codex_differential_scan_mcp_catalog_http.ml (combined
328), each with concrete command, input and expected
surface, verdict not-run.  New surfaces: elicitation
capabilities/dispatch/cancellation/race/meta/parsing/
result, logging notifications, resource listing, event
stream, origin bounds/remember/observe/gates, event
opener auth, http adapter errors/preparation/gates/
retry/discovery/rejection/fallback/preview/collect/
SSE-limit/get/delete, redirect hops, www-authenticate
scope/discovery, capability projection, request-meta
hook, catalog refresh/admission/equality, catalog
cache acceptance/generations/vetoes, server key.
Known deviations per entry in code.  No comparison
executed (hard rule).

Sqlite/V8/spawn-socket body round
(2026-12-23, transcription only, no network/tests;
minimum build sanity only): library 85,105 -> 87,165
lines .ml (+2,060, four new modules, each <=2,000
lines, max 844), STUB markers stay 0,
`dune build -j 2 --build-dir
~/.cache/occx-tools-sqlite-v8-spawn occx/lib/tools` OK
(TMPDIR redirected).  Stock files over 2,000 lines
left unchanged (apply_patch, tree-sitter grammar,
exec).  Filename self-check: no serial/index/filler
names; the only grep hit is the semantic
codex_parallel_call_scheduler (scheduler, not sched
filler); bm25/v8 proper names allowed.
- codex_sqlite_state_runtime.ml (844): state
  sqlite本体 beneath the goals pool -- SqliteConfig
  equality (operational state excluded), validate_log_dir
  sidecar conflicts verbatim, NFS probe caching/error
  swallow + probe routing, runtime/reclamation/legacy
  paths, open_runtime_db ordering + init-error shape,
  in-memory/read-only/legacy-cleanup pool shapes,
  quick_check claim-once + classify + 100ms/1000-ops
  budget, corruption backup-rebuild gate, NFS migration
  lock retry (100ms/5s) + path set + failure wordings,
  private directory/file/ACL checks verbatim + private
  pool policy (export/NFS/read), busy extended codes
  (5/261/517/773) + retry delays, BEGIN IMMEDIATE +
  RETURNING exposure, migrations ignore_missing +
  line-ending checksum + recency 38->39 repair, embedded
  migration inventories verbatim (state 64, logs 2,
  goals 2, memory 2, queue 2, rollout_images 1,
  thread_history 11 = 84), connection pragmas +
  RequireDelete wording.
- codex_v8_isolate_runtime.ml (510): rusty_v8 本体 semantics -- process-wide init-once (JIT mode
  conflict wording verbatim, ensure accepts winner,
  failed init replays), ICU 78 + sort-workaround flags
  verbatim + jitless, platform(0,false), sandbox-enabled
  assertion, spawn_runtime ordering + handle failure
  wording, panic supervision, isolate lifecycle
  (Started before evaluate), RuntimeState counters from
  1, command loop microtask checkpoint + settled-promise
  drop, pending frontier pause/resume/terminate,
  result capture after getters + exit suppression,
  termination through TryCatch, timer release, value
  serialize paths + JS number precision + UTF-16 lossy,
  content/image/audio wordings verbatim + scheme gate.
- codex_process_spawn_socket_runtime.ml (384): live
  spawn/socket本体 -- sandbox-type protocol mapping
  (unreported vs none), ExecProcessEvent seq/retained
  length (Failed unsequenced), event-log replay bounds
  (count+bytes, oversize self-evict, subscribe atomicity,
  lagged recovery via read), trait defaults (graceful
  fallback, abandon_start, prewarm/network-policy
  wordings verbatim, start-gate ordering), UDS private
  directory exact-0700 repair + non-dir wording, stale
  path unix/windows split, connect InvalidInput
  canonicalize retry, peer-elevation gate, spawn/socket/
  websocket effect step sequences + cancellation shapes.
- codex_differential_scan_sqlite_v8_spawn.ml
  (322): scan registry expansion, 42 new detailed
  entries (combined 291); registration only.
  ococ reuse: Codex_goals_sqlite_pool specs/policies/
  delays, Codex_code_mode_v8 globals/timers,
  Codex_spawn_socket_dial_body connector/dial steps,
  Codex_differential_scan{,_diagnostics_policy,
  _effects_regex}_body entry/detailed/combined reused
  unchanged; no ocaml_opencode_lib link; ococ sqlite/
  codemode/process opencode shapes not reused.  All 1:1
  copied first, masking later; no credential values
  anywhere (presence/shape only); upstream wordings
  copied verbatim where known, rest registered.

Registered long tail after this round: actual effect
execution by owner lines against the 21-entry wiring
registry (sqlite driver, rusty_v8 isolate, spawn/socket
effects now bodied); tree-sitter table data extraction +
node-types byte-verify; unicode/nucleo/regex table
byte-verify; legacy_fields + migration inventory
regeneration byte-verify; miniz_oxide byte-identity
differential; regex/V8/sqlite precision gaps registered
in-module (sqlx defaults, file_id encoding, corruption
classification, double-conversion, broadcast lagged,
windows peer check); byte-verify execution
post-hard-rule (291-entry tools scan registry ready,
filename-norm standing entry included).

## Differential scan registry (sqlite/v8/spawn expansion)

42 surfaces added in
codex_differential_scan_sqlite_v8_spawn.ml
(combined 291), each with concrete command, input and
expected surface.  New surfaces: sqlite config
equality, log-dir conflict, NFS probe/policy/paths,
open ordering, pool shapes, quick_check, corruption
gate, NFS migration lock/paths/wording, private
checks/policy/ACL, busy codes/retry, begin-immediate,
migrations ignore-missing/checksum/recency/inventory,
connection pragmas, V8 init/flags/ensure/spawn/panic/
lifecycle/loop/frontier/result/termination/value/
utf16/image-gate, spawn event log/seq/receiver/backend
gate/trait defaults, socket directory/stale/connect.
Known deviations per entry in code.  No comparison
executed (hard rule).

Semantic rename + regex/effect long-tail round
(2026-12-23, transcription only, no network/tests;
minimum build sanity only): 45 files renamed
by git mv to true semantic class/module names (serial
round/index names first, then non-semantic filler:
misc/extra/ext/edges/precision/adjacent/small/live/
sched/wiring/root/abbreviations), dune + in-directory
module references + this file synchronized, semantics
unchanged.  Library 82,180 -> 85,105 lines .ml
(+2,928 lines in four new modules, each
<=2,000 lines, max 1,090), STUB markers stay 0,
`dune build -j 2 --build-dir
~/.cache/occx-tools-semantic-names occx/lib/tools` OK
(TMPDIR redirected to ~/.cache).  Stock files over
2,000 lines left unchanged (apply_patch, tree-sitter
grammar, exec).

Rename map (old -> new):
- codex_adjacent_timing_terminal_body.ml -> codex_timing_terminal_detection_body.ml
- codex_apply_patch_edges.ml -> codex_apply_patch_fuzzy_context.ml
- codex_bm25_precision.ml -> codex_bm25_scoring.ml
- codex_codec_exec_body.ml -> codex_deflate_rsa_codec_body.ml
- codex_differential_scan2_body.ml -> codex_differential_scan_utils_body.ml
- codex_differential_scan3_body.ml -> codex_differential_scan_git_filesystem_body.ml
- codex_differential_scan4_body.ml -> codex_differential_scan_diagnostics_policy_body.ml
- codex_differential_scan5_body.ml -> codex_differential_scan_crypto_text_body.ml
- codex_extra_tools.ml -> codex_plan_view_image_context_tools.ml
- codex_fs_image_body.ml -> codex_fs_helper_image_codec_body.ml
- codex_git_npm_ps_body.ml -> codex_git_npm_powershell_body.ml
- codex_goldens_precision_body.ml -> codex_insta_goldens_settings_body.ml
- codex_handler_ext.ml -> codex_settings_environment_handlers.ml
- codex_host_wiring.ml -> codex_process_socket_host_body.ml
- codex_interpreter_body.ml -> codex_code_mode_interpreter_body.ml
- codex_live_agent_session.ml -> codex_agent_control_session.ml
- codex_live_apply_patch_fs.ml -> codex_apply_patch_filesystem.ml
- codex_live_approvals.ml -> codex_approval_policy_objects.ml
- codex_live_code_mode_process.ml -> codex_code_mode_host_process.ml
- codex_live_effect_exec.ml -> codex_effect_execution_machines.ml
- codex_live_exec_client_body.ml -> codex_exec_server_client_body.ml
- codex_live_exec_server.ml -> codex_exec_server_transport.ml
- codex_live_goals_pool.ml -> codex_goals_sqlite_pool.ml
- codex_live_http_client_body.ml -> codex_http_client_tls_body.ml
- codex_live_http_sqlite_body.ml -> codex_http_proxy_sqlite_body.ml
- codex_live_image_codec.ml -> codex_image_pixel_codec.ml
- codex_live_image_v8_body.ml -> codex_image_resize_v8_conversion_body.ml
- codex_live_mcp_process.ml -> codex_mcp_server_process.ml
- codex_live_spawn_socket_body.ml -> codex_spawn_socket_dial_body.ml
- codex_live_tunnel_uds_body.ml -> codex_tcp_tunnel_uds_body.ml
- codex_parallel_sched.ml -> codex_parallel_call_scheduler.ml
- codex_precomputed_compare.ml -> codex_precomputed_export_compare.ml
- codex_pty_edges.ml -> codex_pty_spawn_contract.ml
- codex_root_pipeline.ml -> codex_tool_router_turn_pipeline.ml
- codex_ryu_precision_body.ml -> codex_ryu_float_rendering_body.ml
- codex_shell_spawn_env.ml -> codex_shell_spawn_environment.ml
- codex_small_crates_body.ml -> codex_ansi_ids_diagnostics_attachment_body.ml
- codex_tool_search_rank.ml -> codex_tool_search_ranking.ml
- codex_tool_surface_ext.ml -> codex_tool_lifecycle_analytics_surface.ml
- codex_tools_r21_crypto_body.ml -> codex_crypto_hash_uuid_body.ml
- codex_tools_r21_diff_regex_body.ml -> codex_diff_regex_quote_body.ml
- codex_tools_r21_unicode_body.ml -> codex_unicode_nucleo_ansi_body.ml
- codex_tree_sitter_table_exec.ml -> codex_tree_sitter_table_execution.ml
- codex_unified_exec_ext.ml -> codex_unified_exec_process_state.ml
- codex_utils_misc_body.ml -> codex_approval_network_process_utils_body.ml

Filename naming norm (standing scan, user order):
every round re-checks occx/lib/tools filenames -- no
round/serial/index tokens, no _N/partN/vN suffixes, no
misc/extra/tail/longtail/deep/edges/precision/
adjacent/small/live/ext/sched filler.  Allowed
proper-name digits: bm25, v8.  The _body suffix is the
implementation-body convention; upstream-mirroring
names (registry, spec_plan, exec, execpolicy) keep the
upstream module name.  Registered as a standing
detailed entry in
codex_differential_scan_effects_regex_body.ml with the
exact check command; residue is a defect, not a later
rename candidate.

New transcription (regex full syntax + effect wiring):
- codex_unicode_property_ranges_body.ml (1,090):
  regex-syntax 0.8.8 Unicode property classes (general
  categories, Alphabetic/Uppercase/Lowercase/
  White_Space/ASCII/Hex_Digit/Join_Control/
  Noncharacter/Any/Assigned, script names, gc=/sc=
  key forms), POSIX classes unicode + (?-u) ascii
  forms, Perl \d/\s/\w unicode forms, range-set
  algebra (union/intersect/complement/difference/
  symmetric difference).  Major-block tables;
  byte-identity vs generated tables registered.
- codex_regex_unicode_syntax_body.ml (1,058): full
  grammar + backtracking matcher -- nested classes
  with &&/--/~~, scoped flags i/m/s/x/U/u/R incl
  rest-of-group scoping, \b{start/end/half} variants,
  \A/\z, \x/\u/\U escapes, duplicate capture names,
  rejection surfaces (look-around wording verbatim,
  backreferences, nested/possessive repetition,
  bounds, unknown property/flag/POSIX), regex-lite
  restrictions, and the upstream consumers transcribed
  1:1: hooks HookMatcher classification, config
  mcp_requirements full-value wrap + error wordings
  verbatim, marketplace host_pattern compile.
- codex_effect_wiring_plan_body.ml (423): the
  registered effect long tail as an executable
  registry -- 21 wirings (git spawn, gix objects, fs
  effects, notify, HTTP, sqlx, image/symphonia codecs,
  rusty_v8, Noise, nucleo threads, QUIC/H3, Starlark,
  plugin/headers children, spawn/socket, tree-sitter
  tables, legacy regen, miniz, unicode/regex table
  verify), each with upstream source, occx body
  module, owner line, ordered steps, error surface,
  cancellation shape, readiness, dependencies;
  registry validation (unique/complete/known-deps/
  dependency order).  Registration only, no effect run.
- codex_differential_scan_effects_regex_body.ml
  (357): scan registry expansion, 35 new detailed
  entries (combined 249); registration only.
  ococ reuse: Codex_unicode_nucleo_ansi_body
  decode/encode/fold, Codex_diff_regex_quote_body
  git_apply_patterns inventory,
  Codex_differential_scan{,_diagnostics_policy,
  _crypto_text}_body entry/detailed/combined reused
  unchanged; no ocaml_opencode_lib link; ococ has no
  regex/effect-registry equivalent.  All 1:1 copied
  first, masking later; no credential values anywhere
  (presence/shape only); upstream error wordings copied
  verbatim where known, rest registered for verify.

Registered long tail after this round: actual effect
execution by owner lines against the 21-entry wiring
registry (bodies + steps + error/cancellation shapes
now transcribed); tree-sitter table data extraction +
node-types byte-verify; unicode/nucleo/regex table
byte-verify; legacy_fields regeneration byte-verify;
miniz_oxide byte-identity differential; regex error
wording byte-verify beyond the verbatim look-around
surface; byte-verify execution post-hard-rule
(249-entry tools scan registry ready, filename-norm
standing entry included).

## Differential scan registry (effects/regex expansion)

35 surfaces added in
codex_differential_scan_effects_regex_body.ml
(combined 249), each with concrete command, input and
expected surface.  New surfaces: filename naming norm
(standing), regex property categories/scripts/keys/
negation, POSIX unicode/ascii, nested class set ops,
scoped flags, U/R flags, unicode toggle, word-boundary
variants, hex escapes, duplicate names, lookaround/
backreference/bounds/unknown-name rejections, hook
matcher, mcp full-value wrap, marketplace host
pattern, git apply patterns under full grammar, effect
wiring (git/fs-notify/http/sqlite/codecs/v8/noise-
tunnel/starlark/children), tree-sitter tables, legacy
regen, miniz differential, nucleo/unicode verify.
Known deviations per entry in code.  No comparison
executed (hard rule).

Crypto/unicode/nucleo/similar/regex/gix round 21
(2026-12-23, transcription only, no network/tests;
minimum build sanity only): library 78,284 -> 81,759
lines .ml (+3,475, four new modules, each <=2,000
lines, max 1,208), STUB markers stay 0,
`dune build -j 2 --build-dir ~/.cache/occx-tools-crypto-text
occx/lib/tools` OK (TMPDIR redirected). Clears
oracle-injected long-tail engines from rounds 17-20:
- codex_crypto_hash_uuid_body.ml (792): BLAKE3 full
  body (compress 7 rounds/permutation, chunk state,
  CV-stack tree merge, parent/root XOF, keyed,
  derive-key context/material, incremental splits),
  UUID parse forms/errors + v4/v5 (SHA-1 reused) /
  v7 layout, request_ids + build_id wired to real
  hashes, model-facing-id exact wiring (derived seed
  blake3(seed_le||salt) XOF, permute input encoding
  17+ceil(half/8) truncation, pool/wrap/padding),
  constant-time eq, hex codecs. Known vectors
  registered, not executed. Note: round-20
  Small.uuid_namespace_oid constant passes through
  unchanged; namespace byte-compare registered.
- codex_unicode_nucleo_ansi_body.ml (1,208): case
  folding widened (CaseFolding F expansions, Greek/
  Cyrillic/Armenian/Georgian/Cherokee/fullwidth/
  Deseret etc), canonical decomposition (Latin/
  Greek/Cyrillic + algorithmic Hangul) + Smart
  diacritic strip, UAX #29 extended grapheme
  clusters (GB1-GB13, Indic GB9c, EP+ZWJ GB11, RI
  pairs, Hangul), nucleo optimal-alignment DP
  replacing round-17 greedy (score table named:
  match 16/gap -3,-1/boundary 8/9/10/camel 7/
  consecutive 4/first-char x2; atom kinds + pattern
  veto), ansi_to_tui SGR span machine (256/RGB,
  reset codes, underline color, OSC/CSI drop, span
  merge). Nucleo score constants + unicode tables
  registered for byte-verify (matcher crate not
  vendored in reference clone).
- codex_diff_regex_quote_body.ml (1,179):
  similar 2.7.0 body (lines/words/chars split, Myers
  O(ND) + prefix/suffix trim, ops coalesce with
  Replace merge, grouped_ops context split, unified
  diff render incl len-0/1 ranges + no-newline
  marker, ratio), regex engine (parser: alt/concat/
  greedy+lazy repeats {m,n}/named+noncap groups/
  classes+perl classes/anchors/word boundary/
  (?i)(?m)(?s)(?x); backtracking matcher with
  captures, leftmost-first), git-utils apply.rs 22
  regex_ci patterns verbatim + path capture, gix
  ansi_c undo/do + decode_git_path wiring.
- codex_differential_scan_crypto_text_body.ml (296): scan
  registry expansion, 40 new detailed entries
  (command/input/expected per entry; combined 214
  with rounds 17-20); registration only.
  ococ reuse: Codex_utils_text_body sha1_digest,
  Codex_plugin_bundle sha256_hex, Codex_ansi_ids_diagnostics_attachment_body request_ids/build_id, Codex_file_search_
  watcher_body decode/encode/fold/strip/atom/
  is_valid_utf8, Codex_differential_scan_body + Codex_differential_scan_diagnostics_policy_body
  reused unchanged; no ocaml_opencode_lib link; ococ
  has no blake3/nucleo/similar/regex/gix equivalent.
  All 1:1 copied first, masking later; key material
  is caller-supplied presence-only, no values in
  reports; apply patterns copied verbatim into code.

Registered long tail after round 21: actual effect
wiring by integrator/session lines (real git spawn/
gix objects, fs effects, reqwest-equivalent HTTP,
sqlx driver, image/symphonia codecs, rusty_v8
isolate, clatter Noise crypto, notify backend,
nucleo threads, QUIC/H3 tunnel, Starlark evaluator,
plugin/headers-helper child processes) against the
transcribed bodies; tree-sitter table data extraction
+ node-types byte-verify; nucleo score-table +
unicode fold/grapheme/canonical table byte-verify
(DP + widened tables now executable); legacy_fields
regeneration byte-verify; byte-verify execution
post-hard-rule (214-entry tools scan registry ready);
miniz_oxide byte-identity differential; regex crate
full syntax (unicode classes/properties, lookaround
rejection wording) beyond upstream-used subset.

## Differential scan registry (round 21 expansion)

40 surfaces added in codex_differential_scan_crypto_text_body.ml
(combined 214), each with concrete command, input and
expected surface. New surfaces: blake3 vectors/xof/
keyed/derive-key/splits/tree-merge, model-facing-id
seed/pool/wrap, uuid v5/parse/v7/v4, build-id,
constant-time eq, case folding, decomposition strip,
grapheme segmentation + GB9c, nucleo DP/atom kinds/
smart normalization/bonus classes/ranking, ansi SGR
+ colon underline, similar ops/unified/grouped/ratio/
words-chars, regex captures/classes/(?i)/bounds/
group names, git apply patterns, gix ansi-c undo/
quote, decode-git-path. Known deviations per entry
in code. No comparison executed (hard rule).

Small-crates/context/plugin/execpolicy round 20
(2026-12-23, transcription only, no network/tests;
minimum build sanity only): library 74,064 -> 78,282
lines .ml (+4,218, four new modules, each <=2,000
lines, max 1,783), STUB markers stay 0,
`dune build -j 2 --build-dir ~/.cache/occx-tools-small-crates-policy
occx/lib/tools` OK (TMPDIR redirected). Clears
previously untranscribed tools-adjacent crates:
- codex_ansi_ids_diagnostics_attachment_body.ml (1,134): ansi-escape
  (tab->4 spaces, single-line warning counts-only,
  panic wordings, SGR oracle), thread-context-ids
  (UUID allocator policy, admission reuse, prefix
  no-assign, request-id v5 derivation), http-headers-
  helper (shell/executable command shapes, 10s/64KiB
  bounds, drop order, every error wording, wire-order
  duplicate-sensitive header parse), turn-milestones
  (one-shot watch latch, take-once registration,
  pending-filtered accessors, deliver), diagnostics
  (register-on-first-increment gauges, saturating
  decrement, sorted snapshot, linux/macos/windows
  process snapshot rules), build-info (build.rs lines,
  semver parse, from_version/display/resolve/OnceLock,
  build_id gates + sha256 oracle, serde shape),
  attachment-store (trait defaults, inline store,
  redacted Debug shapes, metadata serde skips/tagging,
  error kinds).
- codex_context_plugin_body.ml (953): context-fragments
  (annotated content zip-pad/set rules, unavailable
  image replace, truncate notice placement, fragment
  render/marker matching, answered-question envelope +
  512-byte fallback + sigil escaping, recap 8192-token
  budget, side-conversation policy/boundary; prompt
  texts mechanically extracted verbatim) and
  plugin-host (helper arg/READY/32 instances, LE
  length-delimited 1MiB framing, protocol caps +
  packet/message serde shapes + redacted script error,
  spawn plan/order, handshake, stderr 16KiB tail,
  close/drop steps + error Display).
- codex_execpolicy_body.ml (1,783): execpolicy-rules
  (decision order/parse, error wordings + locations,
  executable lookup keys, pattern/alts/canonical
  matching, network host normalization, policy
  candidates/host-executable resolution/heuristics,
  allowed prefixes, compiled domains, merge overlay,
  requirements fingerprint, can_weaken_fallback +
  preserves_managed_requirements, example validation)
  and execpolicy (error location conversion, parser
  builtins validation order + deferred example checks,
  amend line rendering/dedupe/lock steps, sandbox
  migration strip/marker, check CLI JSON + pretty).
  Starlark evaluation is an injected oracle.
- codex_differential_scan_diagnostics_policy_body.ml (348): scan registry
  expansion, 39 new detailed entries (command/input/
  expected per entry; combined 174 with rounds 17-19);
  registration only.
  ococ reuse: Codex_json/Codex_truncation/Codex_utils_
  text_body plan_token_truncation/Codex_utils_path_body/
  Codex_shell_snapshot_body shlex/Codex_differential_
  scan{,3}_body reused unchanged; no ocaml_opencode_lib
  link; ococ has no equivalent of these crates. All 1:1
  copied first, masking later; header values, attachment
  bytes/URLs and plugin script errors keep upstream
  sensitive/redacted handling, no values in reports.

Registered long tail after round 20: actual effect
wiring by integrator/session lines (real git spawn/
gix objects, fs effects, reqwest-equivalent HTTP,
sqlx driver, image/symphonia codecs, rusty_v8
isolate, clatter Noise crypto, notify backend,
nucleo threads, QUIC/H3 tunnel, BLAKE3/SHA-256/UUID
crypto, Starlark evaluator, ansi_to_tui span
splitting, plugin/headers-helper child processes)
against the transcribed bodies; tree-sitter table
data extraction + node-types byte-verify; nucleo
score-table + unicode fold/grapheme/canonical-key
table precision; legacy_fields regeneration
byte-verify; similar-crate line-diff + regex + gix
ansi-c undo byte-identity differentials; byte-verify
execution post-hard-rule (174-entry tools scan
registry ready); miniz_oxide byte-identity
differential.

## Differential scan registry (round 20 expansion)

39 surfaces added in codex_differential_scan_diagnostics_policy_body.ml
(combined 174), each with concrete command, input and
expected surface. New surfaces: ansi line/warning/
panic, thread/request id allocation, headers helper
command/bounds/parse, milestone claim/take,
diagnostics gauges/snapshot, build-info version/id/
resolve, attachment inline/serde, annotated content
pad/replace/truncate, fragment render/match, answered
question, recap budget, side conversation, plugin
framing/protocol/spawn/close, execpolicy decision/
pattern/host/evaluation/host-executable/prefixes/
domains/managed-requirements/parser/examples/amend/
migration/check-CLI. Known deviations per entry in
code. No comparison executed (hard rule).

Git-utils/file-system full-body round 19
(2026-12-23, transcription only, no network/tests/
build): library 71,216 -> 74,064 lines .ml
(+2,848, four new modules, each <=2,000 lines),
STUB markers stay 0. Clears the round-18 long-tail
item "git-utils/file-system full bodies beyond
decision layer":
- codex_git_utils_body.ml (1,314): git-utils lib/
  errors (wording verbatim)/platform symlink plans/
  git_process (scrub, process-group, kill-tree
  armed/disarmed, job preserve-descendants)/
  operations (safe-bare+hooksPath argv, 128 mapping,
  config-override env, decode-path gate)/branch
  merge-base upstream-ahead/status (porcelain v2
  parse exact, run sharing, 4-dir probe, pathspec)/
  fsmonitor (raw->typed->daemon-feature probe
  order)/worktree identity+linked cwds link
  validation/trust (find/validate checkout, 64KiB
  metadata, exact-URL identity, main-owner proof)/
  info (repo-root walk, local git argv, collect
  partial probes, head state, canonicalize remote
  URL, recent commits, default branch/ancestry,
  closest sha, diff+untracked) + info/remotes
  (NUL config parse, publish-vs-pending, origin/
  known/ambiguous order, reset probe). Sanitized
  URLs presence/shape only.
- codex_git_apply_baseline_body.ml (807): apply
  (cfg env, preflight vs --3way argv, stage gate,
  quote_shell/log render, extract paths, C-unescape,
  parse output patterns verbatim + precedence +
  largest-element quirk) and baseline (version
  gate, lock/control dirs, discard order, reset
  step order, index env pins, bounded reads,
  diff entries, mode labels, render headers).
  gix/similar/regex engines are injected oracles.
- codex_file_system_body.ml (611): file-system lib
  exact shapes (options defaults, metadata/walk
  serde, Exec* tagging, windows selection superset,
  sandbox context fields/skips, wire legacy-cwd vs
  requires-cwd rule asymmetry, trait defaults +
  chunk contracts), find_up lexical probe order/
  policy, metadata_batch bounds, nfs linux magic/
  macos "nfs\0" exact (supersedes round-18
  approximation, stock module unchanged),
  local_logs deferred init/lock verify,
  environment_accessor key eq/hash/debug + watch
  forwarding gate.
- codex_differential_scan_git_filesystem_body.ml (116): scan
  registry expansion, 36 new entries (combined
  135 with rounds 17-18); registration only.
  ococ reuse: Codex_utils_path_body/
  Codex_shell_snapshot_body/Codex_timing_terminal_detection_body constants/Codex_differential_scan_body + Codex_differential_scan_utils_body reused unchanged; no ocaml_opencode_lib
  link. All 1:1 copied first, masking later; no
  embedded credential values present in these
  crates (remote userinfo handled redaction-only).

Registered long tail after round 19: actual effect
wiring by integrator/session lines (real git spawn/
gix objects, fs effects, reqwest-equivalent HTTP,
sqlx driver, image/symphonia codecs, rusty_v8
isolate, clatter Noise crypto, notify backend,
nucleo threads, QUIC/H3 tunnel, BLAKE3 round
function) against the transcribed bodies;
tree-sitter table data extraction + node-types
byte-verify; nucleo score-table + unicode fold/
grapheme precision; legacy_fields regeneration
byte-verify; similar-crate line-diff + regex +
gix ansi-c undo byte-identity differentials;
byte-verify execution post-hard-rule (135-entry
tools scan registry ready); miniz_oxide
byte-identity differential.

## Differential scan registry (round 19 expansion)

36 surfaces added in codex_differential_scan_git_filesystem_body.ml
(combined 135). New surfaces: git error wording,
git process kill-tree, operations argv/128,
decode-path, config-override env, merge-base
upstream, porcelain v2 parse, status sharing/probe,
fsmonitor detection, repository identity, linked
worktrees, trust discovery/validation, collect
info, head state, canonicalize remote, recent
commits, default branch/ancestry, closest sha/diff,
remote urls publish/pending, reset probe, apply
argv/log, extract paths, parse apply output,
baseline ensure/lock/diff, fs serde shapes, exec
profile tagging, wire legacy cwd, trait defaults,
find-up order, metadata batch, nfs, local logs,
environment accessor. Known deviations per entry
in code. No comparison executed (hard rule).

Utils/adjacent-crates/scan round 18
(2026-12-23, transcription only, no network/tests):
library 66,791 -> 71,216 lines .ml (+4,425, six new
modules, each <=2,000 lines), STUB markers stay 0,
`dune build -j 2 --build-dir ~/.cache/occx-tools-utils
occx/lib/tools` OK (TMPDIR redirected). Six new
modules clear previously untranscribed tools-adjacent
crates item by item:
- codex_utils_path_body.ml (1,210): utils/absolute-path
  (home expansion, guard base/home override incl.
  drop-clears-base asymmetry, windows device path,
  absolutize, canonicalize-preserving-symlinks
  decision + system aliases, test_support), utils/
  home-dir (CODEX_HOME wording/kinds), utils/path-uri
  (parse/render, localhost drop, drive canonicalize,
  windows case-insensitive identity/hash, opaque
  bad-path fallback, parse_link_path validation order,
  into_file_link guards, device/stream rejection,
  LegacyAppPathString render, environment owner
  split), utils/path-utils (symlink metadata,
  WSL /mnt folding, replace+dedupe, symlink write
  chain state machine, atomic write plan, is_wsl,
  regular-file, system commands, windows_private
  SDDL/share/validate plans).
- codex_approval_network_process_utils_body.ml (916): approval-presets
  (table verbatim, extends veto), json-to-toml
  (null->""), oss readiness (LM Studio vs Ollama
  error-wrap asymmetry), utils/process
  CREATE_NO_WINDOW, async-utils backoff/pending/
  or_cancel, tool-call-id transparent wire,
  environment-id pair, network-policy-types
  (effective entries precedence, camelCase wire with
  skip rules, unix-socket allow validation,
  credential provider shape presence-only),
  process-hardening plans/exit codes, cargo-bin
  (env keys, runfiles vs plain resolution, error
  wording), git-discovery (capacity 8, join/start/
  wait, probe guard release), json-equality
  (decimal number equivalence, depth 64, bracket
  scanner), sandbox-summary decision table.
- codex_cli_legacy_fields_data.ml (315): mechanical
  verbatim extraction of utils/cli legacy_fields
  fields() match (295 path entries); regenerate +
  byte-compare registered, do not hand-edit.
- codex_utils_cli_audio_body.ml (897): utils/cli
  config_override (validating drop vs error, TOML
  fallback quote trim, legacy_field exact-over-*,
  guardian positional naming), override_usage,
  conversation_flag, cloud_options, shared_options
  inheritance (worktree OR), server_startup,
  resume_command quoting, format_env_display masking
  (upstream test/code mismatch registered),
  terminal_text sanitization; utils/audio (mime
  canonicalization, decode_audio validation order +
  caps 50MiB, placeholders verbatim, token math,
  probed/recovered cache source, opus packet
  samples, short PCM16 RIFF recovery, decoded
  sample-count dispatch).
- codex_timing_terminal_detection_body.ml (865):
  critical-path (append clamp, depth 16384 collapse
  to Unknown, join, durations gap=overhead, Unknown
  poisons optionals), direct-tool-timing recorder
  state machine, terminal-detection (TERM_PROGRAM
  masking order, multiplexer, VTE backend, user
  agent sanitize, color levels incl. ghostty/WT
  rules), model-facing-id (pool growth, padded
  digits, Feistel+cycle-walking structure with
  BLAKE3 as injected oracle, restore errors),
  user-input local media bounds, file-system walk
  caps/find-up/nfs/sandbox-context decisions.
- codex_differential_scan_utils_body.ml (222): scan
  registry expansion, 48 new entries (combined
  99 with round 17), method counts + compare
  procedures in code; registration only.
  ococ reuse: Codex_json/Codex_utils_path_body/
  Codex_approval_network_process_utils_body/Codex_fs_helper_image_codec_body base64/
  Codex_differential_scan_body reused unchanged;
  ococ cli/config/permission/terminal opencode
  shapes not carried. Credential handling is
  presence/shape/redaction only.

Registered long tail after round 18: actual effect
wiring by integrator/session lines (real
spawn/bind/connect/DNS, reqwest-equivalent HTTP,
sqlx driver, image/symphonia codecs, rusty_v8
isolate, clatter Noise crypto, notify backend,
nucleo threads, QUIC/H3 tunnel, BLAKE3 round
function) against the transcribed bodies;
tree-sitter table data extraction + node-types
byte-verify (grammar crates not vendored);
nucleo score-table + unicode fold/grapheme table
precision; legacy_fields table regeneration
byte-verify; byte-verify execution post-hard-rule
(99-entry scan registry ready); miniz_oxide
byte-identity differential; git-utils/file-system
full bodies beyond decision layer.

## Differential scan registry (round 18 expansion)

48 surfaces added in codex_differential_scan_utils_body.ml
(combined 99). New surfaces: absolute-path guard,
windows device path, canonicalize-preserving,
path-uri identity, legacy path render, environment
path uri, wsl folding, symlink write chain, atomic
write, windows private DACL, codex-home errors,
approval presets, json-to-toml, oss readiness,
background command, async backoff, network domain
entries, environment network policy wire, cargo-bin,
git discovery, json-equality, sandbox summary,
process hardening, cli override parse, legacy field
table, guardian positions, override usage, shared
options, resume quoting, env display, terminal
text, audio validation/tokens/opus/riff, critical
path, direct tool timing, terminal detection/color,
model-facing id, local media, walk caps, find-up,
nucleo tables, unicode tables, tree-sitter tables,
miniz identity, live wiring. Known deviations per
entry in code. No comparison executed (hard rule).

File-search/watcher/utils/stream/tunnel round 17
(2026-12-23, transcription only, no network/tests):
library 62,336 -> 66,791 lines .ml (+4,455, five new
modules, each <=2,000 lines), STUB markers stay 0,
`dune build -j 2 --build-dir ~/.cache/occx-tools-r17
occx/lib/tools` OK (TMPDIR redirected). Five new
modules clear previously untranscribed tools-adjacent
crates item by item:
- codex_file_search_watcher_body.ml (1,409):
  file-search lib/snapshot/cli (options + CLI defaults
  split, override "!exclude" patterns, deepest-root
  resolution, walker config/admission incl. nested-root
  seen sets + ascii/unicode columns, nucleo atom parse
  fuzzy/exact/prefix/suffix/equal/negative + smart
  normalization + scoring structure, name-bonus
  ranking 3x/2x/1x with first-exact-folder rule,
  top-limit selection, grapheme/scalar index collect,
  matcher worker signal/notify state machine 10ms tick
  + 100ms cancel poll, RunReporter) and file-watcher
  lib (receiver coalescing + sender count, throttle,
  fixed-window debounce, ref-count effective mode,
  dedupe, actual/matched/fallback watch resolution,
  excluded-root remapping, changed-path mapping both
  namespaces + last_exists rules, notify routing +
  sticky fallback + actual moves, reconfigure plan,
  registration_succeeded). Nucleo score tables and
  extended-grapheme segmentation are approximated and
  registered as differential surfaces below.
- codex_utils_text_body.ml (1,062): utils/fuzzy-match
  (subsequence, original-index mapping, prefix bonus,
  empty-needle i32::MAX), head-tail-buffer (symmetric
  budgets, omission marker, push_buffer displacement),
  utils/cache BlockingLruCache (runtime-gated no-op
  semantics, throwaway unbounded with_mut, OnceLock
  get_or_init) + pure SHA-1, utils/string (metric-tag
  sanitize, find_uuids, markdown hash location, JSON
  byte count / ASCII \uXXXX escaping / bounded
  WriteZero), cached-str/redacted-string/elapsed,
  output-truncation remainder (ErrorContextBudget
  256/512, truncate_middle_with_marker, token plan
  edit + rendered_offset, MCP result truncation with
  auth-challenge strip + link half-budget + preview
  shrink loop, mixed-item budget/boundaries/omission
  notices, formatted merge + boundary remap).
- codex_stream_parser_body.ml (850): utils/stream-
  parser whole crate (inline hidden tags earliest/
  longest/spec-order + partial-delimiter holdback,
  citation wrapper, tagged-line parser detect/disprove
  + auto-close, proposed-plan segments + last-block
  extract, assistant-text citation-then-plan order,
  UTF-8 stream wrapper rollback + error shapes) and
  utils/template (escapes, placeholder parse errors
  with byte offsets, duplicate/missing/extra render
  order).
- codex_tcp_tunnel_uds_body.ml (844): tcp-tunnel
  bodies (setup-error classification incl. intermediary
  403 rule, ProxyTarget validation order, trusted-
  origin gate + gateway constants copied verbatim into
  code only, ssh destination/env-id/token-file privacy
  + one-use removal, bearer validation presence-only,
  transport race QUIC head start 250ms + system-proxy
  skip + blocked-CONNECT websocket retry + terminal
  classification, ALPN ready gate, tcp dial outcome +
  proxy scheme, http2 handshake readiness/admit/bridge
  contexts, websocket native gate + half-close relay
  state machine), uds private/daemon directory plans,
  sleep-inhibitor (turn gating, linux backend order/
  argv/probe/warning set, platform mechanisms),
  rustls-provider once-install outcomes.
- codex_differential_scan_body.ml (290): differential
  scan registry as code (51 entries, see scan section
  below) reusing crate-goldens classification.
  ococ reuse: Codex_truncation/Codex_json/
  Codex_crate_goldens{,_body} reused unchanged; ococ
  lib/fs_search+fuzzy(+accents)/config_watch/
  location_watcher_policy semantic reference only,
  opencode shapes not carried; no ococ nucleo/notify/
  LRU/SHA-1/template/tunnel equivalent. Credential
  handling is validation/presence/redaction only;
  upstream constants/endpoints copied into code, not
  into this record.

Registered long tail after round 17: actual effect
wiring by integrator/session lines (real
spawn/bind/connect/DNS, reqwest-equivalent HTTP, sqlx
driver, image crate codec, rusty_v8 isolate, clatter
Noise crypto, notify backend, nucleo matcher threads,
QUIC/H3 tunnel) against the transcribed bodies;
tree-sitter table data extraction + node-types
byte-verify (grammar crates not vendored, no-network
rule); nucleo score-table + unicode fold/grapheme
table precision; byte-verify execution post-hard-rule
(scan registry below ready); miniz_oxide byte-identity
differential.

## Differential scan registry (round 17, registration only)

51 surfaces registered in
codex_differential_scan_body.ml (name, upstream
source, occx module, compare method, known deviation;
classification per CONTRACT section 7, oracle binary
predates source baseline 52baeae). Method counts:
state-compare 21, wire-bytes 9, render-bytes 7,
tool-round-bytes 6, score-order 4, golden-snapshot 3,
error-wording 1 (= 51; scan_method_counts in code). Surfaces: unified-exec output,
exec truncation/omission, apply_patch, tool-spec
schema, tool-search BM25, file-search nucleo scores,
file-search name-bonus, file-watcher routing,
fuzzy-match score, shell snapshot capture/replay,
shell literals, tree-sitter bash, tree-sitter
powershell, dangerous-command, MCP dispatch, MCP
naming/approval, rmcp framing, multi-agent items,
code-mode cells, V8 serialization, request_permissions,
request_user_input, guardian elicitation, goals
SQLite, exec-server RPC, exec-server client/noise,
http-client decisions, outbound proxy, websocket
frames, spawn env/PATH/wait, image codec, plugin
bundle, tar/gzip+signature, deflate vs miniz, inflate,
ryu/serde_json, crate goldens, core suite goldens,
unified_exec+guardian goldens, git/npm execution,
powershell parser oracle, stream-parser tags,
template errors, MCP truncation preview, mixed-output
boundaries, tcp-tunnel race, uds directories, sleep
inhibitor, parallel scheduling, root pipeline, spec
plan. Known deviations registered per entry in code
(oracle-skew, host-injection boundaries, approximated
nucleo/fold/grapheme tables, hybrid approval popup,
miniz byte-identity not claimed). No comparison was
executed this round (hard rule).

Live-client/miniz/ryu/goldens round 16 (2026-12-23,
transcription only, no network/tests): library 57,957 ->
62,336 lines .ml (+4,379, five new modules, each
<=2,000 lines), STUB markers stay 0, `dune build -j 2
--build-dir ~/.cache/occx-tools-r16 occx/lib/tools` OK
(TMPDIR redirected, /tmp full). Five new modules clear
the round-15 long tail item by item:
- codex_http_client_tls_body.ml (1,738): http-client
  crate bodies not previously covered -- custom_ca
  (env precedence incl. has_custom_trust presence
  asymmetry, PEM section parse, TRUSTED CERTIFICATE
  normalization + DER trim, error wording/io-kind,
  reqwest vs rustls-store build plans), native_roots
  coalescing + macOS trust domains, client_tls/
  windows_tls, tls_backend_fallback (16-destination
  cache + eviction, certificate-marker veto over the
  whole error chain, schannel/macos/linux protocol-
  version recognition), chatgpt_hosts, cloudflare
  cookie allowlist/store/affinity pin (8192 cap,
  ambiguity rejection, origin+path scope, merge),
  openai_endpoints classification (owned vs supported,
  trailing-dot asymmetry), openai_headers, header_map
  request-id accessors/summary, network_policy
  controller/permit state machines (publish/unavailable/
  invalidate, endpoint intersection, account binding,
  acquire order, biased revocation), route-aware pool
  failure classification + execution hop plan +
  redirect/timeout/rustls/windows-proxy retry gates,
  request body/draft header preparation, windows proxy
  auth decisions.
- codex_exec_server_client_body.ml (1,126): exec-server
  client/remote bodies -- client timeouts/caps +
  process-event reorder admission, connection_failure
  policy-denial extraction + retryability, HTTP body
  delta encoded/decoded/queued caps + stream lifecycle,
  route-aware http/request runner (15-name env denylist
  verbatim, header build order/wording, scheme gate,
  seq-from-1 delta chunking, response header forward),
  network-policy audit emit gate, noise_channel
  (suite/prologue length-prefixed domain binding, key
  decode order + lengths, initiator/responder state
  order, sentinel rejection, transport frame caps),
  noise relay framing (4-byte BE prefix, 64MiB cap,
  60KiB records, incremental decoder + client fast
  path), handshake admission budget (16 concurrent /
  32 per second), ordered ciphertext reorder window
  (64 / 1MiB), environment registry wire shapes +
  redacted Debug, provider URL normalization/snapshot,
  reconnect backoff (1s..30s, half-jitter, 120s stable
  reset), registration/renewal retry tables,
  rendezvous rejection-reason allowlist + diagnostics,
  require_tls_or_loopback, accepted-connection
  replacement.
- codex_deflate_miniz_body.ml (682): miniz level-6
  encoder body -- probe table (128 at level 6), hash-
  chain match search, lazy evaluation (greedy <=3),
  package-merge length-limited Huffman (15/7),
  code-length RLE (16/17/18 with remainder repair),
  HLIT/HDIST/HCLEN trim, exact bit-cost block choice
  stored/fixed/dynamic, gzip wrapper, deflate profile
  for differential attribution. Byte-identity with
  miniz_oxide still not claimed (probe order/flush
  points internal; dictionary does not cross the 1MiB
  block boundary in this transcription).
- codex_ryu_float_rendering_body.ml (391): shortest round-
  trip digits f64/f32 executable, ryu pretty format,
  serde_json rendering (non-finite null, integer
  classification, out-of-range), arbitrary_precision
  literal preservation + on-demand conversions (tools
  crate features), Rust Display/Debug, saturating
  float->int casts, exact-integer limits.
- codex_crate_goldens_body.ml (442): measured .snap
  inventory by crate (tui 1670/core 264/cli 27/ext 14/
  mermaid 9/app-server 5/codex-mcp 1/exec-server-cli 1
  = 1,991) and core dir, frontmatter census (source
  1991/expression 1990/assertion_line 256, the one
  expression-less file named), unified_exec+guardian
  names verbatim, frontmatter parse/render round-trip,
  filename grammar + name derivation, assertion
  decision reused from round 15, pending accept/reject,
  body compare first-diff line, named normalizations,
  canonical-JSON assertion compare, verify sets.
  ococ reuse: Codex_fs_helper_image_codec_body base64,
  Codex_http_proxy_sqlite_body/Codex_effect_execution_machines/
  Codex_exec_server_transport, Codex_deflate_rsa_codec_body bit
  writer/canonical codes/inflate, archive gzip trailer,
  Codex_crate_goldens/Codex_insta_goldens_settings_body/
  Codex_precomputed_export_compare/Codex_json reused
  unchanged; ococ ai_http_runtime/http_engine/
  websocket/browser_rpc/mcp opencode shapes not reused;
  no credential values (cookie/env/key handling is
  allowlist/presence/redaction only; denylist and
  header names copied verbatim).

Registered long tail after round 16: actual effect
wiring by integrator/session lines (real
spawn/bind/connect/DNS, reqwest-equivalent HTTP, sqlx
driver, image crate codec, rusty_v8 isolate, clatter
Noise crypto) against the transcribed bodies;
tree-sitter table data extraction + node-types
byte-verify (grammar crates not vendored, no-network
rule); byte-verify execution post-hard-rule (goldens
registry + comparator + ryu/deflate profiles ready);
miniz_oxide byte-identity differential (match/block
choice now executable and attributable).

Live-body/table-exec/goldens round 15 (2026-12-23,
transcription only, no network/tests): library 54,153 ->
57,957 lines .ml (+3,804, five new modules), STUB markers
stay 0, `dune build -j 2 --build-dir ~/.cache/occx-tools-r15
occx/lib/tools` OK (TMPDIR redirected, /tmp full). Five new
modules deepen the registered long tail item by item:
- codex_spawn_socket_dial_body.ml (979): spawn/socket live
  bodies -- websocket-client connector (TLS modes, nodelay,
  account binding, connect_with_route order: URL parse ->
  permit -> cookie-if-absent -> route -> dial -> cookie
  capture on Ok AND rejected upgrade -> affinity; loopback
  gate + resolved-address filter; Stream/Sink revocation
  incl. poll_close Ok-on-dropped), dialer proxy-route
  dispatch (TransportDefault/Direct/Proxy +/- NO_PROXY,
  windows 407 explicit retry, https-proxy port preservation,
  redacted invalid config), Happy Eyeballs executable
  (family interleave, 250ms stagger, error acceleration,
  last-error), uds private dir (0700 exact, symlink
  not-a-dir wording, windows DACL reject), stale-path
  platform split, InvalidInput canonicalize-retry, windows
  flush+Shutdown::Write; wait-status decode, group signal
  escalation, PATH search (EACCES memory), env build/dedup,
  fd plan; tungstenite frame header encode/decode, masking,
  control-frame rules, fragmentation reassembly, close
  codes.
- codex_http_proxy_sqlite_body.ml (936): HTTP/SQLite live
  bodies -- outbound_proxy full resolution (policy/route,
  per-scheme env order incl. wss HTTPS>HTTP>ALL, ws->http
  resolution rewrite, origin parse, system-decision cache
  60s/5s TTL + 256 cap + earliest-expiry eviction + SHA-256
  domain-prefixed key + single-flight/try_lock, factory
  reuse-key + macOS partial-override rule, builder action,
  NO_PROXY wildcard matching, PAC proxy-list parse incl.
  socks unsupported/key=value), Retry-After/status/body-cap
  edges; goals SQLite statement bodies (column order, SQL
  shapes + bind order for get/snapshot+deferral tx/replace/
  complete-only insert/four update shapes + CASE transition
  executable/pause-usage-limit/delete/accounting filters +
  binds, rows_affected->None, busy-retry write paths).
- codex_image_resize_v8_conversion_body.ml (779): image/V8 live bodies --
  Triangle resize executable (support scaling, span weights
  normalized after clip, separable H-then-V u8-rounded, no
  alpha premultiplication), fit dimensions, EXIF orientation
  1-8 pixel transforms, PNG five filters + Paeth + MSAD
  adaptive choice, JPEG IJG quality scaling + quant tables,
  alpha drop; V8 value body (JS value model, ToString,
  JSON.stringify drop/null/throw rules, serialize_output_
  text, v8_value_to_json termination/undefined/reserved-key
  guard, error-text stack/exit rules, throw guard),
  image/audio/content helper normalization executable
  (scheme gates, detail validation, MCP mimeType alias,
  25ms audio omission, encrypted refusal), promise/
  microtask/timer ordering.
- codex_tree_sitter_table_execution.ml (671): tree-sitter table
  execution -- GLR version graph (fork per action, condense
  by state+position, error-cost/dynamic-precedence/node-
  count comparison, cap, reduce-chain driving over tokens),
  error-cost charging, InputEdit reuse decisions + subtree
  shift + changed ranges coalescing, query cursor (node/
  alternation/quantifier/anchor matching, #eq?/#match?/
  #any-of? predicates, byte-range prune, match limit),
  bash scanner state serialize/deserialize, node navigation
  + tree cursor + byte<->point. Table DATA still not
  vendored/fetchable under hard rule; extractor + landing
  checklist from round 8 unchanged.
- codex_insta_goldens_settings_body.ml (439): crate goldens +
  precision -- insta Settings as codex uses them
  (clone_current, snapshots path, prepend off, explicit
  names, bind stack), INSTA_UPDATE modes + CI/force-pass
  effective mode + assertion decision table, pending
  accept/reject, assertion-kind rendering (JSON pretty +
  sort_maps), filter/redaction order (codex registers
  none), guardian path normalization, exact inventory
  (suite 241/world_state 15/unified_exec 4/guardian 3/
  session 1, unified+guardian names verbatim), filename
  grammar, precision edges (serde_json escaping, float
  render classes, f64 exact-integer limit, saturating vs
  checked, Duration Debug, percent clamp).
  ococ reuse: Codex_process_socket_host_body/Codex_effect_execution_machines/
  Codex_pty_spawn_contract, Codex_plugin_bundle sha256, Codex_goals
  store, Codex_goals_sqlite_pool busy retry, Codex_image_
  decision/Codex_image_pixel_codec/Codex_code_mode_v8,
  Codex_tree_sitter{,_grammar,_lr}, Codex_crate_goldens/
  Codex_deflate_rsa_codec_body/Codex_precomputed_export_compare,
  Codex_json reused unchanged; ococ websocket/http_engine/
  ai_http_runtime/sqlite_store/image_resize/codemode_exec
  opencode shapes not reused; no credential-shaped
  constants (cookie/proxy handling is presence/redaction
  only).

Registered long tail after round 15: actual effect wiring
by integrator/session lines (real spawn/bind/connect/DNS,
reqwest-equivalent HTTP, sqlx driver, image crate codec,
rusty_v8 isolate) against the transcribed bodies;
tree-sitter table data extraction + node-types byte-verify
(grammar crates not vendored, no-network rule); byte-verify
execution post-hard-rule (goldens registry + settings +
compare ready); deflate encoder match-choice parity with
miniz level 6; ryu shortest-float reimplementation if the
verify pass shows drift (classification transcribed).

Snapshot/codec/git-npm/ps-oracle round 14 (2026-12-23,
transcription only, no network/tests): library 48,667 ->
54,153 lines .ml (+5,486, five new modules), STUB markers
stay 0, `dune build -j 2 --build-dir ~/.cache/occx-tools-r14
occx/lib/tools` OK. Five new modules clear the registered
long tail item by item:
- codex_shell_snapshot_body.ml (1,319): shell_snapshot
  capture body -- startup scripts, posix ENV expansion
  helper verbatim, exports scripts (bash/zsh/sh record
  streams), capture script assembly with upstream
  placeholder substitution order (eval vs source replay,
  NO_RC_QUOTES alias serialization), CapturedSnapshot::
  parse (startup marker block, state marker cut, sh bulk
  environment re-quoting, tied-array extraction,
  execution-id retention), shlex 1.3 split/try_quote
  executable, UTF-8 lossy, render/render_script, brokered
  credential exports restore block.
- codex_shell_snapshot_literals.ml (1,077): the
  shell_snapshot literal walk body -- literal_words stack
  walk over the host CST (rcquotes toggling, backtick
  escape-layer removal + deferred reparse, heredoc static
  segments with tab-strip/quote rules, command declaration
  resolution through noglob/time/builtin/command prefixes,
  alias + bash array-initializer body reparse with dynamic
  markers, zsh continuation-gap piece joining, RC_QUOTES
  raw-string adjacency), literal_word_bytes, ANSI-C
  decoding incl. zsh \C-/\M- byte modifiers, legacy-bash
  \u/\c edges, extended UTF-8 emission.
- codex_snapshot_replay_body.ml (952): prepare_snapshot_
  credentials full body (alias detection with short-span
  confirmation, assignment splitting at earliest dummy,
  tied-array crossing-element rejection, leftover readonly
  aliases, literal-words final sweep), exec-server cache
  (16 LRU, retry budget/backoff, protected uncached,
  availability labels), capture error table + source probe,
  parse caps (512KiB/4MiB) + environment filtering, replay
  chunking (60KiB char-boundary, protected :? chunks),
  flag/startup rewrite, materialize transport, capture
  process guard, core constants/cleanup decisions.
- codex_deflate_rsa_codec_body.ml (1,088): DEFLATE bitstream +
  RSA verify host codecs made executable -- inflate
  (stored/fixed/dynamic, canonical Huffman with
  oversubscribed/incomplete rules, window copies, output
  cap), gzip single-member decode with CRC/ISIZE verify,
  deflate encode (greedy LZ77 fixed-Huffman, stored when
  smaller; miniz byte-identity NOT claimed), SPKI DER
  parse, base-2^30 bignum modexp, PKCS#1 v1.5 SHA-256 EM
  compare (2048..8192-bit gate), insta snap render/
  compare/.snap.new decisions + codec precision edges.
- codex_git_npm_powershell_body.ml (1,050): git/npm process
  execution bodies -- git policy (safe.bareRepository,
  automatic env stripping, trusted repository), staging
  ownership/cleanup batch rules, marketplace source parse
  (shorthand/ssh/@ref/#ref), add clone plans + run_git
  shaping + add orchestration order/rollback, upgrade
  ls-remote/version/alternate-refs reference clone/
  checkout/rev-parse execution + timeout/ensure-success
  wording + orchestration + rejection cache, npm pack
  plan/result/archive-find/50MiB cap/metadata check,
  powershell_parser process protocol (per-executable
  cache, retry-once, id desync) + .ps1 AST lowering
  oracle over injected AST shapes + upstream test cases.
  ococ reuse: Codex_shell_spawn_environment, Codex_tree_sitter CST,
  Codex_archive_manifest_body gzip/CRC32/DigestInfo,
  Codex_plugin_bundle sha256, Codex_fs_helper_image_codec_body base64,
  Codex_json, Codex_crate_goldens reused unchanged; shlex
  copy-style from the tui line (digit safe-set corrected);
  windows dangerous RULE predicates stay sandbox-line.

Registered long tail after round 14: actual effect wiring
by integrator/session lines (real processes/sockets/HTTP/
SQLite/V8/image codec, shell spawn/source, git/npm spawn,
PowerShell parser spawn) against the transcribed bodies;
tree-sitter table data extraction (grammar crates not
vendored, no-network rule); byte-verify execution
post-hard-rule (goldens registry + compare + codec
round-trip/differential vs miniz/aws-lc ready); deflate
encoder match-choice parity with miniz level 6.

Live-backend body/archive/manifest round 13 (2026-12-23,
transcription only, no network/tests): library 44,749 ->
48,667 lines .ml (+3,918, three new modules), STUB markers
stay 0, `dune build -j 2 --build-dir ~/.cache/occx-tools-r13
occx/lib/tools` OK. Three new modules:
- codex_exec_server_body.ml (1,212): exec-server handler/
  dispatcher/registry/fs-handler/file-handle/local-process/
  missing-watch bodies -- initialize/initialized gates +
  family wording, http body-stream reservation, graceful
  terminate background reply, lanes (ordinary/control full
  limit each, write chaining incl. fs/open Replace-only,
  wait-before-permit), route table order + conditional
  plugin route + fs/open reserve-at-setup, sandbox cwd
  rule, handle table (128 slots, reserve/open/close/drop
  identity), positional block validation (1MiB, i64 end),
  local-process start validation/order, retained output
  eviction (1MiB/50k, self-evicting chunk), exec_read
  paging (oversize first chunk whole, terminal strictness),
  exec_write idempotence (4096 FIFO), signal/terminate
  table, child_env/metadata, stream/exit/closed publication
  + retention cleanup, missing-watch monotonic ids +
  ancestor/fs-type/event rules, semaphore MAX_PERMITS.
- codex_mcp_agent_body.ml (1,228): codex-mcp catalog +
  runtime publication and AgentControl spawn bodies --
  sources/precedence tiers (Reverse plugin order, extension
  order), key scoping, credential policy (selected-plugin
  HTTP executor-only), environment authority, build()
  winners (legacy executor guard, thread-wide override
  sweep, conflicts, disabled persistence/veto, requirements
  denial, EMA non-veto), resolved lookups/materialization;
  runtime publish order, publication gate, reconnect guard,
  auth owner/generation, binding cache; child_config
  prepare order + model/effort/tier wording; role bounded
  reduce-only overrides + built-ins + locked-settings
  rendering; fork-history sanitization (prefix/referenced,
  paginated drops, envelope retention).
- codex_archive_manifest_body.ml (1,478): tar/gzip codec
  (ustar layout/octal+base-256/checksum signed+unsigned/
  prefix split/pax records, gzip header parse + CRC32
  executable, DEFLATE framing facts) + bundle pack/unpack
  bodies (sorted walk, size-limited buffer, checked paths,
  extracted-size charge, link rejection, npm 250MiB);
  archive signature verification (metadata classify/defer,
  detached validation order, digest-before-key, RSA
  PKCS1-SHA256 framing, signing-key cache scope/LRU/
  single-flight/fetch validation); manifest resolve layer
  (raw unions, name/version, path rejection warnings,
  hooks/mcpServers, default prompts cap/collapse, onboarding
  skill); command_migration rendering (frontmatter, slugify,
  unsupported templates, uniqueness collision-drop, rewrite
  boundaries, exact SKILL.md shape, plugin 4000B profile);
  remote/reconcile (budgets, plan decision table, hook-trust
  claim, removals, commit recheck); crate goldens precision
  (per-crate .snap counts measured, tools-adjacent zero-snap
  crates, .snap.new pending, filename segments).
  ococ reuse: Codex_json, Codex_exec_server_surface,
  Codex_fs_helper_image_codec_body base64, Codex_plugin_bundle sha256,
  Codex_mcp_rmcp/Codex_agent_control/Codex_crate_goldens
  reused unchanged; ococ mcp/agent/browser_rpc/file_access
  opencode shapes not reused; no ococ tar/gzip/RSA codec
  exists to carry.

Registered long tail after round 13: actual effect wiring by
integrator/session lines (real processes/sockets/HTTP/SQLite/
V8/image codec, DEFLATE bitstream + RSA verify host codec,
git/npm process execution) against the transcribed bodies;
byte-verify execution post-hard-rule (compare engine + goldens
registry ready); shell_snapshot literal walk body,
tree-sitter table data extraction, windows dangerous RULE
predicates (sandbox line), powershell_parser.ps1 test oracle.

Interpreter/fs-image/precomputed round 12 (2026-12-23,
transcription only, no network/tests): library 42,289 ->
44,749 lines .ml (+2,460: three new modules 2,459 +
image_decision precision fix net +1), STUB markers stay 0,
`dune build -j 2 --build-dir ~/.cache/occx-tools-r12
occx/lib/tools` OK (TMPDIR redirected, /tmp full). Precision
fix: codex_image_decision sanitizer base64 cap was
max*4/3+4, upstream is div_ceil(79MiB,3)*4; representations
corrected to "base64 payload"/"decoded input". Three new
modules:
- codex_code_mode_interpreter_body.ml (1,283): live interpreter body
  -- cell_actor CellState linearization table (terminate/
  commit/deliver/route/finish/tombstone), run_cell biased
  select arm order + per-arm outcomes (cancel drain, observe
  busy/pending-frontier, yield, pending auto-continue,
  terminal path, cleanup order), callbacks panic/drain
  policy; session_runtime registry/id allocation (from 1,
  checked), start_cell order, shutdown/drop, delegate host;
  service InProcess session (heap cap forced None, yield
  grace 10s+1s, catalog revision rules + wording, pending/
  runtime/missing mapping); output collector (client/server,
  64KiB diagnostic capacity rule, omission saturating gaps),
  event channel capacity 4; runtime spawn/run order, module
  loader (exec_main.mjs, import rejection wording split),
  completion_state, timers normalize/clear; v8_init OnceLock
  JIT conflict; ui sandbox isolate (queues, watchdog, 32
  rejections, packet wording); disabled provider, catalog
  admission (checked revision, clear-before-ack), host entry
  + grpc validation/waits (64 filters, wait-id reuse, caps
  2048/4096/4).
- codex_fs_helper_image_codec_body.ml (739): fs-helper body -- request/
  payload/response wire encode/decode, is_read_only set,
  expect_* + plugin-changed special case, map_fs_error,
  run_direct defaults (follow/recursive/force true, copy
  passthrough, open handoff wording), base64 STANDARD codec,
  metadata batch; serve loop (mount '!' handshake/recheck,
  reusable = newline+read-only, parse-failure aborts, fd
  before response, windows ack); pool (capacity
  min(64,nofile/16) floor 1, slots reserve/checkout/admit,
  cold 2s/warm 250ms wait, negative-entry reprobe every 64,
  store-back rule); image codec body -- cache key/resolve/
  cost (capacity not len)/evict, data-url parse wording +
  caps per decoder, header dimensions bound + orientation
  swap, legacy prepare/encode order + ICC RGB gate,
  sanitizer stage order + output-format gate + ICC layout
  gate, error Display + decode_error split.
- codex_precomputed_export_compare.ml (437): precomputed比对 --
  export sets/archives, BTreeMap order, GENERATED header +
  index rules, path validation, prettier step, trailing-
  whitespace trim (CR kept), compare outcomes (diff/missing/
  stale in map order), canonical JSON compare (key sort,
  dup last-wins, int/float unify) + first-diff path; crate
  goldens filename grammar + .snap.new pending + body
  compare over round-11 registry; precision edges (f64->u64
  saturate, yield clamps, grace inclusivity, patch counts,
  f32 dot rounding, token estimate, counter policies
  saturating vs checked, at-cap admitted, deadline >=).
  ococ reuse: Codex_json, Codex_image_decision,
  Codex_crate_goldens reused unchanged; ococ codemode_exec
  (Bun host), image_resize (ffmpeg) not reused.

Registered long tail after round 12: actual effect wiring by
integrator/session lines (real V8 isolate, fs-helper spawn/
fd transfer, image crate codec) against the transcribed
bodies; byte-verify execution post-hard-rule (compare engine
ready); tar/gzip codec + FS effects, git/npm process
execution, bundle HTTP + signature verification, manifest
full parse/resolve, command_migration rendering, remote
catalog fetch, reconcile async orchestration, windows
dangerous RULE predicates (sandbox line), powershell_parser.ps1
test oracle, shell_snapshot literal walk body, tree-sitter
table data extraction.

Live-effect/pipeline/goldens round 11 (2026-12-23,
transcription only, no network/tests): library 39,810 ->
42,289 lines .ml (+2,479: three new modules 2,478 +
keepalive fix net +1), STUB markers stay 0, `dune build
-j 2 occx/lib/tools` OK (TMPDIR redirected: /tmp full of
other tracks' build dirs). Keepalive fix:
codex_process_socket_host_body ws_ping_interval was inverted vs
upstream connection.rs -- 30s ping belongs to the axum
server socket (from_axum_websocket), client/direct get
None. Three new modules:
- codex_effect_execution_machines.ml (1,452): live-effect execution
  state machines beneath round 10's plans (injected
  results; nothing spawned/connected/queried/decoded/run).
  (1) process IO pumps -- 8192 chunk readers (pipe/unix
  break on error incl. EIO, portable WouldBlock 5ms
  retry), writer pumps (pipe/portable write+flush ignore
  errors, unix readiness write_all/WriteZero/EOF
  newline+VEOF), PtyIo nonblock/AsyncFd error, pipe/pty
  spawn step order, ProcessHandle resize/signal/
  terminate_gracefully (50ms, semaphore) / terminate /
  drop, combine broadcast(256), driver forwarder
  (no post-exit timer, Lagged continue). (2) socket tasks
  -- stdio reader loop (CRLF lookahead, blank skip,
  malformed continue, cap wording), writer close-outgoing-
  before-disconnect, websocket 3-arm select (unbiased),
  ping Skip missed ticks, keepalive/cap ownership per
  socket kind, frame parse. (3) HTTP execution --
  Retry-After capture order/parse, route-aware redirect
  hops (10, method/body rewrite, sensitive strip, Referer
  rules), transport execute/stream error-body semantics,
  bounded body stream (declared-length precheck, whole-
  chunk cap), send steps, PolicyBody revocation poll.
  (4) SQLite execution -- sqlx fetch modes, tx lifecycle,
  logs maintenance sweep + prune halving loop (10d/64MiB),
  reclamation pass (admission, checkpoint complete,
  reserve/batch, data_version contention, error mask).
  (5) image codec execution -- legacy stage order, resize
  execution, encode plans (jpeg85/webp lossless/png
  RGBA8, metadata order), sanitizer steps (79MiB,
  10,240,000px, catch_unwind wording, alpha drop, Fast/
  Adaptive, q90), ICC layout gate, data-url caps, cache
  cost. (6) V8 execution -- spawn/run step order, module
  evaluate (exec_main.mjs), completion state, command
  loop + Pending/control gating, resolve_tool_response,
  timers (normalize/clear/invoke wording).
- codex_tool_router_turn_pipeline.ml (676): root-engine pipeline,
  tools side -- router ToolCall/direct_source/log
  redaction, exposes_tool full order, build_tool_call
  (namespace alternates request/mcp-resource tables,
  trusted-only rewrite, native-call retention, tool_search
  client gate), code-mode-only async-send gate, worker
  self-stop, registration metrics, built_tools suggest
  candidates + step-store insertion, build_prompt hosted-
  only filter, inference_tools_changed,
  handle_output_item_done branches (trace/mailbox/record/
  admission, empty-call_id error output), sampling wiring
  (metrics once, step-context swap), in-flight
  FuturesOrdered + analytics 256 cap + diff consumer,
  mailbox preemption, stopping/drain/lineage/retry
  outcomes.
- codex_crate_goldens.ml (350): precision byte-verify
  registry -- insta 1.46.3 snapshot format + header/body
  parsers, measured counts at 52baeae (1,991 .snap total;
  core 264 = suite 241 + world_state 15 + unified_exec 4
  + guardian 3 + session 1; tools dir 0), suite category
  hits, 18 precision surfaces with occx module/oracle/
  tolerance/normalization, verify procedure + CONTRACT
  section 7 diff classification + known-diff registration.
  ococ reuse: registry/spec/naming/decision types reused
  unchanged; ococ lib/{pty,sqlite_store,image_resize,
  ai_http_runtime,codemode_exec,ai_loop}.ml opencode
  shapes not reused; real PTY still ococ forkpty via
  codex_exec.ml.

Registered long tail after round 11: actual effect wiring
by integrator/session lines (same as round 10, now against
execution machines); byte-verify execution post-hard-rule
(registry ready); tar/gzip codec + FS effects, git/npm
process execution, bundle HTTP + signature verification,
manifest full parse/resolve, command_migration rendering,
remote catalog fetch, reconcile async orchestration,
windows dangerous RULE predicates (sandbox line),
powershell_parser.ps1 test oracle, shell_snapshot literal
walk body, tree-sitter table data extraction.

Host-wiring body round 10 (2026-12-23, transcription only, no
network/tests): library 38,253 -> 39,810 lines .ml (+1,557:
new module 1,553 + Gif fix net +4), STUB markers stay 0,
`dune build -j 2 occx/lib/tools` OK. Gif fix:
codex_image_decision can_preserve_source_bytes no longer
includes Gif (upstream utils/image/src/lib.rs preserves only
Png/Jpeg/WebP; non-animated GIF docs note) -- Gif legacy
sources now re-encode to Png, closing the round-9 flag.
One new module transcribes the host wiring bodies beneath
round 9's live objects (plans/sequences/state machines over
injected results; nothing spawned/opened/connected/run):
- codex_process_socket_host_body.ml (1,553): (1) process spawn body --
  child_command defaults (env_clear/kill_on_drop/piped/
  CREATE_NO_WINDOW), saw_nul validation, preserve/inherit fd
  rules, native-vs-Tokio gate per platform, posix_spawn
  file actions/attrs (addchdir, dup2 0/1/2, addinherit_np,
  SETPGROUP/SETSID 0x0400, SIGPIPE sigdefault, macOS
  CLOEXEC_DEFAULT), manual child-PATH search (default
  /usr/bin:/bin, PATH_MAX, continue-errno sets), Compatible
  fallback classification (ENOEXEC/search/NewSession
  EINVAL|EPERM), pre_exec hook order, process-group/pidfd
  termination, NativeChild wait/kill/drop + shared reaper
  (batch 64, 10ms), fs-helper + rmcp stdio spawn call sites.
  (2) sockets -- axum listener bind/announce/routes/readyz/
  Origin 403, upgrade order (auth, 64 noise permits/503,
  256KiB caps, x-request-id echo), noise 20s auth race,
  JsonRpcConnection stdio (64MiB+1 read limit, 8KiB client
  request cap, flush-per-line) + websocket frame mapping/
  30s keepalive, stdio child supervisor (2s grace, taskkill
  /T /F), parent_socket unix auth (0700 dir, peer_cred).
  (3) HTTP -- reqwest builder step order (proxy/unix-socket/
  pool-idle/h2/TLS backends/root cert/identity https_only/
  redirect/connect-timeout/cookies), mcp_redirect_policy
  Stop conditions, oauth same-origin replay + 10 cap,
  30s/120s adapter timeouts. (4) SQLite driver -- sqlx
  options per pool variant (rw/memory/ro/legacy), connect_
  once pool shapes (5s/5 vs 60s/2/120s), after_connect
  journal/EXTRA + first-init-error channel, one-time init
  PRAGMA sequence (empty check, fresh-WAL NORMAL,
  auto_vacuum INCREMENTAL/FULL, journal adopt, synchronous
  match, return_to_pool, close-on-error), open order
  (NFS probe, migration lock, quick_check 100ms, corruption
  backup/rebuild), busy_retry (100/200ms, codes
  5/261/517/773, BEGIN IMMEDIATE, decode-before-commit).
  (5) image codec body -- legacy stage order, ICC RGB
  signature filter bytes 16..20, encode steps/qualities,
  format_to_mime default png, sanitizer stage order
  (pixel cap pre-decode, catch_unwind wording, alpha drop,
  Fast/Adaptive, q90), resize bodies, header dimensions.
  (6) V8 host -- OnceLock JIT-mode init + conflict wording,
  ICU 78, sort-bug flags, --jitless, platform(0,false),
  spawn_runtime channels/supervised thread/panic wording,
  isolate lifecycle (default CreateParams, no heap limits,
  handle-first, dynamic-import callback, slot ids from 1),
  command loop (Pending/control gating, microtask
  checkpoint per command), exit-suppressed result,
  terminate paths.
  ococ reuse: codex_exec.ml forkpty engine (ococ) already
  carries real execution; Codex_image_decision format/
  preserve reused unchanged; ococ sqlite_store (sqlite3 CLI),
  image_resize (ffmpeg), http_engine/websocket (opencode
  shapes) not reused.

Registered long tail after round 10: actual effect wiring by
integrator/session lines (posix_spawn/fork exec, socket
bind/accept, reqwest-equivalent HTTP, sqlx-equivalent SQLite
driver, image crate codec, rusty_v8 isolate) against the
transcribed bodies; tar/gzip codec + FS effects, git/npm
process execution, bundle HTTP + signature verification,
manifest full parse/resolve, command_migration rendering,
remote catalog fetch, reconcile async orchestration, windows
dangerous RULE predicates (sandbox line), powershell_parser.ps1
test oracle, shell_snapshot literal walk body, tree-sitter
table data extraction post-hard-rule; precision byte-verify
vs upstream post-hard-rule.

Tree-sitter LR-table round 8 (2026-12-23, transcription only, no
network/tests): library 33,464 -> 35,400 lines .ml (+1,936, all
handwritten; generated table data +0 -- see below), STUB markers
stay 0, `dune build -j 2 occx/lib/tools` OK. One new module:
- codex_tree_sitter_lr.ml (1,936): LR parse-table structure
  semantics under round 7's grammar semantics -- symbol/field id
  spaces + generator enum prefixes (aux/anon/sym/external),
  symbol_metadata (visible/named/supertype), TSParseAction
  encoding (shift extra/repetition, reduce child_count/dynamic
  precedence/production_id, accept, recover; header count/
  reusable, conflict cells = GLR forks), full TSLanguage ABI
  13..15 layout in C field order (dense + small parse tables,
  lex_modes + reserved_word_set_id, keyword_capture_token,
  public_symbol_map, alias_map/sequences, field_map
  slices/entries incl. inherited, primary_state_ids, reserved
  words, supertype maps, metadata, initial_state) with
  structural validation (validate_language), table lookup
  (dense direct, small-state group scan), goto-via-table,
  field/alias application, generated-lexer contract
  (advance/skip/mark_end/accept, codepoint lookahead, invalid
  UTF-8, no-token = ERROR width-1), keyword capture + reserved
  words, external-scanner ABI deepened (create/destroy/scan/
  serialize lifecycle, declined-scan rollback, step invariants,
  bash six-token state machine over round 7 heredoc queue incl.
  zero-width repeat ban, powershell scanner presence/order left
  explicitly unverified), executable LR step interpreter over
  injected tables (stack entries, extra/repetition flags,
  reduce span + decorations + goto, fork on conflict,
  shift/reduce vs reduce/reduce classification), node-types.json
  wire schema (entry/field/children/subtypes slots, generation
  rules: hidden inlining, required/multiple union, extras
  excluded, anonymous keys absent) with parse/render via
  Codex_json, schema self-validation, and diff against round 7
  bash/powershell tables; mechanical parser.c extractor
  (#define counts, symbol enum, ts_symbol_names, generic array
  body + int-list with macro unwrap/enum resolution/unresolved
  reporting, ts_parse_actions designated-initializer reader)
  + OCaml table emitter with generated-file header; host
  injection contract (fresh Parser per parse, no timeout/
  ranges/old_tree/logger at any codex call site, determinism,
  thread confinement, node identity, set_language wording,
  grammar version pin check); grammar table expectations
  without invented counts + expectation checker; byte-verify
  checklist as data.
  Table DATA not extracted: grammar crates are Cargo deps, not
  vendored (verified: no parser.c/node-types.json/grammar.json
  in codex or ococ trees, no cargo registry locally) and the
  no-network hard rule forbids fetching; extraction procedure
  (crate src/parser.c + src/node-types.json + src/scanner.c +
  src/tree_sitter/parser.h, verbatim ids, validate + diff +
  byte-compare) is transcribed and the extractor/emitter are
  ready to run. No state/symbol counts invented.
  ococ reuse: lib/ has no LR/parse-table/tree-sitter code
  (grep empty), nothing to carry for the table format; reused
  unchanged Codex_tree_sitter.node/grammar/version pins,
  Codex_tree_sitter_grammar tables + scanner state, Codex_json.

Registered long tail after round 8: run extractor on real
parser.c/node-types.json/scanner.c once network rule lifts
(bash + powershell table data as generated OCaml, byte-verify
checklist incl. powershell external-scanner presence/order and
round 7 node-type tables), generated lexer DFA + scanner.c
bodies as host injection or semantic transcription, tar/gzip
codec + FS effects, git/npm process execution, bundle HTTP +
signature verification, manifest full parse/resolve,
command_migration rendering, remote catalog fetch, reconcile
async orchestration, windows dangerous RULE predicates
(sandbox line), powershell_parser.ps1 test oracle (test-only
upstream), shell_snapshot literal walk body.

Tree-sitter grammar round 7 (2026-12-23, transcription only, no
network/tests): library 31,256 -> 33,464 lines .ml (+2,208),
STUB markers stay 0, `dune build -j 2 occx/lib/tools` OK.
One new module; generated LR tables / running the C parser
remain host injection, observable grammar semantics here:
- codex_tree_sitter_grammar.ml (2,208): tree-sitter core
  0.25.10 + bash 0.25 + powershell =0.26.4 grammar semantics --
  ABI/language-error contract, symbol classes, full named
  node-type tables with fields/required/multiple + anonymous
  token tables for both grammars, node-types schema validation
  of a CST, external-scanner protocol (valid symbols,
  advance/skip/mark_end, serialized state + 1024-byte cap),
  bash scanner simulation (heredoc queue, delimiter decoding/
  quoted flag, <<- tab strip, body scan + missing-delimiter
  shape, expansion segmentation, _file_descriptor/_empty_value/
  _concat), PowerShell lexical classification + string/backtick
  decoding, GLR version forking/condense/cap + error-cost model
  (skipped tree/char, missing tree, recovery) + recovery
  decision (insert MISSING vs ERROR skip vs EOF closers),
  ERROR/MISSING node semantics (has_error bottom-up, zero-width
  missing, shape classification, per-grammar recovered-shape
  examples), Point byte-column + InputEdit contract (codex
  always old_tree=None), Node::to_sexp, full query language
  beyond round 6 (quantifiers ?*+ with backtracking, anchors,
  negated fields, supertype patterns, token wildcard,
  eq?/not-eq?/any-of?/match?/is?/set! predicates with a regex
  engine for match?, cursor byte-range/match-limit/ordering),
  precedence tables, kind classification, and the codex
  consumer gate matrix (word-only/literal/plain/powershell/
  apply-patch/snapshot/dangerous: has_error and no-tree both
  fail closed with per-consumer wording; unknown future kinds
  fail closed by allowlist/name/query-nonmatch).
  Provenance caveat: grammar crates are Cargo deps, not
  vendored in ~/workspace/codex, so node-type/field tables are
  transcribed from the grammar definitions cross-checked
  against every kind/field string codex references locally;
  byte-verification against the crates' node-types.json +
  scanner.c external-token order (powershell especially) is
  registered for after the no-network hard rule lifts.
  ococ reuse: lib/shell_analysis.ml heredoc queue/quoted-
  delimiter/opaque discipline as semantic reference (opencode
  shapes not carried); CST model reused from Codex_tree_sitter.

Registered long tail after round 7: host execution of the
generated LR tables (real C grammars), node-types.json
byte-verification, powershell external-scanner token list
verification, tar/gzip codec + FS effects, git/npm process
execution, bundle HTTP + signature verification, manifest
full parse/resolve, command_migration rendering, remote
catalog fetch, reconcile async orchestration, windows
dangerous RULE predicates (sandbox line), powershell_parser.ps1
test oracle (test-only upstream), shell_snapshot literal walk
body.

Bundle/tree-sitter round 6 (2026-12-23, transcription only, no
network/tests): library 27,913 -> 31,256 lines .ml (+3,343),
STUB markers stay 0, `dune build -j 2 occx/lib/tools` OK.
Two new modules; FS/tar-gzip/git/npm/HTTP/signature checks and
the real C grammars are host injection, decision layer here:
- codex_plugin_bundle.ml (1,863): plugin bundle materialization
  — cache/data/staging layout, PluginId + version-segment
  validation, semver ordering + active-version selection
  (local wins), remote receipt parse/render + caps, manifest
  discovery (agent plugin.json schema gate, discoverable legacy
  paths, symlink hiding), agent name rule, default-prompt caps,
  version-for-source (fallback manifest, agent hash segment),
  pack preconditions + sorted tree plan + size-limited buffer,
  unpack plan (checked tar paths incl. Windows drive colon,
  link/other-type rejection, extracted-size cap, header mode
  preserved incl. exec bit), npm package rules (250MiB, package/
  root, fresh extracted dir), remote bundle validation order +
  scheme/loopback gate + download limits/error-body rendering +
  full error wording/sub-error/download-failure classification,
  staging plan + global-marketplace manifest/app overrides +
  checkout rules, store entry-state classification, local fast
  path vs detach/replace, remote replacement + same-release
  race, old-version removal, copy skip-symlink rule, receipt
  backfill, writer gate, marketplace sources (local/git sparse+
  sha verify/npm pack argv) + install/auth policy wire names,
  curated/non-curated cache-refresh decisions, reconcile
  (parallel/batch budgets, pending hook-trust marker, changes
  accounting), http client selector contract. SHA-256 pure.
  Upstream ticked: plugin-materialization/{lib,
  plugin_bundle_archive,remote_bundle,store,store/writer,
  reconcile,error_subtype,http_client_selector}.rs,
  manifest.rs + agent_plugin_manifest.rs (discovery/version/
  prompt/name subset), core-plugin-common/{plugin_id,
  installed}.rs, utils/plugins/plugin_namespace.rs,
  core-plugins/{loader materialize+refresh,npm_source,
  marketplace source/policy}.rs.
- codex_tree_sitter.ml (1,480): tree-sitter binding semantics
  (0.25.10/bash 0.25/powershell =0.26.4, no C library bound) —
  CST node model + stack walks, Query pattern/capture/predicate
  matcher (fields, anchors, alternation, eq?/any-of?) with the
  apply_patch heredoc query transcribed node-for-node and its
  capture evaluation, bash lowering (word-only allowlists,
  literal word/string/concatenation rules, plain vs literal
  commands, extract_bash_command via Codex_shell_spawn_environment),
  PowerShell lowering (unicode aliases, --flag=value masking,
  named-kind allowlist, #requires, command collection, source
  coverage, literal argv decoding + bare-word rejection, error
  wording), powershell.rs entry points + UTF-8 prefix,
  dangerous-command wiring (depth-8 fail-closed, rm/sudo/env/
  trap, literal-command recursion, windows order, powershell
  independence + opaque/literal kind, invocation parsing; rules
  themselves stay sandbox-line/host injection), parse_command /
  shell-snapshot / canonicalization consumer contracts.
  Upstream ticked: shell-command/{bash,powershell}.rs,
  command_safety/{mod,is_dangerous_command,
  powershell_tree_sitter}.rs + windows_dangerous_commands.rs
  wiring, apply-patch/invocation.rs query, parse_command.rs +
  shell_snapshot_{literals,capture}.rs consumer shapes.

Registered long tail after round 6: real tar/gzip codec + FS
effects, git/npm process execution, bundle HTTP download +
archive signature verification (plugin-archive-verification
crate), manifest full parse/resolve (paths/hooks/mcp/interface
beyond discovery+version+prompts), command_migration rendering,
remote catalog fetch (remote.rs beyond names/scope/id rule),
reconcile async orchestration; real tree-sitter C grammars +
error-recovery tree shapes, windows dangerous RULE predicates
(sandbox line), powershell_parser.ps1 test oracle (test-only
upstream), shell_snapshot literal walk body.

Long-tail round 5 (2026-12-23, transcription only, no
network/tests): library 24,773 -> 27,913 lines .ml
(+3,140), STUB markers stay 0, `dune build -j 2
occx/lib/tools` OK. Six new modules:
- codex_code_mode_v8.ml (915): V8 host surface —
  globals install order/deletions, lazy tools/ALL_TOOLS,
  preload binding/ambiguity, timers normalization, import
  rejection, tool bridge ids/exit-drop, output helper
  validation (image/audio/content/generatedImage/notify/
  store/load), value serialization + reserved-key guard,
  MCP fallback omission, settled/content helper semantics,
  bounded-output media/text retention. No JS engine run.
- codex_tool_search_ranking.ml (494): BM25 ranking edges —
  args validation, limit-after-select, tie order, handler
  cache identity, lazy index errors, model-only gate,
  agent-plugin 64k budget charging, code-mode nested
  expansion, source-listing rendering + 512KiB budget.
- codex_pty_spawn_contract.ml (458): ProcessHandle/terminator
  state machines, group signal semantics, spawn contract
  defaults, reader classification, Windows ConPTY input
  normalizer, child reaper, yield clamps.
- codex_apply_patch_fuzzy_context.ml (331): seek pass
  classification (exact>rstrip>trim>normalise over whole
  range), EOF anchoring, gap replacements, line-ending
  matrix, streaming modes, delta exactness, diff grouping.
- codex_mcp_name_approval.ml (358): naming budget/hash
  edges, description/schema caps, request-meta hook match,
  approval resolution ordering + decision mapping, MCP
  user-approval routing/question ids.
- codex_shell_spawn_environment.ml (584): shell detection order +
  fallbacks, Store-PowerShell filter, pwsh extraction/
  UTF-8 prefix, startup scripts, shell_environment
  populate_env 7-step order, exec-env injections,
  unified-exec env + exec-server overlay, signal numbers.

Live-backend semantics round 4 (2026-12-23, transcription only,
no network/tests): library 20,227 -> 24,773 lines .ml
(+4,546), STUB markers stay 0, `dune build -j 2
occx/lib/tools` OK. Eleven new modules transcribe the
host-side semantics behind the previous injection points
(processes/sockets/JS engine/SQLite remain host injection):
- codex_spec_plan.ml: full planning — exposure_when_
  discoverable, MCP exposure policy (omit sets, encrypted
  gate, apply_mcp_exposures table), finalize order, search
  exposure/promotion, strict-3p, hosted specs, core source
  order, code-mode tool collection, namespace merge.
- codex_parallel_call_scheduler.ml: parallel-call scheduling —
  RwLock admission state machine, waves, cancellation points,
  abort classification/wording, failure items, timing guard,
  incomplete-reason table.
- codex_session_trace.ml: events/emitter pairing, turn-diff
  tracker updates, executed-call recorder + cell invalidation,
  dispatch-trace adapter, orchestrator approval/sandbox-retry.
- codex_mcp_rmcp.ml: rmcp client/server process semantics —
  transport recipes, ClientState, JSON-RPC stdio framing +
  pending/cancel, error classification/redaction, startup
  outcome, apps reconnect backoff/state, pagination, pause
  accounting, server gates, stdio process lifecycle.
- codex_guardian_elicitation.ml: elicitation router
  (phase/terminal/abandon/close), make_sender decision order,
  strict-auto-review validation, policy table; guardian
  ReviewDecision mapping, preparation errors, budget marker,
  hybrid popup mapping.
- codex_agent_control.ml: AgentControl runtime — status,
  depth/limit, spawn slots/validation, mailbox, v2 residency
  LRU/eviction, interrupt/completion/budget, target resolve.
- codex_code_mode_host.ml: host process protocol — limits,
  listen URL, cell lifecycle/wait/terminate, delegate permits,
  yield grace, bounded output, error classification, binding
  reconnect/generation, routing. No JS engine embedded.
- codex_goals.ml: goals persistence — status codec, schema,
  replace/insert/update version guards, pause/usage-limit,
  accounting modes + budget promotion, deferrals, goal tools.
- codex_exec_server_rpc.ml: RPC server/client — error wording
  + recoverability, connection/environment state, request
  correlation, server dispatch gate, ordered process events,
  session recovery, reconnect backoff/jitter.
- codex_bm25_scoring.ml: sparse-vector embedding (doc tf
  saturation, query idf), f32-rounded dot product in
  query-term order, matches ordering/limit.
- codex_image_decision.ml: decode/resize decisions — patch
  budget dimension math verbatim, header sniffing/dimensions
  (PNG/GIF/WebP/JPEG), orientation, preserve/re-encode and
  sanitizer gates, error classification, data-URL caps, LRU
  cache cost/eviction. Pixel work remains host injection.

Session-wiring round 3 (2026-12-23, transcription only):
cross-line session wiring, tools side. Four new modules,
library 14,944 -> 20,227 lines .ml (+5,283), STUB markers
stay 0, `dune build -j 2 occx/lib/tools` OK. No tests
run/written (hard rule).
- codex_request_permissions.ml: full semantics — wire types
  (profile/entry/special-path codecs, deny_unknown_fields,
  environmentId alias), PreparedPermissionRequest::parse
  (legacy read/write fold, literal path resolution against
  cwd/home, normalize with context incl. glob-deny rule and
  convention check), policy transforms at profile level
  (normalize/merge/intersect/materialize, glob depth merge,
  deny retention), approval-action, hook-input rewrite,
  environments_for_input, session round-trip (unknown env /
  Never / granular short-circuit to empty turn response,
  guardian decision mapping incl. stage-1 hybrid
  Once/Always/Reject from ococ lib/permission.ml, pending
  registry bind-once + cancelled-take filter, answer
  intersect + strict_auto_review/session rejection, grant
  recording turn vs session + MCP dirty mark).
- codex_mcp_dispatch.ml: MCP execution dispatch —
  McpHandlerDefinition matching, parallel gate (server
  opt-in or read-only hint), hook name/payloads, search
  info/text, environments, handle_call order (prepare
  binding, approval policy error, started event, approval
  decision mapping incl. abort wording, admission denial,
  transport error shaping, skip/completed events,
  encrypted-call binding checks, RespondToModel ->
  AbortedToolOutput), CallToolResult conversion
  (PreferStructured/PreserveBoth, json-fallback dedup,
  content block projection, wall-time header, resource_link
  retention), resource tools (server resolution, list/read
  arg normalization + validation, payload shapes, origin
  call gate), dynamic tools (response shaping, cancelled
  wording). Transport/elicitation/guardian = host injection.
- codex_multi_agent_handlers.ml: default feature is v1
  (multi_agent=true, multi_agent_v2=false at baseline) —
  spawn/send_input/resume/wait/close handlers full order
  (arg validation, collab input, depth gate, prepare,
  started/completed CollabAgentToolCall items, status
  mapping, wait authorization + timeout clamp + result map,
  close owner/unloaded rules), AgentStatus codec, is_final,
  render_input_preview; v2 message/wait/list/interrupt
  dispatch transcribed behind the same host (mailbox wait,
  clamp wording, plaintext vs encrypted message source).
  AgentControl = host injection.
- codex_code_mode_runtime.ml: exec/wait handlers, cell
  semantics — parse_exec_source pragma, tool definitions
  collect/sort/dedup, namespace-instruction sharing,
  build_request, CodeModeService (availability warning
  once, default yield insertion, shutdown, interrupt active
  cells), dispatch broker gates (ready/yielded/collected/
  close, admission outcomes), nested dispatch (payload
  building, exec cannot invoke itself, write_stdin abort,
  MCP dedup), runtime response handling (status wording,
  script-error append in client truncation), JS runtime
  surface transcribed (helper catalog, store/load,
  session/delegate trait shapes, provider capability
  errors) — JS engine not run (host injection).
- codex_request_user_input.ml: exposure gating remainder
  (available_modes, spec_plan async/send-message exposure
  plan incl. legacy send_user_message_async catalog name).

Precision/channel round (2026-12-23, transcription only):
STUB markers in `*.ml` 1 -> 0. New module
codex_request_user_input.ml (protocol wire types incl.
isSecret, pending registry with bind-once reply handles /
abandonment / acceptance ordering / verified answers,
blocking handler order, async + send-message handlers with
specs and AgentMessage item emission). Registry dispatch
semantics transcribed (tool policy + intersect, trusted
collision keep-original/error_or_panic, prepend, reserved
external names, default-namespace normalization, Hidden
parallel gate, dispatch_any outcome mapping around
pre/post-hook, native-review and start-denial injection
points, hook-input selector preservation, tool_search
handler cache + nested code-mode result + model-only
selection). Exec/write_stdin state machine (random/
deterministic process-id reservation, generation-checked
terminal handles, interaction lock, prune-at-insert skipping
locked entries, one-shot lifetime with timeout termination,
50ms post-exit cap, strict serde-typed argument parsing,
handler error wording). Tool search precision (Porter
stemmer, NLTK English stop words, query-term dedup, strict
SearchToolCallParams, code-mode naming). Library 14,944
lines .ml, `dune build -j 2 occx/lib/tools/codex_tools.cma`
OK. No tests run/written this round (hard rule).

Long-tail round (2026-12-23, transcription only): STUB marker
lines in `*.ml` 18 -> 1. New modules
codex_namespace_prefixes.ml, codex_tool_lifecycle_analytics_surface.ml,
codex_unified_exec_process_state.ml, codex_settings_environment_handlers.ml;
codex_json_schema.ml rewritten to the full
sanitize/prune/compaction pipeline; exec-server surface grown
to rpc.rs + protocol/capabilities/network-policy/
environment-config types. Library was 12,292 lines .ml.

Upstream baseline: `~/workspace/codex` HEAD 52baeae. Scope counted:
non-test `.rs` under `core/src/tools/`, `tools/src/`,
`apply-patch/src/`, `core/src/unified_exec/` = **146 modules**
(test_sync.rs/test files excluded), plus MCP naming in
`codex-mcp/src/tools.rs` and the exec-server wire surface in
`exec-server-protocol/src/protocol.rs`.

Status key: **done** = spec + pure logic transcribed and exercised;
**surface** = names/types/specs/errors transcribed, execution is
session/other-line wiring (STUB registered in module header);
**other** = owned by another track (sandbox/approvals/session/TUI/
provider), listed so nothing is silently missing.

## tools/src (23 modules)

| Upstream | Status | occx |
|---|---|---|
| tool_spec.rs, responses_api.rs, json_schema/types.rs | done | codex_tool_spec.ml |
| json_schema.rs, json_schema/compaction.rs, traversal.rs | done (sanitize, hints, prune-unreachable, 4 compaction passes in order, encryption validation) | codex_json_schema.ml |
| tool_search.rs, tool_discovery.rs | done | codex_tool_search.ml, codex_mcp_tools.ml |
| mcp_tool.rs, dynamic_tool.rs, tool_definition.rs | done | codex_mcp_tools.ml |
| request_plugin_install.rs | surface (elicitation = session) | codex_mcp_tools.ml |
| goal_spec.rs | surface (persistence OCCX-032) | codex_plan_view_image_context_tools.ml |
| function_call_error.rs, tool_payload.rs, tool_executor.rs (exposure) | done | codex_registry.ml |
| catalog_tool_message.rs, image_detail.rs, tool_config.rs | done | codex_plan_view_image_context_tools.ml |
| code_mode.rs (naming) | surface | codex_code_mode_tools.ml |
| output_schema.rs | surface (raw JSON kept) | codex_tool_spec.ml |
| indirect_namespace_prefixes.rs, functions_namespace_function_prefixes.rs | done (conflict detection, code-mode/exec-prompt/search application) | codex_namespace_prefixes.ml |
| response_history.rs, tool_output.rs | done (tail retention, assistant budget, JsonToolOutput, code-mode conversion) | codex_tool_lifecycle_analytics_surface.ml |
| tool_call.rs, lib.rs | other (protocol/session types) | — |

## core/src/tools/handlers (specs + handlers)

Done/surface in codex_exec.ml, codex_plan_view_image_context_tools.ml,
codex_apply_patch.ml, codex_mcp_tools.ml, codex_multi_agents.ml,
codex_tool_search.ml, codex_code_mode_tools.ml:

- shell_spec, unified_exec{,/exec_command,/write_stdin} — done
  incl. real PTY (tty=true, forkpty), UNIFIED_EXEC_ENV, yield
  clamps (empty poll 5000..max, non-empty 250..30000), pipe
  stdin-closed except interrupt byte (process-group SIGINT),
  tty write failure on exited process ignored, exit code
  128+signal, 1 MiB head-tail collection cap with omission
  marker + CapturedStream render (Warning header), process-group
  SIGTERM/grace/SIGKILL termination, 64-process prune (protect
  8 recent, exited LRU first), stdin-approval review requirement
  + reason wording (round-trip = session).
- request_permissions — done tools-side incl. approval
  round-trip semantics (codex_request_permissions.ml);
  guardian/host transport = injection.
- apply_patch_spec, apply_patch — done (parser/streaming/apply/
  summary, AppliedPatchDelta exactness incl. failed-move
  committed destination, unreadable/symlink inexactness,
  unified_diff_from_chunks Myers + context radius,
  verify_apply_patch_args multiple-target/read errors,
  maybe_parse_apply_patch{,_verified} literal/implicit/shell
  heredoc incl. pwsh/cmd argv, cd literal rules, unsupported
  invocation, checked cwd/ambiguous parent); sandbox FS = T6.
- plan_spec/plan (Plan-mode rejection + PlanUpdate payload +
  "Plan updated"), view_image_spec/view_image (load+data URL,
  detail/original decision, sanitizer byte cap, ResizeToFit
  dimensions; upstream returns original bytes, history
  resizes), request_user_input_spec (spec done, TUI channel
  surface — the one remaining STUB), request_user_input_async/send_message_to_user_async
  (names/surface), tool_search_spec/tool_search (BM25 + registry dispatch over deferred handlers, activation set, model-only select, code-mode nested results),
  get_context_remaining{,_spec}, new_context_window{,_spec},
  current_time, sleep, environment_info, get_additional_context
  (rendering done; session state surface).
- mcp_resource_spec + mcp_resource/{list,list_templates,read}
  specs + execution dispatch done (codex_mcp_dispatch.ml);
  transport = host injection.
- list_available_plugins_to_install{,_spec},
  request_plugin_install_spec — done.
- multi_agents_spec (v1+v2) incl. spawn_agent_models_description
  (picker filter, backend support, 16 cap, effort truncation),
  multi_agents_common (collab errors, parse_collab_input,
  AgentToolOutput) — done; handlers multi_agents{,_v2}/*
  execution = agent/session surface.
- config.rs (codex_settings list/update spec, validate,
  confirmation elicitation), wait_for_environment.rs (spec +
  oversized-description fallback), list_agent_models.rs (spec)
  — done in codex_settings_environment_handlers.ml; elicitation/readiness/model
  listing transports = session line.
- dynamic.rs — definition + dispatch done
  (codex_mcp_dispatch.ml); extension_tools.rs definition
  surface done, adapter = extension line.
- mcp.rs — naming/hook-name/spec + call execution dispatch
  done (codex_mcp_dispatch.ml); transport = host injection.
- handlers/mod.rs — surface/other (session line).
- test_sync_spec — done (codex_code_mode_tools.ml).

## core/src/tools (non-handler)

- registry.rs — done (policy, collision, exposure tiers,
  dispatch_any outcome mapping, hook-input rewrite).
- router.rs — surface (model-visible/deferred views done;
  spec_plan integration other).
- spec_plan.rs — other/surface (tool planning; ordering subset
  in codex_plan_view_image_context_tools core_specs).
- context.rs — surface (exec output header done in codex_exec).
- hosted_spec.rs — done (web_search/image_generation specs in
  codex_plan_view_image_context_tools; execution provider-side).
- hook_names.rs, lifecycle.rs (source mapping + input shapes),
  call_trace.rs, metadata_metrics.rs, control_tool_analytics.rs,
  tool_namespaces_info.rs, native_tool_review.rs (request gate
  + decision mapping), user_messaging.rs (admission/delivery
  predicates), multi_agent_tool.rs (catalog override merge +
  namespace wrapping), mod.rs (is_goal_tool, tool-mode
  resolution, format_exec_output_for_model/str) — done in
  codex_tool_lifecycle_analytics_surface.ml.
- code_mode/{execute_spec,wait_spec} — done;
  code_mode/{output,response_adapter,telemetry} — done
  (codex_tool_lifecycle_analytics_surface.ml); code_mode/{mod,delegate,
  execute_handler,wait_handler,tool_definitions} — done
  tools-side (codex_code_mode_runtime.ml); JS engine/host
  process = host injection, not run here.
- approvals.rs, network_approval.rs, sandboxing.rs,
  orchestrator.rs, parallel.rs, events.rs,
  executed_tool_calls{,.rs}, tool_dispatch_trace.rs,
  runtimes/{mod,apply_patch,unified_exec{,/launch,
  /snapshot_metrics}} — other (T6 sandbox/approvals, session
  orchestration) or surface; not silently dropped.

## apply-patch/src (9 modules)

parser, streaming_parser, seek_sequence, text_file, file_update
(incl. unified_diff), lib (incl. delta/exactness), invocation
(literal/implicit/bash+pwsh+cmd heredoc, cd rules, verified
action, checked cwd) — done (codex_apply_patch.ml).
standalone_executable/main — argument shape/usage/exit codes
done in codex_settings_environment_handlers.ml (arg0 dispatch = cli line).
follow_symlinks=false no-follow FS = exec-server line.

## core/src/unified_exec (11 modules)

mod/errors — done (clamps, chunk id, error wording, caps).
process/process_manager — pipe+PTY execution, head-tail cap,
process-group termination, prune, write_stdin branches done.
shell_snapshot (prewarm/request gates), stdin_approval
(review_requirement, approval_reason, preapproval rule),
async_watcher (UTF-8 delta chunking, emitter quota, grace/
caps), oneshot (outcome rules), command_sessions,
process_state — done in codex_unified_exec_process_state.ml; process
transports/round-trips = session line.
output.rs CapturedStream render — done.

## MCP naming + exec-server surface

- codex-mcp/src/tools.rs + mcp/mod.rs sanitize — done
  (normalize_tools_for_model: prefix, sanitize, SHA1 collision
  hash, 128-byte budget, sort) in codex_mcp_tools.ml.
- exec-server-protocol method table (32 methods) + rpc.rs
  envelopes (bounded node count, duplicate-key rejection,
  discrimination) + protocol.rs/capabilities.rs/
  network_policy.rs/environment_config.rs types and camelCase
  serialization — done in codex_exec_server_surface.ml;
  server/client = OCCX-040 (other line).

## Remaining STUBs / other-line wiring

No STUB marker lines remain in the .ml sources.

Registered long tail, by owner (after round 4):
1. BM25: sparse embedding + f32 dot product transcribed
   (codex_bm25_scoring.ml); bit-exact parity with the crate
   still needs differential verification once testing resumes.
2. apply_patch sandbox FS + follow_symlinks=false (T6/exec-server);
   image pixel decode/resize/encode (host injection) —
   decision logic, header parsing and dimensions transcribed.
3. Live execution behind the transcribed semantics: actual
   rmcp server processes/sockets/HTTP+OAuth, guardian model
   call + UI transport, AgentControl thread/session objects,
   code-mode JS engine (V8) + gRPC host process, goals SQLite
   pool, exec-server sockets/processes, approvals/
   network_approval/sandboxing policy objects (T6;
   profile-level transforms in codex_request_permissions.ml).
   All decision/ordering/error semantics for these now live
   in the round-4 modules; wiring is integrator/session work.

## Round 9: live execution body wiring semantics

Eight new modules transcribe the live objects behind the
previously injected effects (state machines over injected
effects; nothing is spawned, opened, or run):

- codex_approval_policy_objects.ml — approvals.rs (ApprovalContext/
  Action/CacheKey/Resolution, hook -> guardian/user routing,
  managed human checkpoint gate, retry approval ids),
  network_approval.rs (NetworkApprovalService, pending host
  approvals, session host decisions, call attribution,
  registration/deferred finish), sandboxing.rs (ApprovalStore,
  with_cached_approval, ExecApprovalRequirement +
  default_exec_approval_requirement, sandbox override),
  orchestrator.rs run/retry order. User prompt surface reuses
  the stage-1 hybrid gate over ococ permission.ml via
  codex_request_permissions review_decision.
- codex_mcp_server_process.ml — rmcp stdio launcher (command,
  replacement slot/registration, cleanup claim, process-group
  termination plan, placement variants), streamable-HTTP retry
  + session expiry, OAuth storage/refresh-lock/issuer binding,
  discovery + login flow phases, connection-pool lease,
  connection-manager startup/required semantics.
- codex_agent_control_session.ml — LocalAgentControl/Runtime
  objects, tree membership/shutdown, thread object,
  start-or-steer submission outcomes, execution limiter,
  spawn/resume step order + rollback, interrupt/completion.
- codex_code_mode_host_process.ml — host CLI/listen parsing,
  HostLimits permits (2048 cells, 8192 in-flight), recent
  request-id ring, host process supervision/reopen, session
  table, deadline yield semantics, process metrics.
- codex_goals_sqlite_pool.ml — RuntimeDbSpec table (goals_1.
  sqlite), journal-mode policy (WAL/DELETE/RequireDelete),
  pool sizing + busy/acquire timeouts, connection-init order,
  busy retry, runtime init order + corruption recovery,
  transactional migration.
- codex_exec_server_transport.ml — listen URL (ws/stdio/stdio-mux),
  websocket auth/origin/readiness, noise authorization timeout,
  session registry attach/resume/detach/expire (80s recovery
  retention), pong watchdog, inbound caps, registry retry
  budgets, fs-helper LRU pool, session process table.
- codex_image_pixel_codec.ml — codec surface behind
  codex_image_decision: encoder params (legacy JPEG q85/WebP
  lossless/PNG RGBA8; sanitizer PNG fast+adaptive/JPEG q90),
  color types, ICC->sRGB gating, sanitizer + legacy pipeline
  stage order, decoded-pixel cap, malformed-decode mapping.
- codex_apply_patch_filesystem.ml — follow_symlinks plumbing
  (invocation false, forwarded Some(false)), no-follow access
  decisions, per-hunk FS step order, BoundOutput leaf/link/
  verify semantics, sandboxed-helper routing.

Remaining long tail: actual host wiring of these objects
(process spawn, sockets, HTTP, SQLite driver, image codec,
V8) by the integrator/session lines; precision byte-verify
vs upstream post-hard-rule. Note: codex_image_decision
can_preserve_source_bytes included Gif vs upstream
Png/Jpeg/WebP only — flagged round 9, fixed round 10.

## ococ overlap candidates (registered 2026-12-24, fix round 5; NOT replaced)

Per the new phase rule (differential consistency first,
then ococ overlap scan with re-acceptance), this line
only registers candidates.  No replacement was made this
round; the coordinator's occx/OCOC-OVERLAP.md is the
summary table.  "Verified" = ococ side is exercised by
the shipped opencode replica; every swap still needs
the differential harness for the occx surface re-run.

| occx tools module | ococ counterpart | overlap / notes |
|---|---|---|
| codex_json.ml | lib/json.ml | JSON parse/render; occx now has arbitrary-precision Raw_number (serde) that ococ json lacks -- swap would need that kept |
| codex_mcp_stdio_client.ml / codex_mcp_http_client.ml / codex_mcp_dispatch.ml / codex_mcp_tools.ml | lib/mcp.ml, lib/mcp_wiring.ml, lib/mcp_remote.ml, lib/mcp_resilience.ml | MCP client transports + dispatch; codex semantics differ (namespace, approval, _meta) -- transport/framing parts are candidates |
| codex_rmcp_oauth_store_body.ml / codex_rmcp_oauth_login_body.ml / codex_rmcp_ema_auth_body.ml | lib/oauth_exec.ml, lib/oauth_refresh.ml, lib/oauth_page.ml, lib/credential.ml, lib/credential_chain.ml, lib/auth_login.ml | OAuth login/refresh/credential storage effects (callback server, token refresh, store) |
| codex_http_client_tls_body.ml / codex_mcp_http_client.ml (https gap, entry 393) | lib/sqrequest.ml, sqrequest/sq_tls.ml, lib/http_engine.ml, lib/ai_http_runtime.ml | TLS/HTTP transport -- the https MCP host-injection gap is the top candidate |
| codex_exec.ml / codex_pty_spawn_contract.ml | lib/pty.ml, lib/pty_socket.ml, lib/tool_bash.ml, lib/run_cmd.ml | PTY spawn, process IO pumps, signal/exit handling |
| codex_apply_patch.ml | lib/tool_patch.ml, lib/file_mutation.ml | patch apply/seek; occx side already oracle-verified 51/51, swap risk high |
| codex_file_search_watcher_body.ml / codex_unicode_nucleo_ansi_body.ml | lib/fs_search.ml, lib/tool_glob.ml, lib/tool_grep.ml, lib/fuzzy.ml, lib/fuzzy_accents.ml, lib/unicode_norm.ml | file search, fuzzy scoring, unicode fold/normalize (byte-precision cluster) |
| codex_image_decision.ml / codex_image_pixel_codec.ml / codex_image_resize_v8_conversion_body.ml | lib/image_resize.ml, lib/media_lowering.ml, lib/tool_media.ml | image decode/resize/encode effects |
| codex_goals_sqlite_pool.ml / codex_sqlite_state_runtime.ml / codex_goals.ml | lib/sqlite_store.ml, lib/migrations.ml, lib/goal.ml | SQLite driver/pool/migrations -- occx has no sqlite effect yet |
| codex_git_process_effect.ml / codex_git_utils_body.ml | lib/repository.ml, lib/worktree.ml, lib/project_id.ml | git spawn/root discovery/worktree |
| codex_plugin_bundle.ml / codex_context_plugin_body.ml | lib/plugin.ml, lib/plugin_wiring.ml, lib/plugin_ocaml.ml | plugin load/framing (semantics differ: codex bundles vs opencode plugins) |
| codex_code_mode_runtime.ml / codex_code_mode_v8.ml | lib/codemode.ml, lib/codemode_exec.ml, lib/js_subset.ml | code-mode JS execution (V8 host-injection gap) |
| codex_exec_server_transport.ml / codex_process_socket_host_body.ml | lib/websocket.ml, lib/server_sse.ml, lib/pty_socket.ml | websocket frame codec, UDS socket handling |
| codex_shell_snapshot_body.ml | lib/web_shell_snapshot.ml, lib/snapshot.ml, lib/shell_registry.ml | shell snapshot capture/replay |
| codex_tool_search.ml / codex_bm25_scoring.ml | lib/embedding.ml, lib/session_search.ml, lib/tui_find.ml | BM25/search ranking (tie-order entry 5) |
| codex_deflate_miniz_body.ml / codex_archive_manifest_body.ml | lib/blob_store.ml, lib/session_blob.ml (gzip parts) | deflate/gzip byte identity (miniz cluster) |
| codex_crypto_hash_uuid_body.ml | lib/project_id.ml (sha1), lib/push_crypto.ml, lib/x25519.ml | hash/uuid primitives; occx vectors already verified pass 5 |
| codex_request_permissions.ml / codex_approval_policy_objects.ml | lib/permission.ml | approval/permission gating (hybrid popup already reuses ococ interaction) |
| codex_mcp_elicitation_resource_body.ml | lib/form_elicitation.ml, lib/form_present.ml | elicitation form presentation |
| codex_stream_parser_body.ml | lib/stream.ml, lib/ai_tool_stream.ml | stream parsing |
| codex_registry.ml / codex_tool_registry_assembly.ml | lib/tool_namespace.ml, lib/tool_loop.ml, lib/tool_wire.ml | tool registry/dispatch loop |

## Fix round 6 / pass 7 (2026-12-24)

Differential verdicts: 一致 263 / 版本漂移 12 / 真不同 87 /
blocked-live 36 / total 398 (34 flips, see
DIFFERENTIAL_SCAN_VERDICTS.md pass 7 section).  Selftest
550 -> 777/777.  Pure/decision surfaces verified against
upstream source with upstream tests ported; byte-precision
tables (Unicode 16 / nucleo / tree-sitter / miniz, crates
not vendored) and root-owned wiring remain.  ococ overlap
table above unchanged; no replacement this round.

## Fix round 7 / pass 8 (2026-12-24)

Differential verdicts: 一致 267 / 版本漂移 12 / 真不同 83 /
blocked-live 36 / total 398 (4 flips: nucleo score
tables/DP/atom kinds/constants, see
DIFFERENTIAL_SCAN_VERDICTS.md pass 8 section).  Selftest
777 -> 884/884.  New module codex_unicode_tables_body.ml
(1,343 lines, semantic name) with exact UCD 15.1 tables
generated from local /usr/share/unicode; nucleo matcher
rewritten exact for match_paths config; Porter2 stemmer;
regex (?i)/property/POSIX exact tables; execpolicy
canonical_key exact; tungstenite CloseCode table.
Residual byte-precision item is now the pinned-crate
Unicode version delta (tables exact at 15.1), plus
nucleo normalize IPA rows / non-ASCII char class,
tree-sitter and miniz unchanged.  ococ overlap: tui
codex_nucleo_fold simple-fold table is the same surface
as the new tables module (registered, not replaced);
ococ lib/unicode_norm.ml + lib/fuzzy_accents.ml remain
candidates for the overlap phase.  No replacement,
no commit/push/relay this round.

## Fix round 8 / pass 9 (2026-12-24)

Differential verdicts: 一致 283 / 版本漂移 12 / 真不同 67 /
blocked-live 36 / total 398 (16 flips: nucleo
normalize/char-class 6/207/214/249, fuzzy fold 9,
fold+grapheme 96/380, regex fold 186/199,
decomposition 187, grapheme 188/208, regex
property/POSIX 216-219; see
DIFFERENTIAL_SCAN_VERDICTS.md pass 9 section).
Selftest 884 -> 905/905 (build dir
/tmp/occx-build-tools).  New modules
codex_unicode_delta_body.ml (676 lines: regex-syntax
Unicode 16 overlay over UCD 15.1, Age/scx/WB/SB
ranges, script codes/boolean aliases, Rust/
unicode-normalization Unicode 17 delta additions)
and codex_nucleo_normalize_body.ml (77 lines: exact
nucleo DATA1/2/3 normalize incl. generate_table
defect + unreachable DATA2 tail), both semantic
names, registered in dune.  Per-consumer layering:
regex U16, grapheme U15.1 (unicode-segmentation
1.12.0), nucleo fold U15, lowercase/decomposition
U17 delta (working assumption recorded in headers).
Residual: 379 GCB/WB/SB/scx/InCB U16 deltas, 164
caseless fold version, 381 width (tui), tree-sitter/
miniz, root-owned wiring (supply list unchanged in
verdicts), https TLS and effect clusters.  ococ
overlap: tui codex_nucleo_fold, ococ
lib/unicode_norm.ml + lib/fuzzy_accents.ml registered
only; no replacement, no commit/push/relay this
round.

## Fix round 11 / pass 12 (2026-12-24)

Differential verdicts: 一致 306 / 版本漂移 12 /
真不同 44 / blocked-live 36 / total 398 (8 flips:
goals SQLite 24/240, proxy 27/239, git remotes
119/120, git baseline 124/126; see
DIFFERENTIAL_SCAN_VERDICTS.md pass 12 section).
Selftest 1002 -> 1067/1067.  New modules, all
semantic names under the 2000-line cap:
codex_sanitized_git_url.ml (protocol
sanitized_git_url.rs 1:1 + gix-url parse model),
codex_git_remotes_effect.ml (remotes.rs vs real
git), codex_git_baseline_effect.ml (baseline.rs:
lock, loose objects, git read-tree index, similar
diff render), codex_goals_sqlite_effect.ml
(GoalStore on real goals_1.sqlite via sqlite3 CLI
driver, sqlx _sqlx_migrations with SHA-384
checksums).  Proxy effect landed inside
codex_mcp_http_client.ml (env route, reqwest
NO_PROXY matcher added to
codex_http_proxy_sqlite_body.ml, absolute-form,
CONNECT tunnel with origin TLS pumped over a unix
socket, https proxy, 407/socks wordings); assembly
goal tools accept host goal_sqlite_home and run on
the SQLite store.  flock exclusive stub added to
codex_unix_effect_stubs.c.  Root wiring unchanged
(rechecked: dispatch text, interactive
request_user_input gate, no call-meta/agent-host/
goal supply); 391 supply is now goal_thread_id +
goal_sqlite_home.  ococ overlap: protocol
sanitized-url, ococ repository/sqlite_store,
sqrequest TLS registered only; no replacement,
no commit/push/relay this round.

## Fix round 13 / pass 14 (2026-12-24)

Differential verdicts: 一致 312 / 版本漂移 12 /
真不同 38 / blocked-live 36 / total 398 (3 flips:
execpolicy starlark 170/171/244; see
DIFFERENTIAL_SCAN_VERDICTS.md pass 14 section).
Selftest 1097 -> 1119/1119.  New modules, all
semantic names under the 2000-line cap:
codex_starlark_value/lexer/parser/runtime/builtins/
policy_evaluator (Extended dialect + f-strings,
standard globals, crate diagnostic rendering,
PolicyParser + load_policies + exec_policy_check_
files supply).  Oracle differential: 156 generated
policy files through codex execpolicy check,
149/156 byte-identical; residuals canonical_
matching skew (2), %-span, bracket/indent span
rendering, i64 ints, float dtoa quirks.  Assembly
mcp_call_meta callback is now server/tool-aware and
built at the transport call; codex_host_supply
gained mcp_call_meta_full/with_mcp_call_meta_full
(_codex_apps, plugin_id, confirmation policies,
node-repl bounded product_sku) with mock-MCP wire
capture in selftest.  Root wiring unchanged
(rechecked); occx_lib build blocked by tui
in-flight warning.  ococ overlap: starlark/host
supply (none in ococ) registered only; no
commit/push/relay this round.

## Fix round 15 / pass 16 (2026-12-24)

Differential verdicts: 一致 317 / 版本漂移 12 /
真不同 38 / blocked-live 36 / total 403 (no flips;
390/391/394 拟翻 zero-config only pending root
config fill, 15/388/174 pending root signature
swaps; see DIFFERENTIAL_SCAN_VERDICTS.md pass 16
section).  Selftest 1159 -> 1172/1172.  Root
create now consumes apply_root_supply (e3d1650f);
acceptance pinned end to end in selftest (goal
sqlite create, meta windowId "<thread>:0",
request_user_input Default-mode wording, dispatch
output JSON text, supply spec_plan gates).
evaluate_execpolicy_effect cli-shape supply added
(20/20 oracle byte-identical); starlark recurrence
fixes: %g/%G float Display, %e/%f non-finite,
attribute-span widening only for attribute errors.
occx/bin/main.exe builds with the expanded supply
record (root consumer compile check).  ococ
overlap: none new; registered only; no
commit/push/relay this round.

## Sandbox wiring scan (2026-12-25, tools line)

Exec/patch/MCP sandbox wiring vs upstream orchestrator.rs,
sandboxing.rs, safety.rs, handlers/mod.rs, exec_policy.rs.
Fixed: with_additional_permissions no longer bypasses the
sandbox (stays wrapped, fail-closed until the sandbox arm can
widen a profile) and is validated with upstream wording
(feature gate, missing/empty profile, mode mismatch);
require_escalated is the only first-attempt bypass; denial
detection matches SandboxDenial keywords (case-insensitive,
plus seccomp/sandbox/landlock/failed-to-write, SIGSYS 159);
retry-after-denial is distinguished from model-requested
escalation so the gate can apply wants_no_sandbox_approval
(OnRequest/Never surface the denial, no prompt, no silent
unsandboxed retry under Never); escalated requests under
Never/Granular-without-sandbox_approval and
with_additional_permissions outside OnRequest are rejected
with upstream wording; dangerous commands under Never are
Forbidden unless an explicit allow rule matches; prefix_rule
honored only when non-empty, unbanned (BANNED_PREFIX_
SUGGESTIONS incl. [git]) and a word-prefix of the command,
fallback widened past banned suggestions; apply_patch FS
check resolves symlinked ancestors (escape into outside or
protected dirs blocked), move destinations and protected
.git/.agents/.codex/.aws already checked; root wires
features.exec_permission_approvals into exec_options.
MCP: no sandbox wrap upstream or here (approval modes only,
matrix verified). Registered gaps: approved-hosts model
exists (codex_approval_policy_objects) but no managed-network
wiring in the exec path; apply_patch tool supply still
model-info gated off at the root; write_stdin policy-drift
approval (stdin_approval.rs) not retained; additional
permissions cannot widen the fixed sandbox_prefix profile.
Negative probes resident in codex_tools_selftest (wrapped
first attempt, escalated bypass, denial retry approved/
refused, additional validation, banned/unrelated prefix,
patch outside/.git/.codex/dotdot/move-dest/symlink/read-only
blocked, inside allowed). Selftest 1761/1761.
