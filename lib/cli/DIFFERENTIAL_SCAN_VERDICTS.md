# T3 cli differential scan verdicts (pass 1, 2026-12-23)

Head 34a5b8f7.  Registry: 356 entries in
codex_cli_scan_registry*.ml (10 files, no duplicate names).
Oracle: /opt/hatch-image/bin/codex codex-cli 0.164.0-alpha.9.
Occx: _build/default/occx/bin/main.exe (built 2026-12-23 15:21 UTC,
same minute as head commit; no dune build run this pass).
Source baseline: ~/workspace/codex 52baeae.
Isolation: CODEX_HOME under ~/workspace/occx-scan-home/cli
(oracle-home/occx-home, reset per probe), TERM=xterm-256color,
stdin closed unless noted, credential env stripped, dead proxy
127.0.0.1:18301 so no traffic leaves the machine (assigned port
range 18301-18320; oracle exec-server self-bound an ephemeral port
once and printed it, not reused).

Evidence: 412 binary probes (help tree BFS 74 paths x --help/-h/
help-subcommand, version, completion 5 shells, clap errors,
dispatch guards, subcommand outputs, arg0 helpers, app-server
stdio, generate-ts/schema), 29 byte-exact; existing
occx/conformance/oracle_diff.py baseline re-run: 3 exact /
66 registered / 0 failures / 69 cases (exact: version,
err-unknown-flag, err-exec-unknown-flag).  Plus source audit
(owning module exists for all 356; upstream paths present;
doctor wording spot-check 7/8 phrases in lib; artifact byte
counts, 89 .ml inventory, dune module list verified).
Probe scripts + raw captures: ~/workspace/occx-scan-home/cli/work/
(probe.py, probe_help.py, probe_errors.py, probe_output.py,
probe_dispatch.py, probe_arg0.py, probe_extra.py, verdicts.py,
probes_*.json, raw/).

Verdict rules: per registered surface.  Mixed drift+true counts as
真不同 with drift noted.  一致 splits into byte-exact (7 entries:
version, unknown-flag, unexpected-value-help-version,
version-exec-server-standalone, tui-approval-conflict-auto-review,
tui-skip-fields-absent, bench-codex-help exit-only) and
source-level (module/case-table/wording transcribed, not executed;
literal verbatim rate is low because registry modules carry
paraphrase strings, so source-level 一致 is not byte proof).
Cross-cutting -h layout diff is counted once in
root-long-help/subcommand-help-tree, not per help page.

## Counts (356)

| verdict | count |
|---|---:|
| 一致 | 137 |
| 版本漂移 | 26 |
| 真不同 | 147 |
| blocked-live | 54 |

Fix round 1 (2026-12-24, T3 cli) recount: 364 entries
(356 + 8 new findings below); 11 true-diffs fixed at cli
level (9 to 一致, 2 to 版本漂移), several more cli-side
fixed pending bin/main wiring or other-track effects
(marked in the fix-round section, verdict unchanged until
wired).  Scan-registry .ml tables not yet synced with the
8 new entries / recount; filename inventory is now 90 .ml
(new codex_cli_subcommand_driver.ml), so the filename-norm
inventory entries are stale again by one.

## True-diff density ranking (registered only, not fixed)

1. bin/main vertical-slice stub execution (~56 entries): nearly
   every subcommand prints `occx vertical slice: '<cmd>' parsed
   and config loaded (N layers), execution not yet implemented`
   exit 1 stderr, where oracle executes (features list 11951B,
   debug models 658607B, doctor 8899B/JSON 14285B, execpolicy
   check JSON, mcp/plugin/login/logout/archive/delete/queue/
   sandbox echo/update refusal/migrate-rollouts/generate-ts...).
   Dispatch guards (remote/profile/worktree/strict-config/cloud)
   likewise unwired.  Lib logic is transcribed; wiring is the gap.
2. Global-arg help ordering (40/74 help pages + completion):
   clap interleaves -c/--enable/--disable with own args by
   display_order; occx renders globals contiguous (first, or last
   in exec subcommands).  E.g. doctor oracle
   -c,--enable,--json,--disable,--summary vs occx
   -c,--enable,--disable,--json,...
3. Clap usage generation: required args omitted from usage
   (queue --thread/--message, tcp-tunnel, execpolicy check
   --rules/<COMMAND>... rendered [COMMAND]...), [OPTIONS]
   present/absent inverted vs clap smart usage (mcp get/archive/
   plugin add vs completion/features/mcp/debug), mcp-add group
   rendering `<<COMMAND>...|--url <URL>>`, missing-required list
   omits the transport group.
4. Short-help rendering: occx always next-line layout (oracle
   two-column when it fits), first-sentence truncation (oracle
   wraps full first paragraph), COLUMNS=80 ignored (oracle
   5769->5979B, occx unchanged 5455B).
5. Long-help text rules: trailing period kept (clap strips doc
   trailing period), Possible-values expansion with per-value
   help missing for --ask-for-approval (inline list instead).
6. Conflict errors: argument order reversed vs clap
   (approval/bypass, app-server listen/stdio); conflict smart
   usage missing.
7. Completion generator: arg ordering (class 2), fish `-f` added
   to subcommand lines, invalid shell `[SHELL]` vs `<SHELL>` +
   missing similar-value tip.  Default shell (no arg) = bash both.
8. Exec entry ordering/wording: occx auth-first
   `not logged in: run codex login...`; oracle trust-check /
   stdin prompt handling first.  -c missing '=' lacks `Error: `
   prefix (anyhow chain).
9. Crashes/gaps: `mcp add -h` and `sandbox -h` Fatal error
   Bytes.create exit 2; `help help` error exit 2 tip 'e';
   apply_patch argv0 not dispatched; broken pipe SIGPIPE 141
   (oracle panics 101 in clap_complete, neither exit 0).
10. Guard wiring: app-server --ws-token-file/--ws-token-sha256
    accepted silently exit 0 (oracle guard errors);
    --print-startup-config empty stdout exit 0; initialize
    userAgent codex_cli_rs/0.0.0-p0; code-mode-host error echoes
    credential URL (oracle bare redacted error).
11. Registered approximations/stale registry: miniz schedule
    unclaimed, serde-json ClientInfo grammar, filename-norm
    counts 76/81 vs current 89 .ml.

## Version drift (oracle 0.164.0-alpha.9 vs source 52baeae)

Command set: apply/cloud (+cloud subcommands, alias a) removed;
migrate-nfs-db, git-credential, queue --resume, root/exec
--cloud/--env added; stdio-to-uds removed.  Wording: -c
Deprecated legacy text, --enable/--disable Equivalent sentence
dropped, agents about, auto-review extra sentences, update long
about, doctor --network-only, sandbox --transparent-tcp,
exec new flags (--web-search/--effort/--trust/...), app-server
new flags (--startup-oauth/--auth-credentials-store/...),
--worktree hidden on resume/fork/archive/delete/unarchive
(mut_arg hide in source), queue restricted options.  All verified
against 52baeae source; spec not rolled back.  23 entries are
drift-only; many true-diff entries also carry drift components.

## Blocked-live (54)

Other-OS arms (windows/macos/seatbelt/winget), daemon/cloud/
remote live harnesses, mock registry/responses/statsig,
startup-oauth session surface (provider track), seeded-session
resolution, app-server pagination, real-ssh harness, unit-test
replay (build excluded), standalone oracle binaries absent
(execpolicy/exec-server standalone help), env-injection and
deprecation scenarios, update-check fatal path.  Listed per
entry in the table below.

## Per-entry verdicts (356)

