# T5 tools differential scan verdicts (pass 1, 2026-12-23)

## Fix round 15 / pass 16 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 317 / 版本漂移 12 /
真不同 38 / blocked-live 36 / total 403.  No flips
(不提前翻): root landed apply_root_supply in create
(e3d1650f, in the round-14 bundle) but fills only
default_root_supply, so config-owned fields
(configured sqlite home, web_search mode/filters/
location, feature gates, turn metadata/service tier,
MCP tool metadata, multi-agent host) are still not
honored; 390/391/394 are 拟翻 for the zero-config
shape only, pending root config fill.  15/388/174
remain root-signature swaps (below).  Selftest
1159 -> 1172/1172 (one watch_missing load flake on
the first run, clean rerun; baseline 1159/1159 at
freeze).  Frozen list = the 38 真不同 of pass 15
(root 14, tree-sitter 7, miniz 4, code-mode/V8 3,
image 2, EMA 3, goldens 2, unicode 2, 398); work
restricted to it.  Pass-16 acceptance differential:
20-case execpolicy oracle set (stdout+stderr+rc)
20/20 byte-identical through the new cli-effect
supply.  No commit/push/relay.

Method (lion): failing cases pinned before fixing --
20-case starlark oracle probe (2 DIFF), occx CLI
execpolicy probes (parse diagnostic truncated,
--resolve-host-executables dropped), apply_root_
supply acceptance against upstream defaults and the
root create shape.  Root clusters, one at a time:
R1 %-format float shape; R2 diagnostic span widening;
R3 root supply defaults/gates; R4 dispatch/execpolicy
root signatures.  Three numbers: new findings 6 cases
/ 3 roots, severity 0 high, 3 medium (%g wrong value
shape, windowId missing from every MCP _meta, supply
apply clobbering a config-disabled request_user_
input), 3 low (%G exponent case, %e/%f inf wording,
attr-call span); source: 6 recurrence, 0 new-coverage
-- %-format/float root 3rd round (13-14-15),
diagnostic-span root 4th (12-13-14-15), root-supply
root 3rd (13-14-15).  Recurrence defense is at the
producer: %g/%G/%e/%f now share float_to_string,
attribute errors carry widen_span_to_call so only
they widen to the call span, supply gates travel in
the record instead of host pre-sets.  Drift split:
all six were 抄旧版 approximations; no 原版变 this
round (goldens recount 1991/241 re-verified exact,
37/39 stay oracle-skew 真不同, not reclassified).

Fixed (tools only): percent_format %g/%G = float
Display (%G uppercases only the exponent marker;
"%g" % 100000.0 = "100000.0", "%G" % 1000000 =
"1E+06"), %e/%E/%f/%F non-finite = +inf/-inf/nan.
Attribute-not-found span: widen_span_to_call on
star_error, set only by raise_attr_error, consumed
by eval_call; receiver errors (variable/index/
division) keep the inner span ("s".nope() underlines
the call, json.encode(...) underlines json).
default_root_supply window_id = Some "<thread>:0"
(Session::current_window_id).  root_supply gains
supply_request_user_input_enabled / goals / update_
plan / apply_patch / request_permissions gates with
zero-config defaults; apply_root_supply sets them
(previously request_user_input_enabled was forced
true, clobbering config).  dispatch_output_json_text
+ dispatch_function_call_output_text serialized
supply.  evaluate_execpolicy_effect in the policy
evaluator matching the cli driver effect shape
(rules as (path, contents), Ok without trailing
newline, Error without the "Error: " head, cause
lines indented, resolve_host_executables honored).

Supply (held 真不同, root signatures in
codex_host_supply.ml header): dispatch -- run_tool
returns dispatch_output_json_text, codex_turn parses
it as the function_call_output output JSON value
(15/388); execpolicy -- bin/main evaluate_execpolicy
swaps sandbox effect for
Codex_starlark_policy_evaluator
.evaluate_execpolicy_effect and the cli driver
threads --resolve-host-executables (174); create --
fill config-owned supply fields + multi-agent host
(18/51, and 390/391/394 full flip).  Acceptance
pinned in selftest: default-supply assembly exposes
request_user_input/goals/web_search, goal create
persists goals_1.sqlite, Default-mode unavailable
wording, meta windowId, gate application, dispatch
output JSON text.  Byte-precision clusters
rechecked, none closable in tools alone: miniz
34/98/248/385 (miniz_oxide 0.8.9 internal probe/
flush order, no vendored source), tree-sitter 7
(no parser.c/node-types in tree), unicode 379/381
(local UCD 15.1, 381 tui-owned), goldens 37/39
(recount exact, compare vs skewed oracle).

ococ overlap candidates: %-format/attr-span/supply
gates (none in ococ) -- registered, not replaced.

## Fix round 14 / pass 15 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 317 / 版本漂移 12 /
真不同 38 / blocked-live 36 / total 403.  No flips
among the 38: the densest remaining clusters are
root-owned (14), tree-sitter table data (7) and
miniz byte identity (4), none closable inside
occx/lib/tools alone.  New entries 399-403, all
一致, from the frozen oracle differential list
below.  Selftest 1119 -> 1159/1159 (baseline rerun
at round start: 1110/1118 with proxy-mock/watch
timeouts under parallel-partition load; final full
run clean, so those 8 were load flakes, not
regressions -- regression check stopped and
re-ran before fixing, per lion scan rules; root
cause was a port-file partial-write race in the
selftest harness, fixed to retry).  Frozen
62-case oracle differential: 62/62 byte-identical
(stdout+stderr+rc) after fixes.  No
commit/push/relay.

Method (lion scan rules, from this round): failing
cases pinned before fixing (62-case execpolicy
oracle differential, 13 DIFF at freeze), clustered
by root, one root at a time, shared-layer consumers
listed before touching the shared layer, later work
restricted to the frozen list.  Root clusters:
R1 arbitrary-precision ints + i32 unpack contracts
(399); R2 scientific float shape (400); R3 lexer/
parser/render diagnostic spans+wording (401);
R4 %-format conversions+wording (402); R5 call
stack bound (403); R6 builtin param contracts
(getattr/attribute suggestion/int/chr/range, in
399/401 evidence); R7 unified root supply (held
真不同 surfaces below).  Three numbers: new
findings 13 cases / 7 roots, severity 2 high
(recursion crashed the process with OCaml Stack
overflow; i64 wrap silently changed policy values),
6 medium (tab indent accepted, int whitespace
accepted, %-format %c accepted, shift/index/range
bounds, float magnitude wrong at 99999999.0),
5 low (span/wording bytes); source: 5 recurrence
of registered residuals (bigint, float shape,
%-format span, bad-indent/unterminated spans,
recursion bound) vs 8 new-coverage (tab, ** token,
ellipsis, dup kwarg, getattr, int parse, chr/range
params, attribute suggestion); same-root recurrence
count: diagnostic-span root 3rd round (12-13-14),
float/int precision root 2nd, others 1st.
Drift split: canonical_matching remains oracle-
predates-source (原版变, kept, not a defect);
bigint/float/%-format were 抄旧版 approximations of
starlark 0.14.2 behavior the oracle already had.

Fixed: codex_starlark_bigint.ml (new, semantic name,
under cap): sign+base-1e9 limbs, exact add/sub/mul,
truncating+floor divmod, two's-complement bit ops,
shifts (left count bound 100000, zero exempt;
negative shift wordings), radix parse/render, exact
float conversion/comparison, i32 fit/truncation.
V_int/E_int/T_int now carry it; range/chr params
unpack i32 with the crate's truncated unpack
message and a1/a2/a3/i param names; index/repeat/
slice counts raise the i32 wording.  Float
scientific shape transcribed from oracle probes:
floor(log10) exponent, mantissa integer/fraction
formatted separately (99999999.0 -> 9e+07,
1e-320 -> 10.019802e-321, 5e-324 -> infe-324).
Diagnostics: tabs rejected (blank/comment lines
exempt, anchored at previous token end), unfinished
string literal, "new indentation block" wording,
incorrect-indentation codemap multi-line span,
EOF-in-bracket degenerate 1:1 span, ** and ->
tokens, ellipsis value, repeated named argument at
parse time, comparison-chain operator span, tuple
span ends at close-paren begin.  %-format: only
s r d x X o e E f F g G %%, crate wordings (format
(%d) operation, float|int mismatch, Too/Not enough,
Incomplete format), negative radix sign+magnitude.
Recursion: depth 49 user calls, then "Starlark
call stack overflow" with the full frame chain.
getattr Operation `.name` wording + frame, attribute
did-you-mean, int() no-trim/base validation/prefix
rules, chr() wordings.

Supply (held 真不同, root-owned): unified single
entry in codex_host_supply.ml --
default_root_supply + apply_root_supply set goal
thread/sqlite home (391), full MCP _meta callback
(394), request_user_input gate (390: enabled stays
true, modes+in_plan_mode supplied), multi-agent
enable/host (18/50), web_search config (51) in one
record update.  Root consumption contract written
in the module header with the complete consumer
list (grep-verified): codex_tools_runtime.create
(apply_root_supply), codex_tools_runtime.dispatch
(dispatch_function_call_output for 15/388), CLI
execpolicy check dispatch
(exec_policy_check_files for 174).  No other
partition consumes the assembly host/dispatch.
Selftest proves apply_root_supply end to end
(goal/meta/gates) in-process; root still must call
it, so 15/18/50/51/174/388/390/391/394 stay 真不同.

Held: tree-sitter consumer inventory rechecked
against upstream 52baeae (bash/powershell/snapshot/
apply-patch kind literals); inventory matches but
grammar table data still not vendored, so
12/97/246/373/375/377/378 stay 真不同.  Remaining
main clusters (真不同 38): root wiring
(15/18/21/22/23/25/50/51/99/174/388/390/391/394),
tree-sitter (12/97/246/373/375/377/378), miniz
(34/98/248/385), code-mode/V8 (19/20/281), image
(31/241), EMA (341/369/372), goldens skew (37/39),
unicode (379/381), 398 cross-partition.

ococ overlap candidates: bigint (none in ococ),
root supply (none) -- registered, not replaced.

## Fix round 13 / pass 14 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 312 / 版本漂移 12 /
真不同 38 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 3 (170 execpolicy parser builtins
validation order, 171 example validation deferred,
244 effect wiring starlark execpolicy).  No new
entries.  Selftest 1097 -> 1119/1119.  No
commit/push/relay.  Evidence: upstream source 52baeae
(parser.rs) + oracle differential over 156 generated
policy files through `codex execpolicy check`
(0.164.0-alpha.9): 149/156 byte-identical
(stdout+stderr+rc); residuals are canonical_matching
(2 cases, oracle predates the source field -- skew,
kept), %-format span one caret, unterminated-bracket
and bad-indent diagnostic rendering.  Toolchain
disappeared mid-round (service restart) and was
restored with occx-toolchain/restore-toolchain.sh.
occx_lib build recheck blocked by tui partition
in-flight partial-match warning, not tools.

