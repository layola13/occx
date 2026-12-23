# T3 cli coverage (stub-clearing pass, 2026-12-23)

Upstream baseline 52baeae. Scope: codex-rs/cli/src, exec/src,
arg0/src (97 .rs files: 69 non-test + 28 test files), plus the
flag-definition crates they flatten (utils/cli, websocket-auth,
exec-server-cli, tcp-tunnel, execpolicy, app-server startup args).

Legend: [x] surface transcribed (flags/types/wording/logic);
effectful bodies owned by other tracks enter as callbacks/classified
results, registered in the long-tail list at the bottom. Test files are covered
by codex_cli_selftest.ml cases for the same surface, not transcribed
line-by-line.

## Upstream module checklist

- [x] `codex-rs/arg0/src/janitor_tests.rs` (test) -> codex_arg0.ml
- [x] `codex-rs/arg0/src/lib.rs` (src) -> codex_arg0.ml
- [x] `codex-rs/arg0/src/linux_startup_env.rs` (src) -> codex_arg0.ml
- [x] `codex-rs/cli/src/app_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/app_server_proxy.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/bin/logs_client.rs` (src) -> codex_cli_logic.ml (Args/filter/timestamp/format_row surface; SQLite tail loop is protocol-track state DB wiring)
- [x] `codex-rs/cli/src/cloud_config.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/config_override_args.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/config_override_args_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_install.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_install_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_telemetry.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_update_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/cloud_config.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/cloud_config_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/pid_tracker.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/seatbelt.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/desktop_app/mac.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/desktop_app/mod.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/desktop_app/windows.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/doctor.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/auth_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/background.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop/macos_security.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop/macos_security_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop/platform.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop/windows_security.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop/windows_security_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/desktop_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/disk.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/disk_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/filesystem_paths.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/filesystem_paths_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/git.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/network.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/network_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/output.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/output/detail.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/progress.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/runtime.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/sandbox.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/sandbox_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/security.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/security_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/system.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/thread_inventory.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/title.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/updates.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/windows_dev_drive.rs` (src) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/doctor/windows_dev_drive_tests.rs` (test) -> codex_doctor.ml (+spec flags)
- [x] `codex-rs/cli/src/exec_args_tests.rs` (test) -> codex_cli_spec.ml + codex_cli_parse.ml
- [x] `codex-rs/cli/src/exec_server_args_tests.rs` (test) -> codex_cli_spec.ml / codex_cli_logic.ml
- [x] `codex-rs/cli/src/exit_status.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/git_credential.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/lib.rs` (src) -> codex_cli_spec.ml (sandbox command)
- [x] `codex-rs/cli/src/login.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/login_status_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/login_storage_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/main.rs` (src) -> codex_cli_spec.ml + codex_clap.ml + codex_completion.ml
- [x] `codex-rs/cli/src/marketplace_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_cmd_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_login.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_login_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/migrate_nfs_db.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/migrate_rollouts.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/plugin_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/plugin_cmd_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/queue_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/remote_control_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/sandbox_setup.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/sandbox_uninstall.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/shared_sandbox_launcher.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/state_db_recovery.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/wsl_paths.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/exec/src/approval_warning.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/cli.rs` (src) -> codex_cli_spec.ml + codex_cli_parse.ml
- [x] `codex-rs/exec/src/cli_tests.rs` (test) -> codex_cli_spec.ml + codex_cli_parse.ml
- [x] `codex-rs/exec/src/conversation_options.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/daybreak.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/event_processor.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_human_output.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_human_output_tests.rs` (test) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_jsonl_output.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_jsonl_output_tests.rs` (test) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/exec_events.rs` (src) -> codex_exec_events.ml
- [x] `codex-rs/exec/src/launch_flags.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/lib.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/lib_tests.rs` (test) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/main.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/main_tests.rs` (test) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/mcp_log_filter.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/remote.rs` (src) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/remote_tests.rs` (test) -> codex_exec_logic.ml
- [x] `codex-rs/exec/src/worktree.rs` (src) -> codex_exec_logic.ml

## Flattened flag-definition sources (outside the three dirs)