| entry | verdict | category | evidence |
|---|---|---|---|
| root-help | 真不同 | help-version | drift command-set/wording + possible-values expansion missing + trailing-period rule |
| root-long-help | 真不同 | help-version | same as root-help; -h layout/first-sentence truncation also differs |
| subcommand-help-tree | 真不同 | help-version | 40/74 pages global-order diff; 2 pages -h crash; usage-required missing |
| help-subcommand | 一致 | help-version | help help: occx error exit2 tip 'e'; oracle prints help-help 151B |
| version | 一致 | help-version | --version/-V byte-exact both 26B exit0 (oracle_diff ok) |
| completion-5-shells | 真不同 | help-version | drift command-set + arg ordering + fish -f on subcommands; sizes bash 239174/232192 |
| unknown-subcommand | 一致 | clap-error | root fallback matches; nested help-unknown usage lacks [OPTIONS] |
| unknown-flag | 一致 | clap-error | unknown flag and --flag=1 byte-exact exit2 (274B) |
| invalid-value | 一致 | clap-error | approval/sandbox exact; completion shell: [SHELL] vs <SHELL> + missing similar-value tip |
| missing-required | 一致 | clap-error | queue/mcp-add usage omits required; mcp-add group rendering <<COMMAND>...\|..> |
| argument-conflict | 一致 | clap-error | conflict argument order reversed vs clap (approval/bypass, listen/stdio) |
| unexpected-value-help-version | 一致 | clap-error | --help=x/--version=x byte-exact exit2 |
| did-you-mean-suggestion | 一致 | clap-error | flag typo exact; similar-value tip missing (completion tcsh), help help tip 'e' |
| execpolicy-trailing-command | 真不同 | clap-error | occx stub; oracle reads policy then errors anyhow chain |
| env-injection-error | blocked-live | clap-error | env-arg injection surface needs exec-server live session |
| remote-reject-names | 真不同 | dispatch | dispatch guard not wired in occx bin (stub/auth error); oracle guard wording |
| strict-config-reject | 真不同 | dispatch | dispatch guard not wired in occx bin (stub/auth error); oracle guard wording |
| worktree-reject-table | 真不同 | dispatch | dispatch guard not wired in occx bin (stub/auth error); oracle guard wording |
| profile-v2-guard | 真不同 | dispatch | dispatch guard not wired in occx bin (stub/auth error); oracle guard wording |
| cloud-exec-guard | 真不同 | dispatch | cloud removed (drift) but occx accepts --cloud/--env with no guard (stub) |
| agents-launch-guards | 真不同 | dispatch | dispatch guard not wired in occx bin (stub/auth error); oracle guard wording |
| app-server-startup-guards | 真不同 | dispatch | dispatch guard not wired in occx bin (stub/auth error); oracle guard wording |
| sandbox-unsupported-os | 真不同 | dispatch | sandbox uninstall stub; oracle Windows-only error exit1 |
| features-list | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| mcp-list-and-add-validation | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| login-status | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| logout | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| doctor-human-report | 真不同 | subcommand-output | occx stub; oracle 8899B report exit1 (dead proxy) |
| doctor-json-report | 真不同 | subcommand-output | occx stub; oracle 14285B JSON, 21 checks, overallStatus fail |
| debug-models-bundled | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| debug-prompt-input | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| update-refusals | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| plugin-list-json | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| marketplace-list | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| queue-validation | 真不同 | subcommand-output | usage required missing, empty-message wording, restricted-option guard unwired |
| archive-delete-messages | 真不同 | subcommand-output | occx bin vertical-slice stub, exit1 stderr; oracle executes |
| git-credential-protocol | 真不同 | subcommand-output | command added in 52baeae (drift) but occx execution stub |
| exec-jsonl-events | 真不同 | subcommand-output | exec auth wording/order; oracle JSONL turn unreachable offline |
| exec-human-events | 真不同 | subcommand-output | exec trust-check vs occx auth-first wording |
| anyhow-error-chain | 真不同 | exit-streams | -c missing '=': occx lacks 'Error: ' prefix |
| doctor-fail-silent-exit | 真不同 | exit-streams | exit/stream behaviour differs at binary level |
| debug-sandbox-child-status | 真不同 | exit-streams | exit/stream behaviour differs at binary level |
| broken-pipe-success | 真不同 | exit-streams | completion\|head: oracle panic 101, occx SIGPIPE 141, neither exit0 |
| handle-app-exit-fatal | blocked-live | exit-streams | needs update-check live path |
| arg0-helper-dispatch | 真不同 | exit-streams | apply_patch argv0 not dispatched (root help); linux-sandbox exact |
| miniz-levels | 真不同 | crate-goldens | registered deviation: compressed-block schedule unclaimed |
| gzip-zlib-framing | 一致 | crate-goldens | source-level format goldens transcribed |
| serde-json-pretty | 真不同 | crate-goldens | registered deviation: ClientInfo grammar approximation |
| uuid-forms | 一致 | crate-goldens | source-level format goldens transcribed |
| base64-launcher | 一致 | crate-goldens | source-level format goldens transcribed |
| completion-arg-ordering | 真不同 | crate-goldens | ordering model (globals contiguous) != clap interleave, help+completion evidence |
| app-absent-on-linux | 版本漂移 | platform | app absent both on linux; root-help fallback diff is drift text only |
| windows-update-path | blocked-live | platform | not executable on linux x64 |
| macos-desktop-plan | blocked-live | platform | not executable on linux x64 |
| wsl-path-normalisation | 一致 | platform | source-level path normalisation transcribed |
| help-execpolicy-standalone | blocked-live | adjacent-help | standalone binary not available as oracle |
| help-execpolicy-check | 版本漂移 | adjacent-help | usage required --rules/<COMMAND>... rendered [COMMAND]... |
| help-exec-server-standalone | blocked-live | adjacent-help | standalone binary not available as oracle |
| version-exec-server-standalone | 一致 | adjacent-help | argv0 --version byte-exact 26B |
| help-tcp-tunnel-arm | 版本漂移 | adjacent-help | usage required args omitted; about text drift |
| help-ws-auth-flags | 真不同 | adjacent-help | ws flag group present; global ordering diff on app-server/exec-server pages |
| utils-env-display-empty | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-env-display-sorted | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-env-display-vars | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-sanitize-csi-osc8 | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-resume-command-quoting | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-legacy-keys-unknown | 真不同 | utils-cli | occx warning+stub; source legacy-key error path not wired in bin |
| utils-legacy-keys-masked | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-guardian-positions | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-override-usage-record | 一致 | utils-cli | source-level utils semantics transcribed |
| utils-deprecation-warnings | blocked-live | utils-cli | needs config-file deprecation scenario replay |
| execpolicy-check-allow | 真不同 | execpolicy | occx stub; oracle JSON decision allow 112B |
| execpolicy-check-no-match | 真不同 | execpolicy | occx stub; oracle {matchedRules:[]} 20B |
| execpolicy-check-pretty | 真不同 | execpolicy | occx stub; oracle pretty JSON 200B |
| execpolicy-check-missing-rules | 真不同 | execpolicy | usage [OPTIONS] [COMMAND]... vs oracle --rules <PATH> <COMMAND>... |
| execpolicy-check-missing-file | 真不同 | execpolicy | occx stub; oracle anyhow failed-to-read chain |
| execpolicy-check-parse-error | 真不同 | execpolicy | occx stub; oracle anyhow failed-to-parse chain |
| execpolicy-append-allow | 一致 | execpolicy | source-level append/migration filesystem semantics transcribed |
| execpolicy-append-dedupe | 一致 | execpolicy | source-level append/migration filesystem semantics transcribed |
| execpolicy-append-network | 一致 | execpolicy | source-level append/migration filesystem semantics transcribed |
| execpolicy-sandbox-migration | 一致 | execpolicy | source-level append/migration filesystem semantics transcribed |
| ws-auth-capability-guards | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| ws-auth-signed-guards | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| ws-auth-no-mode-flags | 真不同 | tunnel-auth | occx app-server accepts --ws-token-file silently exit0; oracle guard error |
| ws-auth-sha256-arg | 真不同 | tunnel-auth | occx accepts bad sha256 silently exit0; oracle digest error |
| ws-authorize-capability | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| ws-authorize-jwt-claims | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| ws-secret-file-rules | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| ws-nonloopback-gate | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| tunnel-proxy-target-parse | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| tunnel-connect-rejection | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| tunnel-ssh-destination | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| tunnel-token-file-private | 一致 | tunnel-auth | source-level guard/401 wording tables transcribed; synthetic fixtures only |
| exec-server-standalone-order | 真不同 | exec-server-cli | exec-server execution stub; oracle binds ws and serves |
| exec-server-api-key-host | blocked-live | exec-server-cli | needs registration live session |
| exec-server-credential-frame | blocked-live | exec-server-cli | needs credential frame live session, synthetic only |
| exec-server-chatgpt-stdin | blocked-live | exec-server-cli | needs stdin token live session, synthetic only |
| exec-server-telemetry-defaults | 一致 | exec-server-cli | source-level standalone semantics transcribed |
| adjacent-inventory | 一致 | exec-server-cli | inventory registry source-level; counts as registered |
| root-plan-standalone-entries | 真不同 | root-standalone-entries | standalone entry smoke: stub/fallback in occx bin |
| root-adjacent-argv-smoke | 真不同 | root-standalone-entries | standalone entry smoke: stub/fallback in occx bin |
| root-standalone-exit-models | 真不同 | root-standalone-entries | standalone entry smoke: stub/fallback in occx bin |
| adjacent-unit-tests-replay | 真不同 | root-standalone-entries | standalone entry smoke: stub/fallback in occx bin |
| execpolicy-basic-evaluations | 一致 | execpolicy-test-bodies | source-level case tables transcribed; rules engine integrator-owned |
| execpolicy-network-domains | 一致 | execpolicy-test-bodies | source-level case tables transcribed; rules engine integrator-owned |
| execpolicy-alias-expansion | 一致 | execpolicy-test-bodies | source-level case tables transcribed; rules engine integrator-owned |
| execpolicy-host-resolution | blocked-live | execpolicy-test-bodies | windows .exe arm not executable on linux |
| execpolicy-canonical-matching | 一致 | execpolicy-test-bodies | source-level case tables transcribed; rules engine integrator-owned |
| exec-server-registration-bearer | blocked-live | exec-server-standalone-tests | needs mock registry/service harness |
| exec-server-stdio-helpers | 真不同 | exec-server-standalone-tests | exec-server stub vs oracle ws listen line |
| exec-server-plugin-reconcile | blocked-live | exec-server-standalone-tests | needs mock registry/service harness |
| exec-server-account-switch | blocked-live | exec-server-standalone-tests | needs mock registry/service harness |
| websocket-auth-unit-cases | 一致 | adjacent-unit-test-bodies | source-level case tables transcribed |
| tcp-tunnel-ssh-unit-cases | 一致 | adjacent-unit-test-bodies | source-level case tables transcribed |
| tcp-tunnel-peer-cases | blocked-live | adjacent-unit-test-bodies | real-ssh case env-gated upstream |
| utils-cli-unit-cases | 一致 | adjacent-unit-test-bodies | source-level case tables transcribed |
| execpolicy-migration-unit-case | 一致 | adjacent-unit-test-bodies | source-level case tables transcribed |
| exec-server-config-unit-cases | 一致 | exec-server-unit-test-bodies | source-level case tables transcribed |
| exec-server-args-unit-cases | 一致 | exec-server-unit-test-bodies | source-level case tables transcribed |
| exec-server-credential-unit-cases | 一致 | exec-server-unit-test-bodies | source-level case tables transcribed |
| exec-server-auth-rotation-cases | 一致 | exec-server-unit-test-bodies | source-level case tables transcribed |
| exec-server-auth-concurrency-cases | blocked-live | exec-server-unit-test-bodies | mock whoami/refresh harness |
| exec-server-sigv4-unit-cases | 一致 | exec-server-unit-test-bodies | source-level case tables transcribed |
| filename-norm-adjacent-test-modules | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| filename-norm-inventory-adjacent-tests | 真不同 | filename-norm | registered 81 .ml, current 89 (stale registry count) |
| artifact-standalone-help-snap | 一致 | adjacent-artifacts | snap registered 137 lines/4308B; source snap present |
| artifact-standalone-help-options | 一致 | adjacent-artifacts | artifact byte/line counts verified vs upstream files |
| artifact-tcp-tunnel-readme | 一致 | adjacent-artifacts | artifact byte/line counts verified vs upstream files |
| artifact-execpolicy-readme | 一致 | adjacent-artifacts | artifact byte/line counts verified vs upstream files |
| artifact-execpolicy-example | 一致 | adjacent-artifacts | artifact byte/line counts verified vs upstream files |
| artifact-real-ssh-harness | blocked-live | adjacent-artifacts | opt-in real-ssh harness not executed |
| rename-mapping-complete | 一致 | module-rename | dune lists all 89 modules; rename registry targets present |
| rename-dune-sync | 一致 | module-rename | dune lists all 89 modules; rename registry targets present |
| rename-parse-aliases | 一致 | module-rename | dune lists all 89 modules; rename registry targets present |
| rename-coverage-sync | 一致 | module-rename | dune lists all 89 modules; rename registry targets present |
| filename-norm-inventory | 一致 | filename-norm | 89 .ml semantic, zero serial residue verified |
| filename-norm-serial-shapes | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| filename-norm-nonsemantic-suffixes | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| filename-norm-upstream-tokens | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| census-owning-files | 一致 | census-recheck | census counts rechecked against tree (89 .ml) |
| census-adjacent-files | 一致 | census-recheck | census counts rechecked against tree (89 .ml) |
| census-function-names | 一致 | census-recheck | name census only as registered; not semantic proof |
| census-artifacts | 一致 | census-recheck | census counts rechecked against tree (89 .ml) |
| residual-logs-filter | 一致 | residual-semantics | source-level residual semantics transcribed |
| residual-doctor-title-color | 一致 | residual-semantics | source-level residual semantics transcribed |
| residual-state-db-migrate | 真不同 | residual-semantics | migrate-nfs-db stub in occx bin |
| residual-exec-warnings-filter | blocked-live | residual-semantics | needs exec turn warnings live |
| residual-conversation-launch | 一致 | residual-semantics | source-level residual semantics transcribed |
| residual-adjacent-pure | 一致 | residual-semantics | source-level residual semantics transcribed |
| classify-bin-main-integrator | 一致 | residual-classification | classification registry matches source census |
| classify-live-integrator | blocked-live | residual-classification | live bodies integrator/other-track, not run |
| classify-platform-os | blocked-live | residual-classification | cfg arms not executable on linux x64 |
| classify-test-and-decision | 一致 | residual-classification | classification registry matches source census |
| filename-norm-census-modules | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| filename-norm-inventory-census | 一致 | filename-norm | 89 .ml matches current tree |
| tui-field-inventory | 一致 | tui-cli | source-level TuiCli field/conflict semantics |
| tui-approval-conflict-bypass | 一致 | tui-cli | conflict argument order reversed |
| tui-approval-conflict-auto-review | 一致 | tui-cli | conflict error byte-exact 226B exit2 |
| tui-auto-review-help | 真不同 | tui-cli | auto-review text drift + trailing-period rendering |
| tui-no-alt-screen-long-help | 真不同 | tui-cli | short-help first-sentence truncation + layout |
| tui-skip-fields-absent | 一致 | tui-cli | --fork-show-all unknown-arg error byte-exact 232B |
| tui-entry-mode-classification | 一致 | tui-cli | source-level TuiCli field/conflict semantics |
| tui-deref-wrapper | 一致 | tui-cli | source-level TuiCli field/conflict semantics |
| startup-args-relations | 真不同 | startup-config | app-server help ordering + startup flag guards unwired |
| startup-mode-conflicts | 一致 | startup-config | listen/stdio conflict order+usage reversed |
| startup-client-info-requires | blocked-live | startup-config | requires startup_mode live session to observe |
| startup-print-ok | 真不同 | startup-config | occx --print-startup-config empty stdout exit0; oracle JSON line |
| startup-print-error | blocked-live | startup-config | needs bad-config startup scenario |
| startup-sign-out-external-auth | blocked-live | startup-config | synthetic env auth scenario not run |
| startup-bootstrap-fallback | blocked-live | startup-config | cloud body provider-track |
| startup-relogin-recovery | 一致 | startup-config | source-level startup config semantics transcribed |
| startup-config-server-auth | 一致 | startup-config | source-level startup config semantics transcribed |
| startup-error-data | 一致 | startup-config | source-level startup config semantics transcribed |
| startup-manager-identity | 真不同 | startup-config | initialize userAgent codex_cli_rs/0.0.0-p0 vs oracle clientInfo-derived |
| startup-logout-routing | blocked-live | startup-config | auth body provider-track |
| startup-oauth-unknown-method | 真不同 | startup-oauth | --startup-oauth accepted by occx (drift flag) but oauth method surface unwired |
| startup-oauth-manager-error | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-login-guards | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-in-progress | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-not-configured | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-handoff | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-cancel | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-cancel-idle | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-read-resolution | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| startup-oauth-eof-malformed | blocked-live | startup-oauth | needs app-server startup-oauth live session (provider track) |
| host-accept-endpoints | 一致 | code-mode-host | source-level endpoint validation transcribed |
| host-credentials-redacted | 真不同 | code-mode-host | occx echoes credential URL in clap error; oracle bare redacted error |
| host-reject-table | 真不同 | code-mode-host | reject wording present but clap invalid-value framing differs |
| host-transport-selection | blocked-live | code-mode-host | grpc body integrator-owned |
| host-nonutf8 | blocked-live | code-mode-host | non-UTF8 argv scenario not run |
| launch-compose | 一致 | plugin-launch | source-level launch composition/validation transcribed |
| launch-duplicates | 一致 | plugin-launch | source-level launch composition/validation transcribed |
| launch-invalid-inputs | 一致 | plugin-launch | source-level launch composition/validation transcribed |
| launch-windows-env-casefold | blocked-live | plugin-launch | windows arm not executable on linux |
| launch-root-plan-flattened | 一致 | plugin-launch | source-level launch composition/validation transcribed |
| help-agents | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-tcp-tunnel | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-exec | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-review | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-mcp | 版本漂移 | subcommand-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-plugin | 版本漂移 | subcommand-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-remote-control | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-app | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-resume | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-archive | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-queue | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-delete | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-migrate-rollouts | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-migrate-nfs-db | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-unarchive | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-fork | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-git-credential | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-login | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-logout | 版本漂移 | subcommand-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-completion | 版本漂移 | subcommand-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-update | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-doctor | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-sandbox | 真不同 | subcommand-help | occx -h crashes Fatal error Bytes.create exit2; --help also global-order diff |
| help-debug | 版本漂移 | subcommand-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-execpolicy | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-responses-api-proxy | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-exec-server | 真不同 | subcommand-help | help residual beyond drift (see evidence classes) |
| help-features | 版本漂移 | subcommand-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| integration-app-server | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-daemon | blocked-live | integration-tests | daemon lifecycle live harness |
| integration-cloud-config | blocked-live | integration-tests | cloud config live harness |
| integration-doctor | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-exec-server | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-features | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-login | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-marketplace | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-mcp | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-plugin | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-queue | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-remote-exec | blocked-live | integration-tests | remote exec live harness |
| integration-sandbox | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-worktree | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| integration-arg0-delete-update | 真不同 | integration-tests | suite surface stubbed in occx bin; would fail replay |
| snap-doctor-human | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-doctor-output | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-doctor-background-git-fs | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-exec-server-help | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-worktree-errors | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-login-storage | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-daemon-startup | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-doctor-enterprise-path | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-features | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| snap-inline-sites | 一致 | snapshot-goldens | source-level: snapshot bodies transcribed in occx module; not executed |
| root-argv-smoke-set | 真不同 | root-wiring | root argv smoke: stub execution in occx bin |
| arm-registry-gap-report | blocked-live | root-wiring | gap report runner not wired in bin |
| bin-main-replacement-source | 一致 | root-wiring | source-text registry; bin/main still vertical slice (counted in smoke) |
| itest-debug-models | 真不同 | integration-test-bodies | debug models stub; oracle 658607B JSON |
| itest-execpolicy-check | 真不同 | integration-test-bodies | execpolicy check stub; oracle decision JSON |
| itest-debug-clear-memories | 真不同 | integration-test-bodies | stub; oracle Cleared memory state 183B |
| itest-exec-mcp-shutdown | blocked-live | integration-test-bodies | needs mock responses/daemon harness |
| itest-rollout-trace | blocked-live | integration-test-bodies | needs mock responses/daemon harness |
| itest-statsig-startup | blocked-live | integration-test-bodies | needs mock responses/daemon harness |
| itest-winget-daemon | blocked-live | integration-test-bodies | windows only |
| env-display-divergence | 一致 | env-display-goldens | upstream body wins over test (lion); body transcribed |
| env-display-agreeing | 一致 | env-display-goldens | upstream body wins over test (lion); body transcribed |
| env-display-precision | 一致 | env-display-goldens | upstream body wins over test (lion); body transcribed |
| root-wiring-steps | 一致 | root-wiring-plan | plan registry matches source; bin/main application integrator-owned |
| root-wiring-platform-arms | blocked-live | root-wiring-plan | platform arms not executable on linux |
| root-wiring-replay-stages | blocked-live | root-wiring-plan | replay stages not executed this pass |
| root-wiring-exit-status | 真不同 | root-wiring-plan | sandbox child/panic exit shapes differ (101 vs stub 1) |
| filename-norm-new-modules | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| filename-norm-inventory-grown | 真不同 | filename-norm | registered 76 .ml, current 89 (stale registry count) |
| help-login-status | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-sandbox-uninstall | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-debug-models | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-debug-app-server | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-debug-app-server-send-message-v2 | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-debug-prompt-input | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-debug-trace-reduce | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-debug-clear-memories | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-daemon | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-bootstrap | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-daemon-start | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-restart | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-update | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-daemon-enable-remote-control | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-disable-remote-control | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-stop | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-version | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-app-server-daemon-pid-update-loop | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-proxy | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-generate-ts | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-generate-json-schema | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-app-server-generate-internal-json-schema | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-features-list | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-features-enable | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-features-disable | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-mcp-list | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-mcp-get | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-mcp-add | 版本漂移 | nested-help | occx -h crashes Fatal error Bytes.create exit2; --help also global-order diff |
| help-mcp-remove | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-mcp-login | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-mcp-logout | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-plugin-add | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-plugin-list | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-plugin-marketplace | 版本漂移 | nested-help | only -c Deprecated + --enable/--disable wording (52baeae source verified) |
| help-plugin-marketplace-add | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-plugin-marketplace-list | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-plugin-marketplace-upgrade | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-plugin-marketplace-remove | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-plugin-remove | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-remote-control-start | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-remote-control-stop | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-remote-control-pair | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-exec-resume | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-exec-fork | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| help-exec-review | 真不同 | nested-help | help residual beyond drift (see evidence classes) |
| exec-tests-suite-replay | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| exec-tests-json-output | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| exec-tests-resume | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| exec-tests-apply-patch | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| exec-tests-auth-env | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| exec-tests-sandbox | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| exec-tests-seatbelt | blocked-live | exec-tests | macos seatbelt not executable on linux |
| exec-tests-worktree | 真不同 | exec-tests | exec auth/trust ordering + wording differs; turn not reachable |
| manifest-cli-targets | 一致 | manifests | source-level manifest tables transcribed |
| manifest-exec-arg0-targets | 一致 | manifests | source-level manifest tables transcribed |
| manifest-dependencies | 一致 | manifests | source-level manifest tables transcribed |
| manifest-bazel | 一致 | manifests | source-level manifest tables transcribed |
| build-rs-macos-link | blocked-live | build-bench | macos arm not executable on linux |
| bench-codex-help | 一致 | build-bench | --help exit0 both; byte diff counted in help entries |
| env-inventory | 一致 | env-surface | source-level env name/filter tables; values never transcribed |
| env-dotenv-filter | 一致 | env-surface | source-level env name/filter tables; values never transcribed |
| env-proxy-both-cases | 真不同 | env-surface | doctor proxy diagnostics stubbed in occx bin |
| env-credential-classification | 一致 | env-surface | source-level env name/filter tables; values never transcribed |
| unit-tests-replay | blocked-live | unit-tests | selftest replay requires build (excluded this pass) |
| doctor-reachability-plan | 一致 | doctor-probe-plans | source-level probe plan/wording tables transcribed |
| doctor-reachability-mode | 一致 | doctor-probe-plans | source-level probe plan/wording tables transcribed |
| doctor-stored-auth-issues | 一致 | doctor-probe-plans | source-level probe plan/wording tables transcribed |
| doctor-route-probe-outcome | 一致 | doctor-probe-plans | source-level probe plan/wording tables transcribed |
| doctor-probe-fallbacks | blocked-live | doctor-probe-plans | mock endpoint harness not run |
| doctor-rollout-stats-stdio | 一致 | doctor-probe-plans | source-level; windows PATHEXT arm blocked noted |
| exec-thread-start-params | 一致 | exec-thread-resolution | source-level resolution logic transcribed |
| exec-inherited-permissions | 一致 | exec-thread-resolution | source-level resolution logic transcribed |
| exec-thread-resume-params | 一致 | exec-thread-resolution | source-level resolution logic transcribed |
| exec-resume-last-resolution | 真不同 | exec-thread-resolution | exec resume --last wording/order differs at binary |
| exec-resume-named-resolution | blocked-live | exec-thread-resolution | needs seeded sessions |
| exec-turn-backfill | blocked-live | exec-thread-resolution | needs app-server pagination live |
| sandbox-launch-entries | 真不同 | debug-sandbox-launch | sandbox execution stub; oracle runs echo + panic on empty |
| sandbox-launch-profile | 一致 | debug-sandbox-launch | source-level launch plan semantics transcribed |
| sandbox-launch-backend | 一致 | debug-sandbox-launch | source-level matrix; windows arm blocked noted |
| sandbox-launch-credentials | 真不同 | debug-sandbox-launch | sandbox credential arms stubbed in bin |
| sandbox-launch-config | 一致 | debug-sandbox-launch | source-level launch plan semantics transcribed |
| remote-control-dispatch | 真不同 | remote-control-foreground | remote-control stop/pair stub; oracle executes |
| remote-control-daemon-eligible | 一致 | remote-control-foreground | source-level; windows elevated arm blocked noted |
| remote-control-foreground-setup | 一致 | remote-control-foreground | source-level foreground semantics transcribed |
| remote-control-startup-race | blocked-live | remote-control-foreground | daemon race live harness |
| remote-control-json-shapes | 一致 | remote-control-foreground | source-level foreground semantics transcribed |
| filename-norm-probe-body-modules | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |
| filename-norm-inventory-probe-bodies | 一致 | filename-norm | filesystem verified this pass: semantic names, zero serial shapes |