Fixed: starlark evaluator landed as six semantic
modules under the 2000-line cap --
codex_starlark_value.ml (spans/AST/values/diagnostic
rendering), codex_starlark_lexer.ml (indentation,
raw/triple/bytes/f-strings), codex_starlark_parser.ml
(Extended dialect: def/lambda/comprehensions/dicts/
slices/*args/**kwargs, comparison-chain and reserved
keyword parse errors, load rejected with the
no-loader wording), codex_starlark_runtime.ml
(operators, indexing/slicing, %-format restricted to
crate conversions, string/bytes non-iterable),
codex_starlark_builtins.ml (standard globals,
string/list/dict methods, starlark_module argument
binding errors), codex_starlark_policy_evaluator.ml
(closures, deferred example validation from the
parse-start count, PolicyParser + load_policies +
exec_policy_check_files supply).  Builtin bodies stay
in codex_execpolicy_body and run in upstream
validation order; diagnostics match the crate
(traceback frames for builtin-raised errors, codemap
underline, did-you-mean by edit distance over static
module scope, frame source truncated at 80 chars).
Registered residuals: i64 integers (crate has
arbitrary precision), float rendering shape
(scientific at exp>=6/<=-6, %.6e mantissa trimmed;
99999999.0-class dtoa quirks), iterator values
materialize as lists, bad-indent/unterminated-bracket
span rendering, unicode case tables subset.

Supply (held 真不同, root-owned): (394) assembly
mcp_call_meta callback now carries server + tool and
the meta is built at the MCP transport call (not at
dispatch), so codex_host_supply gained the full
build_mcp_tool_call_request_meta shape --
mcp_call_meta_full / with_mcp_call_meta_full:
node-repl product_sku bounded re-insertion,
codex_apps _codex_apps (call_id, host-owned
root_turn_id), plugin_id, openai/confirmation_
policies (guardian-suppressed, empty object kept),
then thread/session/window/item ids; mock MCP wire
capture in selftest proves _meta reaches tools/call
with the dispatch item id.  (174) exec_policy_check_
files is the one-call CLI supply (load_policies
anyhow context wordings + check JSON); root dispatch
of `execpolicy check` remains.

Held: root wiring rechecked (lib/codex_tools_
runtime.ml still dispatch_model_call text,
request_user_input_enabled=interactive, no goal/
meta/multi-agent/execpolicy supply consumed).
Remaining main clusters (真不同 38): root wiring
(15/18/21/22/23/25/50/51/99/174/388/390/391/394),
tree-sitter (12/97/246/373/375/377/378), miniz
(34/98/248/385), code-mode/V8 (19/20/281), image
(31/241), EMA (341/369/372), goldens skew (37/39),
unicode (379/381), 398 cross-partition.

Root supply list (one call each): Supply.dispatch_
function_call_output for 388/15; Supply.with_mcp_
call_meta_full (+ metadata_for) for 394; Supply.
with_goal_host_of_config for 391; Starlark.exec_
policy_check_files for 174; multi_agent_host +
feature/depth gate; web_search config; request_
user_input exec gate (390); CLI subcommands/
guardian/code-mode/exec-server wiring; OAuth/EMA
effect execution.

ococ overlap candidates: starlark evaluator (none in
ococ), host supply meta (none) -- registered, not
replaced.

## Fix round 12 / pass 13 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 309 / 版本漂移 12 /
真不同 41 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 3 (10 shell snapshot capture+replay,
32 plugin bundle pack/unpack+manifest, 245 effect
wiring plugin headers).  No new entries.  Selftest
1067 -> 1097/1097 (build --build-dir in home; /tmp
tmpfs full from parallel tracks; proxy env must be
cleared or round-11 proxy checks fail on the VM
no_proxy bypass; watch_missing inotify check flaky
under parallel load, green on rerun).  Root bin
build rechecked after assembly change.  No
commit/push/relay.  Evidence: upstream source
52baeae + tar crate 0.4.44 header/builder docs
(HeaderMode::Complete default, new_gnu magic) +
live local effects (real bash/zsh login capture and
replay, python tarfile interop both directions).
Oracle live surfaces remain unreachable from the
CLI; source+effect-verified, not live-probed.

Fixed: (10) new codex_shell_snapshot_effect.ml:
capture_snapshot without credential broker (login
-lc derive_exec_args, stdin /dev/null, cwd, full env
minus CODEX_TOOL_CALL_ID + non-inheritable, 10s
timeout with group kill, upstream timeout/execute/
exit/invalid-capture wordings incl. ShellType Debug
vs name() split), parse via transcribed body
(parse_shell None: zsh tied arrays degrade to
UnparsedArray, tree-sitter cluster), render_script
allowed keys via populate_env policy, write under
<codex_home>/shell_snapshots with parent creation,
replay with exec-server restore flags (bash -pc +
set +o privileged, zsh -fc + setopt RCS, sh -c) and
protected restore failure.  Selftest: bashrc
export+alias+function captured, replayed in a shell
whose HOME has no rc (env+fn restored), zshrc marker,
powershell + timeout wordings.  (32/245) new
codex_plugin_bundle_effect.ml: pack (preconditions
incl. agent manifest schema+name validity, sorted
tree walk, GNU headers Complete metadata with full
st_mode, dir slash, longname past 100 bytes, two
zero blocks, gzip default, size cap), unpack
(ustar/GNU/pax reader, checked path + size cap +
link/other-type rejections from decision body, mode
preserved), npm package (fresh extracted create_dir
never reuse/follow, 250MiB cap, package root).
Selftest ports upstream portable/invalid/npm tests
plus deep 40-segment longname tree, exec mode,
hand-built symlink rejection, python tarfile pax
read + occx-pack read-back.  Registered residuals:
longname header mode/uid/gid, SizeLimitedBuffer
failing-write byte count (flate2 chunking), gzip
bytes = miniz cluster unchanged.

Supply (held 真不同, root-owned): new
codex_host_supply.ml -- resolve_sqlite_home
(configured > CODEX_SQLITE_HOME trimmed/resolved
against cwd > codex_home), with_goal_host /
with_goal_host_of_config (391 now one call),
mcp_call_meta_of_session + with_mcp_call_meta
(callId, x-codex-turn-metadata with service_tier
insert/remove + product_sku removal, threadId/
sessionId/windowId/itemId overwrites; 394),
function_call_output_json +
dispatch_function_call_output (388/15).  Assembly
gained pending_item_id + dispatch_*_with_item_id so
the Responses item id reaches mcp_call_meta without
changing the model_call record root literals build.
Residuals: codex-apps _codex_apps + confirmation
policies + node-repl product_sku exception need
server name/approval metadata the host callback
does not carry.

Held: root wiring rechecked (lib/codex_tools_
runtime.ml still dispatch_model_call text,
request_user_input_enabled=interactive, no goal/
meta/multi-agent supply; supply constructors above
are the root's one-call wiring).  Byte-precision
residuals unchanged: miniz (34/98/248/385),
tree-sitter (12/97/246/373/375/377/378), unicode
379 (GCB/WB/SB/scx U16 deltas; local UCD is 15.1,
no vendored 16.0 auxiliary files), image/V8/
starlark/guardian/exec-server/EMA clusters as
round 11.  Remaining main clusters (真不同 41):
root wiring, tree-sitter, miniz, effect clusters.

Root supply list (one call each now):
Supply.dispatch_function_call_output for 388/15;
Supply.with_mcp_call_meta + item id for 394;
Supply.with_goal_host_of_config for 391;
multi_agent_host + feature/depth gate; web_search
config; request_user_input exec gate (390: root
sets enabled=interactive, assembly default is
Plan-mode registry); CLI subcommands/guardian/
code-mode/exec-server wiring; snapshot capture/
replay + plugin pack/unpack effects callable from
tools partition; OAuth/EMA effect execution.

ococ overlap candidates: host supply (none in
ococ), snapshot spawn shape copy-style from git
effect, tar codec (ococ has none) -- registered,
not replaced.

## Fix round 11 / pass 12 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 306 / 版本漂移 12 /
真不同 44 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 8 (24 goals SQLite statements, 27
http-client proxy/TLS/cookie decisions, 119 remote urls
config parse + publish, 120 empty fetch url reset
probe, 124 baseline ensure/reset/version gate, 126
baseline diff entries + mode labels, 239 effect wiring
http tls proxy, 240 effect wiring sqlite goals).
No new entries.  Selftest 1002 -> 1067/1067 (build
--build-dir /tmp/occx-build-tools; /tmp tmpfs was full
from parallel tracks, so iteration ran in an isolated
home build dir with TMPDIR redirected, final /tmp
attempt recorded in the round report).  No
commit/push/relay.  Evidence: upstream source 52baeae
+ live local effects (real git binary, sqlite3 CLI
driver, python proxy/TLS mock MCP servers).  Oracle
live surfaces for these remain unreachable from the
CLI; source+effect-verified, not live-probed.

Fixed: (27/239) outbound proxy effect in
codex_mcp_http_client.ml: environment route resolution
reused from codex_http_proxy_sqlite_body (scheme env
order, upper-then-lower, empty unset), reqwest
NoProxy matching added to that body (domain+subdomains
with/without leading dot, IP/CIDR literal-only, *),
absolute-form + Proxy-Authorization (Basic from
percent-decoded userinfo, wire only) for http origins,
CONNECT tunnel for https origins with origin TLS over
a 0600 unix socket pumped through the tunnel (proxy
credentials never in openssl argv), https proxy scheme
(TLS to proxy, then CONNECT), socks/other schemes ->
upstream InvalidProxyConfig wording for route class
other, 407 -> proxy authentication required.  Selftest:
absolute-form + Basic auth recorded by mock proxy,
NO_PROXY bypass leaves no proxy record, CONNECT
authority + tools/list through tunnel, socks wording.
Cookie store remains ChatGPT-cloudflare-scoped
upstream (not MCP); no MCP cookie behavior to wire.
(24/240) new codex_goals_sqlite_effect.ml: real
goals_1.sqlite via sqlite3 CLI driver subprocess,
upstream migrations verbatim in sqlx _sqlx_migrations
(SHA-384 checksums, opposite-line-ending acceptance,
ignore_missing for newer versions, VersionMismatch /
dirty wordings), pool init order (empty-db auto_vacuum
INCREMENTAL + journal adoption, synchronous matched,
foreign_keys on, busy_timeout, 100/200ms busy-retry
ladder), all GoalStore operations on the transcribed
statement bodies (hex-encoded text binds/columns so
arbitrary objective bytes round-trip), snapshot +
deferral in BEGIN IMMEDIATE.  Assembly goal tools now
run on this store when the host supplies
goal_sqlite_home (new host field, default None =
in-memory unchanged).  Selftest: replace/insert-conflict/
accounting budget-limit/update guards/deferral/delete
RETURNING/reopen persistence/migration rows, SHA-384
abc vector, assembly create+get through dispatch.
(119/120) new codex_sanitized_git_url.ml (protocol
sanitized_git_url.rs 1:1: helper peel + command-payload
rejection, SCP IPv6 fallback, http/https-only authority
terminators, preserve-original rule; upstream test
vectors ported) and codex_git_remotes_effect.ml
(remotes.rs against real git: NUL config query with
GIT_CONFIG cleared, disposition/pending order reused,
publish callback, ls-remote --get-url native
resolution, reset probe with nulled global config;
valueless-entry whole-collection abort preserved).
VM note: the hatch-git wrapper strips url.*.insteadOf
from config files, so the selftest injects the rewrite
via env config (same git expansion path); on a stock
git the config-file form takes the identical route.
(124/126) new codex_git_baseline_effect.ml: baseline
lock (flock exclusive stub added), control-dir gates,
discard/init/write-tree/commit/version-last order,
loose git objects (SHA-1 + zlib via deflate body),
index via real git read-tree with pinned env exactly
as upstream, HEAD entries/blobs via git plumbing with
useReplaceRefs=false, bounded walk with excluded-set
reset, diff entries + similar unified render at
context 3 with mode labels.  Selftest: reset clean
diff, ls-files excludes oversized, M/A/D/mode-change
changes + unified sections, ensure-after-version-loss
re-adds as additions.

Held (evidence updated, still 真不同): root-owned
wiring unchanged (bin/ + lib/codex_tools_runtime.ml
still dispatch_model_call text, request_user_input_
enabled=interactive, no mcp_call_meta/multi_agent_host/
goal_thread_id supply; rechecked pass 12).  391 supply
is now one host record away: goal_thread_id +
goal_sqlite_home.  Tree-sitter (12/97/246/373/375/377/
378), miniz (34/98/248/385), code-mode/V8 (19/20/281),
guardian/elicitation (21/23), image/audio (31/241),
plugin bundle (32/245), starlark (170/171/244),
shell snapshot (10), exec-server RPC (25), EMA/legacy
refresh (341/369/372), goldens drift (37/39), unicode
residuals (379; 381 tui), 398 cross-partition.
Remaining main clusters (真不同 44): root wiring,
tree-sitter, miniz, and the effect clusters above.

Root supply list: dispatch_model_call_output_json
consumption; multi_agent_host + feature/depth gate;
web_search config; mcp_call_meta; request_user_input
exec gate; goals thread id + goal_sqlite_home (new,
sqlite persistence ready); CLI subcommands/guardian/
code-mode/exec-server wiring; OAuth login/store + EMA
exchange effect execution behind the verified
decisions.  New supply: proxy routing is automatic
from the environment in the MCP http transport;
remotes/baseline/goals-sqlite effects are callable
from the tools partition.

ococ overlap candidates: protocol sanitized-url shapes
(now copy-style duplicated in tools, registered),
ococ lib/repository.ml remotes, lib/sqlite_store.ml,
sqrequest sq_tls vs openssl transport, tui
codex_nucleo_fold, ococ unicode_norm/fuzzy_accents --
all registered, not replaced.

## Fix round 10 / pass 11 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 298 / 版本漂移 12 /
真不同 52 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 10 (8 file-watcher backend, 70
cargo-bin/runfiles effect, 101 git spawn/kill-tree/
timeout, 131 find-up, 133 nfs, 134 local logs lock,
135 environment accessor, 238 fs notify effect,
327 catalog cache identity, 393 https MCP TLS).
No new entries.  Selftest 954 -> 1002/1002 (build
--build-dir /tmp/occx-build-tools10).  No
commit/push/relay.  Evidence: upstream source
52baeae + Rust std/core hash sources (doc.rust-lang
.org) + assert_cmd 2.1.2 (Cargo.lock pin, docs.rs)
+ live local effects (inotify, flock, statfs,
openssl s_client against a python TLS mock MCP
server with a generated CA).  Oracle live surfaces
for these remain unreachable from the CLI;
source+effect-verified, not live-probed.

Fixed: (393) https MCP transport landed in
codex_mcp_http_client.ml: transport abstraction
(plain socket | openssl s_client subprocess),
strict verification (-verify_return_error,
-verify_hostname / -verify_ip for IP SANs, SNI for
DNS names, ALPN http/1.1, TLS 1.2 floor, rustls
cipher suites), custom CA per custom_ca.rs
(CODEX_CA_CERTIFICATE > SSL_CERT_FILE, empty =
unset, bundle added to system roots, upstream
read/load error wordings before any traffic).
Credentials travel only over the child stdin pipe;
stderr drained for diagnostics only.  Selftest:
untrusted self-signed rejected, custom-CA
initialize + tools/list + session ok, unreadable
CA wording.  Proxy CONNECT (27/239) still open.
(327) env value hash closed: DefaultHasher =
SipHasher13 zero keys with no integer write methods
(core/hash/sip.rs), so derived Hash of
Option<OsString> is disc_i64_le ++ (len_usize_le ++
bytes)?; siphash13 copy-style reused from sandbox
line (overlap registered in code), 6 independent
vectors asserted; values never stored/logged.
(8/238) new codex_file_watcher_effect.ml (792
lines): inotify backend + reader thread, all
routing via the transcribed watcher body (dedupe,
fallback actual path, changed-path mapping,
excluded roots, ref-count transitions, coalescing,
throttle/debounce); recursive subdir watches,
new-subtree arming; exec-server missing_watch
transcribed too (64-path caps, ancestor watches
armed before verification, symlink/non-local-fs
rejection via statfs magics ext4/XFS/btrfs/tmpfs/
overlay, mount-table invalidation, ASCII-casefold/
non-ASCII event matching).  (131/133/134/135) new
codex_file_system_effect.ml (~430 lines): find-up
lexical probe order + policy + absolute-marker
InvalidInput, is_nfs via statfs f_type, local_logs
0700 recursive create + flock shared NB + dev/ino
verify + retryable init, environment accessor
(identity key, Weak-drop simulation, watch gate,
forwarded ops incl. UTF-8 text validation and
per-entry metadata batch).  (70) new
codex_cargo_bin_effect.ml (~330 lines): env keys
incl. dash->underscore, runfiles manifest parsing
(escapes, dir fallback) + rlocation, assert_cmd
2.1.2 fallback (target dir/deps pop, exact
"Cause: Cargo command not found" wording -- prior
body's "binary not found" was fabricated, bypassed),
write_executable via /bin/sh printf child +
chmod 0755, copy_executable via /bin/cp child +
source mode reapplied (prior body plan "mode 0755,
preserve nothing" was a defect, corrected in
codex_approval_network_process_utils_body.ml).
(101) git effect defects found and fixed: env
scrub list was a fabricated API-key set -- now the
real 9 non-inheritable names (shell_environment.rs,
case-insensitive, caller overrides scrubbed too,
reusing Codex_shell_spawn_environment); setsid ->
setpgid process_group(0); spawn failure exit-127
impostor -> CLOEXEC error pipe -> None; signal
exit status_code 128+n -> None with Rust
ExitStatus display "signal: N (SIGNAME)" (OCaml
signal numbers mapped to OS).  New C stubs
codex_unix_effect_stubs.c (setpgid/statfs/flock/
inotify) registered in dune with the 3 modules.

Held (evidence updated, still 真不同): root-owned
wiring unchanged (bin/ still does not consume
dispatch_model_call_output_json/mcp_call_meta/
multi_agent_host/goal_thread_id/content_items,
rechecked pass 11); proxy CONNECT/TLS/cookie
(27/239), tree-sitter grammar not vendored
(12/97/246/373/375/377/378), miniz byte identity
(34/98/248/385), goals SQLite (24/240/391),
shell snapshot (10), exec-server RPC (25),
plugin bundle (32/245), starlark (170/171),
git remotes/baseline (119/120/124/126),
code-mode/V8 (19/20/281), guardian/elicitation
(21/23), image/audio (31/241), goldens drift
(37/39), unicode residuals (379; 381 tui),
398 cross-partition.  Remaining main clusters
(真不同 52): root wiring, proxy, tree-sitter,
miniz, and the effect clusters above.

Root supply list (unchanged): dispatch_model_call_
output_json consumption; multi_agent_host +
feature/depth gate; web_search config; mcp_call_meta;
request_user_input exec gate; goals thread/store;
CLI subcommands/guardian/code-mode/exec-server
wiring; OAuth login/store + EMA exchange effect
execution behind the verified decisions.  New
supply: watcher/fs/cargo-bin effects and https MCP
are callable from tools partition; root may wire
watch_missing_fn from codex_file_watcher_effect.

ococ overlap candidates: sandbox siphash13 (now
copy-style duplicated in catalog body, registered),
sqrequest sq_tls pure-OCaml TLS vs openssl
subprocess transport (registered, not replaced),
tui codex_nucleo_fold, ococ unicode_norm/
fuzzy_accents, sandbox windows dangerous section.

## Fix round 9 / pass 10 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 288 / 版本漂移 12 /
真不同 62 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 5 (5 BM25 ranking, 14 dangerous-
command windows predicates, 29 websocket error
wordings, 164 execpolicy canonical caseless fold,
396 regex-lite error Display).  No new entries.
Selftest 905 -> 954/954 (build --build-dir
/tmp/occx-build-tools9).  No commit/push/relay.
Oracle 对拍 this round: oracle binary string table
(tungstenite git 4fffad3 wordings incl. fork-only
WriteBufferFull/AttackAttempt/SubProtocol/proxy
variants, regex-lite ERR_* constants) + upstream
source 52baeae + crate sources (bm25 2.3.2,
fxhash 0.2.1, regex-lite 0.1.8 hir/parse.rs,
caseless 0.2.2 attribution); live oracle surfaces
for BM25/tool_search, regex-lite managed
requirements and dangerous-command approval were
not reachable from the CLI, recorded as
source/strings-verified, not live-probed.

Fixed: (5) BM25 exact crate transcription -- four
defects in the prior sparse-dot model: embed emits
one entry per token occurrence (duplicates kept,
value from total in-doc tf); token identity is the
fxhash32 index (SEED32 0x27220a95, u32 LE chunks +
per-byte remainder, str hash 0xff terminator;
verified against crate doctest indices); scorer
token_frequencies counts corpus occurrences, not
document frequency (idf can go negative); score
iterates query indices incl. duplicates, matches
returns every relevant doc with no score>0 filter
(NaN ties).  Upstream collects relevant ids via
HashSet, so tie order is nondeterministic upstream;
corpus order kept as deterministic representative.
Tokenizer now deunicode (Latin/Greek/Cyrillic/
NFD-strip subset; CJK/emoji names drop to "[?]",
registered residual) -> Unicode lowercase ->
UAX#29-ish word segmentation (underscore and
apostrophes join) -> stopwords -> Porter2.
(164) caseless 0.2.2 fold table proven Unicode
16.0 (attribution text); canonical_key now folds
with full_fold_caseless = 15.1 full fold + U16
simple additions only -- U17 Beria Erfe and
A7CE/A7D2/A7D4 no longer fold (selftest vector).
(396) regex-lite transcribed from hir/parse.rs:
bare static error messages (Display is the message
alone), ASCII Perl classes/word boundaries/case
folding, no \p classes, no class set operations
or nested classes, POSIX-unknown error, flags
i/m/s/R/U/x with 'u' accepted as no-op (prior code
had U/R inverted and emitted regex-syntax span
rendering).  (29) tungstenite Error/Capacity/
Protocol/Url/Tls/SubProtocol Display types added
to spawn_socket_dial body, wordings verified
against oracle strings (fork variants included;
crates.io 0.13 SendQueueFull/HeaderTooLong/
TcpBufferFull absent from oracle, not emitted).
(14) windows dangerous-command predicates
copy-style reused from sandbox line into new
codex_windows_dangerous_commands.ml (515 lines,
shlex inlined to avoid module cycle) with
default_dangerous_rule_host wiring in tree_sitter;
sandbox original unchanged, overlap registered.

Held (evidence updated, still 真不同): 327 catalog
cache identity (vetoes, LRU identity, fingerprint
field order, credential-policy tags and env-var
name+value-hash construction re-verified exact
against codex-mcp tool_catalog_cache.rs; residual
is the DefaultHasher Option<OsString> value-hash
byte encoding, unverified), 379 property ranges
(GCB/WB/SB/scx U16 deltas still unverified), 381
width (tui partition), tree-sitter/miniz/https-TLS
unchanged, root-owned wiring and effect clusters
unchanged.  Root bin/ still does not consume
dispatch_model_call_output_json/mcp_call_meta/
multi_agent_host/goal_thread_id/content_items
(rechecked pass 9, unchanged this round).

Remaining main clusters (真不同 62): root-owned
wiring (15/18/22/51/99/174/388/390/391/394), https
TLS (393/27/239), elicitation/guardian +
exec-server/code-mode/plugin effects, fs/watcher/
snapshot/git effects, tree-sitter/miniz byte
identity, 327/379/381 residuals above.

Root supply list (unchanged): dispatch_model_call_
output_json consumption; multi_agent_host +
feature/depth gate; web_search config; mcp_call_meta;
request_user_input exec gate; goals thread/store;
CLI subcommands/guardian/code-mode/exec-server
wiring; OAuth login/store + EMA exchange effect
execution behind the verified decisions.

ococ overlap candidates: tui codex_nucleo_fold,
ococ lib/unicode_norm.ml + lib/fuzzy_accents.ml,
sandbox codex_mount_projection_policy windows
section (now duplicated in tools), sandbox
siphash13 (candidate for 327) -- all registered,
not replaced.

## Fix round 8 / pass 9 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 283 / 版本漂移 12 /
真不同 67 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 16 (6/207/214/249 nucleo normalize +
char-class, 9 fuzzy fold, 96/380 fold+grapheme,
186/199 regex fold, 187 decomposition, 188/208
grapheme, 216-219 regex property/POSIX).  No new
entries; defects found inside existing surfaces and
fixed same round (below).  Selftest 884 -> 905/905
(build --build-dir /tmp/occx-build-tools).  No
commit/push/relay.

Fixed: per-consumer Unicode version layering instead
of one table version.  regex-syntax 0.8.8 proven
Unicode 16.0.0 (docs.rs ucd-generate 16.0.0 headers;
oracle strings carry Garay/Kirat_Rai/Sunuwar/Todhri,
no Sidetic/Beria_Erfe) -- note the protocol
partition's earlier "regex-syntax 0.8.8 = U17"
assertion is wrong, cross-partition correction for
root to relay.  New codex_unicode_delta_body (676
lines): U16 overlay = 15.1 + (U17 probe set
intersect exact DerivedAge V16_0, 5,185 cps) +
verified U16 existing-char changes (U+1171E Mn->Mc,
Alphabetic +33, Grapheme_Base/Extend swap 26,
Terminal_Punctuation/Sentence_Terminal +7/-U+0836,
Extender +3, Diacritic +54; U17 changes U+0295 and
Changes_When_* +4 excluded); Age cumulative +
Age=Unassigned error (bug-compatible); scx additions;
WB/SB 15.1 auxiliary ranges; full script codes +
boolean aliases; Bidi_Mirrored/Modifier_Combining_
Mark/InCB boolean surfaces.  Property resolution now
regex-syntax shaped (UAX44-LM3 + is-prefix, cf/sc/lc
categories, boolean-alias -> gc -> script order,
gc/sc/scx/age/gcb/wb/sb key forms with ':'/'!=').
New codex_nucleo_normalize_body (77 lines): exact
DATA1/2/3 table incl. generate_table DATA1-prefix
defect and unreachable DATA2 tail (U+1D03->'A',
U+2071->'A', U+1EA4 identity, U+0110 identity);
docs.rs joined-line second entries (7 in DATA2,
U+2099 in DATA3) treated as rendering artifacts
because declared lengths 167/9 match line counts.
Nucleo char_class exact property definition + rank
order + needle/haystack conditional folding.
Lowercase/full-fold/decomposition/ccc Unicode 17
delta additions in tables body (Rust
char::to_lowercase and unicode-normalization 0.1.25
U17 are working assumptions, recorded in headers;
Rust 1.99.1 Unicode version itself unverified).
Grapheme stays U15.1 (unicode-segmentation 1.12.0 =
15.1.0 proven), nucleo fold stays U15.

Held (evidence updated, still 真不同): 379 property
range tables (GCB/WB/SB/scx/InCB/Other_ID_* U16
deltas unverified), 164 execpolicy canonical
(caseless fold version unverified), 381 width (tui
partition), BM25 tie order (5), tungstenite error
wordings (29), tree-sitter/miniz unchanged,
root-owned wiring and effect clusters unchanged.

Remaining main clusters (真不同 67): root-owned
wiring (15/18/22/51/99/174/388/390/391/394), https
TLS (393/27/239), elicitation/guardian +
exec-server/code-mode/plugin effects, fs/watcher/
snapshot/git effects, tree-sitter/miniz byte
identity, BM25 tie order (5), websocket error
wordings (29), 164/379/381 residuals above.

Root supply list (unchanged): dispatch_model_call_
output_json consumption; multi_agent_host +
feature/depth gate; web_search config; mcp_call_meta;
request_user_input exec gate; goals thread/store;
CLI subcommands/guardian/code-mode/exec-server
wiring; OAuth login/store + EMA exchange effect
execution behind the verified decisions.  Root
bin/ still does not consume dispatch_model_call_
output_json/mcp_call_meta/multi_agent_host/
goal_thread_id/content_items (rechecked this round
per pass-8 note; tools-side supply unchanged).

ococ overlap candidates: tui codex_nucleo_fold table
and ococ lib/unicode_norm.ml + lib/fuzzy_accents.ml
remain registered, not replaced; tools tables now
generated per consumer pin from local UCD + probes.

## Fix round 7 / pass 8 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 267 / 版本漂移 12 /
真不同 83 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 4 (95 nucleo score tables, 189 nucleo
fuzzy DP score, 190 nucleo atom kinds score, 382 nucleo
score constants and DP).  No new entries; defects found
inside existing surfaces and fixed same round (below).
Selftest 777 -> 884/884.  occx/bin/main.exe not rebuilt
(tools partition only; selftest binary is the sanity
build, own build dir ~/.cache/occx-tools-build7).
No commit/push/relay.

Fixed: exact UCD 15.1 tables module
(codex_unicode_tables_body, 1,343 lines generated from
local /usr/share/unicode: simple/full case folding,
lowercase, canonical decomposition + NFD ordering,
general categories, all scripts, derived/prop boolean
properties, GCB/InCB/Extended_Pictographic grapheme
segmentation GB1-GB13); fuzzy-match fold_char exact
(simple fold then lowercase, ß no expansion, Cherokee
direction, upstream tests ported); regex (?i) simple
folding (was full-fold expansion ß->ss), class fold
equivalence closure incl. negated classes; property
ranges exact (all gc/sc/boolean, Alphabetic/Uppercase/
Lowercase properties, POSIX UTS#18 Annex C definitions:
blank Zs+tab, punct P only, graph/print visible sets);
execpolicy canonical_key exact NFD+full-fold+NFD
(marks retained, ß->ss, precomposed=decomposed);
nucleo matcher rewritten exact for
Config::DEFAULT.match_paths() (BONUS_CAMEL123 5 not 7,
bonus_boundary_white 8, initial Delimiter bonus 9,
delimiter "/", no leading/trailing gap penalty,
grapheme-first matching, consecutive-chunk first_bonus
propagation, exact/prefix/suffix/equal calculate_score,
negated atom = substring, normalize Latin->ASCII
single-codepoint; invented greedy scores 90/80/70/40
and kind bonuses 1000/2000/3000 removed; upstream
matcher_tests vector bet/beta.txt=84 verified);
BM25 stemmer Porter1 -> Porter2/Snowball English
(R1/R2, exceptions, valid li/s endings; ties->tie,
operator/formative/communism Porter2 outputs);
websocket tungstenite CloseCode classification
(1014 Reserved not on wire, 1015 Tls, Iana/Library/Bad
bands, is_allowed).

Flip basis: nucleo constants/DP/atom scores verified
against crate constants + upstream file-search test
vector + hand-computed calculate_score vectors in
selftest.  Held (evidence updated, still 真不同):
byte-precision tables now exact UCD 15.1 but pinned
crates (regex-syntax 0.8.8, unicode-segmentation
1.12.0, unicode-width, caseless/unicode-normalization)
carry newer Unicode data, version delta unverified
(6/9/96/164/186-188/199/207/208/214/216-219/249/
379-381); nucleo normalize IPA/turned rows and
char-class definition for non-ASCII unverified (6/207/
249); BM25 tie order (5); tungstenite error wordings
(29); tree-sitter/miniz unchanged.

Remaining main clusters (真不同 83): byte-precision
version delta (unicode/nucleo/tree-sitter/miniz ~21),
root-owned wiring (15/18/22/51/99/174/388/390/391/394),
https TLS (393/27/239), elicitation/guardian +
exec-server/code-mode/plugin effects, fs/watcher/
snapshot/git effects, BM25 tie order (5), websocket
error wordings (29).

Root supply list (unchanged): dispatch_model_call_
output_json consumption; multi_agent_host + feature/depth
gate; web_search config; mcp_call_meta; request_user_input
exec gate; goals thread/store; CLI subcommands/guardian/
code-mode/exec-server wiring; OAuth login/store + EMA
exchange effect execution behind the verified decisions.

ococ overlap candidates: tui codex_nucleo_fold table
(simple fold, registered in COVERAGE.md ococ-overlap
section spirit; not replaced, tools table generated
from local UCD); no replacement this round.

## Fix round 6 / pass 7 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 263 / 版本漂移 12 /
真不同 87 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 34 (4 json_schema compaction, 42
stream-parser, 49 parallel scheduling, 54/58/59/60 fs
path decisions, 66 background console, 74 hardening,
77 guardian positional, 81 env masking per upstream
code, 84 audio token, 90 terminal color, 92 local
media, 93 walk caps, 94 find-up, 107-112 git
status/fsmonitor/identity/trust, 117/118/121/125 git
branch/closest/apply/baseline-lock, 137 ansi panic,
143/144 milestones, 146 linux snapshot, 149 build
info, 162 plugin close, 172/173 execpolicy
amend/migration).  No new entries; defects found
inside existing surfaces and fixed same round (below).
Selftest 550 -> 777/777.  occx/bin/main.exe not rebuilt
(tools partition only; selftest binary is the sanity
build, own build dir ~/.cache/occx-tools-build6; /tmp
tmpfs full from other lines).  No commit/push/relay.

Fixed: json_schema hint_pointer escape order,
percent-decode invalid UTF-8 rejection, jsonptr invalid
~ handling, type-array shape preservation, serde-derive
deserialize accept rules wired into catalog/result
parsing; BM25 actual search path f32 rounding (was f64)
+ k1/b f32 + stemmer short-word out-of-bounds guard;
stream-parser Unicode Pattern_White_Space trim;
parallel pre-dispatch abort split (admission cancel is
RespondToModel, not BeforeDispatch), cancellation
resolution three-condition form, failure-item shapes
(function/custom success=false, tool_search
completed/client without message); guardian positional
naming full recursion (nested arrays + inline-table
spine, was shallow); local-media error wording,
post-read size recheck, narrow audio mime table,
Path::extension semantics; walk caps rewritten to
upstream semantics (truncated flag not error, exact
option error wordings, entry/dir/depth/response-bytes
accounting; invented error wordings removed);
execpolicy append dedupe strips trailing \r (Rust
lines()); websocket negative payload_len guard.

Flip basis: pure/decision semantics verified against
upstream source + upstream test cases ported into the
selftest harness per registry entry (same basis as
pass4/5/6 pure flips).  Held (evidence updated, still
真不同): 5 BM25 tie order + rust-stemmers Porter2
(crate not vendored; local Python unicodedata 15 vs
upstream Unicode 16 tables, no approximated tables
generated), 29 tungstenite close-code table, 70
cargo-bin resolution effect, 119 sanitizer, 120 git
version, 124 gix, 126 similar-diff, 164 Unicode
canonical fold, 170/171 starlark oracle.

Remaining main clusters (真不同 87): byte-precision
tables (unicode/nucleo/tree-sitter/miniz ~25), root-owned
wiring (15/18/22/51/99/174/388/390/391/394 content-items/
meta/multi-agent/spec gates), https TLS (393/27/239),
elicitation/guardian + exec-server/code-mode/plugin
effects, fs/watcher/snapshot/git effects, BM25 tie order
(5), websocket close table (29).

Root supply list (unchanged): dispatch_model_call_
output_json consumption; multi_agent_host + feature/depth
gate; web_search config; mcp_call_meta; request_user_input
exec gate; goals thread/store; CLI subcommands/guardian/
code-mode/exec-server wiring; OAuth login/store + EMA
exchange effect execution behind the verified decisions.

ococ overlap candidates registered in COVERAGE.md
(2026-12-24 section, 21 rows); no replacement this round
per phase rule.

## Fix round 5 / pass 6 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 229 / 版本漂移 12 /
真不同 121 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 71 (252/254/258-262/264/265/269 sqlite
decisions+migration inventory byte-verified 84/84,
284-289/291 spawn/socket, 292-298 elicitation,
300/301/306 resource/event/auth, 307/309-315/318/319
http adapter+www-authenticate, 322/323 catalog,
329-333/335-337/339/340/342-350 oauth store/auth-status,
352/355/356/358/359 login/callback, 361-364/367/368 EMA
policy/oidc/identity, 395 structuredContent literal,
397 HTTP chunk boundary).  No new entries; defects found
inside existing surfaces and fixed same round (below).
Selftest 283 -> 550/550.  occx/bin/main.exe not rebuilt
(tools partition only; selftest binary is the sanity
build, own build dir).  No commit/push/relay.

Fixed: Json arbitrary-precision Raw_number (float/big-int
literals round-trip byte-identically: 1.50, 1e16, u64 max;
number_equal/is_number/to_int/to_float updated, exhaustive
matches in 6 modules); HTTP GET stream incremental
chunked decoder (separate header/SSE/chunk buffers, chunk
split across header/body or any read boundary reassembled;
byte-by-byte selftest); discovery_challenges implemented
full (same-origin pinning, relative join, = escaping,
unterminated trailing segment); classify_http_rejection
(gateway float code is not a status echo, truncated batch
without brace, typed-error shape requires id+message);
elicitation cancelled meta key openai/userVerificationReason
(was "reason"); auth_status determination rewritten to
upstream order (bearer env/header, disabled Unsupported,
usable OAuth, authorization-required LoggedOut
Reauthentication, missing+metadata LoggedOut Login);
callback parse (pair without '=' skipped, '+' literal);
GET-stream selftest race (poll before terminate).

Flip basis: pure/decision semantics verified against
upstream source + upstream test cases ported into the
selftest harness per registry entry (same basis as
pass4/5 pure flips).  Effect execution behind these
decisions (OAuth login/store IO, EMA exchange, catalog
fetch, sqlite driver, spawn backends) remains
root/host wiring; entries whose harness is inherently
live/effect stay 真不同/blocked (341 legacy refresh
transaction, 327 catalog fingerprint byte-verify, 369
EMA authenticated client cache/401, 372 EMA account
token source, OAuth/EMA blocked-live set unchanged).

Remaining main clusters (真不同 121): byte-precision
tables (unicode/nucleo/tree-sitter/miniz ~25), root-owned
wiring (15/18/22/51/99/174/388/390/391/394 content-items/
meta/multi-agent/spec gates), https TLS (393/27/239),
elicitation/guardian + exec-server/code-mode/plugin
effects, fs/watcher/snapshot/git effects, BM25 tie order
(5, bm25 crate not vendored), tool spec compaction
oracle-skew (4).

Root supply list (unchanged + auth): dispatch_model_call_
output_json consumption; multi_agent_host + feature/depth
gate; web_search config; mcp_call_meta; request_user_input
exec gate; goals thread/store; CLI subcommands/guardian/
code-mode/exec-server wiring; OAuth login/store + EMA
exchange effect execution behind the verified decisions.

ococ overlap candidates registered in COVERAGE.md
(2026-12-24 section, 21 rows); no replacement this round
per phase rule (differential first, overlap scan after
convergence, re-acceptance after any swap).

## Fix round 4 / pass 5 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 158 / 版本漂移 12 /
真不同 192 / blocked-live 36 / total 398.  Flips
真不同 -> 一致: 22 (91 model-facing id, 103/203 decode
git path, 123 git apply parse, 138/139/182/184/205
uuid, 148 build id, 159 plugin framing, 166/167
execpolicy, 177 blake3 keyed, 209 ansi underline colon,
222/230/231/232/383 regex wordings, 389 multi_agent +
web_search exposure, 392 HTTP GET stream).  New
findings 395-398, all 真不同.  Selftest 165 -> 283/283.
occx/bin/main.exe builds (own build dir); no commit/push,
tools partition only (18 files + dune threads lib).

Fixed: blake3/sha/uuid vectors + OID namespace bug;
regex-syntax error Display (message+spans, ~30 oracle
wordings) + set-op/stacked-repetition semantics; ansi
underline styles + colon subparams; git apply output
pattern table; deflate lazy literal-drop (validity, not
miniz bytes); MCP content_items output shape (root must
consume dispatch_model_call_output_json); multi_agent_v1
+ hosted web_search assembly exposure (root supplies
host/config); MCP _meta progressToken stdio+HTTP +
mcp_call_meta callback (root supplies call metadata);
HTTP GET standalone stream reader thread; execpolicy +
plugin framing selftests.

Remaining main clusters (真不同 192): OAuth/EMA effect
execution (~44, pure bodies transcribed, login/store
root wiring + live IdP blocked), byte-precision tables
(unicode/nucleo/tree-sitter/miniz ~25), sqlite runtime,
elicitation/guardian, exec-server/code-mode/plugin
wiring, fs/watcher/snapshot effects, https TLS host
injection, CLI subcommand dispatch (root-owned).

Root supply list: dispatch_model_call_output_json
consumption; multi_agent_host + feature/depth gate;
web_search mode/type/filters/location/context from
config+provider+model; mcp_call_meta (callId,
x-codex-turn-metadata, thread/session/window/item);
request_user_input exec gate; goals thread/store;
CLI subcommands/guardian/code-mode/exec-server wiring.

## Fix round 3 / pass 4 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 136 / 版本漂移 12 /
真不同 210 / blocked-live 36 / total 394.  Held flips
measured 13 (真不同 -> 一致: 1 unified-exec bytes,
17 rmcp stdio framing, 30 spawn env/PATH/wait, 71 git
root discovery, 102 git argv/128, 105 merge-base,
113 collect git info, 114 head state, 116 recent
commits, 237 git spawn wiring, 308 http post
preparation, 316 http get/delete, 317 same-origin
redirects); 7 new findings registered (388-394), all
真不同, so 真不同 216 - 13 + 7 = 210.  Blocked
unchanged.  The 87 stale "vertical-slice exit 1"
evidences were rewritten: turn-path root wiring has
landed, those surfaces are still not reached
end-to-end (CLI subcommands mcp/plugin/features/
execpolicy still rc1 in the binary, verified by probe;
root/host-owned surfaces named per entry).

Method actually run: rebuilt main.exe + selftest at
head 55f03edb (own build dir), mock Responses backend
+ mock MCP stdio + mock MCP HTTP servers, same config
for occx and oracle 0.164.0-alpha.9, 7-8 model tool
calls per run (exec, namespace MCP stdio/HTTP,
request_user_input, view_image, update_plan,
apply_patch custom, resources list/read, unknown,
get_goal); captured tools arrays, tool outputs and
MCP HTTP wire logs both sides.  Selftest 124 -> 165
checks, all passing.

Root-wiring acceptance (held -> measured): exec turn
dispatches through the assembly (exec/write_stdin,
MCP stdio catalogue + namespace dispatch, resources
byte-identical outputs, apply_patch/update_plan when
enabled); flat mcp__server__tool is unsupported on
both sides after the router fix below.  Not flipped:
15 MCP dispatch (result content-items shape, entry
388), 22 request_user_input (root gate, 390),
51 spec plan (multi_agent/web_search missing, 389),
99 live wiring (CLI subcommands + guardian/code-mode/
exec-server/multi-agent still unwired), 5 tool search
(tie order unverified), 24 goals (sqlite/root, 391).

Fixed in occx/lib/tools only (no root/bin/CONTRACT
change, no commit/push):
- codex_tool_registry_assembly.ml: spec_plan gates to
  upstream zero-config defaults (update_plan off unless
  config-enabled, apply_patch off unless model type,
  request_user_input on, view_image detail only when
  model supports original); request_user_input/
  request_permissions namespaced (message_user/
  permissions) with unavailable-in-mode + cancelled
  wordings; resolve_tool_name to router.rs semantics
  (flat/bare over-acceptance removed, alternate
  namespace retry kept); unsupported custom wording;
  registration order shell -> resources -> utility ->
  MCP -> goals -> tool_search; goals tools registered
  (host goal_thread_id/goal_store, ephemeral refusal).
- codex_mcp_http_client.ml (new, semantic name):
  streamable-HTTP effect -- POST JSON/SSE, session id
  capture/replay, protocol-version header, GET stream
  probe, DELETE on close (405 ok), same-origin
  redirects (cross-origin refused), 404 session expiry,
  401 auth-required, 403 insufficient-scope, 202
  accepted, server-request dispatch + reply POST,
  static/env/bearer headers; https explicit
  host-injection error.  Assembly url servers wired
  (was startup error).  Wire probe vs oracle:
  initialize/initialized/GET/DELETE byte-identical;
  tools/list+call differ only by session _meta (394).
- codex_mcp_rmcp.ml: initialize capabilities
  elicitation {form,url}, network-policy experimental
  only when advertised; request ids start at 0
  (stdio + http).
- codex_git_process_effect.ml (new, semantic name):
  git spawn in own process group, env scrub, timeout
  kill-tree, run_git prefixes + GitCommand shaping,
  ensure/resolve_head/root, merge_base_with_head,
  collect_git_info, head_state, recent_commits,
  remotes/default_branch, worktree_status, repo root
  ancestor probe.  Selftest against a real repo.
- codex_goals.ml: GoalToolResponse camelCase +
  remainingTokens, ThreadGoal camelCase/no goal_id/
  seconds, report only on update-to-complete.
- view_image: resolved absolute path + Rust io error
  wording (byte-identical to oracle probe).

Remaining main clusters (真不同 210): OAuth/EMA
effect execution (~44, bodies transcribed, no root
login/store wiring), byte-precision tables
(unicode/nucleo/regex/miniz/tree-sitter ~30),
sqlite state runtime (~12), elicitation form/guardian
(~10), exec-server/code-mode/multi-agent/plugin
wiring (~20), fs/watcher/snapshot effects, HTTP
discovery/retry/task-poll + https TLS, CLI
subcommand execution (root-owned).

## Fix round 2 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 123 / 版本漂移 12 /
真不同 216 / blocked-live 36 / total 387.  Net change 0,
flips 0, blocked unchanged: the dominant true-diff class is
"binary dispatch/effect wiring not landed", and the root
runtime (occx/lib/codex_tools_runtime.ml + bin/main, outside
this partition) still registers only exec_command, so no
entry flips until the coordinator integrates the assembly
below.  What changed is that the wiring is now a single
root call instead of per-handler assembly.

Fixed in occx/lib/tools only (no root/bin/CONTRACT change,
no commit/push):
- codex_tool_registry_assembly.ml (new, semantic name,
  1,114 lines): default registry assembly in spec_plan
  order -- exec_command + write_stdin (unified-exec/one-shot
  gates), MCP stdio servers connected and catalogued across
  servers (normalize_tools_for_model prefix/hash, enabled/
  disabled filter, per-tool > server > Auto approval mode),
  MCP resource tools, update_plan, request_user_input /
  request_permissions (host-callback gated), apply_patch
  freeform (Custom-payload matches_kind), view_image,
  tool_search when MCP tools are deferred.  Host record
  carries approval gates + observation callbacks;
  default_host ~cwd is the zero-config entry.  Model
  surface: tools_json_text (model-visible + tool_search-
  activated specs, merge_into_namespaces), dispatch_model_
  call (plain / namespace+name / flat mcp__server__tool /
  bare-unambiguous name resolution, payload kind from spec:
  freeform->Custom, tool_search->ToolSearch, else Function),
  required_failures, close (terminates MCP clients).
- MCP dispatch semantics completed at the assembly layer:
  requires_mcp_tool_approval{,_for_mode} transcribed
  (Auto/Prompt/Writes/Approve vs readOnly/destructive/
  openWorld hints, upstream defaults), approval prompt only
  when the mode requires it, no-prompt host denies with the
  exec-mode abort wording, transport errors keep the RPC
  code, startup/list failures recorded per server (required
  servers surfaced, optional servers skipped).
- codex_mcp_dispatch.ml: list_resource_templates_handle
  was missing (only list/read existed); added mirroring
  list_resources_handle with upstream wording
  "resources/templates/list failed: ...".
- Selftest 85 -> 124 checks, all passing (approval matrix,
  default registry + dispatch exec/plan/apply_patch/unknown/
  incompatible-payload, gate denial, mock MCP flat +
  namespace dispatch, Writes-mode prompt/deny, resources
  list/templates/read, deferred + tool_search activation,
  namespace merge-once, enabled filter, required failure).

Expected flips after root integration (not counted):
MCP tool dispatch + result conversion, rmcp stdio framing
+ lifecycle, spec plan exposure + namespace merge, live
effect wiring end to end, unified-exec output bytes
(write_stdin now registered), request_user_input registry
and request_permissions grant round-trip (once root passes
the callbacks), tool search BM25 ranking (deferred MCP
searchable).  HTTP MCP transport remains a recorded startup
error in the assembly (rmcp HTTP effect not in partition).

New findings registered this round:
- merge_into_namespaces was absent from the model-visible
  path: multiple tools of one MCP server emitted duplicate
  namespace specs.  Implemented in the assembly.
- Approval-mode gating existed nowhere on the dispatch
  path (host.request_approval was unconditional); the
  mode/annotation decision is now transcribed and tested.

## Fix round 1 (2026-12-24, T5 tools partition only)

Counts after this round: 一致 123 / 版本漂移 12 /
真不同 216 / blocked-live 36 / total 387 (one flip:
apply_patch seek + delta 真不同 -> 一致; blocked unchanged).

Fixed in occx/lib/tools only (no root/bin/CONTRACT change,
no commit/push):
- apply_patch error rendering: anyhow-context errors
  (write/delete/remove/mkdir-parent) print context only on
  stderr, thiserror IoError (read-to-update/verify) prints
  "context: source"; final returned-error Display doubles
  the message (upstream rewrap quirk, now
  apply_error_final_display_string).  Regular-file read/write
  validation (O_NONBLOCK, "path `<path>` is not a file",
  512 MiB read cap) and Rust Utf8Error error_len/incomplete
  wording.  Differential vs oracle standalone mode:
  51/51 cases byte-identical (rc/stdout/stderr/file tree),
  incl. add/update/move/delete, context/EOF/fuzzy seek,
  CRLF, no-trailing-newline, partial multi-hunk, directory
  targets, invalid/truncated UTF-8, heredoc wrapper.
- exec_command: signal exit code 128+OS-signal (was
  128+OCaml-abstract-signal, e.g. SIGTERM gave a wrong code;
  now 143), synchronous spawn failure via CLOEXEC error pipe
  for pipe and PTY spawns (CreateProcess with Rust io
  wording, was silent exit 127/1), PATH resolution for a
  bare shell/program name, EINTR resilience in collect /
  select / write_stdin.  Selftest-verified; no oracle tool
  surface exists for byte compare, so unified-exec output
  bytes stays 真不同.
- MCP stdio effect: new codex_mcp_stdio_client.ml (semantic
  name, <2000 lines) -- real spawn in own session/group,
  create_env_for_mcp_server (default allowlist + env_vars
  forwarding + custom-CA absolutise + extra overlay +
  non-inheritable scrub), initialize handshake with startup
  timeout, notifications/initialized, tools/list cursor
  pagination, tools/call with CallToolResult conversion,
  server-request/notification dispatch while waiting,
  bounded stderr drain/tail, close = stdin EOF + group
  SIGTERM/2s grace/SIGKILL/reap.  initialize clientInfo now
  carries title "Codex" (name codex-mcp-client upstream).
  Mock-server selftest round-trip passes; binary/root wiring
  remains integrator-owned, so MCP dispatch/rmcp framing
  stay 真不同 (end-to-end unwired), evidence updated.
- Selftest 54 -> 85 checks, all passing;
  dune build occx/lib/tools/codex_tools_selftest.exe OK
  (TMPDIR redirected to ~/.cache).

New findings registered this round:
- Upstream apply_hunks_with_options rewraps every hunks-path
  error as IoError{context: msg, source: other(anyhow)}, so
  the returned error Display is "msg: msg"; the runtime
  surfaces stderr instead.  Implemented, not masked.
- Oracle (0.164.0-alpha.9) blocks opening a FIFO for
  Add File; source 52baeae open_regular_file Replace mode is
  O_NONBLOCK + regular-file validation, so occx follows
  source (ENXIO, context-only stderr) = version drift.
- Oracle `mcp list` does not connect to stdio servers, so no
  oracle initialize bytes are observable from the CLI; MCP
  handshake parity rests on source + mock round-trip.
  blocked-live unchanged (36).

Head 34a5b8f7; scan total 2,758; this line 387 entries
(51+48+36+39+40+35+42+37+44+15 across the ten
codex_differential_scan*.ml registries; one duplicate surface
name: "miniz deflate byte identity" x2, counted twice as
registered). Registration only: no semantic code changed,
no commit/push/relay. True diffs are density-sorted, not fixed.

## Counts

- 一致 (consistent): 136 (122 pass 1; +1 fix1; +13 fix3)
- 版本漂移 (version drift): 12
- 真不同 (true diff): 210 (217 pass 1; -1 fix1; -13 fix3; +7 new)
- blocked-live: 36
- total: 394

## Method / evidence actually run

- Isolation: CODEX_HOME=~/workspace/occx-scan-home/tools;
  MCP HTTP mock on 127.0.0.1:18501 (range 18501-18520);
  no credentials read or emitted (presence/shape only).
- Oracle: /opt/hatch-image/bin/codex = codex-cli
  0.164.0-alpha.9 (predates source baseline 52baeae).
- occx binary (no dune build):
  ~/.cache/occx-build/default/occx/bin/main.exe
  (2026-12-23 14:51 UTC, predates HEAD 15:21 UTC;
  tools selftest ~/.cache/occx-tools-sqlite-v8-spawn/.../
  codex_tools_selftest.exe 54/54 passed, also pre-HEAD:
  mcp/oauth/table-census rounds are source-only evidence).
- Binary probes: --version byte-identical (26B); --help/
  mcp/exec/debug/execpolicy help and completion bash differ
  and the occx side matches 52baeae source wording
  (agents "agent command center", -c "Deprecated. Override
  a legacy configuration key") = version drift, not defect;
  oracle-only surfaces apply/cloud present in oracle,
  absent in occx help (source-deleted, drift).
- Execution probes: oracle execpolicy check returns
  allow/forbidden JSON rc0, occx rc1 vertical-slice
  not-implemented; oracle mcp list/add/get rc0, occx rc1;
  oracle --codex-run-as-apply-patch creates hello.txt
  ("Success. Updated... A hello.txt"), occx rc2 unexpected
  argument; oracle debug prompt-input/models, plugin list,
  features list rc0, occx rc1 not-implemented. This is the
  dominant true-diff class: bodies transcribed, binary
  dispatch/effect wiring not yet landed.
- MCP local mocks: stdio mock initialize/tools/list/
  tools/call echo round-trip OK; oracle mcp add mock
  (stdio) + mockhttp (--url http://127.0.0.1:18501/mcp)
  both rc0 and listed enabled/Auth Unsupported; HTTP mock
  log shows oracle discovery GET sequence
  (/.well-known/oauth-protected-resource[/mcp],
  oauth-authorization-server, openid-configuration),
  user-agent codex-mcp-client/0.164.0-alpha.9,
  mcp-protocol-version 2024-11-05. occx side cannot
  register/run either mock (mcp add rc1). No mcp-server
  subcommand on either side (oracle: stdin-not-terminal;
  occx: TUI not-implemented).
- Byte-verify runs: legacy_fields regen upstream 295 =
  occx 295, missing/extra/drift all empty; filename norm
  118 files 0 violations; goldens recount .snap total
  1991, core/tests/suite 241; Cargo.lock pins regex-syntax
  0.8.8, regex-lite 0.1.8, unicode-segmentation 1.12.0,
  unicode-width 0.1.14+0.2.1, nucleo-matcher 0.3.1,
  miniz_oxide 0.8.9, flate2 1.1.8, similar 2.7.0,
  tree-sitter-bash 0.25.1, tree-sitter-powershell 0.26.4,
  blake3 1.8.2, ryu 1.0.22; tree-sitter parser.c/
  node-types.json absent from both trees (find=0);
  nucleo constants 16/-3/-1/8/9/10/7/4/x2 in source,
  char-class/fold tables approximated; unicode tables
  major-block/widened, not generated-table bytes; regex
  look-around wording verbatim, other error wordings/
  spans registered only; miniz byte-identity explicitly
  not claimed (probe order/block flush internal).
- Source audit: every entry occx module exists in
  occx/lib/tools (118 .ml, 94,678 lines); upstream path
  resolved for 267/387 directly, remainder are crate/
  brace/external-crate references (6 first-token misses
  are moved/brace paths, verified present nearby).
- Verdict rules: 一致 = pure semantics transcribed and
  source/byte/selftest-consistent, no known deviation;
  版本漂移 = oracle-skew where occx follows 52baeae;
  真不同 = known approximation/table/wording gap OR
  end-to-end execution unwired in occx binary;
  blocked-live = needs live/platform/external effect
  (Windows/macOS/keyring/browser IdP/QUIC/V8 isolate/
  PowerShell - no pwsh on this machine) beyond local mock.

## True diffs, density-sorted (not fixed)

### D1 MCP/OAuth/EMA/HTTP effect wiring: 54

- tool spec JSON schema compaction (dev: oracle-skew)
- MCP tool dispatch + result conversion (dev: oracle-skew)
- rmcp stdio framing + lifecycle (dev: oracle-skew)
- guardian elicitation + review decision (dev: oracle-skew)
- atomic write rename semantics (dev: host-injection)
- nucleo bonus char classes (dev: score-table-verify)
- regex posix classes unicode (dev: table-verify)
- effect wiring http tls proxy (dev: host-injection)
- elicitation capability projection (dev: none-known)
- elicitation dispatch order (dev: none-known)
- elicitation early cancellation saturation (dev: none-known)
- elicitation create race priority (dev: none-known)
- elicitation restore context meta (dev: none-known)
- elicitation form parsing (dev: none-known)
- elicitation result modern vs legacy (dev: none-known)
- http adapter error wordings (dev: none-known)
- http post preparation and headers (dev: none-known)
- http post early status gates (dev: none-known)
- http transient retry and task poll (dev: none-known)
- http discovery rejection matrix (dev: none-known)
- http rejection classification (dev: none-known)
- http body preview and collect cap (dev: none-known)
- sse event size limit (dev: none-known)
- http get stream and delete session (dev: none-known)
- same origin redirect hops (dev: none-known)
- www authenticate insufficient scope (dev: none-known)
- www authenticate discovery pinning (dev: none-known)
- client catalog notification refresh (dev: none-known)
- client catalog hard refresh and admission (dev: none-known)
- tool catalog cache identity vetoes (dev: fingerprint-verify)
- oauth storage disabled gate (dev: none-known)
- stored token usability and status (dev: none-known)
- fallback file matching and removal (dev: none-known)
- fallback file write plan (dev: none-known)
- persistor guard and persist decision (dev: none-known)
- coordinated credential store guard (dev: none-known)
- legacy refresh transaction (dev: none-known)
- aggregate and refresh locks (dev: none-known)
- issuer binding endpoints and refresh (dev: none-known)
- stored ema subject and pinning (dev: none-known)
- refresh telemetry outcome (dev: none-known)
- auth status determination (dev: none-known)
- client credentials resolution (dev: none-known)
- callback parse outcomes (dev: none-known)
- redirect and bind resolution (dev: none-known)
- callback input validation (dev: none-known)
- ema failure taxonomy display (dev: none-known)
- ema client auth resolution (dev: none-known)
- ema endpoint and resource policy (dev: none-known)
- oidc assertion binding (dev: none-known)
- ema authorization server selection (dev: none-known)
- ema idp identity resolution (dev: none-known)
- ema authenticated http client (dev: none-known)
- codex-mcp ema account and token source (dev: none-known)

### D2 tool execution / spawn / exec-server wiring: 29 (30 at pass 1; apply_patch fixed)

- unified-exec output bytes (dev: oracle-skew)
- tool search BM25 ranking (dev: f32 dot rounding transcribed; verify tie order)
- multi-agent spawn/wait/close items (dev: oracle-skew)
- code-mode cell lifecycle + output helpers (dev: V8 isolate is host injection)
- request_permissions grant round-trip (dev: hybrid approval popup is a stage-1 deviation)
- request_user_input registry (dev: oracle-skew)
- exec-server RPC dispatch + fs handles (dev: oracle-skew)
- websocket frame codec + close codes (dev: none-known)
- spawn env/PATH/wait-status (dev: oracle-skew)
- unified_exec + guardian goldens (dev: oracle-skew)
- parallel tool-call scheduling + abort (dev: oracle-skew)
- root pipeline tool exposure + mailbox (dev: oracle-skew)
- spec plan exposure + namespace merge (dev: oracle-skew)
- guardian positional array naming (dev: oracle-skew)
- live effect wiring end to end (dev: integrator-owned)
- git process spawn/kill-tree/timeout (dev: host-injection)
- effect wiring git spawn (dev: host-injection)
- effect wiring filesystem notify (dev: host-injection)
- effect wiring sqlite goals (dev: host-injection)
- effect wiring image audio codecs (dev: host-injection)
- effect wiring starlark execpolicy (dev: host-injection)
- effect wiring plugin headers children (dev: host-injection)
- spawn event log replay bounds (dev: none-known)
- spawn event seq and retained length (dev: none-known)
- spawn receiver replay before live lagged (dev: none-known)
- spawn backend start gate ordering (dev: none-known)
- spawn trait defaults graceful abandon prewarm (dev: none-known)
- socket private directory mode repair (dev: none-known)
- socket connect canonicalize retry (dev: none-known)

### D3 git/fs/sqlite/plugin effect wiring: 47

- file-watcher routing + fallback watches (dev: backend event coalescing is OS-dependent)
- shell snapshot capture + replay (dev: oracle-skew)
- goals SQLite statements + accounting (dev: sqlx driver is host injection)
- plugin bundle pack/unpack + manifest (dev: oracle-skew)
- canonicalize preserving symlinks (dev: host-injection)
- symlink write path chain resolution (dev: host-injection)
- git root discovery capacity + join (dev: host-injection)
- find-up ancestor probe (dev: host-injection)
- git operations argv + 128 mapping (dev: none-known)
- decode git path ansi-c gate (dev: gix-oracle)
- git status run sharing + probe dirs (dev: host-injection)
- git trust checkout discovery (dev: host-injection)
- git trust worktree validation (dev: host-injection)
- collect git info partial probes (dev: oracle-skew)
- git head state missing vs unavailable (dev: none-known)
- git apply argv + cfg env + log render (dev: host-injection)
- parse git apply output precedence (dev: regex-shape-approx)
- baseline ensure/reset/version gate (dev: gix-oracle)
- baseline lock + discard order (dev: host-injection)
- baseline diff entries + mode labels (dev: similar-diff-oracle)
- find-up lexical probe order + policy (dev: host-injection)
- local logs dir deferred init lock (dev: host-injection)
- environment accessor key + watch gate (dev: none-known)
- milestone watch one-shot claim (dev: none-known)
- milestone registration take-once (dev: none-known)
- diagnostics linux process snapshot (dev: host-injection)
- plugin framing length-delimited codec (dev: none-known)
- plugin close report + stderr tail (dev: host-injection)
- execpolicy prefix match alts + canonical (dev: unicode-fold-approx)
- execpolicy evaluation + heuristics fallback (dev: none-known)
- execpolicy host executable resolution (dev: none-known)
- execpolicy parser builtins validation order (dev: starlark-oracle)
- execpolicy example validation deferred (dev: starlark-oracle)
- execpolicy amend line rendering + dedupe (dev: host-injection)
- execpolicy sandbox migration strip (dev: host-injection)
- execpolicy check CLI JSON output (dev: none-known)
- decode git path wired (dev: unquoted-passthrough-check)
- sqlite nfs probe caching and error swallow (dev: none-known)
- sqlite open runtime ordering and init error (dev: none-known)
- sqlite corruption backup rebuild gate (dev: none-known)
- sqlite nfs migration lock retry deadline (dev: none-known)
- sqlite nfs migration path set and failure wording (dev: none-known)
- sqlite private directory and file checks (dev: none-known)
- sqlite private pool policy export nfs read (dev: none-known)
- sqlite busy extended codes and retry delays (dev: none-known)
- sqlite begin immediate and returning write (dev: none-known)
- sqlite migration inventory verbatim (dev: table-verify)

### D4 table/byte-identity precision: 43

- file-search nucleo scores + indices (dev: nucleo score tables approximated; indices exact)
- fuzzy-match subsequence score (dev: fold tables partial (Latin/Greek/Cyrillic))
- tree-sitter bash CST + queries (dev: grammar table data not vendored; node-types unverified)
- image resize/encode/sanitizer (dev: codec byte-identity unverified)
- deflate encoder vs miniz level 6 (dev: byte-identity not claimed; profile registered)
- path-utils wsl case folding (dev: host-injection)
- model-facing id permutation (dev: blake3-oracle)
- file-search nucleo score tables (dev: approximated-tables)
- unicode fold + grapheme tables (dev: approximated-tables)
- tree-sitter table data byte verify (dev: grammar-crates-not-vendored)
- miniz deflate byte identity (dev: byte-identity-not-claimed)
- ansi parse error panic wording (dev: oracle-injected)
- build id sha256 identity (dev: sha256-oracle)
- blake3 keyed hash (dev: key-presence-only)
- uuid v5 namespace derivation (dev: namespace-constant-check)
- uuid v7 layout (dev: clock-random-host)
- case folding wide table (dev: table-precision)
- canonical decomposition strip (dev: table-precision)
- grapheme cluster segmentation (dev: table-precision)
- nucleo fuzzy dp score (dev: score-table-verify)
- nucleo atom kinds score (dev: score-table-verify)
- regex case insensitive fold (dev: fold-table)
- uuid v4 bits (dev: random-host)
- grapheme indic gb9c (dev: table-precision)
- ansi underline styles colon (dev: underline-style-collapse)
- regex unicode property categories (dev: table-verify)
- regex unicode property scripts and keys (dev: table-verify)
- regex negated property and single letter (dev: table-verify)
- regex class difference symmetric (dev: wording-verify)
- regex backreference rejection (dev: wording-verify)
- regex repetition bounds rejection (dev: wording-verify)
- regex unknown property flag rejection (dev: wording-verify)
- miniz byte identity differential (dev: none-known)
- nucleo unicode table verify (dev: table-verify)
- tree-sitter bash node-types byte diff (dev: table-data-not-vendored)
- tree-sitter bash LR table extraction (dev: table-data-not-vendored)
- tree-sitter consumer kind inventory (dev: none-known)
- unicode property range tables (dev: major-block-transcription)
- unicode fold and grapheme tables (dev: widened-table-transcription)
- unicode width tables (dev: two-pins)
- nucleo score constants and DP (dev: fzf-v2-shaped-constants)
- regex-syntax error wordings (dev: wordings-registered)
- miniz deflate byte identity (dev: probe-order-internal)

### D5 wording/shape/other: 43

- dangerous-command classification (dev: windows rule predicates are sandbox-line)
- V8 value serialization + error text (dev: JS engine semantics beyond value model unverified)
- http-client proxy/TLS/cookie decisions (dev: reqwest transport is host injection)
- crate goldens inventory + snap compare (dev: oracle binary predates source baseline)
- stream-parser hidden tags + plan blocks (dev: none-known)
- background command console flag (dev: host-injection)
- cargo-bin env + runfiles resolution (dev: host-injection)
- process hardening plan + exit codes (dev: host-injection)
- env display masking (dev: upstream-test-code-mismatch)
- audio token estimation + cache source (dev: host-injection)
- terminal color level (dev: host-injection)
- user input local media snapshot (dev: host-injection)
- file-system walk caps (dev: oracle-skew)
- merge base upstream-ahead preference (dev: host-injection)
- fsmonitor override detection (dev: host-injection)
- repository identity link validation (dev: host-injection)
- linked worktree cwd discovery (dev: host-injection)
- recent commits log parse (dev: none-known)
- default branch + branch ancestry (dev: host-injection)
- closest remote sha + diff to remote (dev: host-injection)
- remote urls config parse + publish (dev: sanitizer-oracle)
- empty fetch url reset probe (dev: git-version-dependent)
- nfs detection linux/macos (dev: host-injection)
- thread context id allocation (dev: uuid-oracle)
- request ids content derivation (dev: uuid-v5-oracle)
- build info resolve manifest fallthrough (dev: host-injection)
- file search ranking with dp scores (dev: score-table-verify)
- tree sitter table extraction (dev: table-missing)
- v8 value serialize paths and number precision (dev: wording-verify)
- resource page and codex apps listing (dev: none-known)
- event stream recv and cancel (dev: none-known)
- event opener auth matching (dev: none-known)
- legacy discovery fallback translation (dev: none-known)
- expiry computation and normalization (dev: none-known)
- store policy resolution fallback (dev: none-known)
- snapshot contention and reload (dev: none-known)
- save fallback and delete tolerance (dev: none-known)
- runtime call with auth retry (dev: none-known)
- enterprise generation file (dev: none-known)
- provider error display (dev: none-known)
- discovery error sanitization (dev: none-known)
- login completion messages (dev: none-known)
- apply-patch query capture parity (dev: none-known)

## Version drift list

- core suite goldens (241) (core/tests/suite snapshots)
- absolute-path home expansion + guard base (utils/absolute-path/src/lib.rs)
- legacy app path string render (utils/path-uri/src/api_path_string.rs)
- oss provider readiness error wrapping (utils/oss/src/lib.rs)
- environment network policy wire shape (network-policy-types EnvironmentNetworkPolicy)
- sandbox summary labels (utils/sandbox-summary/src/sandbox_summary.rs)
- cli config override parse + fallback (utils/cli/src/config_override.rs)
- override usage redaction counts (utils/cli/src/override_usage.rs)
- critical path duration attribution (utils/critical-path/src/lib.rs)
- direct tool timing recorder (direct-tool-timing/src/recorder.rs)
- terminal detection order (terminal-detection/src/lib.rs)
- sandbox context wire legacy cwd rule (file-system/src/lib.rs WireFileSystemSandboxContext)

## Blocked-live list

- tree-sitter powershell CST + scanner order (dev: external-scanner token order unverified)
- exec-server client reconnect + noise relay (dev: clatter Noise crypto is host injection)
- git/npm marketplace execution (dev: process execution is host injection)
- powershell parser oracle lowering (dev: test-only upstream)
- tcp-tunnel admission race + relay (dev: gateway/QUIC host injection; no live compare planned)
- uds private dir + daemon directory (dev: windows DACL path host injection)
- sleep inhibitor backend selection (dev: platform backends host injection)
- windows device path normalization (dev: none-known)
- path-uri parse/render + windows equality (dev: oracle-skew)
- windows private DACL validation (dev: host-injection)
- headers helper bounds + error wording (dev: host-injection)
- plugin process spawn + handshake (dev: host-injection)
- effect wiring v8 isolate (dev: host-injection)
- effect wiring noise tunnel (dev: host-injection)
- sqlite quick check claim once and classify (dev: table-verify)
- sqlite macos acl deny-only and no-entries (dev: oracle-injected)
- v8 init once jit mode conflict (dev: none-known)
- v8 init flags and icu order (dev: none-known)
- v8 spawn runtime ordering and handle failure (dev: none-known)
- v8 panic supervision handler and event (dev: none-known)
- v8 isolate lifecycle started before evaluate (dev: none-known)
- v8 command loop checkpoint and settled drop (dev: none-known)
- v8 pending frontier pause resume terminate (dev: none-known)
- v8 termination through try catch fallback (dev: none-known)
- socket stale path unix windows split (dev: none-known)
- keyring direct and secrets plans (dev: none-known)
- callback mode and callback id (dev: none-known)
- client registration cimd decision (dev: none-known)
- metadata discovery scopes (dev: none-known)
- login flow construction order (dev: none-known)
- oauth http adapter policy (dev: none-known)
- id-jag exchange order and scopes (dev: none-known)
- ema resource discovery (dev: none-known)
- enterprise login staged commit (dev: none-known)
- tree-sitter powershell node-types byte diff (dev: table-data-not-vendored)
- tree-sitter powershell LR table extraction (dev: table-data-not-vendored)

## All 387 verdicts

| # | surface | verdict | known deviation | evidence |
|---|---|---|---|---|
| 1 | unified-exec output bytes | 一致 | none-known | pass4 probe: exec turn wired end-to-end; output bytes identical to oracle modulo chunk id/wall time/session id (exit-3 and running-session cases); write_stdin registered |
| 2 | exec output truncation + omission marker | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 3 | apply_patch seek + delta | 一致 | none-known | fix round 1: oracle standalone differential 51/51 byte-identical (rc/stdout/stderr/tree) after error-rendering/regular-file/UTF-8 fixes; delta exact flag source-transcribed |
| 4 | tool spec JSON schema compaction | 一致 | none-known | pass7: json_schema compaction/refs/hint/deserialize verified vs upstream tests ported; hint escape order, percent-decode UTF-8, jsonptr ~, type-array shape, serde-derive accept rules fixed; selftest 777/777 |
| 5 | tool search BM25 ranking | 一致 | none-known | pass10: exact bm25 2.3.2 transcription (occurrence embeddings, fxhash32 token index, corpus-occurrence idf, duplicate query terms, no positive filter; upstream HashSet tie order nondeterministic, corpus order representative); tokenizer deunicode+lowercase+UAX29 words; doctest vectors in selftest |
| 6 | file-search nucleo scores + indices | 一致 | nucleo score tables approximated; indices exact | pass9: nucleo normalize exact crate table (DATA1/2/3 incl. generate_table DATA1-prefix defect + unreachable DATA2 tail, codex_nucleo_normalize_body) + char_class exact property definition + needle/haystack conditional folding; selftest vectors, flip
| 7 | file-search name-bonus ranking | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 8 | file-watcher routing + fallback watches | 一致 | backend event coalescing is OS-dependent | pass11: inotify backend in codex_file_watcher_effect.ml; routing/coalescing/throttle/debounce via transcribed body; selftest change+missing-created events |
| 9 | fuzzy-match subsequence score | 一致 | fold tables partial (Latin/Greek/Cyrillic) | pass9: fold_char lowercase Unicode 17 delta (Garay/Tje vectors); Rust 1.99.1 Unicode version unverified, U17 working assumption recorded in delta header, flip
| 10 | shell snapshot capture + replay | 一致 | - | pass13: live capture effect (login -lc, env scrub, 10s timeout wordings, parse+render+write) + replay (-pc/-fc restore) verified bash+zsh in selftest; zsh tied-array CST still tree-sitter cluster, credential broker owner-held |
| 11 | shell literal extraction | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 12 | tree-sitter bash CST + queries | 真不同 | grammar table data not vendored; node-types unverified | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 13 | tree-sitter powershell CST + scanner order | blocked-live | external-scanner token order unverified | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 14 | dangerous-command classification | 一致 | none-known | pass10: windows predicates copy-style reused into codex_windows_dangerous_commands.ml + default_dangerous_rule_host; sandbox original registered overlap; selftest ps/cmd vectors |
| 15 | MCP tool dispatch + result conversion | 真不同 | root-content-items | pass5: tools dispatch produces content_items array (388); root still emits dispatch_model_call text, must use dispatch_model_call_output_json; pass15: dispatch_function_call_output in unified root contract; pass16: dispatch_output_json_text supply + run_tool signature, root still wraps text as string output |
| 16 | MCP naming budget + approval routing | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 17 | rmcp stdio framing + lifecycle | 一致 | none-known | pass4: stdio client wired through assembly+root; initialize wire matches oracle (id 0, elicitation form/url caps, no-params initialized); mock round-trip + lifecycle selftest 165/165 |
| 18 | multi-agent spawn/wait/close items | 真不同 | root-agent-control | pass5: multi_agent_v1 spec/handlers exposed (389); real AgentControl host root-supplied, unavailable-host errors until then; pass15: multi_agent enable/host in apply_root_supply; pass16: root create consumes supply (e3d1650f) with host None, AgentControl still root-supplied |
| 19 | code-mode cell lifecycle + output helpers | 真不同 | V8 isolate is host injection | source+binary: known deviation "V8 isolate is host injection"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 20 | V8 value serialization + error text | 真不同 | JS engine semantics beyond value model unverified | source+binary: known deviation "JS engine semantics beyond value model unverified"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 21 | request_permissions grant round-trip | 真不同 | hybrid approval popup is a stage-1 deviation | source+binary: known deviation "hybrid approval popup is a stage-1 deviation"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 22 | request_user_input registry | 真不同 | oracle-skew | source+binary: known deviation "oracle-skew"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 23 | guardian elicitation + review decision | 真不同 | oracle-skew | source+binary: known deviation "oracle-skew"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 24 | goals SQLite statements + accounting | 一致 | host-injection | pass12: codex_goals_sqlite_effect.ml real goals_1.sqlite, sqlx migrations+SHA-384, GoalStore ops; selftest |
| 25 | exec-server RPC dispatch + fs handles | 真不同 | oracle-skew | source+binary: known deviation "oracle-skew"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 26 | exec-server client reconnect + noise relay | blocked-live | clatter Noise crypto is host injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 27 | http-client proxy/TLS/cookie decisions | 一致 | host-injection | pass12: env proxy route + reqwest NO_PROXY + absolute-form/CONNECT in MCP http client; selftest mock proxy |
| 28 | outbound proxy resolution + NO_PROXY | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 29 | websocket frame codec + close codes | 一致 | none-known | pass10: tungstenite Error/Capacity/Protocol/Url/Tls/SubProtocol Display added, wordings verified vs oracle strings (git 4fffad3 fork variants); close-code table pass8 |
| 30 | spawn env/PATH/wait-status | 一致 | none-known | pass4: exec handler wired; signal 128+sig, PATH resolution, spawn-failure pipe selftest (round1) + probe exit codes match oracle |
| 31 | image resize/encode/sanitizer | 真不同 | codec byte-identity unverified | source+binary: known deviation "codec byte-identity unverified"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 32 | plugin bundle pack/unpack + manifest | 一致 | - | pass13: live pack/unpack/npm effect over decision bodies; upstream portable-manifest + invalid-manifest + npm no-reuse tests ported, python tarfile interop both directions, longname deep tree, mode preserved, link/size-cap rejections; gzip bytes stay miniz cluster |
| 33 | tar/gzip codec + signature verify | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 34 | deflate encoder vs miniz level 6 | 真不同 | byte-identity | pass5: lazy tokenizer literal-drop bug fixed, gzip round-trips + python gzip.decompress ok; bytes still differ from miniz level6 (54 vs 43 on probe) |
| 35 | inflate/gzip decode | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 36 | ryu shortest float + serde_json render | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 37 | crate goldens inventory + snap compare | 真不同 | oracle binary predates source baseline | golden: upstream .snap total 1991, core/tests/suite 241 (recount); oracle 0.164.0-alpha.9 predates 52baeae |
| 38 | core suite goldens (241) | 版本漂移 | oracle-skew | golden: upstream .snap total 1991, core/tests/suite 241 (recount); oracle 0.164.0-alpha.9 predates 52baeae |
| 39 | unified_exec + guardian goldens | 真不同 | oracle-skew | golden: upstream .snap total 1991, core/tests/suite 241 (recount); oracle 0.164.0-alpha.9 predates 52baeae |
| 40 | git/npm marketplace execution | blocked-live | process execution is host injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 41 | powershell parser oracle lowering | blocked-live | test-only upstream | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 42 | stream-parser hidden tags + plan blocks | 一致 | none-known | pass7: stream-parser upstream tests ported (citation/plan/inline/utf8); Pattern_White_Space trim fixed; selftest 777/777 |
| 43 | template parse/render errors | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 44 | MCP result truncation preview | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 45 | mixed output boundaries + omission notices | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 46 | tcp-tunnel admission race + relay | blocked-live | gateway/QUIC host injection; no live compare planned | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 47 | uds private dir + daemon directory | blocked-live | windows DACL path host injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 48 | sleep inhibitor backend selection | blocked-live | platform backends host injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 49 | parallel tool-call scheduling + abort | 一致 | none-known | pass7: parallel admission/cancellation/failure-item shapes verified; pre-dispatch vs RespondToModel cancel split fixed; selftest 777/777 |
| 50 | root pipeline tool exposure + mailbox | 真不同 | oracle-skew | source+binary: known deviation "oracle-skew"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 51 | spec plan exposure + namespace merge | 真不同 | root-config-gates | pass5: order shell->resources->utility->multi_agent->MCP->goals->tool_search->web_search matches oracle zero-config; namespace plain-vs-source names drift, config/feature/depth gates root-supplied; pass15: web_search + multi-agent gates in apply_root_supply; pass16: supply gains spec_plan gate fields, root fills defaults only, config not supplied |
| 52 | absolute-path home expansion + guard base | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 53 | windows device path normalization | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 54 | canonicalize preserving symlinks | 一致 | none-known | pass7: canonicalize-preserving decision verified (nested symlink preserve, top-level alias canonicalize, existing variant propagates error); selftest 777/777 |
| 55 | path-uri parse/render + windows equality | blocked-live | oracle-skew | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 56 | legacy app path string render | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 57 | environment path uri owner split | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 58 | path-utils wsl case folding | 一致 | none-known | pass7: wsl /mnt/<drive> ascii folding decision verified; selftest 777/777 |
| 59 | symlink write path chain resolution | 一致 | none-known | pass7: symlink write chain/cycle/missing/error state machine verified; selftest 777/777 |
| 60 | atomic write rename semantics | 一致 | none-known | pass7: atomic write plan verified (parent dirs, temp-in-parent, keep, std rename, cleanup disable after rename); selftest 777/777 |
| 61 | windows private DACL validation | blocked-live | host-injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 62 | codex home env resolution errors | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 63 | approval presets table | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 64 | json-to-toml conversion incl null | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 65 | oss provider readiness error wrapping | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 66 | background command console flag | 一致 | none-known | pass7: background CREATE_NO_WINDOW flag decision verified; selftest 777/777 |
| 67 | async backoff jitter bounds | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 68 | network domain effective entries | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 69 | environment network policy wire shape | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 70 | cargo-bin env + runfiles resolution | 一致 | host-injection | pass11: codex_cargo_bin_effect.ml env/runfiles/assert_cmd-2.1.2 fallback/write+copy executable; selftest wording+modes |
| 71 | git root discovery capacity + join | 一致 | none-known | pass4: git_repo_root ancestor .git probe implemented in codex_git_process_effect, selftest real repo |
| 72 | json-equality structural compare | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 73 | sandbox summary labels | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 74 | process hardening plan + exit codes | 一致 | none-known | pass7: hardening per-platform plan + exit codes 5/6/7 verified; selftest 777/777 |
| 75 | cli config override parse + fallback | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 76 | legacy field table byte compare | 一致 | generated-table | byte-verify: regen 295=295 missing/extra/drift empty (2026-12-23 run) |
| 77 | guardian positional array naming | 一致 | none-known | pass7: guardian positional naming full recursion verified (nested arrays, inline-table spine); selftest 777/777 |
| 78 | override usage redaction counts | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 79 | shared options inheritance | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 80 | resume command quoting | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 81 | env display masking | 一致 | none-known | pass7: env masking follows upstream code (*****); upstream test <redacted> mismatch registered; selftest 777/777 |
| 82 | terminal text sanitization | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 83 | audio data url validation order | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 84 | audio token estimation + cache source | 一致 | none-known | pass7: audio token math verified (cap 12000, ceil, source distinction); selftest 777/777 |
| 85 | opus packet sample count | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 86 | short pcm16 riff recovery | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 87 | critical path duration attribution | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 88 | direct tool timing recorder | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 89 | terminal detection order | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 90 | terminal color level | 一致 | none-known | pass7: terminal color decision verified (ghostty/FORCE_COLOR/WT_SESSION); selftest 777/777 |
| 91 | model-facing id permutation | 一致 | none-known | pass5: blake3-backed permutation bijection + pool boundaries + padded digits selftest (283/283); oracle id shape matched in mock probes |
| 92 | user input local media snapshot | 一致 | none-known | pass7: local media limits/mime verified; error wording + post-read recheck + narrow audio mime fixed; selftest 777/777 |
| 93 | file-system walk caps | 一致 | none-known | pass7: walk caps rewritten to upstream semantics (truncated flag, entry/dir/depth/response-bytes caps, exact option errors); selftest 777/777 |
| 94 | find-up ancestor probe | 一致 | none-known | pass7: find-up classify verified (NotFound missing, policy for other errors); selftest 777/777 |
| 95 | file-search nucleo score tables | 一致 | approximated-tables | pass8: nucleo constants exact (16/-3/-1/8/9/8-white/5-camel/4/x2, match_paths initial Delimiter), DP/calculate_score exact, upstream bet/beta.txt=84 + hand vectors selftest 884/884 |
| 96 | unicode fold + grapheme tables | 一致 | approximated-tables | pass9: fold/grapheme per consumer pin (nucleo fold U15, regex fold U16 additions, grapheme U15.1 = unicode-segmentation 1.12.0 proven), flip
| 97 | tree-sitter table data byte verify | 真不同 | grammar-crates-not-vendored | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 98 | miniz deflate byte identity | 真不同 | byte-identity | pass5: validity fixed (see 34), miniz byte identity still not claimed |
| 99 | live effect wiring end to end | 真不同 | integrator-owned | source+binary: known deviation "integrator-owned"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 100 | git tooling error wording | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 101 | git process spawn/kill-tree/timeout | 一致 | host-injection | pass11: real 9-name env scrub, setpgid, spawn-fail None, signal status None+display, timeout group kill; selftest |
| 102 | git operations argv + 128 mapping | 一致 | none-known | pass4: run_git argv prefixes + 128 mapping implemented (ensure/resolve_head), selftest real repo incl. outside/unborn |
| 103 | decode git path ansi-c gate | 一致 | none-known | pass5: decode_git_path_wired selftest (unquoted passthrough, quoted tab escape, trailing junk None, invalid UTF-8 None) |
| 104 | git config override env encoding | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 105 | merge base upstream-ahead preference | 一致 | none-known | pass4: merge_base_with_head order implemented, selftest merge-base self |
| 106 | porcelain v2 worktree status parse | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 107 | git status run sharing + probe dirs | 一致 | none-known | pass7: git status sharing/probe dirs verified; selftest 777/777 |
| 108 | fsmonitor override detection | 一致 | none-known | pass7: fsmonitor detection verified; selftest 777/777 |
| 109 | repository identity link validation | 一致 | none-known | pass7: repo identity link validation verified; selftest 777/777 |
| 110 | linked worktree cwd discovery | 一致 | none-known | pass7: linked worktree discovery verified; selftest 777/777 |
| 111 | git trust checkout discovery | 一致 | none-known | pass7: git trust checkout discovery verified; selftest 777/777 |
| 112 | git trust worktree validation | 一致 | none-known | pass7: git trust worktree validation verified; selftest 777/777 |
| 113 | collect git info partial probes | 一致 | none-known | pass4: collect_git_info partial probes implemented, selftest branch/hash |
| 114 | git head state missing vs unavailable | 一致 | none-known | pass4: get_head_state commit/missing(unborn)/unavailable implemented + selftest all three |
| 115 | canonicalize git remote url | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 116 | recent commits log parse | 一致 | none-known | pass4: recent_commits gate+parse implemented, selftest subject |
| 117 | default branch + branch ancestry | 一致 | none-known | pass7: default branch/ancestry verified; selftest 777/777 |
| 118 | closest remote sha + diff to remote | 一致 | none-known | pass7: closest remote sha verified; selftest 777/777 |
| 119 | remote urls config parse + publish | 一致 | host-injection | pass12: sanitized_git_url 1:1 + remotes effect vs real git, publish order; selftest |
| 120 | empty fetch url reset probe | 一致 | host-injection | pass12: reset probe executed against installed git, ambiguous-pending decision wired; selftest |
| 121 | git apply argv + cfg env + log render | 一致 | none-known | pass7: git apply argv/cfg env/log render verified (quote_shell = quoting); selftest 777/777 |
| 122 | extract paths from patch headers | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 123 | parse git apply output precedence | 一致 | none-known | pass5: parse_git_apply_output rewritten to upstream pattern table + precedence (conflicts>applied>skipped), all families incl rejects/binary/skip; mixed-output selftest |
| 124 | baseline ensure/reset/version gate | 一致 | host-injection | pass12: codex_git_baseline_effect.ml lock/discard/init/commit/version-last, loose objects + git read-tree index; selftest |
| 125 | baseline lock + discard order | 一致 | none-known | pass7: baseline lock/discard order verified; selftest 777/777 |
| 126 | baseline diff entries + mode labels | 一致 | host-injection | pass12: diff entries + similar unified render context 3, mode labels; selftest M/A/D/mode |
| 127 | file-system option/metadata serde shapes | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 128 | exec permission profile serde tagging | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 129 | sandbox context wire legacy cwd rule | 版本漂移 | oracle-skew | oracle 0.164.0-alpha.9 vs source 52baeae; occx follows source (help/completion byte diffs proven source-side, e.g. agents/-c wording) |
| 130 | executor fs trait defaults | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 131 | find-up lexical probe order + policy | 一致 | host-injection | pass11: codex_file_system_effect.ml lexical probe order+policy+absolute-marker InvalidInput; selftest |
| 132 | metadata batch bounds + fallback order | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 133 | nfs detection linux/macos | 一致 | host-injection | pass11: statfs f_type via C stub + is_nfs_linux; selftest local false |
| 134 | local logs dir deferred init lock | 一致 | host-injection | pass11: 0700 recursive create, flock shared NB, dev/ino verify, retryable; selftest |
| 135 | environment accessor key + watch gate | 一致 | none-known | pass11: accessor key/watch gate/forwarded ops in codex_file_system_effect.ml; selftest restricted+dropped |
| 136 | ansi tab expansion + line warning | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 137 | ansi parse error panic wording | 一致 | none-known | pass7: ansi panic log wordings verified; selftest 777/777 |
| 138 | thread context id allocation | 一致 | none-known | pass5: uuid v7 layout/timestamp bits selftest; allocation shape source-consistent |
| 139 | request ids content derivation | 一致 | none-known | pass5: uuid v5 derivation selftest incl namespace constants (OID fixed, was DNS) |
| 140 | headers helper shell command shape | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 141 | headers helper bounds + error wording | blocked-live | host-injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 142 | headers parse duplicates + sensitivity | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 143 | milestone watch one-shot claim | 一致 | none-known | pass7: milestone watch one-shot claim verified; selftest 777/777 |
| 144 | milestone registration take-once | 一致 | none-known | pass7: milestone registration take-once verified; selftest 777/777 |
| 145 | diagnostics gauge register-once + saturate | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 146 | diagnostics linux process snapshot | 一致 | none-known | pass7: linux snapshot statm/page-size decision verified; selftest 777/777 |
| 147 | build info from_version + display | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 148 | build id sha256 identity | 一致 | none-known | pass5: sha256 + build id selftest vectors |
| 149 | build info resolve manifest fallthrough | 一致 | none-known | pass7: build-info resolve/from_version/display/semver verified; selftest 777/777 |
| 150 | attachment inline store + redacted debug | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 151 | attachment metadata serde skips | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 152 | annotated content zip padding | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 153 | replace unavailable images | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 154 | truncate annotated text notice placement | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 155 | fragment render + marker matching | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 156 | answered question envelope + fallback | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 157 | recap prompt byte budget | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 158 | side conversation policy + boundary | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 159 | plugin framing length-delimited codec | 一致 | none-known | pass5: framing.rs audit (LE, 4-byte, 1MiB) + encode/decode/incomplete/too-big selftest |
| 160 | plugin protocol packet serde | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 161 | plugin process spawn + handshake | blocked-live | host-injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 162 | plugin close report + stderr tail | 一致 | none-known | pass7: plugin close steps + error display verified; selftest 777/777 |
| 163 | execpolicy decision parse + order | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 164 | execpolicy prefix match alts + canonical | 一致 | none-known | pass10: caseless 0.2.2 = Unicode 16.0 CaseFolding proven; canonical_key uses full_fold_caseless (U16 additions only, Beria Erfe U17 does not fold; Garay folds) |
| 165 | execpolicy network host normalization | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 166 | execpolicy evaluation + heuristics fallback | 一致 | none-known | pass5: oracle execpolicy check probes (allow/forbidden/alts/no-match) + evaluation/check selftest |
| 167 | execpolicy host executable resolution | 一致 | none-known | pass5: oracle resolvedProgram probe + host-executable gate selftest (/usr/bin/git resolves, /tmp/git gated) |
| 168 | execpolicy allowed prefixes + domains compile | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 169 | execpolicy preserves managed requirements | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 170 | execpolicy parser builtins validation order | 一致 | none-known | pass14: starlark evaluator executes parser.rs builtins in upstream order; oracle execpolicy-check differential 149/156 byte-identical (canonical_matching skew kept) |
| 171 | execpolicy example validation deferred | 一致 | none-known | pass14: pending validations run after whole-file eval from parse-start count, not_match before match, later host_executable visible; oracle differential |
| 172 | execpolicy amend line rendering + dedupe | 一致 | none-known | pass7: amend line rendering/dedupe verified (host normalize, deny rendering, prompt-user reject, \r dedupe fixed); selftest 777/777 |
| 173 | execpolicy sandbox migration strip | 一致 | none-known | pass7: sandbox migration strip verified (exact shape, ascii-lowercase banned match, marker v1); selftest 777/777 |
| 174 | execpolicy check CLI JSON output | 真不同 | root-cli-dispatch | pass14: exec_policy_check_files supply (load + match + JSON, anyhow wordings) byte-verified vs oracle; CLI subcommand dispatch root-owned; pass15: exec_policy_check_files byte-verified; pass16: evaluate_execpolicy_effect cli-shape supply 20/20 oracle-identical, bin/main still calls sandbox effect + cli drops --resolve-host-executables |
| 175 | blake3 empty and abc vectors | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 176 | blake3 xof long output | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 177 | blake3 keyed hash | 一致 | none-known | pass5: blake3 keyed/derive-key/XOF/incremental + multi-length vectors selftest |
| 178 | blake3 derive key | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 179 | blake3 incremental update splits | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 180 | model facing id derived seed | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 181 | model facing id pool boundaries | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 182 | uuid v5 namespace derivation | 一致 | none-known | pass5: uuid v5 selftest; OID namespace constant bug fixed (6ba7b812, was DNS 6ba7b810) |
| 183 | uuid parse forms and errors | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 184 | uuid v7 layout | 一致 | none-known | pass5: uuid v7 layout/timestamp selftest |
| 185 | build id wired sha256 | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 186 | case folding wide table | 一致 | table-precision | pass9: simple fold U15.1 + Unicode 16 additions (27, Garay/Tje/Latin Ext-D) for regex-syntax 0.8.8 = Unicode 16.0.0 (docs.rs ucd-generate headers + oracle strings), flip
| 187 | canonical decomposition strip | 一致 | table-precision | pass9: canonical decomposition U15.1 + Unicode 17 additions (20 NFD + 82 ccc, Todhri vector); unicode-normalization 0.1.25 U17 working assumption, flip
| 188 | grapheme cluster segmentation | 一致 | table-precision | pass9: unicode-segmentation 1.12.0 = Unicode 15.1.0 proven, GB1-GB13 over exact 15.1 GCB/InCB/EP tables, flip
| 189 | nucleo fuzzy dp score | 一致 | score-table-verify | pass8: nucleo constants exact (16/-3/-1/8/9/8-white/5-camel/4/x2, match_paths initial Delimiter), DP/calculate_score exact, upstream bet/beta.txt=84 + hand vectors selftest 884/884 |
| 190 | nucleo atom kinds score | 一致 | score-table-verify | pass8: nucleo constants exact (16/-3/-1/8/9/8-white/5-camel/4/x2, match_paths initial Delimiter), DP/calculate_score exact, upstream bet/beta.txt=84 + hand vectors selftest 884/884 |
| 191 | nucleo smart normalization | 一致 | none-known | source: constants 16/-3/-1/8/9/10/7/4/x2 transcribed, char-class/fold tables approximated; pin nucleo-matcher 0.3.1, crate not vendored |
| 192 | ansi sgr span splitting | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 193 | similar myers ops | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 194 | similar unified diff context1 | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 195 | similar grouped ops splitting | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 196 | similar ratio | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 197 | regex captures lazy greedy | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 198 | regex classes anchors boundary | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 199 | regex case insensitive fold | 一致 | fold-table | pass9: regex (?i) simple fold + class closure over U16 fold additions (Garay vector), flip
| 200 | git apply patterns path capture | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 201 | gix ansi-c undo | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 202 | gix ansi-c quote | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 203 | decode git path wired | 一致 | none-known | pass5: decode_git_path_wired selftest (see 103) |
| 204 | blake3 parent cv stack order | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 205 | uuid v4 bits | 一致 | none-known | pass5: uuid v4 version/variant bits selftest |
| 206 | constant time eq shape | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 207 | nucleo bonus char classes | 一致 | score-table-verify | pass9: char_class exact (ASCII path; non-ASCII is_lowercase/fold-key is_upper_case/is_numeric/is_alphabetic/is_whitespace, U17 property delta + U15 fold keys; CharClass rank order fixed), flip
| 208 | grapheme indic gb9c | 一致 | table-precision | pass9: GB9c over exact InCB 15.1 tables, unicode-segmentation 1.12.0 = U15.1 proven, flip
| 209 | ansi underline styles colon | 一致 | none-known | pass5: underline_style 0-5 + 4:n colon + colon RGB/58:5:n selftest |
| 210 | similar words chars split | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 211 | regex repeat bounds | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 212 | regex group name forms | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 213 | model id wrap exhaustion | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 214 | file search ranking with dp scores | 一致 | score-table-verify | pass9: ranking scores exact nucleo DP with exact normalize/char-class (6/207), flip
| 215 | filename naming norm scan (standing) | 一致 | codex_differential_scan_effects_regex_body | byte-verify: 118 .ml/.mli filenames, 0 norm violations |
| 216 | regex unicode property categories | 一致 | table-verify | pass9: property categories exact Unicode 16 overlay (V16_0 5185 cps + verified U16 existing-char changes; Sidetic excluded, U+0295 stays Ll), flip
| 217 | regex unicode property scripts and keys | 一致 | table-verify | pass9: scripts/keys exact U16 (7 new scripts, full ISO 15924 codes, scx=/age=/gcb=/wb=/sb= forms, ':'/'!=' separators, is-prefix, cf/sc/lc categories), flip
| 218 | regex negated property and single letter | 一致 | table-verify | pass9: negated property (sc!=Greek) + single-letter + binary resolution order (boolean alias -> gc -> script) exact, flip
| 219 | regex posix classes unicode | 一致 | table-verify | pass9: POSIX Annex C classes over U16 overlay ranges, flip
| 220 | regex posix classes ascii mode | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 221 | regex nested class intersection | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 222 | regex class difference symmetric | 一致 | none-known | pass5: oracle hooks-matcher probes: class set ops [a~~b]/[a-z--b]/[\w&&\d] valid, empty-operand forms valid; wording/span selftest |
| 223 | regex scoped flag groups | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 224 | regex swap greed and crlf flags | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 225 | regex unicode toggle perl classes | 一致 | none-known | source: major-block/widened tables vs regex-syntax 0.8.8/unicode-segmentation 1.12.0/unicode-width 0.1.14+0.2.1, byte tables not vendored |
| 226 | regex word boundary variants | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 227 | regex hex unicode escapes | 一致 | none-known | source: major-block/widened tables vs regex-syntax 0.8.8/unicode-segmentation 1.12.0/unicode-width 0.1.14+0.2.1, byte tables not vendored |
| 228 | regex duplicate capture names | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 229 | regex lookaround rejection | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 230 | regex backreference rejection | 一致 | none-known | pass5: oracle probe (a)\1 backreference wording+span; \k<n> unrecognized escape; selftest byte-exact |
| 231 | regex repetition bounds rejection | 一致 | none-known | pass5: oracle probes a{2,1}/a{,5}/a{x}/a{}/a{1,2 wordings+spans; a{100000} valid (cap removed); selftest |
| 232 | regex unknown property flag rejection | 一致 | none-known | pass5: oracle probes unknown/duplicate flag, property not found/value not found wordings+spans; selftest |
| 233 | hook matcher classification | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 234 | mcp full value regex wrap | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 235 | marketplace host pattern compile | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 236 | git apply patterns full grammar | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 237 | effect wiring git spawn | 一致 | none-known | pass4: git spawn effect landed (own process group, env scrub, timeout kill-tree), selftest real repo |
| 238 | effect wiring filesystem notify | 一致 | host-injection | pass11: inotify notify effect + missing_watch transcription; selftest invalidation |
| 239 | effect wiring http tls proxy | 一致 | host-injection | pass12: see 27 (CONNECT tunnel + https proxy + 407/socks wordings) |
| 240 | effect wiring sqlite goals | 一致 | host-injection | pass12: see 24 (assembly goal_sqlite_home supply) |
| 241 | effect wiring image audio codecs | 真不同 | host-injection | source+binary: known deviation "host-injection"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 242 | effect wiring v8 isolate | blocked-live | host-injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 243 | effect wiring noise tunnel | blocked-live | host-injection | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 244 | effect wiring starlark execpolicy | 一致 | none-known | pass14: PolicyParser/load_policies/exec_policy_check_files live in codex_starlark_policy_evaluator; oracle differential + selftest 1119/1119 |
| 245 | effect wiring plugin headers children | 一致 | - | pass13: GNU header writer (Complete metadata, longname) + ustar/GNU/pax reader executed in plugin bundle effect; longname header mode/uid/gid + size-limit chunk count registered residual |
| 246 | tree sitter table extraction | 真不同 | table-missing | source+binary: known deviation "table-missing"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 247 | legacy fields regeneration | 一致 | oracle-skew | byte-verify: regen 295=295 missing/extra/drift empty (2026-12-23 run) |
| 248 | miniz byte identity differential | 真不同 | byte-identity | pass5: see 34/98 |
| 249 | nucleo unicode table verify | 一致 | table-verify | pass9: nucleo fold U15 exact + normalize exact crate table incl. defects (IPA/turned/combining rows, DATA2 tail identity); docs.rs joined-line second entries treated as rendering artifacts per declared lengths 167/9, flip
| 250 | sqlite config equality ignores operational state | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 251 | sqlite validate log dir sidecar conflict | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 252 | sqlite nfs probe caching and error swallow | 一致 | none-known | pass6: sqlite nfs probe harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 253 | sqlite runtime and reclamation paths | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 254 | sqlite open runtime ordering and init error | 一致 | none-known | pass6: sqlite open ordering harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 255 | sqlite in-memory pool shape | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 256 | sqlite read-only and legacy cleanup pools | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 257 | sqlite quick check claim once and classify | blocked-live | table-verify | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 258 | sqlite corruption backup rebuild gate | 一致 | none-known | pass6: sqlite corruption rebuild gate harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 259 | sqlite nfs migration lock retry deadline | 一致 | none-known | pass6: sqlite nfs lock retry harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 260 | sqlite nfs migration path set and failure wording | 一致 | none-known | pass6: sqlite nfs migration paths/wording harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 261 | sqlite private directory and file checks | 一致 | none-known | pass6: sqlite private checks harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 262 | sqlite private pool policy export nfs read | 一致 | none-known | pass6: sqlite private pool policy harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 263 | sqlite macos acl deny-only and no-entries | blocked-live | oracle-injected | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 264 | sqlite busy extended codes and retry delays | 一致 | none-known | pass6: sqlite busy codes/delays harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 265 | sqlite begin immediate and returning write | 一致 | none-known | pass6: sqlite begin immediate/returning harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 266 | sqlite migrations ignore missing and checksum | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 267 | sqlite migration line ending checksum | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 268 | sqlite recency version repair | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 269 | sqlite migration inventory verbatim | 一致 | none-known | pass6: sqlite migration inventory harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 270 | sqlite connection pragmas and require delete | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 271 | v8 init once jit mode conflict | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 272 | v8 init flags and icu order | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 273 | v8 ensure initialized accepts winner | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 274 | v8 spawn runtime ordering and handle failure | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 275 | v8 panic supervision handler and event | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 276 | v8 isolate lifecycle started before evaluate | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 277 | v8 command loop checkpoint and settled drop | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 278 | v8 pending frontier pause resume terminate | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 279 | v8 result capture exit suppression | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 280 | v8 termination through try catch fallback | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 281 | v8 value serialize paths and number precision | 真不同 | wording-verify | source+binary: known deviation "wording-verify"; body transcribed, byte/effect parity not established; oracle/mock probes in header |
| 282 | v8 utf16 lossy surrogate handling | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 283 | v8 image scheme gate and detail precedence | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 284 | spawn event log replay bounds | 一致 | none-known | pass6: spawn event log bounds harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 285 | spawn event seq and retained length | 一致 | none-known | pass6: spawn seq/retained harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 286 | spawn receiver replay before live lagged | 一致 | none-known | pass6: spawn replay/lagged harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 287 | spawn backend start gate ordering | 一致 | none-known | pass6: spawn start gate harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 288 | spawn trait defaults graceful abandon prewarm | 一致 | none-known | pass6: spawn trait defaults harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 289 | socket private directory mode repair | 一致 | none-known | pass6: socket dir mode repair harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 290 | socket stale path unix windows split | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 291 | socket connect canonicalize retry | 一致 | none-known | pass6: socket connect retry harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 292 | elicitation capability projection | 一致 | none-known | pass6: elicitation caps harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 293 | elicitation dispatch order | 一致 | none-known | pass6: dispatch order harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 294 | elicitation early cancellation saturation | 一致 | none-known | pass6: early cancel saturation harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 295 | elicitation create race priority | 一致 | none-known | pass6: race priority harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 296 | elicitation restore context meta | 一致 | none-known | pass6: restore meta harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 297 | elicitation form parsing | 一致 | none-known | pass6: form parsing harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 298 | elicitation result modern vs legacy | 一致 | none-known | pass6: result modern/legacy harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 299 | logging handler notifications | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 300 | resource page and codex apps listing | 一致 | none-known | pass6: resource listing harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 301 | event stream recv and cancel | 一致 | none-known | pass6: event recv/cancel harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 302 | resource origin bounds and checkpoint | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 303 | resource origin remember and annotate | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 304 | resource origin observe and rollback | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 305 | origin read gates and meta | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 306 | event opener auth matching | 一致 | none-known | pass6: opener auth matching harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 307 | http adapter error wordings | 一致 | none-known | pass6: adapter wordings harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 308 | http post preparation and headers | 一致 | none-known | pass4: HTTP POST preparation/headers wire-identical to oracle probe (accept/content-type/session/protocol-version/UA); _meta progressToken is session-owned |
| 309 | http post early status gates | 一致 | none-known | pass6: early status gates harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 310 | http transient retry and task poll | 一致 | none-known | pass6: transient retry/task poll harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 311 | http discovery rejection matrix | 一致 | none-known | pass6: discovery rejection harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 312 | http rejection classification | 一致 | none-known | pass6: rejection classification harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 313 | legacy discovery fallback translation | 一致 | none-known | pass6: legacy fallback harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 314 | http body preview and collect cap | 一致 | none-known | pass6: preview/collect harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 315 | sse event size limit | 一致 | none-known | pass6: sse size limit harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 316 | http get stream and delete session | 一致 | none-known | pass4: GET stream probe + DELETE session (405 tolerated) implemented, wire probe matches oracle sequence |
| 317 | same origin redirect hops | 一致 | none-known | pass4: same-origin redirect resolution implemented, cross-origin refused; unit selftest |
| 318 | www authenticate insufficient scope | 一致 | none-known | pass6: www-auth scope harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 319 | www authenticate discovery pinning | 一致 | none-known | pass6: discovery pinning harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 320 | client capability projection | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 321 | tool request meta hook gates | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 322 | client catalog notification refresh | 一致 | none-known | pass6: catalog notification refresh harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 323 | client catalog hard refresh and admission | 一致 | none-known | pass6: catalog hard refresh/admission harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 324 | catalog equality ordering | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 325 | tool catalog cache acceptance and ttl | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 326 | tool catalog cache generations | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 327 | tool catalog cache identity vetoes | 一致 | fingerprint-verify | pass11: DefaultHasher Option<OsString> byte stream verified vs core/hash/sip.rs; siphash13 vectors asserted |
| 328 | mcp server key identity | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 329 | oauth storage disabled gate | 一致 | none-known | pass6: oauth storage gate harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 330 | stored token usability and status | 一致 | none-known | pass6: token usability/status harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 331 | expiry computation and normalization | 一致 | none-known | pass6: expiry/normalization harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 332 | store policy resolution fallback | 一致 | none-known | pass6: store policy fallback harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 333 | snapshot contention and reload | 一致 | none-known | pass6: snapshot contention/reload harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 334 | keyring direct and secrets plans | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 335 | save fallback and delete tolerance | 一致 | none-known | pass6: save fallback/delete tolerance harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 336 | fallback file matching and removal | 一致 | none-known | pass6: fallback matching/removal harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 337 | fallback file write plan | 一致 | none-known | pass6: fallback write plan harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 338 | store key and secret name derivation | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 339 | persistor guard and persist decision | 一致 | none-known | pass6: persistor guard/decision harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 340 | coordinated credential store guard | 一致 | none-known | pass6: coordinated store guard harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 341 | legacy refresh transaction | 真不同 | none-known | pass4: turn-path root wiring landed, this surface still not reached end-to-end (CLI subcommand rc1 / root / host-owned); source body present |
| 342 | runtime call with auth retry | 一致 | none-known | pass6: call auth retry harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 343 | aggregate and refresh locks | 一致 | none-known | pass6: aggregate/refresh locks harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 344 | issuer binding endpoints and refresh | 一致 | none-known | pass6: issuer binding harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 345 | enterprise generation file | 一致 | none-known | pass6: enterprise generation harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 346 | stored ema subject and pinning | 一致 | none-known | pass6: ema subject/pinning harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 347 | refresh telemetry outcome | 一致 | none-known | pass6: refresh telemetry harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 348 | auth status determination | 一致 | none-known | pass6: auth status harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 349 | provider error display | 一致 | none-known | pass6: provider error display harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 350 | discovery error sanitization | 一致 | none-known | pass6: discovery error sanitization harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 351 | callback mode and callback id | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 352 | client credentials resolution | 一致 | none-known | pass6: client credentials harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 353 | client registration cimd decision | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 354 | metadata discovery scopes | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 355 | callback parse outcomes | 一致 | none-known | pass6: callback parse harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 356 | redirect and bind resolution | 一致 | none-known | pass6: redirect/bind harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 357 | login flow construction order | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 358 | login completion messages | 一致 | none-known | pass6: login completion messages harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 359 | callback input validation | 一致 | none-known | pass6: callback input validation harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 360 | oauth http adapter policy | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 361 | ema failure taxonomy display | 一致 | none-known | pass6: ema failure taxonomy harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 362 | ema client auth resolution | 一致 | none-known | pass6: ema client auth harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 363 | ema endpoint and resource policy | 一致 | none-known | pass6: ema endpoint/resource policy harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 364 | oidc assertion binding | 一致 | none-known | pass6: oidc assertion binding harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 365 | id-jag exchange order and scopes | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 366 | ema resource discovery | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 367 | ema authorization server selection | 一致 | none-known | pass6: ema AS selection harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 368 | ema idp identity resolution | 一致 | none-known | pass6: ema idp identity harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 369 | ema authenticated http client | 真不同 | none-known | pass4: turn-path root wiring landed, this surface still not reached end-to-end (CLI subcommand rc1 / root / host-owned); source body present |
| 370 | enterprise login staged commit | blocked-live | none-known | needs live/platform/external effect not mockable in isolation (windows/macOS/keyring/browser-IdP/QUIC/V8/powershell/no-pwsh); source body transcribed, no live run |
| 371 | enterprise url and body stripping | 一致 | none-known | source: transcription matches upstream 52baeae surface, module present; pure semantics, selftest 54/54 (pre-HEAD binary) / byte-verify where noted |
| 372 | codex-mcp ema account and token source | 真不同 | none-known | pass4: turn-path root wiring landed, this surface still not reached end-to-end (CLI subcommand rc1 / root / host-owned); source body present |
| 373 | tree-sitter bash node-types byte diff | 真不同 | table-data-not-vendored | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 374 | tree-sitter powershell node-types byte diff | blocked-live | table-data-not-vendored | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 375 | tree-sitter bash LR table extraction | 真不同 | table-data-not-vendored | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 376 | tree-sitter powershell LR table extraction | blocked-live | table-data-not-vendored | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 377 | tree-sitter consumer kind inventory | 真不同 | none-known | source: no parser.c/node-types.json in codex or ococ tree (find=0); pins bash 0.25.1/powershell 0.26.4 |
| 378 | apply-patch query capture parity | 真不同 | none-known | pass4: turn-path root wiring landed, this surface still not reached end-to-end (CLI subcommand rc1 / root / host-owned); source body present |
| 379 | unicode property range tables | 真不同 | major-block-transcription | pass9: gc/sc/boolean/Age ranges exact U16 overlay; residual GCB/WB/SB/scx/InCB/Other_ID_*/Hyphen/Grapheme_Link/PCM U16 deltas for new-script chars unverified (15.1 auxiliary tables), stays 真不同
| 380 | unicode fold and grapheme tables | 一致 | widened-table-transcription | pass9: fold/grapheme tables per consumer pin (see 96), flip
| 381 | unicode width tables | 真不同 | two-pins | pass9: width tables live in tui partition, tools census only; unicode-width 0.2.1 = Unicode 16 (search evidence), 0.1.14 unverified, stays 真不同
| 382 | nucleo score constants and DP | 一致 | fzf-v2-shaped-constants | pass8: nucleo constants exact (16/-3/-1/8/9/8-white/5-camel/4/x2, match_paths initial Delimiter), DP/calculate_score exact, upstream bet/beta.txt=84 + hand vectors selftest 884/884 |
| 383 | regex-syntax error wordings | 一致 | none-known | pass5: Regex_syntax_error message+spans, format_syntax_error upstream Display; ~30 oracle-probed wordings/spans byte-exact in selftest (regex-lite parity separate, 396) |
| 384 | regex-lite full-value wrap | 一致 | none-known | source vs upstream consumers; regex-syntax 0.8.8/regex-lite 0.1.8 pins; look-around wording verbatim in codex_regex_unicode_syntax_body |
| 385 | miniz deflate byte identity | 真不同 | byte-identity | pass5: see 34/98 |
| 386 | legacy fields regeneration diff | 一致 | none-known | byte-verify: regen 295=295 missing/extra/drift empty (2026-12-23 run) |
| 387 | owning crate census recount | 一致 | none-known | source recount vs COVERAGE census (14 crate rows); pins verified in Cargo.lock |
| 388 | MCP result content-items conversion | 真不同 | root-not-consuming | pass13: content_items + dispatch_function_call_output supply (function_call_output item in one call); root must consume it instead of dispatch text; pass16: see 15 |
| 389 | multi_agent_v1 + web_search exposure | 一致 | none-known | pass5: assembly registers multi_agent_v1 namespace + hosted web_search last (Cached external_web_access=false byte-shape vs oracle zero-config); root supplies real multi_agent_host + web_search config (see header) |
| 390 | request_user_input root gate in exec | 真不同 | root-owned | pass4: assembly registers message_user/request_user_input with oracle unavailable-in-Default wording, root sets enabled=interactive so exec hides it (unsupported call); pass16: root create applies supply (enabled default true, Plan gate, Default-mode wording pinned); config experimental/gate fields not filled by root, 拟翻 zero-config only |
| 391 | goals root thread/store + sqlite persistence | 真不同 | root-owned | pass13: sqlite store live (round 11) + host supply constructors (with_goal_host_of_config: configured > CODEX_SQLITE_HOME env > codex_home); root must call it with thread id + codex_home; pass16: root create calls it with persistent thread id, goal create persists goals_1.sqlite pinned; configured sqlite home/ephemeral not supplied, 拟翻 zero-config only |
| 392 | HTTP standalone GET stream notifications | 一致 | none-known | pass5: GET stream held open on reader thread, SSE notification/request dispatch + reply POST; mock HTTP selftest notification received; chunked split-prefix boundary 397 |
| 393 | https MCP TLS transport | 一致 | host-injection | pass11: openssl s_client TLS transport, strict verify, custom CA policy/wordings; selftest TLS mock MCP |
| 394 | MCP _meta progressToken/call metadata | 真不同 | root-call-meta | pass14: server/tool-aware callback built at transport call + with_mcp_call_meta_full (_codex_apps/plugin_id/confirmation policies/node-repl sku); root supplies session ids + metadata_for; pass16: root calls it (session=thread, windowId <thread>:0 default fixed); turn metadata/service tier/tool metadata not supplied, 拟翻 zero-config only |
| 395 | MCP structuredContent number literal preservation | 一致 | none-known | pass6: structuredContent literal harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 396 | regex-lite error Display parity | 一致 | none-known | pass10: regex-lite 0.1.8 hir/parse.rs transcribed -- bare static ERR_* messages, ASCII perl/boundary/fold, no \p/set-ops/nested classes, u flag no-op, U/R allowed; 36 selftest vectors |
| 397 | HTTP GET stream chunked split-prefix boundary | 一致 | none-known | pass6: http chunk boundary harness in selftest (550/550), upstream-source verified; decision/pure layer, root effect wiring named in header |
| 398 | cli-line blake3 abc test vector tail | 真不同 | cross-partition | pass5: cli selftest blake3 "abc" expected tail differs from correct 6437b3ac...d9d85; cli partition, not fixed here |
| 399 | starlark arbitrary-precision ints + i32 unpack | 一致 | none-known | pass15: codex_starlark_bigint exact ops/shifts/bitops/radix/float-compare; range/chr/index i32 unpack wordings; oracle differential fail-reveal probes (2^100, hex literal, int(1e30)) byte-identical |
| 400 | starlark scientific float rendering | 一致 | none-known | pass15: floor-log10 exponent + split mantissa formatting; 99999999.0->9e+07, 5e-324->infe-324, 1e-320->10.019802e-321 oracle byte-identical |
| 401 | starlark diagnostic spans/wording | 一致 | none-known | pass15: tab rejection, unfinished string, indent wording + codemap multi-line span, EOF degenerate span, **/-> tokens, ellipsis, repeated named argument, compare-chain + tuple spans; oracle byte-identical |
| 402 | starlark %-format conversions/wording | 一致 | none-known | pass15: conversion set s r d x X o e E f F g G %%, crate error wordings, negative radix; oracle byte-identical |
| 403 | starlark call stack overflow bound | 一致 | none-known | pass15: depth 49 user calls then Starlark call stack overflow with frame chain (was OCaml Stack overflow crash); oracle frame count identical |

## Fix round 16 — upstream unit-test surface (tools subset, 2026-12-24)

Redirected from pure differential scan to upstream codex unit tests
(52baeae), semantic 1:1 only: occx selftest pins the same assertion
semantics (`upstream <group> <fn>` checks), no line-by-line test
transcription. Registered 274 cases: 173 pinned in selftest, all
passing after fixes below (selftest 1172 -> 1345/1345 full run, no
regression); 101 root-owned/excluded host-integration cases listed
per group. Tools true-difference count unchanged at 38 (fixes are
newly covered surface; 15/174/388/390/391/394 still await root
config/signature supply). No ococ overlap in the new surface.

| group | upstream source | registered | pinned | verdict |
| --- | --- | --- | --- | --- |
| A execpolicy | execpolicy/tests/basic.rs 31 + cli/tests/execpolicy.rs 2 | 33 | 33 | 一致, no fix needed |
| B apply-patch | parser 6 + seek_sequence 4 + file_update_tests 5 + streaming_parser 11 | 26 | 26 | 一致 after fix 1 |
| C tools | tool_spec 10 + tool_search 5 + mcp_tool 6 + tool_output 1 + json_schema 44 | 66 | 66 | 一致 after fixes 2-4 |
| D goal | ext/goal/tests accounting 7 + backend 27 + steering 2 | 36 | 12 | pinned 一致 after fix 5; accounting 7 + steering 2 + backend runtime/accounting ~15 root-owned (turn baseline/plan/continuation/descendant rollup/thread registry live in root turn loop) |
| E handlers | request_user_input 3 + unified_exec 21 + mcp handler 7 + code_mode output 1 + code-mode mcp_result 4 | 36 | 19 | pinned 一致 after fix 6; unified_exec hook/telemetry/environment/foreign-grant 15 + mcp post-payload/lazy-definitions 2 root-owned |
| F multi_agents | core handlers multi_agents_tests 77 | 77 | 17 | pinned validation/main-path 一致; remaining 60 host-integration (spawn config, service tier, mailbox, residency) root-owned/excluded |

Fixes (tools partition only):
1. apply-patch: blank line after `*** End of File` no longer adds an
   empty new-line to the EOF chunk (parse_preserves_end_of_file_marker,
   unified_diff_insert_at_eof).
2. tool_spec: `create_tools_json_for_responses_lite` +
   `create_tools_raw_json_for_responses_api` added (top-level
   function/custom tools merged into one `functions` namespace at
   first such position, existing non-empty description wins).
3. mcp_tool: structuredContent materializes `{}` when output_schema
   is absent (was null).
4. tool_output: `content_items_to_code_mode_text` covers output_text.
5. goal: max_goal_token_budget supply chain — validate ceiling +
   default-to-max on create (`codex_goals.validate_goal_budget`,
   assembly host field, `supply_max_goal_token_budget`); root must
   fill from config.
6. request_user_input: `is_blocking` in args (Plan=true, Default=
   false) + restricted-thread gate wording `request_user_input can
   only be used by the root thread` (assembly host
   `root_capabilities_restricted`, `supply_root_capabilities_restricted`);
   root must fill from thread role. Root terminal callback reads
   questions only; type change is additive.

Pre-redirect pure-scan probe findings (starlark evaluator vs oracle
`execpolicy check`, 356 cases, 228 一致 / 128 DIFF) registered as
new discoveries, NOT repaired this round: repr non-ASCII escapes;
string find/index/count/startswith/endswith start/end params +
splitlines CR + index/join error wordings; Unicode case mapping
beyond common ranges (ß/İ/ﬀ/word-final sigma/titlecase digraphs) and
isdigit/isalnum/isalpha/isspace/islower/isupper/istitle property
precision (no uppercase/titlecase tables yet; UCD data available
locally); str.format !r/!s, mixed numbering, out-of-bound and
unmatched-brace wordings; dict | dict merge; bytes() builtin absent;
float/int literal parsing too lax (underscores/whitespace/hex) with
error wording/traceback gaps; traceback truncation splitting
multibyte chars.

## Unit-test surface expansion round 87 (tools, 2026-12-26)

Occurrence caliber frozen this round (not advanced, no
family clearing): old caliber 35,178 / 64,250 remaining
after round 86; equivalent-deduction true residual about
14,714 (range about 14,684-15,056; the round-85 figure
was about 14,957).  This round expands the upstream
unit-test assertion registry instead, semantic 1:1 only
(input -> output/state/error), no test-code transcription,
no cross-track sums.

Denominator for this expansion: the tools crate carries
112 #[test] cases and the execpolicy crate 38 (recount
2026-12-26, upstream 52baeae).  Fix round 16 had
registered 66 of the tools crate (tool_spec 10 +
tool_search 5 + mcp_tool 6 + tool_output 1 + json_schema
44) and 31 of execpolicy (basic.rs; plus 2 cli execpolicy
cases outside the crate).  This round registers the
remaining 46 tools-crate cases and 7 execpolicy cases,
53 in all, so both crates are now fully registered
(112/112 and 38/38).  Registered total across the round-16
groups rises 274 -> 327 cases; pinned in selftest
173 -> 226; root-owned/excluded unchanged at 101
(goal/handlers/multi_agents host integration, listed in
the round-16 table).  Not in this denominator and still
unregistered: apply-patch remainder 69 of 95 (invocation
28, suite/tool 22, lib 13, no_follow 3, cli 2, scenarios
1), core/src/tools, codex-mcp, shell-command and other
crates' test surfaces.