- [x] `codex-rs/utils/cli/src/{shared_options,config_override,cloud_options,sandbox_mode_cli_arg,approval_mode_cli_arg,server_startup}.rs` -> codex_cli_spec.ml
- [x] `codex-rs/websocket-auth/src/lib.rs` WebsocketAuthArgs -> codex_cli_spec.ml
- [x] `codex-rs/exec-server-cli/src/command.rs` ExecServerCommand -> codex_cli_spec.ml
- [x] `codex-rs/tcp-tunnel/src/lib.rs` Args + transport.rs Mode + ssh.rs PUBLIC_GATEWAY -> codex_cli_spec.ml
- [x] `codex-rs/execpolicy/src/execpolicycheck.rs` -> codex_cli_spec.ml
- [x] `codex-rs/app-server/src/{startup_config,code_mode_host,plugin_mcp_launch}.rs` arg groups -> codex_cli_spec.ml
- [x] `codex-rs/tui/src/cli.rs` TuiCli (flattened at root/resume/fork) -> codex_cli_spec.ml

## Completion generator (vertical depth, 2026-12-23)

codex_completion.ml re-implements the clap_complete 4 generators for
bash/zsh/fish/elvish/powershell over the full spec tree: hidden
commands/args included, visible aliases (subtree duplicated for
elvish/fish/powershell, transitions/dispatch for bash/zsh), the
synthetic `help` subcommand tree, global-arg propagation,
long-help-first-paragraph descriptions, possible values, DirPath /
PathBuf value hints (codex_clap value_hint + possible_value_help).
Generated size vs oracle captures (codex-cli 0.164.0-alpha.9,
fixtures/golden/oracle/); remaining diff is version skew (apply/
cloud/stdio-to-uds vs git-credential/migrate-nfs-db, -c/--enable/
--disable wording incl. the long config description repeated per
command) plus clap internal arg ordering, registered as
completion-* known diffs.  Spec is not rolled back (lion policy).

| shell      | occx bytes | oracle bytes |
|------------|-----------:|-------------:|
| bash       |     232084 |       239174 |
| zsh        |     205406 |       242593 |
| fish       |     225185 |       194233 |
| elvish     |     126896 |       164699 |
| powershell |     232165 |       268495 |

## Subcommand execution layer (vertical depth, 2026-12-23)

Real logic in this partition, integrator wires stores/IO:
features list formatting + config.toml [features] edit + messages
(cli/src/main.rs), mcp add transport validation/construction +
server-name validation (mcp_cmd.rs), login-status decision +
safe_format_key (login.rs), git-credential request handling
(git_credential.rs), doctor local producers terminal.env /
state.paths / network.environment / runtime.search (doctor.rs, no
network), clap ArgGroup (mcp add transport) + required_unless_present
(tcp-tunnel environment_id) engine validation (codex_clap.ml).

## Stub-clearing pass (2026-12-23, 12h no-network/no-debug rule)