## Fix round 1 (2026-12-24, T3 cli)

Cli-side fixes (bin/main untouched; coordinator wires):

- Help ordering: display_order model in codex_clap
  (own field index x10, globals config 0 / enable 10 /
  disable 20, inherited first on ties) + spec orders for
  exec resume/fork/review, tui resume/fork, mcp-add bearer,
  plugin-list available, exec-server strict-config,
  app-server startup group, debug-models bundled,
  migrate-rollouts apply; archive/delete/queue trailing
  local -c (SessionArchiveConfigOverrides / queue flatten).
  Simulation over pass-1 raw captures: 47/70 pages exact
  order on common subset before per-command orders.
- Short help: two-column when longest term <= 40% width,
  else next-line; first-paragraph short help; COLUMNS width;
  help_heading groups rendered; Arguments term-width crash
  fixed (mcp add -h, sandbox -h Bytes.create).
- Long help: Possible values expansion with per-value docs.
- Usage: full usage [OPTIONS] + required args/positionals;
  smart usage for missing-required/conflict (required +
  missing + present); group missing display
  <COMMAND|--url <URL>> combined with other missing;
  requires-on-group-member reported as the group.
- Errors: conflict subject = first in argv; similar-value
  tip; positional invalid display [SHELL]; help help page;
  nested unknown-subcommand usage; multiple-times wording
  for flags and values; NonEmptyString empty = missing value.
- Completion: fish -f omitted on subcommand lines when the
  parent takes a positional (root/exec/sandbox).
- Subcommand driver (new codex_cli_subcommand_driver.ml):
  sandbox uninstall (non-Windows), update refusals,
  login status, logout, features list/enable/disable,
  execpolicy check (rules-file read + anyhow chain),
  exec startup plan (stdin notice -> trust check -> auth).
  State via effects callbacks (provider/config/tools);
  main_driver default re_execute runs it, Dispatch_exit
  carries exit code.  Verdicts for those arms stay 真不同
  until bin/main wiring + effects land.
- -c overrides validated in main_driver root_guards with
  bare "Error parsing -c overrides: ..." exit 1.

New findings registered this round (8):

| entry | verdict | category | evidence |
|---|---|---|---|
| multiple-times-wording | 一致 | clap-error | doctor --json --json / --model a --model b: fixed wording + flag check |
| non-empty-value-missing | 一致 | clap-error | queue --message '' = missing value, fixed |
| columns-width | 一致 | help-version | COLUMNS=80/200 oracle wrap width; render_help now honours COLUMNS |
| queue-help-heading | 真不同 | subcommand-help | help_heading was ignored by renderer (fixed); queue page still drift shared-args |
| fish-subcommand-no-files | 一致 | crate-goldens | fish -f only when parent has no positional, fixed |
| completion-global-insertion-order | 真不同 | crate-goldens | fish doctor globals after probe-filesystem-path, mcp-add after own args; insertion order != help display_order, not modelled |
| selftest-miniz-crash | 真不同 | crate-goldens | codex_cli_selftest crashes Char.chr in miniz_flushed_roundtrip after byte-goldens FAIL; also daemon/store/sha256/blake3 checks FAIL at head, untouched by this round |
| exec-stdin-notice-drift | 版本漂移 | subcommand-output | oracle "Reading additional input from stdin..." vs source "...Close stdin to start the turn."; spec follows source |

Blocked-live unchanged (54): no blocked entry became
executable this round; driver effects for auth/feature/
execpolicy state remain other-track wiring, not blocked-live.

## Fix round 2 (2026-12-24, T3 cli) + pass-3 acceptance

Baseline: pass-2 record cli true differences 147.  This round
worked the effects-injection interface and exec startup order
clusters.  Binary probes re-run against oracle
0.164.0-alpha.9 (isolated CODEX_HOME under
~/workspace/occx-scan-home/cli2, stdin closed, dead proxy):
47-case matrix, byte-exact on 13 (was 5 at head 353e9336).

Cli-side fixes (bin/main untouched; coordinator wires):