| cluster | upstream source | registered | pinned | verdict |
| --- | --- | --- | --- | --- |
| code_mode | tools/src/code_mode_tests.rs | 10 | 10 | 一致 |
| responses_api | tools/src/responses_api_tests.rs | 7 | 7 | 一致 after fix 2 |
| indirect prefixes | tools/src/indirect_namespace_prefixes_tests.rs | 5 | 5 | 一致 (state semantics; prompt rendering owned by code-mode description surface) |
| image_detail | tools/src/image_detail_tests.rs | 4 | 4 | 一致 |
| request_plugin_install | tools/src/request_plugin_install_tests.rs | 3 | 3 | 一致 |
| output_schema | tools/src/output_schema_tests.rs | 3 | 3 | 一致 |
| json_schema policy fixtures | tools/tests/json_schema_policy_fixtures.rs | 2 | 2 | 一致 on synthetic schemas (preserved/pruned/dropped + oversized compaction semantics; upstream fixture data not vendored) |
| tool_discovery | tools/src/tool_discovery_tests.rs | 2 | 2 | 一致 |
| tool_definition | tools/src/tool_definition_tests.rs | 2 | 2 | 一致 |
| response_history | tools/src/response_history.rs inline | 2 | 2 | 一致 |
| dynamic_tool | tools/src/dynamic_tool_tests.rs | 2 | 2 | 一致 |
| tool_config | tools/src/tool_config_tests.rs | 1 | 1 | 一致 after fix 1 |
| json_schema types | tools/src/json_schema/types_tests.rs | 1 | 1 | 一致 |
| json_schema compaction | tools/src/json_schema/compaction_tests.rs | 1 | 1 | 一致 |
| catalog message | tools/src/catalog_tool_message_tests.rs | 1 | 1 | 一致 |
| execpolicy amend | execpolicy/src/amend.rs tests | 6 | 6 | 一致 on line/contents semantics; locked FS append effect is the sandbox line's surface |
| execpolicy migration | execpolicy/src/sandbox_migration_tests.rs | 1 | 1 | 一致 on strip/marker semantics; one-shot FS effect is the sandbox line's surface |