All 9 STUB marker lines in lib/cli code eliminated (grep STUB over *.ml/*.c = 0);
only minimum compile sanity run (dune build -j 2
occx/lib/cli/codex_cli_parse.cma, ok), no new tests, no online or
login/dialogue testing, wording/logic transcribed from upstream
52baeae and not personally verified beyond compilation.

1. clap num_args=3 + startup_mode group: codex_clap Fixed_values N
   (exactly N values/occurrence, repeatable, inline =value counts as
   first, clap shortfall error), value_names in help/error display;
   plugin_mcp_launch_args use it verbatim; ArgGroup startup_mode on
   app-server (non-multiple) and requires="startup_mode" resolution
   for startup_client_info (app-server/src/{plugin_mcp_launch,
   startup_config}.rs).  into_settings validation transcribed in
   codex_cli_logic plugin_mcp_launch_settings (PluginId::parse,
   server-name, absolute-path, duplicate command/env errors,
   launch-env JSON validation).
2. exec_events typed payloads: WebSearchAction
   (protocol/src/models.rs, serde(other) -> Other_action),
   McpToolCallItemResult {content, _meta?, structured_content},
   arguments/results as typed json_value (serde_json::Value) with
   lossless parser/serializer (number spelling + object order
   preserved).  Field names changed arguments_json/result_json/
   action_json -> arguments/result/action (no in-repo constructors
   outside this partition used the old fields).
3. arg0 execution: run_dispatch drives integrator-supplied helper
   mains in upstream order with cfg gating + apply-patch exit codes;
   in-place environ scrub + unsetenv is codex_arg0_stubs.c
   (linux_startup_env.rs byte rule, duplicate entries, volatile
   stores); load_dotenv/set_filtered, prepare_aliases_in_home
   (0700, .lock flock, symlinks), janitor_cleanup (rename-while-
   locked), prepare_path_env warning path are real filesystem/env
   code.
4. exec execution: initial_operation decision (review/resume/fork/
   plain + fork guards), finish_turn loop (error_seen, interrupt
   targeting in-process vs cloud/remote, goal updates/deadline,
   lagged warning, shutdown), server-request rejection table,
   notification filter, prompt BOM/UTF-16/UTF-8 decoding,
   load_output_schema, remote/cloud validation + prepare,
   worktree fork_source — against integrator client callbacks
   (app-server client body is the appserver track's).
5. doctor producers: local disk/git/system/title/filesystem-paths
   producers probe directly; auth/config/mcp/installation/sandbox/
   security/background/desktop/websocket/provider-reachability/
   updates/thread-inventory producers take the integrator's
   classified probe result and own status/summary/details/issues/
   remediation wording (doctor.rs + doctor/*.rs).
6. cli subcommand long tail: login secret/outcome decisions,
   workload-identity + logout outcomes, plugin/marketplace labels,
   JSON outputs and upgrade outcome, remote-control human/pairing/
   stop output, daemon confirm, sandbox setup identity + uninstall
   gate, shared sandbox launcher protocol (request parse/validate,
   ready/error/exited JSON, base64 stdin), app-server proxy relay
   (real Unix-socket stdio relay), app/desktop launch plan,
   debug-sandbox type plan, mcp-login decision, queue/migrate
   summaries, logs_client Args/filter/timestamp/format_row.

## Remaining long tail (registered, not STUB-marked in code)

- Bodies owned by other tracks, entered here as callbacks/classified
  results only: helper mains (sandbox/tools/appserver), app-server
  client transport + turn submission, OAuth/browser/device flows
  (provider), marketplace/plugin fetch+install and daemon lifecycle
  process management, doctor live probe transport (HTTP/WebSocket/
  auth store/thread DB), desktop app open/install (macOS/Windows),
  sandbox provisioning (Windows), logs_client SQLite tail loop.
  Wiring them is integrator work; no placeholder bodies remain in
  this partition.
- Windows/macOS arms transcribed (batch alias body, sandbox
  setup/uninstall, desktop plan, security endpoint) but not
  executable on Linux x64, matching upstream cfg.
- completion byte-identity vs oracle remains the registered
  version-skew known diff (see above); arg ordering semantics are
  now modelled explicitly (see precision pass below), no oracle
  differential was run (hard rule).
- Nothing in this pass was run against a live backend, login flow
  or dialogue (12h hard rule); byte-exactness of new wording is
  transcription-only until the differential round.

## Reuse (ococ)

- codex_clap.ml: did-you-mean technique after ococ lib/cli.ml,
  reimplemented as clap's Jaro-Winkler; help/completion generation
  after ococ lib/completions.ml static generation. No code carried
  verbatim (opencode names/semantics, lion criterion).
- New modules (arg0/exec_logic/doctor/cli_logic): no ococ counterpart
  without opencode semantics; fresh transcription, noted per header.
- Stub-clearing pass: ococ lib/json.ml / auth_login.ml carry
  opencode shapes/semantics and were not reused (lion criterion);
  json_value, environ scrub C stub, proxy relay and all decision
  layers are fresh transcriptions of the codex upstream named in
  each module header.  No ococ code carried verbatim this pass.

## Precision pass (2026-12-23, T3 cli long tail, no-network/no-debug)

Cleared registered precision items; minimum compile sanity only
(dune build -j 2 occx/lib/cli/codex_cli_parse.cma), no network,
login/dialogue or oracle differential work; wording/logic is
transcription from upstream 52baeae, not personally verified.

1. doctor output (doctor/output.rs + output/detail.rs): full human
   report -- Notes section (update/desktop/rollout/sandbox/non-OK/
   mixed-auth), per-category display summaries, row description
   (issue summary / remediation suffix), detail-row conversion
   (category layouts, PATH-entry and feature-flag truncation,
   database path+integrity rows, rollout summary, issue expected/
   remedy attachment, path shortening to ~/48 chars, timestamp
   humanization), redaction (secret keys, credential-prefix and AWS
   key identifiers, URL userinfo/query/fragment/path segments,
   env-var presence rules), owo-colors styling helpers, summary
   idle/notes counts, detailed/summary footers.  Redacted JSON:
   serde_json pretty print, checks keyed by id in BTreeMap order,
   structured details (redact, split on first ": ", repeated keys
   as arrays, sorted keys, editor/pager collapse to "set"), issues
   and notes omitted when empty.
2. doctor producers (doctor.rs + doctor/*.rs): build-report check
   order per config arm, run/exit decision, colour enablement,
   config-load-failure report, config override decisions;
   installation (install context/layout, managed-by npm/bun/Vite+/
   pnpm, PATH codex entries), config (scope/overrides, feature
   flags, legacy flags, startup-warning counts), auth (provider
   requirement, workload identity, stored-mode issue tables, env
   vars), MCP (stdio resolution/cwd/env, HTTP bearer/header env,
   transport counts, required vs optional), terminal (name/
   multiplexer, size, colour, terminfo, locale, issue table),
   state (path readiness, DB integrity injection, local rollout
   stats), network (proxy env wording, CA cert file checks, 407 /
   error classification), search (bundled vs system rg), sandbox
   helpers, security endpoint (complete/partial/unavailable,
   macOS systemextensionsctl and Windows sc.exe classification),
   filesystem paths (budgets, literal-path merge, fs-probe exit
   codes), background server (daemon state/settings bounded read,
   socket status, concise probe error), desktop (log discovery
   limits, handshake log parsing, correct
   desktop.app_server.handshake id), updates (strict version
   compare, install-method actions, cached version, Windows Store
   manifest), thread inventory (real rollout scan of sessions/
   archived_sessions, header thread-id extraction, filename parse
   incl. reverted rollouts, DB parity: missing/stale/archive
   mismatch/duplicates, capped samples, correct
   state.rollout_db_parity id), progress (Checking/Still checking
   heartbeat, quiet/TTY gating).  In-place fixes: disk format
   (GiB/MiB only) + remedies + statvfs available_space
   (codex_doctor_stubs.c, first-dir-ancestor measure), git
   (selected/PATH candidates/.git entry, warning only when repo
   detected without git), system (locale/editor/pager env, OS
   language summary), title (full item-id table, dedup invalid
   items, project source/value, 24-char truncation), network env
   wording, search rg-only, state summary, background/desktop ids,
   full_known_checks in build-report order with real ids.
3. debug sandbox (debug_sandbox.rs + cloud_config.rs): managed
   requirements mode, seatbelt/windows platform errors, sandbox
   state parse/cwd errors, managed-requirements inclusion rule,
   external-profile read-only conversion, disable-network guard,
   transparent-TCP guards, backend selection, Linux credential
   file rules, spawn plan (empty command, network-disabled env,
   piped/kill-on-drop), macOS denial report + seatbelt message
   parse + log predicate, config plan (permissions profile /
   keep effective / legacy read-only rebuild; legacy override key
   is sandbox_mode only), cloud bootstrap decision.
4. migrate/queue/logs/nfs/state-db: migrate-rollouts progress
   modes/cadence/line, human report (counts, storage before/after,
   dry-run hint, verbose outcomes, 20-exception cap + overflow),
   thread storage bytes (recursive sessions/archived + DB -wal/
   -shm), failed-outcome error; migrate-nfs-db Unix gate, warnings,
   permission prompt/cancel, per-DB outcome lines; queue restricted
   options, help configuration (deprecated config help, cd heading),
   validation errors (cd+remote/model/image/other/positional/model
   config override); logs_client filter construction (--from/--to
   parse context, empty entries dropped), direct-DB resolution,
   backfill/new-rows/max-id queries, backfill reversal + last_id,
   tail step, row formatting (millis RFC3339, level padded in
   original case, invalid-ts fallback, apply_patch coloured form);
   state DB locked/damaged guidance selection +
   sqlite_error_detail_is_lock.
5. completion (clap_complete semantics): explicit arg ordering --
   own declaration order, inherited globals top-down (nearer
   ancestor first), dedup by id keeping first, then --help, then
   --version (clap_effective_args/clap_child_inherited); fish now
   emits one complete line per long and visible alias (short on
   the first), matching bash/zsh/elvish/powershell alias handling.
   Byte identity vs the older oracle stays version-skew registered.
6. exec_events json_value: serde_json error wording with line/
   column (expected value, key must be a string, expected `:` /
   `,` or `}` / `,` or `]`, trailing characters, EOF while parsing
   value/object/list/string, control character in string, invalid
   number/escape, lone leading surrogate); lossless number
   spelling and object order preserved.

Remaining long tail after this pass: other-track bodies/transports/
stores as above; .jsonl.zst decoding injected by the protocol
track (cli owns scan/parity/header logic after line-reader
injection); full RolloutItem/SessionSource decode and TOML parse
verdicts injected; Windows/macOS arms not executable on Linux x64;
exact nested ANSI composition (owo-colors) and a few dependency
error wordings (which missing-binary, cached-version parse) are
transcription approximations; completion byte identity is
version-skew registered.  Nothing was run live (hard rule).

Reuse this pass: no ococ code carried verbatim.  Doctor/debug/
migrate/queue/logs logic has no ococ counterpart without opencode
semantics (lion criterion) and is fresh transcription; ococ
lib/json.ml and auth_login.ml again not reused.  Prior reuse notes
(did-you-mean technique, static completion generation) unchanged.

## Round-3 dispatch/session depth (2026-12-23, no-network/no-debug)

New module codex_cli_dispatch.ml (992 lines) + positional conflicts
in codex_clap.ml + SessionTuiCli prompt/last conflict in
codex_cli_spec.ml; minimum compile sanity only
(dune build -j 2 occx/lib/cli/codex_cli_parse.cma, ok), no network,
login/dialogue or oracle differential work.

- [x] cli/src/main.rs dispatch_cli pure guards in upstream order:
  --cloud surface, session/agents/exec conflicting remote endpoints,
  agents inheritance + launch guards (prompt/images, remote local
  provider/add-dir incl. sandbox_workspace_write writable_roots
  override scan), exec cloud guard + error exit, tcp-tunnel OAuth
  wording, app-server startup-flag/startup-config guards, sandbox
  unsupported-OS + launcher args, git-credential quit line.
- [x] reject_* helpers verbatim: remote mode, worktree (exec
  plain/resume/review/fork table), root/app-server strict-config
  name tables (incl. daemon subcommand names), profile_v2 guard +
  loader overrides shape, prepend_config_flags precedence.
- [x] Session selection: finalize resume/fork (--last positional
  reinterpreted as prompt, picker/last/session_id/show_all,
  include_non_interactive), merge_interactive_cli_flags precedence +
  CRLF normalisation + auto-review preset rule, finalize archive
  overrides/strict-config; spec now models SessionTuiCli
  prompt conflicts_with "last" (positional pconflicts_with in
  codex_clap, clap conflict error shape).
- [x] archive/delete/unarchive execution semantics
  (tui/src/session_archive_commands.rs): delete_action --force UUID
  rule, success messages, UUID-precedence target plan (delete-prompt
  reads first), name-lookup scope/collections per action,
  source kinds (cli/vsCode + local exec), not-found / invalid-id /
  confirm prompt / cancelled / no-daemon-remote / classified
  start-app-server error wording, unarchive name precedence.
- [x] resume/fork startup lookup (tui/src/lib.rs): cloud UUID/name
  plan, thread-not-loaded invalid-request rule, unexpected session
  ID error, model-provider filter per action, --last
  StateDbOnly->ScanAndRepair fallthrough + candidate acceptance.
- [x] doctor/debug/migrate/queue/agents adjacent dispatch wording:
  debug subcommand remote-reject names, trace-reduce default
  state.json output, prompt-input item building + bypass
  approval/sandbox mapping, models runtime-auth condition,
  clear-memories message; doctor/migrate/queue bodies were already
  covered in prior passes (see above) and are unchanged.
- [x] handle_app_exit plan, run_update_action / run_update_command /
  update_cli_and_daemon wording + daemon skip priority, features
  stage_str/to_overrides/list formatting/enable-disable/policy/
  under-development warning, login dispatch decision table,
  run_interactive_tui guards (no-daemon+remote, terminal warning,
  agents TTY), confirm answer rule, finish_tui disconnect flag,
  completion binary name/default shell (generator unchanged;
  oracle byte diff stays version-skew registered, spec not rolled
  back per lion policy).

Reuse this pass: checked ococ lib/cli.ml session archive/resume --
opencode store semantics (time_archived, compaction resume hook),
no codex wording; per lion criterion nothing carried verbatim,
fresh transcription noted in module header.

Remaining long tail: effectful bodies owned by other tracks
(TUI launch/picker rendering, app-server RPC + named-session lookup
transport, config load, updater spawn, debug prompt construction /
model catalog fetch, trace replay) enter as classified inputs;
Windows update-command resolution transcribed, not executable on
Linux x64; completion byte identity vs older oracle remains the
registered version-skew known diff.  STUB markers in lib/cli code:
0.  Nothing was run live (hard rule to 2026-12-24 07:36 CST).