- Effects interface completed in codex_cli_subcommand_driver:
  codex_home, mcp names/list/get/add/remove/login/logout,
  plugin/marketplace list, session_action (archive/unarchive/
  delete/queue with `Not_found), clear_memories, debug_models,
  doctor, print_startup_config, remote_control_stop,
  daemon_socket_reachable, tty state, read_stdin,
  git_credential_token.  Default effects compute upstream
  empty states cli-side (no MCP servers, no marketplaces,
  plugin list empty, daemon socket absent, clear-memories
  no-db, remote-control not running); populated state is the
  owning track's callback.
- New driver arms: mcp list/get/add/remove/login/logout
  not-found wording per arm/stream, plugin list, marketplace
  list, archive/unarchive/delete/queue not-found, remote-
  control stop/pair, app-server websocket-auth guard
  (try_into_settings order) + --print-startup-config,
  app-server daemon connect-error chain, debug clear-memories/
  models, doctor outcome, responses-api-proxy empty-stdin
  refusal, login --with-api-key/--with-access-token stdin
  guards, agents/resume/fork/app terminal guards.
- Exec startup as executable driver (run_exec_startup):
  launch-flag guards -> -c parse (bare "Error parsing -c
  overrides:") -> config load warnings -> login restrictions
  -> prompt/stdin notices -> trust check -> auth
  ("Not logged in. Run `codex login` or set CODEX_API_KEY.").
  Streaming print_err effect; Exec_proceed carries resolved
  prompt+cwd.  Verdicts stay 真不同 until bin/main sequences
  run_exec through it (currently auth-first occx wording).
- Root dispatch guards as outcome (root_guard_outcome) +
  main_driver.root_guards extraction fixes (app-server sub,
  remote-control name, debug prompt-input profile, fork
  session/last, exec kind, per-arm remote rejection).
  bin/main still bypasses both; guard entries stay 真不同
  until wired.
- Bare required-subcommand groups (features/mcp/plugin/
  plugin marketplace/debug/debug app-server/app-server daemon/
  execpolicy): short help to stderr exit 2; with local args
  the requires-a-subcommand error now names [subcommands: ...].
  Residual diff is -c/--enable/--disable wording drift only.

Verdict flips at binary level this round (default effects,
current bin/main): archive-delete-messages, plugin-list-json,
remote-control-dispatch, itest-debug-clear-memories:
真不同 -> 一致 (empty/not-found states byte-exact; populated
success paths remain effects).  mcp list empty, resume/fork
--last tty guard byte-exact inside still-真不同 entries
(mcp-list-and-add-validation add arm pending effects).

New findings registered this round (2):

| entry | verdict | category | evidence |
|---|---|---|---|
| bare-group-help | 版本漂移 | subcommand-help | 8 groups short-help stderr exit2; residual -c Deprecated + Equivalent-sentence drift |
| features-list-default-effects | 真不同 | subcommand-output | feature_rows unwired: driver returns Not_cli_owned, bin stub exit1 (was empty stdout exit0); flips when config registry injected |

Counts: true 147 -> 143 net (-4 flips, +0 new true beyond the
already-counted features-list), drift +1 (bare-group-help),
blocked-live unchanged 54, no 一致 -> 真不同 flips.
Pending-wiring flips once bin/main injects effects + guards +
exec startup (cli-side done): remote-reject-names,
strict-config-reject, worktree-reject-table, profile-v2-guard,
cloud-exec-guard, agents-launch-guards,
app-server-startup-guards, ws-auth-no-mode-flags,
login-status, logout, features-list, mcp-list-and-add-
validation, doctor-human-report, doctor-json-report,
debug-models-bundled, exec-tests-* (7), queue-validation.

## Fix round 3 (2026-12-24, T3 cli) + pass-4 acceptance

Baseline: pass-3 cli true differences 143 (net).  Root wiring
(e68162df) landed root guards/effects/exec startup in bin/main;
this round measured that wiring against oracle
0.164.0-alpha.9 and fixed the cli-side residuals.  Probes:
isolated CODEX_HOME under ~/workspace/occx-scan-home/cli3,
stdin closed, dead proxy, TERM=xterm-256color; effects matrix
30 cases against the head binary (21 exact before fixes),
guards/exec 25, remote-reject 19, -c wording 16, session 9,
queue 10, required-args 7, value-validation 12, misc 13,
help tree 150 pages + completion/version.  Post-fix re-probes
ran against a cli-library probe executable (parse +
root_guard_outcome + driver default effects) because the
shared main.exe rebuild is blocked by a sibling track's
uncommitted tools breakage (codex_mcp_http_client.ml type
error) and the shared _build lock; bin-effect cases measured
pre-fix at head are marked as such.  Cli library + selftest
build clean (@occx/lib/cli/all, separate build dir).

Cli-side fixes this round:

- Clap renderer: single-paragraph long_help/long_about strips
  the trailing period (doc-comment rule; multi-paragraph keeps
  it); short-help two-column threshold is help_col <= 40% of
  width (agents/queue next-line at 100); after_help wraps at
  help width (sandbox uninstall); help-subcommand descend
  accumulates ancestor globals (help exec resume ==
  exec resume --help byte-identical internally).
- Clap validation: requires closure in usage + missing-required
  (exec-server forward names --remote/--environment-id/
  --connect), missing aggregated transitively, present
  positional displays <COMMAND>..., smart-usage declaration
  order, group requirement display
  <--startup-oauth|--print-startup-config>, conflicts over
  inherited args.  ClientInfo serde columns/messages exact
  (missing-field, integer value, ident, trailing comma,
  key-must-be-string).
- Spec: exec shared model/bypass-approvals/bypass-hook-trust/
  worktree are global (mark_exec_global_args) with hidden
  worktree shadows on exec resume/review; remote-control
  --json display_order 5; sandbox uninstall text is after_help;
  exec-server --linux-sandbox-pid-namespace is FromStr
  ("expected 'isolate' or 'inherit'"), not ValueEnum;
  resume/fork carry --version (TuiCli flatten), version display
  name recorded (codex-cli-resume/-fork/-exec) and applied in
  main_driver.
- Dispatch/driver: per-arm -c override wording table (bare /
  anyhow Invalid override / failed to parse / ignored arms),
  guard order remote/profile/strict before -c; remote-reject
  names nested (codex features list) and archive/delete/
  unarchive/queue accept root --remote; root tty guard
  ("Error: stdin is not a terminal") after -c; plugin list
  --json empty shape {"installed":[],"available":[]} and
  marketplace list --json {"marketplaces": []} normalised
  cli-side (root-wiring regression); session arms: delete
  --force requires UUID, UUID-target not-found wording
  (failed to archive/delete/unarchive session; delete without
  --force keeps name-style message), queue UUID RPC chain,
  queue restricted-option validation (source; oracle
  acceptance of --model/--sandbox/--oss/-c model/--cd+--remote/
  --resume is version drift), explicit --remote session
  connect probe with per-arm failure wording (queue full
  chain, others short); remote-control stop --json completed
  to full LifecycleOutput shape cli-side.

Verdict flips measured (pass-4):

- 真不同 -> 一致 (17): login-status, logout,
  mcp-list-and-add-validation (empty/not-found arms),
  ws-auth-no-mode-flags, ws-auth-sha256-arg, startup-print-ok,
  sandbox-unsupported-os, update-refusals, marketplace-list,
  archive-delete-messages, remote-reject-names,
  strict-config-reject, worktree-reject-table,
  agents-launch-guards, app-server-startup-guards,
  queue-validation, plugin-list-json (regressed by root
  wiring to bare [], fixed cli-side; populated plugin state
  remains effects).
- 真不同 -> 版本漂移 (6): profile-v2-guard (migrate-nfs-db
  wording added in source), cloud-exec-guard (oracle has no
  --cloud; root tty guard now exact), features-list +
  features-list-default-effects (registry drift, format
  identical), debug-models-bundled + itest-debug-models
  (catalog drift: 15 vs 11 models, schema keys; key order
  otherwise same).
- Expected ~20 root-wiring flips vs measured: 23 entries left
  真不同 (17 to 一致, 6 to 版本漂移).  doctor-human-report /
  doctor-json-report stay 真不同 (root effect runs a subset
  of checks: 2331B vs 8895B human, 3450B vs 14310B json;
  full assembly is the root effect's, producers exist in
  codex_doctor).  exec-tests-* (7) stay 真不同: exec startup
  sequencing now correct (only the stdin-notice wording
  drift remains pre-turn), but turn/event surfaces are not
  reachable byte-exact yet.

Help tree pass-4: 150 pages, 3 byte-exact, 107 drift-only
after stripping registered drift lines (-c Deprecated wording,
--enable/--disable Equivalent sentence, cloud/apply/
migrate-nfs-db/git-credential command-set, new flags);
remaining 43 are drift-contaminated reorder residuals
(exec/exec-resume/fork/review, queue, app-server,
exec-server, cloud/apply/migrate-nfs-db pages absent or
smaller in oracle).  No true help residual found in the
small-residual pages.  Completion 5 shells stay 真不同
(completion-5-shells, completion-arg-ordering,
completion-global-insertion-order): diffs are drift +
mut_arg/insertion ordering, cannot flip before version
parity; not reworked this round.

New findings registered this round (4):

| entry | verdict | category | evidence |
|---|---|---|---|
| app-server-proxy-stub | 真不同 | subcommand-output | app-server proxy --sock relative.sock: oracle connect-error chain, occx bin stub (driver Not_cli_owned) |
| bin-version-name | 真不同 | help-version | bin prints root version line for exec/resume/fork --version; cli records codex-cli-<sub> name, main_driver applies it, bin direct Version arm does not |
| exec-resume-stdin-notice-drift | 版本漂移 | exec-startup | exec resume --last with piped stdin: source prints stdin notice (OptionalAppend), oracle does not |
| startup-mode-group-display-drift | 版本漂移 | clap-error | valid --startup-client-info: occx missing <--startup-oauth\|--print-startup-config> (source group), oracle missing --print-startup-config only |

Counts: cli true 143 -> 122 net (-17 to 一致, -6 to 版本漂移,
+2 new true), drift +8 (6 flips + 2 new), blocked-live
unchanged.  Selftest: new checks pass (forward closure,
client-info column, pid-namespace, exec globals, session
wording, plugin/marketplace json, -c arms); pre-existing
failures unchanged (daemon json order, store fallback,
sha256, blake3, byte goldens, miniz Char.chr crash;
selftest-miniz-crash already registered).  Registry .ml
tables not synced this round (verdict md is the record, as
in rounds 1-2).

## Fix round 4 (2026-12-24, T3 cli) + pass-5 acceptance

Baseline: pass-4 cli true differences 122 (370 registered:
一致 157, 版本漂移 37, 真不同 122, blocked-live 54).  Probes:
isolated CODEX_HOME under ~/workspace/occx-scan-home/cli4,
stdin closed, dead proxy, TERM=xterm-256color; head binary
(721ecc94) for execpolicy/help/completion surfaces, cli-library
probe executable (parse + root_guard_outcome + driver default
effects) for the cli-side fixes, because sibling tracks'
uncommitted breakage (provider/appserver/config) blocks the
shared main.exe rebuild this round.  Cli library + selftest
build clean (@occx/lib/cli/all).

Cli-side fixes this round:

- Completion ordering modelled as clap_complete actually emits:
  value-taking args before flags (stable partition) in the
  zsh/fish/elvish/powershell generators, upstream mut_arg
  reinsertion (tui mark_tui_args bypass-then-approve after
  add-dir on root/resume/fork; exec mark_exec_global_args
  model/bypass/bypass-hook/worktree after add-dir; defer
  hide_worktree on exec resume/fork/review), powershell
  subcommands are ParameterValue (was ParameterName), zsh
  exclusions only in the declared conflicts_with direction
  (no reciprocal closure).  Fish common-set order vs oracle:
  39/61 conditions differed, now 0/61; zsh/elvish/powershell
  root sequences match modulo drift flags.
- app-server proxy arm in the subcommand driver
  (cli/src/app_server_proxy.rs): unix connect (default
  <codex_home>/app-server-control/app-server-control.sock),
  anyhow connect chain, bidirectional stdio relay with
  half-close.  Byte-exact on relative/default missing socket;
  live echo-socket relay identical to oracle.
- code-mode-host value parser is clap Error::raw: bare
  "error: <msg>" with no trailing newline and no URL echo
  (credentials/path/query/fragment/scheme arms byte-exact).
- Doctor full assembly (new codex_cli_doctor_assembly.ml,
  91st .ml in this partition, semantic name, under cap):
  all 21 Linux checks in build_report order, local probes
  (os-release, PATH, statvfs disk, git, terminal, state DB
  paths, rollout scan, daemon files, version cache) and
  classified network probes (provider reachability, websocket,
  latest-version; proxy-env aware, bounded connect).
  config/auth/mcp checks, feature rows, approval policy,
  sandbox helper path and version enter via inputs; driver
  default doctor effect runs the assembly with empty-config
  defaults.  Probe vs oracle: human 8827B vs 8896B, JSON
  13060B vs 14312B; residual is version/exe/home identity,
  feature-flag rows + load ms (root inputs), durationMs, and
  the DNS detail (below).  doctor-human-report /
  doctor-json-report / env-proxy-both-cases stay 真不同 at
  binary level until bin/main's doctor effect adopts the
  assembly (root supply, see below).
- Spec: app-server declaration order cloud-skills-snapshot
  before code-mode-host (help + completion).
- Filename inventory synced to 91 .ml (subcommand_driver +
  doctor_assembly were missing); scan-registry count strings
  updated (76/81/89 -> 91).

Verdict flips measured (pass-5):

- 真不同 -> 一致 (11): app-server-proxy-stub,
  host-credentials-redacted, host-reject-table,
  execpolicy-check-allow, execpolicy-check-no-match,
  execpolicy-check-pretty, execpolicy-check-missing-rules,
  execpolicy-check-missing-file, execpolicy-trailing-command
  (execpolicy arms byte-exact at head binary; parse-error
  wording remains tools-owned, itest-execpolicy-check stays
  真不同), filename-norm-inventory-grown,
  filename-norm-inventory-adjacent-tests.
- 真不同 -> 版本漂移 (4): completion-5-shells,
  completion-arg-ordering, completion-global-insertion-order
  (ordering now matches; residual is drift command-set/
  wording/new flags), help-app-server (residual is drift
  flags + -c/--enable wording).

New findings registered this round (2):

| entry | verdict | category | evidence |
|---|---|---|---|
| doctor-dns-lookup | 真不同 | subcommand-output | websocket DNS detail: occx gethostbyname succeeds, oracle lookup failed in dead-proxy env |
| doctor-duration-ms | 真不同 | subcommand-output | doctor JSON durationMs always 0 in assembly; oracle per-check timings |

Counts: cli true 122 -> 109 net (-11 to 一致, -4 to 版本漂移,
+2 new true), registered 370 -> 372 (一致 168, 版本漂移 41,
真不同 109, blocked-live 54).  Selftest: new round-4 checks
pass (fish ordering, powershell ParameterValue, zsh exclusion
direction, host raw error, doctor assembly 21/4 check sets,
inventory 91); pre-existing failures unchanged (daemon json
order, store fallback, sha256, blake3, byte goldens, miniz
Char.chr crash).  Registry .ml tables not synced this round
(verdict md is the record, as in rounds 1-3).

Root supply needed (coordinator): bin/main doctor_outcome
replace subset checks with Doctor_assembly.outcome (pass
version, config/auth/mcp checks, feature rows, load ms,
approval policy, linux-sandbox helper path) -- flips
doctor-human-report/doctor-json-report/env-proxy-both-cases;
bin Version arm use Clap.last_version_name (bin-version-name,
unchanged from round 3); tools execpolicy parse-error
starlark wording (execpolicy-check-parse-error shape).

## Fix round 5 (2026-12-24, T3 cli) + pass-6 acceptance

Baseline: pass-5 cli 372 registered (一致 168, 版本漂移 41,
真不同 109, blocked-live 54).  Probes: isolated CODEX_HOME
under ~/workspace/occx-scan-home/cli5, stdin closed, dead
proxy 127.0.0.1:18301, TERM=xterm-256color; head binary for
help/exec surfaces, cli-library probe executable (doctor
assembly outcome, parse errors) for cli-side fixes, because
bin/main is coordinator-owned and its doctor effect has not
adopted the assembly yet.  Cli library + selftest build clean
in a separate build dir; selftest now runs to completion:
398 checks, 0 failures (was 5 FAIL + Char.chr crash).

Cli-side fixes this round:

- Doctor assembly: DNS detail is the upstream
  dns_address_family_details shape ("DNS: N IPv4, M IPv6,
  first IPv4/IPv6/none" via getaddrinfo, failure arm wording
  unchanged); every check is timed (run_sync/run_async
  elapsed -> durationMs; network-only config check carries
  config_load_ms); --network-only order corrected to
  config/network/websocket/reachability (doctor/network.rs).
  Assembly vs oracle JSON: 21 checks, residual is identity
  (exe/home/cwd), feature-flag rows + load ms (root inputs),
  disk/terminal-title cwd effects, and the DNS resolver
  difference below.  doctor-human-report / doctor-json-report
  / env-proxy-both-cases stay 真不同 at binary level until
  bin/main adopts Doctor_assembly.outcome (root supply).
- Clap smart usage: missing-required/conflict usage now
  includes optional positionals (exec fork <SESSION_ID>
  [PROMPT], exec review --uncommitted [PROMPT]);
  unknown-flag errors use smart usage over present-at-this-
  level + suggested args (doctor --jso -> "Usage: codex
  doctor --json"; doctor --summary --unknown -> "--summary";
  nothing used or unexpected positional keeps full usage);
  unexpected-value-for-flag likewise (doctor --json=x,
  doctor --help=x, resume --version=x); missing-required
  aggregates present-arg requires with plain required args
  (exec-server forward --remote reports --environment-id and
  --connect together).
- Spec: responses-api-proxy gains the five GitHub OIDC args
  (github-oidc requires_all the other four, each requires
  github-oidc) transcribed from responses-api-proxy/src/lib.rs;
  help order and requires errors match oracle.
- Exec startup: top-level [codex; review] accepted as review
  (cli/src/main.rs rewrites it to exec review); routing it
  through run_exec_startup in bin/main is root supply.
- Goldens/crypto: SHA-256 K[37] typo (766a0abc -> 766a0abb)
  fixed the sha256/byte-goldens failures; bn_of_int was
  single-byte (Char.chr crash on x25519 a24=121665, the
  selftest-miniz-crash root cause -- miniz itself passed);
  daemon/marketplace JSON double-quoting (json_escape already
  quotes); blake3/sha512 golden expected tails corrected to
  the published vectors (implementations were right);
  store same-release selftest fixture made stateful
  (current <> before on re-read, matching store.rs);
  integration-test line inventory 16744 -> 17441 (table was
  right, constant stale); deflate optimal-parse match search
  stops once every length has its nearest distance
  (semantics unchanged, selftest deflate goldens no longer
  time out; p521 goldens remain the slow part at ~41s).

Verdict flips measured (pass-6):

- 真不同 -> 版本漂移 (58): the whole help tree re-measured
  (148 pages --help/-h vs oracle, drift lines stripped:
  90 pages drift-only, every residual line on the other 58
  pages is a registered drift item -- command-set
  apply/cloud removed, migrate-nfs-db/git-credential added,
  --cloud/--env, exec/app-server/exec-server new flags,
  queue restricted options, worktree hidden, auto-review /
  agents / update wording, doctor --network-only, sandbox
  --transparent-tcp, -c/--enable/--disable wording).
  Entries: root-help, root-long-help, subcommand-help-tree,
  help-ws-auth-flags, tui-auto-review-help,
  tui-no-alt-screen-long-help, queue-help-heading, all 23
  subcommand-help entries, all 28 nested-help entries.
- 真不同 -> 一致 (3): selftest-miniz-crash (selftest green
  398/0), doctor-duration-ms (per-check elapsed wired;
  values are run-dependent by construction),
  anyhow-error-chain (-c override and execpolicy chains
  byte-exact at head binary).

New findings registered this round (7):

| entry | verdict | category | evidence |
|---|---|---|---|
| smart-usage-present-suggested | 一致 | clap-error | unknown-flag/unexpected-value smart usage over present+suggested, fixed + selftest |
| responses-proxy-oidc-args | 一致 | subcommand-help | five OIDC args were missing from spec, added; help/requires match oracle |
| goldens-vector-tails | 一致 | crate-goldens | sha256 K37, sha512/blake3 expected tails, daemon JSON double-quote, store fixture, integration lines; selftest 398/0 |
| top-level-review-routing | 真不同 | subcommand-output | codex review: oracle review-target error, occx bin stub; cli startup accepts [codex;review], bin routing is root supply |
| path-aliases-tmp-warning | 真不同 | exit-streams | CODEX_HOME under /tmp: oracle warns PATH aliases refused under temporary dir, occx silent (arg0/root) |
| unexpected-value-group-usage | 真不同 | clap-error | doctor --summary --json=x: oracle group alternation usage, occx lists used+flag |
| missing-required-transitive-order | 真不同 | clap-error | responses-api-proxy --oidc-audience x: oracle missing order identity/service/request/github, occx declaration order |

Counts: cli true 109 -> 52 net (-58 to 版本漂移, -3 to 一致,
+4 new true), registered 372 -> 379 (一致 174, 版本漂移 99,
真不同 52, blocked-live 54).  doctor-dns-lookup stays 真不同:
the format is now upstream, but in this cell the oracle's
resolver fails ("lookup failed ... Try again", 5s websocket
duration) while getaddrinfo succeeds (1 IPv4) -- a resolver
environment difference, not a format difference; recheck on
a host where the oracle resolver works.  Remaining true
clusters: integration suites (12) + exec tests (7) turn
surfaces, doctor binary assembly adoption (3 + dns),
standalone/root wiring (6), sandbox launch (2), startup
identity/oauth (3), miniz/serde goldens (2), broken-pipe /
arg0 / legacy-keys / execpolicy parse wording (tools/root).

Root supply needed (coordinator): bin/main doctor_outcome
adopt Doctor_assembly.outcome with real inputs (version,
config/auth/mcp checks, feature rows, load ms, approval
policy, linux-sandbox helper) -- flips doctor-human-report/
doctor-json-report/env-proxy-both-cases; bin route top-level
review through run_exec_startup (top-level-review-routing);
bin Version arm use Clap.last_version_name (bin-version-name,
unchanged); arg0 PATH-alias creation + /tmp refusal warning
(path-aliases-tmp-warning, arg0-helper-dispatch); tools
execpolicy parse-error starlark wording.

## Fix round 6 (2026-12-24, T3 cli) + pass-7 acceptance

Baseline: pass-6 cli 379 registered (一致 174, 版本漂移 99,
真不同 52, blocked-live 54).  Probes: isolated CODEX_HOME
under ~/workspace/occx-scan-home/cli6, stdin closed, dead
proxy 127.0.0.1:18301, TERM=xterm-256color; oracle
0.164.0-alpha.9 vs a cli-library probe executable (parse
facade) because sibling tracks' uncommitted breakage
(appserver syntax error) blocks the shared main.exe rebuild
in a separate build dir; cli library + selftest build clean
there, selftest 429 checks, 0 failures.  Error-surface
matrix 64 cases: 61 byte-exact, 3 diffs are doctor
--network-only group-member drift only; second matrix 52
cases: 46 exact, 4 drift (tcp-tunnel/git-credential/cloud
command-set), 2 parsed-skip.

Cli-side fixes this round:

- Clap smart usage ordering modelled as clap actually emits:
  caller order preserved (unknown-flag usage keeps argv order,
  doctor --summary --json --unknown; suggested arg last),
  present positional in required form suppresses the optional
  form (sandbox missing-required no longer duplicates
  [COMMAND]... after <COMMAND>...).
- Unexpected-value usage: only prior flag args appear (prior
  value args dropped: doctor -c k=v --json=x, resume
  --model m --last=x); a prior flag in the command's implicit
  derive group renders the group alternation (new
  usage_group annotation on doctor/login/mcp list/mcp get/
  plugin list/plugin marketplace list/debug models/exec
  resume/exec review, member displays incl. --api-key
  [<API_KEY>]); an outside flag (--help, exec-resume --json)
  precedes the group.  Doctor group residual is the
  --network-only member (source) vs oracle: drift.
- Missing-required gather order: plain required args seed
  the set with their requires closure inserted before them
  (forward --remote/--environment-id/--connect); present
  args' requires gather post-order in reverse argv order, a
  present requirement entering without expansion (OIDC:
  --oidc-audience x lists identity/service/request-url/
  --github-oidc, usage in gather order; --github-oidc alone
  and with audience both exact; exec-server
  --use-agent-identity-auth lists environment before
  remote).  Group/positional/required-unless missing
  aggregate into the same error (mcp add
  --bearer-token-env-var X now also lists <NAME>).
- A global arg supplied before the subcommand does not
  satisfy requirements at the subcommand level (clap parent
  matcher): exec-server --remote URL --environment-id e
  forward --connect ws://x reports both missing, byte-exact.
- Conflicts unified over args+positionals with argv subject:
  exec review --uncommitted PROMPT vs PROMPT --uncommitted,
  resume --last SESSION_ID PROMPT (subject --last, other
  [PROMPT], usage --last <SESSION_ID> [PROMPT]) and the
  reverse order, sandbox state-json vs --cd usage
  <COMMAND>...; exec review prompt conflict now detected
  (was parsed through to exec startup).
- Multi-value arg display carries the ellipsis
  (--image <FILE>... in missing-value errors, root/resume/
  debug prompt-input).
- Login driver order transcribed from cli/src/main.rs:
  both credential sources -> "Choose one login credential
  source..." exit 1; device-auth arm before the deprecated
  --api-key arm, which precedes the stdin-secret arms
  (login --with-api-key --api-key x now deprecated message,
  was stdin read).
- arg0 prepare_path_env now validates CODEX_HOME against
  the system temp dir before alias preparation
  (validate_codex_home_for_aliases was dead code); warning
  wording is source 52baeae, oracle wording differs
  ("Refusing to create helper binaries under temporary
  dir..."), so path-aliases-tmp-warning stays 真不同 until
  bin/main calls prepare_path_env, then residual is drift.
- Doctor assembly DNS detail: IPv4 counted by address
  family (OCaml ADDR_INET also matches IPv6) and identical
  addresses deduplicated.  doctor-dns-lookup stays 真不同
  (oracle resolver fails in this cell, assembly adoption is
  root supply).

Verdict flips measured (pass-7):

- 真不同 -> 一致 (1): missing-required-transitive-order.
- 真不同 -> 版本漂移 (1): unexpected-value-group-usage
  (group rendering exact; doctor member --network-only is
  source-vs-oracle drift).

New findings registered this round (7, all fixed same round):

| entry | verdict | category | evidence |
|---|---|---|---|
| smart-usage-argv-order | 一致 | clap-error | unknown-flag usage argv order; unexpected-value drops prior value args |
| sandbox-smart-usage-duplicate-command | 一致 | clap-error | sandbox --cd /tmp -- echo usage <COMMAND>... once |
| positional-conflict-subject | 一致 | clap-error | review/resume prompt conflict subject+usage both orders |
| login-credential-source-order | 一致 | subcommand-output | both-sources and --api-key precedence wording |
| multi-image-missing-value-display | 一致 | clap-error | --image <FILE>... missing-value display |
| mcp-add-bearer-name-aggregate | 一致 | clap-error | bearer missing aggregates <COMMAND\|--url> + <NAME> |
| global-before-subcommand-requires | 一致 | clap-error | exec-server globals before forward do not satisfy requires |

Counts: cli true 52 -> 50 net (-1 to 一致, -1 to 版本漂移,
+0 new true), registered 379 -> 386 (一致 182, 版本漂移
100, 真不同 50, blocked-live 54).  Remaining true clusters
unchanged in shape: integration suites (12) + exec tests
(7) turn surfaces, doctor binary assembly adoption
(3 + dns), standalone/root wiring (6), sandbox launch (2),
startup identity/oauth (3), miniz/serde goldens (2),
broken-pipe / arg0 / legacy-keys / execpolicy parse
wording (tools/root/sandbox), top-level review routing and
bin version name (root).  Registry .ml tables not synced
this round (verdict md is the record, as in rounds 1-5).

Root supply needed (coordinator): bin/main doctor_outcome
adopt Doctor_assembly.outcome with real inputs (unchanged,
flips doctor-human-report/doctor-json-report/
env-proxy-both-cases); bin route top-level review through
run_exec_startup (top-level-review-routing, unchanged); bin
Version arm use Clap.last_version_name (bin-version-name,
unchanged); bin call Arg0.prepare_path_env at startup
(path-aliases-tmp-warning, arg0-helper-dispatch; cli side
now validates); tools/sandbox execpolicy parse-error
starlark wording (unchanged).

## Fix round 7 (2026-12-24, T3 cli) + pass-8 acceptance

Baseline: pass-7 cli 386 registered (一致 182, 版本漂移 100,
真不同 50, blocked-live 54).  Probes: isolated CODEX_HOME
under ~/workspace/occx-scan-home/cli7, stdin closed, dead
proxy 127.0.0.1:18301 (all proxy vars), credential env
stripped, TERM=xterm-256color; oracle 0.164.0-alpha.9 vs
main.exe built in cli7-build from the working tree (cli
library + selftest build clean there; selftest 442 checks,
0 failures).

Cli-side fixes this round:

- Top-level `codex review` conversion in the parse facade
  (cli/src/main.rs Subcommand::Review arm): a successfully
  parsed review is rewritten to command_path
  [codex; exec; review] with a synthetic top_level_review
  occurrence marker, so bin dispatch routes it through
  run_exec_startup exactly like `codex exec review`; help,
  version and clap errors keep the `codex review` surface
  (they fire during parsing, before the conversion).  The
  pre-conversion guard upstream runs first
  (reject_remote_mode_for_subcommand "review") is applied in
  run_exec_startup and root_guard_outcome via the marker.
  Measured byte-exact vs oracle: review (no target),
  --remote review, --profile p review; review --uncommitted
  now reaches the identical occx startup as exec review
  --uncommitted (residual auth/turn surface is the exec-tests
  cluster, oracle turn unreachable offline).
- Root-supply facades (bin one-liners, registered below):
  Cli.version_line root_line replaces the name word with the
  parser-recorded last_version_name (codex-cli-exec etc.);
  Cli.prepare_path_env_at_startup resolves CODEX_HOME
  (env else ~/.codex), calls Arg0.prepare_path_env, prepends
  the alias dir to PATH via putenv and retains the guard;
  Doctor_assembly.outcome_of_matches inputs m reads the
  doctor flags (--json/--summary/--all/--ascii/
  --network-only) and returns the driver outcome shape.
  Doctor assembly re-measured vs oracle JSON: 21/21 check
  ids, statuses and summaries identical; residual detail is
  root inputs (enabled feature flags row), identity
  (exe/home/cwd), durationMs and the DNS resolver difference
  (doctor-dns-lookup unchanged).  Binary doctor still runs
  the subset effect (2362B vs 8872B human, 3496B vs 14315B
  JSON), so doctor entries stay 真不同 until bin adopts.
- Plugin add/remove selector validation in the subcommand
  driver (plugin_cmd.rs parse_plugin_selection +
  core-plugin-common validate_plugin_segment): missing
  marketplace, marketplace mismatch and invalid segment
  wording byte-exact vs oracle (4 cases); a valid selection
  stays Not_cli_owned (marketplace/plugin state effects are
  config-track; plugin add foo@bar / remove foo@bar still
  stub at binary level, integration-plugin unchanged).
- Clap unknown-long-flag tips: a trailing var-arg positional
  earns the pass-as-value tip in addition to the
  similar-argument tip (sandbox --state-json now byte-exact,
  both tips; review --version residual is --verbosity drift).

Verdict flips measured (pass-8):

- 真不同 -> 一致 (2): top-level-review-routing (above),
  itest-debug-clear-memories (executes; stdout identical
  modulo CODEX_HOME identity, exit 0 both).

New findings registered this round (2, both fixed same round):

| entry | verdict | category | evidence |
|---|---|---|---|
| plugin-selection-validation | 一致 | subcommand-output | add/remove selector errors byte-exact (requires/mismatch/invalid segment) |
| sandbox-unknown-flag-both-tips | 一致 | clap-error | sandbox --state-json: similar + pass-as-value tips, byte-exact |

Counts: cli true 50 -> 48 net (-2 to 一致, +0 new true),
registered 386 -> 388 (一致 186, 版本漂移 100, 真不同 48,
blocked-live 54).  Remaining true clusters unchanged in
shape: integration suites (12) + exec tests (7) turn
surfaces, doctor binary assembly adoption (3 + dns),
standalone/root wiring (6), sandbox launch (2), startup
identity/oauth (3), miniz/serde goldens (2), broken-pipe /
arg0 / legacy-keys / execpolicy parse wording
(tools/root/sandbox), bin version name (root).  Registry .ml
tables not synced this round (verdict md is the record, as
in rounds 1-6).

Root supply needed (coordinator), each now a bin one-liner:
bin Version arm print Cli.version_line
Codex_version.version_line (bin-version-name); bin call
Cli.prepare_path_env_at_startup () after arg0 helper
dispatch, before parse (path-aliases-tmp-warning then
residual is wording drift, arg0-helper-dispatch; apply_patch
argv0 no-arg usage/exit is Daemon_helper_bodies' two-line
usage exit 2, bin currently one line exit 1, stdin patch
mode also bin); bin doctor effect adopt
Doctor_assembly.outcome_of_matches with real inputs
(version, config/auth/mcp checks, feature rows, load ms,
approval policy, linux-sandbox helper) -- flips
doctor-human-report/doctor-json-report/env-proxy-both-cases;
tools/sandbox execpolicy parse-error starlark wording
(unchanged).

## Fix round 8 (2026-12-24, T3 cli) + pass-9 acceptance

Baseline: pass-8 cli 388 registered (一致 186, 版本漂移 100,
真不同 48, blocked-live 54), root 901db8ff (sandbox arm,
version_line, prepare_path_env_at_startup).  Probes: isolated
CODEX_HOME under ~/workspace/occx-scan-home/cli8, stdin closed,
dead proxy 127.0.0.1:18301, TERM=xterm-256color; oracle
0.164.0-alpha.9 vs main.exe built in cli8-build from the
working tree (full main build does not fit the 512M /tmp
tmpfs; cli library + selftest built in /tmp/occx-build-cli,
selftest 451 checks, 0 failures).  Toolchain vanished once
mid-round; restored via occx-toolchain/restore-toolchain.sh.

Pass-9 acceptance of root wiring (901db8ff), measured:

- bin-version-name 真不同 -> 一致: --version, exec --version,
  resume --version, fork --version byte-exact.  exec
  resume/fork/review --version stay clap errors both sides;
  the similar-argument tip names --verbosity (source-new
  flag), registered drift, not a version-name residual.
- path-aliases-tmp-warning 真不同 -> 版本漂移: existing
  CODEX_HOME under /tmp warns both sides, wording is source
  52baeae vs oracle ("Refusing to create helper binaries
  under temporary dir...").  Nonexistent /tmp home: occx
  warns (source validate starts_with), oracle silent; drift.
- sandbox arm: sandbox -- echo hello, /etc write refusal,
  exit-3 propagation byte-exact.  sandbox-launch-entries
  stays 真不同: empty command oracle panics rc101
  ("No command specified to execute.", linux_run_main.rs
  :152) vs occx rc1 "Error: sandbox command must not be
  empty"; unknown command both panic rc101 but panic line
  and "(os error 2)" suffix differ (sandbox track/root).

Cli-side fixes this round:

- Doctor assembly adoption supply, detail-level: config.load
  details now in doctor.rs config_check +
  feature_flag_details + config_toml_details order (scope,
  thread overrides, CODEX_HOME, cwd, model, provider, TUI
  mode, log/sqlite, mcp, feature rows with display_list
  "none", legacy usages, config.toml path + parse/missing,
  startup-warning counts + rows with Warning status,
  configuration load ms last); auth.credentials default
  carries the upstream detail prefix (storage mode, auth
  file, auth env vars present, model-provider-requires row)
  and the provider-specific env-key arms; inputs extended
  (feature_flag_overrides is now the "key=bool" row list,
  legacy_feature_usages, startup_warnings, tui_fullscreen,
  auth_storage_mode, provider_requires_openai_auth,
  provider_env_key[_instructions]) so root adoption is
  still one outcome_of_matches call; installation PATH
  codex entries deduplicated (codex_path_entries).  Binary
  doctor still runs the subset effect (3248B vs 12927B
  JSON), so doctor-human-report / doctor-json-report /
  env-proxy-both-cases / doctor-dns-lookup stay 真不同
  until bin adopts; oracle auth details lack the
  provider-requires row and oracle DNS lookup fails in this
  cell -- drift/resolver notes unchanged.
- Exec/review startup (exec/src/lib.rs initial_operation):
  review custom prompt now goes through resolve_prompt
  semantics (literal prompt ignores piped stdin and is
  trimmed, "-" forces stdin, empty/whitespace bails
  "Review prompt cannot be empty" byte-exact); the
  --commit --title lookup used the wrong arg id ("title"
  vs spec "commit_title") and dropped the title; fork with
  no prompt is ForkOnly (was stdin-required) with the
  images / output-options / ephemeral guard wording
  (ephemeral byte-exact vs oracle; fork-only then reaches
  the auth effect, oracle reaches thread/fork -- root/
  provider residual); plain/resume load_output_schema now
  runs in startup after prompt resolution with Rust io
  wording ("Failed to read output schema file ...: No such
  file or directory (os error 2)"; the only oracle diff is
  the stdin-notice suffix, source drift).  Review routing
  residual re-measured: review / exec review no-target,
  --remote review, review --profile, review --output-schema
  unknown-flag all byte-exact; review targets and custom
  prompts reach occx auth exit (62B) where oracle starts
  the turn and retries -- exec-tests cluster, root/provider
  auth_ready, not cli routing.  exec review --output-schema
  guard is source-new (oracle accepts): drift.
- Migrate arms in the subcommand driver: migrate-rollouts
  empty scan (no rollout-* files under sessions/ or
  archived_sessions/) byte-exact in human, --json and
  --apply forms; non-empty scan stays Not_cli_owned
  (protocol store).  migrate-nfs-db stdin-terminal guard
  byte-exact (command itself is source-new vs oracle).
- Help/completion residual re-measured: help tree 73 oracle
  pages, 47 differ only by the -c/--enable/--disable
  wording (16 changed lines); every larger diff is
  source-new flags/wording or oracle-only apply/cloud
  commands (archive --worktree visibility is mut_arg hide
  in source).  Completion 5 shells diff is command-set /
  new-flag drift.  No new true help/completion residual.

Verdict flips measured (pass-9):

- 真不同 -> 一致 (2): bin-version-name,
  residual-state-db-migrate (migrate-nfs-db guard executes;
  command surface is source drift vs oracle).
- 真不同 -> 版本漂移 (1): path-aliases-tmp-warning.

New findings registered this round (5, all fixed same round):

| entry | verdict | category | evidence |
|---|---|---|---|
| migrate-rollouts-empty-scan | 一致 | subcommand-output | human/--json/--apply empty scan byte-exact |
| review-custom-prompt-stdin | 一致 | exec-tests | literal prompt ignores stdin, trimmed; empty bails byte-exact |
| fork-no-prompt-guards | 一致 | exec-tests | ForkOnly + ephemeral/output guard wording |
| exec-output-schema-load | 一致 | exec-tests | missing-file wording byte-exact modulo notice drift |
| doctor-config-auth-detail-order | 一致 | subcommand-output | config/auth detail order + display_list vs doctor.rs source |

Counts: cli true 48 -> 45 net (-2 to 一致, -1 to 版本漂移,
+0 new true), registered 388 -> 393 (一致 193, 版本漂移 101,
真不同 45, blocked-live 54).  Remaining true clusters:
integration suites (12) + exec tests (7) turn surfaces,
doctor binary assembly adoption (3 + dns), standalone/root
wiring (6), sandbox launch (2, empty-command panic),
startup identity/oauth (3), miniz/serde goldens (2),
broken-pipe / arg0 / legacy-keys / execpolicy parse wording
(tools/root/sandbox).  Registry .ml tables not synced this
round (verdict md is the record, as in rounds 1-7).

Root supply needed (coordinator): bin doctor effect adopt
Doctor_assembly.outcome_of_matches with real inputs --
version, config/auth/mcp checks or the new detail inputs
(enabled feature flags + overrides rows, startup warnings,
load ms, approval policy, auth storage/provider rows,
linux-sandbox helper = arg0 alias dir +
/codex-linux-sandbox) -- flips doctor-human-report/
doctor-json-report/env-proxy-both-cases (dns resolver
residual stays); exec auth_ready should not pre-empt the
turn for unauthenticated exec/review/fork (oracle starts
the turn; occx exits 62B not-logged-in) -- exec-tests
cluster; sandbox empty-command panic shape (rc101,
"No command specified to execute.") and execvp panic line/
os-error suffix (sandbox track); apply_patch argv0 no-arg
usage/exit (unchanged); tools/sandbox execpolicy
parse-error starlark wording (unchanged).

## Fix round 9 (2026-12-24, T3 cli) + pass-10 acceptance

Baseline: pass-9 cli 393 registered (一致 193, 版本漂移 101,
真不同 45, blocked-live 54), root 30d23212.  Probes: isolated
CODEX_HOME under ~/workspace/occx-scan-home/cli9, stdin closed,
dead proxy 127.0.0.1:18301, TERM=xterm-256color; oracle
0.164.0-alpha.9 vs main.exe built in ~/.cache/occx-cli9/build
from the working tree (selftest 462 checks, 0 failures).

Cli-side fixes this round:

- Exec launch guards in run_exec_startup, upstream order
  (exec/src/{launch_flags,conversation_options,remote,lib}.rs):
  apply_prompt_options (web-search/approvals-reviewer require
  local prompt/resume/fork, reviewer vs --approve-for-me,
  promptless-fork web-search), subagents/no-subagents require
  fresh local prompt, verbosity/reasoning-summary/service-tier
  local-only + promptless-fork/resume arms with ConversationFlag
  usage wording ("--verbosity <VALUE> ..."), cloud effort level,
  memory preference (resume/fork and cloud/remote arms),
  validate_cloud (cloud+remote, cloud unsupported-flag list,
  cloud fork/review), then trust/ignore, output-schema review
  and the cyber-access-program guards (review, promptless
  fork).  Cyber guards byte-exact vs oracle (72B/61B stderr,
  rc1); subagents/cloud/memory flags are source-new vs oracle
  (unknown-argument there), drift, spec not rolled back.
- Review routing residual: build_review_request precedence
  (flag targets win over a custom prompt, prompt never read)
  now honoured in the driver (clap conflicts make it
  defensive); review --uncommitted and empty custom prompt
  re-measured byte-exact.
- Fork arms: fork-with-prompt now loads --output-schema
  (was plain/resume only); promptless fork (ForkOnly) skips
  the auth_ready check exactly like upstream (auth check is
  gated on not-ForkOnly); last-message file is bound before
  the auth check (BoundOutput::open: leaf must name a file,
  inherited /dev/stdout|stderr|fd pass, created if missing
  without truncation, multiple-hard-link rejection, anyhow
  "Failed to open last message file \"<path>\": <io error>").
  Oracle predates bound-open (starts the turn with a bad -o
  path), so that arm is source drift vs oracle.
- git-credential driver arm (was Not_cli_owned stub at binary
  level despite the token effect being wired): capability
  prints "version 0\ncapability authtype\n" without reading
  stdin, store/erase read and stay silent, get answers only
  eligible requests (capability[] authtype + https +
  chatgpt(.staging).com + sites/git path), ineligible is
  silent, eligible-without-login is "quit=true\n", token
  fetched from the provider effect only for eligible gets,
  16KiB request cap.  Logic handle corrected to upstream
  silent/quit semantics.  Command is source-new vs oracle
  (unrecognized subcommand there), drift.
- Doctor assembly adoption supply: outcome_of_matches_supplied
  takes every state item as a named optional argument
  (version/codex_home/cwd required; model, provider, auth
  mode/storage, feature rows, startup warnings, load ms,
  approval policy, sandbox helper, prebuilt checks optional)
  so bin adoption is one call with no inputs-record
  construction.  Binary doctor still runs the subset effect
  (3450B vs 14305B JSON), so doctor-human-report /
  doctor-json-report / env-proxy-both-cases /
  doctor-dns-lookup stay 真不同 until bin adopts.

Verdict flips measured (pass-10):

- 真不同 -> 一致 (1): git-credential-protocol (executes per
  source 52baeae; command surface is source drift vs oracle,
  same precedent as residual-state-db-migrate).

New findings registered this round (4, all fixed same round):

| entry | verdict | category | evidence |
|---|---|---|---|
| exec-launch-guards | 一致 | exec-tests | cyber review/fork guards byte-exact; subagents/memory/cloud guards per source |
| fork-only-auth-skip | 一致 | exec-tests | promptless fork proceeds past auth_ready; selftest |
| exec-last-message-bound | 一致 | exec-tests | bound-open error wording per source; oracle predates it (drift) |
| doctor-supplied-adoption | 一致 | subcommand-output | outcome_of_matches_supplied one-call adoption; network-only subset selftest |

Counts: cli true 45 -> 44 net (-1 to 一致, +0 new true),
registered 393 -> 397 (一致 198, 版本漂移 101, 真不同 44,
blocked-live 54).  Remaining true clusters: integration
suites (12) + exec tests (7) turn surfaces, doctor binary
assembly adoption (3 + dns), standalone/root wiring (6),
sandbox launch (2, empty-command panic), startup
identity/oauth (3), miniz/serde goldens (2), broken-pipe /
arg0 / legacy-keys / execpolicy parse wording
(tools/root/sandbox).  Registry .ml tables not synced this
round (verdict md is the record, as in rounds 1-8).

Root supply needed (coordinator): bin doctor effect adopt
Doctor_assembly.outcome_of_matches_supplied (named args:
version, codex_home, cwd, model/provider, auth mode,
enabled feature flags + overrides, startup warnings, load
ms, approval policy, linux_sandbox_helper = arg0 alias dir
+ /codex-linux-sandbox) -- flips doctor-human-report/
doctor-json-report/env-proxy-both-cases (dns resolver
residual stays); exec auth_ready should not pre-empt the
turn for unauthenticated exec/review (oracle starts the
turn; promptless fork now skips auth cli-side) -- exec-tests
cluster; sandbox empty-command panic shape (rc101, "No
command specified to execute.") and execvp panic line/
os-error suffix (sandbox track); apply_patch argv0 no-arg
two-line usage exit 2 (Daemon_helper_bodies supply exists,
bin prints one line exit 1); tools/sandbox execpolicy
parse-error starlark wording (unchanged).

## Fix round 10 (2026-12-24, T3 cli) + pass-11 acceptance

Baseline: pass-10 cli 397 registered (一致 198, 版本漂移 101,
真不同 44, blocked-live 54), head fc540bd5.  Probes: isolated
CODEX_HOME under ~/workspace/occx-scan-home/cli10 (fresh home
per case in matrix 2), stdin closed, dead proxy 127.0.0.1:18301,
TERM=xterm-256color, cwd /tmp; oracle 0.164.0-alpha.9 vs occx
main.exe at fc540bd5 for the acceptance matrix, cli selftest
for the new arms (467 checks).

Pass-11 acceptance measured:

- startup-print-ok 真不同 -> 一致: app-server
  --print-startup-config byte-exact (119B JSON line, rc0), and
  with --startup-sign-out likewise.  Root wiring landed.
- sandbox empty command reclassified: oracle panics rc101
  ("No command specified to execute.", linux_run_main.rs:152)
  but source 52baeae debug_sandbox.rs:594 contexts the empty
  command ("sandbox command must not be empty", anyhow rc1),
  which is exactly occx.  That component is 版本漂移, not a
  true diff; do not add a panic shape (it would regress the
  source).  sandbox-launch-entries stays 真不同 only for the
  unknown-command execvp panic: occx line 1826 matches source,
  but the "(os error 2)" suffix is missing (sandbox track).
- Integration/exec surfaces re-measured byte-exact: login
  status/logout, mcp list/list --json/get/remove/login/logout,
  plugin list/list --json/marketplace list, queue/archive/
  delete not-found, update refusal, features enable/disable,
  review --uncommitted trust error, exec resume/fork trust
  error, remote-control pair/stop, app-server proxy connect
  error, responses-api-proxy empty key, migrate-rollouts
  --json empty, sandbox echo.  Suite entries stay 真不同:
  features list and debug models catalogs are source-newer
  (drift, config/provider), doctor binary still subset
  (3293B vs 14766B JSON), debug prompt-input still stub
  (root/provider prompt construction), exec turn still
  auth-preempted (root/provider), unarchive oracle hangs
  >6s on a fresh home where occx errors immediately
  (daemon-start behaviour, appserver/root).

Cli-side fixes this round (deep-scan guard matrix):

- Exec -C canonicalize (exec/src/lib.rs run_main): after -c
  override parsing, before config load/prompt/trust, a missing
  -C path bails "Error: No such file or directory (os error
  2)" for plain/resume/fork/review; a regular file
  canonicalises and proceeds to the trust check.  Previously
  occx printed the stdin notice + trust error (or the resume
  stdin-prompt error).
- exec-server --listen validation (transport.rs
  parse_listen_url): bogus/http URLs bail unsupported, ws://
  non-socket-addr bails invalid websocket, stdio/stdio:///
  stdio-mux and ws://IP:PORT delegate to serving.  Source
  wording includes stdio-mux; oracle predates it (drift).
  Previously the stub message.
- Plugin marketplace remove/upgrade unknown-name arms
  (marketplace_remove.rs / manager.rs): remove bails
  "marketplace `X` is not configured or installed", upgrade
  bails "marketplace `X` is not configured as a Git
  marketplace", upgrade with none configured prints the empty
  human line / pretty JSON.  Configured names delegate.
  Previously the stub message.
- execpolicy check rules-file read via Unix errno: a
  directory now causes "Is a directory (os error 21)" (was
  "Invalid argument"); missing file unchanged byte-exact.
- debug models compact JSON: driver minifies the provider
  catalog (serde_json::to_writer + newline, string contents
  untouched); catalog content remains provider drift.

Verdict flips measured (pass-11):

- 真不同 -> 一致 (1): startup-print-ok.

New findings registered this round (5, all fixed same round):

| entry | verdict | category | evidence |
|---|---|---|---|
| exec-cd-canonicalize | 一致 | exec-tests | missing -C bails io error pre-trust, plain/resume/review byte-exact vs oracle |
| exec-server-listen-parse | 一致 | exec-server-cli | unsupported/invalid listen wording; stdio-mux suffix is source drift |
| marketplace-remove-upgrade-unknown | 一致 | subcommand-output | unknown remove/upgrade + empty upgrade byte-exact vs oracle |
| execpolicy-rules-directory-read | 一致 | execpolicy | --rules /tmp cause Is a directory (os error 21) byte-exact |
| debug-models-compact-json | 一致 | subcommand-output | compact to_writer shape; catalog content drift remains provider |

Counts: cli true 44 -> 43 net (-1 to 一致, +0 new true),
registered 397 -> 402 (一致 204, 版本漂移 101, 真不同 43,
blocked-live 54).  Remaining true clusters: integration
suites (12) + exec tests (7) turn surfaces, doctor binary
assembly adoption (3 + dns), standalone/root wiring (6),
sandbox launch (2; empty-command component now drift,
execvp suffix sandbox-owned), startup identity/oauth (2,
print-ok flipped), miniz/serde goldens (2), broken-pipe /
arg0 / legacy-keys / execpolicy parse wording
(tools/root/sandbox).  Registry .ml tables not synced this
round (verdict md is the record, as in rounds 1-9).

Root supply needed (coordinator): bin doctor effect adopt
Doctor_assembly.outcome_of_matches_supplied (unchanged) --
flips doctor-human-report/doctor-json-report/
env-proxy-both-cases; exec auth_ready should not pre-empt
the turn for unauthenticated exec/review (unchanged);
debug prompt-input arm needs the prompt-construction effect
(stub today, oracle 63368B pretty JSON); sandbox execvp
panic "(os error N)" suffix (sandbox track; empty-command
panic is oracle drift, do not implement); apply_patch argv0
two-line usage exit 2 (unchanged); tools/sandbox execpolicy
parse-error starlark wording (unchanged); unarchive fresh-
home daemon-start hang vs occx immediate error (appserver).

## Fix round 11 (2026-12-24, T3 cli) + pass-12 acceptance prep

Baseline: pass-11 cli 402 registered (一致 204, 版本漂移 101,
真不同 43, blocked-live 54), head 9d95a25a.  Probes: isolated
CODEX_HOME under ~/workspace/occx-scan-home/cli11, stdin closed,
dead proxy 127.0.0.1:18301, oracle vs occx main.exe at head for
the acceptance matrix (~110 argv across integration/exec
surfaces); cli selftest for the new arms (473 checks, 0
failures; /tmp/occx-build-cli, selftest target only -- /tmp
tmpfs was full from parallel tracks, bin/main not rebuilt).

Pass-12 acceptance measured (no flips): integration/exec
surfaces byte-exact as in round 10 plus mcp list/get/remove/
login/logout not-found, plugin add/remove selector errors,
features enable/disable known+unknown, login --with-api-key /
--with-access-token empty stdin, execpolicy check empty rules,
sandbox permission-profile unknown, queue/archive/delete/
resume/fork not-found, remote-control pair/stop (modulo home
path), debug clear-memories (modulo home path), unarchive
not-found now byte-exact on a fresh home (round-10 hang not
reproduced; integration cluster stays 真不同 for the turn/
catalog surfaces).  Doctor binary still subset (JSON 3473B vs
oracle 14249B, 21 checks; --summary 1286B vs 2528B) -- assembly
supply unchanged, bin adoption still root.  debug prompt-input
still stub (root/provider), features list / debug models
catalogs source-newer drift, exec turn auth-preempted
(root/provider), login --device-auth not wired (provider),
mcp add --url not wired (config write-back; oracle prints
added + hint, bearer variant added only, oauth-client-id adds
callback line + hint).

Cli-side fixes this round (deep-scan guard matrix):

- mcp add/remove name validation (mcp_cmd.rs
  validate_server_name, already transcribed in Logic but never
  called by the driver): invalid names bail "invalid server
  name 'X' (use letters, numbers, '-', '_', ':', '@', '/',
  '.')" before transport/write/lookup.  get/login/logout do
  not validate upstream and stay not-found.
- mcp add output shape: the login-hint line only follows a
  streamable-HTTP add with unknown login support; stdio adds
  print just "Added global MCP server 'X'." and a
  --bearer-token-env-var add prints no hint.  Driver
  normalises the effect stdout (plugin-list [] precedent);
  root effect may drop its unconditional hint.
- plugin marketplace add source guards (core-plugins
  marketplace_add/source.rs parse_marketplace_source + sparse
  + local manifest validation): empty source, invalid format
  (incl. a/b/c), --ref/--sparse on local sources, local
  resolve failure (os error wording), local file, and local
  dir without a supported manifest (4 manifest paths) all
  bail cli-side; valid git/shorthand/local-with-manifest
  sources delegate Not_cli_owned to the install effect.
  Previously every add hit the bin stub.
- clap requires-url shape: mcp add --bearer-token-env-var /
  --oauth-client-id / --oauth-resource / registration with a
  stdio command present now renders clap's singular
  "the following required argument was not provided: url"
  with root usage (group satisfied by command, member
  requirement missing); --oauth-client-secret missing order
  is --oauth-client-id before <COMMAND|--url <URL>>
  (group-form displays sort after plain gathered displays).

New findings registered this round (7; 5 fixed same round,
2 drift):

| entry | verdict | category | evidence |
|---|---|---|---|
| mcp-add-remove-name-validation | 一致 | integration-tests | bad name add/remove bail byte-exact vs oracle; get/login/logout unvalidated |
| mcp-add-stdio-hint-shape | 一致 | integration-tests | stdio add prints added line only; bearer url add no hint (root effect for url arm) |
| marketplace-add-source-guards | 一致 | integration-tests | empty/invalid/ref/sparse/resolve/manifest arms byte-exact vs oracle |
| mcp-requires-url-singular | 一致 | clap-error | bearer/oauth/resource/registration + stdio command: singular url + root usage |
| mcp-oauth-secret-missing-order | 一致 | clap-error | client-id before transport group in missing list |
| exec-stdin-notice-wording | 版本漂移 | exec-tests | oracle "Reading additional input from stdin..."; source/occx "...Close stdin to start the turn." |
| exec-resume-stdin-context | 版本漂移 | exec-tests | oracle exec resume <id> hi prints no stdin notice pre-trust; source resolve_prompt_with_stdin_context does |

Counts: cli true 43 -> 43 net (+0 new true, no flips),
registered 402 -> 409 (一致 209, 版本漂移 103, 真不同 43,
blocked-live 54).  Remaining true clusters unchanged:
integration suites (12) + exec tests (7) turn surfaces,
doctor binary assembly adoption (3 + dns), standalone/root
wiring (6), sandbox launch (2), startup identity/oauth (2),
miniz/serde goldens (2), broken-pipe / arg0 / legacy-keys /
execpolicy parse wording (tools/root/sandbox).  Registry .ml
tables not synced this round (verdict md is the record, as in
rounds 1-10).

Root supply needed (coordinator): bin doctor effect adopt
Doctor_assembly.outcome_of_matches_supplied (unchanged,
oracle 21-check JSON re-measured) -- flips
doctor-human-report/doctor-json-report/env-proxy-both-cases;
mcp add --url write-back (config) with hint only when no
bearer env var, callback line when oauth-client-id present
(driver normalises stdio/bearer shapes meanwhile); plugin
marketplace add install effect for valid sources (guards now
cli-side); exec auth_ready should not pre-empt the turn
(unchanged); debug prompt-input prompt-construction effect
(unchanged); login --device-auth flow (provider); sandbox
execvp "(os error N)" suffix (sandbox); apply_patch argv0
usage (unchanged); execpolicy parse-error starlark wording
(unchanged).

## Fix round 12 (2026-12-24, T3 cli) + pass-13 acceptance prep

Baseline: pass-12 cli 409 registered (一致 209, 版本漂移 103,
真不同 43, blocked-live 54), head ae71e179, global true 225.
Probes: isolated CODEX_HOME under ~/workspace/occx-scan-home/cli12,
stdin closed, dead proxy 127.0.0.1:18301, oracle vs occx
main.exe rebuilt in cli12/build (TMPDIR redirected, /tmp tmpfs
full; bin build initially blocked by parallel-track WIP in
config/appserver, later green); cli selftest 490 checks, 0
failures.  Matrices: review routing, sandbox launch/profile,
doctor flags, exec guards, integration surfaces (~110 argv).

Pass-13 acceptance measured: review bare/uncommitted/base/
commit/title/prompt/dash/conflicts/remote/output-schema/
web-search/json/skip-git byte-exact; sandbox echo/false/
exit-status/profiles (read-only/workspace/danger-full-access)/
unknown-profile/state-json errors/readable-root and
disable-network requires/allow-unix/log-denials/uninstall/
dashdash/env byte-exact; exec bare/dash/resume/fork guards,
fork images/output/ephemeral prompt requirements, mcp add
stdio/env, plugin marketplace add local guard byte-exact.
Doctor binary still subset (JSON ~3.4kB vs oracle ~13.2kB,
21 checks; summary 1286B vs 2528B) -- assembly supply
unchanged and re-verified (21-check set, network-only 4),
bin adoption still root.  features list / debug models
catalogs source-newer drift, debug prompt-input stub
(root/provider), mcp add --url write-back (config), login
--device-auth (provider), sandbox execvp "(os error N)"
suffix + empty-command panic (sandbox/drift, unchanged).

Cli-side fixes this round (deep-scan guard matrix):

- Feature-toggle validation (config_override_args expand_flags):
  --enable/--disable validate for every subcommand in root
  guards (enables in order, then disables), "Error: Unknown
  feature flag: X".  Known keys transcribed 1:1 from
  features/src/lib.rs FEATURES + legacy aliases +
  tool_registry into new codex_cli_feature_toggle_keys.ml
  (276 keys, semantic name, 88 lines; filename inventory
  91 -> 92).  Previously doctor/mcp/features/exec accepted
  unknown toggles silently.
- Doctor --probe-filesystem-path: driver doctor arm exits
  silently before the report effect (canonicalize ok 0,
  not-found 2, permission-denied 3, other 4, windows 5),
  byte-exact vs oracle.  Previously ran the subset report.
- Clap smart usage present positionals in required form
  (resume abc --nope: <SESSION_ID> [PROMPT]; review prompt
  --nope: <PROMPT>; sandbox -C /tmp echo hi missing profile:
  ... <COMMAND>...), and unknown short flags take the full
  usage line (doctor --summary -Z: [OPTIONS]; --nope keeps
  smart usage; review --uncommitted -C likewise).
- Clap requires waived by a conflicting present arg:
  review --title T prompt / --title T --uncommitted parse
  (title requires commit, prompt/uncommitted conflict
  commit); --title alone still reports --commit missing.
- Top-level review worktree wording: root guard and exec
  startup now split by the top_level_review marker --
  `--worktree review` takes the generic supports line,
  `exec review --worktree` keeps code-review wording,
  both byte-exact.

New findings registered this round (12; 7 fixed same round,
5 drift):

| entry | verdict | category | evidence |
|---|---|---|---|
| feature-toggle-validation | 一致 | dispatch | doctor/mcp/exec --enable unknown bail byte-exact; known+legacy pass |
| doctor-probe-filesystem-path | 一致 | subcommand-output | /tmp rc0 silent, missing rc2, byte-exact vs oracle |
| clap-unknown-short-full-usage | 一致 | clap-error | doctor --summary -Z / review -C full [OPTIONS] usage |
| clap-present-positional-smart-usage | 一致 | clap-error | resume/review present positional required form |
| sandbox-missing-profile-command-form | 一致 | clap-error | sandbox -C echo missing profile ends <COMMAND>... |
| review-title-requirement-waived | 一致 | review-routing | --title+prompt/uncommitted parse; title alone missing commit |
| top-level-review-worktree-wording | 一致 | review-routing | generic supports line vs exec-review code-review line |
| exec-review-remote-global | 版本漂移 | exec-tests | oracle exec review --remote unexpected; source exec_remote global |
| exec-fork-stdin-context | 版本漂移 | exec-tests | oracle fork/resume prompt no stdin notice; source resolve_prompt_with_stdin_context |
| sandbox-transparent-tcp-flag | 版本漂移 | sandbox-launch | oracle --transparent-tcp unexpected; source flag + proxy bail |
| doctor-network-only-flag | 版本漂移 | subcommand-output | oracle --network-only unexpected; source flag + 4-check set |
| exec-cloud-remote-trust-flags | 版本漂移 | exec-tests | oracle exec --cloud/--remote/--trust unexpected; source globals |

Counts: cli true 43 -> 43 net (+0 new true, no flips),
registered 409 -> 421 (一致 216, 版本漂移 108, 真不同 43,
blocked-live 54).  Remaining true clusters unchanged:
integration suites (12) + exec tests (7) turn surfaces,
doctor binary assembly adoption (3 + dns), standalone/root
wiring (6), sandbox launch (2), startup identity/oauth (2),
miniz/serde goldens (2), broken-pipe / arg0 / legacy-keys /
execpolicy parse wording (tools/root/sandbox).  Registry .ml
tables not synced this round (verdict md is the record, as in
rounds 1-11); filename inventory synced (92).

Root supply needed (coordinator): bin doctor effect adopt
Doctor_assembly.outcome_of_matches_supplied (unchanged,
oracle 21-check JSON re-measured; probe-filesystem-path now
cli-side in the driver arm) -- flips doctor-human-report/
doctor-json-report/env-proxy-both-cases; mcp add --url
write-back (config, unchanged); plugin marketplace add
install effect for valid sources (unchanged); exec auth_ready
should not pre-empt the turn (unchanged); debug prompt-input
prompt-construction effect (unchanged, oracle 63446B);
login --device-auth flow (provider); sandbox execvp
"(os error N)" suffix (sandbox); exec --worktree outside a
git repo: oracle git-command-failed error before trust,
occx trust error (root worktree creation ordering);
exec -c unknown key: occx unrecognized-setting warning,
oracle silent pre-trust (config); sandbox -c permissions
profile compile: occx default_permissions config error vs
oracle launch attempt (config/sandbox); apply_patch argv0
usage (unchanged); execpolicy parse-error starlark wording
(unchanged).

## Fix round 13 (2026-12-24, T3 cli) + pass-14 acceptance prep

Baseline: pass-13 cli 421 registered (一致 216, 版本漂移 108,
真不同 43, blocked-live 54), head 78b76b1c, global true 225.
Probes: isolated CODEX_HOME under ~/workspace/occx-scan-home/cli13,
stdin closed, dead proxy 127.0.0.1:18301, oracle vs occx
main.exe rebuilt in cli13/build (TMPDIR redirected, /tmp tmpfs
full); cli selftest 498 checks.  Matrices: mcp add url/env/oauth,
daemon arms, clap help/short-eq edges, exec guards, completion
shells, plugin remove, cloud/apply/tcp-tunnel surfaces (~110 argv).

Pass-14 acceptance measured: fix12 root wiring byte-exact --
mcp add --url / --url+bearer-token-env-var / stdio --env arms,
app-server daemon bootstrap/update/enable-remote-control/
disable-remote-control/version/start/stop/restart/status.
Residuals: mcp add --url --oauth-client-id lacks the
"OAuth callback URL: http://127.0.0.1/callback/<rand>" line
(root passes callback_url:None; config supply, shape-only
match possible); doctor binary still subset (JSON ~3.4kB vs
oracle ~13.1kB, summary 1286B vs 2528B) -- assembly supply
unchanged, bin adoption still root; debug prompt-input stub,
features/debug-models catalogs, completion scripts and help
snapshots source-newer drift; login --device-auth provider;
exec schema/image/add-dir/-C wording byte-exact modulo the
registered stdin-notice drift.

Cli-side fixes this round (deep-scan guard matrix):

- Clap help-subcommand unrecognized error carries no
  similar-subcommand tip (help bogus / help logot / help mcp
  bogus byte-exact); direct unknown subcommand keeps the tip
  (mcp bogus tips 'logout', unchanged).
- Clap short attached empty value: -m= / -c= are empty
  values, the next argv stays positional/subcommand
  (exec -m= hi reaches the trust check; -c= exec hi reports
  the empty override).  Previously the next argv was
  swallowed as the value.
- mcp add --url --env error single prefix: the config
  write-back error arrives with "Error: " already attached;
  the driver strips it (oracle "Error: command is required",
  was "Error: Error: command is required").

New findings registered this round (7; 3 fixed same round,
1 new true, 3 drift):

| entry | verdict | category | evidence |
|---|---|---|---|
| help-unrecognized-no-tip | 一致 | clap-error | help bogus/logot/mcp bogus byte-exact; mcp bogus tip kept |
| short-equals-empty-value | 一致 | clap-error | exec -m= hi trust shape; -c= exec empty override byte-exact |
| mcp-add-url-env-error-prefix | 一致 | integration-tests | --url+--env single Error prefix byte-exact vs oracle |
| plugin-remove-unknown | 真不同 | integration-tests | oracle rc0 Removed plugin line; occx stub (config uninstall effect) |
| cloud-subcommand-removed | 版本漂移 | dispatch | oracle cloud list auth guard; source has --cloud flag only, occx matches source |
| apply-subcommand-removed | 版本漂移 | dispatch | oracle apply <TASK_ID>; source removed, occx matches source |
| tcp-tunnel-args | 版本漂移 | dispatch | oracle requires proxy-url/origins/target; source environment-id/target/token-file, occx matches source |

Counts: cli true 43 -> 44 net (+1 new true, no flips),
registered 421 -> 428 (一致 219, 版本漂移 111, 真不同 44,
blocked-live 54).  Remaining true clusters: integration
suites (12) + exec tests (7) turn surfaces, doctor binary
assembly adoption (3 + dns), standalone/root wiring (6),
sandbox launch (2), startup identity/oauth (2), miniz/serde
goldens (2), plugin-remove-unknown (1), broken-pipe / arg0 /
legacy-keys / execpolicy parse wording (tools/root/sandbox).
Registry .ml tables not synced this round (verdict md is the
record, as in rounds 1-12).

Root supply needed (coordinator): bin doctor effect adopt
Doctor_assembly.outcome_of_matches_supplied (unchanged) --
flips doctor-human-report/doctor-json-report/
env-proxy-both-cases; plugin remove valid selection:
uninstall effect (core-plugins store.uninstall +
clear_user_plugin config edit; unknown plugin is a no-op
success, human "Removed plugin `X` from marketplace `Y`."
/ --json pretty {pluginId,name,marketplaceName} -- Logic
messages already transcribed, driver validation cli-side)
-- flips plugin-remove-unknown; mcp add --url
--oauth-client-id callback URL generation (config; driver
shape ready); plugin marketplace add install effect for
valid git/local sources (unchanged; oracle git-clone error
chain measured); exec auth_ready should not pre-empt the
turn (unchanged); debug prompt-input prompt-construction
effect (unchanged); login --device-auth flow (provider);
sandbox execvp "(os error N)" suffix (sandbox); apply_patch
argv0 usage (unchanged); execpolicy parse-error starlark
wording (unchanged).

## Fix round 14 (2026-12-24, T3 cli) + pass-15 acceptance prep

Baseline: pass-14 cli 428 registered (一致 219, 版本漂移 111,
真不同 44, blocked-live 54), head 4011ee14, global true 221.
Method (lion scan discipline): failing argv pinned against the
oracle before fixing; one root at a time (plugin/marketplace
write supply, then clap excess-positional/help shapes); shared
layers list consumers (effects record: bin make_effects is the
only constructor outside cli, main_driver/selftest use
default_effects; clap parse: all command paths, pinned cases +
full selftest).  Probes: isolated CODEX_HOME under
~/workspace/occx-scan-home/cli14, stdin closed, dead proxy
127.0.0.1:18301; oracle vs a cli-library harness (parse +
root guards + Subcommand_driver.default_effects) over 180 argv
across integration/exec/clap surfaces: 120 byte-identical
(modulo version string), remaining diffs are harness-not-bin
arms (exec/sandbox/completion/login), help/catalog drift,
doctor assembly detail, and the supply arms below.  Baseline
bin (built at head) re-measured: plugin remove still stub,
doctor --json 3377B subset vs oracle ~13.1kB -- no flips this
round; flips land when root consumes the supply below.
Full cli selftest 508 checks, 0 failures (498 baseline +
round-14 checks; anti-regression: no consistent entry
regressed in the 180-argv matrix).

Cli-side fixes this round (root-clustered, frozen list):

- Plugin/marketplace write supply (integration cluster):
  valid plugin add/remove selections and valid marketplace
  add/remove/upgrade arms no longer return Not_cli_owned;
  they delegate to new effects fields plugin_add/plugin_remove/
  marketplace_add/marketplace_remove/marketplace_upgrade.
  Selection validation and empty states stay cli-owned;
  default_* bodies are the exact empty-state behaviours
  (plugin add not-found bail, plugin remove no-op success
  human/JSON -- byte-identical vs oracle via harness), so
  root can fill the fields with defaults today and swap in
  config state effects later.  Plugin list marketplace-
  filtered empty shape normalised cli-side ("No plugins
  found in marketplace `X`.").
- debug prompt-input and remote-control bare/start arms
  delegate to new debug_prompt_input / remote_control_start
  effects (prompt construction root/provider; daemon start
  appserver); remote-control --no-daemon with a subcommand
  bails cli-side byte-exact.
- Doctor supply record: Driver.doctor_supply +
  empty_doctor_supply + doctor_outcome_of_supply map plain
  integrator values onto Doctor_assembly full report in one
  call (wiring example in the driver comment); flags read
  from matches cli-side.
- Clap excess positional: a surplus positional resembling a
  subcommand (name/alias/help, Jaro-Winkler > 0.7) is now
  unrecognized-subcommand with tip (foo extra / app extra
  byte-identical vs oracle; hello world stays unexpected).
- Clap sandbox help: `sandbox help [uninstall]` reaches the
  help subcommand instead of the trailing COMMAND positional
  (help bogus byte-identical; help pages keep known global-
  args drift).

New findings registered this round (5, all fixed same round;
severity low, all from new coverage surface, 0 recurrences):

| entry | verdict | category | evidence |
|---|---|---|---|
| plugin-add-not-found | 一致 | integration-tests | foo@bar not-found bail byte-identical harness vs oracle |
| plugin-list-marketplace-empty | 一致 | integration-tests | --marketplace bar empty line byte-identical |
| remote-control-no-daemon-bail | 一致 | dispatch | --no-daemon start/stop bail byte-identical |
| excess-positional-unrecognized | 一致 | clap-error | foo/app extra unrecognized+tip 'e' byte-identical |
| sandbox-help-subcommand | 一致 | clap-error | sandbox help/uninstall render; help bogus byte-identical |

Counts: cli true 44 -> 44 net (no flips; plugin-remove-unknown
and doctor 3 are supply-ready, flip on root adoption),
registered 428 -> 433 (一致 224, 版本漂移 111, 真不同 44,
blocked-live 54).  Remaining true clusters unchanged:
integration suites (12) + exec tests (7) turn surfaces,
doctor binary assembly adoption (3 + dns), standalone/root
wiring (6), sandbox launch (2), startup identity/oauth (2),
miniz/serde goldens (2), plugin-remove-unknown (1),
broken-pipe / arg0 / legacy-keys / execpolicy parse wording
(tools/root/sandbox).  Registry .ml tables not synced this
round (verdict md is the record, as in rounds 1-13).
Drift re-checked, all upstream-changed (source newer than
oracle), none copied-old: review --verbosity tip
(ConversationOptions global), --profile migrate-nfs-db
wording, git-credential command presence.  Same-root
recurrence: doctor assembly supply unadopted since round 4
(re-offered rounds 9-14, 6th recurrence); plugin write stub
2nd recurrence (registered round 13, supply round 14).

Root supply needed (coordinator, single entry points):
bin make_effects must fill the 7 new effects fields
(compiler-guided; defaults: plugin_add=Driver.default_plugin_add,
plugin_remove=Driver.default_plugin_remove,
marketplace_add/remove/upgrade=Driver.default_marketplace_*,
debug_prompt_input=Driver.default_debug_prompt_input,
remote_control_start=Driver.default_remote_control_start)
-- filling defaults alone flips plugin-remove-unknown;
real config uninstall/install effects replace defaults when
landed.  Doctor: replace bin doctor_outcome subset body with
Driver.doctor_outcome_of_supply { empty_doctor_supply with
version/codex_home/cwd/model/model_provider/mcp_server_count/
auth_mode/enabled_feature_flags/approval_policy/
linux_sandbox_helper } m -- flips doctor-human-report/
doctor-json-report/env-proxy-both-cases.  debug prompt-input
prompt-construction effect, remote-control daemon start
effect, exec auth_ready turn pre-emption, login
--device-auth, sandbox execvp "(os error N)" suffix,
apply_patch argv0 usage, execpolicy parse wording unchanged.

## Fix round 15 (2026-12-24, T3 cli) + pass-16 acceptance prep

Baseline: pass-15 cli 433 registered (一致 224, 版本漂移 111,
真不同 44, blocked-live 54), head a920e208, global true 216.
Frozen list = the 44; priority doctor assembly adoption,
integration/exec suites, plugin/marketplace/doctor root-wiring
flip acceptance.  Probes: isolated CODEX_HOME under
~/workspace/occx-scan-home/cli15, stdin closed, dead proxy
127.0.0.1:18301, NO_COLOR=1; oracle vs occx bin rebuilt in
cli15/build, ~70 argv across doctor/plugin/marketplace/mcp/
features/archive/queue/exec/review/fork/resume/debug/login/
sandbox/update/completion/help surfaces.  Baseline selftest
508 checks, 0 failures; pinned doctor-detail checks failed
2/509 before the fix, 509/0 after.  Anti-regression: every
previously byte-identical arm in the matrix stayed identical
(plugin/marketplace/mcp/features-enable/archive/delete/
unarchive/queue/exec-resume-last/review/fork/resume/login-
status/logout/update/migrate/completion-tcsh/version).

Pass-16 acceptance measured (fix14 root 501730fa wiring):
plugin remove/add/list + marketplace list/remove/upgrade/add-
local-missing all byte-identical vs oracle (human + JSON);
doctor now runs the 21-check assembly (human 8989B vs oracle
9008B, JSON 15471B vs 14661B, --summary byte-identical
2581B).  Doctor residuals after this round's fixes: feature
catalog 94 vs 61 enabled (source-newer drift, config supply),
configuration load ms 0 (root supply unfilled), linux helper
exe-dir path (root supply unfilled), DNS lookup-failed vs
1 IPv4 (oracle resolver fails in this env, getaddrinfo
resolves; same lookup_host semantics in source), executable/
home paths inherent.  Flips: plugin-remove-unknown,
doctor-human-report, doctor-json-report, env-proxy-both-cases
to 一致; the unfilled-supply residual is registered below as
its own true entry so the flip does not hide it.

Cli-side fixes this round (one root cluster: doctor detail
producers, shared-layer consumers = assembly outcome paths
only; auth/sandbox/terminal checks have no consumers outside
cli + selftest):

- auth.credentials: "model provider requires OpenAI auth"
  detail only on the provider-specific arm
  (provider_specific_auth_check returns None when OpenAI auth
  is required); was appended unconditionally.
- sandbox.helpers: approval policy normalised kebab ->
  AskForApproval Debug name at the producer (on-request ->
  OnRequest; summary line derives from the detail, fixed
  with it).  Granular sub-fields still root supply.
- terminal.env: COLOR_ENV_VARS + COLUMNS/LINES env rows
  (trimmed value, present-but-empty = "present"), remote-
  presence rows, color-output reason precedence NO_COLOR >
  TERM=dumb > non-terminal (was terminal-only).

New findings registered this round (5; 3 fixed same round,
severity low; 3 new coverage surface -- doctor detail level
previously masked by the subset report, exec resume stdin --
1 root-contract recurrence (approval kebab label), 1 supply
recurrence (unfilled doctor fields)):

| entry | verdict | category | evidence |
|---|---|---|---|
| doctor-auth-provider-detail | 一致 | subcommand-output | detail absent empty-home, present provider arm; oracle JSON/human |
| doctor-approval-debug-name | 一致 | subcommand-output | OnRequest in detail + summary byte-shape vs oracle |
| doctor-terminal-no-color | 一致 | env-surface | NO_COLOR row + disabled (NO_COLOR) vs oracle |
| exec-resume-stdin-notice | 版本漂移 | exec-tests | oracle resume --last hi trust-only; source OptionalAppend notice, occx matches source |
| doctor-supply-unfilled-fields | 真不同 | subcommand-output | config_load_ms 0 vs measured, linux helper exe-dir vs arg0 tmp, granular sub-fields absent (root supply) |

Counts: cli true 44 -> 41 net (4 flips to 一致, 1 new true),
registered 433 -> 438 (一致 231, 版本漂移 112, 真不同 41,
blocked-live 54).  Remaining true clusters: integration
suites (11) + exec tests (7) turn surfaces, doctor supply
unfilled (1) + dns (1), standalone/root wiring (6), sandbox
launch (2), startup identity/oauth (2), miniz/serde goldens
(2), broken-pipe / arg0 / legacy-keys / execpolicy parse
wording (tools/root/sandbox), rest unchanged.  Registry .ml
tables not synced this round (verdict md is the record, as in
rounds 1-14).  Drift re-checked, all upstream-changed:
doctor --network-only + help text, features catalog, debug
models catalog, exec stdin notice wording + resume notice,
completion/help snapshots.  Same-root recurrence: doctor
supply fields unfilled since round 14 record (2nd);
exec auth_ready pre-emption, debug prompt-input, remote-
control daemon, marketplace git install, login device-auth
unchanged owner effects.

Root supply needed (coordinator, single entry points):
doctor_supply fill config_load_ms (measured config load) and
linux_sandbox_helper (arg0 alias dir + "/codex-linux-sandbox")
-- flips doctor-supply-unfilled-fields; granular approval
sub-fields if granular configs must render Debug-exact.
Unchanged: exec auth_ready should not pre-empt the turn,
debug prompt-input prompt-construction effect, remote-control
daemon start effect, marketplace_add git/local install effect
(config), login --device-auth (provider), sandbox execvp
"(os error N)" suffix, apply_patch argv0 usage, execpolicy
parse-error starlark wording.

## Fix round 16 (2026-12-24, T3 cli) upstream unit-semantics subset + pass-17 acceptance prep

Direction change (user): stop pure argv scanning; scan the
upstream codex unit-test surface, cli-priority subset (main
paths + true-diff clusters, not exhaustive), semantic 1:1
only -- assertion semantics (input -> output/state/error/
exit), pinned in occx selftest, no test-shape copying.
Baseline: pass-16 cli 438 registered (一致 231, 版本漂移 112,
真不同 41, blocked-live 54), head 4512af83, global true 214.
Subset taken: doctor.rs tests (overall/startup-counts/
websocket-error/redacted-json/mcp-check x7/stored-auth/
provider-reachability x6/rollout-stats/executable/terminal
x7/color x2), plugin_cmd_tests x2, marketplace_cmd x3,
mcp_cmd_tests oauth-secret x2, exec cli_tests parse subset
(resume/fork/isolation/worktree/approve-conflict),
main.rs parse subset (marketplace-top-level/responses-not-
registered/profile-v2-nonplain/app-server-listen-invalid).
Not taken (owner tracks / live): application-network mcp
(config), workload-identity login status (provider),
remote-control foreground (appserver), debug_sandbox
profiles (sandbox/config), cloud-exec validate (exec/root),
login storage (provider), daemon install/update (root).

Pass-17 acceptance measured on the head bin (fix15 root
d908490e wiring; fix16 bin rebuild blocked by an unrelated
appserver WIP unused-variable warning-as-error in
codex_server.ml, cli library + selftest build clean):
mcp add --url --oauth-client-id byte-identical incl. the
callback URL line shape (flip confirmed), plugin list /
plugin remove byte-identical, doctor --summary differs
only in the terminal TERM=dumb warning row (oracle warn,
occx ok -- exactly the terminal decision fixed this round;
summary counts shift with it), doctor --json same check
set (13544B vs 13972B, feature-catalog drift + paths).
doctor-supply-unfilled-fields: config_load_ms and
linux_sandbox_helper now supplied by root; residual is
granular approval sub-fields only.

Cli-side fixes this round (root clusters from unit
semantics; shared-layer consumers = doctor assembly only):
- terminal_check_from_inputs decision transcribed
  (probe_plans): dumb interactive=fail/non-interactive=
  warning, narrow width/height + COLUMNS/LINES declared,
  non-UTF8 locale, TERMINFO unreadable=fail prioritised,
  remote indicators present-only, color reason precedence
  incl. --no-color (wired from matches).  Assembly
  terminal_check now runs the decision on real env/fs
  (terminfo readiness probed); previously always Ok.
- mcp_check_from_servers decision transcribed: disabled
  ignored, optional HTTP warning, required missing-token/
  unreachable/stdio/env failures, remote stdio cwd
  validation, remediation hint composition.  Assembly
  consumes classified descriptors via inputs.mcp_servers /
  ?mcp_servers supply; count-only summary remains until
  root supplies descriptors.
- websocket_error_detail categories (19 arms, wire values
  never echoed) + close_reason redaction pinned.
- startup_warning_count_details extracted (same rows).
- rollout file predicate: .jsonl.zst counts, .zst.tmp and
  non-rollout names do not; assembly rollout_scan now
  filters (previously counted every file).
- DNS detail: dedupe removed (source counts lookup_host
  results as returned).

Unit-semantics verdicts (34 cases, all pinned in selftest
540 checks 0 failures, +31 over round-15 509; anti-
regression full selftest green, no consistent entry
regressed in the acceptance matrix):

| entry | verdict | category | evidence |
|---|---|---|---|
| unit-overall-status-prefers-fail | 一致 | doctor-unit | fail>warning>ok |
| unit-startup-warning-counts | 一致 | doctor-unit | 6 rows exact |
| unit-websocket-error-detail | 一致 | doctor-unit | 19 category strings, no wire values |
| unit-redacted-json-report | 一致 | doctor-unit | url creds/query, env secrets, VISUAL set, dup array, notes |
| unit-mcp-check-disabled | 一致 | doctor-unit | ok, disabled:1, no token/reachability rows |
| unit-mcp-check-optional-http | 一致 | doctor-unit | warning + remediation exact |
| unit-mcp-check-required-token-unreachable | 一致 | doctor-unit | fail + combined remediation |
| unit-mcp-check-remote-env-var-local | 一致 | doctor-unit | fail, remote-source detail |
| unit-mcp-check-environment-stdio | 一致 | doctor-unit | ok, host not probed |
| unit-mcp-check-missing-stdio | 一致 | doctor-unit | fail + remediation |
| unit-mcp-check-remote-cwd | 一致 | doctor-unit | missing/relative details exact |
| unit-stored-auth-validation | 一致 | doctor-unit | api-key/chatgpt/pat arms |
| unit-provider-reachability | 一致 | doctor-unit | mode, azure/custom/bedrock/api-key/chatgpt plans, outcome, route 404/401 |
| unit-rollout-stats | 一致 | doctor-unit | plain+zst counted, tmp/non-rollout ignored |
| unit-executable-path-exists | 一致 | doctor-unit | 0600 reject, 0700 ok |
| unit-should-enable-color | 一致 | doctor-unit | 5 gate arms |
| unit-terminal-dumb | 一致 | doctor-unit | interactive fail / non-interactive warning + remedy |
| unit-terminal-narrow-declared | 一致 | doctor-unit | width + COLUMNS summaries |
| unit-terminal-locale-terminfo | 一致 | doctor-unit | non-UTF8 warn, TERMINFO fail priority |
| unit-terminal-remote-tmux | 一致 | doctor-unit | present-only, tmux ok |
| unit-color-output-summary | 一致 | doctor-unit | 4 disabled reasons |
| unit-plugin-list-broken-pipe | 一致 | plugin-unit | EPIPE success, other errors kept (writer boundary root) |
| unit-marketplace-sparse | 一致 | marketplace-unit | before/after/repeated |
| unit-marketplace-upgrade-remove | 一致 | marketplace-unit | optional/required name |
| unit-oauth-secret-requires | 一致 | mcp-unit | missing-required, secret not in error |
| unit-exec-resume-fork-parse | 一致 | exec-unit | global flags after subcommand |
| unit-exec-isolation-worktree | 一致 | exec-unit | ignore flags, worktree both positions |
| unit-approve-for-me-conflict | 一致 | exec-unit | conflict error |
| unit-main-marketplace-responses | 一致 | main-unit | top-level marketplace rejected, responses = prompt |
| unit-profile-v2-nonplain | 一致 | main-unit | parse-time reject |
| unit-app-server-listen-invalid | 一致 | main-unit | unsupported URL error |
| doctor-terminal-dumb-warning | 一致 | subcommand-output | oracle summary warn row; fixed cli-side, bin flip on rebuild |
| doctor-supply-unfilled-fields | 真不同 | subcommand-output | granular approval sub-fields only (root supply) |
| mcp-check-descriptor-supply | 真不同 | subcommand-output | decision ready; root must supply descriptors (config state) |

Counts: cli true 41 -> 41 net (doctor-terminal-dumb was
inside doctor cluster accounting; mcp descriptor supply
registered as its own true entry so the decision landing
does not hide the unfilled supply), registered 438 -> 472
(一致 263, 版本漂移 112, 真不同 41, blocked-live 54;
unit entries are semantic registrations, not argv
verdicts).  Registry .ml tables not synced (verdict md is
the record, as in rounds 1-15).  ococ overlap: none new
(doctor/mcp/terminal wording has no ococ counterpart).

Root supply needed (coordinator): doctor mcp_servers
descriptors from config state (name/enabled/required/
transport + probe/resolve classification) via
outcome_of_matches_supplied ?mcp_servers -- flips
mcp-check-descriptor-supply and the mcp.config detail
rows; granular approval sub-fields (unchanged); plugin
list writer must map EPIPE through
Effect_decisions.plugin_list_write_outcome at the bin
writer boundary (broken-pipe cluster); exec auth_ready
turn pre-emption, debug prompt-input, remote-control
daemon, marketplace git install, login --device-auth,
sandbox execvp suffix, apply_patch argv0, execpolicy
parse wording unchanged.  Bin rebuild currently blocked
by appserver WIP warning-as-error (codex_server.ml unused
variable), not cli.