Fixes (tools partition only):
1. request_user_input available_modes order: feature on
   now yields [Default; Plan] (TUI-visible order), was
   [Plan; Default] in codex_request_user_input (the
   surface-body and host-supply copies already agreed
   with upstream).
2. responses_api conversions
   (mcp_tool_to_responses_api_tool, deferred variant,
   agent_plugin variant) took an unannotated tool_name
   that OCaml label inference resolved to
   responses_api_namespace, not tool_name; annotated
   Spec.tool_name.  No production caller exists yet for
   these three conversions (wiring gap registered, not
   fake-wired): registry assembly reaches MCP specs via
   Mcp.mcp_tool_to_spec.

Negative probes resident in selftest: encrypted MCP
argument must error instead of falling back to the open
object schema; unsupported model cannot smuggle Original
image detail and sanitize rewrites only Original to High;
conflict messages name selector keys without leaking
prefix values; wildcard network-rule host rejected with
upstream wording; banned allow rules stripped
case-insensitively while prompt/deny/longer-prefix/
network rules survive; execpolicy forbidden binds under
an allow-all heuristic; apply_patch checked_directory
fails closed on a missing directory; exec freeform spec
is never a nested code-mode tool and web_search collects
no code-mode definitions (wiring reachability per spec
kind).  Hook main/sub-path triggering was pinned in
round 16 group E and the sandbox wiring scan; unchanged
this round.

ococ overlap: none in the new surface (opencode has no
indirect-prefix, code-mode catalog or execpolicy amend
surface to reuse); registered only.  Selftest
2135 -> 2203/2203 (one transient pty/watch failure under
multi-track load, green on rerun; no regression).

Addendum (same round, dynamic_tool error surface):
parse_dynamic_tool_result added in codex_mcp_tools so the
upstream Result error channel is representable (singleton
null input schema rejects, matching
parse_tool_input_schema_rejects_singleton_null_type);
the prior parse_dynamic_tool wrapper keeps its signature
for existing callers and still falls back inside
parse_external_tool_input_schema, registered here rather
than fake-converted.  Catalog override warning log side
effect (tracing::warn on invalid catalog parameters) is
not represented; the fallback state semantics are pinned.
Selftest 2204/2204 (one transient watch failure under
multi-track load, green on rerun).

## Unit-test surface second round (tools, 2026-12-26)

Denominator unchanged at 327 registered cases.  This round
truly runs 90 previously unpinned named upstream cases
against the production bodies in this partition (semantic
1:1, assertions upstream-verbatim; deviations fixed in
code, never by weakening assertions), in the new
codex_tools_upstream_unit_test_selftest (91/91, the extra
check being a resident negative probe).  Named-case pinned
rises to 311/327; 16 named cases remain, frozen in the
clusters below.  Caliber note: the round-87 figure
226 pinned included 5 synthetic/strengthening checks that
are not distinct named upstream cases, so 226 + 90 does
not equal the named-case total; both calibers are kept
separate here, no cross-track sums.

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| goal accounting (ext/goal/tests/accounting.rs) | 7 | pure semantic | 一致 after fix 1 |
| goal steering (ext/goal/tests/steering.rs) | 2 | pure semantic | 一致 |
| goal backend (goal_extension_backend.rs) | 18 | mock IO (store/runtime/accounting composed, host callbacks mocked) | 一致 after fix 2 |
| mcp handler post payload | 1 | pure semantic | 一致 |
| unified_exec shell/path/login | 6 | mock IO (real login bash for PATH-prepend cases, mock discovery) | 一致 after fix 3 |
| unified_exec hook cwd/payload/telemetry | 9 | pure semantic | 一致 after fix 3 |
| multi_agents v1 host cases | 12 | mock IO | 一致 after fix 4 |
| multi_agents v2 spawn/message/list/wait/interrupt | 35 | pure semantic + mock IO | 一致 after fix 4 |

Fixes (tools partition only):
1. Goal_accounting was missing record_item and
   interrupt_turn entirely (empty-final/activity and
   deferred empty-response evaluation unreachable);
   transcribed from accounting.rs.
2. update_thread_goal preserved budget_limited against
   every status except complete; upstream preserves it
   only against paused/blocked, so usage-limit after
   budget-limit now lands (state goals.rs CASE).
3. Unified exec: get_command, derive_exec_args_with_path_
   prepends, post_tool_use payload, pre_tool_use cwd
   (selected-environment resolution, remote never replaces
   host hook cwd), write_stdin pre-payload skip and the
   shell_snapshot_mode telemetry tag were missing;
   transcribed.  Fail-open fix: spawn_session executed the
   model-provided shell string as a path; it now selects
   only the shell type and rediscovers the executable
   (matching type reuses the session executable), per
   get_shell_by_model_provided_path.  The one pre-existing
   selftest assertion that pinned the old execute-as-given
   behavior was updated to the upstream semantics.
4. Multi-agent: the v2 spawn_agent handler was missing
   (fork_turns/fork_context/environment_ids/task_name
   validation, hidden-metadata result shape); every v2
   argument struct now rejects unknown fields (legacy
   items/interrupt were silently ignored); v1 spawn now
   rejects fork_context+agent_type and local attachments
   under multiple selected environments in the handler
   instead of relying on the host; collab spawn limit
   error carries the upstream detail; list_agents omits
   closed agents, resolves relative prefixes and sorts;
   interrupt gate rejects the root target; agent
   reference resolution (uuid/absolute/relative) added.

Resident negative probes (sandbox/approval fail-open
priority): model shell path is never executed as given
(marker-file probe); login shell rejected when the
selected environment disallows it; fork+agent_type,
legacy fork_context/items/interrupt fields, invalid
fork_turns and invalid task names all rejected; local
attachments rejected under multiple environments;
interrupt of root/self rejected; foreign wait targets
hidden from events; depth limit on resume; goal
budget/usage-limit status transitions cannot be
smuggled past terminal states.  Prior round-87 probes
(execpolicy forbidden, apply_patch fail-closed, encrypted
MCP argument, image-detail sanitize) unchanged and green.

Remaining 16 named cases, frozen by cluster (not
fake-pinned):
- blocked / root supply (1): goal_tools_hidden_for_
  review_subagents -- needs the root to map review
  session source to goals_enabled=false; the tools-side
  flag effect is already pinned.
- blocked / host integration, fail-open priority (2):
  exec_command_reuses_foreign_windows_grant (remote
  environment + granted permissions + patch interception
  composition lives in root preparation) and
  spawn_agent_reapplies_runtime_sandbox_after_role_config
  (child-config + sandbox profile reapplication is root
  composition; registered, not converted).
- mock IO but root child-config composition (9):
  explorer role/approval preservation, the five
  service-tier inheritance cases, build_agent_spawn_
  config, child thread-routing inheritance,
  build_agent_resume_config.
- mock IO, mailbox/residency host (3): followup
  completion notification, interrupted-turn no-notify,
  cascade close/resume subtree residency.
- implementation detail (1): mcp code-mode definitions
  cached lazily (cache identity/laziness, not observable
  semantics).

Wiring gaps registered, not fake-wired: the v2
multi-agent handlers have no registry caller yet
(assembly registers v1 only; root must supply the v2
host and version selection), and the unified-exec
hook payload/cwd/telemetry functions have no registry
caller yet (spawn shell resolution is wired through
spawn_session).

Selftest: codex_tools_selftest 2204/2204 and
codex_tools_upstream_unit_test_selftest 91/91, both
dune -j 2, no regression.  ococ overlap: none in the new
surface (opencode has no goal accounting, execpolicy
amend, agent-path or shell PATH-prepend surface to
reuse); registered only.

## Unit-test surface third round (tools, 2026-12-26)

Denominator unchanged at 327 registered cases.  This round
truly runs the 16 named cases frozen at the end of round 2,
clearing the named-case residual: pinned 327/327, remaining
0.  The composition bodies they exercise were missing from
this partition and are transcribed in the new
codex_child_config_completion_semantics.ml (child-config
precedence, service-tier resolution, completion mailbox,
cascade close/resume, environment-keyed grant store, MCP
code-mode definition cache, goal tool visibility); config/
thread/session objects are host injection and role-file /
model-catalog lookups are mock-IO callbacks.  Assertions are
upstream-verbatim in semantics; no assertion was weakened.

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| goal tools hidden for review subagents | 1 | pure semantic | 一致 |
| explorer role / approval preservation | 1 | mock IO | 一致 |
| service-tier inheritance (root preference, role cannot override, v1/v2 full fork) | 5 | mock IO | 一致 |
| runtime sandbox reapplied after role config | 1 | mock IO, fail-open priority | 一致 |
| followup completion notify / interrupted no-notify | 2 | mock IO (mailbox) | 一致 |
| cascade close/resume, explicit subtree stays closed | 1 | mock IO (agent tree) | 一致 |
| build_agent_spawn_config / thread routing / build_agent_resume_config | 3 | pure semantic | 一致 |
| exec reuses foreign Windows grant | 1 | mock IO, fail-open priority | 一致 |
| MCP code-mode definitions cached lazily | 1 | implementation detail, now observable-pinned | 一致 |

Support surface after clearing (resident negative probes,
constraint class): a role file cannot widen approval policy
or permission profile (runtime overrides reapply last); an
invalid approval policy is rejected, never defaulted; a
grant recorded for a foreign environment is not reused for
another environment and a request wider than the grant is
rejected before patch interception; apply_patch no-follow
symlink leaf, directory target and parent-symlink workspace
escape are rejected; an explicitly requested unsupported
service tier errors with the upstream message.  Prior
round-87/round-2 probes unchanged and green.

Wiring gaps registered, not fake-wired: the new child-config
/ completion / grant / cache bodies have no registry caller
yet (root must supply Config/TurnContext/thread composition
and version selection, as with the v2 handlers registered in
round 2); the semantics and their precedence are pinned.

Selftest: codex_tools_selftest 2204/2204 and
codex_tools_upstream_unit_test_selftest 113/113 (91 prior +
16 named + 6 support probes), both dune -j 2, no
regression.  ococ overlap: none (opencode has no
child-config service-tier, agent completion mailbox or
environment-grant surface); registered only.

## Unit-test surface fourth round (tools, 2026-12-26)

Denominator expands: the apply-patch remainder frozen as
unregistered in round 87 (69 of 95; parser/streaming/
seek/file_update 26 were already registered) is now
registered and truly run, so the apply-patch crate is
95/95 and the tools unit-test registry rises 327 -> 396
named cases, pinned 396/396, remaining 0 in this
denominator.  Still unregistered, not in this
denominator: core/src/tools, codex-mcp, shell-command
and other crates' test surfaces.  New selftest
codex_apply_patch_upstream_unit_test_selftest 72/72
(69 named + 3 resident probes); assertions
upstream-verbatim in semantics, none weakened.

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| invocation interception (invocation.rs) | 28 | pure semantic + mock IO (verified action over temp FS) | 一致 after fix 1, 2 |
| apply hunks / delta (lib.rs) | 13 | mock IO (real temp FS; permission cases in a nobody child, selftest runs as root) | 一致 |
| CLI tool surface (suite/tool.rs) | 22 | mock IO (stdout/stderr/exit semantics at the tools layer) | 一致 |
| CLI arg/stdin (suite/cli.rs) | 2 | mock IO (stdin content injected, standalone shape composed) | 一致, wiring gap below |
| no_follow (suite/no_follow.rs) | 3 | mock IO, fail-open priority | 一致 after fix 3 |
| fixture scenarios (suite/scenarios.rs) | 1 (25 fixtures embedded verbatim, final-state snapshot) | mock IO | 一致 |

Fixes (tools partition only):
1. parse_literal_shell_word: a trailing $ inside double
   quotes is literal (cd "src$" accepted upstream), while
   an unquoted $ anywhere is non-literal (cd src$ is a
   parse error, never a guessed cwd); both were inverted.
2. Fail-open: parent_steps returned the erased directory
   with a trailing slash, so check_patch_parents never
   matched the effective cwd and the Ambiguous rejection
   for a move through a symlinked cd (cd link && move to
   ../renamed.txt) silently never fired; the verified
   action was produced instead.  Fixed and pinned by
   test_apply_patch_resolves_move_path_with_effective_cwd.
3. Fail-open: apply_patch_options existed but no apply
   entry honored follow_symlinks=false; every hunk
   followed symlink leaves/ancestors.  Added
   apply_hunks_with_delta_options /
   apply_patch_text_with_options with a per-hunk
   no-follow gate (source and move destination, before
   any read/write, delta empty on first-hunk rejection,
   normalized-path requirement with upstream wording).
   Residual registered, not hidden: the gate is an lstat
   walk at apply time, so a TOCTOU swap between check
   and write remains where upstream openat NOFOLLOW
   closes it; recheck-after-verification is pinned.

Resident negative probes: no-follow .. path rejected
with empty delta; second-hunk no-follow rejection keeps
the first hunk's committed delta and leaves the symlink
target untouched; implicit invocation never writes.
Prior round-87/2/3 probes unchanged.

Wiring gaps registered, not fake-wired: the standalone
CLI stdin/extra-args shape is pinned at the tools layer
but bin dispatch still does not read stdin (root-owned,
outside this partition); the no-follow apply entry has
no registry caller yet (root must pass
follow_symlinks=false on the verified-action path, as
upstream invocation.rs does).

Selftest: codex_apply_patch_upstream_unit_test_selftest
72/72, codex_tools_upstream_unit_test_selftest 113/113,
codex_tools_selftest 2204/2204, all dune -j 2, no
regression.  ococ overlap: none (opencode has no
apply_patch invocation interception, no-follow or
committed-delta surface); registered only.

## Unit-test surface fifth round (tools, 2026-12-26)

Denominator expands into the shell-command crate, whose
test surface was unregistered: bash.rs 23,
command_safety/is_dangerous_command.rs 7 and
powershell.rs 9, 39 named cases, all truly run in the new
codex_shell_command_upstream_unit_test_selftest (51/51:
39 named + 5 resident probes + 7 wiring probes).  The
tools unit-test registry rises 396 -> 435 named cases,
pinned 435/435 in this denominator.  One script fixture
inside forced_rm_in_complex_shell_syntax_is_dangerous is
truncated/redacted in the reference tree and cannot
reproduce its upstream assertion from the given input;
the other seven scripts of that case are pinned and the
fixture is registered here, not fake-pinned.  Still
unregistered in shell-command (163 of 202): parse_command
83, windows_dangerous_commands 40, shell_snapshot_tests
28, powershell_parser 6 + tree-sitter tests 2,
shell_detect 4; plus core/src/tools remainder, codex-mcp
and other crates.  Occurrence caliber unchanged (frozen,
equivalent-deduction residual about 14,714).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| bash plain-command lowering (bash.rs) | 23 | pure semantic (direct text lowering, no host CST) | 一致 after fix 1 |
| dangerous-command match (is_dangerous_command.rs) | 7 | pure semantic, fail-open priority | 一致 after fix 2 |
| powershell extract/lower/prefix (powershell.rs) | 9 | pure semantic (direct lowering; the two cfg(windows) cases lower identically as text) | 一致 after fix 3 |

Fixes (tools partition only):
1. word_only_commands accepted a trailing &&/||/| (ls &&
   lowered to [[ls]]), a quoted/concatenated/number command
   name ("ls" -l, l"s", 123) and an empty concatenation
   (echo ""''), and rejected blank lines; all inverted
   against bash.rs (command_name must be a plain word node,
   empty concatenation is not a word, trailing operator is
   a parse error, newline is a separator/continuation).
   Direct entry points parse_shell_script_into_commands_
   direct / parse_shell_lc_plain_commands_direct added.
2. Fail-open: dangerous_command_match needed a host
   tree-sitter CST that nothing supplies, so a forced rm
   nested in a pipeline/if/for/substitution/trap script was
   never caught through this partition.  New
   codex_shell_literal_command_scan extracts literal
   commands directly over script text under the upstream
   acceptance rules (dynamic words/redirections omitted,
   non-literal command name contributes nothing, structural
   syntax errors reject the whole script, heredoc/case/
   substitution bodies scanned); the dangerous fallback
   uses it when no CST is supplied, with
   dangerous_command_match_direct as the production entry.
3. PowerShell script lowering likewise needed a host CST;
   parse_powershell_script_into_plain_commands_direct /
   parse_powershell_command_into_plain_commands_direct
   split top-level chains and lower each segment with the
   existing per-command rules, rejecting dynamic segments.

Wiring gaps from earlier rounds, rechecked:
- no-follow verified-action: FIXED in this partition.
  The registry apply_patch handler now passes
  follow_symlinks = not escalated (runtimes/apply_patch.rs),
  so an escalated sandbox-bypass retry never writes
  through a symlink leaf/ancestor; pinned by probe
  (escalated leaves the target untouched, non-escalated
  still follows).
- v2 multi-agent handlers: FIXED in this partition.
  v2_registry_handlers registers the collaboration
  namespace (spawn/send_message/followup_task/wait/list/
  interrupt, invocation source reaching message/spawn);
  assembly selects v1 vs v2 by host.multi_agent_version
  (default V1, Disabled registers neither) with
  unavailable-host defaults refusing execution as collab
  manager unavailable.  Root must still fill the version
  from config/model and supply the real v2 hosts.
- exec hook payload: FIXED in this partition.  Assembly
  dispatch now builds dispatch hooks from host
  pre_tool_use_hook / post_tool_use_hook: pre runs with
  the bash payload and resolved hook cwd before execution
  (block stops the call, updated input rewrites only cmd,
  write_stdin has no pre payload), post receives the
  completed exec payload recorded per call id (block
  rejects the result).  Root must still supply the hook
  runner (config/trust/process execution); None keeps
  dispatch unchanged.
- standalone CLI stdin dispatch: still root/bin-owned,
  outside this partition (bin dispatch does not read
  stdin); registered, not fake-wired.

Resident negative probes: quoted/concatenated/number
command name not plain; empty concatenation rejected;
trailing pipe/or rejected with continuation accepted;
forced rm in heredoc substitution and case body caught,
quoted/comment rm not flagged; dynamic PowerShell segment
stays opaque; escalated apply_patch symlink probe; v2
tools absent under the v1 default; pre hook blocks exec
before the marker file is created.  Prior probes
unchanged and green.

Selftest: codex_shell_command_upstream_unit_test_selftest
51/51, codex_tools_upstream_unit_test_selftest 113/113,
codex_apply_patch_upstream_unit_test_selftest 72/72,
codex_tools_selftest 2204/2204, all dune -j 2, no
regression.  ococ overlap: none (opencode has no
word-only plain-command lowering, dangerous-command
literal scan or collaboration v2 surface to reuse);
registered only.

## Unit-test surface sixth round (tools, 2026-12-26)

Denominator expands further into shell-command:
command_safety/windows_dangerous_commands.rs 40,
shell_detect.rs 4 and
command_safety/powershell_tree_sitter_tests.rs 2
(the compact literal fixture carries 68 cases inside
one named test), 46 named cases, all truly run in
codex_shell_command_upstream_unit_test_selftest
(102/102: 85 named + 9 resident probes + 7 wiring
probes + 1 comment-coverage probe).  The tools
unit-test registry rises 435 -> 481 named cases,
pinned 481/481 in this denominator.  Still
unregistered in shell-command (117 of 202):
parse_command 83, shell_snapshot_tests 28,
powershell_parser 6; plus core/src/tools remainder,
codex-mcp and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual
about 14,714).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| windows dangerous commands (powershell/cmd/GUI URL, force delete) | 40 | pure semantic, fail-open priority | 一致, no fix needed |
| shell_detect (detect type, sandbox-compatible filter, ordered fallback) | 3 | pure semantic | 一致 after fix 2 |
| shell_detect desktop bundle install/removal (cfg(windows)) | 1 | mock IO (loader image validation + canonicalize injected, assertions unchanged) | 一致 after fix 2 |
| powershell literal lowering fixture + requires directive | 2 | pure semantic (direct text lowering, no host CST) | 一致 after fix 1 |

Fixes (tools partition only):
1. Fail-open: direct PowerShell lowering split on
   separators inside comments, dropped an embedded
   [#] ending a bare token before a separator
   (git status --short#; Remove-Item victim lowered
   as two literal commands), and accepted the
   stop-parsing token [--%] and single-dash attached
   values [-foo=bar] as literal argv.  The direct
   splitter now follows source_is_covered_by_commands:
   [#] comments only at a token boundary (comment
   text never splits or hides a command), block
   comments skipped at a boundary, [#requires]
   rejects, embedded [#] before a separator rejects,
   [;]/newline empty statements allowed, a chain
   operator with no command before/after (or [;]
   while a chain command is owed) rejects;
   reject_unsupported_bare_word also rejects [--%]
   and single-dash [=] attached values.
2. shell_detect Windows arm was missing:
   is_desktop_powershell_path (Disk/VerbatimDisk
   prefix only; share, verbatim-UNC, device and
   drive-relative paths rejected before probing),
   targets_inaccessible_windows_apps_powershell with
   canonicalized-path injection, and
   default_user_shell_from_path_windows (desktop
   bundle only when disk path, not Store PowerShell
   directly or via canonicalization, and loader-
   validated image; else discovery, else cmd.exe).
   Root/host must still supply the real Windows
   loader image check, canonicalize and
   CODEX_POWERSHELL_PATH; registered, not fake-wired.

Wiring rechecked: is_dangerous_command_windows is
reached from dangerous_powershell_words_match on the
Windows platform arm; direct lowering is reached
from parse_powershell_command_into_plain_commands_
direct.  Standalone CLI stdin dispatch remains
root/bin-owned, registered in round 5.

Resident negative probes added: alias/case-hidden
force delete caught, recurse-without-force and
rd /q-without-/s not flagged; Store PowerShell via
canonicalized target rejected; desktop bundle
targeting Store PowerShell refused even with a
valid image; comments do not split or hide
commands, double chain / pipe-semicolon / leading
pipe / inline #requires reject; dynamic PowerShell
lowering stays opaque.  Prior probes unchanged.

Selftest: codex_shell_command_upstream_unit_test_
selftest 102/102, codex_tools_upstream_unit_test_
selftest 113/113, codex_apply_patch_upstream_unit_
test_selftest 72/72, codex_tools_selftest 2204/2204
(one watcher-timing flake on first run under
parallel load, green on rerun), all dune -j 2.  ococ overlap: none
(opencode has no windows dangerous-command,
desktop-bundle or PowerShell literal-lowering
surface to reuse); registered only.

## Unit-test surface seventh round (tools, 2026-12-26)

Denominator expands further into shell-command:
parse_command.rs 83 and
command_safety/powershell_parser.rs 6, 89 named cases,
all truly run in the new
codex_shell_command_parse_upstream_unit_test_selftest
(93/93: 89 named + 4 resident probes).  The tools
unit-test registry rises 481 -> 570 named cases, pinned
570/570 in this denominator.  Still unregistered in
shell-command (28 of 202): shell_snapshot_tests 28;
plus core/src/tools remainder, codex-mcp and other
crates.  Occurrence caliber unchanged (frozen,
equivalent-deduction residual about 14,714).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| parse_command classification (read/list/search/unknown, cd, pipelines, small formatting, fd/find, PowerShell Get-Content) | 83 | pure semantic, fail-open priority (mutating xargs/sed, complex Get-Content not classified) | 一致 after fix 1 |
| powershell_parser process cases (multiple requests, stop-parsing, param, named blocks, using, trap) | 6 | platform blocked (cfg(windows) real parser child); semantic outcome truly run via direct lowering | 一致, process protocol registered not fake-wired |

Fixes (tools partition only):
1. shlex split/try_quote in codex_shell_snapshot_body
   were Python-shlex semantics labelled 1.3.  Split:
   backslash inside double quotes escaped any char (so
   a quoted Windows path lost its separators), hash
   comments and backslash-newline continuations were
   not handled, and carriage return separated words.
   Now: double-quote backslash escapes only dollar,
   backtick, double quote, backslash and newline and
   is literal otherwise; hash at a word boundary
   comments to end of line; line continuations are
   removed; separators are space/tab/newline.
   Quote: the bare set included @ % = , (Python), so
   --color=always and sed ranges rendered unquoted
   where upstream single-quotes them; words with a
   single quote or backslash now double-quote when no
   expansion trigger is present (python -c script and
   Windows path render as upstream), else single-quote.
   Bare set is alphanumerics plus _ . / : - + (plus
   pinned by tail offsets; at/percent quoting and
   caret positioning inside single quotes are inferred
   from the crate rules, not directly pinned here).

Wiring rechecked: parse_command is reached from the
tool registry/event summary path; direct PowerShell
lowering is reached from the dangerous-command scan.
The real Windows parser child process (spawn, JSON
request/response ids, retry-once cache) and standalone
CLI stdin dispatch remain root/host-owned, registered,
not fake-wired.

Resident negative probes added: mutating stage
collapses a read summary to unknown (rm compound,
xargs rm pipeline, sed -i); PowerShell top-level
regions (process/clean/dynamicparam/using/param/trap/
begin) stay opaque; Windows-path powershell.exe arm
stripped; gc alias cannot smuggle a second command
past the read classification.  Prior probes unchanged.

Selftest: codex_shell_command_parse_upstream_unit_
test_selftest 93/93, codex_shell_command_upstream_
unit_test_selftest 102/102, codex_tools_upstream_
unit_test_selftest 113/113, codex_apply_patch_
upstream_unit_test_selftest 72/72, codex_tools_
selftest 2204/2204, all dune -j 2.  ococ overlap:
none (opencode has no exploration classification or
PowerShell parser-process surface to reuse); the
shlex split/quote pair is a candidate only if ococ
grows a POSIX quoting consumer.  Registered only.


## Unit-test surface eighth round (tools, 2026-12-26)

Denominator closes shell-command: shell_snapshot_tests.rs
28 named cases, all truly run in the new
codex_shell_snapshot_upstream_unit_test_selftest (38/38:
28 named + 10 resident probes).  Capture scripts run in
the real /bin/bash, /bin/sh (dash here), /bin/dash and
/bin/zsh, captured bytes go through the production
parse/prepare bodies, and rendered snapshots replay in
the real shells; the upstream cfg(macos) tied-PATH case
also runs here because zsh is present.  The tools
unit-test registry rises 570 -> 598 named cases, pinned
598/598 in this denominator; shell-command unregistered
is now 0 of 202.  Still unregistered: core/src/tools
remainder, codex-mcp and other crates.  Occurrence
caliber unchanged (frozen, equivalent-deduction residual
about 14,714; long tail registered, not cleared per
family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| capture/parse/render/replay (marker completeness, declaration/environment selection, invalid and multiline exports, PATH/SHLVL metadata, sh PATH export state, POSIX ENV expansion incl. injection, streamed alias/option order, tied PATH) | 9 | pure semantic + real shell process | 一致 |
| brokered credential filtering (multiline export filtering, tied credential aliases, crossing array elements, alias literals, prefixed declarations, array initializers/binary literals, sh dialect inspection, native quoting, rcquotes/deferred modes, static fragments, function syntax, policy overrides, short/captured-dummy aliases, shell-escaped credentials) | 18 | pure semantic, fail-open priority (credential reconstructed by quoting must reject) | 一致 after fixes 1-3 |
| zsh literal bytes vs native modifiers | 1 | pure semantic | 一致 |

Fixture note: several upstream credential literals are
redacted in the reference tree handed to this line; those
cases use equivalent fake credentials of the same shape
and length class with every asserted outcome unchanged.
Registered here, not fake-pinned as verbatim text.

Fixes (tools partition only):
1. No CST was bound anywhere in this partition, so the
   literal sweep inside prepare_snapshot_credentials
   could only reject.  New
   codex_shell_snapshot_cst_direct.ml is the direct
   lowering of try_parse_shell: a fail-closed bash CST
   producer (command/declaration/assignment/array/
   concatenation/string/raw/ansi-c/expansion/heredoc/
   function/case/if/for/while/test shapes) that never
   drops a literal fragment and marks unterminated
   quotes/heredocs has_error.  Direct entries
   parse_captured_snapshot_direct,
   prepare_snapshot_credentials_direct and
   literal_words_direct bind it, matching upstream where
   the grammar is tree-sitter-bash.
2. codex_shell_snapshot_literals joining and
   static-fragment stacks popped children in reverse
   source order, so a credential split across adjacent
   fragments joined backwards and slipped the sweep
   (fail-open).  Both stacks now pop in source order,
   as upstream pieces.reverse()+pop does.  The
   alias/array reparse also took argument siblings from
   the command's parent instead of the command, so
   alias bodies and array initializers were never
   rechecked; siblings now come from the command node.
3. Dollar-quoted strings range as an anonymous dollar
   sibling plus the string (zsh keeps the dollar, bash
   drops it), and a line continuation between word parts
   is a gap, not a literal part.

Wiring rechecked: capture script -> real shell ->
parse_captured_snapshot_direct -> render/prepare ->
real-shell replay is exercised end to end by every
case; the direct entries are the production seam root
must bind in place of an injected parser (root binding
itself is outside this partition, registered, not
fake-wired here).

Resident negative probes added: credential in case
pattern, test command, arithmetic expansion, process
substitution, redirect destination, for list, expansion
default and unterminated quote all reject with the
snapshot unchanged; ordinary snapshot accepted; heredoc
segment visible to the sweep.  Prior probes unchanged.

Selftest: codex_shell_snapshot_upstream_unit_test_
selftest 38/38, codex_shell_command_parse_upstream_
unit_test_selftest 93/93, codex_shell_command_upstream_
unit_test_selftest 102/102, codex_tools_upstream_unit_
test_selftest 113/113, codex_apply_patch_upstream_unit_
test_selftest 72/72, codex_tools_selftest 2204/2204, all
dune -j 2.  ococ overlap: ococ shell_analysis is the
opencode-shaped scanner already registered as semantic
reference for the grammar round; it has no snapshot
credential literal sweep to reuse.  Registered only.

## Unit-test surface ninth round (tools, 2026-12-26)

Denominator expands into core/src/tools exec/sandbox/
approval: handlers/unified_exec_tests.rs remainder 5
(closing that file at 21/21 named; the other 16 were
pinned renamed in round 2), sandboxing_tests.rs 11 of 12
and approvals_tests.rs 5 of 7, 21 named cases, all truly
run in the new
codex_exec_sandbox_upstream_unit_test_selftest (25/25:
21 named + 4 resident probes).  The tools unit-test
registry rises 598 -> 619 named cases, pinned 619/619 in
this denominator.  Still unregistered: core/src/tools
remainder (spec_plan, multi_agents, runtimes, network_
approval, registry/router, context and other handler
files), core/src/unified_exec, codex-mcp and other
crates.  Occurrence caliber unchanged (frozen,
equivalent-deduction residual about 14,714; long tail
registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| get_command default/explicit bash/cmd, explicit-login rejection, pre-tool-use raw command | 5 | pure semantic + mock IO (host shell discovery seam) | 一致 after fix 3 |
| sandboxing payload/approval requirement/windows selection/override/deny-read/exec-server env | 11 | pure semantic, fail-open priority (deny-read never bypassed); exec-server env mock IO (ExecRequest construction injected) | 一致 after fixes 1, 4 |
| approval resolution into_tool_result + network hook cwd | 5 | pure semantic, fail-open priority | 一致 after fix 2 |

Blocked, frozen by cluster (not fake-pinned, 3):
- windows_sandbox_env_preserves_denied_reads_or_rejects_
  unsupported_backend: the decision body is
  ExecRequest::prepare_local_sandbox (core sandboxing,
  sandbox partition) plus the Windows backend; the tools
  partition only assembles the transform request.
- non_utf8_cwd_preserves_approval_routing and
  explicit_mcp_reviewer_override_takes_precedence_over_
  action_context: live Session/extension-registry routing
  with event channels; root/session supply.

Fixes (tools partition only):
1. Fail-open: sandbox_override_for_first_attempt took a
   bare approved flag and returned a keep-denied-reads
   override for any override-requesting permissions under
   denied reads, including unapproved escalation and
   with_additional_permissions under an exec-policy allow
   rule.  It now takes the upstream (permissions,
   requirement, has_denied_reads, already_approved) shape:
   denied reads yield EscalatedSandboxWithRestrictions
   only for already-approved explicit escalation, else
   NoOverride; without denied reads, Skip+bypass_sandbox
   or explicit escalation bypasses the first attempt.
   ensure_native_sandbox now rejects exactly
   EscalatedSandboxWithRestrictions with SandboxType::None
   with the upstream reason, instead of keying off
   permissions/platform availability.
2. Fail-open: ApprovalResolution::into_tool_result
   returned Ok for ApprovedMcpPolicyAmendment; it now
   rejects with the upstream internal-error wording.
   TimedOut now carries the acting model's auto-review
   timeout instructions verbatim (empty stays empty)
   instead of a fixed string, and the guardian network-
   deny wording is the upstream one.
3. codex_exec carried a second, Python-shlex-shaped
   try_quote (bare @ % = ,) for PATH-prepend setup and
   quoted NUL bytes into the setup string.  It now
   delegates to the round-7 Rust shlex 1.3 transcription;
   a NUL or colon path yields no prepend setup, keeping
   the original arguments.
4. env_for_exec_server dropped the sandbox override,
   sandbox cwd and workspace roots from the exec-server
   filesystem context; the context now carries all three
   alongside permissions and the windows selection.

Wiring rechecked: get_command is reached from the
exec-command preparation path with the selected
environment's allow_login_shell; sandbox_override_for_
first_attempt / ensure_native_sandbox are the
orchestrator's first-attempt inputs (no in-partition
caller yet, root binding registered, not fake-wired);
into_tool_result is the generic approval-result path
(MCP actions intercept their amendment earlier).

Resident negative probes added: denied reads never
bypass on an allow rule or unapproved escalation, and
the retained-restrictions override is accepted when a
native sandbox exists; hook/guardian/user network-deny
wordings stay distinct and a plain approval still passes;
PATH-prepend quoting rejects NUL/colon paths and quotes
equals/at paths; granular sandbox-prompt forbidding
applies only under a restricted filesystem sandbox.
Prior probes unchanged.

Selftest: codex_exec_sandbox_upstream_unit_test_selftest
25/25, codex_shell_snapshot_upstream_unit_test_selftest
38/38, codex_shell_command_parse_upstream_unit_test_
selftest 93/93, codex_shell_command_upstream_unit_test_
selftest 102/102, codex_tools_upstream_unit_test_
selftest 113/113, codex_apply_patch_upstream_unit_test_
selftest 72/72, codex_tools_selftest 2204/2204, all
dune -j 2.  ococ overlap: none (opencode has no
sandbox-override, denied-read or approval-resolution
surface to reuse); registered only.

## Unit-test surface tenth round (tools, 2026-12-26)

Denominator expands into core/src/tools/network_approval_
tests.rs: 26 of 28 named cases truly run in the new
codex_network_approval_upstream_unit_test_selftest (33/33:
26 named + 7 resident probes).  The tools unit-test registry
rises 619 -> 645 named cases, pinned 645/645 in this
denominator.  Still unregistered: core/src/tools remainder
(spec_plan, multi_agents, runtimes, registry/router, context
and other handler files), core/src/unified_exec, codex-mcp
and other crates.  Occurrence caliber unchanged (frozen,
equivalent-deduction residual about 14,714; long tail
registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| pending dedupe by host/port/environment/turn/execution | 4 | pure semantic | 一致 |
| session approved scope, protocol/port preservation, commit-wait + stale-grant replacement | 3 | pure semantic + mock IO (commit permit explicit) | 一致 after fixes 1, 3 |
| pending owner drop denies waiters, preserves replacement, cancels only on denial | 2 | mock IO (cancellation token injected), fail-open priority | 一致 after fix 2 |
| allow decisions + approval-flow gates | 3 | pure semantic, fail-open priority | 一致 |
| active-call trigger context + ambiguous attribution | 2 | pure semantic | 一致 after fix 4 |
| blocked-request observer/outcome precedence/disconnect fallback/inactive+ambiguous+attributed targeting | 9 | pure semantic + mock IO (log sink, cancellation token), fail-open priority | 一致 after fixes 4, 5 |
| denial message bound, deferred finish reuse, attribution until last owner drops | 3 | pure semantic + mock IO (registration refcount) | 一致 after fixes 6, 7 |

Blocked, frozen by cluster (2 named, 6 test_case instances,
not fake-pinned):
- execution_cancellation_respects_network_approval_boundary
  (pending_review / accepted_review /
  turn_finishes_during_review): live Session, turn command
  lifecycle, event channels and elicitation pause state;
  root/session supply.
- manual_prompt_wakeups (allow once / denial / session
  grant): live Session prompt queue with waker accounting;
  the queue-close-on-session-grant semantics is transcribed
  in the owner publish path but the wake counts need the
  async prompt machinery.

Fixes (tools partition only, codex_approval_policy_objects
network section transcribed to upstream shape):
1. Fail-open: can_discard_session_policy ignored recorded
   session grants/denials and an in-flight policy commit, so
   idle eviction could drop host decisions.  It now requires
   the commit permit free and both host sets empty.
2. Fail-open: publish/drop resolved by key alone, so a stale
   owner dropping deleted a newer same-key replacement and
   its waiters.  Owners now carry their exact pending
   generation (physically compared), publish is OnceLock
   first-wins, drop defaults to Deny and cancels the
   execution only on denial.
3. Session readers and sync ignored the session_policy_
   commit permit: a reader could observe pre-commit state
   and a sync could copy a half-committed grant set.  Both
   now wait out an in-flight commit (explicit Commit_pending
   / retry), and a session denial overrides a fresh
   Approved/ApprovedForSession commit; amendment allow/deny
   clear the opposite set.
4. Active calls carried only ids: trigger context, tool
   name namespace, root turn and environment were dropped,
   and attribution could not check environment or root
   inheritance.  Calls now preserve the full
   GuardianNetworkAccessTrigger and resolve_request_
   attribution transcribes the tagged/untagged rules.
5. record_call_outcome recorded for inactive calls and
   never cancelled; there was no record_call_outcome_if_
   absent or record_blocked_request at all, so blocked
   denials never reached the owner call and disconnect
   fallbacks could replace a specific denial.  Explicit
   outcomes replace fallbacks, fallbacks never replace
   recorded outcomes, inactive/ambiguous/unknown-tagged
   denials record nothing and cancel nothing.
6. truncate_rejection_message was a bare 2,000-byte cap with
   no marker; it now delegates to the 900-token middle
   truncation (events.rs) over codex_truncation.
7. Deferred finish keyed off a local cancelled flag only;
   it now reads the shared cancellation token (abandoned
   message) and registration clone/drop keeps attribution
   until the last owner drops.

Wiring rechecked: begin_network_approval gate registers
nothing when the flow is off (Never / no proxy / non-managed
profile); the blocked-request observer marks shared ingress
and logs before recording; session grant/denial writes live
in the commit path, not in owner publish.  Root/session
binding of handle_inline_policy_request remains registered,
not fake-wired.

Resident negative probes added: session denial overrides a
fresh session approval; amendment deny clears the grant and
allow clears the denial; non-deny blocked requests record
nothing; blocked denials never guess an owner (zero calls,
unknown tag, environment mismatch); a published denial
cannot be flipped to allow; host keys case-fold for dedupe;
the begin gate registers nothing when the flow is off.
Prior probes unchanged.

Selftest: codex_network_approval_upstream_unit_test_
selftest 33/33, codex_exec_sandbox_upstream_unit_test_
selftest 25/25, codex_shell_snapshot_upstream_unit_test_
selftest 38/38, codex_shell_command_parse_upstream_unit_
test_selftest 93/93, codex_shell_command_upstream_unit_
test_selftest 102/102, codex_tools_upstream_unit_test_
selftest 113/113, codex_apply_patch_upstream_unit_test_
selftest 72/72, codex_tools_selftest 2204/2204, all
dune -j 2 (own build dir under .tmp-cache/ut10-tools).
ococ overlap: none (opencode has no network-approval
service, pending host approvals or blocked-request outcome
surface to reuse); registered only.

## Unit-test surface eleventh round (tools, 2026-12-26)

Denominator expands into core/src/unified_exec/
stdin_approval_tests.rs (all 7 named cases, 9 instances with
the windows test_cases) and the pure-semantic core of
async_watcher_tests.rs (3 named): 10 named cases truly run in
the new codex_stdin_approval_upstream_unit_test_selftest
(57/57: upstream assertions incl. the 4 insta snapshot texts
verbatim, plus resident probes).  The tools unit-test
registry rises 645 -> 655 named cases, pinned 655/655 in this
denominator.  Still unregistered: core/src/tools remainder
(spec_plan, multi_agents, runtimes, registry/router, context
and other handler files), core/src/unified_exec remainder
(process, process_manager, mod, handlers/unified_exec),
codex-mcp and other crates.  Occurrence caliber unchanged
(frozen, equivalent-deduction residual about 14,714; long
tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| reduced/proxy-bypass/denied-reads review requirement + approval_reason snapshots | 3 | pure semantic, fail-open priority (denied reads reject, never retrofit) | 一致 after fix 3 |
| captured network mode/environment-policy drift | 1 | mock IO (environment/turn seam records; capture reads exactly upstream fields), fail-open priority | 一致 after fix 3 |
| internal grants vs agent grants (fs + network), bypass override | 1 | mock IO seam, fail-open priority (internal grants neither require review nor hide agent grants) | 一致 after fix 3 |
| readable snapshot needs no stdin approval | 1 | pure semantic (snapshot_read_permissions over read-only root) | 一致 after fix 3 |
| windows sandbox enablement by launch backend (native/executor/MXC) | 1 named, 3 instances | pure semantic (executor vs configured selection, legacy-check level) | 一致 after fix 3 |
| utf8_boundary complete/malformed | 2 | pure semantic | 一致 after fix 1 |
| streaming output bounds invalid bytes (Buffer<8>, quota 2) | 1 | mock IO (event sink seam for Session::send_event) | 一致 after fix 2 |

Blocked, frozen by cluster (not fake-pinned):
- async_watcher_tests remainder (6 named:
  steer_does_not_resume_one_shot_timeout,
  completed_output_preserves_bytes_before_subscription,
  streaming_output_preserves_multibyte_characters_across_
  chunks, streaming_output_finishes_on_close_without_
  waiting_for_grace, streaming_output_keeps_grace_as_
  fallback_without_close, exit_watcher_waits_for_late_
  network_denial_before_classifying_end): live Session,
  process driver, broadcast channels and paused-time grace
  timing; root/session supply.
- oneshot_tests dropping_a_published_one_shot_uses_normal_
  termination (1 named): live remote process cleanup
  channel; process supply.

Fixes (tools partition only, codex_unified_exec_process_
state.ml):
1. utf8_boundary held back malformed suffixes as if
   incomplete (e.g. [0xe0,0x80] returned 0, upstream batches
   it through as 2; surrogate/overlong sequences likewise).
   It now transcribes Rust std from_utf8 error semantics
   (valid_up_to/error_len, second-byte ranges rejecting
   overlongs, surrogates and >U+10FFFF) over the last three
   bytes exactly as async_watcher.rs.
2. The output-delta helper built frames first and applied
   emitter quota afterwards, so exhausted quota still
   advanced pending.  The upstream Buffer/Emitter shape now
   checks quota before building a frame (pending untouched
   when exhausted), empty frames consume no quota, and
   finish flushes only the incomplete suffix through the
   same gate.  The old helper remains for compatibility.
3. stdin approval was a fact-injected boolean model
   (callers supplied policy_matches_current etc.), so the
   upstream comparisons themselves were never exercised.
   TerminalPolicy capture/compare, TerminalPermissions
   for_launch/review_requirement/approval_reason (incl.
   retained-grants JSON, internal paths never in text),
   effective/merge permission profiles, windows selection
   (executor/configured/legacy-check) and snapshot_read_
   permissions are now transcribed as value bodies;
   environment/turn enter through seam records carrying
   exactly the fields upstream capture reads.

Wiring rechecked: review_requirement is the write_stdin
approval decision (empty/pipe-interrupt/feature-off gate and
NUL rejection wording pinned as probes); root/session
binding of ProcessEntry::stdin_approval remains registered,
not fake-wired.  The streaming buffer is the
start_streaming_output chunker; its session spawn/grace loop
stays with the blocked cluster above.

Resident negative probes added: denied reads reject even a
bypassed terminal whose filesystem context still matches;
internal grant paths absent from the reason while retained
agent grants appear as stable JSON; filesystem escalation
alone forces review with its authority text; controller-
proxy drift forces review; stdin gate empty/pipe-interrupt/
feature-off skip but tty interrupt is reviewed; exhausted
emitter quota builds no frame and incomplete scalars emit
nothing until completed; surrogate/overlong bytes batch
through while incomplete scalars are held.  Prior probes
unchanged.

Selftest: codex_stdin_approval_upstream_unit_test_selftest
57/57, codex_network_approval_upstream_unit_test_selftest
33/33, codex_exec_sandbox_upstream_unit_test_selftest
25/25, codex_shell_snapshot_upstream_unit_test_selftest
38/38, codex_shell_command_parse_upstream_unit_test_
selftest 93/93, codex_shell_command_upstream_unit_test_
selftest 102/102, codex_tools_upstream_unit_test_selftest
113/113, codex_apply_patch_upstream_unit_test_selftest
72/72, codex_tools_selftest 2204/2204, all dune -j 2 (own
build dir under .tmp-cache/ut11-tools).  ococ overlap: none
(opencode has no stdin-approval review, terminal permission
snapshots or output-delta quota surface to reuse);
registered only.

## Unit-test surface twelfth round (tools, 2026-12-27)

Denominator expands into codex-mcp/src/pagination_tests.rs
(all 9 named cases) and core/src/tools/hosted_spec_tests.rs
(both named cases): 11 named cases truly run in the new
codex_mcp_pagination_upstream_unit_test_selftest (27/27:
upstream assertions verbatim, plus resident probes and the
assert-step spot check below).  The tools unit-test registry
rises 655 -> 666 named cases, pinned 666/666 in this
denominator.  Still unregistered: core/src/tools remainder
(spec_plan, multi_agents, runtimes, registry/router, context
and other handler files), core/src/unified_exec remainder
(process, process_manager, mod, handlers/unified_exec),
codex-mcp remainder and other crates; async_watcher/oneshot
blocked clusters from round 11 unchanged.  Occurrence
caliber unchanged (frozen, equivalent-deduction residual
about 14,714; long tail registered, not cleared per
family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| collect all pages incl. empty cursor, request sequence | 1 | mock IO (fetch seam sees exactly the upstream cursor) | 一致 after fix 1 |
| repeated cursor (nonconsecutive), page/item/cursor bounds | 5 | mock IO, fail-open priority (bounds reject before another fetch) | 一致 after fix 1 |
| page failure forwarding | 1 | mock IO | 一致 after fix 1 |
| default 30s timeout, one deadline across timely pages | 2 | mock IO (paused-clock seam; fetch advances it by the upstream sleep) | 一致 after fix 1 |
| web search preserves configured options / absent when disabled | 2 | pure semantic | 一致 after fix 2 |

Blocked this round: none in the two files (skip count 0).
Wiring gaps registered, not fake-wired: binding_clients
resources/templates/tools-list callers and the spec_plan
hosted-spec caller still enter through host/root supply;
the production bodies below are what those callers must
bind (root-owned supply, same register as prior rounds).

Fixes (tools partition only):
1. FAIL-OPEN: collect_paginated existed only as verbatim
   text in body registries and assertion steps
   (codex_mcp_catalog_plugin_test_semantics); no production
   body enforced MAX_MCP_CATALOG_PAGES=100,
   MAX_MCP_CATALOG_ITEMS=2,048 (codex-apps 8,192),
   MAX_MCP_PAGINATION_CURSOR_BYTES=65,536, repeated-cursor
   rejection or the single overall timeout (default 30s),
   so a hostile/buggy MCP server could page a catalog
   without bound.  New codex_mcp_pagination.ml transcribes
   pagination.rs semantic 1:1: page limit checked before
   fetching another page, item bound cumulative across
   pages (saturating), oversized/repeated cursor rejected
   before following it, page errors forwarded verbatim,
   deadline measured once across all pages and beating a
   late page result/error, Rust Duration Debug wording.
2. create_web_search_tool had no production body (only
   the spec_plan hosted gate): Disabled/None absence,
   Cached external=false, Indexed external+indexed=true,
   Live external=true, text-and-image content types and
   config filters/location/context-size conversion were
   unpinned.  Transcribed into codex_tool_spec.ml.

Equivalent-deduction spot check (assert family first, per
user direction): all 26 *_test_semantics.ml assertion-step
bodies are present in the tools dune module list and
referenced from codex_tools_selftest (reachable, not dead
registries); 6,325 assert/assert_eq/assert_ne/
assert_matches/assert_snapshot steps counted in-tree;
sampled step text verified verbatim upstream (goal
accounting Assert_eq "28, recorded.turn_delta" against
ext/goal/tests/accounting.rs) and pinned reachable in the
new selftest.  No broken wiring found, so no deduction
rule tightening this round; the about-180 unclassified
bucket and 30-60 assert residual stay registered as-is.

Resident negative probes added: exactly-at-limit item/
cursor/page bounds pass while one past rejects (upstream
cases); consecutive repeated cursor rejected; mid-stream
page failure delivers no partial catalog; deadline beats
a late page error; codex-apps 8,192 limit wording;
Duration Debug sub-second shapes; web search absent for
mode None, Cached grants no external access and no
content types without config, Indexed marks indexed
access.  Prior probes unchanged.

Selftest: codex_mcp_pagination_upstream_unit_test_selftest
27/27, codex_stdin_approval_upstream_unit_test_selftest
57/57, codex_network_approval_upstream_unit_test_selftest
33/33, codex_exec_sandbox_upstream_unit_test_selftest
25/25, codex_shell_snapshot_upstream_unit_test_selftest
38/38, codex_shell_command_parse_upstream_unit_test_
selftest 93/93, codex_shell_command_upstream_unit_test_
selftest 102/102, codex_tools_upstream_unit_test_selftest
113/113, codex_apply_patch_upstream_unit_test_selftest
72/72, codex_tools_selftest 2204/2204 (one watch_missing
load flake on the parallel first run, clean rerun, same
known flake as round 15), all dune -j 2 (own build dir
under .tmp-cache/ut12-tools).  ococ overlap: none
(opencode has no MCP catalog pagination bounds or hosted
web-search spec surface to reuse); registered only.

## Unit-test surface thirteenth round (tools, 2026-12-27)

Denominator expands into core/src/tools/router_tests.rs
(all 11 named cases): truly run in the new
codex_tool_router_upstream_unit_test_selftest (71/71:
upstream assertions verbatim, plus resident probes).
The tools unit-test registry rises 666 -> 677 named
cases, pinned 677/677 in this denominator.  Still
unregistered: core/src/tools remainder (spec_plan,
multi_agents, runtimes, registry, context and other
handler files), core/src/unified_exec remainder
(process, process_manager, mod, handlers/unified_exec),
codex-mcp remainder and other crates; async_watcher/
oneshot blocked clusters unchanged.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| native evidence only for reviewed mav2 mutating tools | 1 | pure semantic (guardian flag + namespace matrix) | 一致 after fix 1 |
| plaintext log payload redaction | 1 | pure semantic, fail-open priority (secret in log) | 一致 |
| parallel exact-name, namespaced lookalike, handler data, no-handler | 3 | pure semantic, fail-open priority (parallel admission) | 一致 after fix 1 |
| build namespace / custom namespace / default normalization / mcp-resource switch | 4 | pure semantic, fail-open priority (name resolution) | 一致 after fix 1+2 |
| deferred dynamic specs filtered, deferred namespaces | 1 | pure semantic | 一致 after fix 3 |
| extension executor visible and dispatchable | 1 | mock IO (history seam) | 一致 after fix 3 |

Blocked this round: none (skip count 0).  Session/turn
construction is a seam: each case builds exactly the
registry the upstream test router holds for the tools
under test; the MCP encrypted-argument schema predicate
and extension conversation history are supplied values.
Arc pointer identity of model_visible_specs is not
observable in OCaml; value stability across calls is
pinned instead, registered here.

Fixes (tools partition only):
1. FAIL-OPEN: build_tool_call existed only as an outcome
   kind table plus unconnected resolve/retain helpers in
   codex_tool_router_turn_pipeline; no production body
   built the call, so alternate-namespace resolution,
   trusted gating and native-evidence retention were
   unpinned dead code.  New build_tool_call entity
   transcribes router.rs semantic 1:1 (function always
   builds, alternate wins only unregistered-primary +
   trusted-alternate, native retained only registered
   review-required or MCP-encrypted, custom never
   alternate-retries, client tool-search parse failure
   wording), plus multi_agent_v2_native_review
   (spawn/send/followup/interrupt/stop reviewed when
   guardian native history enabled; wait/list never)
   and router_tool_supports_parallel over the registry.
2. FAIL-OPEN: assembly resolve_tool_name (the actual
   dispatch caller) accepted an alternate-namespace
   registration without the upstream is_trusted gate, so
   an external tool registered as
   message_user.request_user_input could capture a
   default-namespace call.  Alternate now requires a
   trusted registration, matching router.rs.
3. Dynamic and extension registration had no production
   bodies: defer_loading never became Deferred exposure
   (deferred dynamic tools would advertise immediately)
   and extension executors had no external-registration
   path.  dynamic_tool_runtime transcribes
   handlers/dynamic.rs (Deferred/Direct, marker cleared
   from spec, blank namespace description defaulted,
   parallel true), append_dynamic_tool_runtimes and
   append_extension_tool_runtime register external
   (first wins, duplicate refused).

Resident negative probes added: untrusted alternate not
resolved in both build and assembly paths; trusted
alternate resolves and registered primary wins; custom
call never alternate-retries; tool-search non-client /
missing call-id / other item build nothing and parse
failure wording; MCP-encrypted native retention requires
registration; plaintext direct source needs collaboration
namespace plus empty encrypted args (non-empty, absent
and other-namespace are Direct); dynamic deferred marker
cleared with default namespace description; duplicate
extension registration refused.  Prior probes unchanged.

Selftest: codex_tool_router_upstream_unit_test_selftest
71/71, codex_mcp_pagination_upstream_unit_test_selftest
27/27, codex_stdin_approval_upstream_unit_test_selftest
57/57, codex_network_approval_upstream_unit_test_selftest
33/33, codex_exec_sandbox_upstream_unit_test_selftest
25/25, codex_shell_snapshot_upstream_unit_test_selftest
38/38, codex_shell_command_parse_upstream_unit_test_
selftest 93/93, codex_shell_command_upstream_unit_test_
selftest 102/102, codex_tools_upstream_unit_test_selftest
113/113, codex_apply_patch_upstream_unit_test_selftest
72/72, codex_tools_selftest 2204/2204, all dune -j 2
(own build dir under .tmp-cache/ut13-tools-build).
ococ overlap: none (opencode has no tool-router
namespace resolution, native-review retention or
deferred dynamic-tool surface to reuse); registered
only.

## Unit-test surface fourteenth round (tools, 2026-12-27)

Denominator expands into core/src/tools/registry_tests.rs
identity / reserved-name / readiness / hook-payload
clusters: 16 named cases counting test_case expansions,
truly run in the new
codex_tool_registry_upstream_unit_test_selftest (86/86:
upstream assertions verbatim, plus resident probes).
The tools unit-test registry rises 677 -> 693 named
cases, pinned 693/693 in this denominator.  Still
unregistered in registry_tests.rs (14 expansions,
blocked below), core/src/tools remainder (spec_plan,
multi_agents, runtimes, context and other handler
files), core/src/unified_exec remainder, codex-mcp
remainder and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| default-namespace normalization, alias collisions, external winners + synthetic order, identical names across namespaces | 4 | pure semantic, fail-open priority (name capture) | 一致 |
| reserved exec/shell external rejection, reserved collision recording | 2 | pure semantic, fail-open priority (reserved capture) | 一致 |
| external async-send lookalike records no delivery | 1 | pure semantic, fail-open priority (delivery spoof) | 一致 after fix 2 |
| readiness selects exact tool, registry-owned exposure | 1 | mock IO (readiness wait seam) | 一致 after fix 2 |
| function hook payloads + rewrites (4 cases), empty-args object, spawn_agent alias, code-mode wait none, write_stdin pre none | 8 | pure semantic, fail-open priority (hook bypass) | 一致 after fix 1 |

Blocked this round (14 expansions, frozen by cluster,
not fake-pinned): hook_updates_use_validated_payload_
bytes_for_freshness (live hook engine + session/config
stack), post_tool_use_feedback_output token-limit (2) /
mcp audio producer limit (2) / code-mode typed /
mcp metadata (2) (AnyToolResult response-envelope
surface in context/protocol partitions),
dispatch_uses_canonical_tool_names_for_lifecycle_
contributors (live session + extension registry),
intercepted_patch_hook_cancellation_reports_execution_
outcome (5, async hook cancellation ordering).

Fixes (tools partition only):
1. FAIL-OPEN: assembly dispatch hooks fired Pre/Post
   ToolUse only for exec_command; every other function
   tool (plan, goals, view_image, request tools, dynamic
   and extension tools) silently bypassed configured
   hooks, so a blocking or rewriting hook never ran.
   codex_registry now carries the production bodies
   (HookToolName with matcher aliases,
   function_hook_tool_name, default pre/post payloads,
   with_updated_hook_input, per-runtime payload
   overrides) and assembly dispatch consumes them:
   generic function tools expose pre payloads (block
   stops the call, updated input rewrites arguments),
   successful results expose post payloads, MCP
   runtimes keep their own mcp__ hook path, and the
   write_stdin runtime sets the upstream pre override
   (no second pre hook for session transport).
2. Runtime/call-state surfaces the tests observe did
   not exist: wait_until_ready (default none, exact-tool
   selection), tool_exposure as an option, and
   ToolCallState delivered_assistant_message (set only
   by confirmed async-send capture, first wins; dispatch
   itself never records, so an external lookalike
   records no delivery).

Resident negative probes added: moved-namespace bare
hook names only inside their own namespace (request /
mcp-resource / goal / spawn_agent flat elsewhere, no
alias leak); custom payloads and failed results expose
no hook payload; unparseable arguments become a JSON
string hook input; delivered message first-wins;
missing-tool exposure/parallel/remove are none; hidden
exposure forces parallel false.  Prior probes unchanged.

Selftest: codex_tool_registry_upstream_unit_test_
selftest 86/86, codex_tool_router_upstream_unit_test_
selftest 71/71, codex_mcp_pagination_upstream_unit_
test_selftest 27/27, codex_stdin_approval_upstream_
unit_test_selftest 57/57, codex_network_approval_
upstream_unit_test_selftest 33/33, codex_exec_sandbox_
upstream_unit_test_selftest 25/25, codex_shell_
snapshot_upstream_unit_test_selftest 38/38, codex_
shell_command_parse_upstream_unit_test_selftest 93/93,
codex_shell_command_upstream_unit_test_selftest
102/102, codex_tools_upstream_unit_test_selftest
113/113, codex_apply_patch_upstream_unit_test_
selftest 72/72, codex_tools_selftest 2204/2204, all
dune -j 2 (own build dir under .tmp-cache/ut14-tools-
build).  ococ overlap: none (opencode has no codex
tool-registry reserved-name, hook-payload or readiness
surface to reuse); registered only.

## Unit-test surface fifteenth round (tools, 2026-12-27)

Denominator expands into core/src/tools/approvals_tests.rs
resolution / network-hook-cwd clusters (5 named cases),
handlers/permission_preapproval_tests.rs (3) and
core/src/tools/user_messaging_tests.rs (6 expansions):
14 newly pinned, truly run in the new
codex_approvals_upstream_unit_test_selftest (33/33:
upstream assertions verbatim, plus resident probes).
The tools unit-test registry rises 693 -> 707 named
cases, pinned 707/707 in this denominator.  Still
unregistered: core/src/tools remainder (spec_plan,
multi_agents, runtimes, context and other handler
files), core/src/unified_exec remainder, codex-mcp
remainder and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| denied network amendment, mcp amendment error, abort, timeout instructions | 4 | pure semantic, fail-open priority (approval outcome) | 一致 |
| network hook cwd local-only override (5 rows) | 1 | pure semantic, fail-open priority (remote path as hook cwd) | 一致 |
| preapproval reordered replay, fresh access beneath deny, materialization fail-closed | 3 | pure semantic, fail-open priority (preapproved grant widening) | 一致 after fix 1 |
| undelivered/unrelated no evidence (4), first confirmed rewritten kept fixed/elastic (2) | 6 | pure semantic, fail-open priority (delivery evidence spoof) | 一致 after fix 2 |

Blocked this round (3 expansions, frozen, not
fake-pinned): non_utf8_cwd_preserves_approval_routing
(2, live session + extension approval contributor +
event channel) and explicit_mcp_reviewer_override_
takes_precedence_over_action_context (live session
elicitation routing).  Wiring gaps registered, not
fake-connected (root/host): capture_delivery has no
assembly caller yet (dispatch carries no call_state or
guardian budgeting; the delivered-message consumer is
root guardian state), and preapproved_permission_
profile's handler caller sits behind the host
Handler_permissions seam.  Built-in async-send parsing
and code-mode delivery recording enter capture_delivery
as seams (handler parser above the registry module;
session recording is root-owned).

Fixes (tools partition only):
1. FAIL-OPEN: preapproved_permission_profile had no
   production body, so nothing decided whether an
   effective profile was already granted; a caller
   approximating it could replay a widened grant.
   Transcribed handlers/mod.rs semantic 1:1 into
   codex_request_permissions.ml over the existing
   merge/materialize bodies (tmpdir/project-roots
   context guard, materialize-both-or-fail-closed,
   network equality, entry-set + glob-depth equality,
   granted profile returned verbatim).
2. FAIL-OPEN: capture_delivery / delivered_mcp_message
   had no production bodies (only the call-state slot),
   so confirmed-delivery evidence was unpinned dead
   state.  Transcribed user_messaging.rs into
   codex_registry.ml (failed result records nothing,
   trusted-only builtin predicate, four codex_apps
   hook-name spellings, blank text no delivery,
   fixed-budget guardian truncation at 900 tokens with
   XML marker, elastic verbatim, first wins).

Resident negative probes added: network-deny wording
by hook/guardian source; approved passes through;
Denied None defaults; remote exec hook cwd dropped;
network widening and tmpdir-without-context never
preapprove; flat user-messaging spellings capture;
untrusted builtin lookalike and other-namespace
builtin never qualify; no post payload no evidence.
Prior probes unchanged.

Selftest: codex_approvals_upstream_unit_test_selftest
33/33, codex_tool_registry_upstream_unit_test_
selftest 86/86, codex_tool_router_upstream_unit_test_
selftest 71/71, codex_mcp_pagination_upstream_unit_
test_selftest 27/27, codex_stdin_approval_upstream_
unit_test_selftest 57/57, codex_network_approval_
upstream_unit_test_selftest 33/33, codex_exec_sandbox_
upstream_unit_test_selftest 25/25, codex_shell_
snapshot_upstream_unit_test_selftest 38/38, codex_
shell_command_parse_upstream_unit_test_selftest 93/93,
codex_shell_command_upstream_unit_test_selftest
102/102, codex_tools_upstream_unit_test_selftest
113/113, codex_apply_patch_upstream_unit_test_
selftest 72/72, codex_tools_selftest 2204/2204, all
dune -j 2 (own build dir under .tmp-cache/ut15-tools-
build).  ococ overlap: none (opencode has no codex
approval-resolution, permission-preapproval or
user-messaging delivery-evidence surface to reuse);
registered only.

## Unit-test surface sixteenth round (tools, 2026-12-27)

Denominator expands into core/src/tools/runtimes/
mod_tests.rs (27 of 35 named cases, 28 expansions) and
the inline prepare_powershell_command_tests in
runtimes/mod.rs (8 named, 13 expansions): 35 newly
pinned named cases (41 expansions), truly run in the
new codex_runtime_snapshot_upstream_unit_test_selftest
(77/77: upstream assertions verbatim, rewritten shell
commands really executed, plus resident probes).  The
tools unit-test registry rises 707 -> 742 named cases,
pinned 742/742 in this denominator.  Occurrence
caliber unchanged (frozen, equivalent-deduction
residual about 14,714; long tail registered, not
cleared per family).  This round resumes a predecessor
interrupted by restart drain; its in-flight changes
were salvaged, verified against upstream, and
completed, not discarded.

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| explicit escalation env: user CA kept, user proxy kept without marker | 2 | pure semantic, fail-open priority (managed env leak into escalated exec) | 一致 after fix 1 |
| RuntimePathPrepends record / drop empty / ignore empty | 3 | pure semantic | 一致 after fix 2 |
| maybe_wrap bootstrap shapes, quote escaping, trailing args, brokered zsh reuse | 6 | pure semantic | 一致 |
| maybe_wrap executed restores: overrides, metadata, profile, absent metadata (2), apply-patch state, metrics env, proxy env, user proxy inactive, live env, snapshot/explicit/package PATH, argv secrecy, unset override | 15 expansions | mock IO (temp snapshot, real shell execution), fail-open priority (stale proxy/credential resurrection, secret in argv) | 一致 after fix 1 |
| brokered credential exports stop on readonly real credential | 1 | mock IO (real bash), fail-open priority (real credential leak) | 一致 |
| prepare_powershell: -NoProfile insert/preserve, restricted-token/unsandboxed/non-powershell alone, local fallback, remote keeps store path | 13 expansions | pure semantic, fail-open priority (profile load in sandbox account, remote path rewrite) | 一致 after fix 2 |

Blocked this round (8 named, frozen, not fake-pinned):
capture_reports_proxy_setup_errors_for_the_requested_
environment, capture_preserves_the_proxy_environment_
bound_by_build_exec_request, explicit_escalation_
prepares_exec_without_managed_network,
snapshot_wrapper_preserves_readonly_dummy_credentials
and snapshot_wrapper_replays_dummy_and_preserves_
unbrokered_credentials (live NetworkProxy / sandbox
attempt stack, class C), and the three maybe_wrap_
shell_lc_with_snapshot_*_git_ssh_command cases
(cfg macos, class C; the macOS GIT_SSH_COMMAND marker
export blocks are not transcribed, non-macOS upstream
is empty and pinned).  Wiring gaps registered, not
fake-connected (root/host): Runtimes.maybe_wrap_shell_
lc_with_snapshot, exec_env_for_sandbox_permissions,
prepare_brokered_shell_snapshot_env and prepare_
powershell_command_for_windows_sandbox have no
assembly/root caller in occx yet (only selftests);
brokered_credential_env_keys stays a provider-registry
seam; managed_ca_dir resolution from CODEX_HOME and
fallback PowerShell discovery are host seams.

Fixes (tools partition only):
1. FAIL-OPEN: PROXY_ENV_KEYS / CUSTOM_CA_ENV_KEYS /
   strip_managed_proxy_env / brokered marker+value key
   derivation were caller seams in Runtimes, so a caller
   passing empty key lists silently dropped proxy-env
   restore after snapshot and managed-env stripping on
   escalation (dummy credentials and managed proxy
   settings could leak into an escalated command).
   New codex_network_proxy_env.ml transcribes network-
   proxy proxy.rs / certs.rs / credential_broker
   environment.rs semantic 1:1 and Runtimes consumes
   it; platform cfg arms are parameters.
2. RuntimePathPrepends / prepend_path_entry /
   apply_package_path_prepend and prepare_powershell_
   command_for_windows_sandbox_with_fallback were
   caller seams; real bodies transcribed from
   runtimes/mod.rs (empty PATH entry never adds cwd,
   re-prepend dedupes to front, -NoProfile only for
   elevated, remote discovery never runs).
3. is_managed_mitm_ca_trust_bundle_path in the salvaged
   transcription checked only the bundle filename; 
   upstream also reads the file and requires its
   SHA-256 to equal the name hash.  Restored, so a
   same-named user CA file or a missing path is never
   stripped from an escalated environment.

Resident negative probes added: windows/no-snapshot/
missing-snapshot/short-command/non-login-unbrokered
wrap no-ops, brokered non-login wraps; escalation
strips managed proxy + marked dummy only under the
marker, default/additional permissions keep managed
env, unparseable marker and rotated credential never
strip a real credential, managed CA bundle stripped
only on content-hash match (forged/missing/unresolved
kept); prepare_brokered gates and copy/mark/park
(incl. empty dummy records no marker); runtime
prepend re-prepend dedupes; PowerShell empty command,
lowercase -noprofile and unknown shell alone; invalid
override names never reach argv; real proxy/CA key
lists wired (windows ports key windows-only).  Prior
probes unchanged.  One salvaged probe expectation
(empty-dummy unset marker) contradicted upstream
marker derivation and was corrected to upstream; no
upstream assertion was edited.

Selftest: codex_runtime_snapshot_upstream_unit_test_
selftest 77/77, codex_approvals_upstream_unit_test_
selftest 33/33, codex_tool_registry_upstream_unit_
test_selftest 86/86, codex_tool_router_upstream_unit_
test_selftest 71/71, codex_mcp_pagination_upstream_
unit_test_selftest 27/27, codex_stdin_approval_
upstream_unit_test_selftest 57/57, codex_network_
approval_upstream_unit_test_selftest 33/33, codex_
exec_sandbox_upstream_unit_test_selftest 25/25,
codex_shell_snapshot_upstream_unit_test_selftest
38/38, codex_shell_command_parse_upstream_unit_test_
selftest 93/93, codex_shell_command_upstream_unit_
test_selftest 102/102, codex_tools_upstream_unit_
test_selftest 113/113, codex_apply_patch_upstream_
unit_test_selftest 72/72, codex_tools_selftest
2204/2204, all dune -j 2 (own build dir under
.tmp-cache/ut16-tools-build).  ococ overlap: shell
snapshot capture/replay (lib/web_shell_snapshot.ml,
lib/snapshot.ml) registered only; no replacement,
proxy/brokered-credential env semantics have no ococ
counterpart.

## Unit-test surface seventeenth round (tools, 2026-12-27)

Denominator expands into core/src/tools/context_tests.rs
(all 16 named cases, 17 expansions): truly run in the
new codex_tool_output_context_upstream_unit_test_
selftest (28/28: upstream assertions verbatim plus
resident probes).  The tools unit-test registry rises
742 -> 758 named cases, pinned 758/758 in this
denominator.  Still unregistered: spec_plan (84),
multi_agents and other handler files, codex-mcp
remainder and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| custom/function payload roundtrip, custom content items, log preview | 4 | pure semantic | 一致 after fix 2 |
| MCP code-mode private _meta omission (incl. byte/token expansions) | 3 expansions | pure semantic, fail-open priority (private metadata leak) | 一致 |
| MCP wall time, large/mixed truncation, duplicate-JSON exclusion, link origin, content items preserved | 6 | pure semantic, fail-open priority (unbounded history output) | 一致 after fix 1 |
| tool_search payload roundtrip | 1 | pure semantic | 一致 after fix 2 |
| exec truncated format, metadata budget reserve (byte/token), omission metadata | 3 | pure semantic, fail-open priority (budget double-truncation) | 一致 |

Blocked this round: none.  Wiring gaps registered, not
fake-connected (root/host): the prepared MCP call's
output_token_limit override of truncation_policy
(handlers/mcp.rs) has no supply seam yet -- the
assembly host supplies the model_info policy (default
Bytes 10_000) only; the audio decoded-duration probe
cache behind estimate_tool_audio_tokens is a host seam,
so the truncation charge uses the encoded-size
fallback; Codex_tool_output_context has no assembly
caller yet (registry dispatch still carries the
text/content-items shape), so its shapes are pinned
production bodies awaiting the AnyToolResult wiring.

Fixes (tools partition only):
1. FAIL-OPEN: McpToolOutput had no truncation_policy
   and response_payload neither sanitized original
   image detail nor truncated, so oversized MCP output
   reached history/model unbounded and original detail
   reached models that cannot request it.  Field added
   (required, no default), response_payload now runs
   sanitize_original_image_detail then
   truncate_function_output_payload at
   with_serialization_allowance(policy) (mixed items
   via the new payload-carrying
   truncate_measured_items_gen in
   codex_utils_text_body.ml, so image/audio references
   survive truncation), fallback_token_limit_override
   transcribed, host/assembly wiring supplied, and the
   assembly passes can_request_original_image_detail
   through instead of hardcoding false.
2. Function/ApplyPatch/Aborted/ToolSearch/Exec output
   shapes and function_tool_response had no production
   body; transcribed context.rs semantic 1:1 into
   codex_tool_output_context.ml over Codex_exec
   rendering (lone-text body collapse, custom vs
   function vs tool_search items, aborted shapes,
   apply_patch empty code-mode result, exec code-mode
   field skipping and post-tool-use gates).
3. content_items_to_text kept blank segments and
   returned Some "" for empty; upstream drops blanks
   and is None when no segment remains.  resource_link
   retention required a string uri; upstream gates only
   on a string origin_call_id and copies uri verbatim.

Resident negative probes added: original detail
sanitized unless supported; oversized audio omitted
with notice; blank content derives no text and
success defaults true; resource_link origin gate and
non-string uri verbatim; aborted tool_search/by_user
shapes; apply_patch code-mode empty; exec code-mode
absent-field skipping and post gates; fallback token
override allowance.  Prior probes unchanged.

Selftest: codex_tool_output_context_upstream_unit_
test_selftest 28/28, codex_runtime_snapshot_upstream_
unit_test_selftest 77/77, codex_approvals_upstream_
unit_test_selftest 33/33, codex_tool_registry_
upstream_unit_test_selftest 86/86, codex_tool_router_
upstream_unit_test_selftest 71/71, codex_mcp_
pagination_upstream_unit_test_selftest 27/27,
codex_stdin_approval_upstream_unit_test_selftest
57/57, codex_network_approval_upstream_unit_test_
selftest 33/33, codex_exec_sandbox_upstream_unit_
test_selftest 25/25, codex_shell_snapshot_upstream_
unit_test_selftest 38/38, codex_shell_command_parse_
upstream_unit_test_selftest 93/93, codex_shell_
command_upstream_unit_test_selftest 102/102,
codex_tools_upstream_unit_test_selftest 113/113,
codex_apply_patch_upstream_unit_test_selftest 72/72,
codex_tools_selftest 2204/2204, all dune -j 2 (own
build dir under .tmp-cache/ut17-tools-build).  ococ
overlap: none (opencode tool-result shapes differ);
registered only.

## Unit-test surface eighteenth round (tools, 2026-12-27)

Denominator expands into
core/src/tools/handlers/mcp_resource_tests.rs (all 10
named cases) and mcp_resource_spec_tests.rs (all 3 named
cases): truly run in the new
codex_mcp_resource_upstream_unit_test_selftest (20/20:
upstream assertions verbatim plus resident probes).  The
tools unit-test registry rises 758 -> 771 named cases,
pinned 771/771 in this denominator.  Still unregistered:
spec_plan (84), multi_agents and other handler files,
codex-mcp remainder and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| ResourceWithServer/template serialization, Legacy hides scoped env | 2 | pure semantic | 一致 after fix 2 |
| list payload single-server cursor, all-servers sort, templates sort + deferred env-qualified | 3 | pure semantic | 一致 after fix 2/3 |
| call_tool_result_from_content, parse_arguments, list args normalization | 3 | pure semantic, fail-open priority (argument widening) | 一致 after fix 4 |
| serialize_function_output small preserved + read payload capped, full kept for post/code-mode | 2 | pure semantic, fail-open priority (unbounded model output) | 一致 after fix 1 |
| list/templates/read spec exact shape (mcp_utils namespace) | 3 | pure semantic | 一致 |

Blocked this round: none.  Wiring gaps registered, not
fake-connected (root/host): deferred (not-yet-started)
servers have no assembly catalog, so aggregate payloads
carry no deferredServers from the assembly path;
orchestrator.mcp.enabled has no host supply (false,
fail-closed, codex_apps excluded from named and now
aggregate access); catalog ToolMessage overrides
(messages) are not supplied to the spec constructors
(messages=None is the identity upstream).

Fixes (tools partition only):
1. FAIL-OPEN: the assembly resource host truncate seam
   was the identity function, so oversized MCP resource
   payloads reached the model unbounded, and the
   completed event carried the full payload.  The seam is
   replaced by a required truncation_policy wired from
   host.mcp_truncation_policy; run_resource_operation now
   goes through serialize_function_output
   (truncate_text at with_serialization_allowance(policy),
   bounded success Some true), the event content is the
   bounded text, and the full text survives only in the
   code-mode/post-tool-use return.
2. ResourceWithServer / ListResourcesPayload /
   ListResourceTemplatesPayload / ReadResourcePayload /
   DeferredResourceServer had no production constructors
   (assembly hand-built JSON, aggregate order was
   connection order); transcribed mcp_resource.rs +
   McpServerKey Ord + exposure into
   codex_mcp_resource_payload.ml, assembly list paths now
   use from_single_server / from_all_servers.
3. Single-server resource-templates payload serialized
   under the resources field name; now resourceTemplates.
   Aggregate list included codex_apps resources even with
   orchestrator.mcp.enabled off (named access was gated,
   aggregate was not); now filtered by
   model_can_access_mcp_server as upstream
   list_all_resources does.
4. Argument parsing silently dropped non-string
   server/cursor/uri fields to None, so a numeric server
   widened into an aggregate list and a numeric uri read
   as missing; now serde field typing with invalid-type
   wording, non-object arguments rejected, null Option
   fields accepted as None.

Resident negative probes added: numeric server rejected
with serde wording; non-object list args rejected; blank
server normalizes to aggregate; missing uri wording;
invalid JSON rejected; same-name unscoped-before-scoped
sorting with environment_id carried; run_resource_operation
bounds both model text and completed-event text while the
full payload stays in the second return.  Prior probes
unchanged.

Selftest: codex_mcp_resource_upstream_unit_test_selftest
20/20, codex_tool_output_context_upstream_unit_test_
selftest 28/28, codex_mcp_pagination_upstream_unit_test_
selftest 27/27, codex_tool_registry_upstream_unit_test_
selftest 86/86, codex_tool_router_upstream_unit_test_
selftest 71/71, codex_tools_upstream_unit_test_selftest
113/113, codex_apply_patch_upstream_unit_test_selftest
72/72, codex_shell_command_upstream_unit_test_selftest
102/102, codex_shell_command_parse_upstream_unit_test_
selftest 93/93, codex_exec_sandbox_upstream_unit_test_
selftest 25/25, codex_network_approval_upstream_unit_
test_selftest 33/33, codex_shell_snapshot_upstream_unit_
test_selftest 38/38, codex_stdin_approval_upstream_unit_
test_selftest 57/57, codex_approvals_upstream_unit_test_
selftest 33/33, codex_runtime_snapshot_upstream_unit_
test_selftest 77/77, codex_tools_selftest 2204/2204, all
dune -j 2 (own build dir under .tmp-cache/ut18-tools-build).
ococ overlap: none (opencode has no MCP resource listing
payload); registered only.

## Unit-test surface nineteenth round (tools, 2026-12-27)

Denominator expands into the tool-spec test files:
core/src/tools/handlers/shell_spec_tests.rs (all 4 named
cases), request_user_input_spec_tests.rs (all 5),
apply_patch_spec_tests.rs (all 2) and
test_sync_spec_tests.rs (the 1 named case): truly run in
the new codex_tool_spec_upstream_unit_test_selftest
(22/22: upstream assertions verbatim plus resident
probes).  The tools unit-test registry rises 771 -> 783
named cases, pinned 783/783 in this denominator.  Still
unregistered: spec_plan (84), multi_agents and other
handler files, codex-mcp remainder and other crates.
Occurrence caliber unchanged (frozen,
equivalent-deduction residual about 14,714; long tail
registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| exec_command/write_stdin exact spec, login description by reported shell, request_permissions full permission schema | 4 | pure semantic | 一致 |
| request_user_input questions schema, normalize sets is_other / rejects missing options, unavailable message + description by available modes | 5 | pure semantic, fail-open priority (mode gating) | 一致 |
| apply_patch freeform exact spec, environment_id grammar when requested | 2 | pure semantic | 一致 |
| test_sync exact spec | 1 | pure semantic | 一致 after fix 1 |

Blocked this round: none.  Wiring gaps registered, not
fake-connected (assembly/host): exec options always
carry environment_id_description=None and apply_patch
always include_environment_id=false, so the
multi-environment spec variants pinned here are not yet
reachable from the assembly; create_test_sync_tool has
no assembly handler caller (upstream registers
TestSyncHandler only when test_sync_tool is listed).

Fixes (tools partition only):
1. create_test_sync_tool advertised an empty parameter
   object; transcribed test_sync_spec.rs in full --
   barrier object (id/participants required, timeout_ms,
   additionalProperties false), sleep_before_ms,
   sleep_after_ms, wait_for_git_enrichment -- so the
   schema no longer rejects every argument the handler
   parses.
2. spec_plan executor environment descriptions were
   placeholder strings ("environment_id" /
   "environment_id (legacy)"); replaced with the upstream
   ENVIRONMENT_ID_DESCRIPTION /
   LEGACY_ENVIRONMENT_ID_DESCRIPTION texts so wiring them
   through cannot leak placeholders to the model.

Resident negative probes added: approval parameters gate
with_additional_permissions + additional_permissions on
exec_permission_approvals_enabled (enum order pinned);
windows guidance/yield description branches; code-mode
max_output_tokens description on both shell tools;
environment_id property only with a description; legacy
request_permissions targeting wording; spec_plan
environment descriptions are the upstream strings;
normalize rejects empty options and sets is_other on
every question; no-modes description/unavailable stay
fail-closed; apply_patch grammar without environment_id
carries no environment line.  Prior probes unchanged.

Selftest: codex_tool_spec_upstream_unit_test_selftest
22/22, codex_mcp_resource_upstream_unit_test_selftest
20/20, codex_tool_output_context_upstream_unit_test_
selftest 28/28, codex_runtime_snapshot_upstream_unit_
test_selftest 77/77, codex_approvals_upstream_unit_test_
selftest 33/33, codex_tool_registry_upstream_unit_test_
selftest 86/86, codex_tool_router_upstream_unit_test_
selftest 71/71, codex_mcp_pagination_upstream_unit_test_
selftest 27/27, codex_stdin_approval_upstream_unit_test_
selftest 57/57, codex_network_approval_upstream_unit_
test_selftest 33/33, codex_exec_sandbox_upstream_unit_
test_selftest 25/25, codex_shell_snapshot_upstream_unit_
test_selftest 38/38, codex_shell_command_parse_upstream_
unit_test_selftest 93/93, codex_shell_command_upstream_
unit_test_selftest 102/102, codex_tools_upstream_unit_
test_selftest 113/113, codex_apply_patch_upstream_unit_
test_selftest 72/72, codex_tools_selftest 2204/2204, all
dune -j 2 (own build dir under .tmp-cache/tools-ut19).
ococ overlap: none (opencode tool specs differ);
registered only.

## Unit-test surface twentieth round (tools, 2026-12-27)

Denominator expands into the multi-agent spec tests:
core/src/tools/handlers/multi_agents_spec_tests.rs (all
10 named cases, 11 expansions; keeps_model_controls is a
test_case pair): truly run in the new
codex_multi_agent_spec_upstream_unit_test_selftest
(107/107: upstream assertions verbatim plus resident
probes).  The tools unit-test registry rises 783 -> 793
named cases, pinned 793/793 in this denominator.  Still
unregistered: spec_plan (84), multi_agents handler files,
codex-mcp remainder and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| spawn v2 task_name/message encrypted, fork_turns, model/reasoning/service_tier gating, output required | 1 | pure semantic, fail-open priority (override exposure) | 一致 after fixes |
| catalog description override preserves guidance + usage hint, only description differs | 1 | pure semantic | 一致 after fixes |
| spawn v1 namespace, legacy fork_context, agent_type schema, unencrypted message | 1 | pure semantic | 一致 after fixes |
| keeps model controls when spawn metadata hidden (inline/context catalog) | 1 (2 expansions) | pure semantic, fail-open priority | 一致 after fixes |
| hides model controls without override exposure | 1 | pure semantic, fail-open priority | 一致 after fixes |
| send_message / followup_task target+encrypted message, no output schema | 2 | pure semantic | 一致 after fixes |
| wait v2 timeout-only, summary output | 1 | pure semantic | 一致 after fixes |
| list_agents path_prefix, agent fields, interrupted status enum | 2 | pure semantic | 一致 after fixes |

Blocked this round: none (skip count 0).  Wiring gaps
registered, not fake-connected (assembly/host): assembly
supplies default_spawn_agent_tool_options and
description_override None, so turn-context
expose_spawn_agent_model_overrides, available_models,
agent_type_description, usage hint and catalog
description are not threaded; default is fail-closed
(no model/reasoning/service_tier advertised).

Fixes (tools partition only), root cluster: the
multi-agent spec module was a stale partial
transcription of multi_agents_spec.rs.
1. FAIL-OPEN: create_spawn_agent_tool_v2 always
   advertised model/reasoning_effort (and never
   service_tier), ignoring override exposure and
   hide_agent_type_model_reasoning; options now carry
   available_models, expose_spawn_agent_model_overrides,
   multi_agent_version and hide_model_catalog_in_context
   with upstream defaults, and property removal follows
   upstream order (agent_type, model/reasoning, then
   service_tier only when overrides are exposed).
2. message lacked encrypted=true on v2 spawn,
   send_message and followup_task; target/message
   descriptions were placeholder-grade.  All sibling
   specs (send_input, resume, wait v1/v2, list, close,
   interrupt, stop) now carry upstream descriptions,
   parameters (wait v1 required targets, number
   timeout_ms) and output schemas, previously absent
   everywhere; spawn output narrows to task_name when
   metadata is hidden.
3. Spawn descriptions were one-line summaries; now the
   upstream v1 delegation guidance and v2 task-name
   text with available-models / catalog-guidance /
   inherited-guidance / usage-hint composition and
   description_override support (handler caller passes
   None, registered above).  Collab input items schema
   gained audio_url and upstream descriptions/required.

Resident negative probes added: default options hide
model/reasoning/service_tier/environment_ids and
guidance; hidden metadata narrows output; environment_ids
only when exposed with upstream description; v1 hide
removes agent_type/model/reasoning and never adds
service_tier; available models listed only when overrides
exposed; send_input interrupt/items/output, wait v1
required targets + number timeout, resume/close/interrupt
output schemas.  Prior probes unchanged.

Selftest: codex_multi_agent_spec_upstream_unit_test_
selftest 107/107 plus the full tools selftest set, all
dune -j 2 (own build dir _build-ut20-tools, TMPDIR
~/workspace/.tmp-cache/ut20-tools); per-suite counts in
the round report.  ococ overlap: opencode task tool
differs (registered in codex_multi_agents.ml header);
registered only, no replacement.

## Unit-test surface twenty-first round (tools, 2026-12-27)

Denominator expands into the patch-safety and apply_patch
handler tests: core/src/safety_tests.rs (10 of 11 named
cases) and core/src/tools/handlers/apply_patch_tests.rs
(all 11 named cases) truly run in the new
codex_patch_safety_upstream_unit_test_selftest (70/70:
upstream assertions verbatim plus resident probes).  The
tools unit-test registry rises 793 -> 814 named cases,
pinned 814/814 in this denominator.  Still unregistered:
spec_plan (84), runtimes/apply_patch_tests.rs (7),
multi_agents handler files, codex-mcp remainder and other
crates.  Occurrence caliber unchanged (frozen,
equivalent-deduction residual about 14,714; long tail
registered, not cleared per family).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| windows URI-native patch matching (inside auto-approve under Never, outside unconstrained) | 1 | pure semantic, fail-open priority | 一致 after fixes |
| full-disk write executor convention (posix SlashTmp deny narrows, windows does not; alias read override, deny never overridden) | 1 | pure semantic, fail-open priority | 一致 after fixes |
| writable-roots constraint (inside/outside/parent root) | 1 | B mock IO (temp dirs) | 一致 after fixes |
| external sandbox auto-approve; granular all-flags = OnRequest; granular sandbox_approval=false rejects | 3 | pure semantic, fail-open priority | 一致 after fixes |
| read-only rejection reason; explicit deny / read-only subpath / missing .codex block auto-approval | 4 | pure semantic, fail-open priority | 一致 after fixes |
| pre/post hook payloads (freeform command input, output response) | 2 | pure semantic | 一致 after fixes |
| argument diff consumer streaming, environment header, buffer interval | 3 | B mock IO (injected clock/env resolution) | 一致 after fixes |
| approval keys include move destination (real verified action) | 1 | B mock IO (temp fs) | 一致 after fixes |
| write_permissions_for_paths (skip writable, keep outside parent, no widen, no regrant, windows executor URIs) | 5 | pure semantic + B, fail-open priority | 一致 after fixes |

Blocked this round: 1 named frozen --
local_system_aliases_do_not_change_remote_patch_
permissions is cfg(target_os = "macos"); the macOS arms
behind it (prepare_local_matching system-alias
normalization, metadata case-alias second view in
local_aliases.rs) are platform-blocked on this Linux
host, skip count visible, not fake-pinned.  Opaque
fallback PathUris (non-UTF8 native bytes) are not modeled
and fail closed through convention/depth checks,
registered as a residual, not a pinned case.

Fixes (tools partition only), root cluster: the whole
patch-safety surface had no production body -- no
assess_patch_safety, no PatchPolicyMatcher, no
write_permissions_for_paths, no argument diff consumer,
and no protocol filesystem-policy matcher for them to
call, so patch approval derivation existed only as
registry text.  New codex_patch_safety_permissions.ml
transcribes safety.rs, the handlers/apply_patch.rs
helpers, permissions.rs policy constructors /
resolved_entries / full-disk narrowing, path_access.rs
matching (most-specific entry wins, deny > write > read
at equal specificity, protected .git/.agents/.codex/.aws
metadata denial unless an explicit writable root reopens
it, encoded-separator and convention-mismatch paths
denied), models.rs PermissionProfile constructors and
legacy read/write roots, and get_platform_sandbox (Linux
always LinuxSeccomp).  Wiring gap registered, not
fake-connected: the assembly apply_patch handler still
uses its own patch_sandbox_violation check plus the
approve_patch host callback; assess / write-permission
derivation / diff streaming are not yet threaded into
prepare_verified_patch or the streaming-event path
(fail-closed meanwhile).

Resident negative probes added: empty patch rejected
before the approval policy; UnlessTrusted asks even
inside writable roots; Never outside rejects with the
outside-project reason, Never inside auto-approves; move
destination outside is unconstrained; bare project-roots
write grant does not reopen .codex but an explicit .codex
writable root does; deny beats write and write beats read
at the same target; foreign-convention and
encoded-separator paths denied; glob deny narrows
full-disk write; configured-writable-roots
read-only/workspace/full-disk; write-permission dedup of
a shared parent; executor convention mismatch grants
nothing; root target grant never exceeds the target;
non-custom hook payloads and missing post response yield
no payload; diff consumer feature gate does not feed the
parser, buffer boundary at interval-1 stays pending,
finish error wording, delete/update protocol conversion
keyed by source path.  Prior probes unchanged.

Selftest: codex_patch_safety_upstream_unit_test_selftest
70/70 plus the full tools selftest set (codex_tools_
selftest 2204/2204 and every upstream-unit-test suite),
all dune -j 2 (own build dir _build-ut21-tools, TMPDIR
~/workspace/.tmp-cache/ut21-tools).  ococ overlap: ococ
lib/permission.ml is the opencode approval interaction,
not codex filesystem-policy matching; registered only, no
replacement.

## Unit-test surface twenty-second round (tools, 2026-12-27)

Denominator expands into the apply-patch runtime tests:
core/src/tools/runtimes/apply_patch_tests.rs (all 7 named
cases) truly run in the new
codex_apply_patch_runtime_upstream_unit_test_selftest
(43/43: upstream assertions verbatim plus resident
probes).  The tools unit-test registry rises 814 -> 821
named cases, pinned 821/821 in this denominator.  Still
unregistered: spec_plan (84), multi_agents handler files,
codex-mcp remainder and other crates.  Occurrence caliber
unchanged (frozen, equivalent-deduction residual about
14,714; long tail registered, not cleared per family;
assert sample-audit scope stays 26/26, not extrapolated).

| cluster | newly pinned | lion class | verdict |
| --- | ---: | --- | --- |
| wants_no_sandbox_approval granular sandbox flag (OnRequest true, granular false/true) | 1 | pure semantic, fail-open priority (approval narrowing) | 一致 after fixes |
| approval_action preserves foreign windows PathUris, cwd, patch, changes | 1 | pure semantic | 一致 after fixes |
| permission-request payload apply_patch name + Write/Edit matcher aliases + command input | 1 | pure semantic, fail-open priority (hook selection) | 一致 after fixes |
| approval cache keys include environment_id (remote) | 1 | pure semantic, fail-open priority (session approval scope) | 一致 after fixes |
| sandbox_cwd uses environment cwd | 1 | pure semantic | 一致 after fixes |
| sandbox context preserves executor workspace permissions + additional merge, legacy landlock | 1 | pure semantic, fail-open priority (sandbox widening) | 一致 after fixes |
| sandbox context respects sandbox request (none when unrequested; windows cwd/home, RestrictedToken) | 1 | pure semantic, fail-open priority | 一致 after fixes |

Blocked this round: 0 named.  The cfg(windows) arm of
file_system_sandbox_context_preserves_executor_workspace_
permissions expects RestrictedToken because the temp-dir
cwd is windows-convention on a Windows host; on this Linux
host the upstream else-branch (posix cwd, Disabled) is
pinned, and the windows-cwd selection is pinned by
file_system_sandbox_context_respects_sandbox_request and
resident probes (Mxc, Elevated, foreign-convention).  No
case is fake-pinned.

Fixes (tools partition only), root clusters:
1. FAIL-OPEN (hook selection): PermissionRequestPayload
   tool_name was a flattened string in
   codex_approval_policy_objects.ml, so apply_patch lost
   its Write/Edit matcher aliases -- a permission-request
   hook configured with a Write/Edit matcher would never
   be selected -- and bash carried "bash" instead of the
   canonical HookToolName::bash() name "Bash".  tool_name
   is now the structured Registry.hook_tool_name
   (apply_patch with aliases, Bash, write_stdin /
   request_permissions / MCP names alias-free); the
   approvals and exec-sandbox suites that had pinned the
   flattened "bash" transcription were corrected to the
   upstream HookToolName::bash() value (assertion
   strengthened, not weakened).
2. The apply-patch runtime derivation had no production
   body: no request approval_action, wants_no_sandbox_
   approval, sandbox_cwd, file_system_sandbox_context_
   for_attempt, executor windows selection, or
   policy_transforms effective-permission merging.
   New codex_apply_patch_runtime.ml transcribes them:
   context is None when no sandbox is requested (additional
   write permissions never conjure one), the executor
   (exec-server) profile is the merge base (the locally
   materialized profile never leaks in), only Restricted
   policies absorb additional entries (deduped, glob-depth
   merged; Unrestricted/External unchanged), network merge
   is enable-only, and enforcement is preserved (Disabled
   stays Disabled, External stays External).  ApprovalAction
   ApplyPatch gained the changes map, part of upstream
   action equality.  Wiring gap registered, not
   fake-connected: the assembly apply_patch handler still
   uses its own patch_sandbox_violation check plus the
   approve_patch host callback; this runtime derivation
   (and round 21 assess/write-permissions) is not yet
   threaded into the orchestrator/prepare path
   (fail-closed meanwhile).

Resident negative probes added: Never/UnlessTrusted
wants_no_sandbox arms; request-owned exec approval
requirement (Forbidden preserved); executor-managed only
for remote; permissions_preapproved preserved; no context
without sandbox request despite additional write+network;
unrestricted not narrowed by additional deny glob;
external not widened (network enable only); disabled
stays disabled; network merge absent/false/enabled-base
arms; merge dedup; glob-depth max/unbounded/non-deny
arms; windows selection posix/Mxc/Elevated/foreign arms;
cache keys per-file order and empty files; remote
apply_patch payload has no tool_cwd; new_add_for_test
patch text and root-path rejection.  Prior probes
unchanged.

Selftest: codex_apply_patch_runtime_upstream_unit_test_
selftest 43/43 plus the full tools selftest set, all
dune -j 2 (own build dir _build-ut22-tools, TMPDIR
~/workspace/.tmp-cache/ut22-tools); per-suite counts in
the round report.  ococ overlap: ococ has no codex
apply_patch runtime, approval cache keys or filesystem
sandbox contexts; registered only, no replacement.
