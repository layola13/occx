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
- [x] `codex-rs/cli/src/app_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/app_server_proxy.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/bin/logs_client.rs` (src) -> codex_cli_subcommand_logic.ml (Args/filter/timestamp/format_row surface; SQLite tail loop is protocol-track state DB wiring)
- [x] `codex-rs/cli/src/cloud_config.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/config_override_args.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/config_override_args_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_install.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_install_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_telemetry.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/daemon_update_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/cloud_config.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/cloud_config_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/pid_tracker.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/debug_sandbox/seatbelt.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/desktop_app/mac.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/desktop_app/mod.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/desktop_app/windows.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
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
- [x] `codex-rs/cli/src/exec_server_args_tests.rs` (test) -> codex_cli_spec.ml / codex_cli_subcommand_logic.ml
- [x] `codex-rs/cli/src/exit_status.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/git_credential.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/lib.rs` (src) -> codex_cli_spec.ml (sandbox command)
- [x] `codex-rs/cli/src/login.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/login_status_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/login_storage_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/main.rs` (src) -> codex_cli_spec.ml + codex_clap.ml + codex_completion.ml
- [x] `codex-rs/cli/src/marketplace_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_cmd_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_login.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/mcp_login_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/migrate_nfs_db.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/migrate_rollouts.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/plugin_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/plugin_cmd_tests.rs` (test) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/queue_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/remote_control_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/sandbox_setup.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/sandbox_uninstall.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/shared_sandbox_launcher.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/state_db_recovery.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/wsl_paths.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_subcommand_logic.ml (wording/logic)
- [x] `codex-rs/exec/src/approval_warning.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/cli.rs` (src) -> codex_cli_spec.ml + codex_cli_parse.ml
- [x] `codex-rs/exec/src/cli_tests.rs` (test) -> codex_cli_spec.ml + codex_cli_parse.ml
- [x] `codex-rs/exec/src/conversation_options.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/daybreak.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/event_processor.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_human_output.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_human_output_tests.rs` (test) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_jsonl_output.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/event_processor_with_jsonl_output_tests.rs` (test) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/exec_events.rs` (src) -> codex_exec_events.ml
- [x] `codex-rs/exec/src/launch_flags.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/lib.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/lib_tests.rs` (test) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/main.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/main_tests.rs` (test) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/mcp_log_filter.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/remote.rs` (src) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/remote_tests.rs` (test) -> codex_exec_run_logic.ml
- [x] `codex-rs/exec/src/worktree.rs` (src) -> codex_exec_run_logic.ml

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
   codex_cli_subcommand_logic plugin_mcp_launch_settings (PluginId::parse,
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

## Round-4 effectful-body semantics (2026-12-23, no-network/no-debug)

New module codex_cli_effect_decisions.ml (2,885 lines) + dune module entry;
minimum compile sanity only (dune build -j 2
occx/lib/cli/codex_cli_parse.cma, ok after waiting out a sibling
track's build lock), no tests run, no network, login/dialogue or
oracle differential work.  Live execution backends stay with the
integrator/owning tracks as classified inputs; this pass
transcribes their decision/classification/wording layer:

- [x] TUI launch/picker (tui/src/lib.rs): AppServerTarget
  (preserve_selected_backend, uses_remote_workspace,
  uses_embedded_network_policy, auth_config_for_cloud_loader,
  thread_params_mode, connect search-MCP plan), remote connect
  args, 50ms daemon-socket probe classification,
  start_app_server/connect_or_fallback (fallback demotion,
  FAILURE_HINT), app_server_target_for_launch guard order,
  config-cwd/backend-preference/environment-loading/latest-cwd
  decisions, resolve_startup_resume_or_fork_cwd plan,
  loader_overrides_are_default, alt-screen mode, login status +
  onboarding/provider-wizard gates, run_main outcome plan
  (StartupCancelled/fatal restore/migration hint), picker
  loading affordances, shutdown order, legacy log path,
  config-load exit wording.
- [x] App-server RPC + named-session lookup (tui/src/lib.rs,
  tui/src/named_session_lookup.rs): thread/read + thread/list
  method names, resume_source_kinds, full ThreadListParams shape
  + JSON, latest_session_lookup_params (StateDbOnly ->
  ScanAndRepair fallthrough + candidate acceptance), cloud
  UUID/name startup plan, UUID thread/read outcome classification
  (-32600 thread-not-loaded, data stripping, unexpected-id
  error), named lookup params (limit 100, created_at,
  state-db-only), display_label, needs-index/stored-matches/
  index-candidate rules, unverified-cursor detection, local path
  root guard, candidate pre-filter, verification choice,
  skippable verify-error message table, post-verify acceptance
  incl. rename-index recheck and paginated mismatch bail,
  ambiguity (multiple/paginated) wording, final pagination guard.
- [x] Updater spawn (cli/src/main.rs, tui/src/update_action.rs):
  UpdateAction/DaemonUpdateSource tables, install-method mapping,
  command_args + shlex command_str, handle_app_exit plan,
  spawn plan (daemon handoff env CODEX_DAEMON_TELEMETRY_HANDOFF,
  Unix cwd "/", Windows tempdir + absolute-PATH resolution +
  powershell.exe forcing, before/success/failure wording),
  Windows PATH filtering + error wording, debug-build /
  unknown-install gates, daemon-update skip priority
  (workload-identity > access-token > exec-server-url) +
  messages + failure context, updater factory steps.
- [x] Debug prompt construction (cli/src/main.rs,
  core/src/prompt_debug.rs): extension-registry assembly
  decisions, overrides (ephemeral forced, oss raw reasoning,
  hook-trust, api-key env off), web_search override,
  build_prompt_input + from-session step order, fatal-message
  classification, pretty-JSON output.
- [x] Model catalog fetch (cli/src/main.rs,
  models-manager/src/manager.rs): RefreshStrategy wire names +
  per-strategy fetch decision, debug-models plan (bundled vs
  OnlineIfUncached, api-key env on, runtime-auth condition),
  endpoint-response identity invariant, build_available_models
  pipeline (priority sort, injected auth filter/default marking),
  raw-catalog projection, static-manager defaults.
- [x] Trace replay (cli/src/main.rs, rollout-trace bundle/
  reducer): layout constants + schema versions (manifest 3,
  reduced 4), default state.json output, replay step order,
  manifest schema gate wording, read/open/line error contexts,
  blank-line classification, Unclosed-prefix semantics, ordinal
  starts.
- [x] Feedback/upload (feedback/src/upload.rs,
  report_upload.rs): size limits (200MiB/1MiB), gzip-magic
  envelope headers, parse_retry_after, X-Sentry-Rate-Limits
  quota parsing, send_envelope retry classification (event never
  replayed, attachment 250/500ms retries, 429/rate-limit stops,
  deadline rules), envelope gzip-vs-raw choice, attachment size
  gates, FeedbackDelivery classification (300s part timeout,
  Retry-After max/default-60s, bare-429 default, Unconfirmed),
  auth-tag retention rule.  The Sentry DSN value is deliberately
  not transcribed (credential-shaped constant).
- [x] Remote control (cli/src/remote_control_cmd.rs): run
  dispatch plan, daemon-start fallback classification,
  daemon_eligible gate table, progress-line suppression +
  wording, foreground socket layout/timeouts/runtime options,
  startup race plan (ready/stopped/ready-failed/exited, abort
  rules), start JSON (foreground/daemon) + ensure-startable +
  human lines + daemon identity lines, stop wording per
  lifecycle status, pairing JSON/human + missing-code error.
- [x] Plugin catalog/marketplace (cli/src/plugin_cmd.rs,
  marketplace_cmd.rs): remote-catalog context gate,
  fetch_remote_marketplaces gate order + failure resolution
  (warn-empty vs propagate, uses_global_catalog), add refetch
  rule, resolve_remote_plugin / find_marketplace_for_plugin
  exactly-one errors, list source selection + curated-fallback
  need, remove gates, policy labels, JsonPluginSource shapes +
  JSON + human SOURCE rendering, entry version/enabled rules,
  list JSON split + human table renderer + BrokenPipe success,
  add/remove JSON + human lines, configured-source filtering,
  snapshot-issue classification/rendering + load-error attach +
  implicit-system roots, marketplace add/list (issue merge,
  root dedupe, table/JSON) / upgrade steps / remove outputs.

Reuse this pass: checked ococ lib/catalog_fetch.ml (models.dev
opencode catalog semantics), lib/cli.ml, lib/json.ml,
auth_login.ml, sqrequest/ (Bun-shaped gateway transport),
mini/permission/platform/C stubs -- none carried verbatim per
lion criterion; table padding technique reimplemented to
plugin_cmd.rs widths.  New-write share: 100% of the 2,885 lines
(fresh transcription, sources named in the module header).

Remaining long tail: live backends themselves (TUI rendering/
picker UI, app-server transport + thread/read/list execution,
config load, updater process spawn execution, prompt-input
thread execution, catalog HTTP fetch + cache store, trace
reducer graph construction, Sentry HTTP upload, daemon
lifecycle, plugin fetch/install/uninstall and marketplace
git/local mutation) enter as classified inputs for the
integrator/owning tracks; Windows/macOS arms transcribed, not
executable on Linux x64; completion byte identity vs the older
oracle remains version-skew registered.  STUB markers in lib/cli
code: 0.  Nothing was run live (hard rule to 2026-12-24 07:36
CST).

## Round-5 clap value_parser / conditional-requirements depth (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2
occx/lib/cli/codex_cli_parse.cma and codex_cli_selftest.exe, ok);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle differential work.  Net +1,103 lines in
lib/cli (19,354 -> 20,457 .ml lines), STUB markers still 0.

- [x] clap value_parser engine (codex_clap.ml): typed parser per
  arg/positional, canonical stored value (clap stores the parsed
  type), invalid-value error shape `error: invalid value '<v>'
  for '<arg>': <reason>` exit 2.  Parsers transcribed:
  NonEmptyStringValueParser (queue message, service-tier,
  model-provider), value_parser!(u64).range(1..) (migrate
  --max-mib-per-second, i64 parse + range wording), typed ints
  u16/u64/usize/NonZeroU16 with Rust ParseIntError wording
  (ws-max-clock-skew-seconds, responses-api-proxy port,
  tcp-tunnel port, logs backfill/poll-ms), ProfileV2Name
  (--profile everywhere, protocol config_types), ThreadId
  uuid::parse_str forms + uuid error wording (migrate --thread),
  parse_env_pair (mcp add --env), parse_absolute_path /
  parse_socket_path (sandbox readable roots, app-server proxy
  --sock; lexical absolutize against cwd), startup_path
  (model-catalog-file/log-dir, ~ passthrough + FilePath/DirPath
  hints), SessionSource::from_startup_arg (trim/lowercase,
  empty error), AppServerTransport from_listen_url (stdio/unix/
  ws/off + Display wording), code-mode-host parse_host_url
  (scheme/host/fragment/credentials/path rules), url::Url
  (tcp-tunnel proxy-url), SocketAddr (tcp-tunnel target),
  TcpUpstreamProxy host:port nonzero, RequestDispatchMode
  NonZeroUsize (concurrent-requests), serde_json ClientInfo
  (startup-client-info: name/title/version shape, missing-field
  and type wording with line/column).
- [x] clap conditional/env/case edges: requires_if(value, arg)
  (exec-server remote-transport direct -> aws_sigv4,
  exit-on-stdin-close true -> remote; flag/default effective
  values), env = "VAR" injection for bool/value args with
  invalid-env error and `[env: VAR=]` long-help extra
  (exec-server proxy-private-ips / exit-on-stdin-close),
  ignore_case value_enum with canonicalisation (logs level),
  allow_hyphen_values trailing positional (execpolicy check
  COMMAND: unknown hyphen token starts it, defined flags still
  parse first).
- [x] Standalone Parser specs not in the root tree
  (codex_cli_spec.ml): logs_client Args (codex-state-logs,
  env CODEX_HOME), SandboxSetupCommand (sandbox_user ArgGroup
  required, user/current-user conflict, user requires
  codex-home), standalone app-server AppServerArgs
  (--session-source default vscode; differs from `codex
  app-server`, which hardcodes VSCode upstream).
- [x] Exit-code classification table (codex_cli_subcommand_logic.ml):
  clap 2 / help+version 0 / anyhow main Err 1 with Error line /
  silent process::exit(1) guards / doctor Fail+probe codes /
  debug-sandbox child status (128+signal) / windows session
  verbatim / exec error_seen+truncated finish rule /
  handle_app_exit fatal.  Doctor/debug/migrate/queue/agents/
  archive bodies were covered in rounds 1-4 and are unchanged;
  completion generator unchanged (env/requires_if/typed parsers
  have no clap_complete surface; possible values already
  emitted), oracle byte diff stays version-skew registered.

Reuse this pass: no ococ code carried verbatim.  ococ lib/cli.ml
flag validation and lib/json.ml carry opencode shapes/semantics;
per lion criterion the parsers, ClientInfo check and exit table
are fresh transcriptions of the upstream named in each header.
New-write share: 100% of the +1,149/-46 diff lines.

Remaining long tail: rama HostWithPort and url crate error
wording reduced to the failure classes these flags can hit
(exact dependency messages for exotic hosts are approximations);
serde_json ClientInfo grammar errors approximated beyond the
common shapes; env injection covers leaf-command args (global
env args inherited into subcommands are not re-read); live
backends/other-track bodies as before; Windows/macOS arms not
executable on Linux x64.  Nothing was run live (hard rule to
2026-12-24 07:36 CST).

## Round-6 feedback archive + plugin bundle + subcommand tail (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2
occx/lib/cli/codex_cli_parse.cma and codex_cli_selftest.exe);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle differential work.  New module
codex_cli_feedback_bundle.ml (wired into dune + codex_cli_parse
as Feedback_bundle), STUB markers still 0.

- [x] Feedback command surface (cli/src/main.rs,
  app-server-protocol common.rs, feedback_processor.rs,
  tui/src/app/feedback_upload.rs): NO `codex feedback`
  subcommand upstream (clap unknown-subcommand, exit 2); entry
  points feedback/upload + feedback/save RPCs, TUI LocalZip
  destination ($CODEX_HOME/feedback/codex-diagnostics-<ts>-
  <suffix>.zip, staging dir/client-log tail 1 MiB, omitted-logs
  note, method-unsupported wording), doctor --json --feedback
  subprocess.  Save has no feedback_enabled gate; upload does;
  savePath absolute/conversion guards, semaphore cap 3 +
  overloaded wording, response field shapes.
- [x] Feedback archive packaging (feedback/src/archive.rs,
  lib.rs save_feedback, archive_tests.rs): Limits default
  200 MiB uncompressed / 128 attachments, BudgetWriter
  check-before-write FileTooLarge, guard order/wording
  (absolute/exists/parent), entry order report.json ->
  attachments/%04d/<sanitised basename> -> manifest.json,
  deflated+large_file, manifest JSON shape incl. imageOmissions
  note, Role append decision (optional-at-cap silent omit,
  required count error, path read/missing contexts, manifest-
  priced optional fit check), images-omitted substitution +
  warn, atomic NamedTempFile-in-parent + fsync +
  persist_noclobber (failure publishes nothing), save vs upload
  attachment ordering, event size gate, title/level/fingerprint,
  upload_tags reserved/vacant merge + reason preview, ring
  buffer tail semantics, logger/metadata layer filter tables,
  attachment read rules (regular/size/growth, filename/content-
  type, raw .zst fallback, custom .zst preservation).
- [x] Rollout upload archive (feedback/src/rollout_archive.rs):
  rollouts.tar.gz, tar gnu/0600/mtime 0, invalid/duplicate name
  rules + custom-rollout-<n>.jsonl rename for trusted rollouts,
  oversize skip, envelope framing bytes+ilog10 formula,
  FileTooLarge retry-without-optional, individual fallback.
- [x] Redaction rules (feedback_diagnostics.rs, daemon_logs.rs,
  guardian.rs, feedback_doctor_report.rs, doctor output):
  proxy-env diagnostics reported RAW verbatim (no redaction,
  table order, attachment text format); daemon updater log
  tails (2x256 KiB, legacy fallback break, symlink/nonregular
  reject, warn wording); guardian auto-review-failures.jsonl;
  doctor report subprocess contract (argv, 35 s, stdin null,
  kill_on_drop, first-'{' JSON slice, pretty fallback, tag
  counts/truncate-256, failure-skip warns, --feedback 1 s DB
  scan budget); editor/pager env -> "set" in JSON; transport
  error re-rendered without URL; doctor detail redaction reused
  from Codex_doctor.redact_detail; Sentry DSN still not
  transcribed (credential-shaped).
- [x] Plugin bundle materialization CLI entry (cli/src/main.rs
  plugin dispatch, cli/src/plugin_cmd.rs): reject-remote gate,
  config-override prepend order, add/list/marketplace/remove
  routing + after_help, parse_plugin_selection table, PluginId
  parse/new + validate_plugin_segment/version_segment wording,
  run_plugin_add remote arm (PreferFreshCache -> ForceRefetch
  -> resolve -> install_remote_plugin, attempt-id/effective-
  change None) wrapped in with_archive_verification_telemetry
  (two event names, provider args, dispatch filter, 2 s
  shutdown, bare run without provider).
- [x] Bundle validation/download (plugin-materialization
  remote_bundle.rs, error_subtype.rs): guard order, limits
  (60 s, 100 MiB download, 8 KiB error body + truncation
  suffixes, 512 MiB extracted, 1024-byte remote id), https-only
  scheme + debug loopback-http env hatch, final-URL check
  before status, host-only errors (unknown-host, without_url),
  full error Display taxonomy, download_failure_reason and
  sub_error_type classification (http status table, context
  slug).
- [x] Archive verification (plugin-archive-verification):
  signing metadata serde shape (null absent / object present /
  else malformed-deferred, skip_serializing, Debug omission),
  bundle size/release-id/download-error deserialisation rules,
  RSA_PKCS1_SHA256 + lowercase-hex sha256 + signature/key-id
  bounds, verify order (digest before key fetch), 12-failure
  Display/slug taxonomy, telemetry events/tags, install
  telemetry fields.
- [x] Bundle pack/unpack/stage (plugin_bundle_archive.rs,
  remote_bundle.rs stage/install/checkout): pack guards +
  sorted tree + size-limited buffer, unpack component-checked
  paths (Windows colon rule, empty/escape/link/unsupported
  wording, extracted-size accounting), npm 250 MiB variant,
  .plugin-install- staging, standard-root requirement,
  global-only manifest/app overwrites (Agent Plugin manifest
  untouched, pretty JSON + newline), workspace-hooks condition
  (workspace-directory), replacement backup cleanup rule,
  checkout-to-path guards/prefix/rename + name mismatch.
- [x] Remaining subcommand long tail (cli/src/main.rs): full
  29-subcommand inventory with hidden flags (tcp-tunnel,
  git-credential, execpolicy, responses-api-proxy), exec=e
  alias, app cfg(macos|windows) only -- correctly absent from
  the Linux spec (unknown subcommand, exit 2 there), debug
  sub-inventory, root MultitoolCli usage/about, completion
  bash default, update long about.  Exit codes: plugin clap 2 /
  anyhow 1 / success 0; feedback has no CLI exit code (RPC
  errors; doctor subprocess status ignored).

Reuse this pass: ococ lib/cli.ml, lib/json.ml, lib/blob_store.ml
and sqrequest/ checked -- opencode/Bun shapes, no codex feedback
or plugin wording, nothing carried verbatim per lion criterion.
In-library reuse: Codex_cli_effect_decisions size budgets,
Codex_doctor.redact_detail, Codex_cli_subcommand_logic exit classes.
New-write share: 100% of the new module.

Remaining long tail: live codecs/transports themselves (ZIP/
tar/gzip, HTTP download + signing-key fetch, RSA verify, Sentry
upload, OTEL provider, filesystem staging/replace, doctor
subprocess spawn) enter as classified inputs for the integrator/
owning tracks; feedback_processor/feedback_rollout_* bodies
(appserver track), TUI consent rendering (tui track), plugin
store/manager/reconcile bodies (core-plugins owner), guardian
record caps (state track), ROLLOUT_IMAGES_FILENAME value
(rollout crate, protocol track), mime_guess full table reduced
to feedback extensions + octet-stream fallback; Windows/macOS
arms transcribed, not executable on Linux x64.  Nothing was run
live (hard rule to 2026-12-24 07:36 CST).

## Round-7 bundle download/update CLI surface + clap corners (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2
occx/lib/cli/codex_cli_parse.cma and codex_cli_selftest.exe, ok);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle differential work.  New module
codex_cli_bundle_update.ml (wired into dune + codex_cli_parse as
Bundle_update), STUB markers still 0.

- [x] Presentation/exit model: anyhow main-Err chain rendering
  (single / Caused-by / numbered, alternate {:#} one-line),
  stream assignment (progress/warning/confirm stderr, payload
  stdout), remote-reject-first names for update/doctor/debug*/
  plugin, download-trigger inventory for update, daemon
  update/pid-update-loop, doctor, debug models/prompt-input/
  trace-reduce/clear-memories/app-server, plugin add/list/
  remove, marketplace add/list/upgrade/remove.
- [x] `codex update` order: skip line (stderr) before banner,
  CliUpdate::pending captured before CLI update but its error
  deferred/masked by CLI failure, banner/success/failure
  wording, daemon-half progress before config load, message
  stdout, retry-context wrap; handle_app_exit fatal/daemon
  action presentation.
- [x] Daemon update surface: UpdateOutput JSON field order +
  status wire names, Unsupported/cancelled exit 0, confirm
  install (describe always stderr incl. --yes, TTY gate,
  prompt, cancelled line, no stdout), telemetry outcome/target
  mapping + handoff suppression + record-before-present order,
  dispatch step tables (from-cli / public-stable / ownership
  probe / pid-update-loop).
- [x] Daemon bundle download (app-server-daemon update_loop /
  manual_update / migration / prepare_install / update_policy /
  managed_install): policy gate, CliUpdate pending/allowed skip
  reasons, manual socket protocol (7-byte frames, 16 KiB cap,
  30s replacement retry, dispositions, single-use restore
  authority), update_once guard/fetch/guard-substring/recheck/
  install/restart order with all error wordings, installer
  script fetch errors, env table, stdout-null + 2 KiB stderr
  tail only on failure, cancel sequence, scheduled/background
  timing, migration cutover presentation, prepare-from-package
  guard order + validate_package/platform wording, managed
  version probe wording.
- [x] Doctor: render-then-exit (Fail silent exit 1 after
  report, Warning exit 0, probe exit verbatim), full check
  order around updates, updates probe-only semantics (5s,
  1 MiB, GitHub tag vs Homebrew cask, HTTP/oversize/timeout
  wording, Warning cap, summary unchanged, no PATH helpers),
  desktop append order/deadline/wording (macOS/Windows).
- [x] Debug: remote-reject first; models --bundled (no config/
  auth/fetch, compact JSON) vs OnlineIfUncached refresh;
  prompt-input local build + pretty JSON; trace-reduce
  write-then-print path; clear-memories line; send-message-v2
  local only.
- [x] Plugin/marketplace: verification success/not-required
  silent, failure as anyhow chain with no partial output;
  add remote cache->force-refetch->resolve->download/verify->
  output order, list warning-vs-context by qualification,
  snapshot bail before render, BrokenPipe success, remove
  cache-removal error after uninstall; marketplace config
  built before dispatch, add/list/remove output order,
  upgrade per-marketplace stderr errors first then bail with
  success payload (incl. JSON) suppressed.
- [x] clap corners: help_heading engine support (custom
  section after Options, first-appearance order) + queue
  configure_help applied in spec (restricted shared options
  hidden, --cd under "Local server options (without
  --remote)", --profile visible); --help=<v>/--version=<v>
  unexpected-value errors exit 2; Multi (num_args=1..)
  accepts "-" and "" values like Value.

Reuse this pass: ococ lib/cli.ml, lib/json.ml, sqrequest/ and
lib/blob_store.ml checked -- opencode/Bun shapes, no codex
update/daemon/plugin wording, nothing carried verbatim per
lion criterion.  In-library reuse: Codex_cli_effect_decisions update
tables/spawn plan/json_escape, Codex_cli_feedback_bundle
verification/bundle taxonomy, Codex_doctor updates check,
Codex_cli_subcommand_logic exit classes.  New-write share: 100% of the
new module.

Remaining long tail: live bodies themselves (HTTP installer/
catalog/bundle fetch, installer/package-manager execution,
git clone/fetch, RSA verify, daemon process/socket lifecycle,
doctor probe transport, model catalog refresh) enter as
classified inputs for the integrator/owning tracks; clap
`help help` synthetic subcommand help text and unknown-long
`--foo=<v>` error arg rendering remain approximations;
queue global -c help text is the root global wording (upstream
queue-local config help override not modelled for the global);
Windows/macOS arms transcribed, not executable on Linux x64;
completion byte identity vs the older oracle remains
version-skew registered.  Nothing was run live (hard rule to
2026-12-24 07:36 CST).

## Round-8 live execution wiring semantics (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2
occx/lib/cli/codex_cli_parse.cma and codex_cli_selftest.exe, ok
after waiting out sibling build locks); selftest cases added but
not run (hard rule), no network, login/dialogue or oracle
differential work.  New module codex_cli_pipeline_drivers.ml (2,519
lines, wired into dune + codex_cli_parse as Live_exec), STUB
markers still 0.  Pipelines are real drivers over injected
effect records: order/guards/retry/cancellation/error precedence
live here, HTTP/process/socket/store bodies stay with the
integrator/owning tracks.  Tar unpack writes for real to a
caller-owned staging directory.

- [x] Helper dispatch (arg0/src/lib.rs, linux_startup_env.rs,
  cli/src/main.rs main + sandbox-launcher arm): full startup
  driver -- build-info, resume-token copy, remote-control flag,
  per-key scrub+remove, linux spawn-helper init, pre-runtime
  role resolution (inner-exe-fd, exe_name, argv1 markers, cfg
  fallthrough), apply-patch-arg1 sub-order (UTF-8 PATCH, cwd,
  runtime, exit codes), dotenv, PATH aliases + package-PATH
  fallback decision, current_exe, bwrap seal + self-helper
  registration, codex-main thread (16 MiB) with runtime built
  inside, Arg0DispatchPaths construction, sandbox-launcher
  check inside the closure (linux/macos, exactly one arg),
  guard drop after main_fn.  Step trace returned for
  differential comparison.
- [x] Installer fetch/run (app-server-daemon update_loop.rs,
  backend/windows.rs job contract): InstallerHttp boundary
  (exact bytes on success, status-only otherwise, fetch/read
  contexts), guard-substring checks in order (mode guard, then
  daemon-only), child plan (unix /bin/sh -s own process group,
  windows PowerShell + SystemRoot guards, Cli-trigger tempdir
  cwd/TMPDIR isolation, env table from Bundle_update), real
  2 KiB stderr tail ring with upstream chunking, spawn ->
  stderr take -> drain start -> windows job -> stdin take ->
  write (cancel race) -> close -> wait (cancel race) order,
  success aborts drain, failure drains 1s then trimmed-tail
  bail, cancel_installer step table (TERM group, 2s, KILL
  group, owner-checked lock-dir removal, reap).
- [x] Update pipeline (update_loop.rs, manual_update.rs,
  migration.rs, cli/src/main.rs update arms, daemon_install.rs):
  update_once driver with both guard passes, unstable gates,
  restore expected-release check, fetch/run cancellation,
  stable recheck, package_selected diagnostic, restart-mode
  selection and Busy/AlreadyCurrent/NotReady outcome table;
  CliUpdate pending/allowed (NotFound silent, diagnostic
  reasons, windows elevated skip) + skipped-error swallow;
  update_cli_and_daemon capture-before/mask-error order with
  skip-gate priority; run_update_action spawn order (daemon
  handoff env, package-manager cwd isolation); handle_app_exit
  decision; manual socket protocol steps (7-byte frames, 16 KiB
  cap, replacement deadline, unsupported-updater replacement),
  handle_request disposition table, manual run
  unsupported/updated/message rules; migration step table +
  error inventory + cutover order; background-check gate/backoff;
  scheduled-loop startup/timer decisions; adopt/reexec decision.
- [x] Prepare/install (prepare_install.rs, install_lock.rs):
  install-lock tool probe, directory-lock atomic publish +
  600s stale steal, file-lock retry classes, deadline/poll;
  prepare_from_package step table (Missing/Replace arms),
  error inventory, platform_target, stable_version,
  validate_package names/messages, package_tree visit order +
  node errors, confirm_install decision.
- [x] Tar unpack to filesystem (plugin_bundle_archive.rs):
  real ustar/GNU-longname/longlink/pax-path entry stream over
  injected gzip inflation; destination created before archive
  open; checked component path (escape/empty/windows-colon)
  before type dispatch; directory create uncharged; file size
  charged (checked_add, overflow = u64::MAX) before parent
  creation and write; mode+mtime applied; links and other
  types rejected with upstream wording; partial extraction
  left in place on failure; npm wrapper (fresh extracted dir,
  250 MiB, package/ requirement); pack guards/messages.
- [x] Bundle pipeline (remote_bundle.rs, plugin_cmd.rs order):
  download driver (final-URL scheme before status, host-only
  errors, 8 KiB error body with truncation/read-error suffixes,
  content-length precheck, chunk limit before extend, 100 MiB
  clamp), stage/install/checkout step tables (backup cleanup
  only on Applied(Some)), full resolve->validate->download->
  verify->blocking-install->telemetry order, join errors.

Reuse this pass: ococ lib/cli.ml, lib/json.ml, lib/blob_store.ml,
lib/fs_util.ml, lib/platform.ml, sqrequest/ and
lib/catalog_fetch.ml checked -- opencode/Bun shapes, no codex
installer/arg0/bundle order or wording, nothing carried verbatim
per lion criterion.  In-library reuse: Codex_arg0
decide/scrub/alias layout, Codex_cli_bundle_update installer
env/messages, Codex_cli_feedback_bundle bundle limits.
New-write share: 100% of the new module.

Remaining long tail: live bodies behind the effect records
(HTTP transport, child process/socket/daemon lifecycle, store
replace/cleanup, RSA verify, gzip DEFLATE codec from the
protocol track, blake3 package digest, bwrap sealing, helper
mains from sandbox/tools/appserver tracks) enter as classified
inputs for the integrator/owning tracks; tar header checksum
validation and sparse-file entries are reduced to the entry
stream the bundle unpacker can observe; Windows/macOS arms
transcribed, not executable on Linux x64; completion byte
identity vs the older oracle remains version-skew registered.
Nothing was run live (hard rule to 2026-12-24 07:36 CST).

## Round-9 live body wiring semantics (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
/tmp/occx-r9-cli occx/lib/cli, ok); selftest cases added but not
run (hard rule), no network, login/dialogue or oracle work.  New
module codex_cli_daemon_helper_bodies.ml (3,238 lines, wired into dune +
codex_cli_parse as Live_bodies), STUB markers still 0.  Drivers
run over injected effect records; owning-track primitives (HTTP,
RSA, DEFLATE, blake3 compression, sandbox policy, app-server
protocol) stay behind those records.

- [x] Installer/daemon lifecycle (app-server-daemon lib.rs /
  launch.rs / settings.rs / client.rs / thread_recovery.rs /
  diagnostics.rs / background_command.rs): platform+elevation
  gate table per entry point, pid-namespace selection
  (legacy vs dedicated), current_installation after lock,
  operation-lock open/poll/timeout (375s, 50ms) with wording,
  start arms (probe-ok unmanaged tolerated / backend-running
  waited / fresh prepare+settings+launch), restart order
  (unmanaged guard, updater stop, settings saved after drain),
  feature-override merge/alias filtering, stop (load_for_stop,
  recovery discard after), version without lock, bootstrap
  (settings saved first, stale manual socket removal, updater
  socket wait without connecting), remote-control set/ensure,
  ensure_managed_updater marker decision table, is_bootstrapped,
  wait_until_ready race + context construction, restart_decision,
  try_restart_if_running + pruning gate, settings
  defaults/validation-order/save-merge/telemetry tags, client
  probe/initialize/shutdown order and wording, diagnostics sink.
- [x] Pid backend bodies (backend/pid.rs, pid_start.rs,
  stderr_log.rs, managed_install.rs): record shape, state
  machine (missing/starting/running, empty-reservation probe
  with explicit unlock), reservation lock, is_starting_or_running
  stale refresh, stop_with_grace signal order (TERM/grace/KILL,
  group vs process, windows shutdown RPC/file, recycled-pid
  guard), process identity/zombie/legacy-start-time error, ps
  parsing, command args/env tables, detached launch step order
  (reserve, stderr log, managed-daemon probe vs legacy recovery
  clear, setsid/job-breakaway, spawn/record/publish failure
  cleanup per stage), stderr tail windows (64KiB diagnostic /
  4KiB display) and log worker bounds, package-root/managed-bin/
  stable-release decisions, version probe wording.
- [x] Helper mains dispatch (arg0 routing + each helper entry):
  8-row routing table (trigger, cfg, pre-runtime, exit
  contract), arg0-exec-helper missing/exec wording, apply_patch
  standalone exit 0/1/2 table, fs-helper serve loop (mount
  handshake, reusable rule, fd transfer before response, windows
  handle hold), MXC codes 1000001-1000005, windows wrapper,
  linux-sandbox panic + bwrap digest exit 8, shared sandbox
  launcher protocol v4 (ready frame, 16MiB cap, id validation,
  error-frame vs abort split), sandbox uninstall arm, app-server
  daemon subcommand dispatch incl. feature-override extraction
  errors and silent check-package-ownership exit.
- [x] Tar header checksum + sparse (plugin_bundle_archive over
  tar 0.4.45): unsigned/signed checksum validation with
  entries-vs-entry error contexts, magic classification,
  oldgnu 'S' sparse map + extended sparse block stream
  consumption, pax GNU.sparse 0.0/0.1/1.0 forms, segment
  validation, hole expansion; validated unpacker charges
  pax-sparse files at logical size, 'S' reaches unsupported
  GNUSparse after the path check.
- [x] Store replace/cleanup + verify/gzip/blake3/bwrap order
  (store.rs, remote_bundle.rs, plugin-archive-verification,
  managed_install.rs, bundled_bwrap.rs, release_pruning.rs):
  entry-state classification, staging-dir safety, detach/
  replace/restore/keep-backup driver, same-release fallback,
  cleanup only on Applied(Some), local fast path, old-version
  removal rule, copy skip-links; RSA verify order (metadata
  classification, algorithm-first detached validation, digest
  before key fetch, key-cache scope/single-flight/fetch bounds,
  purpose/algorithm/SPKI/verify_digest_sig, telemetry);
  gzip pack/unpack framing order, blake3 identity order,
  bwrap prepare/seal driver (lazy closure, 8MiB, rlimit
  authenticate-first, memfd seals, digest exit 8), release
  pruning guards and selection-history shape.

Reuse this pass: ococ lib/cli.ml, lib/platform.ml, lib/fs_util.ml
and sqrequest/ checked -- opencode/Bun shapes, no codex
daemon/helper/store wording, nothing carried verbatim per lion
criterion.  In-library reuse: Codex_cli_pipeline_drivers helper-role
resolution and tar path/size guards + unpack taxonomy,
Codex_arg0 marker spellings; protocol-track archive codec
cross-checked for tar checksum/sparse shapes (no code copied,
cli library stays dependency-free).  New-write share: 100%.

Remaining long tail: live bodies behind the effect records
(HTTP/socket/process transport, RSA primitive, DEFLATE codec,
blake3 compression, sandbox/appserver helper policy bodies,
windows job/ACL and macOS arms transcribed not executable on
Linux x64); tar crate pax-size/sparse corner behaviour beyond
the bundle-observable surface registered for post-hard-rule
byte verification.  Nothing was run live (hard rule to
2026-12-24 07:36 CST).

## Round-10 live body primitives (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 occx/lib/cli, ok;
build dir outside the repo after /tmp filled); selftest
known-answer cases added but not run (hard rule), no network,
login/dialogue or oracle work.  New module
codex_cli_codec_hash_primitives.ml (3,163 lines, wired into dune +
codex_cli_parse as Live_primitives), STUB markers still 0.  The
round-9 registered long tail -- the bodies behind the effect
records -- is now implemented in-partition where it can live
without a cross-track dune dependency:

- [x] Hash/checksum primitives: SHA-256 incremental
  (aws-lc-rs digest(&SHA256) call site), CRC-32, Adler-32,
  hex/base64 (STANDARD engine, padding required).
- [x] DEFLATE codec (flate2 GzDecoder/GzEncoder, zip deflated):
  full inflate (stored/fixed/dynamic Huffman, code-length
  repeats, 32 KiB window, overlapping copies, over-subscribed /
  incomplete code rejection, output cap), deflate compression
  (LZ77 hash chains, fixed-Huffman emission, stored fallback
  when it would grow), gzip framing (multi-member decode,
  FEXTRA/FNAME/FCOMMENT/FHCRC, CRC+ISIZE trailer verification,
  flate2 default header), zlib framing (header check, Adler-32).
- [x] BLAKE3 (blake3 crate, managed_install/prepare_install):
  compression function (7 rounds, message permutation), chunk
  state, parent-node tree with cv-stack merging, incremental
  Hasher, hash/hex/from_hex, XOF, keyed mode, derive-key mode.
- [x] RSA primitive (aws-lc-rs RSA_PKCS1_2048_8192_SHA256
  ParsedPublicKey + verify_digest_sig): SPKI DER parse
  (rsaEncryption OID, NULL-or-absent parameters, BIT STRING,
  RSAPublicKey SEQUENCE, minimal INTEGERs), modulus 2048..8192
  bits, odd exponent >= 3 and below modulus, base-2^30 limb
  bignum modexp, PKCS#1 v1.5 EMSA full-block comparison with
  the SHA-256 DigestInfo prefix, archive composition preserving
  round-9 order (digest mismatch before key parse; SPKI failure
  is InvalidPublicKey; verify failure is SignatureMismatch).
- [x] HTTP/socket/process transport: TCP + Unix-socket connect
  with timeout (non-blocking connect + SO_ERROR), DNS with
  literal-IP fast path, HTTP/1.1 request serialisation (Host
  first, caller header order, content-length/accept-encoding/
  connection defaults), response parsing (1xx skip, chunked
  with extensions/trailers, content-length, close-delimited,
  HEAD/204/304 no-body, gzip/deflate content-encoding via the
  local codec, body caps), redirect policy (10 max, 301/302
  POST->GET, 303, 307/308 preserve, sensitive-header stripping
  cross-host, relative Location resolution), https classified
  as provider-track TLS (never downgraded), u32-LE length-
  prefixed framing with caps, bidirectional fd relay, child
  process spawn (piped stdin/stdout/stderr, capture caps with
  drain-and-discard, timeout SIGTERM/grace/SIGKILL, 128+signal
  exit classification).
- [x] Sandbox/appserver helper policy bodies: macOS seatbelt
  SBPL generation (base/network/TLS-trust rules, read/write
  roots with excluded subpaths, root-unlink denial, full-read /
  full-write rules, extra unix sockets, -D path parameters so
  paths never interpolate into policy text, fixed
  /usr/bin/sandbox-exec argv, denial log predicate + message
  parse); Windows job-object limit flags +
  JOBOBJECT_EXTENDED_LIMIT_INFORMATION encoding
  (KILL_ON_JOB_CLOSE default, breakaway, active-process/memory
  limits) and ACL semantics (deny-before-allow insertion,
  already-present no-op, inherit-only skipping, deny defeats
  grant, delete-child write bypass, SDDL rendering, deny-read
  filesystem-root refusal wording); filesystem-helper /
  app-server helper policy decisions (lexical normalisation,
  root containment per access, symlink-escape denial, method
  allowlist with -32601 shape).  Windows/macOS arms transcribed,
  not executable on Linux x64, matching upstream cfg.
- [x] Tar pax-size/sparse corners (tar 0.4.45): numeric fields
  (octal + base-256, negative base-256 rejected), pax record
  stream validation (self-covering length, '=' and newline
  required), size resolution precedence (pax size overrides
  header for stored length, unparseable is an error; sparse
  logical length realsize > real_size > GNU.sparse.size > pax
  size > header; global pax inherited, local overrides
  key-by-key; GNU.sparse.name wins for sparse path), 0.0
  offset/numbytes pairing, segment validation (order/overlap/
  past-end/stored-exceedance, 1.0 map subtracted from payload),
  hole expansion charging logical size, 512-block padded
  advance.

Reuse this pass: ococ lib/platform.ml (Process spawn shape),
lib/http_server.ml, sqrequest/ (Bun-shaped gateway + TLS),
lib/blob_store.ml and lib/cli.ml checked -- opencode/Bun shapes,
no codex/crate semantics, nothing carried verbatim per lion
criterion; generic techniques (hash-chain LZ77, canonical
Huffman, limb bignum) reimplemented.  New-write share: 100%.

Remaining long tail: TLS termination itself (provider track /
sqrequest shape; https is classified, not downgraded), dynamic-
Huffman deflate *encoding* choice (decoder is complete; encoder
emits fixed-Huffman/stored, a valid-stream difference only),
sandbox policy bodies that execute inside the helpers on their
own platforms (seatbelt/Windows arms transcribed, not executable
on Linux x64; bwrap/seccomp execution is the sandbox track),
app-server protocol execution behind the helper method gate.
Nothing was run live (hard rule to 2026-12-24 07:36 CST).

## Round-11 long-tail clearance (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2, separate build dir
under ~/workspace because /tmp was full and the repo build dir
was locked by a sibling track;
occx/lib/cli/codex_cli_parse.cma + codex_cli_selftest.exe, ok);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle differential work.  New module
codex_cli_tls_deflate_sandbox.ml (2,233 lines, wired into dune +
codex_cli_parse as Longtail, plus Dispatch alias), STUB markers
still 0.  This clears the five round-10 registered items on the
cli side:

- [x] TLS termination classification (http-client client_tls /
  custom_ca / client_builder / tls_backend_fallback,
  utils/rustls-provider): provider install semantics (aws-lc-rs
  once, host-installed preserved, ECDSA P-521 assert + panic
  wording), CA env precedence (CODEX_CA_CERTIFICATE >
  SSL_CERT_FILE, empty = unset, SSL_CERT_DIR in has_custom_trust,
  hint wording), explicit root replaces env roots, PEM material
  classification/validation (cert/key counts, missing-private-key,
  identity requires https+rustls, Debug presence-only), backend
  decision per platform/kind (native default, explicit rustls,
  macOS platform verifier no-fallback, Windows proxy custom vs
  default, websocket rustls config), ALPN/SNI/hostname/min-TLS1.2
  plan, native->rustls fallback classifier (connect + non-timeout
  + recognised protocol-version markers per OS, certificate/
  hostname marker veto anywhere in the chain), destination-route
  key (https only, lowercased host, default port, route in key)
  + 16-entry cache with eviction/route-client drop, alert table
  + failure classification.  Record layer stays provider-track;
  https is never downgraded.
- [x] Dynamic-Huffman deflate encoding choice (flate2
  default/fast, zip deflated): length-limited Huffman lengths
  (zlib gen_bitlen overflow redistribution, 15/7-bit limits,
  single-symbol 1-bit), token frequencies, HLIT/HDIST trimming,
  length-sequence RLE (16/17/18), HCLEN trimming in
  code_length_order, dynamic block emission, exact bit costs
  (stored/fixed/dynamic) and smallest-cost choice with tie
  rules, level mapping (none/fast/default/best), 256 KiB block
  splitting, gzip/zlib framing over the choosing encoder
  (XFL/FLEVEL per level).  Reuses round-10 LZ77 + bit writer.
- [x] Sandbox helper inner policy bodies (sandboxing
  linux_policy / seatbelt / bwrap / windows): Linux binding
  (binds-tmpdir ceiling read/deny, legacy-Landlock arming,
  TMPDIR freeze vs command cwd canonical+identity, home-relative
  TMPDIR and deny-glob resolution + error wording, implicit
  tmpdir root explicit-grant filter, for_policy ceiling filter,
  root-grant literal-"/" encoding + :root read re-add, legacy
  equivalence Unsupported wording), effective-access evaluation
  (most-specific entry, deny-glob basename, :root least
  specific), bwrap argv (unshare user/net/pid/ipc/uts,
  ro-bind/bind, proc/dev/tmpfs, seccomp fd, clearenv/setenv,
  chdir), seatbelt request evaluation over the round-10 policy
  shape (excluded subpaths, root-unlink denial, terminal/helper
  profiles, unix sockets), Windows token+DACL evaluation and
  job spawn limit.  Windows/macOS arms transcribed, not
  executable on Linux x64.
- [x] App-server protocol execution after the method gate
  (app-server message_processor / connection_rpc_gate /
  error_code / turn_admission): error-code table + draining
  serverShuttingDown payload + overloaded -32001, initialize
  once/activation/originator, not-initialized and experimental
  gates, admission classes (runtime admit-only vs turn
  admit+recheck method tables), processor routing by method
  family, serialization scopes (global/shared-read/thread/
  thread-path keys, thread-or-path fallback), rpc-gate
  close/drain/auth-loss semantics, dispatch driver with step
  trace (track, admit, pre-queue mcp/search resolution,
  enqueue/spawn, gate drop, recheck, handler, send-error),
  peer response/error routing.  Handler bodies stay appserver
  track behind callbacks.
- [x] bin/main root wiring, cli-side dispatch plan (cli/src/
  main.rs main + dispatch_cli): ordered root steps (build-info,
  resume-token strip, remote-control env, arg0, sandbox-launcher
  check with arity error wording, parse, guards, config,
  execute, await-TUI, exit), per-subcommand plan table
  (executor family, config load, remote/strict rejection, TUI
  deferral) over the round-3 subcommand inventory, parse-outcome
  short-circuits (help/version 0, clap 2), gap table vs current
  occx/bin/main.ml wiring (completion/app-server/exec/exec-resume
  wired, rest vertical-slice exit 1) and a callback root driver.
  bin/main itself untouched by this track.

Reuse this pass: ococ sqrequest/ TLS shape, lib/cli.ml,
lib/platform.ml, lib/http_server.ml checked -- Bun/opencode
semantics, no codex backend/sandbox/app-server wording, nothing
carried verbatim per lion criterion.  In-library reuse:
Codex_cli_codec_hash_primitives (LZ77, bit writer, canonical codes,
crc/adler, seatbelt shape, DACL, URL parse, lexical paths),
Codex_cli_dispatch (subcommand inventory/names).  New-write
share: 100% of the new module.

Remaining long tail: TLS record layer + certificate chain
verification itself (provider track / sqrequest shape; this
module owns backend/root/fallback classification only), miniz
match-search byte identity (encoder choice is exact-cost, not
byte-identical to flate2), sandbox helper process execution on
macOS/Windows and bwrap/seccomp execution (sandbox track),
app-server handler bodies (appserver track), bin/main actual
rewiring to root_plan (integrator; plan + driver are cli-side).
Nothing was run live (hard rule to 2026-12-24 07:36 CST).

## Round-12 root interpreter / precomputed / miniz / TLS corners (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r12 occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache
because /tmp was full); selftest cases added but not run (hard
rule), no network, login/dialogue or oracle work.  New module
codex_cli_root_interpreter.ml (2,116 lines, wired into dune +
codex_cli_parse as Round12), STUB markers still 0.  bin/main
untouched.

- [x] bin/main root wiring execution semantics (cli/src/main.rs
  main + dispatch_cli): root plan compiled to an instruction
  program -- pre-dispatch guard order verbatim (cloud surface,
  worktree, server-validation XOR override-usage, expand-flags,
  daemon exe retain, session remote conflict, agents inherit,
  root strict, profile-v2), per-arm step tables for all 29
  subcommands + interactive (reject/inherit/prepend order,
  loader choice, exec arm Error:{:?}+exit-1 peculiarity,
  tcp-tunnel token-file branch, completion no-config), and an
  interpreter over integrator effects with exact short-circuit,
  anyhow/silent/exec exit shapes, deferred-TUI await only after
  dispatch completes, fuel bound.  Current bin/main wiring
  modelled read-only (sandbox arg0, parse, 4 wired paths,
  vertical-slice exit 1) with a mechanical gap report.
- [x] Live interpreter body: rpc program interpreter
  (initialize/experimental gates, admit + recheck sampled
  separately, serialization scope, gate drop, handler, error
  send), TLS fallback program interpreter (cache-requires
  rustls, native attempt, classify, remember, single rustls
  retry, never plaintext), DEFLATE token program interpreter
  with window validation + per-token trace.
- [x] Precomputed comparison: golden records with separate
  stdout/stderr/exit/trace channels, first-divergence offset +
  context, CONTRACT three-way diff classification
  (version-skew known / rendering / wording, plus exit/trace),
  precomputed root-plan table for all 30 rows and TLS backend
  matrix verified against computed values, root gap report.
- [x] Crate goldens, miniz match search (flate2 1.1.8
  rust_backend = miniz_oxide 0.8.9): level parameter table
  (probes 0,1,6,32,16,32,128,256,512,768,1500; greedy +
  static-forced at level <= 3), hash-chain search with probe
  budget, quick reject, nearer-distance tie keep, lazy
  deferral on strictly longer next match, insert-inside-match,
  token execution validation, hand-derived token goldens with
  first-divergence comparison, encoder over miniz tokens
  (stored / forced-static / exact-cost choice) + gzip framing.
- [x] TLS classification precision corners (client_tls /
  custom_ca / client_builder / tls_backend_fallback /
  rustls-provider): non-UTF8 env (selection collapses to unset,
  has_custom_trust var_os presence for SSL_CERT_FILE/DIR),
  untrimmed paths, env bundle ADDs to native roots + forces
  rustls (correcting round-11 replace wording; explicit root
  disables built-in roots and skips env bundle), identity
  forces rustls + https_only, macOS verifier ALPN/no-fallback/
  CA precedence, http2-prior-knowledge rustls, legacy
  custom-CA fallback program, PEM trusted-label normalisation
  (substring anywhere), CRL ignore/malformed-abort, section
  order, first-DER trimming verbatim, CA error wording +
  io-kind mapping, 1-based registration index, windows proxy
  material order (roots before provider ensure, last key,
  empty explicit store), fallback chain precision (top-level
  message never scanned, per-entry veto-before-recognised,
  later veto kills, ASCII lowercase, Schannel io-downcast),
  destination key corners (explicit 443 = implicit, trailing
  dot distinct, host absent), cache precision (arbitrary
  eviction set, remember-existing early return without client
  insert, first-client-wins, route-client drop rule), provider
  install precision (host-preserved skips P-521 assert).

Reuse this pass: ococ lib/cli.ml, lib/platform.ml,
lib/http_server.ml and sqrequest/ checked -- opencode/Bun
semantics, no codex root/TLS/miniz wording, nothing carried
verbatim per lion criterion.  In-library reuse:
Codex_cli_tls_deflate_sandbox (root plan, TLS classification, deflate
choice/emission), Codex_cli_codec_hash_primitives (LZ tokens, bit
writer, crc/adler), Codex_cli_dispatch (subcommand inventory).
New-write share: 100% of the new module.

Remaining long tail: bin/main actual rewiring to the root
interpreter (integrator; program + interpreter + gap model are
cli-side), handler/effect bodies behind the interpreter
callbacks (owning tracks), miniz byte identity (block flushing
+ Huffman construction still exact-cost choice; tokenisation
goldens are hand-derived, not crate-captured), TLS record
layer + chain verification (provider track), Windows/macOS
arms transcribed not executable on Linux x64.  Nothing was run
live (hard rule to 2026-12-24 07:36 CST).

## Round-13 executable root / live backend / miniz flushing (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r13/build occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle work.  New module
codex_cli_executable_backend.ml (2,556 lines, wired into dune +
codex_cli_parse as Round13), STUB markers still 0.  bin/main
untouched; bin_main_replacement is the exact one-expression
wiring for the integrator.

- [x] bin/main root wiring as executable semantics (cli/src/
  main.rs main + dispatch_cli): concrete run_main driver --
  build-info init, resume-token capture + scrub keys,
  take_remote_control_disabled_env (exact "1", unconditional
  removal, CODEX_INTERNAL_APP_SERVER_REMOTE_CONTROL_DISABLED),
  arg0 helper dispatch via Codex_arg0.run_dispatch,
  sandbox-launcher linux/macos arity gate, clap parse with
  help/version stdout exit 0 and error stderr exit 2, guard
  sequence over parsed matches (cloud, worktree,
  server-validation XOR override-usage, expand-flags, session
  remote conflict, root strict, profile-v2), completion arm
  executed cli-side, other arms through the root_effects record
  with classified not-wired defaults naming the owning track,
  deferred-TUI await only after dispatch, anyhow Error:{:?}
  exit-1 shape, arm wiring table vs the round-12 bin/main model.
- [x] Helper mains executable semantics: arg0-exec-helper plan
  + real Unix.execv with missing-command/exec-failure wording,
  apply_patch standalone 0/1/2 exit table, fs-helper step order
  (handshake, fd transfer before response, windows handle hold,
  reuse-or-exit), MXC codes 1000001-1000005, linux-sandbox panic
  + bwrap digest exit 8, shared launcher protocol v4 ready
  frame + 16MiB cap + id/error-frame classification.
- [x] Daemon entry semantics (app-server arm + daemon match):
  entry gate order (startup flags, strict/remote rejection,
  startup-config early return, server validation last),
  RemoteControlStartupMode table, transport choice +
  managed-daemon stderr-log maintain, feature-override
  extraction (BTreeMap order, imagegenext alias skip, table
  toggle field, silent skip, exact start/restart wording),
  daemon command driver (bootstrap/lifecycle/remote-control
  JSON print, update-from-cli telemetry "this_cli" before
  propagate + print-on-Some, silent check-package-ownership,
  public update/pid-loop factory build + "public_stable").
- [x] Remote-control entry semantics (remote_control_cmd.rs
  run/daemon_eligible/run_foreground): --no-daemon+subcommand
  bail, bare foreground-vs-daemon decision (json/no-daemon/
  eligibility), windows detached-restricted and backend-absent
  foreground fallback, enable-on-socket 10s/50ms budget,
  start/stop/pair progress+output order, daemon_eligible order
  (overrides/workload-identity/CODEX_EXEC_SERVER_URL, windows
  elevation, config-build failure = ineligible, DaemonAutoStart
  + WSL drvfs), progress suppression in JSON + flush context
  wording, foreground socket paths (codex-rc-*/rc.sock,
  windows rc-<pid>.sock), foreground wait/abort state machine
  (1s abort timeout, exit-before-ready error).
- [x] Live execution backend: TLS record layer (framing, 2^14 /
  2^14+2048 caps, legacy-version and unknown-type fatal alert
  classification, plaintext fragmentation, alert table +
  close_notify), handshake framing + record-spanning
  reassembler, ClientHello construction (SNI/ALPN/
  supported_versions/groups/signature_algorithms/key_share/
  psk modes, rustls extension order), ServerHello parse
  (HelloRetryRequest magic, suite, version/key-share/ALPN),
  Certificate message parse, X.509 DER parse (issuer/subject/CN,
  UTCTime/GeneralizedTime normalisation, SAN dNSName,
  basicConstraints CA/path-len, SPKI, signature), chain
  verification (validity, SAN hostname with single-label
  wildcard, CA + path-len, anchor matching, RSA PKCS#1 v1.5
  SHA-256 link verify over the round-10 primitive, other
  schemes classified, alert mapping), HMAC/HKDF +
  HKDF-Expand-Label, derive-secret, transcript hash +
  message_hash, early/handshake/master secret schedule,
  Finished verify_data, constant-time compare.
- [x] Crate goldens, miniz flushing/Huffman (miniz_oxide
  0.8.9): code-buffer flush thresholds + flush-kind table
  (sync empty stored tail 00 00 FF FF, full-flush dictionary
  reset, partial/finish), minimum-redundancy package-merge
  code lengths (15/7-bit caps, single-symbol 1-bit), dynamic
  header over miniz lengths, block choice (static forced
  level <= 3, dynamic strictly-smaller estimate, stored on
  expansion), flushed whole-stream encoder + streaming
  feed/flush state machine, hand-derived byte goldens
  (deflate empty/stored, gzip empty, zlib empty, CRC-32,
  Adler-32, SHA-256, BLAKE3, sync-flush tail) checked through
  the round-12 golden comparator.
- [x] Precision corners: anyhow Debug chain rendering (single
  indented cause, numbered multi-cause), clap error.exit
  stream/exit assignment, Rust println broken-pipe panic shape
  + exit 101 vs writeln! propagation, forced app-server
  process::exit(0) flush/destructor semantics, ssh_stdout
  redirect plan (/dev/null vs NUL), non-UTF8 argv
  classification (OsStr marker match vs clap invalid-utf8).

Reuse this pass: ococ lib/cli.ml, lib/platform.ml,
lib/http_server.ml and sqrequest/ checked -- opencode/Bun
semantics, no codex root/daemon/remote-control/TLS-record/miniz
wording, nothing carried verbatim per lion criterion.
In-library reuse: Codex_arg0 (decide/run_dispatch/scrub),
Codex_clap + Codex_cli_spec (parse), Codex_completion
(generate), Codex_cli_dispatch (guards/inventory),
Codex_cli_daemon_helper_bodies (daemon JSON), Codex_cli_codec_hash_primitives
(SHA-256, RSA verify, bit writer, canonical codes, CRC/Adler,
BLAKE3), Codex_cli_tls_deflate_sandbox (deflate emission/RLE),
Codex_cli_root_interpreter (miniz tokenisation, golden compare).
New-write share: 100% of the new module.

Remaining long tail: bin/main actual rewiring to
bin_main_replacement + integrator effect bodies for
tui/provider/tools/sandbox/appserver/protocol arms (cli-side
driver, defaults and gap table are in place), TLS cipher record
protection + ECDSA/Ed25519 chain signatures (provider track /
sqrequest shape; framing, X.509 and RSA links are cli-side),
miniz byte identity at the crate's exact code-buffer schedule
(flushing/construction semantics pinned, goldens hand-derived
not crate-captured), Windows/macOS arms transcribed not
executable on Linux x64.  Nothing was run live (hard rule to
2026-12-24 07:36 CST).

## Round-14 record protection / ECC links / cli-owned arms (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r14/build occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle work.  New modules
codex_cli_cipher_hash_primitives.ml (787 lines),
codex_cli_ecc_key_exchange.ml (506), codex_cli_tls_record_protection.ml (790),
codex_cli_dispatch_arms.ml (456) + facade codex_cli_crypto_dispatch.ml
(30), wired into dune + codex_cli_parse as Round14; every new
file <= 2000 lines, STUB markers still 0.  bin/main untouched.

- [x] bin/main root wiring semantics (cli driver/plan):
  cli-owned dispatch_cli arms executed over effect records --
  features list (remote gate, --search web_search="live"
  override append before load, audience filter, sorted padded
  rows), features enable/disable (validate, policy gate on
  enable only, find-home, edit, print, under-development
  warning asymmetry), update/doctor/execpolicy/debug/sandbox
  sequencing with exact reject-remote display names, sandbox
  unknown-OS bail; FeatureToggles::to_overrides validation
  order, stage_str, exec-server strict-config OR,
  prepend_config_flags order, loader_overrides_for_profile
  shape; integrator wiring manifest for all 29 arms (owner,
  entry, required effects, gap vs round-12 bin/main model:
  7 cli-owned, 2 wired-in-model, 20 integrator-effect) +
  bin_main_plan one-expression wiring as data.
- [x] Live body: SHA-512/384 (constants derived by integer
  roots of primes, no transcribed table), generic HMAC/HKDF
  over SHA-256/384/512, AES-128/192/256 block (generated
  S-box) + AES-GCM AEAD, ChaCha20 + Poly1305 +
  ChaCha20-Poly1305 AEAD, X25519 ladder with small-order
  rejection, ECDSA P-256/P-384 verify (Jacobian, DER sig
  parse, hash truncation), Ed25519 verify (extended
  coordinates, canonical-y and S<L checks); TLS 1.3 record
  protection/unprotection for all three rustls suites
  (traffic key/iv derivation, seq nonce, inner type +
  padding strip, alert mapping), stateful record layer with
  key update, SPKI parse for EC/Ed25519/RSA, chain links v2
  (ECDSA-SHA256/384/512, Ed25519, RSA-PSS, RSA PKCS#1
  SHA-384/512) + verify_chain2, CertificateVerify checking
  for ecdsa/ed25519/rsa-pss/pkcs1 schemes (P-521 classified).
- [x] Crate goldens: published vectors as hand-derived
  goldens -- FIPS 180-4 SHA-384/512 "abc", FIPS 197 AES
  zero blocks, SP 800-38D AES-128-GCM empty tag, RFC 8439
  ChaCha20-Poly1305 ciphertext/tag, RFC 7748 X25519 shared
  secret, RFC 8032 Ed25519 TEST 1, HKDF agreement with
  round-13 expand-label; checked via crypto_goldens_check
  in selftest (not run this round, hard rule).
- [x] Precision corners: reject-remote wording + per-arm
  display names (nested debug/features forms), completion
  stdout shape, handle_app_exit step order (fatal ERROR,
  warnings vs exit messages, flush+exit(1) before update),
  daemon-update missing-exe/start/done wording + handoff
  env name, GCM/ChaCha tag failure = bad_record_mac (20),
  inner-type/padding decode errors, PSS top-bits/PS/salt
  checks, ECDSA non-minimal DER integer rejection.

Reuse this pass: ococ lib/cli.ml, lib/platform.ml,
lib/http_server.ml and sqrequest/ checked -- opencode/Bun
semantics, no codex TLS/AEAD/ECC/dispatch wording, nothing
carried verbatim per lion criterion.  In-library reuse:
Codex_cli_codec_hash_primitives (Bignum core, Sha256, RSA SPKI,
DER), Codex_cli_executable_backend (record framing, X.509 parse, chain
rules, run_main/root_effects), Codex_cli_dispatch
(inventory), Codex_cli_subcommand_logic (features wording/rows).
New-write share: 100% of the new modules.

Remaining long tail: bin/main actual rewiring to
bin_main_plan + integrator effect bodies for
tui/provider/tools/sandbox/appserver/protocol arms (cli-side
driver, cli-owned arms, manifest and gap table are in
place), ECDSA P-521 chain/CertificateVerify signatures
(provider track; scheme classified), miniz byte identity at
the crate's exact code-buffer schedule (goldens
hand-derived not crate-captured), Windows/macOS arms
transcribed not executable on Linux x64.  Nothing was run
live (hard rule to 2026-12-24 07:36 CST).

## Round-15 P-521 links / miniz goldens v2 / platform arms / root body plan (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r15/build occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache,
/tmp full); selftest cases added but not run (hard rule), no
network, login/dialogue or oracle work.  New modules
codex_cli_ecdsa_p521.ml (417 lines),
codex_cli_miniz_schedule_goldens.ml (434), codex_cli_platform_arms.ml
(525), codex_cli_root_body_plan.ml (448) + facade
codex_cli_p521_miniz_platform.ml (33), wired into dune + codex_cli_parse as
Round15; every new file <= 2000 lines, STUB markers still 0.
bin/main untouched.

- [x] ECDSA P-521 chain semantics: secp521r1 domain parameters
  (p = 2^521-1, a = p-3, 66-byte field elements, 133-byte
  uncompressed points) over the round-14 Jacobian machinery,
  SPKI v3 (curve OID 1.3.132.0.35; compressed/explicit-param/
  unknown-curve keys rejected), chain links v3
  (ecdsa-with-SHA512 over P-521 issuer, strict superset of
  verify_link2, cross-hash P-521 unsupported as in webpki),
  verify_chain3, CertificateVerify v2 (scheme 0x0603 flips
  verifiable; curve/scheme mismatch fails, never downgrades),
  verify-only asymmetry pinned (P-521 signature scheme offered,
  secp521r1 key_share group 0x0019 not in default
  supported_groups), high-s accepted, hand-derived algebraic
  goldens (generator on-curve, d=1/k=1 verify, tampered-s
  reject).
- [x] Crate goldens, miniz semantics v2: flate2->miniz flush/
  status/level constant tables (MZ_PARTIAL_FLUSH/MZ_BLOCK and
  level 10 uber unspellable via flate2), zlib header derivation
  (FLEVEL table 7801/785e/789c/78da, FCHECK mod-31, FDICT ->
  MZ_NEED_DICT), gzip header derivation (MTIME 0, XFL by
  level, OS 255, CRC/ISIZE trailer), stored-block 65535
  chunking, 32K dictionary/match bounds, token-granularity
  code-buffer schedule model over round-13 thresholds with
  BFINAL discipline, format-determined byte goldens (stored
  empty/abc, zlib/gzip headers, zlib-stored-abc, gzip-stored-abc,
  CRC/Adler of "abc") through the round-12 comparator.
- [x] Windows/macOS arms semantics: cfg predicate evaluator +
  arm inventory with absent-behaviour per target_os (App
  subcommand absent from clap tree on Linux), app entry
  canonicalize-fallback, macOS desktop plan (search order
  ChatGPT.app before Codex.app, signature verify step named
  without transcribing the team identifier, DMG arch choice
  incl. Rosetta sysctl probes, stderr-only progress), Windows
  desktop plan (Get-StartApps check, installer fallback to
  Store URL only for default URL failure, never waits),
  executable pure semantics (win_path_to_wsl, normalize_for_wsl,
  display_workspace_path extended/UNC prefixes,
  codex_new_thread_url form encoding), doctor desktop
  discovery/running plans per OS, sandbox setup/uninstall
  gates with exact bail wording, debug-sandbox backend
  dispatch; hand-derived platform goldens from upstream test
  shapes.
- [x] bin/main root wiring semantics (driver/effect bodies
  plan deepened, bin/main untouched): 11-step driver sequence
  checklist, exit/error mapping table (help 0, clap 2, anyhow
  1, process::exit arm-chosen, panic 101, not-wired 1),
  per-arm effect-body specifications for all 22 integrator
  arms (owner, async shape, stdout ownership, ordered steps,
  error notes; spec coverage over the round-14 manifest
  checked in goldens), effect-router plan, body ordering
  constraints, gap-closure checklist keyed to the manifest,
  bin_main_plan_body_specs.

Reuse this pass: ococ lib/cli.ml, lib/platform.ml,
lib/http_server.ml and sqrequest/ checked -- opencode/Bun
semantics, no codex P-521/miniz/desktop-app/dispatch wording,
nothing carried verbatim per lion criterion.  In-library
reuse: Codex_cli_ecc_key_exchange (Jacobian, DER, ecdsa_verify),
Codex_cli_tls_record_protection (SPKI parts, verify_link2, CertVerify
context), Codex_cli_cipher_hash_primitives (SHA-512, bignum helpers),
Codex_cli_dispatch_arms (manifest), Codex_cli_executable_backend (X.509,
chain taxonomy, run_main/root_effects), Codex_cli_miniz_flush_huffman
(flush kinds/thresholds/golden verdict), Codex_cli_root_interpreter
(golden comparator), Codex_cli_codec_hash_primitives (stored
deflate, CRC/Adler), Codex_cli_dispatch (inventory).
New-write share: 100% of the new modules.

Remaining long tail: bin/main actual rewiring to
bin_main_plan_body_specs + integrator effect bodies themselves (cli-side
driver, cli-owned arms, manifest, body specifications and gap
checklist are in place), miniz compressed-block byte identity
at the crate's exact code-buffer schedule (schedule model +
format-determined goldens pinned; crate-captured vectors still
needed), Windows/macOS OS-bound effects (codesign/hdiutil/
powershell/Appx/seatbelt/session spawn named as plan steps,
not executable on Linux x64).  Nothing was run live (hard rule
to 2026-12-24 07:36 CST).

## Round-16 executable root / live bodies / deflate optimal parse / TLS precision (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r16/build occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle work.  New modules
codex_cli_process_terminal_bodies.ml (657 lines),
codex_cli_root_exit_router.ml (554),
codex_cli_deflate_optimal_parse.ml (458),
codex_cli_tls_post_handshake.ml (594) + facade
codex_cli_executable_bodies_tls.ml (35), wired into dune + codex_cli_parse as
Round16; every new file <= 2000 lines, STUB markers still 0.
bin/main untouched.

- [x] bin/main root wiring semantics (executable driver layer,
  bin/main untouched): handle_app_exit body (fatal stderr line,
  archive-warnings vs exit-messages branch on daemon update,
  stdout flush + exit 1 on fatal with update never running),
  run_update_action body (daemon variant with
  CODEX_DAEMON_TELEMETRY_HANDOFF=1 and exact lines,
  package-manager variant with blank line/banner/celebration,
  Windows powershell.exe forcing + absolute-PATH resolution +
  tempdir cwd, non-Windows WSL-normalised spawn in "/"),
  run_update_command decisions (debug-build refusal,
  undetectable-installation refusal), daemon-update skip
  reasons in upstream order (workload identity,
  CODEX_ACCESS_TOKEN, CODEX_EXEC_SERVER_URL) with exact stderr
  wording, daemon-update failure context line, finish_tui
  routing (state-db locked/diagnostic guidance to fatal,
  disconnect command amended with --remote-auth-token-env),
  driver-trace validation against the round-15 eleven-step
  sequence, spec-checked arm router (duplicate/async-shape
  mismatch are construction errors, unregistered arms keep the
  not-wired error), bin_main_plan_exit_router.
- [x] Live execution bodies (cli-owned, Linux-executable):
  ExitStatus rendering ("exit status: N" / "signal: N
  (SIGTERM)") and shell code 128+signal, spawn_status
  (inherit stdio), spawn_capture (stdin feeding, stdout/stderr
  caps with drain-past-cap, timeout SIGTERM-then-SIGKILL
  escalation, env scrub/add, cwd), atomic write with 0600 +
  fsync + rename, mkdir -p, tempdir 0700 + cleanup, try-lock
  via lockf (already-running as value), absolute-PATH-only
  command resolution with exact bail wording, current-exe
  fallback wording, confirm() (stderr prompt, y/yes
  case-insensitive), read_stdin_secret bodies for
  --with-api-key / --with-access-token (terminal refusal,
  reading notice, trim, empty refusal; exit 1 returned as a
  value), prompt CRLF/CR normalisation, agents-overview and
  interactive-terminal warning gates, remote-auth usage-error
  classification.  Bodies compile; none run live this round.
- [x] Crate goldens, deflate precision: exact bit-cost model
  (token/body/stored costs, block choice by cost with
  stored<static<dynamic tie-break), optimal-parse shortest-
  path tokeniser under fixed lengths plus one re-pricing pass
  under induced dynamic lengths (uber-level bound; lazy-vs-
  optimal gap measured in goldens), level strategy dispatch
  (0 stored, 1-3 greedy+forced static, 4-9 lazy+dynamic, 10
  uber optimal, uber unspellable via flate2), token-stream
  block splitting at the 256 KiB boundary, zlib/gzip framing
  by level over round-15 headers, format-determined byte
  goldens (stored/fixed empty, stored abc, zlib/gzip stored
  empty) and inflate roundtrips at every level.
- [x] Precision corners, TLS 1.3 post-handshake: extension
  registry (21 codepoints, directions, rustls offered-by-
  default set), GREASE values and unsolicited/duplicate
  extension illegal_parameter rule, HelloRetryRequest (cookie
  echo, selected group, one-retry limit, message_hash
  transcript rule), downgrade sentinels DOWNGRD\x01/\x00 with
  inappropriate_fallback (86), dummy ChangeCipherSpec record
  and payload check, legacy session-id echo rules,
  NewSessionTicket parse (lifetime/age_add/nonce/ticket/
  early-data max, 7-day usability cap), obfuscated ticket
  age, PSK binder (res/ext binder key, finished key, HMAC
  over truncated hello), KeyUpdate parse/ratchet with
  sequence reset, EncryptedExtensions and CertificateRequest
  parse, alert fatality precision (only close_notify and
  user_canceled may warn) and failure-to-alert mapping.

Reuse this pass: ococ lib/cli.ml, lib/platform.ml,
lib/http_server.ml and sqrequest/ checked -- opencode/Bun
semantics, no codex dispatch/update/login/deflate/TLS wording,
nothing carried verbatim per lion criterion.  In-library
reuse: Codex_cli_root_body_plan (driver sequence, arm specs,
plan v2), Codex_cli_miniz_schedule_goldens (zlib/gzip headers),
Codex_cli_platform_arms (WSL normalisation),
Codex_cli_executable_backend (run_main, anyhow, handshake/extension
parse, message_hash), Codex_cli_miniz_flush_huffman (package-merge
code lengths), Codex_cli_root_interpreter (miniz params/tokeniser/
encoder), Codex_cli_cipher_hash_primitives (HKDF/HMAC),
Codex_cli_tls_record_protection (cipher suites, traffic-secret
ratchet), Codex_cli_tls_deflate_sandbox (block emitters/choice),
Codex_cli_codec_hash_primitives (bit writer, stored/fixed deflate,
inflate, crc/adler, write_all), Codex_cli_dispatch
(inventory).  New-write share: 100% of the new modules.
照抄登记: upstream wording/constants copied 1:1 into code
(update/login/terminal lines, HANDOFF env name, TLS
sentinels/GREASE/extension codepoints); no credential values
involved this round.

Remaining long tail: bin/main actual rewiring to
bin_main_plan_exit_router + integrator (non-cli-owned) arm bodies
themselves (cli-side executable driver, router, live bodies
and gap checklist are in place), miniz compressed-block byte
identity at the crate's exact code-buffer schedule (cost
model + optimal bound + format-determined goldens pinned;
crate-captured vectors still needed), Windows/macOS OS-bound
effects (codesign/hdiutil/powershell/Appx/seatbelt/session
spawn named as plan steps, not executable on Linux x64).
Nothing was run live (hard rule to 2026-12-24 07:36 CST).

## Round-17 integrator handoff / goldens / precision / scan registry (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r17/build occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle differential work.  New modules
codex_cli_integrator_handoff.ml (365 lines),
codex_cli_capture_goldens.ml (257),
codex_cli_clap_surface_rules.ml (247),
codex_cli_scan_registry.ml (270) + facade
codex_cli_handoff_goldens_scan.ml (32), wired into dune + codex_cli_parse
as Round17; every new file <= 2000 lines, STUB markers still
0.  bin/main untouched.

- [x] bin/main root wiring semantics (integrator handoff
  layer, bin/main untouched): arm registry validation over
  all 29 dispatch subcommands (classify cli-owned /
  integrator-async / integrator-sync / deferred-TUI /
  process-exit from round-15 arm_body_specs; missing /
  duplicate / wrong-class / wrong-owner gap report in
  inventory order), root invocation classification
  (helper argv0/argv1, sandbox launcher, help/version
  short-circuit, interactive TUI, dispatch, clap error;
  stream + exit per arm, upstream order list), final exit
  mapping (success / clap 2 / help-version 0 / anyhow 1 /
  silent guard / doctor fail+warning / debug-sandbox child
  / handle_app_exit fatal / not-wired interim, with flush
  order), child-spawn env contract (scrub list from
  linux_startup_env + handoff markers, inject list),
  bin_main_plan_handoff.
- [x] Crate goldens semantics: capture-verdict classifier
  (exact / version-skew-only / stream-swap / exit-mismatch /
  byte-diff with first-diff offset) and version-skew masking
  rules as comparison-side data (oracle-only apply/cloud/
  stdio-to-uds, occx-only git-credential/migrate-nfs-db,
  version line; spec not rolled back, lion policy);
  format-determined byte goldens (zlib FCHECK header per
  level class, gzip XFL per level, sync-flush empty stored
  block marker, stored-block 65535 splitting, CRC-32 /
  Adler-32 catalogue check values, base64 RFC 4648
  vectors).  Compressed-block byte identity at the miniz
  crate schedule remains registered unclaimed pending
  crate-captured vectors.
- [x] Precision corners: clap colour decision (CLICOLOR_FORCE
  > NO_COLOR > CLICOLOR=0 > TERM=dumb > TTY; piped captures
  plain under Auto), help width resolution (explicit >
  COLUMNS > terminal, capped 100, degenerate fallback),
  suggestion rule restated (Jaro-Winkler > 0.7, confidence
  descending), error template table (8 clap error kinds,
  frame wording, stderr/exit 2/usage/try-help), token
  classification (-- terminator, --flag=value, short
  cluster, bare dash, negative number, positional).

Reuse this pass: ococ lib/cli.ml, lib/json.ml, sqrequest/
checked -- opencode/Bun semantics, no codex dispatch/clap/
crate wording, nothing carried verbatim per lion criterion.
In-library reuse: Codex_cli_dispatch (inventory),
Codex_cli_root_body_plan (arm_body_specs), Codex_cli_root_exit_router
(bin_main_plan_exit_router), Codex_cli_executable_backend (executor_owner),
Codex_cli_codec_hash_primitives (crc32/adler32/base64/hex),
Codex_clap (did_you_mean).  New-write share: 100% of the new
modules.
照抄登记: upstream wording/constants copied 1:1 into code
(clap error frames, env var names, subcommand inventory);
no credential values involved this round.

Remaining long tail: bin/main actual rewiring to
bin_main_plan_handoff + integrator (non-cli-owned) arm bodies
themselves (registry validation, router, live bodies and
gap checklist are in place), miniz compressed-block byte
identity at the crate's exact code-buffer schedule
(format-determined goldens + verdict/masking machinery
pinned; crate-captured vectors still needed), Windows/macOS
OS-bound effects (named as plan steps, not executable on
Linux x64).  Nothing was run live (hard rule to 2026-12-24
07:36 CST).

### Differential scan list (registered round-17, not executed)

55 surfaces in 7 categories (help-version 6, clap-error 9,
dispatch 8, subcommand-output 16, exit-streams 6,
crate-goldens 6, platform 4).  Registry in code:
Codex_cli_scan_registry.scan_entries (render_scan_table
reproduces this table); verdict classification and
version-skew masking in Codex_cli_capture_goldens.  Oracle:
codex-cli 0.164.0-alpha.9 captures; upstream source baseline
52baeae.  Registration only -- no comparison was run this
round (hard rule); the differential loop executes it after
2026-12-24 07:36 CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| root-help | cli/src/main.rs MultitoolCli | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older: apply/cloud/stdio-to-uds present, git-credential/migrate-nfs-db absent; -c/--enable/--disable wording differs |
| root-long-help | cli/src/main.rs MultitoolCli | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older: apply/cloud/stdio-to-uds present, git-credential/migrate-nfs-db absent; -c/--enable/--disable wording differs |
| subcommand-help-tree | cli/src/main.rs Subcommand | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older: apply/cloud/stdio-to-uds present, git-credential/migrate-nfs-db absent; -c/--enable/--disable wording differs |
| help-subcommand | clap synthetic help tree | codex_clap + codex_completion | oracle help bytes | 0, stdout | help-help text approximation registered round-7 |
| version | cli/src/main.rs version flag | codex_cli_spec | oracle version bytes | 0, stdout | version string differs by build; mask rule round-17 |
| completion-5-shells | cli/src/main.rs CompletionCommand | codex_completion | oracle stdout bytes | 0, stdout | oracle older: apply/cloud/stdio-to-uds present, git-credential/migrate-nfs-db absent; -c/--enable/--disable wording differs |
| unknown-subcommand | clap parser | codex_clap | oracle error bytes | 2, stderr | none known; transcription only |
| unknown-flag | clap parser | codex_clap | oracle error bytes | 2, stderr | unknown-long --foo=<v> arg rendering approximation round-7 |
| invalid-value | utils/cli + value_parser sites | codex_clap | oracle error bytes | 2, stderr | rama/url exotic-host wording approximation round-5 |
| missing-required | clap ArgGroup/required | codex_clap | oracle error bytes | 2, stderr | none known; transcription only |
| argument-conflict | tui/src/cli.rs SessionTuiCli prompt/last | codex_clap | oracle error bytes | 2, stderr | none known; transcription only |
| unexpected-value-help-version | clap parser | codex_clap | oracle error bytes | 2, stderr | none known; transcription only |
| did-you-mean-suggestion | clap suggestions::did_you_mean | codex_clap | oracle error bytes | 2, stderr | none known; transcription only |
| execpolicy-trailing-command | execpolicy/src/execpolicycheck.rs | codex_clap | oracle error bytes | 2, stderr | none known; transcription only |
| env-injection-error | exec-server env args | codex_clap | oracle error bytes | 2, stderr | global env args not re-read in subcommands, round-5 |
| remote-reject-names | cli/src/main.rs dispatch_cli | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| strict-config-reject | cli/src/main.rs reject_*_strict_config | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| worktree-reject-table | cli/src/main.rs reject_unsupported_worktree | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| profile-v2-guard | cli/src/main.rs profile_v2 | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| cloud-exec-guard | cli/src/main.rs dispatch_cli | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| agents-launch-guards | cli/src/main.rs agents arm | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| app-server-startup-guards | app-server startup args | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| sandbox-unsupported-os | cli/src/main.rs sandbox arm | codex_cli_dispatch | exit code + stdout/stderr separation | 1, stderr | windows/macos arms not on linux |
| features-list | cli/src/main.rs FeaturesCli | codex_cli_subcommand_logic | oracle stdout bytes | 0, stdout | none known; transcription only |
| mcp-list-and-add-validation | cli/src/mcp_cmd.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | 0/1, table stdout | none known; transcription only |
| login-status | cli/src/login.rs | codex_cli_subcommand_logic | oracle stdout bytes | 0, stdout | none known; transcription only |
| logout | cli/src/main.rs LogoutCommand | codex_cli_subcommand_logic | oracle stdout bytes | 0, stdout | none known; transcription only |
| doctor-human-report | cli/src/doctor.rs + doctor/output.rs | codex_doctor | oracle stdout bytes | 0 warning / 1 fail, stdout | nested ANSI composition approximation, precision pass |
| doctor-json-report | cli/src/doctor/output.rs | codex_doctor | oracle stdout bytes | 0 warning / 1 fail, stdout | none known; transcription only |
| debug-models-bundled | cli/src/main.rs run_debug_models_command | codex_cli_bundle_update | oracle stdout bytes | 0, stdout | none known; transcription only |
| debug-prompt-input | cli/src/main.rs run_debug_prompt_input_command | codex_cli_effect_decisions | oracle stdout bytes | 0, stdout | none known; transcription only |
| update-refusals | cli/src/main.rs run_update_command | codex_cli_root_exit_router | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| plugin-list-json | cli/src/plugin_cmd.rs | codex_cli_effect_decisions | oracle stdout bytes | 0, stdout | none known; transcription only |
| marketplace-list | cli/src/marketplace_cmd.rs | codex_cli_effect_decisions | oracle stdout bytes | 0, stdout | none known; transcription only |
| queue-validation | cli/src/queue_cmd.rs | codex_cli_subcommand_logic | oracle error bytes | 2, stderr | none known; transcription only |
| archive-delete-messages | tui/src/session_archive_commands.rs | codex_cli_dispatch | exit code + stdout/stderr separation | 0/1, stdout/stderr | none known; transcription only |
| git-credential-protocol | cli/src/git_credential.rs | codex_cli_subcommand_logic | oracle stdout bytes | 0, stdout protocol | oracle older: apply/cloud/stdio-to-uds present, git-credential/migrate-nfs-db absent; -c/--enable/--disable wording differs |
| exec-jsonl-events | exec/src/event_processor_with_jsonl_output.rs | codex_exec_run_logic + codex_exec_events | oracle stdout bytes | 0/1, stdout jsonl | none known; transcription only |
| exec-human-events | exec/src/event_processor_with_human_output.rs | codex_exec_run_logic | oracle stdout bytes | 0/1, stdout | none known; transcription only |
| anyhow-error-chain | cli/src/main.rs main | codex_cli_bundle_update | exit code + stdout/stderr separation | 1, stderr | none known; transcription only |
| doctor-fail-silent-exit | cli/src/doctor.rs | codex_doctor | exit code + stdout/stderr separation | 1 after report | none known; transcription only |
| debug-sandbox-child-status | cli/src/debug_sandbox.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | child code / 128+signal | none known; transcription only |
| broken-pipe-success | cli/src/plugin_cmd.rs | codex_cli_effect_decisions | exit code + stdout/stderr separation | 0 on EPIPE | none known; transcription only |
| handle-app-exit-fatal | cli/src/main.rs handle_app_exit | codex_cli_root_exit_router | exit code + stdout/stderr separation | 1, stderr, update skipped | none known; transcription only |
| arg0-helper-dispatch | arg0/src/lib.rs | codex_arg0 | exit code + stdout/stderr separation | helper code | none known; transcription only |
| miniz-levels | miniz_oxide via flate2 | codex_cli_deflate_optimal_parse | format-determined goldens | n/a | compressed-block crate schedule unclaimed, round-16/17 |
| gzip-zlib-framing | flate2 framing | codex_cli_capture_goldens | format-determined goldens | n/a | none known; transcription only |
| serde-json-pretty | serde_json | codex_exec_events json_value | format-determined goldens | n/a | ClientInfo grammar approximation round-5 |
| uuid-forms | uuid crate parse_str | codex_clap | format-determined goldens | n/a | none known; transcription only |
| base64-launcher | cli/src/shared_sandbox_launcher.rs | codex_cli_codec_hash_primitives | format-determined goldens | n/a | none known; transcription only |
| completion-arg-ordering | clap_complete 4 | codex_completion | format-determined goldens | n/a | oracle older: apply/cloud/stdio-to-uds present, git-credential/migrate-nfs-db absent; -c/--enable/--disable wording differs |
| app-absent-on-linux | cli/src/desktop_app/mod.rs cfg | codex_cli_spec | oracle error bytes | 2, stderr on linux | macos/windows only upstream |
| windows-update-path | cli/src/main.rs resolve_windows_update_command_from_path | codex_cli_root_exit_router | format-determined goldens | n/a | not executable on linux x64 |
| macos-desktop-plan | cli/src/desktop_app/mac.rs | codex_cli_subcommand_logic | format-determined goldens | n/a | not executable on linux x64 |
| wsl-path-normalisation | cli/src/wsl_paths.rs | codex_cli_platform_arms | format-determined goldens | n/a | none known; transcription only |

## Round-18 final handoff / integration tests / insta goldens / scan expansion (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r18/build occx/lib/cli/codex_cli_parse.cma +
codex_cli_selftest.exe, ok; TMPDIR redirected under ~/.cache);
selftest cases added but not run (hard rule), no network,
login/dialogue or oracle differential work.  New modules
codex_cli_bin_main_handoff.ml, codex_cli_integration_tests.ml,
codex_cli_insta_snapshots.ml, codex_cli_insta_assertions.ml,
codex_cli_scan_registry_help_snapshots.ml + facade codex_cli_snapshot_tests_handoff.ml, wired
into dune + codex_cli_parse as Round18; every new file
<= 2000 lines, STUB markers still 0.  bin/main untouched.

- [x] bin/main root wiring semantics (final handoff form,
  bin/main untouched): exact replacement source text
  (registry pre-validation + Round13.bin_main_replacement;
  integrator bodies replace default_effects field-by-field),
  per-arm effect signatures for all 29 arms (class/owner from
  the round-17 registry + carrying effect field), canonical
  root argv smoke set (10 shapes: help/version/help-subcommand/
  interactive/dispatch-help/clap-error/helper argv1
  --codex-run-as-apply-patch/helper argv0
  codex-linux-sandbox/completion/app-absent-on-linux) with
  stream/exit, ordered integrator verification checklist
  (10 steps, registered not run), bin_main_plan_bin_main_source.
- [x] Live execution bodies (cli/tests semantics): the
  previously untranscribed integration-test surface -- 43
  files, 16,744 lines, 288 tests -- as harness semantics
  (cargo_bin/copy_executable/find_resource, assert_cmd +
  predicates, fresh CODEX_HOME tempdir isolation, wiremock
  mock model with expected request counts, remote fixture
  real app-server on unix:// with 30s/10ms socket wait and
  kill_on_drop caller, TERM/NO_PROXY env pins, cfg gates
  linux arg0_dispatch / windows daemon / debug-only update)
  plus the full (file, lines, count) and (file, test-name)
  inventories for differential replay.  Nothing executed.
- [x] Crate goldens (insta .snap verbatim): all 27 snapshot
  files under cli/src/snapshots, cli/src/doctor/snapshots and
  cli/tests/snapshots carried byte-for-byte (33,851 bytes
  total; header + body, exact rejoin), insta header parsing
  (source/assertion_line/expression with wrapped
  continuations), snapshot naming from file stem, exact-body
  verdict with first-diff offset.  No credential values in
  the fixtures (flag names, <redacted>, [SECRETS_PATH]/
  [OS_ERROR] markers only).
- [x] Precision corners (insta assertion semantics): all 69
  assert_snapshot sites in cli/exec/arg0 inventoried
  (file/line/macro/kind: 45 inline, 11 named, 13 unnamed);
  inline dedent rule implemented, allow_duplicates and
  with_settings snapshot_path semantics, no registered
  filters/redactions (all normalisation explicit in the
  asserted expression: path/error replacement, <ESC>
  substitution, trim, join), header-drift as its own
  comparison class, INSTA_UPDATE acceptance reserved to the
  human differential round.
- [x] Differential scan list expanded by 57 surfaces
  (112 total): subcommand-help 29 (per-arm --help byte
  compare, app cfg-absent on linux), integration-tests 15
  (cli/tests suite replay: status, stdout/stderr separation,
  CODEX_HOME state), snapshot-goldens 10 (27 .snap bodies +
  69 assert sites, exact body after site normalisation),
  root-wiring 3 (argv smoke set, registry gap report,
  bin/main replacement source).  Registry in code:
  Codex_cli_scan_registry_help_snapshots.scan_entries_18 (render_scan_table_18
  reproduces the table below).  Registration only -- no
  comparison was run this round (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/json.ml, lib/platform.ml,
sqrequest/ checked -- opencode/Bun semantics, no codex
harness/insta/dispatch wording, nothing carried verbatim per
lion criterion; no link to ocaml_opencode_lib.  In-library
reuse: Codex_cli_dispatch (inventory/names),
Codex_cli_integrator_handoff (registry/classes/plan v4),
Codex_cli_scan_registry (entry type/methods),
Codex_cli_capture_goldens (verdict rules), Codex_cli_executable_backend
(driver/effects).  New-write share: 100% of the new modules
(fixture/inventory bytes are upstream data copied 1:1).
照抄登记: upstream wording/constants copied 1:1 into code
(27 .snap files verbatim, 288 test names, harness env/flag
names, subcommand inventory); no credential values involved
this round.

Remaining long tail: bin/main actual rewiring to
bin_main_source + integrator (non-cli-owned) arm bodies
themselves (driver, registry, signatures, smoke set and
checklist are in place), integration-test and scan replay
execution (differential round, after the hard rule), miniz
compressed-block byte identity at the crate's exact
code-buffer schedule (format-determined goldens + verdict/
masking machinery pinned; crate-captured vectors still
needed), Windows/macOS OS-bound effects (named as plan
steps, not executable on Linux x64).  Nothing was run live
(hard rule to 2026-12-24 07:36 CST).

### Differential scan list expansion (registered round-18, not executed)

57 new surfaces in 4 categories (subcommand-help 29,
integration-tests 15, snapshot-goldens 10, root-wiring 3);
112 total with round-17.  Oracle: codex-cli
0.164.0-alpha.9 captures; upstream source baseline 52baeae.
Registration only -- no comparison was run this round
(hard rule); the differential loop executes it after
2026-12-24 07:36 CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| help-agents | cli/src/main.rs Subcommand::agents | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-tcp-tunnel | cli/src/main.rs Subcommand::tcp-tunnel | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-exec | cli/src/main.rs Subcommand::exec | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-review | cli/src/main.rs Subcommand::review | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp | cli/src/main.rs Subcommand::mcp | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin | cli/src/main.rs Subcommand::plugin | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server | cli/src/main.rs Subcommand::app-server | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-remote-control | cli/src/main.rs Subcommand::remote-control | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app | cli/src/main.rs Subcommand::app | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | cfg absent on linux: unknown subcommand exit 2 |
| help-resume | cli/src/main.rs Subcommand::resume | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-archive | cli/src/main.rs Subcommand::archive | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-queue | cli/src/main.rs Subcommand::queue | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-delete | cli/src/main.rs Subcommand::delete | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-migrate-rollouts | cli/src/main.rs Subcommand::migrate-rollouts | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-migrate-nfs-db | cli/src/main.rs Subcommand::migrate-nfs-db | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-unarchive | cli/src/main.rs Subcommand::unarchive | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-fork | cli/src/main.rs Subcommand::fork | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-git-credential | cli/src/main.rs Subcommand::git-credential | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-login | cli/src/main.rs Subcommand::login | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-logout | cli/src/main.rs Subcommand::logout | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-completion | cli/src/main.rs Subcommand::completion | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-update | cli/src/main.rs Subcommand::update | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-doctor | cli/src/main.rs Subcommand::doctor | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-sandbox | cli/src/main.rs Subcommand::sandbox | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug | cli/src/main.rs Subcommand::debug | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-execpolicy | cli/src/main.rs Subcommand::execpolicy | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-responses-api-proxy | cli/src/main.rs Subcommand::responses-api-proxy | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-exec-server | cli/src/main.rs Subcommand::exec-server | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-features | cli/src/main.rs Subcommand::features | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| integration-app-server | cli/tests/app_server.rs | codex_cli_integration_tests | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-daemon | cli/tests/app_server_daemon.rs + daemon_startup.rs | codex_cli_integration_tests | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-cloud-config | cli/tests/cloud_config.rs | codex_cli_integration_tests | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-doctor | cli/tests/doctor_enterprise_network.rs + doctor_path_safety.rs | codex_doctor | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-exec-server | cli/tests/exec_server.rs + exec_server_websocket_auth.rs | codex_cli_integration_tests | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-features | cli/tests/features.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-login | cli/tests/login.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-marketplace | cli/tests/marketplace_add.rs + marketplace_remove.rs + marketplace_upgrade.rs | codex_cli_effect_decisions | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-mcp | cli/tests/mcp_add_remove.rs + mcp_list.rs + mcp_login.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-plugin | cli/tests/plugin_cli.rs | codex_cli_effect_decisions | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-queue | cli/tests/queue.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-remote-exec | cli/tests/remote_exec.rs + common/remote_exec.rs | codex_exec_run_logic | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-sandbox | cli/tests/sandbox_cloud_config.rs + sandbox_network_proxy.rs + sandbox_tty.rs + sandbox_uninstall.rs + shared_sandbox_launcher.rs | codex_cli_subcommand_logic | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-worktree | cli/tests/worktree.rs | codex_cli_dispatch | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| integration-arg0-delete-update | cli/tests/arg0_dispatch.rs + delete.rs + update.rs | codex_arg0 + codex_cli_root_exit_router | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | none known; transcription only, replay after hard rule |
| snap-doctor-human | cli/src/snapshots doctor dumb/terminfo/websocket | codex_doctor | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-doctor-output | cli/src/doctor/snapshots output copyable/env rows | codex_doctor | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-doctor-background-git-fs | cli/src/doctor/snapshots background/git/filesystem_paths | codex_doctor | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-exec-server-help | cli/src/snapshots exec_server_help_documents_remote_options | codex_cli_spec + codex_clap | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-worktree-errors | cli/src/snapshots unsupported_worktree_commands | codex_cli_dispatch | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-login-storage | cli/src/snapshots login storage fallback/error | codex_cli_subcommand_logic | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-daemon-startup | cli/tests/snapshots daemon_startup agents/launcher | codex_cli_integration_tests | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-doctor-enterprise-path | cli/tests/snapshots doctor_enterprise_network + doctor_path_safety | codex_doctor | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-features | cli/tests/snapshots features mcp-list/remote-add-dir | codex_cli_subcommand_logic | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| snap-inline-sites | 69 assert_snapshot sites cli/exec/arg0 | codex_cli_insta_assertions | format-determined goldens | n/a, exact body after site normalisation | header drift is its own class, round-18 precision |
| root-argv-smoke-set | cli/src/main.rs main + arg0/src/lib.rs | codex_cli_bin_main_handoff | exit code + stdout/stderr separation | per-example stream/exit | none known; transcription only |
| arm-registry-gap-report | cli/src/main.rs dispatch_cli inventory | codex_cli_integrator_handoff | exit code + stdout/stderr separation | 1, stderr on gaps | none known; transcription only |
| bin-main-replacement-source | cli/src/main.rs main | codex_cli_bin_main_handoff | format-determined goldens | n/a, source text | none known; transcription only |
## Round-19 exec/unit tests, manifests, env surface, nested-help scan (2026-12-23, no-network/no-debug)

No build, commit, push or relay this round (task
instruction); no network, login/dialogue or oracle
differential work.  New modules
codex_cli_exec_integration_tests.ml (383 lines),
codex_cli_crate_manifests.ml (449),
codex_cli_env_surface.ml (332),
codex_cli_src_unit_tests.ml (606),
codex_cli_scan_registry_nested_help.ml (167) + facade
codex_cli_tests_manifests_env.ml (40), wired into dune +
codex_cli_parse as Round19; every new file <= 2000
lines, STUB markers still 0.  bin/main untouched.

- [x] Exec integration tests (exec/tests): the symmetric
  counterpart of round-18 cli/tests -- 24 .rs files,
  8,697 lines, 136 tests (40 sync, 24 tokio default,
  72 multi_thread worker_threads 1/2/4 = 1/66/5) plus
  the apply_patch freeform fixture byte-pinned.  Harness
  semantics: autotests=false single "all" binary,
  suite/mod.rs 21-module order with two #[path] renames
  (completion_backfill, cyber_access_program), seatbelt
  macos-only (15 tests not executable on Linux), Bazel
  exec-all-test x8 shards + no-sandbox tag + fixture
  compile data; per-file surface and full (file, name,
  kind) inventory; Linux replay set = 121.
- [x] Src unit tests (cli/src + exec/src + arg0/src):
  447 tests in 49 files (359 sync, 87 tokio, 1
  start_paused doctor MCP probe), 28 *_tests.rs files +
  inline #[cfg(test)] modules; concentrations main.rs
  124, doctor.rs 45, exec lib_tests 33.  Full (file,
  name, kind) inventory for selftest-coverage replay.
- [x] Build manifests: cli/exec/arg0 Cargo.toml packages
  (workspace version/edition/license/lints, doctest
  off, cli default-run codex + build.rs, exec
  autotests=false), 8 explicit bin/lib/test targets,
  all 169 dependency entries with sections + feature
  lists verbatim (cli 100 / exec 51 / arg0 18, incl.
  linux/musl/windows/unix cfg and dev sections),
  cargo-shear e2e_benches ignore, three BUILD.bazel
  files (bwrap extra binary, sandbox local tag, python
  test, snapshot glob, daemon package rust_test
  exclusive/long/linux-macos, exec shards), cli/build.rs
  macos -ObjC directive as a function, and the Bazel-only
  codex-help divan bench (sample 20x1, --help success
  assert, expect wordings verbatim).
- [x] Env surface: whole cli/exec/arg0 inventory -- 76
  literal env names, 442 var/set/remove/.env sites with
  per-scope counts, 6 const-only names (OSC7577_TOKEN,
  PROGRAM_RESUME_TOKEN, 4 test CHILD markers), family
  classification (codex/openai/proxy both-cases/
  terminal/locale/platform), credential-shape
  classification (names only, no values), arg0 dotenv
  filter decision 1:1 (CODEX_* uppercase-prefix and
  resume-token drop, InvalidData skip vs io break) and
  linux scrub contract restated over codex_arg0_stubs.c.
- [x] Differential scan list expanded by 64 surfaces
  (176 total in this partition): nested-help 45 (closes
  the help tree below the 29 arms: login status, sandbox
  uninstall, debug 6, app-server 14 incl. daemon 9,
  features 3, mcp 6, plugin 8 incl. marketplace 4,
  remote-control 3, exec resume/fork/review), exec-tests
  8, manifests 4, build-bench 2, env-surface 4,
  unit-tests 1.  Registry in code:
  Codex_cli_scan_registry_nested_help.scan_entries_19
  (render_scan_table_19 reproduces the table below).
  Registration only -- no comparison was run this round
  (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/json.ml,
lib/platform.ml, sqrequest/ and ococ manifests checked
-- opencode/Bun semantics and package names, nothing
carried verbatim per lion criterion; no link to
ocaml_opencode_lib (copy-style reuse only).  In-library
reuse: Codex_cli_scan_registry entry type/methods,
Codex_cli_scan_registry_help_snapshots cumulative list, Codex_arg0
scrub/dotenv bodies, Codex_doctor env rows.  New-write
share: 100% of the new modules (inventories are
upstream data copied 1:1).
照抄登记: upstream wording/constants copied 1:1 into
code (136 exec + 447 unit test names, 169 dependency
specs incl. feature lists, 76 env names, fixture bytes,
bench expect strings, build.rs directive); no
credential values involved -- env names only, masking
decision deferred per copy rule.

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves,
scan/integration/unit replay execution (differential
round, after the hard rule), miniz compressed-block
byte identity at the crate's exact code-buffer schedule
(crate-captured vectors still needed), Windows/macOS
OS-bound effects (named as plan steps, not executable
on Linux x64).  Within cli/exec/arg0's own directories
the file surface is now fully inventoried: src, tests,
snapshots, manifests, build script, bench, fixture.
Nothing was run live (hard rule to 2026-12-24 07:36
CST).

### Differential scan list expansion (registered round-19, not executed)

64 new surfaces in 6 categories (nested-help 45,
exec-tests 8, manifests 4, build-bench 2, env-surface
4, unit-tests 1); 176 total with rounds 17+18.  Oracle:
codex-cli 0.164.0-alpha.9 captures; upstream source
baseline 52baeae.  Registration only -- no comparison
was run this round (hard rule); the differential loop
executes it after 2026-12-24 07:36 CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| help-login-status | cli/src/login.rs LoginCommand::status | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-sandbox-uninstall | cli/src/main.rs SandboxCommand::uninstall | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug-models | cli/src/main.rs DebugCommand::models | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug-app-server | cli/src/main.rs DebugCommand::app-server | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug-app-server-send-message-v2 | cli/src/main.rs DebugAppServerCommand::send-message-v2 | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug-prompt-input | cli/src/main.rs DebugCommand::prompt-input | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug-trace-reduce | cli/src/main.rs DebugCommand::trace-reduce | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-debug-clear-memories | cli/src/main.rs DebugCommand::clear-memories | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon | cli/src/main.rs AppServerCommand::daemon | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-bootstrap | cli/src/main.rs DaemonCommand::bootstrap | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-start | cli/src/main.rs DaemonCommand::start | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-restart | cli/src/main.rs DaemonCommand::restart | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-update | cli/src/main.rs DaemonCommand::update | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-enable-remote-control | cli/src/main.rs DaemonCommand::enable-remote-control | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-disable-remote-control | cli/src/main.rs DaemonCommand::disable-remote-control | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-stop | cli/src/main.rs DaemonCommand::stop | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-version | cli/src/main.rs DaemonCommand::version | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-daemon-pid-update-loop | cli/src/main.rs DaemonCommand::pid-update-loop | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-proxy | cli/src/main.rs AppServerCommand::proxy | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-generate-ts | cli/src/main.rs AppServerCommand::generate-ts | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-generate-json-schema | cli/src/main.rs AppServerCommand::generate-json-schema | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-app-server-generate-internal-json-schema | cli/src/main.rs AppServerCommand::generate-internal-json-schema | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-features-list | cli/src/main.rs FeaturesCommand::list | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-features-enable | cli/src/main.rs FeaturesCommand::enable | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-features-disable | cli/src/main.rs FeaturesCommand::disable | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp-list | cli/src/mcp_cmd.rs McpCommand::list | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp-get | cli/src/mcp_cmd.rs McpCommand::get | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp-add | cli/src/mcp_cmd.rs McpCommand::add | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp-remove | cli/src/mcp_cmd.rs McpCommand::remove | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp-login | cli/src/mcp_cmd.rs McpCommand::login | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-mcp-logout | cli/src/mcp_cmd.rs McpCommand::logout | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-add | cli/src/plugin_cmd.rs PluginCommand::add | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-list | cli/src/plugin_cmd.rs PluginCommand::list | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-marketplace | cli/src/plugin_cmd.rs PluginCommand::marketplace | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-marketplace-add | cli/src/marketplace_cmd.rs MarketplaceCommand::add | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-marketplace-list | cli/src/marketplace_cmd.rs MarketplaceCommand::list | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-marketplace-upgrade | cli/src/marketplace_cmd.rs MarketplaceCommand::upgrade | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-marketplace-remove | cli/src/marketplace_cmd.rs MarketplaceCommand::remove | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-plugin-remove | cli/src/plugin_cmd.rs PluginCommand::remove | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-remote-control-start | cli/src/remote_control_cmd.rs RemoteControlCommand::start | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-remote-control-stop | cli/src/remote_control_cmd.rs RemoteControlCommand::stop | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-remote-control-pair | cli/src/remote_control_cmd.rs RemoteControlCommand::pair | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-exec-resume | exec/src/cli.rs ExecCommand::resume | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-exec-fork | exec/src/cli.rs ExecCommand::fork | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| help-exec-review | exec/src/cli.rs ExecCommand::review | codex_cli_spec + codex_clap | oracle help bytes | 0, stdout | oracle older; mask per round-17 rules |
| exec-tests-suite-replay | exec/tests/suite (21 modules) | codex_cli_exec_integration_tests | exit code + stdout/stderr separation | per-test status, stdout/stderr, CODEX_HOME state | seatbelt macos-only; replay after hard rule |
| exec-tests-json-output | exec/tests/event_processor_with_json_output.rs | codex_cli_exec_integration_tests | exit code + stdout/stderr separation | JSONL event lines | none known; transcription only, replay after hard rule |
| exec-tests-resume | exec/tests/suite/resume.rs | codex_exec_run_logic | exit code + stdout/stderr separation | per-test status, rollout state | none known; transcription only, replay after hard rule |
| exec-tests-apply-patch | exec/tests/suite/apply_patch.rs + fixture | codex_cli_exec_integration_tests | exit code + stdout/stderr separation | per-test status, filesystem effects | fixture byte-pinned round-19 |
| exec-tests-auth-env | exec/tests/suite/auth_env.rs + daybreak.rs | codex_cli_env_surface | exit code + stdout/stderr separation | per-test status, env-driven auth | credential values synthetic only |
| exec-tests-sandbox | exec/tests/suite/sandbox.rs | codex_cli_exec_integration_tests | exit code + stdout/stderr separation | per-test status, filesystem effects | linux/macos arms per cfg |
| exec-tests-seatbelt | exec/tests/suite/seatbelt.rs | codex_cli_exec_integration_tests | exit code + stdout/stderr separation | per-test status, filesystem effects | not executable on linux x64 |
| exec-tests-worktree | exec/tests/suite/worktree.rs | codex_cli_dispatch | exit code + stdout/stderr separation | per-test status, checkout state | none known; transcription only, replay after hard rule |
| manifest-cli-targets | cli/Cargo.toml bins/lib/test | codex_cli_crate_manifests | format-determined goldens | n/a, target table | none known; transcription only |
| manifest-exec-arg0-targets | exec/Cargo.toml + arg0/Cargo.toml | codex_cli_crate_manifests | format-determined goldens | n/a, target table | autotests=false exec only |
| manifest-dependencies | cli/exec/arg0 Cargo.toml dependencies (169) | codex_cli_crate_manifests | format-determined goldens | n/a, dependency table | feature lists verbatim |
| manifest-bazel | cli/exec/arg0 BUILD.bazel | codex_cli_crate_manifests | format-determined goldens | n/a, rule table | daemon package test linux/macos only |
| build-rs-macos-link | cli/build.rs | codex_cli_crate_manifests | format-determined goldens | n/a, directive list | macos arm not executable on linux x64 |
| bench-codex-help | cli/e2e_benches/codex_help.rs | codex_cli_crate_manifests | exit code + stdout/stderr separation | 0, --help success asserted | Bazel-only, sample 20x1 |
| env-inventory | cli/exec/arg0 env names (76 names, 442 sites) | codex_cli_env_surface | format-determined goldens | n/a, name/site table | values never transcribed |
| env-dotenv-filter | arg0/src/lib.rs load_dotenv/set_filtered | codex_cli_env_surface | format-determined goldens | n/a, filter verdicts | CODEX_* and resume tokens dropped |
| env-proxy-both-cases | cli doctor proxy env rows | codex_doctor + codex_cli_env_surface | oracle stdout bytes | 0, stdout | proxy diagnostics raw verbatim round-6 |
| env-credential-classification | cli/exec/arg0 credential-shaped names | codex_cli_env_surface | format-determined goldens | n/a, classification | synthetic values only in replay |
| unit-tests-replay | cli/src + exec/src + arg0/src unit tests (447) | codex_cli_src_unit_tests | exit code + stdout/stderr separation | per-test status vs occx selftest coverage | none known; transcription only, replay after hard rule |

## Round-20 adjacent-crate bodies / inventory / root v6 / scan (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r20/build occx/lib/cli/codex_cli_parse.cma
+ codex_cli_selftest.exe, ok; TMPDIR under ~/.cache);
no tests run, no network, login/dialogue or oracle
differential work.  New modules
codex_cli_adjacent_inventory.ml (437 lines),
codex_cli_legacy_fields.ml (344),
codex_cli_utils_options.ml (1029),
codex_cli_execpolicy_bodies.ml (665),
codex_cli_websocket_tunnel_auth.ml (789),
codex_cli_standalone_entries.ml (161),
codex_cli_scan_registry_adjacent.ml (133) + facade
codex_cli_adjacent_crates.ml (47), wired into dune +
codex_cli_parse as Round20; every new file <= 2000
lines (max 1029), STUB markers still 0.  bin/main
untouched.  Net +3,605 .ml lines in lib/cli.

- [x] Adjacent-crate inventory: the five crates whose
  flag groups flatten into the cli spec (utils/cli,
  websocket-auth, exec-server-cli, tcp-tunnel,
  execpolicy) pinned whole -- 65 files, 142 tests
  (utils/cli 28, websocket-auth 14, exec-server-cli 44,
  tcp-tunnel 18, execpolicy 38), 92 Cargo dependency
  entries with sections + specs verbatim, literal env
  names (names only), exec-server-cli snapshot
  registered by path/size.
- [x] utils/cli bodies: format_env_display (body
  verbatim; upstream unit-test divergence on env_vars
  rendering registered in scan, body wins),
  sanitize_terminal_text (CSI/OSC8/control stripping),
  resume_command/hint shlex quoting, OverrideUsage
  capture/record (analytics gate, counter names/tags),
  ConversationFlag frozen table + deprecation warning,
  CliConfigOverrides entries/TOML-or-literal values/
  legacy_keys over the frozen 295-path schema
  (legacy_fields.rs 1:1) + guardian positional naming
  + alias coalescing + collect localisation plan,
  ServerStartupOptions options order/apply warnings/
  tui migration hint/server-option warnings, credential
  store values + startup_path decision, shared-options
  merge semantics (inherit/apply/auto-review expansion),
  approval/sandbox value enums.
- [x] execpolicy bodies: standalone codex-execpolicy
  entry, check run/load_policies contexts/
  format_matches_json (decision max, omitted when
  empty, pretty form), error taxonomy + one-based span
  conversion, amend line formatting (allow prefix,
  network host/protocol/decision incl. deny mapping and
  prompt-user rejection) + AmendError taxonomy +
  locked-append dedupe decision/plan, sandbox
  migration one-shot marker + banned-rule stripping,
  parser globals validation (justification, decision,
  host_executable name/path/basename).  Rules-matching
  engine (execpolicy-rules) stays its owner's.
- [x] websocket-auth bodies: try_into_settings guard
  table/wording, secret-file loading rules, capability
  digest constant-time authorize, signed-bearer JWT
  claims validation order/wording + HS256 decode plan,
  bearer header parsing, non-loopback gate.
- [x] tcp-tunnel bodies: Args guard relations,
  SetupError taxonomy/display + connect-rejection
  classification (405/501/Zscaler-403), ProxyTarget
  parse validation order, ssh_destination legacy vs
  environment headers, oauth bearer shape, private
  one-use token-file rules, mode selection, transport
  race/retry plan (QUIC head start, proxy, websocket
  retry), safe_tunnel_error redaction.  Gateway
  constants copied into code only.
- [x] exec-server-cli bodies: standalone entry plan
  (arg0 first, collect overrides, legacy validation),
  remote-auth mode table + supported-auth predicate +
  API-key host restriction, ChatGPT stdin frame
  wordings, executor credential frame decision + error
  taxonomy, telemetry defaults/shutdown plan, SigV4
  provider preference.
- [x] bin/main root wiring semantics (plan/driver form,
  bin/main untouched): standalone entry table
  (execpolicy clap-direct, exec-server arg0-first,
  tcp-tunnel hidden arm) with exit models, 8 adjacent
  argv examples, integrator steps, bin_main_plan_standalone_entries =
  v5 + 6.
- [x] Differential scan list expanded by 48 concrete
  surfaces (224 total in this partition): adjacent-help
  6, utils-cli 10, execpolicy 10, tunnel-auth 12,
  exec-server-cli 6, root-standalone-entries 4; each entry names the
  command/input and expected exit/stream/payload.
  Registry in code: Codex_cli_scan_registry_adjacent.
  scan_entries_20 (render_scan_table_20 reproduces the
  table below).  Registration only -- no comparison
  was run this round (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/json.ml,
lib/platform.ml, sqrequest/ (Bun-shaped gateway
transport) and ococ manifests checked -- opencode/Bun
semantics and package names, nothing carried verbatim
per lion criterion; no link to ocaml_opencode_lib
(copy-style reuse only).  In-library reuse:
Codex_cli_codec_hash_primitives Sha256/hex, Codex_cli_handoff_goldens_scan/
19 scan entry type and cumulative list,
Codex_cli_bin_main_handoff plan v5, Codex_exec_events JSON
escaping shape.  New-write share: 100% of the new
modules (inventories/tables are upstream data copied
1:1).
照抄登记: upstream wording/constants copied 1:1 into
code (frozen legacy-field schema, deprecation/warning
wording, telemetry counter/service/filter names,
gateway origin, tunnel header names, error wordings,
142 test names, 92 dependency specs); values stay in
code, not in reports; masking decision deferred per
copy rule.  No credential values involved.

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves
(rules-matching engine, TUI/app-server/provider,
live tunnel/ws transports and process spawn),
scan/integration/unit replay execution (differential
round, after the hard rule), miniz compressed-block
byte identity at the crate's exact code-buffer schedule
(crate-captured vectors still needed), Windows/macOS
OS-bound effects (named as plan steps, not executable
on Linux x64), format_env_display upstream body/test
divergence (registered, body transcribed).  Nothing
was run live (hard rule to 2026-12-24 07:36 CST).

### Differential scan list expansion (registered round-20, not executed)

48 new surfaces in 6 categories (adjacent-help 6,
utils-cli 10, execpolicy 10, tunnel-auth 12,
exec-server-cli 6, root-standalone-entries 4); 224 total with rounds
17-19.  Oracle: codex-cli 0.164.0-alpha.9 captures;
upstream source baseline 52baeae.  Registration only --
no comparison was run this round (hard rule); the
differential loop executes it after 2026-12-24 07:36
CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| help-execpolicy-standalone | `codex-execpolicy --help` execpolicy/src/main.rs | codex_cli_execpolicy_bodies | oracle help bytes | 0, stdout about + check | standalone binary, no oracle capture; upstream bytes |
| help-execpolicy-check | `codex-execpolicy check --help` execpolicycheck.rs | codex_cli_execpolicy_bodies | oracle help bytes | 0, stdout -r/--pretty/--resolve-host-executables/COMMAND | standalone binary; upstream bytes |
| help-exec-server-standalone | `codex-exec-server --help` exec-server-cli/src/lib.rs | codex_cli_websocket_tunnel_auth | oracle help bytes | 0, stdout flattened -c + command flags | standalone binary; upstream bytes |
| version-exec-server-standalone | `codex-exec-server --version` | codex_cli_standalone_entries | oracle version bytes | 0, stdout version line | version skew masked per round-17 |
| help-tcp-tunnel-arm | `codex tcp-tunnel --help` tcp-tunnel/src/lib.rs Args | codex_cli_spec + codex_cli_websocket_tunnel_auth | oracle help bytes | 0, stdout hidden-arm flags | oracle older; mask per round-17 rules |
| help-ws-auth-flags | `codex app-server --help` websocket-auth WebsocketAuthArgs flattened | codex_cli_spec + codex_cli_websocket_tunnel_auth | oracle help bytes | 0, stdout --ws-* flag group | oracle older; mask per round-17 rules |
| utils-env-display-empty | format_env_display(None, []) | codex_cli_utils_options | format-determined goldens | \"-\" | body transcribed; upstream test divergence registered |
| utils-env-display-sorted | format_env_display({B,A}, []) | codex_cli_utils_options | format-determined goldens | \"A=*****, B=*****\" | none known |
| utils-env-display-vars | format_env_display(None, [TOKEN,PATH]) body vs test expectation | codex_cli_utils_options | format-determined goldens | body: TOKEN=*****, PATH=*****; test expects redacted form | upstream body/test divergence, body wins (lion) |
| utils-sanitize-csi-osc8 | sanitize_terminal_text CSI colour + OSC8 link + BEL | codex_cli_utils_options | format-determined goldens | visible text only, tab/newline kept | none known |
| utils-resume-command-quoting | resume_command names: plain / -dash / two words / quote'case | codex_cli_utils_options | format-determined goldens | codex resume [--] <shlex-joined> | none known |
| utils-legacy-keys-unknown | `codex -c future_setting=true ...` legacy_keys | codex_cli_utils_options + legacy_fields | exit code + stdout/stderr separation | unknown configuration field error naming the key | none known |
| utils-legacy-keys-masked | legacy_keys mcp_servers.dev.env.SECRET=... + hooks.Stop table | codex_cli_utils_options | format-determined goldens | wildcard-masked key set, deduplicated | names only, no values in report |
| utils-guardian-positions | `-c features.guardianv3=[512,true,true,true,['route',100],{...},1]` | codex_cli_utils_options | format-determined goldens | positional array named in frozen order, batch_timeout_ms=100 | none known |
| utils-override-usage-record | OverrideUsage::record analytics on/off, 1 vs many keys | codex_cli_utils_options | format-determined goldens | launch + per-key counter calls, * masked to _ | telemetry names in code only |
| utils-deprecation-warnings | conversation flag + server startup -c deprecation lines, tui hint | codex_cli_utils_options | exit code + stdout/stderr separation | stderr Warning lines verbatim, hint composition | none known |
| execpolicy-check-allow | `codex-execpolicy check -r p.rules -- git status` allow rule | codex_cli_execpolicy_bodies | oracle stdout bytes | 0, stdout JSON matchedRules + decision allow | rules engine integrator-owned |
| execpolicy-check-no-match | `codex-execpolicy check -r p.rules -- rm -rf /` no rule | codex_cli_execpolicy_bodies | oracle stdout bytes | 0, stdout {\"matchedRules\":[]} decision omitted | none known |
| execpolicy-check-pretty | `codex-execpolicy check --pretty -r p.rules -- git status` | codex_cli_execpolicy_bodies | oracle stdout bytes | 0, stdout serde pretty JSON 2-space | none known |
| execpolicy-check-missing-rules | `codex-execpolicy check git status` without -r | codex_cli_execpolicy_bodies | oracle error bytes | 2, stderr clap required -r/--rules | none known |
| execpolicy-check-missing-file | `codex-execpolicy check -r /nonexistent.rules -- git` | codex_cli_execpolicy_bodies | exit code + stdout/stderr separation | 1, stderr failed to read policy at <path> context | none known |
| execpolicy-check-parse-error | policy file with invalid Starlark / decision | codex_cli_execpolicy_bodies | exit code + stdout/stderr separation | 1, stderr failed to parse policy at <path>, span location | none known |
| execpolicy-append-allow | blocking_append_allow_prefix_rule [git,status] to empty file | codex_cli_execpolicy_bodies | format-determined goldens | prefix_rule(pattern=[\"git\", \"status\"], decision=\"allow\") + newline | filesystem effect in replay sandbox |
| execpolicy-append-dedupe | append same allow rule twice; file without trailing newline | codex_cli_execpolicy_bodies | format-determined goldens | second append no-op; newline separation inserted | none known |
| execpolicy-append-network | blocking_append_network_rule host/protocol/deny/justification; prompt-user | codex_cli_execpolicy_bodies | format-determined goldens | network_rule(...) line; prompt-user rejected wording | none known |
| execpolicy-sandbox-migration | prefix_rule_migration banned allow rules + marker present/absent | codex_cli_execpolicy_bodies | format-determined goldens | banned lines stripped case-insensitively; marker v1; one-shot | none known |
| ws-auth-capability-guards | --ws-auth capability-token with/without token file/sha256, both, signed-only flags | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | exact bail wordings per guard table | none known |
| ws-auth-signed-guards | --ws-auth signed-bearer-token missing secret file / token flags present | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | exact bail wordings per guard table | none known |
| ws-auth-no-mode-flags | --ws-issuer without --ws-auth | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | websocket auth flags require --ws-auth ... wording | none known |
| ws-auth-sha256-arg | --ws-token-sha256 short/non-hex/64-hex | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | 64-character hex digest error or accepted | synthetic digest only |
| ws-authorize-capability | authorize_upgrade Bearer correct/wrong/missing/non-Bearer | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | 401 wordings: missing/invalid header/invalid token | synthetic token only |
| ws-authorize-jwt-claims | signed bearer exp/nbf/iss/aud each failing, skew boundary | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | 401 expired/not-valid-yet/issuer/audience wordings in order | synthetic secret only |
| ws-secret-file-rules | secret file empty/whitespace/<32 bytes signed secret | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | must-not-be-empty / at-least-32-bytes wordings | synthetic files only |
| ws-nonloopback-gate | bind 0.0.0.0 vs 127.0.0.1 with no-auth policy | codex_cli_websocket_tunnel_auth | format-determined goldens | unauthenticated non-loopback detected only off-loopback | none known |
| tunnel-proxy-target-parse | proxy URL http/userinfo/query/non-origin/untrusted/@target/no-port | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | validation wordings in upstream order | gateway value in code only |
| tunnel-connect-rejection | CONNECT 403 plain vs Zscaler Server header, 405, 501, 200 | codex_cli_websocket_tunnel_auth | format-determined goldens | blocked vs rejected classification + display | none known |
| tunnel-ssh-destination | environment-id valid/invalid/missing, legacy target ipv4/port/token-file | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | headers x-portals-* or invalid/missing wordings | none known |
| tunnel-token-file-private | token file mode 0600 vs 0644, oversize, websocket+legacy target | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | token file must be private / WebSocket requires native OAuth | synthetic token only |
| exec-server-standalone-order | `codex-exec-server -c future_setting=true` legacy validation before run | codex_cli_websocket_tunnel_auth + utils_cli | exit code + stdout/stderr separation | 1, stderr unknown-field anyhow line; arg0 helpers first | none known |
| exec-server-api-key-host | remote registration URL https openai/subdomain/localhost/example, http loopback | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | allowed vs restricted-host wording | none known |
| exec-server-credential-frame | stdin credential frame oversize/wrong-env/expired/valid | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | credential error taxonomy wordings in order | synthetic credential only |
| exec-server-chatgpt-stdin | ChatGPT stdin token non-pipe/oversize/account mismatch | codex_cli_websocket_tunnel_auth | exit code + stdout/stderr separation | pipe/bounded/mismatch wordings | synthetic token only |
| exec-server-telemetry-defaults | telemetry init defaults + shutdown parent-close/signal | codex_cli_websocket_tunnel_auth | format-determined goldens | analytics off, log filter, service name, shutdown lines | telemetry values in code only |
| adjacent-inventory | adjacent crates file/test/dep/env inventory vs upstream tree | codex_cli_adjacent_inventory | format-determined goldens | 65 files, 142 tests, 92 deps, env names table | names only, no values |
| root-plan-standalone-entries | bin_main_plan_standalone_entries linux vs v5 | codex_cli_standalone_entries | format-determined goldens | v5 + 6 adjacent-entry steps | bin/main integrator-owned |
| root-adjacent-argv-smoke | adjacent_root_argv_examples 8 invocations | codex_cli_standalone_entries | exit code + stdout/stderr separation | per-example exit/stream/payload | replay after hard rule |
| root-standalone-exit-models | execpolicy vs exec-server vs tcp-tunnel exit models | codex_cli_standalone_entries | exit code + stdout/stderr separation | clap 2 / anyhow 1 / JSON 0 separation | none known |
| adjacent-unit-tests-replay | adjacent crate unit tests (142) replay vs occx coverage | codex_cli_adjacent_inventory | exit code + stdout/stderr separation | per-test status | replay after hard rule |

## Round-21 flattened-group bodies / root v7 / scan (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-r21/build occx/lib/cli/codex_cli_parse.cma
+ codex_cli_selftest.exe, ok; TMPDIR under ~/.cache);
no tests run, no network, login/dialogue or oracle
differential work.  New modules
codex_cli_tui_options.ml (388 lines),
codex_cli_startup_config.ml (626),
codex_cli_code_mode_host_launch.ml (351),
codex_cli_flattened_root_plan.ml (86),
codex_cli_scan_registry_flattened.ml (121) + facade
codex_cli_flattened_groups.ml (41), wired into dune +
codex_cli_parse as Round21; every new file <= 2000
lines (max 626), STUB markers still 0.  bin/main
untouched.  Net +1,613 .ml lines in lib/cli.

Scope: the flattened flag-definition sources still at
flag surface after round 20 -- tui/src/cli.rs and
app-server/src/{startup_config,code_mode_host,
plugin_mcp_launch}.rs plus their test files: 8 files,
1,241 upstream lines, 9 tests inventoried.

- [x] tui cli body: Cli 22 fields in declaration order
  (14 clap(skip) internal controls -- daemon executable,
  terminal resume, resume/fork groups, agents overview,
  initial approval preset, config overrides -- 6 visible,
  2 flatten cloud/shared), doc comments + clap attrs
  verbatim, defaults, entry-mode projection of the skip
  fields, InitialApprovalPreset, Deref/DerefMut chain
  Cli/TuiSharedCliOptions -> SharedCliOptions, wrapper
  Args/FromArgMatches semantics (mark_tui_args on both
  augment paths), mark_tui_args mut_arg order
  (bypass + auto_review conflicts_with approval_policy,
  auto-review help override incl. `codex agents`
  sentence) + conflict predicate.
- [x] startup_config body: StartupConfigArgs relations
  + doc verbatim, print_startup_config flow (manager
  error carried into oauth pipe vs printed), one
  JSON line + newline + flush in both arms, error
  envelope {error} with nonzero exit wording,
  StartupConfig camelCase shape (appServerVersion,
  supportsIndependentSpeedModes=true), read_startup_config
  tree (external-auth sign-out guard wording/order,
  bootstrap fallback only on sign-out, config-server vs
  plain error arm, relogin safe_to_auto_logout recovery
  replacement, sign-out sequence preserving local
  credential authority, validation tail), logout_cli_account
  ChatGPT-vs-single routing, startup_manager identity
  (originator AlreadyInitialized accepted, invalid client
  name -32602, UA suffix format, lock-skip), error
  constructors (configServer Auth/LoginFailed data,
  configLoad data attach rule).
- [x] startup oauth pipe: 3-method allowlist +
  method_not_found before manager check, manager-error
  verbatim reply, login guard order/wordings
  (target/device-auth/active/discover), discover_session
  bootstrap + not-configured/init-failed login_failed
  shapes, Attempt start race (login-first or dropped
  sender = could not start), changed notification shape,
  deferred login reply (ok/cancelled/failed), cancel
  ordering (attempt reply under login id before cancel
  result {}), configRequirements/read probe + resolution
  kept on failure + appServerVersion injection, biased
  select serve loop, EOF/malformed-line discipline,
  oauth_tests inventory (1 tokio test).
- [x] code-mode host body: args/transport docs,
  From conversion (None Local / Some Grpc),
  RedactedHostUrlParser error kinds (InvalidUtf8 vs
  ValueValidation, with_cmd, never echoes URL),
  parse_host_url check order delegating to the
  codex_clap body, test inventory (5) with exact
  accept/credential/reject endpoint tables.
- [x] plugin MCP launch body restated: module doc,
  4 hidden num_args=3 args + env non-secret warning,
  into_settings field order (cwds/commands/envs/
  configured), as_chunks partial-chunk drop, duplicate
  policy (command/env InvalidInput Debug-quoted,
  cwd/configured overwrite), helper wordings,
  parse_launch_env order incl. windows-only casefold
  duplicate arm (Linux accepts), test inventory (3)
  with compose shape + invalid-input table; body
  cross-checked against codex_cli_subcommand_logic (one body).
- [x] bin/main root wiring semantics (plan/driver form,
  bin/main untouched): integrator steps for the four
  groups, 8 flattened argv examples,
  bin_main_plan_flattened_groups = v6 + 6.
- [x] Differential scan list expanded by 40 concrete
  surfaces (264 total in this partition): tui-cli 8,
  startup-config 12, startup-oauth 10, code-mode-host 5,
  plugin-launch 5; each entry names the command/input
  and expected exit/stream/payload.  Registry in code:
  Codex_cli_scan_registry_flattened.scan_entries_21
  (render_scan_table_21 reproduces the table below).
  Registration only -- no comparison was run this round
  (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/auth_login.ml,
lib/json.ml, lib/completions.ml, sqrequest/ checked --
opencode TUI/auth/JSON/transport semantics, nothing
carried verbatim per lion criterion; no link to
ocaml_opencode_lib (copy-style reuse only).  In-library
reuse: Codex_clap.validate_value Code_mode_host_url,
Codex_cli_subcommand_logic.plugin_mcp_launch_settings,
Codex_exec_events JSON escaping, Codex_cli_handoff_goldens_scan/20
scan entry type and cumulative list,
Codex_cli_standalone_entries plan v6.  New-write share: 100%
of the new modules (inventories/tables are upstream
data copied 1:1).
照抄登记: upstream wording/constants copied 1:1 into
code (field docs/clap attrs, auto-review help, startup
guard/error wordings + data shapes, oauth method names
+ guard wordings, host URL error wordings + test
endpoint tables, launch duplicate/helper wordings +
invalid-input table, 9 test names); values stay in
code, not in reports; masking decision deferred per
copy rule.  No credential values involved (synthetic
test fixtures only).

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves
(TUI rendering/session, app-server ConfigManager/
AuthManager/browser OAuth, config/provider/cloud
bodies, gRPC code-mode transport, Core launch-settings
consumption), scan/integration/unit replay execution
(differential round, after the hard rule), miniz
compressed-block byte identity at the crate's exact
code-buffer schedule (crate-captured vectors still
needed), Windows/macOS OS-bound effects (named as plan
steps, not executable on Linux x64), format_env_display
upstream body/test divergence (registered round-20,
body transcribed).  With this round every flattened
flag-definition source named in the checklist has its
body transcribed.  Nothing was run live (hard rule to
2026-12-24 07:36 CST).

### Differential scan list expansion (registered round-21, not executed)

40 new surfaces in 5 categories (tui-cli 8,
startup-config 12, startup-oauth 10, code-mode-host 5,
plugin-launch 5); 264 total with rounds 17-20.  Oracle:
codex-cli 0.164.0-alpha.9 captures; upstream source
baseline 52baeae.  Registration only -- no comparison
was run this round (hard rule); the differential loop
executes it after 2026-12-24 07:36 CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| tui-field-inventory | tui/src/cli.rs Cli 22 fields | codex_cli_tui_options | format-determined goldens | 14 skip / 6 visible / 2 flatten, declaration order | none known |
| tui-approval-conflict-bypass | `codex -a never --dangerously-bypass-approvals-and-sandbox` | codex_cli_tui_options + codex_clap | oracle error bytes | 2, stderr clap conflict | oracle older; mask per round-17 rules |
| tui-approval-conflict-auto-review | `codex --ask-for-approval never --auto-review` | codex_cli_tui_options + codex_clap | oracle error bytes | 2, stderr clap conflict | oracle older; mask per round-17 rules |
| tui-auto-review-help | `codex --help` auto-review line | codex_cli_tui_options + codex_cli_spec | oracle help bytes | 0, stdout mark_tui_args help incl. codex agents sentence | oracle older; mask per round-17 rules |
| tui-no-alt-screen-long-help | `codex --help` no-alt-screen long help | codex_cli_tui_options + codex_cli_spec | oracle help bytes | 0, stdout inline-mode paragraph | oracle older; mask per round-17 rules |
| tui-skip-fields-absent | `codex --resume-picker` / `--fork-last` unknown flags | codex_cli_tui_options + codex_clap | oracle error bytes | 2, stderr unknown argument (skip fields unexposed) | none known |
| tui-entry-mode-classification | resume/fork/agents wrapper skip-field sets | codex_cli_tui_options | format-determined goldens | plain/resume/fork/agents classification | wrapper dispatch integrator-owned |
| tui-deref-wrapper | TuiSharedCliOptions augment + update paths | codex_cli_tui_options | format-determined goldens | mark_tui_args on both augment paths | none known |
| startup-args-relations | `codex app-server --startup-sign-out` without print flag | codex_cli_startup_config + codex_cli_spec | oracle error bytes | 2, stderr clap requires print_startup_config | oracle older; mask per round-17 rules |
| startup-mode-conflicts | `codex app-server --print-startup-config --listen stdio://` | codex_cli_startup_config + codex_cli_spec | oracle error bytes | 2, stderr clap conflict listen | oracle older; mask per round-17 rules |
| startup-client-info-requires | `codex app-server --startup-client-info {}` no mode | codex_cli_startup_config + codex_cli_spec | oracle error bytes | 2, stderr clap requires startup_mode | none known |
| startup-print-ok | `codex app-server --print-startup-config` valid config | codex_cli_startup_config | exit code + stdout/stderr separation | 0, stdout one JSON line appServerVersion + configRequirements | config body config-track; replay after hard rule |
| startup-print-error | `codex app-server --print-startup-config` invalid config | codex_cli_startup_config | exit code + stdout/stderr separation | nonzero, stdout one JSON line {error}, startup configuration unavailable | none known |
| startup-sign-out-external-auth | --print-startup-config --startup-sign-out with external auth selected | codex_cli_startup_config | exit code + stdout/stderr separation | stdout error envelope, external-auth wording, -32600 | synthetic env only |
| startup-bootstrap-fallback | sign-out with cloud policy unavailable | codex_cli_startup_config | format-determined goldens | bootstrap config retained, sign-out sequence runs | cloud body provider-track |
| startup-relogin-recovery | relogin action with multiple saved accounts | codex_cli_startup_config | format-determined goldens | Confirm sign-out of all saved accounts + savedAccountRecovery | none known |
| startup-config-server-auth | config server Auth requires_login vs not | codex_cli_startup_config | format-determined goldens | configServerLogin action vs LoginFailed data shapes | none known |
| startup-error-data | config load error with/without data, warning range | codex_cli_startup_config | format-determined goldens | configLoad data filePath/line/column/detail or passthrough | none known |
| startup-manager-identity | --startup-client-info name/version, invalid header name | codex_cli_startup_config | exit code + stdout/stderr separation | originator + UA suffix name; version, or invalid client name -32602 | none known |
| startup-logout-routing | logout_cli_account ChatGPT vs api-key vs none | codex_cli_startup_config | format-determined goldens | configured vs single logout route | auth body provider-track |
| startup-oauth-unknown-method | pipe request method initialize | codex_cli_startup_config | exit code + stdout/stderr separation | stdout reply -32601 Unknown startup OAuth method | replay after hard rule |
| startup-oauth-manager-error | pipe with manager construction failure | codex_cli_startup_config | exit code + stdout/stderr separation | stdout reply manager error verbatim per request | none known |
| startup-oauth-login-guards | login wrong target / modelProvider / deviceAuth | codex_cli_startup_config | exit code + stdout/stderr separation | stdout reply -32602 guard wordings in order | none known |
| startup-oauth-in-progress | second login / configRequirements/read while active | codex_cli_startup_config | exit code + stdout/stderr separation | stdout reply -32600 Sign-in already in progress | none known |
| startup-oauth-not-configured | login with no config_server requirements | codex_cli_startup_config | exit code + stdout/stderr separation | stdout reply LoginFailed not configured | none known |
| startup-oauth-handoff | login success start | codex_cli_startup_config | exit code + stdout/stderr separation | stdout changed notification started/configServer/authUrl, no reply yet | browser body provider-track |
| startup-oauth-cancel | cancel pending login (oauth_tests shape) | codex_cli_startup_config | exit code + stdout/stderr separation | login-id LoginFailed cancelled, then cancel-id result {} | replay after hard rule |
| startup-oauth-cancel-idle | cancel with no active attempt | codex_cli_startup_config | exit code + stdout/stderr separation | stdout reply result {} only | none known |
| startup-oauth-read-resolution | configRequirements/read success + sign-in-required failure | codex_cli_startup_config | exit code + stdout/stderr separation | result + appServerVersion; resolution kept on failure | none known |
| startup-oauth-eof-malformed | EOF mid-attempt; malformed JSON line | codex_cli_startup_config | exit code + stdout/stderr separation | EOF exit 0; malformed line pipe error, no reply | none known |
| host-accept-endpoints | parse_host_url http loopback port / https host | codex_cli_code_mode_host_launch | format-determined goldens | Ok Url both | none known |
| host-credentials-redacted | --code-mode-host with userinfo variants | codex_cli_code_mode_host_launch | oracle error bytes | 2, stderr credentials wording, no user/secret echo | synthetic credentials only |
| host-reject-table | parse_host_url 12 invalid endpoints | codex_cli_code_mode_host_launch | format-determined goldens | all Err, scheme/fragment/credentials/path-query order | url exotic-host approximation round-5 |
| host-transport-selection | omitted vs explicit --code-mode-host | codex_cli_code_mode_host_launch | format-determined goldens | Local vs Grpc(url) | grpc body integrator-owned |
| host-nonutf8 | --code-mode-host non-UTF8 argv bytes | codex_cli_code_mode_host_launch | exit code + stdout/stderr separation | 2, stderr InvalidUtf8 wording | none known |
| launch-compose | plugin_launch_flags_compose_per_server argv shape | codex_cli_code_mode_host_launch + codex_cli_subcommand_logic | format-determined goldens | per-server cwd/executable/env regrouped by field | none known |
| launch-duplicates | duplicate command/env vs duplicate cwd/configured | codex_cli_code_mode_host_launch + codex_cli_subcommand_logic | exit code + stdout/stderr separation | command/env InvalidInput duplicate wording; cwd/configured overwrite | none known |
| launch-invalid-inputs | relative executable, env non-string/=key/NUL value | codex_cli_code_mode_host_launch + codex_cli_subcommand_logic | exit code + stdout/stderr separation | InvalidInput each | none known |
| launch-windows-env-casefold | env PATH/Path duplicate linux vs windows | codex_cli_code_mode_host_launch | format-determined goldens | linux accepted, windows invalid launch environment | windows arm not executable on linux x64 |
| launch-root-plan-flattened | bin_main_plan_flattened_groups linux vs v6 + flattened argv examples | codex_cli_flattened_root_plan | format-determined goldens | v6 + 6 steps, 8 examples | bin/main integrator-owned |

## Semantic rename + adjacent artifacts / filename-norm scan (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-rename/build occx/lib/cli/codex_cli_parse.cma
+ codex_cli_selftest.exe, ok; TMPDIR under ~/.cache);
no tests run, no network, login/dialogue or oracle
differential work.  Rename pass first (user rule: no
serial-number filenames, no index/non-semantic
suffixes; every filename a true semantic class/module
name): 58 modules renamed by git mv --
51 serial round-numbered modules plus 7 non-semantic
names (longtail / live-star / vague logic-effects) --
content semantics unchanged; dune, in-directory
module references (incl. facade aliases in
codex_cli_parse / codex_cli_selftest and serial
identifiers such as bin_main_plan_vN, scan_entries_NN,
*_checkNN) and this file synchronised.  Old names
survive only as registry data in
codex_cli_module_rename_registry and in the mapping
table below; historical pass headings above are
provenance, their module references now point at the
semantic names.  No directory-external references to
the renamed modules existed (checked occx-wide;
codex_cli_parse itself was not renamed).

New modules: codex_cli_adjacent_artifacts.ml
(651 lines),
codex_cli_module_rename_registry.ml
(279),
codex_cli_scan_registry_artifacts.ml
(161),
wired into dune + codex_cli_parse; every new file
<= 2000 lines, STUB markers still 0.  bin/main
untouched.

### Old -> new module mapping (58)

| old module file | new module file |
|---|---|
| codex_cli_round12.ml | codex_cli_root_interpreter.ml |
| codex_cli_round13.ml | codex_cli_executable_backend.ml |
| codex_cli_round13_main.ml | codex_cli_main_driver.ml |
| codex_cli_round13_tls.ml | codex_cli_tls_handshake_chain.ml |
| codex_cli_round13_miniz.ml | codex_cli_miniz_flush_huffman.ml |
| codex_cli_round14.ml | codex_cli_crypto_dispatch.ml |
| codex_cli_round14_crypto.ml | codex_cli_cipher_hash_primitives.ml |
| codex_cli_round14_ecc.ml | codex_cli_ecc_key_exchange.ml |
| codex_cli_round14_live.ml | codex_cli_tls_record_protection.ml |
| codex_cli_round14_root.ml | codex_cli_dispatch_arms.ml |
| codex_cli_round15.ml | codex_cli_p521_miniz_platform.ml |
| codex_cli_round15_p521.ml | codex_cli_ecdsa_p521.ml |
| codex_cli_round15_miniz.ml | codex_cli_miniz_schedule_goldens.ml |
| codex_cli_round15_platform.ml | codex_cli_platform_arms.ml |
| codex_cli_round15_root.ml | codex_cli_root_body_plan.ml |
| codex_cli_round16.ml | codex_cli_executable_bodies_tls.ml |
| codex_cli_round16_live.ml | codex_cli_process_terminal_bodies.ml |
| codex_cli_round16_root.ml | codex_cli_root_exit_router.ml |
| codex_cli_round16_deflate.ml | codex_cli_deflate_optimal_parse.ml |
| codex_cli_round16_precision.ml | codex_cli_tls_post_handshake.ml |
| codex_cli_round17.ml | codex_cli_handoff_goldens_scan.ml |
| codex_cli_round17_root.ml | codex_cli_integrator_handoff.ml |
| codex_cli_round17_goldens.ml | codex_cli_capture_goldens.ml |
| codex_cli_round17_precision.ml | codex_cli_clap_surface_rules.ml |
| codex_cli_round17_scan.ml | codex_cli_scan_registry.ml |
| codex_cli_round18.ml | codex_cli_snapshot_tests_handoff.ml |
| codex_cli_round18_root.ml | codex_cli_bin_main_handoff.ml |
| codex_cli_round18_live.ml | codex_cli_integration_tests.ml |
| codex_cli_round18_goldens.ml | codex_cli_insta_snapshots.ml |
| codex_cli_round18_precision.ml | codex_cli_insta_assertions.ml |
| codex_cli_round18_scan.ml | codex_cli_scan_registry_help_snapshots.ml |
| codex_cli_round19.ml | codex_cli_tests_manifests_env.ml |
| codex_cli_round19_exec_tests.ml | codex_cli_exec_integration_tests.ml |
| codex_cli_round19_manifests.ml | codex_cli_crate_manifests.ml |
| codex_cli_round19_env.ml | codex_cli_env_surface.ml |
| codex_cli_round19_unit_tests.ml | codex_cli_src_unit_tests.ml |
| codex_cli_round19_scan.ml | codex_cli_scan_registry_nested_help.ml |
| codex_cli_round20.ml | codex_cli_adjacent_crates.ml |
| codex_cli_round20_adjacent.ml | codex_cli_adjacent_inventory.ml |
| codex_cli_round20_utils_cli.ml | codex_cli_utils_options.ml |
| codex_cli_round20_legacy_fields.ml | codex_cli_legacy_fields.ml |
| codex_cli_round20_execpolicy.ml | codex_cli_execpolicy_bodies.ml |
| codex_cli_round20_tunnel_auth.ml | codex_cli_websocket_tunnel_auth.ml |
| codex_cli_round20_root.ml | codex_cli_standalone_entries.ml |
| codex_cli_round20_scan.ml | codex_cli_scan_registry_adjacent.ml |
| codex_cli_round21.ml | codex_cli_flattened_groups.ml |
| codex_cli_round21_tui_cli.ml | codex_cli_tui_options.ml |
| codex_cli_round21_startup.ml | codex_cli_startup_config.ml |
| codex_cli_round21_host_launch.ml | codex_cli_code_mode_host_launch.ml |
| codex_cli_round21_root.ml | codex_cli_flattened_root_plan.ml |
| codex_cli_round21_scan.ml | codex_cli_scan_registry_flattened.ml |
| codex_cli_longtail.ml | codex_cli_tls_deflate_sandbox.ml |
| codex_cli_live_exec.ml | codex_cli_pipeline_drivers.ml |
| codex_cli_live_bodies.ml | codex_cli_daemon_helper_bodies.ml |
| codex_cli_live_primitives.ml | codex_cli_codec_hash_primitives.ml |
| codex_cli_logic.ml | codex_cli_subcommand_logic.ml |
| codex_cli_effects.ml | codex_cli_effect_decisions.ml |
| codex_exec_logic.ml | codex_exec_run_logic.ml |

- [x] Adjacent-crate artifact long tail: the five
  non-.rs artifacts inventoried by
  codex_cli_adjacent_inventory but not transcribed --
  exec-server-cli standalone-help insta snapshot
  (137 lines / 4308 bytes, header source /
  assertion_line 338 / expression help, long-option
  inventory), tcp-tunnel README (26 / 2409),
  execpolicy README (99 / 4651, heading + fence
  inventory), execpolicy example policy (78 / 1342,
  8 prefix_rules with decisions and match/not_match
  counts), tcp-tunnel real-ssh.sh (40 / 1521,
  PORTALS_TEST_* env gate + ignored-test invocation)
  -- carried byte-for-byte in
  codex_cli_adjacent_artifacts, cross-checked against
  the inventory line/byte table; snapshot header via
  codex_cli_insta_snapshots.parse_snap.
- [x] Filename-norm standing scan item: registered
  in codex_cli_scan_registry_artifacts (category
  filename-norm, 4 surfaces) and here -- every future
  pass re-checks occx/lib/cli filenames for
  serial/index shapes (roundNN, _rNN, partN, vN,
  precisionNN, liveNN) and non-semantic suffixes
  (longtail, tail, deep, misc, extra, live-star);
  codex_cli_module_rename_registry.filename_is_semantic
  is the predicate over the pinned inventory
  (72 .ml files, all semantic;
  upstream-semantic numeric tokens such as the p521
  curve name are accepted, not flagged as indexes).
- [x] Differential scan list expanded by 14 concrete
  surfaces (278 total in this partition):
  adjacent-artifacts 6, module-rename 4,
  filename-norm 4 (standing).  Registry in code:
  Codex_cli_scan_registry_artifacts.scan_entries_artifacts
  (render_scan_table_artifacts reproduces the table
  below).  Registration only -- no comparison was run
  this pass (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/json.ml
checked -- opencode shapes, no adjacent-artifact
wording, nothing carried verbatim per lion criterion;
no link to ocaml_opencode_lib (copy-style reuse
only).  In-library reuse:
Codex_cli_insta_snapshots.parse_snap,
Codex_cli_adjacent_inventory file table,
Codex_cli_execpolicy_bodies decision vocabulary,
Codex_cli_scan_registry entry type and
Codex_cli_scan_registry_flattened cumulative list.
New-write share: 100% of the new modules (artifact
bytes and rename table are upstream/registry data
copied 1:1).
照抄登记: upstream artifact bytes copied 1:1 into
code (standalone-help snapshot, both READMEs,
example policy, real-ssh script); values stay in
code, not in reports; masking decision deferred per
copy rule.  No credential values involved (env names
only, synthetic fixtures).

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves
(TUI rendering/session, app-server ConfigManager/
AuthManager/browser OAuth, config/provider/cloud
bodies, gRPC code-mode transport, Core launch-settings
consumption), scan/integration/unit replay execution
(differential round, after the hard rule), miniz
compressed-block byte identity at the crate's exact
code-buffer schedule (crate-captured vectors still
needed), Windows/macOS OS-bound effects (named as
plan steps, not executable on Linux x64),
format_env_display upstream body/test divergence
(body transcribed).  Inside the cli partition's own
and adjacent/flattened directories, every inventoried
file now has its body transcribed.  Nothing was run
live (hard rule to 2026-12-24 07:36 CST).

### Differential scan list expansion (registered this pass, not executed)

14 new surfaces in 3 categories (adjacent-artifacts 6,
module-rename 4, filename-norm 4 standing); 278 total
with the earlier registries.  Oracle: codex-cli
0.164.0-alpha.9 captures; upstream source baseline
52baeae.  Registration only -- no comparison was run
this pass (hard rule); the differential loop executes
it after 2026-12-24 07:36 CST.  The filename-norm
category is a standing item: re-checked every round,
not a one-off surface.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| artifact-standalone-help-snap | exec-server-cli standalone --help snapshot body | codex_cli_adjacent_artifacts | format-determined goldens | 137 lines / 4308 bytes, header source+assertion_line+expression | oracle older; mask per scan-registry rules |
| artifact-standalone-help-options | standalone help long-option inventory in body order | codex_cli_adjacent_artifacts | format-determined goldens | listen/remote-transport/exit-on-stdin-close documented | none known |
| artifact-tcp-tunnel-readme | tcp-tunnel/README.md SSH portal transport contract | codex_cli_adjacent_artifacts | format-determined goldens | 26 lines / 2409 bytes verbatim | none known |
| artifact-execpolicy-readme | execpolicy/README.md sections and fences | codex_cli_adjacent_artifacts | format-determined goldens | 99 lines / 4651 bytes, 5 headings, starlark/bash/json fences | none known |
| artifact-execpolicy-example | execpolicy/examples/example.codexpolicy rule inventory | codex_cli_adjacent_artifacts + codex_cli_execpolicy_bodies | format-determined goldens | 8 prefix_rules, forbidden/prompt/allow decisions | example not recommended for actual use (upstream header) |
| artifact-real-ssh-harness | tcp-tunnel/tests/real-ssh.sh env gate + test invocation | codex_cli_adjacent_artifacts | format-determined goldens | PORTALS_TEST_* names, real_ssh_delivery_over_http3 ignored test | opt-in linux harness, not executed (hard rule) |
| rename-mapping-complete | old -> new module table for serial/non-semantic filenames | codex_cli_module_rename_registry | format-determined goldens | 58 renames, targets unique and present in inventory | old names registry data only |
| rename-dune-sync | occx/lib/cli/dune module list after rename | codex_cli_module_rename_registry | format-determined goldens | every renamed target listed, no old module listed | bin/main integrator-owned |
| rename-parse-aliases | codex_cli_parse facade aliases after rename | codex_cli_parse | format-determined goldens | semantic aliases only, no serial alias | none known |
| rename-coverage-sync | COVERAGE.md module references after rename | codex_cli_module_rename_registry | format-determined goldens | references point at semantic module names | historical pass headings retained as provenance |
| filename-norm-inventory | occx/lib/cli .ml/.mli filename inventory, every pass | codex_cli_module_rename_registry | format-determined goldens | all filenames semantic, zero serial/index residue | standing item: re-check every round |
| filename-norm-serial-shapes | roundNN/_rNN/partN/vN/precisionNN/liveNN filename shapes | codex_cli_module_rename_registry | format-determined goldens | predicate rejects every serial shape | standing item: re-check every round |
| filename-norm-nonsemantic-suffixes | longtail/tail/deep/misc/extra/live_* filename suffixes | codex_cli_module_rename_registry | format-determined goldens | predicate rejects every non-semantic suffix | standing item: re-check every round |
| filename-norm-upstream-tokens | upstream-semantic numeric tokens (p521 curve name) | codex_cli_module_rename_registry | format-determined goldens | semantic numeric tokens accepted, not flagged as index | standing item: re-check every round |

## Integration-test bodies / env-display goldens / root wiring plan (2026-12-23, no-network/no-debug)

Minimum compile sanity only (dune build -j 2 --build-dir
~/.cache/occx-cli-bodies/build occx/lib/cli/codex_cli_parse.cma,
ok; TMPDIR under ~/.cache); no tests run, no network,
login/dialogue or oracle differential work.  bin/main
untouched (root wiring is a semantic plan module here,
integrator applies it).

New modules: codex_cli_integration_test_cases.ml
(525 lines), codex_cli_env_display_goldens.ml (119),
codex_cli_root_wiring_plan.ml (198),
codex_cli_scan_registry_integration_cases.ml (172);
wired into dune + codex_cli_parse; filename inventory in
codex_cli_module_rename_registry grown 72 -> 76 .ml files;
every new file <= 2000 lines, STUB markers still 0.

- [x] Integration-test body long tail: the seven
  cli/tests files whose names were inventoried but bodies
  untranscribed -- debug_models (40 upstream lines),
  execpolicy (119), debug_clear_memories (185),
  exec_mcp_shutdown (107, unix), rollout_trace (352),
  statsig_startup (243), app_server_daemon_windows (126,
  windows); 1172 upstream lines total.  Harness argv/env,
  fixtures, mode arms (mcp shutdown 5, statsig 11),
  assertions and cleanup tokens transcribed as data +
  decision functions (statsig endpoint choice executable).
- [x] format_env_display divergence goldens: body vs the
  two divergent upstream test expectations pinned side by
  side (body NAME=***** for every var wins per lion
  policy; test expects first var NAME=<redacted>), plus
  agreeing arms and body-derived precision arms
  (duplicates/order/empty name).  Registered long-tail
  item closed as goldens; replay decides nothing new.
- [x] Root wiring semantic plan: 11 ordered bin/main
  rewiring steps with owners (cli/integrator) and
  blockers, 8 windows/macos platform arms as named plan
  steps, 5 scan-replay stages gated on the hard-rule
  lift.  Plan only -- bin/main actual rewiring remains
  integrator-owned.
- [x] Filename-norm standing re-check: 4 new filenames
  all semantic class names (integration_test_bodies,
  env_display_goldens, root_wiring_plan,
  scan_registry_integration_bodies); inventory 76 .ml,
  zero serial/index/non-semantic residue.
- [x] Differential scan list expanded by 16 concrete
  surfaces (294 total in this partition):
  integration-test-bodies 7, env-display-goldens 3,
  root-wiring-plan 4, filename-norm 2 (standing).
  Registry in code:
  Codex_cli_scan_registry_integration_cases.
  scan_entries_integration_bodies
  (render_scan_table_integration_bodies reproduces the
  table below).  Registration only -- no comparison was
  run this pass (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/json.ml checked --
opencode shapes, no codex harness/env-display/root-plan
wording, nothing carried verbatim per lion criterion;
no link to ocaml_opencode_lib (copy-style reuse only).
In-library reuse: Codex_cli_utils_options.
format_env_display (body under golden test),
Codex_cli_integration_tests inventory,
Codex_cli_bin_main_handoff / root interpreter / exit
router anchors, Codex_cli_scan_registry entry type and
Codex_cli_scan_registry_artifacts cumulative list.
New-write share: 100% of the new modules (fixture bytes
and assertion shapes are upstream data copied 1:1).
照抄登记: upstream fixture/assertion bytes copied 1:1
into code (policy fixture, expected JSON, launcher
protocol facts, statsig mode table, winget layout);
values stay in code, not in reports; masking decision
deferred per copy rule.  No credential values involved:
synthetic fixtures only, Statsig key by env name only.

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves
(TUI rendering/session, app-server ConfigManager/
AuthManager/browser OAuth, config/provider/cloud
bodies, gRPC code-mode transport, Core launch-settings
consumption), scan/integration/unit replay execution
(differential round, after the hard rule; stage order
now planned in codex_cli_root_wiring_plan), miniz
compressed-block byte identity at the crate's exact
code-buffer schedule (crate-captured vectors still
needed), Windows/macOS OS-bound effects (named as
plan steps, not executable on Linux x64).  Inside the
cli partition's own and adjacent/flattened directories,
every inventoried file now has its body transcribed,
including the seven cli/tests body files above.
Nothing was run live (hard rule to 2026-12-24 07:36 CST).

### Differential scan list expansion (registered this pass, not executed)

16 new surfaces in 4 categories (integration-test-bodies
7, env-display-goldens 3, root-wiring-plan 4,
filename-norm 2 standing); 294 total with the earlier
registries.  Oracle: codex-cli 0.164.0-alpha.9 captures;
upstream source baseline 52baeae.  Registration only --
no comparison was run this pass (hard rule); the
differential loop executes it after 2026-12-24 07:36 CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| itest-debug-models | cli/tests/debug_models.rs bundled/default JSON | codex_cli_integration_test_cases | exit code + stdout/stderr separation | 0, stdout JSON with non-empty models array | none known |
| itest-execpolicy-check | cli/tests/execpolicy.rs check JSON + justification | codex_cli_integration_test_cases | format-determined goldens | decision forbidden, matchedRules prefixRuleMatch | none known |
| itest-debug-clear-memories | cli/tests/debug_clear_memories.rs state reset | codex_cli_integration_test_cases | exit code + stdout/stderr separation | 0, stdout contains Cleared memory state; counts 0 | state db absent arm stays absent |
| itest-exec-mcp-shutdown | cli/tests/exec_mcp_shutdown.rs 5 mode arms (unix) | codex_cli_integration_test_cases | exit code + stdout/stderr separation | exit 0/1 per arm, cleanup token drained/done/empty | unix only; synthetic dummy key fixture |
| itest-rollout-trace | cli/tests/rollout_trace.rs recording acceptance | codex_cli_integration_test_cases | exit code + stdout/stderr separation | trace-reduce 0, state.json recording_status pinned | mock responses only, no live network |
| itest-statsig-startup | cli/tests/statsig_startup.rs 11 launch-mode arms | codex_cli_integration_test_cases | exit code + stdout/stderr separation | one statsig POST per arm, endpoint by sign-in/mode | skip gate env name only; key value never transcribed |
| itest-winget-daemon | cli/tests/app_server_daemon_windows.rs WinGet layout | codex_cli_integration_test_cases | exit code + stdout/stderr separation | daemon start/update/reselect, manifests rewritten | windows only, not executable on linux x64 |
| env-display-divergence | utils/cli format_env_display body vs 2 test expectations | codex_cli_env_display_goldens | format-determined goldens | body: NAME=***** for every var; test: first var <redacted> | upstream body/test divergence, body wins (lion) |
| env-display-agreeing | format_env_display empty + sorted pairs | codex_cli_env_display_goldens | format-determined goldens | "-" empty; A=*****, B=***** sorted | none known |
| env-display-precision | format_env_display duplicates/order/empty-name arms | codex_cli_env_display_goldens | format-determined goldens | vars unsorted, duplicates kept, =***** empty name | derived from body, no upstream test |
| root-wiring-steps | bin/main rewiring step order + blockers | codex_cli_root_wiring_plan | format-determined goldens | 11 steps, integrator owns bin/main application | bin/main itself integrator-owned, untouched here |
| root-wiring-platform-arms | windows/macos OS-bound effect arms | codex_cli_root_wiring_plan | format-determined goldens | 8 arms named as plan steps | not executable on linux x64 |
| root-wiring-replay-stages | scan/integration/unit replay execution order | codex_cli_root_wiring_plan | format-determined goldens | 5 stages gated on hard-rule lift | registration only, not executed |
| root-wiring-exit-status | cli/src/exit_status.rs unix/windows mapping | codex_cli_root_wiring_plan + codex_cli_root_exit_router | exit code + stdout/stderr separation | code, else 128+signal, else 1 | windows arm has no signal case |
| filename-norm-new-modules | occx/lib/cli new filenames this pass | codex_cli_module_rename_registry | format-determined goldens | integration_test_bodies/env_display_goldens/root_wiring_plan/scan_registry_integration_bodies all semantic | standing item: re-check every round |
| filename-norm-inventory-grown | occx/lib/cli .ml inventory after this pass | codex_cli_module_rename_registry | format-determined goldens | 76 .ml files, zero serial/index residue | standing item: re-check every round |

## Adjacent-crate test bodies (2026-12-23, no-network/no-debug)

No dune build this pass (coordinator instruction); new
modules parse-checked only (ocamlc -stop-after parsing),
no tests run, no network, login/dialogue or oracle
differential work.  bin/main untouched.

New modules: codex_cli_execpolicy_test_cases.ml
(748 lines), codex_cli_exec_server_standalone_tests.ml
(446), codex_cli_adjacent_unit_test_cases.ml (657),
codex_cli_exec_server_unit_test_cases.ml (651),
codex_cli_scan_registry_adjacent_tests.ml (203); wired
into dune + codex_cli_parse facade aliases; filename
inventory in codex_cli_module_rename_registry grown
76 -> 81 .ml files; every new file <= 2000 lines, STUB
markers still 0.

- [x] execpolicy integration-test bodies:
  execpolicy/tests/basic.rs (1086 upstream lines, 31
  tests) whose names were inventoried but bodies
  untranscribed -- append dedupe contents, network-rule
  domain compilation + wildcard rejection, basic/
  justification/add-prefix evaluations, multi-file
  rules, first-token alias expansion vs tail Alts,
  match/not_match enforcement, strictest-decision
  single/multiple commands, heuristics fallback,
  host_executable declaration errors + last-wins,
  resolution arms (allowlist/empty/no-mapping/exact),
  managed-requirement amendment acceptance tables,
  canonical-matching example fixture verbatim.
- [x] exec-server standalone integration tests:
  exec-server-cli/tests/standalone.rs (261, 3) +
  plugin_reconcile.rs (192, 3) -- registration bearer
  plaintext rejection + before/after desktop sign-in,
  version line, sandbox arms, stdio frame sequence
  (initialize/environment/reconcile -32601/fs/process
  exit arms), reconcile capability by plugins flag,
  inventory auth headers, token rotation vs account
  switch outcomes, Noise connect args shape.
- [x] Adjacent unit-test bodies: websocket-auth
  auth_tests (288, 14), tcp-tunnel ssh (112, 3) /
  transport (367, 6) / http2 (282, 4) / websocket
  (299, 5) peer cases, utils/cli shared_options (30, 2)
  + override_usage (87, 4), execpolicy
  sandbox_migration_tests (58, 1) -- guard substrings,
  JWT arms, CONNECT authority/headers, QUIC/H2/WS
  fallback outcomes, payload shapes, ignored real-ssh
  env gate, worktree merge, masked override keys +
  migration hints verbatim, banned-rule strip rule.
- [x] exec-server-cli unit-test bodies: config_tests
  (198, 9), exec_server_args_tests (380, 11),
  exec_server_auth_tests (658, 12),
  exec_server_credential_tests (215, 5),
  exec_server_telemetry_tests (33, 1) -- reconcile
  config arms, api-key host rules, stdin account claim,
  clap ErrorKind table + validation wording, credential
  pipe lifecycle/latch/EOF/expiry/schema rows, auth
  disk rotation + identity guards, concurrent-rotation
  and cancelled-caller self-exec arms, SigV4 signing
  preservation, parent-disconnect shutdown.
- [x] Filename-norm standing re-check: 5 new filenames
  all semantic class names (execpolicy_test_cases,
  exec_server_standalone_tests,
  adjacent_unit_test_cases,
  exec_server_unit_test_cases,
  scan_registry_adjacent_tests); inventory 81 .ml,
  zero serial/index/non-semantic residue.
- [x] Differential scan list expanded by 22 concrete
  surfaces (316 total in this partition):
  execpolicy-test-bodies 5,
  exec-server-standalone-tests 4,
  adjacent-unit-test-bodies 5,
  exec-server-unit-test-bodies 6, filename-norm 2
  (standing).  Registry in code:
  Codex_cli_scan_registry_adjacent_tests.
  scan_entries_adjacent_tests
  (render_scan_table_adjacent_tests reproduces the
  table below).  Registration only, verdict not-run --
  no comparison was run this pass (hard rule).

Reuse this pass: ococ lib/cli.ml, lib/json.ml,
auth_login.ml and sqrequest/ checked -- opencode/Bun
shapes, no codex execpolicy/executor/tunnel test
wording, nothing carried verbatim per lion criterion;
no link to ocaml_opencode_lib (copy-style reuse only).
In-library reuse: Codex_cli_adjacent_inventory test-name
tables, Codex_cli_execpolicy_bodies decision vocabulary,
Codex_cli_websocket_tunnel_auth decision tables,
Codex_cli_utils_options override semantics,
Codex_cli_scan_registry entry type and
Codex_cli_scan_registry_integration_cases cumulative
list.  New-write share: 100% of the new modules
(fixture bytes and assertion shapes are upstream data
copied 1:1).
照抄登记: upstream fixture/assertion bytes copied 1:1
into code (policy fixtures, canonical-matching
examples, mock expectations, header names, hint
strings, synthetic fixture tokens/keys); values stay
in code, not in reports; masking decision deferred
per copy rule.  No real credential values involved:
synthetic fixtures only, env names only for the
real-ssh gate.

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves
(TUI rendering/session, app-server ConfigManager/
AuthManager/browser OAuth, config/provider/cloud
bodies, gRPC code-mode transport, Core launch-settings
consumption, execpolicy rule-matching engine,
executor/relay transports), scan/integration/unit
replay execution (differential round, after the hard
rule), miniz compressed-block byte identity at the
crate's exact code-buffer schedule (crate-captured
vectors still needed), Windows/macOS OS-bound effects
(named as plan steps, not executable on Linux x64).
Inside the cli partition's own, adjacent and flattened
directories, every inventoried file now has its body
transcribed, including the adjacent-crate test files
above.  Nothing was run live (hard rule to 2026-12-24
07:36 CST).

### Differential scan list expansion (registered this pass, not executed)

22 new surfaces in 5 categories (execpolicy-test-bodies
5, exec-server-standalone-tests 4,
adjacent-unit-test-bodies 5,
exec-server-unit-test-bodies 6, filename-norm 2
standing); 316 total with the earlier registries.
Oracle: codex-cli 0.164.0-alpha.9 captures; upstream
source baseline 52baeae.  Registration only, verdict
not-run -- no comparison was run this pass (hard rule);
the differential loop executes it after 2026-12-24
07:36 CST.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| execpolicy-basic-evaluations | execpolicy/tests/basic.rs check evaluations + justifications | codex_cli_execpolicy_test_cases | format-determined goldens | 31 tests, strictest decision, heuristics fallback | none known |
| execpolicy-network-domains | network_rule compile to allowed/denied domain lists | codex_cli_execpolicy_test_cases | format-determined goldens | allow/deny lists in source order, prompt excluded | none known |
| execpolicy-alias-expansion | first-token alias expansion vs tail Alts tokens | codex_cli_execpolicy_test_cases | format-determined goldens | one rule per first alias, no cartesian tail | none known |
| execpolicy-host-resolution | host_executable declaration + resolution arms | codex_cli_execpolicy_test_cases | format-determined goldens | allowlist/empty/no-mapping/exact-match outcomes | windows .exe arm not executable on linux x64 |
| execpolicy-canonical-matching | canonical_matching examples + managed amendment rows | codex_cli_execpolicy_test_cases | format-determined goldens | case-fold examples, amendment acceptance table | none known |
| exec-server-registration-bearer | exec-server-cli/tests/standalone.rs registration arms | codex_cli_exec_server_standalone_tests | exit code + stdout/stderr separation | plaintext registry rejected; stdin bearer used before/after sign-in | mock registry only, no live network |
| exec-server-stdio-helpers | standalone initialize/environment/reconcile/fs/process frames | codex_cli_exec_server_standalone_tests | exit code + stdout/stderr separation | version line, -32601 reconcile, exit 7 unsandboxed / 0 sandboxed | sandbox arm needs system bubblewrap |
| exec-server-plugin-reconcile | exec-server-cli/tests/plugin_reconcile.rs capability + login | codex_cli_exec_server_standalone_tests | exit code + stdout/stderr separation | capability by plugins flag, inventory auth headers | mock service only, no live network |
| exec-server-account-switch | token rotation accepted, account switch rejected | codex_cli_exec_server_standalone_tests | exit code + stdout/stderr separation | Disconnected or Server wording, one service request | none known |
| websocket-auth-unit-cases | websocket-auth/src/auth_tests.rs args + JWT arms | codex_cli_adjacent_unit_test_cases | format-determined goldens | 14 tests, guard substrings, 401 outcomes | synthetic fixture tokens only |
| tcp-tunnel-ssh-unit-cases | tcp-tunnel/src/ssh_tests.rs routing + credential isolation | codex_cli_adjacent_unit_test_cases | format-determined goldens | CONNECT authority/headers, validation before credentials | none known |
| tcp-tunnel-peer-cases | tcp-tunnel transport/http2/websocket peer cases | codex_cli_adjacent_unit_test_cases | exit code + stdout/stderr separation | QUIC preference, H2 fallback, WS fallback, rejection terminal | real-ssh case ignored upstream, env-gated |
| utils-cli-unit-cases | utils/cli shared-options + override-usage tests | codex_cli_adjacent_unit_test_cases | format-determined goldens | worktree merge, masked keys, migration hints verbatim | none known |
| execpolicy-migration-unit-case | execpolicy sandbox_migration_tests.rs banned allow rules | codex_cli_adjacent_unit_test_cases | format-determined goldens | case-insensitive strip once, marker v1, rerun no-op | none known |
| exec-server-config-unit-cases | exec-server-cli config_tests.rs reconcile + host rules | codex_cli_exec_server_unit_test_cases | format-determined goldens | project layer ignored, assertion modes, api-key hosts | none known |
| exec-server-args-unit-cases | exec-server-cli exec_server_args_tests.rs parse/validate rows | codex_cli_exec_server_unit_test_cases | exit code + stdout/stderr separation | clap ErrorKind table, validation wording verbatim | standalone help snapshot in adjacent artifacts |
| exec-server-credential-unit-cases | exec-server-cli credential pipe lifecycle + latch rows | codex_cli_exec_server_unit_test_cases | format-determined goldens | rotation, malformed latch, EOF, expiry, schema rejects | synthetic fixture tokens only |
| exec-server-auth-rotation-cases | exec-server-cli auth disk rotation + identity guards | codex_cli_exec_server_unit_test_cases | format-determined goldens | account/user/plan/agent-identity rejection arms | synthetic fixture tokens only |
| exec-server-auth-concurrency-cases | concurrent rotation + cancelled-caller refresh arms | codex_cli_exec_server_unit_test_cases | exit code + stdout/stderr separation | self-exec modes, mock whoami/refresh, stored outcomes | mock endpoints only, no live network |
| exec-server-sigv4-unit-cases | SigV4 signing preservation + error arms, telemetry shutdown | codex_cli_exec_server_unit_test_cases | format-determined goldens | payload/metadata preserved, scope shape, parent disconnect | synthetic fixture keys only |
| filename-norm-adjacent-test-modules | occx/lib/cli new filenames this pass | codex_cli_module_rename_registry | format-determined goldens | execpolicy_test_cases/exec_server_standalone_tests/adjacent_unit_test_cases/exec_server_unit_test_cases/scan_registry_adjacent_tests all semantic | standing item: re-check every round |
| filename-norm-inventory-adjacent-tests | occx/lib/cli .ml inventory after this pass | codex_cli_module_rename_registry | format-determined goldens | 81 .ml files, zero serial/index residue | standing item: re-check every round |

## Probe plans / thread resolution / sandbox launch / foreground (2026-12-23, no-network/no-debug)

No dune build this pass (coordinator instruction); new
modules parse-checked only (ocamlc -stop-after parsing),
no tests run, no network, login/dialogue or oracle
differential work.  bin/main untouched.

Census: function-name sweep over cli/exec/arg0 +
utils/cli/websocket-auth/exec-server-cli/tcp-tunnel/
execpolicy against occx/lib/cli found 478 upstream fn
names with no same-name counterpart; most are test
helpers or bodies already transcribed under decision
names (doctor output summaries, remote-control human
wording).  The genuinely untranscribed semantic bodies
below were transcribed this pass.  Semantic-untranscribed
vs live/differential stays split: everything here is
transcription; replay remains differential-round work.

New modules: codex_cli_doctor_probe_plans.ml (900 lines),
codex_cli_exec_thread_resolution.ml (750),
codex_cli_debug_sandbox_launch.ml (608),
codex_cli_remote_control_foreground.ml (424),
codex_cli_scan_registry_probe_bodies.ml (204); wired
into dune + codex_cli_parse facade aliases; filename
inventory in codex_cli_module_rename_registry grown
81 -> 86 .ml files; every new file <= 2000 lines, STUB
markers still 0.

- [x] Doctor probe plans (cli/src/doctor.rs): auth-mode
  naming, stored-auth mode precedence + 8 issue arms,
  provider reachability mode/plan construction (incl.
  default plan, Azure/Bedrock route-probe skip, raw
  query-param URL joining), route-probe outcome +
  issue rows, HEAD/GET probe fallback wording, DNS
  family details, rollout-stats collection latch/
  averages, stdio command resolution (PATH/PATHEXT),
  path/env detail lines, codex PATH dedupe, locale
  selection, console-mode detail, color gate, env tables.
- [x] Exec thread resolution (exec/src/lib.rs): thread
  start/resume params, inherited permissions (explicit-
  ness from overrides + launch layers, downgrade
  re-resolve), launch_value shadowing, config overrides,
  sandbox-mode-from-profile, session-configured
  projections, review target, turn-completed backfill
  (paginated merge/cursor errors, legacy warn arm),
  resume --last/named resolution state machines, source
  kinds, stderr log filter, unused-checkout wording.
- [x] Debug-sandbox launch (cli/src/debug_sandbox.rs):
  seatbelt/linux/windows entries, managed-requirements
  mode, sandbox-state application, credential-rule
  silent-exit/conflict arms, statsig gating, profile
  adjustment (external-to-read-only, disable-network
  rejection), transparent-TCP/backend matrix, network/
  credential proxy gating, sandbox exe choice, transform
  request, child spawn plan, wait/denial order, windows
  session request, two-pass legacy read-only config load.
- [x] Remote-control foreground (cli/src/
  remote_control_cmd.rs): run dispatch, daemon
  eligibility disqualifiers, daemon-start fallbacks,
  progress suppression, foreground socket/runtime setup,
  stop-signal and startup/wait races with followups,
  abort plan, start JSON shape + check points.  Human
  wording already transcribed earlier, not repeated.
- [x] Filename-norm standing re-check: 5 new filenames
  all semantic class names; inventory 86 .ml, zero
  serial/index/non-semantic residue.
- [x] Differential scan list expanded by 24 concrete
  surfaces (340 total in this partition):
  doctor-probe-plans 6, exec-thread-resolution 6,
  debug-sandbox-launch 5, remote-control-foreground 5,
  filename-norm 2 (standing).  Registry in code:
  Codex_cli_scan_registry_probe_bodies.
  scan_entries_probe_bodies (render_scan_table_probe_
  bodies reproduces the table below).  Registration
  only, verdict not-run -- no comparison was run.

Reuse this pass: ococ lib/cli.ml, lib/json.ml checked --
opencode shapes, no codex doctor/exec/sandbox/remote
wording, nothing carried verbatim per lion criterion;
no link to ocaml_opencode_lib (copy-style reuse only).
In-library reuse: Codex_doctor check vocabulary,
Codex_exec_run_logic run loop, Codex_cli_root_exit_router,
Codex_cli_daemon_helper_bodies, Codex_cli_scan_registry
entry type + adjacent-tests cumulative list.  New-write
share: 100% of the new modules.
照抄登记: upstream wording/constants copied 1:1 into
code (env-var names, probe/issue/remedy strings, error
wording, timeouts, socket names); values stay in code,
not in reports; masking decision deferred per copy
rule.  No credential values involved: env names and
presence shapes only.

Remaining long tail: bin/main actual rewiring +
integrator (non-cli-owned) arm bodies themselves (TUI
rendering/session, app-server ConfigManager/AuthManager/
browser OAuth, config/provider/cloud bodies, gRPC
code-mode transport, Core launch-settings consumption,
execpolicy rule-matching engine, executor/relay
transports, sandbox transform + credential-file prepare
internals, daemon lifecycle internals), scan/integration/
unit replay execution (differential round), miniz
compressed-block byte identity at the crate's exact
code-buffer schedule, Windows/macOS OS-bound effects
(named arms, not executable on Linux x64).  Inside the
cli partition's own/adjacent/flattened directories the
function-name census residue is now test helpers and
already-transcribed-under-decision-names bodies.
Nothing was run live (hard rule to 2026-12-24 07:36 CST).

### Differential scan list expansion (registered this pass, not executed)

24 new surfaces in 5 categories (doctor-probe-plans 6,
exec-thread-resolution 6, debug-sandbox-launch 5,
remote-control-foreground 5, filename-norm 2 standing);
340 total with the earlier registries.  Oracle:
codex-cli 0.164.0-alpha.9 captures; upstream source
baseline 52baeae.  Registration only, verdict not-run.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| doctor-reachability-plan | cli/src/doctor.rs provider_reachability_plan_from_parts | codex_cli_doctor_probe_plans | format-determined goldens | api-key/chatgpt/not-required endpoint shapes, route probe | none known |
| doctor-reachability-mode | cli/src/doctor.rs provider_auth_reachability_mode_from_auth | codex_cli_doctor_probe_plans | format-determined goldens | env/stored-auth precedence arms | none known |
| doctor-stored-auth-issues | cli/src/doctor.rs stored_auth_issues | codex_cli_doctor_probe_plans | format-determined goldens | 8 auth-mode issue arms verbatim | none known |
| doctor-route-probe-outcome | cli/src/doctor.rs provider_route_probe_url + outcome | codex_cli_doctor_probe_plans | format-determined goldens | 2xx/401/403 ok, 404 fail, else warning; issue rows | none known |
| doctor-probe-fallbacks | cli/src/doctor.rs mcp/http probe + dns family details | codex_cli_doctor_probe_plans | format-determined goldens | HEAD then GET, combined error; DNS counts/first family | mock endpoints only, no live network |
| doctor-rollout-stats-stdio | cli/src/doctor.rs rollout stats + stdio_command_resolves | codex_cli_doctor_probe_plans | format-determined goldens | scan latch/averages; PATH/PATHEXT resolution arms | windows PATHEXT arm not executable on linux x64 |
| exec-thread-start-params | exec/src/lib.rs thread_start_params_from_config | codex_cli_exec_thread_resolution | format-determined goldens | permissions suppress sandbox; daybreak/history gates | none known |
| exec-inherited-permissions | exec/src/lib.rs inherited_thread_permissions | codex_cli_exec_thread_resolution | format-determined goldens | explicitness from overrides+launch layers, downgrade re-resolve | none known |
| exec-thread-resume-params | exec/src/lib.rs thread_resume_params_from_config | codex_cli_exec_thread_resolution | format-determined goldens | cwd/sandbox/permissions explicit-only, exclude_turns | none known |
| exec-resume-last-resolution | exec/src/lib.rs resolve_resume_thread_id --last arm | codex_cli_exec_thread_resolution | format-determined goldens | state-db then rollout scan, meta-id and cwd gates | none known |
| exec-resume-named-resolution | exec/src/lib.rs resolve_resume_thread_id named arm | codex_cli_exec_thread_resolution | format-determined goldens | uuid, exact title, rollout name, search paging order | none known |
| exec-turn-backfill | exec/src/lib.rs maybe_backfill_turn_completed_items | codex_cli_exec_thread_resolution | format-determined goldens | paginated merge/cursor errors, legacy warn-only arm | none known |
| sandbox-launch-entries | cli/src/debug_sandbox.rs seatbelt/linux/windows entries | codex_cli_debug_sandbox_launch | exit code + stdout/stderr separation | platform rejection wording, piped/log-denials arms | seatbelt/windows arms not executable on linux x64 |
| sandbox-launch-profile | cli/src/debug_sandbox.rs start_command_under_sandbox profile | codex_cli_debug_sandbox_launch | format-determined goldens | external-to-read-only, disable-network rejection, rebuild | none known |
| sandbox-launch-backend | cli/src/debug_sandbox.rs backend + transparent-tcp selection | codex_cli_debug_sandbox_launch | format-determined goldens | enforcement x type matrix, proxy requirement errors | windows session arm not executable on linux x64 |
| sandbox-launch-credentials | cli/src/debug_sandbox.rs credential rules + proxy gating | codex_cli_debug_sandbox_launch | exit code + stdout/stderr separation | silent exit 1 arms, duplicate/conflict errors | linux only |
| sandbox-launch-config | cli/src/debug_sandbox.rs load/build config two-pass | codex_cli_debug_sandbox_launch | format-determined goldens | legacy read-only rebuild, managed-requirements mode | none known |
| remote-control-dispatch | cli/src/remote_control_cmd.rs run dispatch | codex_cli_remote_control_foreground | exit code + stdout/stderr separation | bare/start/stop/pair arms, no-daemon rejection | none known |
| remote-control-daemon-eligible | cli/src/remote_control_cmd.rs daemon_eligible | codex_cli_remote_control_foreground | format-determined goldens | overrides/workload/exec-url/elevated/drvfs disqualifiers | windows elevated arm not executable on linux x64 |
| remote-control-foreground-setup | cli/src/remote_control_cmd.rs foreground socket/runtime | codex_cli_remote_control_foreground | format-determined goldens | codex-rc- tempdir vs windows pid socket, runtime options | windows socket arm not executable on linux x64 |
| remote-control-startup-race | cli/src/remote_control_cmd.rs startup/wait races | codex_cli_remote_control_foreground | exit code + stdout/stderr separation | ready/stopped/failed/exited followups, abort plan | none known |
| remote-control-json-shapes | cli/src/remote_control_cmd.rs start JSON output | codex_cli_remote_control_foreground | format-determined goldens | camelCase fields, daemon field skip rule, check points | none known |
| filename-norm-probe-body-modules | occx/lib/cli new filenames this pass | codex_cli_module_rename_registry | format-determined goldens | doctor_probe_plans/exec_thread_resolution/debug_sandbox_launch/remote_control_foreground/scan_registry_probe_bodies all semantic | standing item: re-check every round |
| filename-norm-inventory-probe-bodies | occx/lib/cli .ml inventory after this pass | codex_cli_module_rename_registry | format-determined goldens | 86 .ml files, zero serial/index residue | standing item: re-check every round |

## Census recheck + residual semantics (2026-12-23, transcription/census only)

No dune build this pass (coordinator instruction); new
modules parse-checked only (ocamlc -stop-after parsing),
no tests run, no network, login/dialogue or oracle
differential work.  bin/main untouched.

Census method: file census over upstream 52baeae
owning codex-rs/{cli,exec,arg0} and adjacent
codex-rs/{utils/cli,websocket-auth,exec-server-cli,
tcp-tunnel,execpolicy}; function census = every
`fn <name>` occurrence checked for a same-name
identifier in occx/lib/cli/*.ml.  Name census only:
missing name != untranscribed (test helper /
integrator / live / platform / decision-name), present
name != byte-verified; differential replay verifies.

- Owning: 166 .rs files, 68,043 lines, 1,890 fn
  occurrences / 1,762 unique, 389 missing occurrences
  / 371 unique after this pass (420 before).
- Adjacent: 50 .rs files, 10,430 lines, 341 fn
  occurrences / 321 unique, 57 missing / 54 unique
  after this pass (72 before).
- Total: 216 files, 78,473 lines, 2,231 occurrences /
  2,076 unique, 446 missing / 425 unique; residual
  module cleared 46 exact-name occurrences.
- File level: 216/216 .rs files named in code or this
  file, 0 unmentioned; artifacts 28 .snap + 8
  Cargo.toml + 2 README.md registered earlier;
  flattened startup_config 313 / code_mode_host 83 /
  plugin_mcp_launch 140 / tui cli 175 lines (earlier).
- Classification of the 446 remaining missing-name
  occurrences (file-level triage, exactly one class
  each, none unclassified): test-file helper/case 112
  (35 files), bin/main integrator 21 (2 files:
  cli/src/main.rs 20, exec/src/main.rs 1), platform
  OS 62 (12 files), live/integrator/engine 206 (35
  files), decision-name transcribed 45 (12 files).
  Registry in code: Codex_cli_census_recheck.

New modules: codex_cli_residual_semantics.ml (910
lines), codex_cli_census_recheck.ml (231),
codex_cli_scan_registry_census.ml (160); wired into
dune + codex_cli_parse facade aliases; filename
inventory in codex_cli_module_rename_registry grown
86 -> 89 .ml files; every new file <= 2000 lines,
STUB markers still 0.

- [x] Residual pure semantics under exact upstream
  names: logs_client levels_upper/build_filter/
  to_log_query/heuristic_formatting; doctor title
  terminal_title_item_id/activity_enabled/
  project_title_selected/project_title_candidate/
  terminal_title_check + color_output_summary/
  average_bytes; state_db_recovery is_locked/print_*
  guidance lines; migrate_rollouts format_elapsed/
  print_outcome; plugin_cmd path_ends_with; desktop
  mac codex_app_search_dirs/candidate_applications_
  dirs/user_applications_dir/parse_hdiutil_attach_
  mount_point; exec approval_warning + mcp_log_filter
  event_enabled/record_debug; conversation_options
  memory_preference/apply_local_value/apply_new_
  conversation_options/apply_conversation_options;
  launch_flags apply_prompt_options/apply_launch_
  flags; utils/cli sanitize_borrowed/localize_config_
  arg/is_local_dev_build/log_dir_requested; websocket-
  auth status_code/audience_matches/validate_signed_
  bearer_secret/read_trimmed_secret/hex_nibble;
  execpolicy parse_network_rule_decision/parse_
  examples/parse_example/parse_string_example/parse_
  list_example/attach_validation_location.
- [x] Filename-norm standing re-check: 3 new filenames
  all semantic class names (residual_semantics,
  census_recheck, scan_registry_census); inventory
  89 .ml, zero serial/index/non-semantic residue.
- [x] Differential scan list expanded by 16 concrete
  surfaces (356 total in this partition):
  census-recheck 4, residual-semantics 6,
  residual-classification 4, filename-norm 2
  (standing).  Registry in code:
  Codex_cli_scan_registry_census.scan_entries_census
  (render_scan_table_census reproduces the table
  below).  Registration only, verdict not-run.

Reuse this pass: ococ lib/cli.ml, lib/json.ml checked
-- opencode shapes, nothing carried verbatim per lion
criterion; no link to ocaml_opencode_lib (copy-style
reuse only).  In-library reuse: Codex_doctor title
body, Codex_cli_utils_options sanitize/conversation-
flag/override-usage, Codex_cli_subcommand_logic
sqlite lock predicate, Codex_cli_scan_registry entry
type + probe-bodies cumulative list.  New-write share:
100% of the new modules.
照抄登记: upstream wording/constants copied 1:1 into
code (warning/guidance/error strings, level sets,
env/flag names, secret-length bound); values stay in
code, not in reports; masking decision deferred per
copy rule.  No credential values involved: env names
and synthetic shapes only.

Clearing statement, precisely scoped: no uninventoried
file and no unclassified missing function name inside
owning+adjacent directories; the pure semantic residue
found was transcribed.  Remaining, classified not
cleared: bin/main rewiring (integrator), live
effectful bodies (integrator/other tracks), platform
OS effects (cfg-bound, not executable on Linux x64),
differential replay of all 356 registered surfaces
(not-run).  Nothing was run live.

### Differential scan list expansion (registered this pass, not executed)

16 new surfaces in 4 categories (census-recheck 4,
residual-semantics 6, residual-classification 4,
filename-norm 2 standing); 356 total with the earlier
registries.  Oracle: codex-cli 0.164.0-alpha.9
captures; upstream source baseline 52baeae.
Registration only, verdict not-run.

| surface | upstream | occx module | method | exit/streams | known deviation |
|---|---|---|---|---|---|
| census-owning-files | codex-rs/{cli,exec,arg0} file census | codex_cli_census_recheck | format-determined goldens | 166 .rs files, 68043 lines, 0 unmentioned | name census only, not semantic proof |
| census-adjacent-files | codex-rs/{utils/cli,websocket-auth,exec-server-cli,tcp-tunnel,execpolicy} file census | codex_cli_census_recheck | format-determined goldens | 50 .rs files, 10430 lines, 0 unmentioned | name census only, not semantic proof |
| census-function-names | owning+adjacent fn-name census vs occx/lib/cli identifiers | codex_cli_census_recheck | format-determined goldens | 2231 occurrences, 446 missing-name occurrences classified | present name is not byte-verified |
| census-artifacts | owning+adjacent .snap/Cargo.toml/README census | codex_cli_census_recheck | format-determined goldens | 28 snap, 8 manifests, 2 readmes registered earlier | none known |
| residual-logs-filter | cli/src/bin/logs_client.rs levels_upper/build_filter/to_log_query/heuristic_formatting | codex_cli_residual_semantics | format-determined goldens | level sets, empty-filter drop, query shape, patch line styles | sqlite tail loop integrator wiring |
| residual-doctor-title-color | cli/src/doctor/title.rs + doctor.rs color_output_summary/average_bytes | codex_cli_residual_semantics | format-determined goldens | title aliases/activity/project candidate, colour disabled reasons | none known |
| residual-state-db-migrate | cli/src/state_db_recovery.rs + migrate_rollouts.rs format_elapsed/print_outcome | codex_cli_residual_semantics | exit code + stdout/stderr separation | stderr guidance lines, elapsed shape, tab outcome line | integrator prints the lines |
| residual-exec-warnings-filter | exec/src/approval_warning.rs + mcp_log_filter.rs | codex_cli_residual_semantics | exit code + stdout/stderr separation | human-approval warning arms, redundant worker failure drop | none known |
| residual-conversation-launch | exec/src/conversation_options.rs + launch_flags.rs apply decisions | codex_cli_residual_semantics | format-determined goldens | memory preference, local-value guards, prompt/launch flag errors verbatim | none known |
| residual-adjacent-pure | utils/cli sanitize_borrowed/localize_config_arg/server_startup, websocket-auth audience/hex/secret, execpolicy example parsing | codex_cli_residual_semantics | format-determined goldens | sanitize, scope localisation, audience/hex/secret errors, example tokens | starlark engine integrator/other-track |
| classify-bin-main-integrator | cli/src/main.rs + exec/src/main.rs missing names | codex_cli_census_recheck | format-determined goldens | 21 occurrences, integrator rewires bin/main | bin/main untouched in this partition |
| classify-live-integrator | login/oauth/marketplace/plugin/daemon/tunnel/exec-server/doctor-probe bodies | codex_cli_census_recheck | exit code + stdout/stderr separation | 206 occurrences behind transcribed decision layers | live bodies integrator/other-track, not run |
| classify-platform-os | desktop/seatbelt/windows/macos/pid-tracker/sandbox arms | codex_cli_census_recheck | exit code + stdout/stderr separation | 62 occurrences as named cfg arms | not executable on linux x64 |
| classify-test-and-decision | test helpers/cases + decision-name doctor summaries | codex_cli_census_recheck | format-determined goldens | 112 test-file + 45 decision-name occurrences | replay verifies wording |
| filename-norm-census-modules | occx/lib/cli new filenames this pass | codex_cli_module_rename_registry | format-determined goldens | residual_semantics/census_recheck/scan_registry_census all semantic | standing item: re-check every round |
| filename-norm-inventory-census | occx/lib/cli .ml inventory after this pass | codex_cli_module_rename_registry | format-determined goldens | 89 .ml files, zero serial/index residue | standing item: re-check every round |

## Differential fix round 1 (2026-12-24, T3 cli)

Help/error rendering in codex_clap.ml now models clap
display_order interleaving of propagated globals
(-c/--enable/--disable) with own args, two-column short
help (40% rule), first-paragraph short help, COLUMNS
width, help_heading groups, Possible-values long-help
expansion, full vs smart usage, conflict subject order,
similar-value tips, help-help page, multiple-times and
NonEmptyString error shapes.  Spec carries per-command
display_order where flatten structure requires it
(exec/tui resume/fork/review, mcp-add, plugin-list,
exec-server, app-server startup, debug-models,
migrate-rollouts) and trailing local -c for
archive/delete/queue.

New module codex_cli_subcommand_driver.ml (90th .ml in
this partition, semantic name, under the 2000-line cap):
cli-owned subcommand arms (sandbox uninstall, update
refusals, login status, logout, features, execpolicy
check file reading) plus the exec startup sequencing
plan, with other-track state behind effects callbacks.
main_driver default re_execute runs it; bin/main wiring
is the coordinator's (see verdict file fix-round
section for the arm list and remaining gaps:
completion global insertion order, apply_patch argv0
helper body, guard/driver wiring in bin/main).

## Differential fix round 3 (2026-12-24, T3 cli)

Pass-4 acceptance of the root wiring (guards/effects/exec
startup) against oracle 0.164.0-alpha.9, plus cli-side
residual fixes.  Full evidence and verdict deltas in
DIFFERENTIAL_SCAN_VERDICTS.md (fix round 3 section): cli
true differences 143 -> 122 net (17 to 一致, 6 to 版本漂移,
2 new true findings), help tree 107/150 pages drift-only.

Modules touched: codex_clap (long-help period rule, short-
help layout threshold, after_help wrap, help-descend globals,
requires closure + aggregated missing-required, group
requirement display, ClientInfo serde columns, version
display name), codex_cli_spec (exec global shared args +
hidden worktree shadows, remote-control --json order,
sandbox uninstall after_help, pid-namespace FromStr,
resume/fork --version), codex_cli_dispatch (per-arm -c
override wording table), codex_cli_subcommand_driver
(remote-reject names/acceptance, guard order, root tty
guard, plugin/marketplace json empty shapes, session
force/UUID/queue validation, --remote session connect
probe, remote-control stop json shape),
codex_cli_main_driver (-c style table, version name),
codex_cli_selftest (regression checks for the above).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream clap/serde/session-command
behaviour verified byte-wise against the oracle and, where
the oracle is older, against source 52baeae per CONTRACT
section 7 (drift registered, spec not rolled back).

## Differential fix round 4 (2026-12-24, T3 cli)

Pass-5 acceptance + cli-side residual fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 4 section): cli true differences 122 -> 109 net
(11 to 一致, 4 to 版本漂移, 2 new true findings).

Modules touched: codex_completion (values-before-flags
partition, mut_arg reinsertion table, powershell
ParameterValue, zsh declared-direction exclusions),
codex_clap (code-mode-host raw error), codex_cli_spec
(app-server cloud-skills/code-mode declaration order),
codex_cli_subcommand_driver (app-server proxy relay arm,
default doctor effect runs the assembly),
codex_cli_doctor_assembly (new, 91st .ml: full 21-check
doctor report assembly with local + classified network
probes, --network-only subset), codex_cli_parse facade +
dune wiring, codex_cli_module_rename_registry + scan
registry count strings (inventory 91), codex_cli_selftest
(round-4 regression checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream clap_complete generator ordering,
app_server_proxy relay, RedactedHostUrlParser raw errors and
doctor build_report assembly, verified byte-wise against the
oracle and, where the oracle is older, against source
52baeae per CONTRACT section 7 (drift registered, spec not
rolled back).  Doctor assembly network probes connect only
to the proxy env endpoint or the provider host on 443 with a
bounded timeout and never echo proxy values.

## Differential fix round 5 (2026-12-24, T3 cli)

Pass-6 acceptance + cli-side residual fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 5 section): cli true differences 109 -> 52 net
(58 help entries to 版本漂移 on re-measurement, 3 to 一致,
4 new true findings, 3 new 一致 findings; registered 379).

Modules touched: codex_cli_doctor_assembly (DNS family-count
detail via getaddrinfo, per-check durationMs timing,
--network-only order), codex_clap (smart usage: optional
positionals, unknown-flag present+suggested, unexpected-value,
missing-required aggregation), codex_cli_spec
(responses-api-proxy GitHub OIDC args),
codex_cli_subcommand_driver (top-level review startup),
codex_cli_codec_hash_primitives (SHA-256 K[37]),
codex_cli_cipher_hash_primitives (bn_of_int multi-byte),
codex_cli_bundle_update (daemon/marketplace JSON quoting),
codex_cli_tls_record_protection (sha512 golden tail),
codex_cli_integration_tests (line inventory constant),
codex_cli_deflate_optimal_parse (match-search early exit),
codex_cli_selftest (blake3 vector, store fixture, round-5
checks; 398 checks, 0 failures).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream doctor.rs/clap/responses-api-proxy
behaviour verified against the oracle and, where the oracle
is older, against source 52baeae per CONTRACT section 7.

## ococ overlap candidates (registered 2026-12-24, not replaced)

Per the new phase rule (differential convergence first, then
ococ overlap scan with re-acceptance after any swap), this
section only registers candidates.  Nothing below has been
replaced; the summary table occx/OCOC-OVERLAP.md is
coordinator-maintained.  Strength = how directly the ococ
implementation covers the same primitive; every swap still
needs the codex wording/format layer kept cli-side and a
pass re-run.

| occx cli module / area | ococ counterpart | overlap |
|---|---|---|
| codex_cli_codec_hash_primitives (SHA-256, BLAKE3, CRC32, deflate/inflate, gzip/zlib, tar sizes, bignum) | lib/provider_bedrock.ml (sha256/hmac), lib/media_lowering.ml (sha512/384), sqrequest/sqrequest.ml (gzip/deflate), lib/platform.ml | strong for sha256/hmac; deflate/gzip framing in sqrequest; BLAKE3/tar no direct ococ body found |
| codex_cli_cipher_hash_primitives + codex_cli_ecc_key_exchange + codex_cli_ecdsa_p521 (SHA-512, AES-GCM, ChaCha20-Poly1305, X25519, ECDSA, Ed25519, HKDF) | lib/x25519.ml, sqrequest/bear_chacha.ml, lib/push_crypto.ml (HKDF-SHA256, AES-256-GCM), sqrequest/bear_tls_server.ml (sha512, ed25519), lib/media_lowering.ml (sha512/384) | strong: x25519/chacha/hkdf/sha512 verified bodies exist |
| codex_cli_tls_* (handshake chain, record protection, post-handshake, deflate/sandbox) | sqrequest/sq_tls.ml, sqrequest/bear_tls_server.ml, sqrequest/sq_dns.ml | strong for TLS client record/handshake primitives; codex rustls wording stays cli-side |
| codex_cli_websocket_tunnel_auth + tunnel/proxy arms | lib/websocket.ml, lib/responses_ws.ml, lib/proxy_flag.ml, lib/network_guard.ml, sqrequest/sq_dns.ml | medium: ws framing/proxy env/DNS primitives |
| codex_clap (parser, help rendering, did-you-mean) + codex_cli_spec | lib/cli.ml (opencode arg parsing/help), lib/fuzzy.ml (fuzzysort scoring), lib/completions.ml | medium: parsing/help mechanics only; clap error wording and spec tables are codex-specific |
| codex_completion (5-shell generators) | lib/completions.ml (byte-aligned opencode scripts) | medium: generator mechanics, codex ordering model stays |
| codex_doctor + codex_cli_doctor_assembly (probes: os, disk, git, terminal, DNS, proxy) | lib/platform.ml, lib/fs_util.ml, lib/repository.ml, sqrequest/sq_dns.ml, lib/pty_info.ml | medium: system probes; doctor check wording/order stays |
| codex_cli_bundle_update + daemon_helper_bodies (update, tar unpack, plugin store replace, RSA verify) | lib/release.ml, lib/tool_updates.ml, lib/plugin.ml, lib/private_executable.ml | medium: update/install mechanics; daemon/store wording stays |
| codex_cli_subcommand_driver / dispatch / main_driver (process spawn, tty, stdin, signals) | lib/platform.ml, lib/pty.ml, lib/run_cmd.ml, lib/shell_registry.ml | medium: spawn/tty primitives |
| codex_exec_events + exec_run_logic (JSONL events, prompt/stdin) | lib/json.ml, lib/message_json.ml, lib/session_*.ml, lib/stream.ml | medium: JSON encode/decode core (many cli modules hand-roll json_escape) |
| codex_cli_feedback_bundle (zip/tar bundle, manifest JSON) | lib/blob_store.ml, lib/snapshot.ml, lib/json.ml | weak-medium: archive/blob mechanics |
| codex_cli_startup_config / utils_options / legacy_fields (config overrides, TOML-ish parsing) | lib/config*.ml, lib/jsonc_edit.ml | weak: config load mechanics; codex override semantics stay |
| codex_cli_process_terminal_bodies (terminal size, colour, title) | lib/tui_util.ml, lib/pty_info.ml, lib/platform.ml | medium: terminal detection |
| codex_arg0 (helper dispatch, PATH aliases) | lib/private_executable.ml, lib/bun_path.ml, lib/platform.ml | weak-medium: self-exe/helper layout |
| scan-registry / census / goldens modules (data tables) | none | no overlap: codex-specific registries |

## Differential fix round 6 (2026-12-24, T3 cli)

Pass-7 acceptance + cli-side residual fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 6 section): cli true differences 52 -> 50 net
(missing-required-transitive-order to 一致,
unexpected-value-group-usage to 版本漂移, 7 new 一致
findings fixed same round; registered 386).  Selftest 429
checks, 0 failures; error-surface matrices 61/64 and 46/52
byte-exact vs oracle (residuals are registered drift).

Modules touched: codex_clap (smart-usage caller order +
positional-form dedup, unexpected-value prior-flag/group
alternation usage, missing-required gather order, global-
before-subcommand requirement rule, unified arg/positional
conflicts with argv subject, Multi arg display ellipsis),
codex_cli_spec (usage_group annotations: doctor, login, mcp
list/get, plugin list, plugin marketplace list, debug
models, exec resume, exec review), codex_cli_subcommand_
driver (login credential-source/device/api-key order),
codex_arg0 (prepare_path_env temp-home validation wired),
codex_cli_doctor_assembly (DNS IPv4 family count + address
dedup), codex_cli_selftest (round-6 checks; exec-server
forward fixture moved globals after the subcommand, matching
oracle).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream clap validator/usage behaviour,
cli/src/main.rs login dispatch order and arg0/src/lib.rs
alias validation, verified byte-wise against the oracle and,
where the oracle is older, against source 52baeae per
CONTRACT section 7 (drift registered, spec not rolled back).

## Differential fix round 7 (2026-12-24, T3 cli)

Pass-8 acceptance + cli-side residual fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 7 section): cli true differences 50 -> 48 net
(top-level-review-routing and itest-debug-clear-memories to
一致, 2 new 一致 findings fixed same round; registered
388).  Selftest 442 checks, 0 failures; doctor assembly
21/21 check ids/statuses/summaries vs oracle JSON.

Modules touched: codex_cli_parse (top-level review
conversion to exec review with marker occurrence,
version_line and prepare_path_env_at_startup root-supply
facades), codex_cli_subcommand_driver (pre-conversion
review remote guard, plugin add/remove selector validation
incl. segment rules), codex_clap (unknown-flag dual tips
for trailing var-arg positionals), codex_cli_doctor_assembly
(outcome_of_matches integrator supply), codex_cli_selftest
(round-7 checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream cli/src/main.rs review
conversion, plugin_cmd.rs selector validation and clap tip
behaviour, verified byte-wise against the oracle and, where
the oracle is older, against source 52baeae per CONTRACT
section 7 (drift registered, spec not rolled back).

## Differential fix round 8 (2026-12-24, T3 cli)

Pass-9 acceptance of root 901db8ff (sandbox arm, version_line,
prepare_path_env) + cli-side residual fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 8 section): cli true differences 48 -> 45 net
(2 to 一致, 1 to 版本漂移, 5 new 一致 findings; registered
393).  Selftest 452 checks, 0 failures.

Modules touched: codex_cli_doctor_assembly (config/auth
detail order + display_list + startup warnings + provider
auth arms, inputs extended for root adoption, PATH dedup),
codex_cli_subcommand_driver (review custom-prompt stdin
semantics + commit_title arg id, fork no-prompt guards,
output-schema load in startup, migrate-rollouts empty scan
+ migrate-nfs-db stdin guard), codex_exec_run_logic
(load_output_schema Rust io wording), codex_cli_selftest
(round-8 checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream doctor.rs / exec/src/lib.rs /
migrate_rollouts.rs behaviour verified byte-wise against
the oracle and, where the oracle is older, against source
52baeae per CONTRACT section 7 (drift registered, spec not
rolled back).

## Differential fix round 9 (2026-12-24, T3 cli)

Exec launch guards + fork/auth/bound-open sequencing,
git-credential driver arm, doctor supplied adoption.
Full evidence and verdict deltas in
DIFFERENTIAL_SCAN_VERDICTS.md (fix round 9 section): cli true
differences 45 -> 44 net (1 to 一致, 4 new 一致 findings;
registered 397).  Selftest 462 checks, 0 failures.

Modules touched: codex_cli_subcommand_driver (launch guards
in upstream order, review target precedence, fork
output-schema load, ForkOnly auth skip, last-message bound
open, git-credential arm), codex_cli_subcommand_logic
(git-credential silent/quit semantics),
codex_cli_doctor_assembly (outcome_of_matches_supplied
named-argument adoption), codex_cli_selftest (round-9
checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream exec/src/{lib,launch_flags,
conversation_options,remote}.rs, cli/src/git_credential.rs
and doctor.rs behaviour verified byte-wise against the
oracle where it has the surface (cyber guards, review,
fork-ephemeral) and against source 52baeae where the oracle
is older (subagents/cloud/memory flags, bound-open,
git-credential), per CONTRACT section 7 (drift registered,
spec not rolled back).

## Differential fix round 10 (2026-12-24, T3 cli)

Pass-11 acceptance + cli-side guard fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 10 section): cli true differences 44 -> 43 net
(startup-print-ok to 一致 on root wiring, 5 new 一致
findings fixed same round; registered 402).  Sandbox
empty-command panic reclassified as oracle drift (source
debug_sandbox.rs contexts it, occx matches source).
Selftest 467 checks.

Modules touched: codex_cli_subcommand_driver (exec -C
canonicalize before config load, exec-server --listen
parse guard, plugin marketplace remove/upgrade unknown +
empty arms, execpolicy rules read via Unix errno, debug
models compact-JSON minify, os_error_display hoisted),
codex_cli_selftest (round-10 checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream exec/src/lib.rs,
exec-server transport.rs parse_listen_url,
marketplace_remove.rs / manager.rs upgrade arms and
debug-models to_writer shape, verified byte-wise against
the oracle where it has the surface and against source
52baeae where the oracle is older (stdio-mux wording,
sandbox empty command), per CONTRACT section 7 (drift
registered, spec not rolled back).  ococ overlap remains
registered only, nothing replaced.

## Differential fix round 11 (2026-12-24, T3 cli)

Pass-12 acceptance prep + cli-side guard fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 11 section): cli true differences 43 -> 43 net
(5 new 一致 findings fixed same round, 2 new 版本漂移
findings; registered 409).  Selftest 473 checks, 0 failures
(/tmp/occx-build-cli selftest target; bin not rebuilt, /tmp
tmpfs full from parallel tracks).

Modules touched: codex_cli_subcommand_driver (mcp add/remove
name validation wired to Logic.validate_mcp_server_name, mcp
add login-hint output normalisation, plugin marketplace add
source classification + local manifest guards delegating
valid sources), codex_clap (requires-member-of-satisfied-
group singular root-usage error, group-form missing displays
sort after plain), codex_cli_selftest (round-11 checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream mcp_cmd.rs validate_server_name /
login-support hint arms, core-plugins marketplace_add
source.rs parse_marketplace_source and clap requires/group
error shapes, verified byte-wise against the oracle and
source 52baeae per CONTRACT section 7 (exec stdin notice /
resume stdin context registered as drift, spec not rolled
back).  ococ overlap remains registered only, nothing
replaced.

## Differential fix round 13 (2026-12-24, T3 cli)

Pass-14 acceptance prep + cli-side guard fixes.  Full evidence
and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md (fix
round 13 section): cli true differences 43 -> 44 net
(3 new 一致 findings fixed same round, 1 new 真不同
plugin-remove-unknown registered for root/config supply,
3 new 版本漂移; registered 428).  fix12 root mcp-add
url/env and daemon four-arm wiring verified byte-exact;
doctor assembly adoption still root.  Selftest 498 checks.

Modules touched: codex_clap (help-path unrecognized
subcommand without similar tip, short -x= attached empty
value), codex_cli_subcommand_driver (mcp add error prefix
normalisation), codex_cli_selftest (round-13 checks; help
tip expectation corrected to oracle shape).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream clap help/attached-value behaviour
and mcp_cmd.rs error shape, verified byte-wise against the
oracle and source 52baeae per CONTRACT section 7 (cloud/apply
removal and tcp-tunnel args registered as drift, spec not
rolled back).  ococ overlap remains registered only, nothing
replaced.

## Differential fix round 14 (2026-12-24, T3 cli)

Pass-15 acceptance prep + root-supply interface.  Full
evidence and verdict deltas in DIFFERENTIAL_SCAN_VERDICTS.md
(fix round 14 section): cli true differences 44 -> 44 net
(5 new 一致 findings fixed same round, registered 433);
plugin-remove-unknown and doctor assembly are supply-ready
and flip on root adoption.  Oracle-vs-harness matrix 180
argv, 120 byte-identical modulo version.  Selftest 508
checks, 0 failures.

Modules touched: codex_cli_subcommand_driver (7 new supply
effect fields with empty-state default_* bodies, plugin
list marketplace empty normalisation, debug prompt-input /
remote-control arms, doctor_supply record +
doctor_outcome_of_supply), codex_clap (excess positional
unrecognized-subcommand shape, sandbox help subcommand),
codex_cli_selftest (round-14 checks).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream plugin_cmd.rs / marketplace_cmd.rs
/ remote_control_cmd.rs arms and clap error shapes, verified
byte-wise against the oracle and source 52baeae per CONTRACT
section 7.  ococ overlap remains registered only, nothing
replaced.

## Differential fix round 15 (2026-12-24, T3 cli)

Pass-16 acceptance of fix14 root wiring (plugin/marketplace
defaults + doctor supply adoption, 501730fa) + doctor detail
fixes.  Full evidence and verdict deltas in
DIFFERENTIAL_SCAN_VERDICTS.md (fix round 15 section): cli
true differences 44 -> 41 net (plugin-remove-unknown +
doctor-human/json/env-proxy flipped to 一致 on root adoption,
3 new 一致 findings fixed same round, 1 new 版本漂移, 1 new
真不同 doctor-supply-unfilled-fields; registered 438).
Doctor --summary byte-identical vs oracle; plugin/marketplace
empty-state arms byte-identical human + JSON.  Selftest 509
checks, 0 failures (pinned checks failed 2/509 pre-fix).

Modules touched: codex_cli_doctor_assembly (auth provider
detail arm-only, approval policy Debug-name normalisation,
terminal env rows + NO_COLOR color reason precedence),
codex_cli_selftest (round-15 checks; stale auth-detail
assertion corrected to oracle shape).

Reuse: no ococ code carried verbatim this round; fixes are
transcriptions of upstream doctor.rs provider_specific_auth_
check / sandbox.rs approval Debug rendering / terminal_check_
from_inputs, verified byte-wise against the oracle and source
52baeae per CONTRACT section 7.  ococ overlap remains
registered only, nothing replaced.

## Completeness round: unit-test assertion surface (2026-12-24)

User redirect: completeness before correctness.  The
remaining untranscribed cli surface was the assertion
semantics of the 447 upstream unit tests (cli/src +
exec/src + arg0/src, 49 files; round 19 registered
names only, fix round 16 pinned 34 executably).
Now transcribed 447/447 as data rows (977 assert
macros: eq/ne/holds/matches/snapshot arms in body
order, outcome idioms, input/fixture literals,
subject calls, effect class, cfg/ignore gates):
codex_cli_unit_assertion_surface (row type),
codex_cli_unit_assertions_main (124 cases/250
asserts), _doctor (144/378), _exec (76/166),
_subcommands (103/183, incl. arg0), and
codex_cli_unit_assertion_registry (aggregate;
goldens check set-equality with the round-19
inventory, wired into codex_cli_selftest: 550
checks, 0 failures).  Adjacent-crate unit bodies
(websocket-auth/tcp-tunnel/utils-cli/execpolicy/
exec-server-cli) and cli/tests + exec/tests
integration bodies were transcribed in earlier
rounds.  Remaining untranscribed cli surface: none
known; correctness replay of the 447 stays with the
differential loop.

## Completeness recheck: assertion arm sequences (2026-12-24)

Independent recount of the 447 upstream unit tests
(cli/src + exec/src + arg0/src, 52baeae), re-extracting
every test body and re-counting assert macros per case
rather than trusting the registry rows.  Verdict: the
447 cases / 49 files / 977 macros, per-case counts,
sync/async/paused kinds and 24 gate strings are exact;
idiom totals (expect-ok 358, expect_err 46, unwrap-ok
90, unwrap_err 16, is_err 23, is_ok 4) match the rows
exactly.  Deepened in
codex_cli_unit_assertion_arm_recheck (682 lines, wired
into codex_cli_selftest: 565 checks, 0 failures;
dune build -j 2): explicit arm sequence for all
447 cases (eq 564, holds 364, snapshot 37, matches 9,
ne 3), closing the 21 rows whose semantics text was
truncated inside an arm so kind/order was unrecoverable
from the row alone; the 4 assert macros in test-helper
bodies (help_from_args, strict_config_feature_toggle_
error, assert_detail, isolated_test_home) registered,
reconciling the src-tree total 981 = 977 + 4 with no
production assert macro; snapshot forms reconciled
37 = 24 inline + 7 named + 6 unnamed/variable against
the 14 .snap files under cli/src (copyable-items
cfg!(windows) name pair); panic! 42 in 34 bodies as
match-mismatch arms, 41 Result-returning cases, 5
zero-assert cases, per-case count distribution pinned.
File census: all 200 files under upstream cli/ + exec/
+ arg0/ named in occx/lib/cli code or this file, 0
unmentioned.  Remaining untranscribed cli surface:
none known; correctness replay of the 447 stays with
the differential loop.

Reuse: no ococ code carried verbatim; arm sequences are
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.

## Completeness deepening: unit-test outcome ontology (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow failure-channel ontology around
the 447 unit tests, previously only aggregate prose
(idiom totals, 41 Result-returning cases, panic!
count).  Independently re-extracted from upstream
52baeae bodies (string/comment/raw-string aware; a
first pass missing raw strings without hashes found
441 and was corrected to 447, reconciling every
aggregate exactly): per-case return class (unit 406,
anyhow::Result 31, io::Result 8, plain Result 2),
outcome-idiom sequence in body order (expect 358,
expect_err 46, unwrap 90, unwrap_err 16, is_err 23,
is_ok 4, panic! 42 in 34 bodies; 246 cases carry an
idiom, 201 are pure assert-arm, 75 exercise an
explicit error channel), and the #[test] start line
anchoring each row across the 49 files.  Deepened in
codex_cli_unit_assertion_outcome_ontology (689 lines,
typed return/idiom variants + decoders, wired into
codex_cli_selftest: 588 checks, 0 failures; dune
build -j 2).  Goldens pin exact set equality against
both the assertion registry and the arm-recheck rows
plus every aggregate, so the three transcriptions
cannot drift.  Remaining untranscribed cli surface:
none known; correctness replay of the 447 stays with
the differential loop.

Reuse: no ococ code carried verbatim; outcome
sequences are upstream semantics copied 1:1, no link
to ocaml_opencode_lib.

## Completeness deepening round 2: doctor/integration/exec live-test outcomes (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow live-test surface: cli/tests
integration cases were (file, name) only (288, the 18
doctor cases in doctor_enterprise_network.rs /
doctor_path_safety.rs indistinguishable inside it) and
exec/tests cases (file, name, kind) only (136).
Independently re-extracted from upstream 52baeae
bodies (string/comment/raw-string aware; extracted
(file, name) set equals both prior registries exactly,
424 cases, 63 files, no duplicates): domain (doctor
18, integration 270, exec 136), kind (sync 140, tokio
current 189, tokio multi 95 = worker_threads 1/2/4
x1/x89/x5; exec slice 40/24/72 reconciles round 19),
return class (anyhow::Result 367 incl. plain spelling
under anyhow import and pid_namespace via super::*,
unit 55, plain Result 2), cfg gate per case (47 cfg +
2 cfg_attr windows-ignore with reasons verbatim),
#[test]-to-closing-brace span, assert arm sequence
(q 496, h 463, s 36, n 15; 301 cases with a macro arm,
123 predicate/Err-only), outcome idiom sequence
(E 215, e 1, U 53, R 9, O 4, P 10; 128 cases), and
harness token presence in body (cargo_bin 54,
assert_cmd 10, MockServer/wiremock 37, tempdir 15,
Command::new/process::Command 57, kill_on_drop 19;
98 cases).  Deepened in
codex_cli_doctor_integration_exec_outcomes (841 lines,
typed domain/kind/return/arm/idiom/harness variants +
decoders, wired into codex_cli_selftest: 630 checks,
0 failures; dune build -j 2, isolated build dir due
to parallel-line _build lock and full /tmp tmpfs).
Goldens pin exact set equality against both prior
registries plus every aggregate.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim; outcome
sequences are upstream semantics copied 1:1, no link
to ocaml_opencode_lib.

## Completeness deepening round 3: unit-test failure channels (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow failure-channel surface of the
447 unit tests (977 assert macros), previously only
idiom counts/sequences.  Independently re-extracted
from upstream 52baeae bodies (string/comment/
raw-string aware; extraction reconciles
977 = 564 eq + 364 holds + 9 matches + 3 ne +
37 snapshot and the ontology idiom totals exactly):
[?] propagation 210 (45 [.await?]) in exactly the
41 Result-returning cases (every Result case
propagates, no unit case uses [?], max 15), early
[return] 12 in 11 cases, and 515 verbatim failure
messages in 220 cases in body order (expect 357,
expect_err 46, panic 42, assert custom 53,
assert_eq custom 12, assert_ne custom 2, anyhow 2,
context 1; 4 extra format arguments all on assert,
57 messages with inline captures).  Correction
pinned, not hidden: the ontology's 358th expect is
a wiremock [.expect(1)] call-count expectation in
sandbox_fetches_managed_profile_only_when_local_
policy_allows_backend, so true expect messages are
357; the lone argument-less [.context()] is a
tracing span accessor.  Zero census in the 447
bodies: should_panic, unreachable!/todo!/
unimplemented!/bail!, debug_assert!, assert_matches
custom message, unwrap_or{,_else,_default}, map_err,
with_context, .ok() (singletons ok_or_else 1,
.err() 1).  Deepened in
codex_cli_unit_assertion_failure_channels (1,378
lines, typed channel variants, wired into
codex_cli_selftest: 656 checks, 0 failures; dune
build -j 2).  Goldens pin exact set equality
against the outcome ontology, [?]-presence against
its Result channel case by case, per-case
expect/expect_err/panic reconciliation (wiremock
discrepancy named), and every aggregate.  Remaining
untranscribed cli surface: none known; live replay
of the 447 stays with the differential loop.

Reuse: no ococ code carried verbatim; failure
messages are upstream semantics copied 1:1, no link
to ocaml_opencode_lib.  Secret-shaped wording in
messages is flag names only, no fixture values.

## Completeness deepening round 4: live-test failure channels (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow failure-channel surface of the
424 live tests (doctor 18 + integration 270 + exec
136), previously only arm/idiom sequences from round
2.  Independently re-extracted from upstream 52baeae
bodies (string/comment/raw-string aware; extraction
reconciles round 2 exactly per case and in aggregate:
arms 496 eq + 463 holds + 15 ne + 36 snapshot,
idioms expect 215, expect_err 1, unwrap 53, is_err
9, is_ok 4, panic 10): [?] propagation 2,147 (412
[.await?]) in 313 cases (max 61), no unit case uses
[?], 56 Result cases delegate to helpers/tail
expressions (42 integration + 14 exec, 0 doctor),
early [return] 47 in 38 cases, and 522 verbatim
failure messages in 166 cases in body order (expect
173, assert custom 156, context 122, assert_eq
custom 33, anyhow 12, bail 10, panic 10, unreachable
3, with_context 2, expect_err 1, assert_ne custom 0;
36 extra format arguments, 170 messages with inline
captures, exactly 3 embedding a newline, none empty
or non-ASCII).  Corrections pinned, not hidden: 42
of round 2's 215 expect idioms are wiremock
call-count expectations in 26 cases (incl. one
.expect(catalog_fetches) variable count), so true
expect messages are 173, reconciled per case via
lf_nonliteral_expect; .context 122 = 121 literals +
1 format! literal, .with_context 3 = 2 format!
literals + 1 dynamic stderr passthrough in
queue_rejects_local_daemon_that_does_not_support_
queueing.  Zero census in the 424 bodies:
should_panic, todo!, unimplemented!, debug_assert!
family, assert_matches!, unwrap_or_else, ok_or,
.err() (unwrap_or 4, unwrap_or_default 5, map_err
6, ok_or_else 5, .ok() 2 in prose).  Deepened in
codex_cli_live_test_failure_channels (1,687 lines,
typed channel variants, wired into
codex_cli_selftest: 693 checks, 0 failures; dune
build -j 2).  Goldens pin exact set equality against
the round-2 registry, per-case idiom/arm
reconciliation (wiremock share named), [?] absence
on unit cases, and every aggregate.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim; failure
messages are upstream semantics copied 1:1, no link
to ocaml_opencode_lib.  Secret-shaped wording in
messages is flag names only, no fixture values.

## Completeness deepening round 5: live-test stimulus (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow stimulus surface of the 424 live
tests (doctor 18 + integration 270 + exec 136),
previously pinned only by outcome ontology (round 2)
and failure channels (round 4), not by what each case
feeds the binary or expects of its exit status.
Independently re-extracted from upstream 52baeae
bodies (string/comment/raw-string aware; extracted
(file, name) set equals the round-2 registry exactly,
424 cases, no duplicates): 2,345 stimulus entries in
body order in 324 cases (doctor 89, integration
1,525, exec 731; max 42; 100 cases drive stimulus
wholly through helpers/fixtures).  Env_set 184 keys
in 94 cases (47 distinct, CODEX_HOME 50) +
Env_remove 118 in 39 (25 distinct), 58 distinct
across both, keys only never values, dynamic keys
17 + 16 reconciling 201 .env( / 134 .env_remove(
calls (.envs( x4, env_clear/set_var/remove_var 0 in
prose); Arg 1,352 literal argv elements in 266 cases
(367 distinct, 572 flag-like; --skip-git-repo-check
101, -c 84, --json 55) + Arg_format 24 templates in
18 cases, dynamic argv counted (73 .arg(, 55
literal-free .args(, 2 nested .expect messages that
are round-4 failure wording); Mock_method 52
(POST 30, GET 22), Mock_path 65 (31 distinct, all
rooted), Mock_status 85 (12 distinct, 200 x64),
3 dynamic matchers; Duration 79 (17 distinct
unit:value, secs:30 x30); Exit_success 317 in 224
cases + Exit_failure 69 in 63 (12 both; chained
162/67, status.success 143, named 12/2), with 25
fixture.success(args) helper calls counted
separately.  Deepened in codex_cli_live_test_stimulus
(1,619 lines, typed stimulus variants, wired into
codex_cli_selftest: 720 checks, 0 failures; dune
build -j 2).  Goldens pin exact set equality against
the round-2 registry, every aggregate and per-domain
split, and value shapes (env-key charset, rooted
mock paths, 3-digit statuses).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim; stimulus data
is upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  Env values deliberately not
copied, so no fixture credential wording is carried.

## Completeness deepening round 6: live-test expected output (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow expected-output surface of the
424 live tests (doctor 18 + integration 270 + exec
136), previously pinned by stimulus (round 5: what
each case feeds the binary) but not by the literal
output text each case expects to see or not see.
Independently re-extracted from upstream 52baeae
bodies anchored by the round-2 registry spans
(string/comment/raw-string aware; extracted
(file, name) set equals the round-2 registry
exactly, 424 cases, no duplicates): 301 literal
contains/starts_with/ends_with entries in body
order in 161 cases (doctor 17/11, integration
217/111, exec 67/39; max 21), covering assert arms,
assert_cmd .stdout()/.stderr() predicates (bare and
predicate::str::, receiver resolved to the channel,
incl. String::from_utf8[_lossy](&output.stdout)
spellings), branch conditions and request filters.
Contains 269/143 cases, starts_with 24/16,
ends_with 8/7; 44 negated (43 contains + 1
ends_with, [!] or .not()) in 30 cases, the
must-not-print/redaction surface.  Receiver
verbatim: stderr 127, stdout 92, line 28, config
11, 24 distinct, 6 [expr] call receivers
(url.path().ends_with x5, format!().contains x1).
9 format! templates with captures; 248 distinct
values, none empty/non-ASCII, 2 newline, 2 tab,
3 ESC, longest 143.  Dynamic arguments counted,
not guessed: 71 in 43 cases (integration 38, exec
33, doctor 0), reconciling the raw body census
372 = 301 + 71 (216 method + 156 bare/predicate);
21 cases both, 241 neither.  Deepened in
codex_cli_live_test_expected_output (717 lines,
typed op variants, wired into codex_cli_selftest:
741 checks, 0 failures; dune build -j 2, isolated
build dir + TMPDIR on /dev/shm, /tmp tmpfs full).
Goldens pin exact set equality against the round-2
registry, every aggregate and per-domain split,
and value shapes.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim; expected-
output data is upstream semantics copied 1:1, no
link to ocaml_opencode_lib.  Secret-shaped literals
are only the dummy must-not-print markers the
cases assert absent.

## Completeness deepening round 7: live-test exit status (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow exit-status surface of the 424
live tests (doctor 18 + integration 270 + exec 136),
previously pinned by stimulus (round 5) and expected
output (round 6) but not by the process exit status
each case demands.  Independently re-extracted from
upstream 52baeae bodies anchored by the round-2
registry spans (string/comment/raw-string aware;
extracted (file, name) set equals the round-2 registry
exactly, 424 cases, no duplicates): 439
.success()/.failure()/.code(..) entries in 302 cases
(doctor 13/11, integration 274/195, exec 152/96; max
6), 122 cases pinning exit only via helpers/snapshots/
returned Err.  Predicate_success 174/129 cases,
Predicate_failure 69/63 (assert_cmd, chain receiver
172+67, output/assertion once each per kind);
Predicate_code 16/16 ("1" x9, "0" x6, dynamic
exit_code x1; 15 exec); Status_success 143/106 (83
asserted, 60 negated in 53 cases, negation only on
this kind); Status_code 12/10 (Some(1) x8 -- 8 doctor
entries, doctor failure is exit 1 -- Some(7),
Some(if cfg!(windows) { 5 } else { expected }), 2
diagnostic re-reads counted not guessed);
Helper_success 25/8 (fixture.success(&[..]) in
plugin_cli, no fixture.failure).  30 cases demand
both success-side and failure-side exits.  Deepened
in codex_cli_live_test_exit_status (691 lines, typed
kind variants, wired into codex_cli_selftest: 757
checks, 0 failures; dune build -j 2, isolated build
dir + TMPDIR on /dev/shm).  Goldens pin exact set
equality against the round-2 registry, every
aggregate and per-domain split, and detail shapes.
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); exit-status data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.

## Completeness deepening round 8: live-test filesystem fixture (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow filesystem-fixture surface of the
424 live tests (doctor 18 + integration 270 + exec
136), previously pinned by stimulus (round 5), expected
output (round 6) and exit status (round 7) but not by
the on-disk state each case seeds, reads back or
demands absent.  Independently re-extracted from
upstream 52baeae bodies anchored by the round-2 registry
spans (string/comment/raw-string aware; extracted
(file, name) set equals the round-2 registry exactly,
424 cases, no duplicates): 1,240 entries in 276 cases
(doctor 67/15, integration 757/192, exec 416/69; max
53; 148 cases seed state wholly through helpers).
Tempdir_new 195/168 (TempDir::new 176, tempfile::
tempdir 17, Builder::new 1, tempdir 1); Join_segment
503/201 (202 distinct, config.toml 93 in 83 cases,
auth.json 22, sessions 15; the 11 string joins and 1
tokio task join excluded and counted); Join_dynamic
30/23 (CONFIG_TOML_FILE 8, name 5, MARKETPLACE 3, 7
format! templates); Write_file 212/141 (std::fs 157,
fs 55), Create_dir 39/26, Create_dir_all 22/21,
Remove_file 16/15 (no remove_dir, no fs::copy),
Rename_path 4, Set_permissions 2/1, Symlink_create
14/6, File_create 4, File_open 5 (one OpenOptions
append); Read_to_string 60/47, Read_bytes 36/20,
Read_dir 10/9, Read_link 3, Metadata_probe 4,
Canonicalize_path 3; Exists_probe 69/51 with 56
negated in 45 cases vs 13 asserted (must-not-exist
surface), Is_file_probe 8/7 asserted, Is_dir_probe 1
negated, negation only on probes.  77 cases both
create a tempdir and write; 25 write and demand a
path absent.  Seeded file contents not copied, only
path segments and operations.  Deepened in
codex_cli_live_test_filesystem_fixture (750 lines,
typed kind variants, wired into codex_cli_selftest:
774 checks, 0 failures; dune build -j 2, isolated
build dir + TMPDIR on /dev/shm, /tmp tmpfs full).
Goldens pin exact set equality against the round-2
registry, every aggregate and per-domain split, and
detail shapes.  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); filesystem-fixture data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.

## Completeness deepening round 9: live-test JSON surface (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow structured-data surface of the
424 live tests (doctor 18 + integration 270 + exec
136), previously pinned by stimulus (round 5),
expected output (round 6), exit status (round 7) and
filesystem fixture (round 8) but not by how each case
builds, parses and navigates the JSON it asserts on.
Independently re-extracted from upstream 52baeae
bodies anchored by the round-2 registry spans
(string/comment/raw-string aware; extracted
(file, name) set equals the round-2 registry
exactly, 424 cases, no duplicates): 1,047 entries in
171 cases (doctor 159/14, integration 632/110, exec
256/47; max 27), 253 cases with none.  Parsing
always serde_json::-qualified (6 bare from_str are
toml::, excluded): Parse_slice 62/49, Parse_str
55/36 (11 function-reference .map(from_str::<T>)
over JSONL), Parse_value 4/3, To_value 2/2, detail
= turbofish target or inferred.  Json_macro 256/110
(50 serde_json::json!, 206 bare; 2 use imports
excluded), detail = shape: object:<first key> 217
(62 distinct first keys), string 11, bool 10, array
9, dynamic 8, number 1, null 0; values not copied.
Serialize 40/28 (to_vec 18, to_string 16,
to_string_pretty 3 doctor-only, to_vec_pretty 3; no
to_writer/from_reader).  Index_key 449/100
(111/252/86; 145 distinct keys, status 43, checks
28, method 21), with the 51 single-string array
literals excluded by receiver context reconciling
the raw 500 [".."] census; Index_position 35/22,
Get_key 33/26 (1 dynamic), Contains_key 9/5
(4 dynamic); receivers syntactic, not typed.
Accessor 83/45 (as_str 53 incl. 2 Value:: path
forms, as_array 11, as_object_mut 5, as_object 4;
as_bool/as_f64/as_number/.pointer zero census),
Value_variant 19/11 (String 11, Null 8; toml
Value::Table excluded).  Deepened in
codex_cli_live_test_json_surface (767 lines, typed
kind variants, wired into codex_cli_selftest).
Goldens pin exact set equality against the round-2
registry, every aggregate and per-domain split, and
detail shapes.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); JSON-surface data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.

## Completeness deepening round 10: live-test process lifecycle (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow process-lifecycle/timing surface of
the 424 live tests (doctor 18 + integration 270 + exec
136), previously pinned by stimulus (round 5), expected
output (round 6), exit status (round 7), filesystem
fixture (round 8) and JSON surface (round 9) but not by
how each case launches, awaits, times out, signals and
tears down its processes/tasks.  Independently
re-extracted from upstream 52baeae bodies anchored by
the round-2 registry spans (string/comment/raw-string
aware; extracted (file, name) set equals the round-2
registry exactly, 424 cases, no duplicates): 1,805
entries in 386 cases (doctor 64/17, integration
1,290/264, exec 451/105; max 44), 38 cases lifecycle-
only-through-helpers.  Await 930/235 (157 heads, 927
call awaits, mount 78); Command_new 70/57 (bare 24,
tokio::process 17, std::process 16, assert_cmd 13;
program cargo_bin 32, &codex 14, git 8), Cargo_bin
60/54 ("codex" 57, "codex-exec" 2), Background_command
1; Spawn_process 18, Spawn_task 11 (5 bare spawn( are
a JSON constructor, excluded); Run_output 118/88,
Assert_run 249/192 (174 assert-only, no .output();
31 construct-and-output); Wait 15, Wait_with_output 7,
Try_wait 2, Wait_for_helper 11; Kill_on_drop 20 always
(true), Kill 2, Abort 3, Signal_send 4 (SIGTERM 2,
signal-0 probe 1, ProcessSignal::Interrupt 1; no
SIGKILL/start_kill/killpg), Drop 23 (stdin 8), Close
12, Pid_probe 35 all daemon; Timeout_future 52/27
(secs:30 19, secs:10 10, const TIMEOUT 5/TEST_TIMEOUT
4) vs assert_cmd Timeout_config 3, every timeout and
every tokio sleep awaited; Sleep 18 (thread-blocking
10 vs tokio 8, all millis), Instant_now 12/6, no
.elapsed(; select! 3, try_join! 1, channels 2, recvs
6; Stdio_config 48/23 with the 160 .stdout/.stderr
predicate spellings excluded by argument shape,
Stdio_take 13 (no stderr), Current_dir 54/41; zero
census env_clear/pre_exec/process_group/setsid/
wait_timeout/Command::cargo_bin.  Deepened in
codex_cli_live_test_process_lifecycle (851 lines,
typed kind variants, wired into codex_cli_selftest:
809 checks, 0 failures; dune build -j 2,
TMPDIR=~/workspace/occx-tmp).  Goldens pin exact set
equality against the round-2 registry, every aggregate
and per-domain split, the awaited-timeout/sleep
identities, cross-kind overlaps and detail shapes.
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); lifecycle data is upstream semantics copied
1:1, no link to ocaml_opencode_lib.  Program literals
are binary names only, no fixture credential wording.

## Completeness deepening round 11: unit-test filesystem fixture (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow fixture surface of the 447 unit
tests (cli/src 357 + exec/src 76 + arg0/src 14),
previously pinned by assertion arms, outcome ontology
and failure channels but not by the on-disk /
environment state each case seeds, reads back or
demands absent -- the unit-test analogue of live-test
round 8.  Independently re-extracted from upstream
52baeae bodies (string/comment/raw-string aware;
447 cases / 49 files / 977 assert macros re-verified
exact, 564 eq + 364 holds + 37 snapshot + 9 matches
+ 3 ne, src-tree total 981 with the 4 helper-body
macros; extracted (file, name) set equals the
assertion registry exactly, no duplicates): 458
entries in 120 cases (cli 327/94, exec 39/14, arg0
92/12; max 38 in package_update_runs_outside_the_
project), 327 cases pure or helper-seeded.
Tempdir_new 93/74 (tempfile::tempdir 50, bare
tempdir 22, TempDir::new 20, tempdir_in 1),
Tempfile_new 3 (NamedTempFile 2, Builder tempfile_in
1); Join_segment 118/48 (83 distinct, config.toml
12; 16 string joins and 3 thread joins excluded and
counted, reconciling raw 160) + Join_dynamic 23/14
(LOCK_FILENAME 5, 6 format! templates, 1 if-cfg
pair); Pathbuf_from 36/21, Path_new 26/18.
Write_file 61/38 + Write_executable 3, Create_dir
11 + Create_dir_all 13, Remove_file 2,
Symlink_create 2, File_create 5, File_open_options
1; Set_mode 4 feeding Set_permissions 5; 29 cases
both tempdir and write, 10 write without one.
Read_to_string 11, Read_bytes 6, Read_dir 4;
Exists_probe 8 (4 negated, 4 asserted), Is_file 2,
Is_dir 1, Canonicalize 1.  Environment: no process
env mutation at all (set_var/remove_var/env!/
option_env! zero census) -- Env_read 5 (var_os,
const:CHILD 3, SystemRoot 2), Env_set 8/3
(CODEX_HOME 2, TMPDIR, PATH, const:CHILD 3, dynamic
key; keys only), Env_remove 1, Env_clear 1,
Current_dir_read 2, Current_dir_set 1,
Home_directory 1.  Zero census also: remove_dir,
rename, fs::copy, hard_link, read_link,
symlink_metadata, metadata, OpenOptions, File::open,
tokio::fs, persist.  Deepened in
codex_cli_unit_test_filesystem_fixture (790 lines,
typed kind variants, wired into codex_cli_selftest:
823 checks, 0 failures; dune build -j 2, isolated
build dir + TMPDIR=~/workspace/.tmp-cache, sibling
lines holding the shared _build lock).  Goldens pin
exact set equality against the assertion registry,
every aggregate and per-area split, the
tempdir/write overlap and detail shapes.  Remaining
untranscribed cli surface: none known; correctness
replay of the 447 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); fixture data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
Env values and seeded file contents deliberately not
copied.

## Completeness deepening round 12: unit-test process lifecycle (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow process/task lifecycle and timing
surface of the 447 unit tests (cli/src 357 + exec/src
76 + arg0/src 14), previously pinned by assertion
arms, outcome ontology, failure channels and round-11
filesystem fixture but not by how each case launches,
awaits, times out, signals and tears down its
processes, tasks, threads, channels and listeners --
the unit-test analogue of live-test round 10.
Independently re-extracted from upstream 52baeae
bodies (string/comment/raw-string aware; extracted
(file, name) set equals the assertion registry
exactly, 447 cases, no duplicates): 395 entries in
98 cases (cli 335/81, exec 49/12, arg0 11/5; max 21),
349 cases synchronous/helper-driven.  Async_test 88
(#[tokio::test] 87 + 1 start_paused, whose clock the
sole Time_advance millis:11 drives), every async
case awaits, plus 1 sync Block_on case; Await 170/89
(151/18/1 per area, 49 heads, chain:build 26, 3 bare
bindings, no block await).  Command_new 10/9
(current_exe re-exec 4, /bin/sleep 2, codesign 2,
/bin/bash 1, command_shell 1; no cargo_bin(), the 5
substrings are fixture helpers), Arg_config 14
(arg/args 7 each) + Raw_arg 1, Stdio_config 5 (8
assert_cmd contains-predicates excluded and counted);
Spawn_process 3, Spawn_task 3 (pending 2), Spawn_
thread 3, Spawn_blocking 1 (raw spawn( census 9
reconciles).  Assert_run 6 all in the daemon-update
case (the one Command+assert case), Run_output 3,
Run_status 2; Wait_process 2 + Wait_with_output 1
(all 3 spawned children wait), Thread_join 3.
Kill_process 1, Abort_task 1, no in-body signal at
all; Drop_value 5, Lock_probe 2 (try_lock),
Pid_probe 8/4.  Timeout_future 8/8 all awaited
(secs:5/1 x3 each, secs:2, secs:10), Probe_timeout
2, Sleep_thread 2 both blocking (millis:10 poll,
secs:30 re-exec child; no tokio sleep), Instant_now
1 + Elapsed_probe 1, Yield_now 1, Join_macro 3 all
tokio::join! arity2, no select!.  Channel_new 5
(watch 3, oneshot 1, CloudClient 1), Channel_send
11/4 (2 HTTP get().send() excluded by receiver),
Channel_recv 6/2 (5 awaited, 1 blocking);
Listener_bind 9/9 all 127.0.0.1:0, Set_nonblocking
4, Stream_accept 8/7 split pos 4 / neg 4 (the
must-not-connect surface).  Zero census: select!,
try_wait, kill_on_drop, ctrl_c, SIGTERM/SIGKILL,
pre_exec, process_group, setsid, wait_timeout,
interval/tick, .close(), write_stdin, cargo_bin().
Deepened in codex_cli_unit_test_process_lifecycle
(875 lines, typed kind variants, wired into
codex_cli_selftest: 838 checks, 0 failures; dune
build -j 2, TMPDIR=~/workspace/.tmp-cache).  Goldens
pin exact set equality against the assertion
registry, every aggregate and per-area split, the
async/await and timeout/recv identities and detail
shapes.  Remaining untranscribed cli surface: none
known; correctness replay of the 447 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); lifecycle data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
Argument and payload values deliberately not copied.

## Completeness deepening round 13: unit-test JSON surface (2026-12-24)

Remaining untranscribed cli surface was 0; this round
deepens the shallow structured-JSON surface of the
447 unit tests (cli/src 357 + exec/src 76 + arg0/src
14), previously pinned by assertion arms, outcome
ontology, failure channels, filesystem fixture and
round-12 process lifecycle but not by how each case
builds, parses and navigates the JSON it asserts on
-- the unit-test analogue of live-test round 9.
Independently re-extracted from upstream 52baeae
bodies (string/comment/raw-string aware; extracted
(file, name) set equals the assertion registry
exactly, 447 cases, no duplicates): 199 entries in
44 cases (cli 151/37, exec 48/7, arg0 0; max 54 in
the redacted-json-report case), 403 cases assert
only through helpers/snapshots/plain values.
Parsing always serde_json::-qualified: Parse_str 1
(turbofish Value), Parse_slice 1 (inferred),
Parse_value 6/4 all exec (json! argument 3,
serde_json::json! 2, binding value 1); 13
toml::from_str and 1 http_get_json::<Value> helper
excluded and counted.  Json_macro 56/21 (cli 25/15,
exec 31/6; 18 qualified, 38 bare): object:<first
key> 47 (18 distinct, type 10, timestamp 6, id/
version 4), array 4, object:empty 2, object:
dynamic:CANCELLATION_REASON_KEY 1, string 1,
dynamic:events 1, bool/number/null 0.  Serialize
11/9 (to_string 8, to_vec 3, no pretty/writer),
To_value 9/8; 9 cases both json! and serialize/
to_value.  Index_key 84/11 (cli 78/9, exec 6/2; 36
distinct keys, checks 14, details 11,
system.environment/mcp.config 6; 23 single-string
array literals excluded by receiver context,
reconciling raw 107), Index_position 24/18 all
"0", Get_key 1 (meta; 4 other .get( excluded by
receiver), no contains_key; only 2 cases parse and
index, 5 index with no parse/json!.  Accessor 5/3
all on index results (is_string 2, is_object/
as_array/as_str 1; 3 String-receiver as_str
excluded), Value_variant 1 (serde_json::Value::
Bool; 7 toml variants + HeaderValue excluded).
Zero census: to_string_pretty, to_vec_pretty,
to_writer(_pretty), from_reader, serde_json::Map,
contains_key, .pointer(, as_bool/as_f64/as_u64/
as_i64/as_object/as_number/is_null/is_boolean/
is_number.  Deepened in
codex_cli_unit_test_json_surface (809 lines, typed
kind variants, wired into codex_cli_selftest: 849
checks, 0 failures; dune build -j 2,
TMPDIR=~/workspace/.tmp-cache).  Goldens pin exact
set equality against the assertion registry, every
aggregate and per-area split, the parse/index and
json/serialize identities and detail shapes.
Remaining untranscribed cli surface: none known;
correctness replay of the 447 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); JSON-surface data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
Argument and payload values deliberately not copied.

## Completeness deepening round 14: live-test network / mock-server surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the shallow network-peer surface of the 424
live tests (doctor 18 + integration 270 + exec 136),
previously pinned by stimulus (round 5, literal
method/path/status only), expected output (round 6),
exit status (round 7), filesystem fixture (round 8),
JSON surface (round 9) and process lifecycle
(round 10) but not by the mock HTTP/SSE server each
case stands up opposite the binary, the matchers and
templates it mounts, the call counts it demands, the
received requests it inspects, the raw sockets it
binds/connects, or the URL/raw-HTTP literals it
embeds.  Independently re-extracted from upstream
52baeae bodies anchored by the round-2 registry spans
(string/comment/raw-string aware; extracted (file,
name) set equals the round-2 registry exactly, 424
cases, no duplicates): 1,426 entries in 169 cases
(doctor 43/5, integration 825/91, exec 558/73; max
47 in exec_bootstrap_rejects_redirected_oauth_and_
cloud_policy), 255 cases with no in-body network
peer.  Server_start 99/90 (responses::start_mock_
server 36, MockServer::start 26, responses::start_
sse_server 23, bare 8/3, wiremock::/builder/
streaming singletons; 60 qualified).  Raw sockets:
bind 13 (TcpListener 127.0.0.1:0 x9, tuple LOOPBACK
x2, UnixListener socket_path x2), connect 8/7
(incl. UnixStream::pair 2), accept 11/7, handshake
8/3 (accept_hdr_async 3, accept_async/connect_async
2, websocket.send Message::Text 1), local_addr
11/11; zero census reqwest/hyper/UdpSocket/peer_addr.
Wiremock: Mock_given 84/43 = Respond_with 84/43 in
every case (template heads 71, closure:move 9,
closure 1, bindings 3), Mount 85/43 (scoped 7; one
branch mount of the same mock in the max case).
Matcher 170/46 (path 80, method 53, header:<key> 19,
body_partial_json 6, query_param:<key> 5,
body_string_contains 3, header_regex 2, any/closure
1; 9 qualified; decomposes 84 given + 82 .and + 4
mount_sse_once_match headers, 4 .and(contains)
stdout predicates excluded; zero path_regex/
body_string/header_exists).  Template_new 87/45,
Response_builder 70/36 (set_body_json 58, bytes/
string 3, insert_header location 3/WWW-Authenticate
2, set_delay 1; zero set_body_raw/append_header/
set_status_code).  Mount_helper 86/73 (exec 78/67;
mount_sse_once 39, mount_exec_responses 17,
sequence 12, once_match 9, fixture metadata 3/oauth
1, five singletons; 56 qualified).  Mock_expect
42/26 (1 x25, 2 x6, 1.. x5, 0 x4, 3.. and
catalog_fetches 1 -- the round-4 .expect correction
now first-class), Mock_priority 8/6.  Server_verify
15/15, Server_reset 7/7 all fixture.server,
Received_requests 33/27, Requests_query 42/32
(single_request 22, requests 16, last_request 4).
Request_inspect 146/70 (uri:<server> 74, url.path
19 + query_pairs 3, body_json 24, body 5, method 4,
headers 9 by access form, header:authorization 1,
message_input_texts user 5/developer 2).  Sse_event
178/48 (exec 171/46; sse 46, ev_completed 42,
ev_assistant_message 25, ev_response_created 23,
sse_completed 20; 137 qualified).  Url_literal
125/63 scheme://host verbatim, 43 distinct (https
45, ws 34, http 30, unix 9, wss 4, env 2, stdio 1;
example hosts 46, loopback 37, empty/dynamic 14,
.invalid 10, other 4; path/query/userinfo not
copied, none carries userinfo).  Raw_http 14/6
(request:GET 7, response 200 x5, 503, 401).
Deepened in codex_cli_live_test_network_surface
(983 lines, typed kind variants, wired into
codex_cli_selftest: 869 checks, 0 failures; dune
build -j 2, isolated build dir + TMPDIR).  Goldens
pin exact set equality against the round-2 registry,
every aggregate and per-domain split, the given/
respond/mount identities, cross-kind overlaps and
detail shapes.  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); network-surface data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.  Header
values, bodies and URL paths deliberately not copied.

## Completeness deepening round 15: live-test environment surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the shallow environment surface of the 424
live tests (doctor 18 + integration 270 + exec 136),
previously pinned by stimulus (round 5), expected
output (round 6), exit status (round 7), filesystem
fixture (round 8), JSON surface (round 9), process
lifecycle (round 10) and network surface (round 14)
but not by the environment each case hands the child
process or reads from its own.  Independently
re-extracted from upstream 52baeae bodies anchored by
the round-2 registry spans (string/comment/raw-string
aware; extracted (file, name) set equals the round-2
registry exactly, 424 cases, no duplicates): 373
entries in 128 cases (doctor 42/7, integration
268/92, exec 63/29; max 17 in feedback_with_logs_
does_not_execute_path_helpers), 296 cases with no
in-body environment surface.  Command_env_set 201/97
(184 literal keys, 55 distinct; value forms literal
89, path 63, ident 30, uri 10, format 7, home_path/
cwd_path 1; CODEX_HOME:path 44 + ident 6,
NO_PROXY/no_proxy literal pair 16 each together in
14 cases, TERM:literal 13).  Command_env_remove
134/47 (118 literal; credential trio CODEX_ACCESS_
TOKEN 25, OPENAI_API_KEY 23, CODEX_API_KEY 21
together in 12 cases; proxy sextet 4 each; dynamic:
key loop removals 3); 29 cases both set and remove.
Env_overrides 22 tuple keys/5 all literal
(CODEX_ROLLOUT_TRACE_ROOT 3).  Command_envs 4/4 all
envs:get_envs; zero census in bodies env_clear,
envs(&env) (helper-only), set_var, remove_var,
vars_os.  Process_env_read 9/7 all std::env::
qualified (var_os 5, var:PATH 1, vars 2,
split_paths 1).  Env_macro 3/3 (env!:CARGO_PKG_
VERSION 2, option_env!:CODEX_BUNDLED_STATSIG_CLIENT_
KEY 1).  Deepened in
codex_cli_live_test_environment_surface (847 lines,
typed kind variants, wired into codex_cli_selftest:
884 checks, 0 failures; dune build -j 2,
TMPDIR=~/workspace/.tmp-cache).  Goldens pin exact
set equality against the round-2 registry, every
aggregate and per-domain split, set/remove and
proxy-pair overlaps and detail shapes.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); environment-surface data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  Values deliberately not copied,
only keys and value forms.

## Completeness deepening round 16: live-test configuration surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the shallow configuration surface of the 424
live tests (doctor 18 + integration 270 + exec 136),
previously pinned only as undifferentiated argv
(round 5 stimulus) and config.toml path segments
(round 8 filesystem fixture) but not by the
configuration each case installs or selects.
Independently re-extracted from upstream 52baeae
bodies anchored by the round-2 registry spans
(string/comment/raw-string aware; extracted (file,
name) set equals the round-2 registry exactly, 424
cases, no duplicates): 607 entries in 144 cases
(doctor 49/14, integration 362/91, exec 196/39;
max 36), 280 cases configuring wholly through
helpers. Override_arg 116/65 (53 distinct keys, 4
long-form incl. 2 inline --config=; forms bool 44,
string 37, bare 17, dynamic 9, table 5, number 3,
array 1; default_permissions:string 7; 6 git -c
user.name/email and 34 non-key=value -c literals
excluded and counted). Feature_toggle_arg 7/3
(enable 4, disable 3), Profile_arg 6/6 (work 3;
1 dynamic excluded). Toml_section 105/60 from 90
TOML-shaped literals ([features] 18, [projects.{}]
7, [[environments]] 3 array-of-tables) and
Toml_key 243/70 (89 distinct, 13 quoted;
cli_auth_credentials_store:string 18; forms string
153, bool 60, dynamic 12, table 7, array 6, number
5; 9 non-configuration TOML-shaped literals
excluded: execpolicy prefix_rule x2, git-credential,
env assignments, python script, [PID]/[HOME] x2/
[thread-id] placeholders). Config_path 117/85
(config.toml 106, .codex/config.toml 9,
managed_config.toml 2; 74 write-context).
Builder_config 13/5 (with_root_config 6); zero
census with_config/write_config/requirements.toml.
Deepened in codex_cli_live_test_configuration_
surface (1,336 lines, typed kind variants, wired
into codex_cli_selftest: 901 checks, 0 failures;
dune build -j 2, isolated build dir +
TMPDIR=~/workspace/.tmp-cache). Goldens pin exact
set equality against the round-2 registry, every
aggregate and per-domain split, override/seed/path
overlaps and detail shapes. Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); configuration-surface data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
Values deliberately not copied, only keys, sections
and value forms.

## Completeness deepening round 17: unit-test environment + configuration surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the shallow environment/configuration surface
of the 447 unit tests (cli/src 357 + exec/src 76 +
arg0/src 14), previously pinned by assertion arms,
outcome ontology, failure channels, filesystem
fixture, process lifecycle and JSON surface, while
the 424 live tests got environment (round 15) and
configuration (round 16) -- the unit analogue was
missing.  Independently re-extracted from upstream
52baeae bodies (string/comment/raw-string aware;
extracted (file, name) set equals the assertion
registry exactly, 447 cases, no duplicates): 242
entries in 77 cases (cli 204/58, exec 33/15, arg0
5/4; max 20), 370 cases taking environment and
configuration wholly through helpers.  Environment
reads are the re-exec child gate, not ambient
probing: Env_read 5/5 all var_os (dynamic:CHILD 3,
SystemRoot 2), Env_probe 13/10 always std::env::-
qualified (current_exe 5, split_paths 3, current_
dir/join_paths 2, consts::OS 1); zero census
set_var/remove_var/vars/vars_os/env!/option_env!/
.envs(/temp_env/with_var -- no unit case mutates
its own process environment.  Command_env_set 8/3
(dynamic:CHILD:literal 3, CODEX_HOME:path 2),
Command_env_remove 1 and sole Env_clear 1 in the
daemon-update case.  Override_arg 9/5 (2 long-form;
3 non-key=value -c excluded) vs Expected_override
35/15 demanded side (features.unified_exec:bool 8,
approve-for-me string trio 5 each; forms string 15,
bool 13, bare 6, dynamic 1).  Feature_toggle_arg
5/5 (enable 2), Profile_arg 8/5 (work 6).
Toml_section 29/17 ([application.network(.domains)]
5 each, no array-of-tables) and Toml_key 73/21
(required:bool 8, 15 quoted; string 51, bool 12,
dynamic/array 5; 5 placeholder/help literals
excluded).  Config_path 20/17 (config.toml 12,
requirements.toml 7, work.config.toml 1; 7 write-
context; no managed_config.toml).  Toml_parse
13/12 all cli (McpServerConfig 8, turbofish
ConfigRequirementsToml 2).  Builder_config 22/22
(codex_home 20, loader_overrides 2).  Deepened in
codex_cli_unit_test_environment_configuration_
surface (1,049 lines, typed kind variants, wired
into codex_cli_selftest: 921 checks, 0 failures;
dune build -j 2, isolated build dir +
TMPDIR=~/workspace/.tmp-cache).  Goldens pin exact
set equality against the assertion registry, every
aggregate and per-area split, re-exec/override/seed
overlaps and detail shapes.  Remaining
untranscribed cli surface: none known; correctness
replay of the 447 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); environment/configuration data
is upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  Values deliberately not
copied, only keys, sections, env names and forms.

## Completeness deepening round 18: unit-test network surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the shallow network surface of the 447 unit
tests (cli/src 357 + exec/src 76 + arg0/src 14),
previously pinned by assertion arms, outcome ontology,
failure channels, filesystem fixture, process lifecycle,
JSON surface and environment/configuration (round 17),
while the 424 live tests got the network surface in
round 14 -- the unit analogue was missing.
Independently re-extracted from upstream 52baeae bodies
(string/comment/raw-string aware; extracted (file, name)
set equals the assertion registry exactly, 447 cases,
no duplicates): 216 entries in 61 cases (cli 213/58,
exec 3/3, arg0 none; max 20), 386 cases naming no
in-body network peer, and only 14 standing up or talking
to a real peer -- 47 carry Url_literal entries alone.
Wiremock peer is 4 cases against 90 live server starts:
Server_start/Mock_given/Respond_with/Mount 4 each, equal
in every case (mount server 3, proxy 1; 1 wiremock::
qualified chain); Matcher 8/4 (method:GET 2, HEAD/any,
path bundle + path:format, header:authorization +
header:chatgpt-account-id); Template_new 10/4 (200 x5,
407 x2; 7 bound in the version-probe table, 1 dynamic:
response respond_with) and Response_builder 6/2
(set_body_json 2, string/bytes/insert_header:Location/
set_delay:secs:6); Mock_expect 1, Received_requests 2,
Server_verify 1, Server_uri 5/4.  Raw sockets 9 cases:
Socket_bind 9 all TcpListener 127.0.0.1:0 (bare 5, std 3,
tokio 1), Socket_local_addr 9 same cases,
Socket_configure 4 set_nonblocking(true), Socket_accept
8/7 of which 4 are the error-asserted WouldBlock
no-connect proof, Respond_once 4/2, Socket_io 5/2,
Client_request 2; zero census TcpStream, UnixListener/
Stream, UdpSocket, reqwest, hyper, connect/accept_async,
mount_as_scoped, start_mock/sse_server.  Raw_http 8/4
(responses 404 x3, 405 x2, 401; request:HEAD/GET) and
Status_code 3/1.  Url_literal 115/57 scheme://host only
(39 distinct; https 65, unix 14, http 12, ws 11, wss 8,
stdio/codex 2, ftp 1; example-shaped 56, loopback 14,
empty 11, dynamic {..} 10, .sock 7; 11 in 4 cases carry
userinfo -- flagged, userinfo stripped, unlike live).
Deepened in codex_cli_unit_test_network_surface
(1,038 lines, typed kind variants, wired into
codex_cli_selftest: 942 checks, 0 failures;
dune build -j 2, isolated build dir +
TMPDIR=~/workspace/.tmp-cache).  Goldens pin exact set
equality against the assertion registry, every aggregate
and per-area split, given/respond/mount and bind/
local-addr identities, overlaps and detail shapes (no
detail carries userinfo).  Remaining untranscribed cli
surface: none known; correctness replay of the 447 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex unit-test
surface); network-surface data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.  Header
values, bodies, URL paths and userinfo deliberately
not copied, only header keys and URL hosts.

## Completeness deepening round 19: unit-test async/time/concurrency surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the shallow execution surface of the 447 unit
tests (cli/src 357 + exec/src 76 + arg0/src 14),
previously pinned by assertion arms, outcome ontology,
failure channels, filesystem fixture, process lifecycle,
JSON surface, environment/configuration (round 17) and
network (round 18) -- how the cases themselves run,
await, spawn, signal and bound time was missing.
Independently re-extracted from upstream 52baeae bodies
(string/comment/raw-string aware; extracted (file, name)
set equals the assertion registry exactly, 447 cases, no
duplicates): 247 entries in 92 cases (cli 213/80, exec
30/11, arg0 4/1; max 16), 355 cases purely synchronous.
88 cases are tokio::test async fn (1 start_paused, the
MCP HEAD-timeout case, sole Time_advance) and all await;
the 89th awaiting case is the sync arg0 guard case via
the sole Block_on.  Await_point 170/89 (45
?-propagated; 47 distinct callee heads, build 26,
insert_thread_row 12, new 11; 72 cases await alone) and
Async_block 7/6 (1 move).  Spawn_task 7/7
(std::thread::spawn 3 each closed by Thread_join on the
spawn-bound handle, tokio::spawn 3 on Pending_future
4/3, spawn_blocking 1), Join_macro 3 all tokio::join!,
Abort_task/Yield_now/Mutex_create 1 each; zero census
select!, try_join!, JoinSet, spawn_local, RwLock,
Barrier, Notify, Semaphore, futures::, Waker.
Channel_create 5/4 all fully qualified (watch 3,
oneshot 1, std mpsc 1; no broadcast/unbounded),
Channel_send 9/6 (response 4, stop_tx 2, chained
client send 2), Channel_recv 6/2 (commands 5 awaited).
Duration_ctor 16/14 (from_secs 12, from_millis 4),
Timeout_call 8/8 (tokio::time 6; 5s x3, 1s x3; every
one awaited), Sleep_call 2 both std::thread::sleep
(zero tokio sleep/interval/deadline), Instant_now +
Elapsed_check 1 pair; zero SystemTime::now/Utc::now/
Local::now/UNIX_EPOCH -- no unit case reads a wall
clock.  Deepened in codex_cli_unit_test_async_time_
surface (1,036 lines, typed kind variants, wired into
codex_cli_selftest: 961 checks, 0 failures;
dune build -j 2, isolated build dir
+ TMPDIR=~/workspace/.tmp-cache).  Goldens pin exact set
equality against the assertion registry, every aggregate
and per-area split, timeout/await, spawn/join and
pending/spawn identities, overlaps and detail shapes.
Remaining untranscribed cli surface: none known;
correctness replay of the 447 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex unit-test
surface); async/time/concurrency data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
Awaited arguments and channel payloads deliberately not
copied, only callee heads, receiver names and budgets.

## Completeness deepening round 20: live-test fixture/helper definition surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the live/fixture surface.  Rounds 2 and 4-10
and 14-16 pinned the 424 live cases by outcome,
failure channel, stimulus, expected output, exit
status, filesystem fixture, JSON, process lifecycle,
network, environment and configuration, but every
round extracted case bodies only -- the fixture and
helper definitions the cases drive were never
transcribed, including the 4 support files holding
no case (cli/tests/common/remote_exec.rs,
cli/tests/app_server_daemon/support.rs,
exec/tests/all.rs, exec/tests/suite/mod.rs).
Independently re-extracted from upstream 52baeae
over all 67 live-test .rs files (63 registry + 4
support; string/comment/raw-string aware): 240
non-test items in 46 files (21 registry files define
nothing outside their cases), reconciling exactly
565 line-anchored fn definitions = 424 cases + 141
helpers.  Helper_fn 141 (async 55; free 123, &self
13, &mut self 4, mut self 1; params 0/1/2/3/4/5/6 =
31/57/31/7/10/3/2; returns Result<()> 24,
Result<assert_cmd::Command> 16, () 14, Result<Value>
7), Fixture_const 40 (&str 36, Duration 3 all
from_secs(30), &[u8] 1; values not copied),
Module_decl 29 (file 22, #[path] 7, inline 0),
Impl_block 12, Fixture_struct 10 (7 named-field
fixtures, 3 tuple:1), Fixture_enum 7, Type_alias 1;
zero trait/union/static.  Domains: integration 156,
exec 40, support 37, doctor 7; pub 13; cfg-gated 17
(unix 7, linux 6, macos 4; LOOPBACK and
sandbox_available each under both macos/linux
gates).  Parenting: top-level 193, impl 29, fn 18
(15 in cases, 3 in scenario helpers); longest
helpers worktree_start_and_fork 918 lines and
daemon_startup 736; 5,915 spanned lines total.
Same-file uses 1,331 (heaviest
RemoteMarketplaceFixture::new 73, ::success 60,
CloudManagedConfigFixture::output 44); 7 named
zero-use items, each explained (drop x3
trait-invoked, 3 support helpers called cross-file,
LAUNCHER only inside a format string).  Sole
on-disk fixture data file exec/tests/fixtures/
apply_patch_freeform_final.txt include_str!-ed once;
content already pinned by round 6, not copied.
Deepened in codex_cli_live_test_fixture_surface
(1,167 lines, typed kind/domain variants, wired
into codex_cli_selftest: 1,001 checks, 0 failures;
dune build -j 2, isolated build dir
+ TMPDIR=~/workspace/.tmp-cache).  Goldens pin every
aggregate, the 565 = 424 + 141 reconciliation, the
46 = 42 registry + 4 support file relation,
parenting, cfg and detail shapes.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); fixture/helper definition data
is upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  Constant values and fixture
payloads deliberately not copied.

## Completeness deepening round 21: unit-test fixture/helper definition surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the unit/fixture surface.  Rounds 17-19 pinned
the 447 unit cases (cli/src 357 + exec/src 76 +
arg0/src 14, 49 files) by environment/configuration,
network and async/time, and round 20 transcribed the
live-test fixture/helper definitions, but every unit
round extracted case bodies only -- the helper and
fixture definitions the cases drive, and the module
wiring mounting the test files, were never
transcribed.  Independently re-extracted from upstream
52baeae over the test scope of the 49 registry files
(whole file for the 28 *_tests.rs, #[cfg(test)] mod
tests body for the 21 inline files, container mod not
an item) plus the 28 #[path] wiring declarations
wherever declared (string/comment/raw-string aware;
extracted case set equals the assertion registry
exactly, 447 cases, no duplicates): 108 non-case items
in 41 files, reconciling exactly 501 fn definitions
in test scope = 447 cases + 54 helpers.  Helper_fn 54
(async 6; free 41, &self 8, &mut self 4, &'a self 1;
params 0/1/2/3/4/6 = 17/19/8/6/3/1; returns () 13,
HumanOutputOptions 4, String 3), Module_decl 28 (all
#[path] wiring mounting a *_tests.rs file, 20 named
tests + 8 named for their file; no file/inline mod),
Fixture_const 12 (&str 11, u32 1; CHILD x4 and
PROMPT x4 all fn-parented,
CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS twice
at top level; values not copied), Impl_block 6 (4
trait impls, no Drop), Fixture_struct 6 (all
named-field), Fixture_enum 1 (Failure), Type_alias 1
(Writer, inside the MakeWriter impl); zero
trait/union/static/macro_rules and zero pub items.
Areas cli 82, exec 22, arg0 4; cfg-gated 29 (28
wiring: 27 cfg(test) + 1 cfg(all(test, unix)) for
daemon_update_tests, plus write_macos_bundle under
cfg(target_os = "macos")).  Parenting top-level 85,
impl 15, fn 8 (every fn-parented item a const; no
struct/enum/impl inside a case or helper); longest
sample_report 111 lines, 1,074 spanned lines total.
Same-file uses within test scope 333 (heaviest
assert_detail 30, app_server_from_args 22,
finalize_resume_from_args 15); 10 named zero-use
items, each explained (9 trait-invoked,
CURRENT_SESSION only inside a format string).  21 of
49 registry files define an item (login.rs only its
2 wiring decls), 28 define nothing outside their
cases, 20 wiring-only parent files outside the
registry.  Deepened in
codex_cli_unit_test_fixture_surface (826 lines, typed
kind/area variants, wired into codex_cli_selftest:
1,050 checks, 0 failures; dune build -j 2, isolated
build dir + TMPDIR=~/workspace/.tmp-cache).  Goldens
pin every aggregate, the 501 = 447 + 54
reconciliation, the 41 = 21 registry + 20 wiring-only
file relation, parenting, cfg and detail shapes.
Remaining untranscribed cli surface: none known;
correctness replay of the 447 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); fixture/helper definition data
is upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  Constant values and fixture
payloads deliberately not copied.

## Completeness deepening round 22: live-test import surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the live/dependency surface.  Rounds 2 and
4-10, 14-16 and 20 pinned the 424 live cases (doctor
18 + integration 270 + exec 136) by outcome, failure
channel, stimulus, expected output, exit status,
filesystem fixture, JSON, process lifecycle, network,
environment, configuration and fixture/helper
definitions, but the use declarations every case and
helper stands on were never transcribed.
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (63 registry + 4 support;
string/comment/raw-string aware; an independent
line-anchored grep census reconciles exactly): 967
use declarations in 64 files, 968 imported leaves --
one leaf per declaration, fully spelled, every
declaration single-line.  External_root 835, Std_root
130 (all std, zero core/alloc), Super_root 2; zero
census crate::, self::, extern crate and pub use.
45 distinct roots (std 130, wiremock 104,
codex_app_server_protocol 84, core_test_support 77,
anyhow 68, tokio 67, serde_json 53,
pretty_assertions 46), 341 distinct spelled paths
(pretty_assertions::assert_eq 45, anyhow::Result 34,
tempfile::TempDir 33).  Braced group exactly 1
(base64::{Engine, engine::general_purpose::STANDARD},
fn-parented in daemon_startup, sole 2-leaf decl),
glob 4, alias 24 (9 trait imports aliased to _).
Top-level 881, fn-parented 86 in 17 enclosing fns
(integration 46, exec 40; doctor and support import
only at top level); no mod/impl/trait-parented use.
Domains integration 608/38 files, exec 284/22,
doctor 40/2, support 35/2; heaviest file
event_processor_with_json_output.rs 85.  3 files
import nothing: arg0_dispatch.rs (sole registry file
with no use) and support wiring exec/tests/all.rs +
exec/tests/suite/mod.rs.  Cfg-gated 21 (cfg(unix) 11,
macos 6, not(windows) 2, linux 1, not(unix) 1).
Deepened in codex_cli_live_test_import_surface
(1,445 lines, typed kind/domain variants, wired into
codex_cli_selftest: 1,095 checks, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=
~/workspace/.tmp-cache).  Goldens pin every
aggregate, the 64 = 62 registry + 2 support file
relation, root/detail heavies, parenting, cfg and
shape/flag agreement.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); import data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.

## Completeness deepening round 23: unit-test import surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the unit/dependency surface.  Rounds 17-19
and 21 pinned the 447 unit cases (cli/src 357 +
exec/src 76 + arg0/src 14, 49 files) by
environment/configuration, network, async/time and
fixture/helper definitions, and round 22 transcribed
the live-test imports, but the use declarations every
unit case and helper stands on were never
transcribed.  Independently re-extracted from
upstream 52baeae over the test scope of the 49
registry files (whole file for the 28 *_tests.rs,
#[cfg(test)] mod tests body for the 21 inline files;
string/comment/raw-string aware; scope reconciles
exactly with round 21 -- 501 fn definitions = 447
cases + 54 helpers, 447 test attributes -- and an
independent line-anchored census reconciles 226
*_tests.rs + 111 inline): 337 use declarations in
all 49 files, 337 imported leaves -- one leaf per
declaration, fully spelled, every declaration
single-line, no braced group anywhere.  Super_root
103 (super::* glob 25, super::CheckStatus 6),
External_root 180, Std_root 51 (all std, zero
core/alloc), Crate_root 3; zero census self::,
extern crate and pub use.  34 distinct roots
(pretty_assertions 43, codex_protocol 25, wiremock
15), 193 distinct spelled paths
(pretty_assertions::assert_eq 43).  Glob 25, every
one super::*; alias 3 (2 trait as _, 1 rename).
Top-level 325, fn-parented 12 in 5 enclosing fns
(heaviest version-probe case 7).  Areas cli 246/41
files, exec 66/6, arg0 25/2; heaviest file
event_processor_with_human_output_tests.rs 32.
Cfg-gated exactly 2, both cfg(windows) arg0 std
windows extension traits.  Deepened in
codex_cli_unit_test_import_surface (753 lines, typed
kind/area variants, wired into codex_cli_selftest:
1,138 checks, 0 failures; dune build -j 2, isolated
build dir + TMPDIR=~/workspace/.tmp-cache).  Goldens
pin every aggregate, the 49-file exact relation
against the round-19 registry, root/detail heavies,
parenting, cfg and shape/flag agreement.  Remaining
untranscribed cli surface: none known; correctness
replay of the 447 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); import data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.

## Completeness deepening round 24: live-test attribute surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the live/annotation surface.  Rounds 2 and
4-10, 14-16, 20 and 22 pinned the 424 live cases
(doctor 18 + integration 270 + exec 136) by outcome,
failure channel, stimulus, expected output, exit
status, filesystem fixture, JSON, process lifecycle,
network, environment, configuration, fixture/helper
definitions and imports, but the attribute layer
every case, helper and file stands under was never
transcribed as its own surface (round 2 recorded
only per-case kind and cfg gate).  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (63 registry + 4 support;
string/comment/raw-string aware; a line-anchored
census reconciles exactly 579 outer attributes, the
31 inner #![...] being precisely what it cannot
see): 610 attributes in 66 files, only
cli/tests/common/remote_exec.rs carrying none.
Heads tokio::test 284, cfg 162, test 140, allow 12,
path 7, derive 3, cfg_attr 2 -- seven heads, 32
distinct bodies; zero census ignore (both ignores
ride inside cfg_attr(windows, ignore = ...), the
sole multiline attributes, reasons verbatim),
should_panic, doc, inline, must_use, deprecated.
Test attributes are the registry: 140 + 284 = 424,
target fn set and per-case kind (Sync 140,
Tokio_current 189, Tokio_multi 95 = w2 89/w4 5/w1 1)
equal to round 2 exactly.  Inner 31 in 25 files:
cfg 19 whole-file gates and allow 12 (every allow
inner, no item-level lint suppression), 6 exec
suite files carrying both.  Outer cfg 143 by target
fn 57 (47 cfg-gated cases matching round 2 + 10
helpers), let 29, use 21, if 10, expr 6, block 4,
macro 3, mod 3, const 2, tuple element 2, statement
2, variant/arm/enum/impl 1 each; complementary cfg
pairs on same-named let/const are alternatives, not
stacks.  Stacking 51 adjacent outer pairs, never a
triple (cfg+tokio 22, tokio+cfg 18, cfg+test 7,
cfg+path 2, test/tokio+cfg_attr 1 each; #[path]
under a whole-file inner cfg is not a stack).
Placement top-level 551, fn-parented 58,
enum-parented 1.  Domains integration 380/39 files,
exec 194/22, doctor 30/2, support 6/3 (no support
test attribute).  Deepened in
codex_cli_live_test_attribute_surface (1,180 lines,
typed kind/domain variants, wired into
codex_cli_selftest: 1,188 checks, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=
~/workspace/.tmp-cache).  Goldens pin every
aggregate, the 66 = 63 registry + 3 support file
relation, exact test-target set and kind agreement
against round 2, stacking, parenting and shape/flag
agreement.  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); attribute data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.

## Completeness deepening round 25: unit-test attribute surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the unit/annotation surface.  Round 24
transcribed the live-test attribute layer, and rounds
17-19, 21 and 23 pinned the 447 unit cases (cli/src
357 + exec/src 76 + arg0/src 14, 49 files) by
environment/configuration, network, async/time,
fixture/helper definitions and imports, but the unit
attribute layer and the mounting attributes wiring
the test modules in were never transcribed.
Independently re-extracted from upstream 52baeae
over the test scope of the 49 registry files (whole
file for the 28 *_tests.rs, #[cfg(test)] mod tests
body for the 21 inline files) plus the mounting
attributes in the 69-file universe (49 registry + 20
wiring-only parents), string/comment/raw-string
aware -- the r"..." raw strings in desktop_app/
windows.rs and doctor/output.rs initially hid their
26 cases from a hash-only raw-string mask, caught by
exact reconciliation against the registry, and a
whole-tree line census over cli/src + exec/src +
arg0/src reconciles exactly (#[test] 359,
#[tokio::test 88, #[ignore 1, #[path 28,
#![cfg(test)] 6, #[cfg(test)] 48 -- nothing outside
scope, no漏登记): 562 attributes in all 69 files,
485 test-scope + 77 mounting (28 wiring cfg + path
pairs + 21 inline cfg(test) gates).  Heads test 359,
tokio::test 88 (87 bare + 1 start_paused, zero
multi_thread), cfg 83, path 28, derive 3, ignore 1;
zero census allow, cfg_attr, should_panic, doc,
inline, must_use, deprecated -- six heads, 44
distinct bodies.  Test attributes are the registry:
359 + 88 = 447, target set and per-case kind equal
to round 19 exactly; 23 cfg-gated cases (cfg + test
13, cfg + tokio::test 8, test + cfg 2).  The sole
bare ignore in either suite (live ignores ride
inside cfg_attr) gates blocked_probe_fixture, reason
verbatim, stacked under its test attribute -- that
gate was registered nowhere before this round.
Mounting cfg(test) 48 (27 wiring + 21 inline,
matching round 19's 48 sites) + cfg(all(test, unix))
1 for daemon_update_tests; inner attributes 6, all
cfg(test) at line 1 of a *_tests.rs, no inner allow.
Test-scope cfg 34: fn 24 (23 cases + macos-only
helper write_macos_bundle, sole unstacked), crate 6,
use 2 (cfg(windows) arg0 traits, matching round 23),
let 2 (complementary cwd pair, only fn-parented
attributes).  Stacking 52 adjacent pairs, never a
triple (cfg + path 28, cfg + test 13, cfg + tokio 8,
test + cfg 2, test + ignore 1); no multiline
attribute.  Areas cli 448, exec 90, arg0 24;
heaviest cli/src/main.rs 138.  Deepened in
codex_cli_unit_test_attribute_surface (1,142 lines,
typed kind/area variants, wired into
codex_cli_selftest; dune not run this round per
instruction -- standalone ocamlc typecheck of the
module against the round-19 registry plus its 42
goldens run clean, 0 failures; selftest total
expected 1,188 + 42 = 1,230 checks).  Goldens pin
every aggregate, the 69 = 49 registry + 20
wiring-only file relation, exact test-target set
and kind agreement against round 19, stacking,
parenting and shape/flag agreement.  No production
deviation found this round.  Remaining
untranscribed cli surface: none known; correctness
replay of the 447 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
unit-test surface); attribute data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.

## Completeness deepening round 26: live-test helper-body async/time surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Round 10 transcribed
the async/time/concurrency surface of the 424 live case
bodies and rounds 20/22/24 the helper definitions,
imports and attributes, but no round extracted the
bodies of the 141 helper fns the cases drive -- the
scenario helpers where the daemon/worktree/queue
polling loops, select! relays and timeout budgets
actually live.  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set
equals the round-20 Helper_fn set on file/name/line,
and the same extractor over case bodies reproduces
round 10 exactly -- Await 930/235, spawn 11/8, timeout
52, sleep 18, Instant::now 12, select! 3, channel
create 2 / recv 6, abort 3): 331 entries in 57 helpers,
84 purely synchronous with no clock/concurrency peer.
All 55 async helpers await (integration 39, exec 14,
doctor 1, support 1, matching round 20); exactly 2
sync helpers carry entries, both clock-only (support
wait_for_exit thread-sleep poll, doctor command
assert_cmd .timeout).  Domains integration 272/39,
exec 38/14, support 17/2, doctor 4/2; max 96 in
worktree_start_and_fork.  Await_point 191/55 (80
?-propagated, 59 heads: timeout 25 -- every
Timeout_call awaited -- mount 24, send 20, received_
requests 11; 2 var awaits, 1 block), Async_block
17/11 (move 2, both tokio::spawn bodies), Spawn_task
2 both tokio::spawn (zero thread spawn/spawn_blocking
in helpers), Abort_task 1, Join_macro 1 try_join!,
Select_macro 7/5 all tokio::select! (case bodies
carry only 3 -- the relay loops live in helpers),
Channel_create 3 all tokio::sync::mpsc::unbounded_
channel, Channel_send 23/7 (only 3 mpsc sends, exactly
the never-awaited ones; 20 awaited writer/websocket/
relay sends, chained:writer_sender 11), Channel_recv
13/5 (stdout 9; 5 awaited, 7 select! arms, 1 try_recv).
Duration_ctor 33/16 (from_secs:30 9, :10 6, :45 4, 1
conditional if:90/45), Timeout_call 25/16 (qualified
17, bare 8, const:TEST_TIMEOUT 2) plus Timeout_at_call
2 (bare timeout_at(var:deadline) in check_sigterm_
cleanup, a form no case body uses) and Timeout_config
1, Sleep_call 6/6 (tokio millis 5 vs sole std::thread
::sleep 50 in support), Instant_now 4/3 (sole tokio::
time::Instant::now deadline) with Elapsed_check 1,
Wall_clock_now 1 (chrono::Utc::now; zero SystemTime
in helpers).  Zero census: Thread_join, Mutex_create,
Yield_now, Block_on, Pending_future, Time_advance,
JoinSet, spawn_local, futures::, sleep_until, interval
-- helpers never drive a runtime.  Deepened in
codex_cli_live_test_helper_async_time_surface (879
lines, typed kind/domain variants, wired into
codex_cli_selftest; dune not run this round per
instruction -- standalone ocamlc typecheck against the
round-20 registry plus its 25 goldens run clean, 0
failures; selftest total expected 1,230 + 25 = 1,255
checks).  Goldens pin every aggregate, the exact
round-20 row-set equality, per-domain splits, the
timeout/send/recv await identities, overlaps and
detail shapes.  No production deviation found this
round.  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper async/time data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.  New-write
share: 100%.

## Completeness deepening round 27: live-test helper-body filesystem-fixture surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Round 8 transcribed
the filesystem-fixture surface of the 424 live case
bodies and rounds 20/22/24/26 the helper definitions,
imports, attributes and helper-body async/time
surface, but no round extracted the on-disk state the
141 helper fns themselves seed, read back or demand
absent -- the packaged-daemon, worktree and
daemon-startup scenario builders where most fixture
trees are actually planted.  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent;
the fn census reconciles exactly 565 = 424 cases +
141 helpers with no unclassified fn, the row set
equals the round-20 Helper_fn set and the round-26
rows on file/name/line with async agreement, and the
same extractor over case bodies reproduces round 8
kind-for-kind -- Join_segment 503, Write_file 212,
Exists_probe 69 with the same negation split, every
other round-8 kind exact): 409 entries in 52
helpers, 89 planting nothing in-body.  Sync-led,
unlike the async surface: 33 of 86 sync helpers
carry entries against 19 of 55 async.  Domains
integration 338/36, exec 25/10, support 22/3, doctor
24/3; 39 files define helpers, 24 carry entries; max
74 in worktree_start_and_fork, then
packaged_daemon_launch 67 and daemon_startup 57 --
the three scenario builders hold 198 of the 409.
Tempdir_new 35/24 (TempDir::new 27, tempfile::tempdir
4, tempfile::Builder::new 3 -- every Builder chain
ends in .tempdir_in("/tmp") -- tempfile::tempdir_in
1).  Join_segment 165/35 (70 distinct, longest 40,
config.toml 19 in 17 helpers, plugins 10, current
and .codex/config.toml 8 each; 5 string joins
excluded and counted), Join_dynamic 22/12
(CONFIG_TOML_FILE 4, 2 if-cfg!(windows)
codex.exe/codex pairs, 5 format! templates).
Write_file 61/28 (std::fs 39, fs 22),
Create_dir_all 18/12, Create_dir 9/5, Remove_file
7/3, Symlink_create 5/4 (every one std::os::unix::
fs::symlink), Hard_link_create 5/5 -- a kind round 8
never needed, no case body hard-links --
Write_executable 3/2 and Copy_executable 2/2 (both
codex_utils_cargo_bin); 4 helpers pair a symlink
with a hard link (the cfg(unix)/cfg(not(unix))
managed-binary install), 15 both take a tempdir and
write, 23 write under a joined segment.  Read_bytes
18/6, Read_to_string 9/9, Read_link 2/1 (the
daemon_startup /proc exe+cwd pair),
Canonicalize_path 19/6 (18 method .canonicalize()
against 1 std::fs::canonicalize), File_open 1
(std::fs::File::open; the sole OpenOptions in helper
bodies is a tokio pipe, not fs).  Exists_probe 25/8,
18 negated (exists 16, both try_exists socket polls)
against 7 asserted -- the must-not-exist surface; 4
helpers both write and demand some path absent.
Is_file_probe 2, both on DirEntry file_type() while
scanning session dirs (1 negated), never on a path;
Is_dir_probe 1 asserted.  Zero census: Rename_path,
Copy_file, Remove_dir, Remove_dir_all,
Set_permissions, Read_dir, Metadata_probe,
File_create, Is_symlink_probe, tokio::fs of any
kind, NamedTempFile -- helpers plant and probe, they
never rename, copy or chmod.  Outside the taxonomy,
counted: Path::new 8 in 1 helper, PathBuf::from 2,
.path() 128 in 40, .push( 14 (all vec/args),
.parent()/.file_name() 3 each, zero .extension()/
.with_extension()/.metadata().  Deepened in
codex_cli_live_test_helper_filesystem_surface (954
lines, typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,255 + 25 =
1,280 checks).  Goldens pin every aggregate, the
exact round-20/round-26 row-set equality and async
agreement, per-domain splits, the negation split,
overlaps and detail shapes.

Recheck of round 8 against this extractor
(registered, round 8 not rewritten): its 1,240
entries reproduce exactly except 25 forms outside or
missed by its taxonomy -- tempfile::tempdir_in 2 in
case bodies (remote_exec, statsig_startup) spelled
but never registered, method .canonicalize() 21,
Write_executable 1 and Copy_executable 1; and its
File::open / File::create details normalise away the
std::fs:: prefix spelled upstream (4 each), where
this module keeps the spelling verbatim.  No
production deviation found this round.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper filesystem-fixture data
is upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.

## Completeness deepening round 28: live-test helper-body JSON surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Round 9 transcribed
the JSON structured-data surface of the 424 live case
bodies and rounds 20/22/24/26/27 the helper
definitions, imports, attributes and helper-body
async/time and filesystem-fixture surfaces, but no
round extracted how the 141 helper fns themselves
build, parse and navigate JSON -- the queue/worktree
RPC relays, the metric-point walker and the daemon
lifecycle readers.  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set
equals the round-20 Helper_fn set and the round-27
rows on file/name/line with async agreement, and the
same extractor over case bodies reproduces round 9
entry for entry -- all 424 cases, 1,047 entries, zero
sequence diffs): 275 entries in 38 helpers, 103
building and reading no JSON in-body.  Async-led,
unlike the filesystem surface: 23 of 55 async helpers
carry entries against 15 of 86 sync.  Domains
integration 223/27, exec 47/8, support 4/2, doctor
1/1; 39 files define helpers, 19 carry entries; max
89 in worktree_start_and_fork, then
respond_to_queue_request 31 and assert_metric_point
21 -- the three payload walkers hold 141 of the 275.
Parse_slice 14/9, Parse_str 12/9, Parse_value 1 and
Parse_reader 1 -- a kind round 9 never needed, no
case body reads JSON from a reader; always
serde_json::-qualified, turbofish Value 3 +
serde_json::Value 1, inferred 24 of 28.  Json_macro
39/16 (14 serde_json::json!, 25 bare; object:<first
key> 36 with 22 distinct first keys, config_toml 7,
id 5, plus object:empty-or-dynamic 1,
object:dynamic:flag 1 -- the {(flag): false}
dynamic-key form no case body uses -- and string 1;
no array/bool/number/null/bare-dynamic shape).
Serialize 11/6 (to_string 6, to_vec 5; no pretty or
to_writer).  Index_key 109/15 (integration 104, exec
4, support 1; 42 distinct keys, longest 23, id 7,
name/method 6; 5 single-string array literals
excluded by receiver context, reconciling the raw
114 census), Index_position 11/4 ("0" 7, "1" 4; 9 in
exec), Get_key 15/6 (exec 12 of 15, every key
literal, type 5, payload 3).  Accessor 55/13, all
method form (as_str 27, as_array 24, as_i64 2,
as_u64 1, is_null 1; no Value:: path form, no
as_object/as_bool/pointer).  Value_variant 7/3
(Bool 5, 2 qualified; String 2).  Zero census:
To_value, Get_mut, Contains_key.  Outside the
taxonomy, counted: serde_json::Value type mentions
7/4, serde_json::Result 1, zero serde_json::Map or
use serde_json in bodies, set_body_json 17 mounts
(argument json! counted), .insert( 28/4 env/tag
maps, dynamic index [ident] 1 real.  Deepened in
codex_cli_live_test_helper_json_surface (914 lines,
typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,280 + 25 =
1,305 checks).  Goldens pin every aggregate, the
exact round-20/round-27 row-set equality and async
agreement, per-domain splits, the qualification
split, overlaps and detail shapes.

Recheck of round 9 against this extractor
(registered, round 9 not rewritten): its 1,047
entries reproduce exactly except 3 .get_mut( forms
outside its taxonomy -- feedback_with_logs_does_not_
execute_path_helpers (<dynamic>) and the two
mcp_list render cases ("docs") -- spelled but never
registered; Get_mut is a kind here so the helper
zero is pinned.  No production deviation found this
round.  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper JSON-surface data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.

## Completeness deepening round 29: live-test helper-body network / mock-server surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Round 14 transcribed
the network / mock-server surface of the 424 live case
bodies and rounds 20/22/24/26/27/28 the helper
definitions, imports, attributes and helper-body
async/time, filesystem-fixture and JSON surfaces, but no
round extracted the network peer the 141 helper fns
themselves stand up -- the registry-reload, worktree,
OAuth-mount and daybreak scenario builders where most
mock servers are actually mounted.  Independently
re-extracted from upstream 52baeae over all 67 live-test
.rs files (string/comment/raw-string aware, nested fn
bodies excluded from their parent; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set equals the round-20 Helper_fn set and the
round-28 rows on file/name/line with async agreement,
and the same extractor over case bodies reproduces
round 14 entry for entry -- all 424 cases, 1,426
entries, zero sequence diffs): 319 entries in 31
helpers, 110 standing up no network peer in-body.
Async-led, like the JSON surface: 25 of 55 async
helpers carry entries against 6 of 86 sync.  Domains
integration 255/20, exec 38/7, doctor 16/3, support
10/1; 39 files define helpers, 18 carry entries; max
81 in assert_pat_registry_reload, then
worktree_start_and_fork 51 and mount_oauth 18 -- the
three mock-mounting builders hold 150 of the 319.
Server_start 13/11 (MockServer::start 9,
responses::start_mock_server 4; no start_sse_server /
builder / streaming in helpers).  Sockets: bind 2
(TcpListener literal 127.0.0.1:0, tokio::net::
UnixListener socket_path), accept 3 all listener,
handshake 5/2 (accept_async 2, websocket.send
Message::Text 3 all in respond_to_queue_request),
local_addr 1; zero census Socket_connect,
Requests_query, Raw_http, reqwest, hyper, UdpSocket,
peer_addr, TcpStream, UnixStream -- helpers accept
and relay, they never dial or hand-write HTTP.
Mock_given / Respond_with / Mount 25 each in the same
12 helpers, equal in every helper; respond heads
ResponseTemplate::new 18 + wiremock:: 2, closure:move
3, bindings responses/response; Template_new 24/11.
Matcher 65/12 (path 25, method 22,
header:authorization 11, header:chatgpt-account-id 5,
closure 1 -- the mount_oauth .and(move |request:
&wiremock::Request| ..) arm, the move form of round
14's closure matcher, found by independent .and census
-- query_param:scope 1; 11 wiremock::matchers::
qualified; decomposes 25 given heads + 40 .and).
Response_builder 23/11 (set_body_json 17,
set_body_string 2, insert_header x-request-id /
www-authenticate / content-type, set_delay
Duration::from_secs).  Mount_helper only 4/4
(responses::mount_sse_once 2, mount_sse_sequence 1,
fixture.mount_oauth 1; 3 in exec) -- helpers implement
mounts directly instead of calling the mount helpers
cases use.  Mock_expect 10/5 (1 x6, 0, 1.., 2,
expected_requests), Mock_priority 10/2.  Server_verify
4/2, Server_reset 3/2 all plain server (case resets
were all fixture.server), Received_requests 12/7.
Request_inspect 35/16 (uri:server 12, uri:self.server
3, uri:model 2, body:request 6, url.path:request 5 +
url.path:r 2, message_input_texts:user 1,
body_json:request 1; zero headers/header/method/
request query_pairs).  Sse_event 15/4, all exec and
all responses::-qualified.  Url_literal 15/9, 7
distinct (http://127.0.0.1:9 x8, github.com 2,
chatgpt.com, unix 2, ws 1, bare http://; doctor holds
7).  Outside the taxonomy, counted:
authorization_url.query_pairs() 2, query_pairs_mut()
1, Url::parse 2, form_urlencoded::parse 2,
libc::socketpair 2, RemoteAppServerClient::connect 1,
websocket.next() 4, app_server_control_socket_path 2,
prepare_private_socket_directory 1, socket_test_home
1, wiremock::Request type mentions 4/3, 18 string
.expect("..") non-mock expects.  Deepened in
codex_cli_live_test_helper_network_surface (987 lines,
typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,305 + 25 = 1,330
checks, 0 failures; dune build -j 2, isolated build
dir + TMPDIR=~/workspace/.tmp-cache, main build dir
locked by a sibling track).  Goldens pin every
aggregate, the exact round-20/round-28 row-set
equality and async agreement, per-domain splits, the
given/respond/mount identity, overlaps and detail
shapes.

Recheck of round 14 against this extractor (registered,
round 14 not rewritten): its 1,426 entries reproduce
exactly, entry for entry in all 424 cases, zero
sequence diffs -- no漏登记 found this round; the one
form added to the extractor, the .and(move |..|)
closure matcher, occurs only in the mount_oauth
helper.  No production deviation found this round.
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper network-surface data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.

## Completeness deepening round 30: live-test helper-body environment + configuration surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds 15/16
transcribed the environment and configuration
surfaces of the 424 live case bodies (373 + 607
entries) and rounds 20/22/24/26-29 the helper
definitions, imports, attributes and helper-body
async/time, filesystem, JSON and network surfaces,
but no round extracted the environment and
configuration the 141 helper fns themselves install
-- the codex_command builders that strip
credentials, the daemon/worktree scenario builders
that assemble an env map and seed config.toml, and
the doctor fixture that plants a PATH of decoy
helpers.  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set
equals the round-20 Helper_fn set and the round-29
rows on file/name/line with async agreement, and the
same extractor over case bodies reproduces rounds
15/16 entry for entry except the漏登记 below): 318
entries in 54 helpers, 87 setting no environment or
configuration in-body; environment kinds 149,
configuration kinds 169.  Sync-led: 32 of 86 sync
helpers carry entries against 22 of 55 async.
Domains integration 247/39, doctor 49/5, exec 15/6,
support 7/4; 39 files define helpers, 30 carry
entries; max 61 in worktree_start_and_fork, then 55
in daemon_startup -- the two scenario builders hold
116 of the 318.  Command_env_set 71/36 (68 literal
keys, 26 distinct, 3 const: in the login
workload-identity builder; forms literal 27, ident
24, path 19, uri 1; CODEX_HOME ident 18 + path 15,
NO_PROXY/no_proxy literal pair 6 each together in
all 6), Command_env_remove 34/9 (29 literal, 3
const:, dynamic:name/key loop removals; credential
trio CODEX_ACCESS_TOKEN 5, OPENAI_API_KEY 5,
CODEX_API_KEY 4 together in 4 helpers; 9 helpers
both set and remove).  Env_map_insert 20 and
Env_map_remove 7 in the same 2 helpers
(daemon_startup, worktree_start_and_fork) -- the
env-map assembly case bodies never needed; inserts
all literal-keyed (TERM:literal 2), removals 5
literal + 2 dynamic:key.  Command_envs 6/4
(envs:&env 4, envs:command.env, envs:get_envs) and
Env_clear 4/2, every clear paired with envs(&env) --
the pair round 15 found helper-only.  Env_overrides
1 dynamic:env_overrides, no literal tuple.
Process_env_read 5/4 all std::env::-qualified (vars
2, split_paths, var_os:PATH,
var:const:IN_SANDBOX_ENV_VAR), Env_macro 1
env!:CARGO_PKG_VERSION; zero census set_var,
remove_var, vars_os, env::home_dir.  Override_arg
8/3 (1 long --config, no inline; log_dir:bare 2;
forms bool 3, bare 2, table 2, string 1; 3 non-
key=value -c excluded and counted),
Feature_toggle_arg 7/2 (enable 4 all worktrees,
disable 3; every toggle helper also overrides),
Profile_arg zero.  Toml_section 25/13 from 27
TOML-shaped literals, 14 distinct, no
array-of-tables ([projects.{}] 5, [features] 4,
[model_providers.local] 3, named-capture
[mcp_servers.{MANAGED_SERVER_NAME}] and
[plugins."{plugin_key}"]), Toml_key 100/18 (44
distinct, 2 quoted "/" roots;
cli_auth_credentials_store:string 10,
chatgpt_base_url:string 6; forms string 66, bool
28, array 4, table 1, dynamic 1).  Config_path
28/18 (config.toml 19, .codex/config.toml 8,
managed_config.toml 1; 24 write-context),
Builder_config 1 (support with_root_config); zero
census with_config, write_config, other with_*
config builders, requirements.toml.  Outside the
taxonomy, counted: std::env::consts::* 4,
current_exe 2, args 1, join_paths 1; 6 single-
key=value literals below the TOML-shaped threshold
(2 of them config.toml writes); 4
.join(CONFIG_TOML_FILE) const paths; 4 snapshot-
placeholder section literals ([AUTHORIZATION_URL]
2, [WORKSPACE], [CODEX_HOME]); 14 file-level TOML
entries in 3 const templates outside any fn.  Deepened
in codex_cli_live_test_helper_environment_
configuration_surface (1,151 lines, typed kind/domain
variants, wired into codex_cli_selftest; selftest
total 1,330 + 25 = 1,355 checks, 0 failures; dune
build -j 2, isolated build dir +
TMPDIR=~/workspace/.tmp-cache).  Goldens pin every
aggregate, the exact round-20/round-29 row-set
equality and async agreement, per-domain splits, the
credential-trio and NO_PROXY pairings, overlaps and
detail shapes.

Recheck of rounds 15/16 against this extractor
(registered, rounds 15/16 not rewritten): round 15's
373 entries reproduce exactly except 8 env-map
operations outside its taxonomy -- Env_map_insert 7
and Env_map_remove 1 in 2 cases
(interactive_tmux_startup_does_not_execute_workspace_
helpers, sandbox_blocks_terminal_input_injection).
Round 16's 607 entries reproduce exactly except 8
entries in 5 cases its section pattern missed
because the section carries a named format capture
-- [projects.{project_key}] + trust_level twice,
[projects.{workspace_key}], [mcp_servers."{name}"]
and [plugins."{PLUGIN_KEY}"] + enabled.  Its 9
excluded non-configuration literals stay excluded.
No production deviation found this round.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper environment/configuration data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Values
deliberately not copied, only keys, sections and
value forms.

## Completeness deepening round 31: live-test helper-body process-launch surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds 5/10
transcribed the stimulus argv and process-lifecycle
surfaces of the 424 live case bodies and rounds
20/22/24/26-30 the helper definitions, imports,
attributes and helper-body async/time, filesystem,
JSON, network and environment/configuration surfaces,
but no round extracted how the 141 helper fns
themselves launch processes -- the codex_command
builders, the packaged-daemon/worktree scenario
launchers and the sandbox spawn helpers where most
Command construction actually lives.  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent;
the fn census reconciles exactly 565 = 424 cases +
141 helpers, the row set equals the round-20
Helper_fn set and the round-30 rows on file/name/line
with async agreement, and the same extractor over
case bodies reproduces rounds 5/10 entry for entry
except the漏登记 below): 287 entries in 59 helpers,
82 launching nothing in-body.  Sync-led: 35 of 86
sync helpers carry entries against 24 of 55 async.
Domains integration 206/40, exec 45/9, support 20/6,
doctor 16/4; 39 files define helpers, 33 carry
entries; max 27 in packaged_daemon_launch, then
daemon_startup 22 and assert_plugin_list_succeeds_
when_stdout_closes_early 18 -- the three launchers
hold 67 of the 287.  Arg 100/25 (50 distinct, 41
flag-like, app-server/daemon 9 each, -c 6, --version
5; dynamic 3 .arg( + 12 literal-free .args(), Arg_
format zero -- helpers never format an argv element).
Command_new 46/41 (bare Command 21, assert_cmd 14,
tokio::process 7, std::process 4; program cargo_bin
24, &codex 4, git/sandbox-exec 2 each), Cargo_bin
29/29 all "codex" (28 qualified, 1 bare), Background_
command zero.  Run_output 31/25 (chain:args 15,
chain:arg 6, field:0 2), Assert_run 1 (helpers return
the command instead of asserting), Run_status 2/1
(check_sigterm_cleanup's mkfifo/kill probes -- a kind
round 10 never had), Spawn_process 5/5 all chain-
receiver, Wait_process 6/5, Wait_with_output 4/4,
Try_wait zero, Wait_for_helper 2 (both wait_for_exit).
Kill_on_drop 8/8 always (true), Kill_process 1,
Signal_send 1 (helper signal(pid, libc::SIGTERM);
its nested-Drop twin counted outside), Drop_value 3,
Close_value 1 (close:db), Pid_probe 6/2 (daemon 5,
3 literal pid-file args).  Stdio_config 20/7
(stdin:null 4, stdout/stderr:piped 3 each, handle
pass-through 4, no file/from; 8 .stderr( predicates
excluded by argument shape), Stdio_take 5/3 (stdout
3, stderr 1 -- a take no case body makes -- stdin 1),
Current_dir 16/15 (3 &-reference).  21 helpers both
construct and pass literal argv, 22 both construct
and run/spawn, 2 both spawn and wait.  Outside the
taxonomy, counted: 1 nested-fn Run_output (field:0
in worktree_start_and_fork's StopDaemon Drop),
.arg0( 1, get_program/get_args/get_envs 1 each,
.terminate() 4, write_all 2, Stdio:: passed as
helper arguments 3, cli.id() 1; zero census
write_stdin, creation_flags, pre_exec, process_group,
setsid, start_kill, wait_timeout.  Deepened in
codex_cli_live_test_helper_launch_surface (929 lines,
typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,355 + 25 =
1,380 checks).  Goldens pin every aggregate, the
exact round-20/round-30 row-set equality and async
agreement, per-domain splits, launch overlaps and
detail shapes.

Recheck of rounds 5/10 against this extractor
(registered, rounds 5/10 not rewritten): round 5's
Arg 1,352 + Arg_format 24 reproduce as 1,351 + 24
with dynamic counts exact (73 non-literal .arg(, 55
literal-free .args(, 2 nested .expect messages) --
the one difference is a nested daemon.pid("app-
server.pid") literal inside .args([..]) in managed_
identity_survives_locale_and_timezone_changes,
counted as argv there, a pid-file argument here; the
other 5 nested literals (cargo_bin("codex"), a
join("executor-only") path, 3 format! argument
templates) are excluded by both.  Round 10's launch
kinds reproduce exactly (Command_new 70, Cargo_bin
60, Assert_run 249, Run_output 118 incl. fixture:args
9 and chain:try 3, Stdio_config 48 with 160 predicate
spellings excluded, every other kind exact) except
Drop_value 22 here against 23 there -- the extra is
the fn drop(&mut self) signature of winget's nested
StopDaemon impl counted as a drop -- and 5 Run_status
forms outside its taxonomy, spelled but never
registered: helper_cwd_symlinks (chain:current_dir),
shutdown_flushes (chain:current_dir x2), sigterm_
interrupts (chain:args), python_getpwuid (chain:arg);
the 1 http response.status() is excluded by receiver.
No production deviation found this round.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper process-launch data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Argv literals are subcommand/
flag words only, no credential values.

## Completeness deepening round 32: live-test helper-body assertion + failure-channel surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds 2/4
transcribed the assert arms, outcome idioms and
failure messages of the 424 live case bodies and
rounds 20/22/24/26-31 the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration
and process-launch surfaces, but no round extracted
how the 141 helper fns themselves assert and fail --
the assert_* scenario helpers, the context chains
that turn a helper Err into the printed diagnosis,
and the wiremock call-count expectations planted
inside fixture builders.  Independently re-extracted
from upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row; the fn census reconciles exactly 565 = 424 cases
+ 141 helpers, the row set and order equal the
round-20 Helper_fn set and the round-31 rows with
async agreement, and the same extractor over case
bodies reproduces rounds 2/4 entry for entry, see
below): 282 entries in 54 helpers, 87 asserting only
through their return value.  Async-led, unlike the
launch surface: 34 of 55 async helpers carry entries
against 20 of 86 sync.  Domains integration 224/30,
exec 47/17, support 7/5, doctor 4/2; 39 files define
helpers, 24 carry entries; max 78 in
worktree_start_and_fork, then packaged_daemon_launch
32 and daemon_startup 23 -- the three scenario
helpers hold 133 of the 282.  Assert arms 135 in 29
helpers: Assert_holds 68/21 (36 custom messages in
16, 18 extra format args), Assert_eq 58/15 (6 custom
in 4), Assert_ne 6/4 (2 custom -- no case body gives
assert_ne! a message), Assert_snapshot 3/2 (2 named
in daemon_startup, 1 inline, no debug/json spelling).
Expect 29/12 (18 literal messages, 11 non-literal
wiremock call-count expectations: 1 x6, 1../2/0,
expected_requests, expected_registry_requests - 1;
7 of the 11 in assert_pat_registry_reload), Unwrap
1, Unwrap_or 7/7 (unwrap_or_default 6, unwrap_or 1,
no literal argument), Is_ok 5/3, Is_err 7/5, none
negated; Expect_err zero.  Context 79/25, every one
literal (72 distinct, 1 format! template),
With_context 10/5 (9 format! literals, 1 dynamic),
Bail 7/5, Unreachable 2 argument-less; Panic and
Anyhow zero -- helpers bail and contextualize, they
never panic.  157 literal messages (129 distinct, 57
with inline captures, 29 extra format arguments,
none empty/non-ASCII/newline, longest 135); 16
helpers both assert and contextualize, 11
contextualize with no arm.  [?] propagation 580 (80
[.await?]) in 100 helpers, max 132, split integration
502 / exec 31 / support 29 / doctor 18; 58 helpers
propagate with no entry, 12 assert with no [?];
early [return] 23 in 18.  Outside the taxonomy,
counted: matches! 23 in 6 (never inside assert!),
is_some 1, is_none 2, is_empty 17 in 8, map_err 5 in
3, ok_or 1, .ok() 3, assert_cmd .assert() 1; zero
census unwrap_err, debug_assert family,
assert_matches!, todo!, unimplemented!,
should_panic, .err(), pretty_assertions.  Deepened
in codex_cli_live_test_helper_assertion_failure_
surface (998 lines, typed kind/domain variants,
wired into codex_cli_selftest; selftest total 1,380
+ 25 = 1,405 checks, 0 failures; dune build -j 2,
isolated build dir + TMPDIR=~/workspace/.tmp-cache).
Goldens pin every aggregate, the exact round-20/
round-31 row-set and order equality and async
agreement, per-domain splits, message shapes,
overlaps and detail shapes.

Recheck of rounds 2/4 against this extractor
(registered, rounds 2/4 not rewritten): zero
differences -- no漏登记 found this round.  Round 2's
arm sequences reproduce per case and in aggregate
(q 496, h 463, s 36, n 15) and its idiom sequences
likewise (E 215, e 1, U 53, R 9, O 4, P 10); round
4's 522 verbatim messages reproduce entry for entry
in all 424 cases with channel and extra-arg count,
its [?] 2,147 / [.await?] 412 / [return] 47 per
case, and its non-literal-expect 42 / dynamic-context
1 shares.  The only forms this taxonomy adds over
rounds 2/4 are Unwrap_or (their prose census 9 in
cases) and the Assert_snapshot named/inline detail.
No production deviation found this round.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper assertion/failure data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Secret-shaped wording in
messages is flag names only, no fixture values.

## Completeness deepening round 33: live-test helper-body text surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Round 6 transcribed
the expected-output literals of the 424 live case
bodies and rounds 20/22/24/26-32 the helper
definitions, imports, attributes and helper-body
async/time, filesystem, JSON, network, environment/
configuration, process-launch and assertion/failure
surfaces, but no round extracted how the 141 helper
fns themselves build and inspect text -- the format!
config/snapshot templates the scenario builders seed,
the contains checks that poll daemon/worktree output
until it is ready, and the to_string conversions that
turn paths and ids into argv and env values.
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent
and counted in their own row; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-32 rows with async agreement, and the
same extractor over case bodies reproduces round 6
entry for entry except the char-literal
classification below): 296 entries in 66 helpers, 75
building and inspecting no text in-body.  Async-led:
34 of 55 async helpers carry entries against 32 of
86 sync.  Domains integration 234/42, exec 49/18,
support 10/4, doctor 3/2; 39 files define helpers,
26 carry entries; max 67 in worktree_start_and_fork,
then daemon_startup 58 and the mcp_login no-browser
helper 17 -- the three scenario helpers hold 142 of
the 296.  To_string 76/24 (literal receiver 35,
chain 26), Format 70/31 (every template carries a
{capture}, 66 distinct, 50 extra arguments, longest
581), Contains 68/17 (48 literal, 20 dynamic, 14
negated; receivers stderr 24, output 20; 8 predicate
contains resolved to their channel).  Lines 14/9,
Starts_with 12/7 (9 literal, 4 negated), Push_str
11/5 (10 dynamic, mostly the from_utf8_lossy output-
accumulation idiom), To_string_lossy 11/10, Replace
10/3 (6 literal pairs incl. credential-store
file=>ephemeral), Split 8/2 (split_once 5,
split_whitespace 2, split 1), Strip_prefix 7/2
(worktree x5), Trim 6/6, Ends_with 3/3 all literal.
148 literal arguments (129 distinct, 20 newline-
bearing, 5 ESC-bearing, 2 non-ASCII, none empty or
tab-bearing) against 37 dynamic.  Receivers chain
52, literal 37, output 30, stderr 24, line 11,
stdout 6.  Outside the taxonomy, counted: as_str
27/11, clone 28/13, join 192/41 (path joins, round
28), String::from_utf8 48/26, len 20/10, is_empty
17/8, into_owned 10/9, chars 7/3, eprintln! 7/6,
to_owned 5, to_str 4, parse 3/2, repeat 3,
writeln! 2, concat! 1; zero census strip_suffix,
trim_start/trim_end, to_lowercase/to_uppercase,
println!/print!, write!.  Deepened in
codex_cli_live_test_helper_text_surface (968 lines,
typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,405 + 26 =
1,431 checks, 0 failures; dune build -j 2, isolated
build dir + TMPDIR=~/workspace/.tmp-cache/cli33).
Goldens pin every aggregate, the exact round-20/
round-32 row-set and order equality and async
agreement, per-domain splits, literal shapes,
overlaps and detail shapes.

Recheck of round 6 against this extractor
(registered, round 6 not rewritten): its 301 literal
entries and 71 dynamic counts reproduce in all 424
cases except 2 char-literal arguments --
starts_with('Z') on the ps stat column and
starts_with('{') on stdout -- which round 6 counted
dynamic and this taxonomy counts literal (303
literal + 69 dynamic here); receiver and negation
agree everywhere once chain/expr naming is
normalized.  No other漏登记 found.  No production
deviation found this round (literal expected-output
strings spot-checked against production wording
match).  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper text data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Secret-shaped wording is
flag/key names and redaction markers only, no fixture
credential values.

## Completeness deepening round 34: live-test helper-body collection/iterator surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds 20/22/24/26-33
transcribed the helper definitions, imports, attributes
and helper-body async/time, filesystem, JSON, network,
environment/configuration, process-launch,
assertion/failure and text surfaces, but no round
extracted how the 141 helper fns themselves build and
walk collections -- the VecDeque of expected-screen
steps the daemon scenario pops as output arrives, the
env/args maps and vectors the scenario builders mutate,
and the iterator chains that flatten metric payloads and
request logs into assertions.  Independently
re-extracted from upstream 52baeae over all 67 live-test
.rs files (string/comment/raw-string aware, nested fn
bodies excluded from their parent and counted in their
own row, closure bodies included; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set and
the round-33 rows with async agreement, and the same
extractor's method census reproduces round 33's
outside-taxonomy counts join 192, clone 28, as_str 27,
len 20, is_empty 17, into_owned 10, chars 7): 339
entries in 46 helpers, 95 building and walking no
collection in-body.  Async-led: 26 of 55 async helpers
carry entries against 20 of 86 sync.  Domains
integration 287/21, exec 49/23, support 1/1, doctor
2/1; 39 files define helpers, 20 carry entries; max 120
in worktree_start_and_fork, then daemon_startup 97 and
assert_metric_point 22 -- the two scenario helpers hold
217 of the 339.  Construct 36/24 (vec! 21 carrying 54
elements, Vec::new 7, HashMap::new 4, HashMap::from 2,
BTreeMap::from 1, VecDeque::new 1), the steps queue in
daemon_startup alone Push_back 32 / Push_front 1 /
Front 3 / Pop_front 1, Map 29/17 (closure 17, fn: 12),
Collect 28/11 (inferred 10, turbofish 18: Vec<_> 7,
String 6), Insert 28/4 every key literal (env-family
22), Iter 22/8, Into_iter 19/5, Flatten 15/2,
Flat_map 12/2, Extend 20/4 (array 17 carrying 52
elements, one if_expr), Push 14/7, Any 13/5, Find
11/5, Filter 10/6, Filter_map 8/4, Remove 9/4 (env 7),
Take 6/2 all chars().take literal 4000 x5 / 200, Clear
4, Count 3, Next 3, Extend_from_slice 3, Skip 2, and
Once/Chain/Entry/Retain/Find_map/All/Into_values 1
each.  Details closure 73, empty 71, literal: 49,
tuple 33, array 17, dynamic: 18, fn: 13; receivers
chain 162, empty 37, steps 37, env 29, args 21.
Outside the taxonomy, counted: get 15 (round 29 JSON
Get_key), take 7 non-iterator (Option::take 6,
Read::take 1), next 6 stream, to_vec 10, as_slice 1,
push_str 11, len 20 / is_empty 17 (round 33), PTY
resize 1; zero census iter_mut, into_keys, copied,
cloned, enumerate, zip, rev, sort, dedup, drain, pop,
first, last, keys, values, contains_key, get_mut,
swap_remove, append, truncate, reserve, capacity,
fold, sum, min, max, position, partition, for_each.
Deepened in codex_cli_live_test_helper_collection_surface
(979 lines, typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,431 + 25 = 1,456
checks, 0 failures; dune build -j 2, isolated build
dir + TMPDIR=~/workspace/.tmp-cache).  Goldens pin every aggregate, the
exact round-20/round-33 row-set and order equality and
async agreement, per-domain splits, detail shapes and
overlaps.

Recheck of round 30 against this extractor (registered,
round 30 not rewritten): its Env_map_remove 7
reproduces exactly (5 literal, 2 dynamic:key), but its
Env_map_insert 20 is 2 short -- the isolated and
client_env CODEX_SQLITE_HOME inserts in
worktree_start_and_fork, clones of the env map for the
rejected-start and fork-client runs, were not
registered there; this taxonomy counts all 22
env-family inserts.  Round 29's Get_key 15 also
reproduces as this extractor's get census, including
the two map gets it classifies as JSON.  No other
漏登记 found.  No production deviation found this
round.  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper collection data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Literal details are key names,
argv words and counts only, no fixture credential
values.

## Completeness deepening round 35: live-test helper-body conversion/ownership surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds 20/22/24/26-34
transcribed the helper definitions, imports, attributes
and helper-body async/time, filesystem, JSON, network,
environment/configuration, process-launch,
assertion/failure, text and collection/iterator
surfaces, but no round extracted how the 141 helper fns
themselves convert and own values -- the literal .into()
argv/env words the scenario builders push, the
String::from_utf8[_lossy] decoding of captured
stdout/stderr, and the clone/as_*/display borrowing.
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent and
counted in their own row, closure bodies included; the
fn census reconciles exactly 565 = 424 cases + 141
helpers, the row set and order equal the round-20
Helper_fn set and the round-34 rows with async
agreement): 318 entries in 66 helpers, 75 converting
nothing in-body.  Async-led: 36 of 55 async helpers
carry entries against 30 of 86 sync.  Domains
integration 274/41, exec 36/20, support 8/5, doctor
0/0; 39 files define helpers, 24 carry entries; max 116
in worktree_start_and_fork, then daemon_startup 78 --
the two scenario helpers hold 194 of the 318.  Into 113
in only 6 helpers (103 literal receivers, 102 string
literals 61 distinct, -c x5, plus numeric 1000; 6 named,
4 chain), From_utf8_lossy 38/23 (stderr 24, bytes 9),
From_utf8 11/10 (String:: 10, str:: 1), Clone 28/13,
Display 27/13 (chain 8, source 4), To_vec 10/3 (6
byte-literal terminal replies), Into_owned 10/9 all
chain, To_owned 5/2, Path_new 8 all in
worktree_start_and_fork (checkout 4), As_path 8
(socket_path 4), As_ref 7/2, As_bytes 5, To_path_buf 5,
To_str 4, As_deref/As_mut/As_os_str 3 each (program x3),
From_path 8/6 (AbsolutePathBuf::from_absolute_path 5 in
two spellings, PathBuf::from literal releases and
std::path::PathBuf::from dynamic format!, i32::from),
From_string 3 (ThreadId::from_string), Parse_path 2
(Url::parse), From_str_path 1 (toml::from_str), Parse 3
(u32/i64/inferred), Try_into 4 all chain, Cast 4 (usize
2, u32, u64), As_slice/Into_bytes/Into_inner/
Into_path_buf/To_abs_path 1 each.  Details empty 144,
literal: 103, constructor spellings 63, cast/parse
targets 7, dynamic: 10; receivers literal 111, chain 58,
stderr 29, stdout 10, bytes 9.  One literal .into()
detail is a fixture test-token value, registered
redacted as literal:<test-token>; byte-literal to_vec
receivers registered as literal without copying bytes.
As_str excluded (round 28 Accessor transcribed all 27).
Outside the taxonomy, counted: to_string 76 /
to_string_lossy 11 (round 33), fn-reference conversions
10 (str::to_owned 4, Into::into 2, String::as_str 2,
Vec::as_slice, ToString::to_string; already in round
34 Map fn: details), String::new 10, ::default() 11,
serde_json::from_str 12 / to_vec 5 path forms (round
28); zero census try_from, borrow, deref.  Deepened in
codex_cli_live_test_helper_conversion_surface (949
lines, typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,456 + 26 = 1,482
checks, 0 failures; dune build -j 2, isolated build
dir + TMPDIR=~/workspace/.tmp-cache).  Goldens pin every
aggregate, the exact round-20/round-34 row-set and
order equality and async agreement, per-domain splits,
detail shapes and overlaps.

Recheck of rounds 27/33/34 against this extractor
(registered, earlier rounds not rewritten): every
outside-taxonomy count they registered for this surface
reproduces exactly -- clone 28 in 13, String::from_utf8
48 in 26, into_owned 10 in 9, to_owned 5, to_str 4,
parse 3 in 2, Path::new 8 in 1, PathBuf::from 2,
to_vec 10, as_slice 1 -- receiver naming normalized.
No漏登记 found.  No production deviation found this
round.  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper conversion data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Literal details are key names,
argv words and counts only, one fixture test-token
value redacted.

## Completeness deepening round 36: live-test helper-body control-flow/branching surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-35 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator and conversion/ownership
surfaces, but no round extracted how the 141 helper
fns themselves branch -- the command/backend dispatch
chains of the two scenario helpers, the polling loops
that wait for socket/output, and the let-else early
exits that skip unparseable lines.  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string aware,
nested fn bodies excluded from their parent and
counted in their own row, closure bodies included;
the fn census reconciles exactly 565 = 424 cases +
141 helpers, the row set and order equal the round-20
Helper_fn set and the round-35 rows with async
agreement): 343 entries in 47 helpers, 94 branching
nowhere in-body.  Async-led: 30 of 55 async helpers
carry entries against 17 of 86 sync.  Domains
integration 285/30, exec 46/10, support 8/4, doctor
4/3; 39 files define helpers, 21 carry entries; max
120 in daemon_startup, then worktree_start_and_fork
64 -- the two scenario helpers hold 184 of the 343.
If 193 in 34 (subject command 36, matches 15, Some
14, backend 8, cfg 6; flags has-else 74, and 34,
else-if 33, negated 23, let 15, or 12; else
reconciles 88 = 74 has-else + 14 let-else), For 25
in 14 (17 array-literal iterables, 9 tuple patterns),
While 9 in 7 (negated polls, 3 while-let drains),
Loop 10 in 7 none labelled, Continue 24 in 5, Break
4 in 2 none labelled/valued, Match 15 in 10 (39 arms,
2/3/4 split 8/5/2), Matches_macro 23 in 6
(literal+alt 11, Ok 4, one Ok+guard), Guard_if 3 in 2
(2 select! branch guards, 1 matches! pattern guard;
no match arm guard), Return 23 in 18 (Ok 18, none at
depth 0), Let_else 14 in 8 (Some 9, Ok 4, one
array-pattern; diverge continue 6, return/break 3
each).  Subjects command 47, empty 38, Some 27, Ok
24, array-literal 17, matches 15; 83 distinct
subjects, 58 distinct details, detail empty 126;
brace depths 0/1/2 = 96/107/55, >=4 x64, max 8.
Outside the taxonomy, counted: [?] 580 in 100 (80
[.await?], round 32 prose census), else 88 (encoded),
&& 54 / || 33, => 54 (39 match arms, 14 select!
branches, 1 insta settings), let 588 in 113, one
impl-for header (impl Drop for StopDaemon inside
worktree_start_and_fork, excluded -- not a loop);
zero census labelled loop/break/continue, match arm
guard, return at depth 0.  Deepened in
codex_cli_live_test_helper_control_flow_surface (885
lines, typed kind/domain variants, wired into
codex_cli_selftest; selftest total 1,482 + 22 = 1,504
checks, 0 failures; dune build -j 2, isolated build
dir + TMPDIR=~/workspace/.tmp-cache).  Goldens pin
every aggregate, the exact round-20/round-35 row-set
and order equality and async agreement, per-domain
splits, flag shapes, depth distribution and overlaps.

Recheck of rounds 26/32 against this extractor
(registered, earlier rounds not rewritten): every
count they registered for this surface reproduces
exactly -- round 32's [?] 580 in 100, [.await?] 80,
early return 23 in 18, matches! 23 in 6, is_some 1,
is_none 2, is_empty 17 in 8, map_err 5 in 3, and
round 26's select! 7 in 5 (whose 2 branch guards this
round registers as Guard_if).  The one form earlier
prose did not separate is let-else 14, previously
inside the else total.  No漏登记 found.  No
production deviation found this round.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper control-flow data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Subjects/details are
identifier heads, flags and counts only.

## Completeness deepening round 37: live-test helper-body macro-invocation surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-36 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership and
control-flow surfaces, but no round extracted the
macro invocations the 141 helper fns themselves spell
as one surface -- the format! templates, assert
family, ensure! guards and json! payloads scattered
through the scenario builders, each previously
counted only inside its own round's taxonomy.
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent
and counted in their own row, closure bodies
included; the fn census reconciles exactly 565 = 424
cases + 141 helpers, the row set and order equal the
round-20 Helper_fn set and the round-36 rows with
async agreement): 375 entries in 74 helpers, 67
invoking no macro in-body.  Async-led: 45 of 55 async
helpers carry entries against 29 of 86 sync.  Domains
integration 311/46, exec 50/20, support 10/6, doctor
4/2; 39 files define helpers, 27 carry entries; max
71 in daemon_startup, then worktree_start_and_fork 68
and packaged_daemon_launch 36 -- the three scenario
helpers hold 175 of the 375.  23 distinct macro names
in 26 written forms, 44 path-qualified (serde_json::
json 14, anyhow::ensure 8, tokio::select 7, anyhow::
bail 6, insta::assert_snapshot 3, six singletons).
Assert_macro 135 in 29 (assert 68 with 36 message
segments and 24 negated, assert_eq 58/6, assert_ne
6/2, snapshot 3), Format_macro 70 in 31 all
string-first (35 template-only), Ensure_macro 45 in
17 (37 bare, 8 anyhow::, 29 with message, 6 negated),
Json_macro 39 in 16 (38 object, 1 bare string),
Matches_macro 23 in 6 all 2-segment, Vec_macro 21 in
16 bracket-only carrying 54 elements with 12 trailing
commas and no repeat form, Cfg_macro 9 in 5
(target_os/windows 4 each; 6 if-condition, 3 boolean
value), Output_macro 9 in 8 (eprintln 7, writeln 2),
Async_macro 8 in 6 (tokio::select 7 in 5, try_join
1), Bail_macro 9 in 6 (bail 7, unreachable 2
argument-less, the only 0-segment entries),
Other_macro 7 in 5 all singletons (env!, concat!,
find_resource!, insta::with_settings!/allow_
duplicates!, skip_if_no_network!/skip_if_sandbox!).
Delimiters paren 346, bracket 21, brace 8;
first-argument forms ident 199, string 96, object 39,
negated 30, tuple 8, empty 2, ref 1; segments 1 x159,
2 x162, 3 x38, max 7; trailing comma 26; 112 distinct
details.  Outside the taxonomy, counted: attribute
macros (round 24); zero census println!/print!/
panic!/todo!/unimplemented!/write!/join!/derive/
macro_rules in helper bodies -- helpers eprintln,
bail and ensure, they never print to stdout or panic.
Deepened in codex_cli_live_test_helper_macro_surface
(932 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,504 + 22 = 1,526 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache).  Goldens pin every aggregate, the exact
round-20/round-36 row-set and order equality and
async agreement, per-domain splits, name/delimiter/
segment shapes and overlaps.

Recheck of rounds 26/28/30/32/33/34/36 against this
extractor (registered, earlier rounds not rewritten):
every macro count they registered for helper bodies
reproduces exactly -- round 32 assert 68 / assert_eq
58 / assert_ne 6 / snapshot 3 with message-segment
counts 36/6/2 matching its custom-message census,
bail 7, unreachable 2; round 33 format 70 in 31,
eprintln 7 in 6, writeln 2, concat 1; round 28 json
39 in 16 with 14 qualified; round 34 vec 21 carrying
54 elements; round 26 select 7 in 5, try_join 1;
round 30 env 1; round 36 if-cfg 6 of the 9 cfg!.  The
漏登记 is ensure!: 45 invocations in 17 helpers, a
failure channel (condition plus anyhow message, early
Err return) that round 32's assertion/failure
taxonomy never spelled, plus the 3 boolean-value cfg!
and the 7 Other_macro singletons no round registered.
No production deviation found this round.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper macro data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Names, forms and counts only,
no template or fixture values (concat! fixture text
not copied).

## Completeness deepening round 38: live-test helper-body scalar-literal surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-37 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow and macro-invocation surfaces, but no
round extracted the scalar constants the 141 helper
fns themselves spell -- the timeout budgets, mock
status codes and expect counts, terminal sizes, tuple
step flags and None placeholders, each previously
counted only as the argument of its own round's
taxonomy.  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, digits inside type
names such as u64/i32 and tuple-field indices such
as self.0 never counted; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set
and order equal the round-20 Helper_fn set and the
round-37 rows with async agreement): 291 entries in
60 helpers, 81 spelling no scalar constant in-body.
Async-led: 35 of 55 async helpers carry entries (215)
against 25 of 86 sync (76).  Domains integration
197/38, exec 79/15, support 12/5, doctor 3/2; 39
files define helpers, 23 carry entries; max 65 in
worktree_start_and_fork, then
assert_pat_registry_reload 30 and unix_sock_body 26
-- the three hold 121 of the 291.  Integer_literal
173 in 39 (0 x39, 1 x29, 200 x19, 10 x10, 30 x9;
status 401/503 x2, 400/403/502, JSON-RPC codes
32600/32601/32603 as negated operands; suffixed only
0i32/0u8 x2 each, underscored only 60_000, radix only
0o644, no float/hex/binary), Bool_literal 69 in 23
(false 39, true 30; tuple element 23, json_value 10,
kill_on_drop 8 all true, Ok 7, Value::Bool 5; no bool
pattern or condition-position bool), None_literal 42
in 17 construction-only, never a pattern (field value
20, block tail 6, Ok 5, borrowed operand:& 5; the one
qualified SandboxType::None enum variant excluded),
Char_literal 6 in 4 (replace('\\') x2, replace('/'),
starts_with('Z'), starts_with('['), split_once(':')),
Byte_literal 1 (push(b'\n')).  Contexts: path: 70
(from_secs 26, from_millis 6, new 28), method: 44,
field: 32, tuple 25, comparison 16, free: 16, macro:
and json_value 13 each, index 12, operand: 11,
block_value 9; 67 distinct contexts, 51 distinct
subjects.  Outside the taxonomy, counted: string
literals 1950, byte strings 63, raw strings 18 + 1
raw byte string in helper bodies (contents belong to
the text/fixture rounds, never copied); json null and
unit () are not scalar spellings.  Deepened in
codex_cli_live_test_helper_literal_surface (897
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,526 + 21 = 1,547 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache).  Goldens pin every aggregate, the exact
round-20/round-37 row-set and order equality and
async agreement, per-domain splits, subject/context
shapes and overlaps.

Recheck of rounds 26/28/29/31/33 against this
extractor (registered, earlier rounds not rewritten):
round 26 Duration_ctor 33 in 16 reproduces as 34
literals (from_secs 30 x9, 10 x6, 45 x4, 5 x3, 1 x2,
11/15 singletons; from_millis 10 x3, 50/250/25; the
conditional 90/45 pair inside one ctor); round 29
Template_new 24 reproduces as 22 literal status codes
under path:new (200 x16, 503 x2, 400/401/403/502) plus
2 variable-status ctors, Mock_expect 10 as
method:expect 8 (1 x6, 2, 0) plus the expect(1..)
range bound and 1 variable; round 31 kill_on_drop 8
always true reproduces exactly; round 33 take literal
4000 x5 and 200 reproduces with one further
take(4096) its prose did not separate, and its
starts_with('Z') char argument is registered here;
round 28's dynamic-key {(flag): false} is one of the
13 json_value entries.  The漏登记 is the scalar layer
itself: 291 constants no round registered as a
surface, in particular the 23 tuple step flags, 42
constructed Nones, 6 char + 1 byte literals, 0o644 and
60_000.  No production deviation found this round.
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper literal data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Spellings, contexts and values
only, no string or fixture contents.

## Completeness deepening round 39: live-test helper-body binding surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-38 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation and scalar-literal
surfaces, but no round extracted the bindings the 141
helper fns themselves spell -- the let statements
that name every command, server, home and output the
scenario builders drive, each previously counted only
as the argument of its own round's taxonomy (round 36
registered the bare census, let 588 in 113, outside
its taxonomy).  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-38 rows with async agreement): 588
entries in 113 helpers, 28 binding nothing in-body.
Async-led: 47 of 55 async helpers carry entries (415)
against 66 of 86 sync (173).  Domains integration
452/77, exec 93/22, support 29/9, doctor 14/5; 39
files define helpers, 38 carry entries; max 111 in
worktree_start_and_fork, then daemon_startup 92 --
the two hold 203 of the 588.  Plain_binding 419 and
Mut_binding 98, every one a statement,
Wildcard_binding 18, Tuple_binding 16, Struct_binding
1 (SpawnedProcess), Array_binding 1 (the let-else
[before, after]); Variant_binding 35 (Some 27, Ok 8)
is the only refutable form and never a statement:
if_let 15, let_else 13, let_chain 4, while_let 3,
contexts reconciling stmt 552 / if_let 15 / let_else
14 / let_chain 4 / while_let 3.  No ref, @,
or-pattern or literal pattern; mut tokens 105 (98
mut-ident, 7 inside destructuring); 590 names bound,
54 shadowings (output 29 modal, cmd 16, server 13).
Initializer heads path: 225 (path:new 88),
method_chain 192, free: 41, macro: 37 (format 20),
value 27, if_expr 15, match_expr 12, literal 11, ref
9; flags +try 259, +await 95, both 69; type
ascription 34 (Value 15).  309 distinct subjects,
143 distinct details, stmt:method_chain 103 the mode.
Outside the taxonomy, counted: for headers 26 (25
loops plus the impl Drop for header), match 15, =>
54, pipe tokens 251 (closure parameters belong to
round 20 fn-parameter surface, not spelled here).
Deepened in codex_cli_live_test_helper_binding_surface
(1,065 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,547 + 21 = 1,568 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli39).  Goldens pin every aggregate, the
exact round-20/round-38 row-set and order equality
and async agreement, per-domain splits, subject/
detail shapes, shadowing and overlaps.

Recheck of rounds 20/26/31/36/37 against this
extractor (registered, earlier rounds not rewritten):
round 36's outside-taxonomy census reproduces
exactly -- let 588 in 113, if-let 15, while-let 3,
let-else 14 (Some 9, Ok 4, one array pattern), For
25 plus the impl-for header, match 15, => 54; round
37 format! 70 in helpers reproduces as 20 format!
initializers (50 are arguments or statements), vec!
21 as 5, json! 39 as 3; round 26 timeout shapes as
path:timeout 11 and free:timeout 4 initializers with
+await 95.  The漏登记 is the binding layer itself:
588 lets no round registered as a surface, in
particular the 4 let-chain bindings round 36's if-let
count did not separate, the 54 shadowings, 34 type
ascriptions and 18 wildcard discards.  No production
deviation found this round (test-only surface, no
production cli code touched).  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper binding data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Bound names, forms and counts
only, no initializer or fixture values.

## Completeness deepening round 40: live-test helper-body value-operator surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-39 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal and
binding surfaces, but no round extracted the value
operators the 141 helper fns themselves spell -- the
command/backend equality dispatch, the negated
exists/success/contains probes and the &&/|| chains
gating each scenario arm, each previously counted
only as a flag or argument of its own round's
taxonomy.  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-39 rows with async agreement): 338
entries in 39 helpers, 102 spelling no value
operator in-body.  Async-led: 23 of 55 async helpers
carry entries (264) against 16 of 86 sync (74).
Domains integration 306/25, exec 26/11, support 6/3,
doctor 0/0; 39 files define helpers, 21 carry
entries; max 148 in daemon_startup, then
worktree_start_and_fork 66 -- the two hold 214 of
the 338.  Comparison 149 (Equal 126 in 18, subject
command 42, rhs:literal 86, rhs:Some 12; Not_equal
14, rhs:Some 7; ordering only Less 1 now<deadline,
Less_equal 1 abs_diff<=60, Greater 2, Greater_equal
5), Logic 74 (And_and 54 in 12, rhs:contains 15,
rhs:let: 4 let-chain; Or_or 20 in 7, the 13
empty-closure || excluded, reconciling 33 tokens),
Negation 75 in 21 (operand:call 57, exists 16,
contains 14, success 9; operand:name 14;
operand:macro 4, all !matches!; 464 ! tokens =
375 macro + 75 negation + 14 !=), Deref 25 in 5
(ready 7; context:comparison 15, argument 5,
assignment 2, borrow 2, value 1; 31 * tokens = 25
deref + 2 multiply + 4 pointer type), Range 7 in 6
(rhs:open 3, one inclusive 43..=128; the one
struct-rest .. excluded), Arithmetic 8 (Add 2 both
now+from_secs, Subtract 1, Multiply 2, Unary_minus
3 json_value JSON-RPC codes; no division, remainder,
compound assignment, shift or bitwise anywhere).
96 distinct subjects, 71 distinct details,
rhs:literal 88 the mode; depth 0 holds 80, depth
>= 4 holds 97, max depth 8.  Outside the taxonomy,
counted: ? 580, single & 388, macro bang 375,
empty-closure || 13, angle brackets (< 68 = Less 1
+ Less_equal 1 + turbofish 35 + generic 31; > 127 =
Greater 2 + Greater_equal 5 + fat arrow 54 +
generic closings 66), pointer types 4, dyn-bound
+ 1, struct-rest .. 1, await 191.  Deepened in
codex_cli_live_test_helper_operator_surface (1,090
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,568 + 21 = 1,589 checks, 0 failures; dune build
-j 2, TMPDIR=~/workspace/.tmp-cache/cli40).  Goldens
pin every aggregate, the exact round-20/round-39
row-set and order equality and async agreement,
per-domain splits, subject/detail shapes, depths
and overlaps.

Recheck of rounds 26/29/32/36/38/39 against this
extractor (registered, earlier rounds not rewritten):
round 39's 4 let-chain bindings reproduce exactly as
the 4 And_and rhs:let: entries (let:Ok 2, let:Some
2); round 38's negated JSON-RPC codes reproduce as
the 3 Unary_minus json_value entries; round 36's
condition flags are per-condition, not per-operator
-- If negated 23 and While negated 6 are the
condition-position subset of the 75 negations, If
and 34 / or 12 flags subset the 54 And_and and 20
Or_or operators, its negated matches! spellings are
the 4 operand:macro entries; round 29's expect(1..)
bound is the literal:1 rhs:open Range; round 26's
deadline shapes reproduce as Add now rhs:from_secs
2 and the sole Less now rhs:deadline; round 32's ?
census 580 reproduces exactly outside the taxonomy.
The漏登记 is the operator layer itself: 338 value
operators no round registered as a surface, in
particular the 86 literal-rhs equalities, 57 call
negations, 15 comparison-position derefs and the
near-total absence of ordering/arithmetic (15 of
338).  No production deviation found this round
(test-only surface, no production cli code touched).
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper operator data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Operand heads, forms and
counts only, no literal or fixture values beyond the
numeric spellings the operators compare against.

## Completeness deepening round 41: live-test helper-body projection surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-40 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding and value-operator surfaces, but no round
extracted the projections the 141 helper fns
themselves spell -- the output.status/stderr/stdout
reads every scenario asserts on, the self.home/
self.server fixture state and the string-key indexing
into JSON responses and metric payloads, each
previously counted only as the receiver or argument
of its own round's taxonomy.  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent
and counted in their own row, closure bodies
included; the fn census reconciles exactly 565 =
424 cases + 141 helpers, the row set and order equal
the round-20 Helper_fn set and the round-40 rows
with async agreement): 331 entries in 61 helpers, 80
projecting nothing in-body.  Async-led: 32 of 55
async helpers carry entries (217) against 29 of 86
sync (114).  Domains integration 269/40, exec
36/10, support 16/8, doctor 10/3; 39 files define
helpers, 24 carry entries; max 61 in
worktree_start_and_fork, then
packaged_daemon_launch 23 -- the two hold 84 of the
331.  Named_field 198 in 53, 37 distinct fields on
28 receivers (status 39 with receiver:output 27,
stderr 30, stdout 22 -- the output triple is 91 of
the 198; home 16 self 11/daemon 4, server 10,
url/body/issuer 7 each; receivers output 58, self
41, fixture/request/spawned 11 each), Tuple_field
10 in 3 every one self.0 (feed 8, two drop impls),
Index 123 in 16 (literal string keys 109, literal:0
6, literal:1 4, ident:kind 1 the only variable key,
range 3 the only slices; 18 chained on an indexed
receiver incl. two triple chains, 4 on a try
receiver).  45 distinct subjects, 71 distinct
details, literal 109 the mode, receiver:output 63;
depth 0 holds 181, depth >= 4 holds 29, max 8;
kinds per helper 50 one, 11 two (exactly the
Named_field + Index overlap), none three, Tuple_field
never mixes; doctor named-only, support 15 named +
1 index, exec no tuple.  Outside the taxonomy,
counted: 2,541 dot tokens = 198 named + 10 tuple +
2,121 method calls + 20 turbofish method calls
(collect 18, parse 2) + 191 await + 1 range dot
((0..count).map); 308 [ tokens = 123 indexes + 48
call-argument arrays + 32 attribute + 30 after & +
23 after : + 21 vec![ + 17 for-in arrays + 6 after
= + 5 after { + 2 &mut array repeats + 1 let-else
slice pattern.  Deepened in
codex_cli_live_test_helper_projection_surface (1,107
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,589 + 21 = 1,610 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli41).  Goldens pin every aggregate, the
exact round-20/round-40 row-set and order equality
and async agreement, per-domain splits,
subject/detail shapes, depths and overlaps.

Recheck of rounds 26/28/32/37/39/40 against this
extractor (registered, earlier rounds not rewritten):
round 26 await 191 reproduces exactly outside the
taxonomy; round 28's JSON surface is the 109
literal-key index spine plus named request/body
fields, its json! 39 staying round-37 macro surface;
round 32's ? census includes the 10 try receivers
here (6 named-field, 4 index); round 39's let-else
[before, after] is the one slice-pattern bracket
outside the index count; round 40's Range end
rhs:open is output[end..] here.  The漏登记 is the
projection layer itself: 331 field/index reads no
round registered as a surface, in particular the 91
output-triple reads, 109 string-key JSON indexes,
18 chained indexes and the self.0-only tuple
surface.  No production deviation found this round
(test-only surface, no production cli code touched).
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper projection data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Field names, key forms,
receiver terminals and counts only, no string key or
fixture values.

## Completeness deepening round 42: live-test helper-body method-call surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-41 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator and projection surfaces, but
no round extracted the method calls the 141 helper
fns themselves spell -- round 41 counted them only
outside its taxonomy (2,121 plain + 20 turbofish of
the 2,541 dot tokens) and the domain rounds each
took their own slice.  Independently re-extracted
from upstream 52baeae over all 67 live-test .rs
files (string/comment/raw-string aware, nested fn
bodies excluded from their parent and counted in
their own row, closure bodies included; the fn
census reconciles exactly 565 = 424 cases + 141
helpers, the row set and order equal the round-20
Helper_fn set and the round-41 rows with async
agreement): 2,141 entries in 130 helpers, 11
calling no method in-body.  Async-led: 53 of 55
async helpers carry entries (1,518) against 77 of
86 sync (623).  Domains integration 1,711/88, exec
289/28, support 72/9, doctor 69/5; all 39 helper
files carry entries; max 487 in
worktree_start_and_fork, then daemon_startup 366 --
the two hold 853 of the 2,141.  Ident_receiver 884
in 114 (path 100, join 99, contains 49; home 52,
codex_home 42, output 40), Call_receiver 865 in 89
(join 88, env 53, context 46; chain: 733 with
chain:path 66, assoc: 127 with assoc:new 59,
turbofish-call: 3, call: 2), String_receiver 149
in 16 with only 6 methods (into 102, to_string
35), Field_receiver 101 in 47 (success 34 on
field:status 36, path 28), Index_receiver 46 in 10
(as_array 23, as_str 13, index:chained 8),
Try_receiver 41 in 21 (try:context 15, try:double
3, try:await 2), Await_receiver 36 in 17 all
failure-channel (context 24, expect 5,
with_context 4), Tuple_receiver 6 every one
tuple:0, Array_receiver 5, Macro_receiver 4
(macro:format 3, macro:json 1), Paren_receiver 3
every one paren:range, Numeric_receiver 1.
Turbofish 20 (collect 18, parse 2).  229 distinct
methods, 79 singletons, 56 methods with >= 10 calls
hold 1,689; join 192, path 128, into 113, context
79, to_string 76, env 71 lead; 414 distinct
details, literal:string 149 the mode; depth 0
holds 1,095, depth >= 4 holds 220, max 8; kinds
per helper 30 one, 49 two, 30 three, 9 four, 7
five, 2 six, 1 eight, 2 nine, none seven; doctor
call/ident/field only (48/17/4), integration
eleven kinds (every kind but numeric).  Outside
the taxonomy, counted: round 41's 2,541 dot tokens
reconcile exactly as 198 named + 10 tuple + 2,121
plain method + 20 turbofish method + 191 await +
1 range dot.  Deepened in
codex_cli_live_test_helper_method_surface (1,641
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,610 + 22 = 1,632 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli42).  Goldens pin every aggregate, the
exact round-20/round-41 row-set and order equality
and async agreement, per-domain splits,
subject/detail shapes, depths and overlaps.

Recheck of rounds 26/32/34/35/41 against this
extractor (registered, earlier rounds not rewritten):
round 26 await 191 reproduces exactly outside the
taxonomy, 36 directly method-chained here; round 32
expect 29, context 79, with_context 10 reproduce as
subjects (context call 46 / await 24 / ident 6 /
try 3); round 34 outside-taxonomy join 192, clone
28, as_str 27, len 20, is_empty 17, into_owned 10,
chars 7 and collect 28 (turbofish 18), map 29,
insert 28, iter 22, into_iter 19, flatten 15,
extend 20 reproduce exactly, take 6 + 7 as subject
13; round 35 into 113 reproduces (string 102, ident
6, call 4, numeric 1); round 41 dot census and six
self.0 method calls reproduce as Tuple_receiver.
The漏登记 is the method-call layer itself: 2,141
calls no round registered as a surface, in
particular the 733 chain receivers, 149
string-literal conversions and 36 await-chained
failure channels.  No production deviation found
this round (test-only surface, no production cli
code touched).  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper method-call data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Method names, receiver
terminals and counts only, no string or fixture values.

## Completeness deepening round 43: live-test helper-body free/path call surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-42 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection and method-call
surfaces, but no round extracted the non-method calls
the 141 helper fns themselves spell -- the
Command::new / TempDir::new constructions, std::fs
writes and imported wiremock matchers, each previously
counted only as a receiver or argument of its own
round's taxonomy.  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans
excluded; the fn census reconciles exactly 565 = 424
cases + 141 helpers, the row set and order equal the
round-20 Helper_fn set and the round-42 rows with
async agreement): 842 entries in 133 helpers, 8
calling nothing free/path in-body.  Async-led: 54 of
55 async helpers carry entries (564) against 79 of 86
sync (278).  Domains integration 623/87, exec 138/32,
support 48/9, doctor 33/5; 38 of 39 helper files carry
entries (only app_server_daemon_windows, sole helper a
Drop impl, none); max 143 in worktree_start_and_fork,
then daemon_startup 67.  Type_path_call 344 in 97
(new 151: TempDir 27, ResponseTemplate 22, Command 21,
assert_cmd::Command 14; from_utf8_lossy 38 all String,
from_secs 27, given 25), Module_path_call 323 in 87
(write 63 = std::fs 39/fs 22/libc 2, cargo_bin 28,
create_dir_all/read 18, timeout 17; qualifiers
std::fs 75, fs 55, serde_json 35+3 turbofish,
codex_utils_cargo_bin 33, responses 23, tokio::time
22), Free_call 173 in 61 (method/path 18, header 16,
git 14, timeout 8; ctx:arg 69, ctx:stmt 53, ctx:bind
40), Self_path_call 2 (Self::for_backend,
Self::with_scopes, both integration and awaited); no
crate::/super::, leading-:: or qualified <Type>:: call
anywhere.  Turbofish 3, all serde_json (from_slice 2,
from_str 1).  138 distinct subjects, 54 singletons, 18
subjects >= 10 hold 529; 105 distinct details,
qual:std::fs 75 the mode; depth 0 holds 558, depth
>= 4 holds 43, max 9; kinds per helper 50 one, 52 two,
31 three, none four.  Post-call shape counted by the
extractor: 130 directly method-chained (type 101,
module 27, free 2), 84 .await-ed, 298 ?-tried.
Outside the taxonomy, counted: macro calls 375 (paren
346, bracket 21, brace 8), capitalized constructors
244 (Ok 144, Some 74; 35 directly after let/for,
pattern position), keyword parens 28 (let 16, for 9,
if 2, mut 1), attribute spans 32 holding 47 inner
calls (cfg 32, not 9, all 6), the sole paren call (an
immediately-invoked async closure); the 3,787 '('
tokens reconcile exactly as 842 entries + 2,121 plain
method + 20 turbofish method + 346 macro + 244
constructor + 28 keyword + 186 grouping/tuple/unit/
pattern parens.  Deepened in
codex_cli_live_test_helper_call_surface (1,160 lines,
typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,632 + 19 = 1,651 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli43).  Goldens pin every aggregate, the
exact round-20/round-42 row-set and order equality and
async agreement, per-domain splits, subject/detail
shapes and depths.

Recheck of rounds 26/39/40/42 against this extractor
(registered, earlier rounds not rewritten): round 42's
assoc: 127 reproduces as the 128 method-chained path
calls here minus the turbofish
serde_json::from_str::<Value>(..).ok it filed under
turbofish-call:, its call: 2 as the 2 method-chained
free calls, its assoc:new 59 as the 59 method-chained
new entries; round 40's 375 macro bangs reproduce as
the 375 macro calls outside the taxonomy; rounds
26/39's timeout shapes reproduce as subject timeout 25
(17 module-path, 8 free).  The漏登记 is the free/path
call layer itself: 842 calls no round registered as a
surface, in particular the 151 ::new constructions, 63
fs writes and 52 imported wiremock matcher calls.  No
production deviation found this round (test-only
surface, no production cli code touched).  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper call data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Callee names, qualifiers and
counts only, no argument or fixture values.

## Completeness deepening round 44: live-test helper-body constructor/variant surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-43 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call and
free/path-call surfaces, but no round extracted the
constructors the 141 helper fns themselves spell --
the Ok/Some/None spine every helper returns through,
the Self { .. } fixture literals and the enum
variants the scenario dispatch matches on, each
previously counted only outside another round's
taxonomy (round 43 registered the 244 capitalized
constructor spellings outside its call taxonomy).
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent
and counted in their own row, closure bodies
included, attribute spans excluded; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-43 rows with async agreement): 396
entries in 111 helpers, 30 constructing nothing
in-body.  Async-led: 46 of 55 async helpers carry
entries (252) against 65 of 86 sync (144).  Domains
integration 271/81, exec 100/19, support 19/7, doctor
6/4; 36 of 39 helper files carry entries; max 46 in
worktree_start_and_fork, then daemon_startup 37.
Tuple_constructor 210 in 102 (Ok 132, Some 74, Err 3,
StopDaemon 1; ctx tail 96, pattern-bind 35, arg 27,
compare 19, return 16), Turbofish_constructor 11 in 5
(all Ok::<_, anyhow::Error>, tail 6, return 5),
Path_tuple_variant 22 in 9 (Bool 5, Inherited 4 all
codex_utils_pty::ChildFds, Text/TurnCompleted 3),
Struct_literal 19 in 12 (Self 6,
MarketplaceConfigUpdate/TurnCompletedEvent 2),
Struct_pattern 1 (SpawnedProcess, fields:3+spread),
Path_struct_variant 8 in 6 (TerminalSize 4 all
codex_utils_pty), Path_unit_variant 83 in 23 (File 6;
qualifiers PatCredentialChange 23, WebSearchMode 9,
QueueResponse/StdioPolicy 7, InitialDaemon/libc/
AuthCredentialsStoreMode 5; ctx arg 35, arm-pattern
28), Unit_constructor 42 in 17 (all prelude None;
field 20, arg 7, tail 6, ref 5; subject None 43 with
SandboxType::None).  Every tuple form is arity 1
(243 entries); 68 distinct subjects, 32 singletons,
Ok/Some/None hold 261; 78 distinct details; depth 0
holds 187, depth >= 4 holds 17, max 8; kinds per
helper 81 one, 14 two, 6 three, 5 four, 2 five, 3
six.  Outside the taxonomy, counted: 31 capitalized
paths in non-constructor position (10 use-import
paths, 21 type-position: 12 turbofish type arguments,
4 let annotations, 4 reference types, 1 dyn trait),
the tuple-struct declaration struct
StopDaemon(Command); and bare capitalized
type/constant names.  Deepened in
codex_cli_live_test_helper_constructor_surface
(1,199 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,651 + 21 = 1,672 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli44).  Goldens pin every aggregate, the
exact round-20/round-43 row-set and order equality
and async agreement, per-domain splits, subject/
detail shapes and depths.

Recheck of rounds 39/43 against this extractor
(registered, earlier rounds not rewritten): round
43's 244 capitalized constructors reproduce exactly
as the 243 arity-1 entries here (210 tuple + 11
turbofish + 22 path tuple; Ok 144 = 132 + 11
turbofish + 1 anyhow::Ok, Some 74, Bool 5, Inherited
4, Err 3, Text 3, String 2) plus the StopDaemon
declaration it counted syntactically, and its 35
let/for pattern positions as the 35 tuple
pattern-bind entries (36 with the struct pattern);
round 39's one struct binding reproduces as the sole
Struct_pattern.  The漏登记 is the constructor layer
itself: 396 constructions, patterns and variant
values no round registered as a surface, in
particular the 42 bare None, 83 path unit variants
and 27 struct forms.  No production deviation found
this round (test-only surface, no production cli code
touched).  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper constructor data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Constructor names, qualifiers
and counts only, no argument or fixture values.

## Completeness deepening round 45: live-test helper-body borrow/reference surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-44 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call and constructor/variant surfaces, but
no round extracted the borrows the 141 helper fns
themselves spell -- the &output/&source/&bytes
argument spine, the &[..] argv slices and the &mut
line buffers, each previously counted only outside
another round's taxonomy (round 40 registered the
388 single-& spellings outside its value-operator
taxonomy).  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row -- the nested StopDaemon drop signature's &mut
self stays in the parent row -- closure bodies
included, attribute spans excluded; the fn census
reconciles exactly 565 = 424 cases + 141 helpers,
the row set and order equal the round-20 Helper_fn
set and the round-44 rows with async agreement):
388 entries in 76 helpers, 65 borrowing nothing
in-body.  Async-led: 40 of 55 async helpers carry
entries (296) against 36 of 86 sync (92).  Domains
integration 312/50, exec 36/15, support 21/7, doctor
19/4; 28 of 39 helper files carry entries; max 129
in worktree_start_and_fork, then daemon_startup 57
-- the two hold 186 of the 388.  Shared_borrow 333
in 68 (arg 315, assign 9, array-elem 8, closure-tail
1; ident 220 with output 21/source 19/bytes 17 and
5 borrowed &None, field chains 70 with
field:stderr 24, path-call 17 with
String::from_utf8_lossy 8, call 7 all
&configured_local_marketplace, macro 6 + path-macro
2, index 7, deref &* 2, string literal 2),
Slice_borrow 27 in 10 (array 21, elems:3 nine;
empty &[] 6, sparse_paths field 2), Mutable_borrow
15 in 12 (arg 12, iterable/assign/receiver 1 each;
line/self/array 2 each; 16 &mut spellings with the
dyn type), Reference_type 12 in 6
(wiremock::Request 4 all closure-param, str 4,
[u8] 3, &mut dyn 1; no lifetime spelled anywhere),
Reference_pattern 1 (for &byte in feed, the sole
pattern borrow).  124 distinct subjects, 69
singletons, 9 subjects >= 10 hold 145; 60 distinct
details, form:ident/ctx:arg 220 the mode; ctx arg
352, assign 10 (let-bind 4, if-let scrutinee 5,
select arm 1), array-elem 8; depth 0 holds 188,
depth >= 4 holds 47, max 9; kinds per helper 61
one, 11 two, 2 three, 2 four; doctor shared-only
19, support 20+1, exec shared 32 of 36 with the dyn
type, integration 11 of 12 types and 25 of 27
slices.  Outside the taxonomy, counted: && 54 all
logical (no double borrow), &=/&raw/lifetime 0, and
196 & spellings in the helper signatures (104
helpers, round-20 definition surface).  Deepened in
codex_cli_live_test_helper_borrow_surface (1,243
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,672 + 21 = 1,693 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli45).  Goldens pin every aggregate, the
exact round-20/round-44 row-set and order equality
and async agreement, per-domain splits,
subject/detail shapes and depths.

Recheck of rounds 35/38/40/44 against this extractor
(registered, earlier rounds not rewritten): round
40's 388 single-& spellings reproduce exactly as
the 388 entries and its 54 && as the outside count,
its Deref context:borrow 2 as the 2 &* deref forms;
the literal round's operand:& 5 borrowed Nones
reproduce as subject None 5, distinct from round
44's 42 constructed None; round 35's as_ref/as_mut
methods spell no &.  The漏登记 is the borrow layer
itself: 388 borrows, slice literals, reference
types and the one pattern no round registered as a
surface, in particular the 315 shared argument
borrows and 27 argv slices.  No production deviation
found this round (test-only surface, no production
cli code touched).  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper borrow data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Operand heads, shapes and
counts only, no string or fixture values.

## Completeness deepening round 46: live-test helper-body closure surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-45 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant and
borrow/reference surfaces, but no round extracted the
closures the 141 helper fns themselves spell -- the
map/any/find predicates, the with_context format
thunks and the move |request| wiremock responders,
each previously counted only outside another round's
taxonomy (round 39 registered the 251 pipe tokens,
round 40 the 13 empty-closure || spellings, round 34
the 73 iterator closure arguments).  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string aware,
nested fn bodies excluded from their parent and
counted in their own row, closure bodies included,
attribute spans excluded; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set
and order equal the round-20 Helper_fn set and the
round-45 rows with async agreement): 119 entries in
29 helpers, 112 spelling none in-body.  Async-led:
17 of 55 async helpers carry entries (84) against 12
of 86 sync (35).  Domains integration 91/16, exec
27/12, support 1/1, doctor 0/0; 17 of 39 helper
files carry entries; max 49 in
worktree_start_and_fork, then daemon_startup 16 --
the two hold 65 of the 119.  Plain_closure 102 in 25
(body:expr 85, body:block 17; ctx map 17, any 13,
flat_map 12, find 11, and_then 11, filter 10,
filter_map 7, is_some_and 4, or_else/is_ok_and/
map_err 3; subjects request/metric 9, line 7, t 5;
105 of 106 parameterised closures take one
parameter, sole exception retain |key, _|; tuple
destructures 6, no mut/ref/@/or-pattern parameter,
no return type spelled), Empty_closure 13 in 7
(with_context 10, or_else/ok_or_else/iife 1 each;
expr 9, block 4; none move or async, none bound or
returned), Move_closure 4 in 3 (respond_with 3, and
1, every one block and typed
|request: &wiremock::Request| bar the one discarded
|_: ..|; the only other typed parameter is the sole
let-bound |contents: &str|).  48 distinct subjects,
26 singletons, 9 subjects >= 4 hold 59; 35 distinct
details, ctx:map/body:expr 12 the mode; 24 distinct
contexts; depth 0 holds 40, depth >= 4 holds 18, max
8; kinds per helper 24 one, 4 two, 1 three; doctor
none, support the one with_context thunk, exec 26
plain + 1 empty with no block or move, integration
all 25 block bodies and all 4 move closures.
Outside the taxonomy, counted: the 39 remaining
single-| spellings are every one an or-pattern, zero
bitwise-or, reconciling round 39's 251 pipe tokens
as 106 opening + 106 closing + 39; logical || 20;
the 2 async move spellings are async blocks, not
closures.  Deepened in
codex_cli_live_test_helper_closure_surface (952
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,693 + 21 = 1,714 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli46).  Goldens pin every aggregate, the
exact round-20/round-45 row-set and order equality
and async agreement, per-domain splits, subject/
detail shapes and depths.

Recheck of rounds 34/39/40/45 against this extractor
(registered, earlier rounds not rewritten): round
34's closure 73 and Map closure 17 / Flat_map 12 /
Any 13 / Find 11 / Filter 10 reproduce exactly as
the ctx counts (its eighth filter_map takes a fn
path), round 40's 13 empty closures and 20 Or_or
reproduce, round 45's 5 closure-param reference
types reproduce as the 5 typed parameters and its
closure-tail borrow as the map(|tool| &tool[..])
entry.  The漏登记 is the closure layer itself: 119
closures, their parameter patterns, capture forms
and receiving callees no round registered as a
surface, in particular the 102 plain predicates and
10 with_context thunks.  No production deviation
found this round (test-only surface, no production
cli code touched).  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper closure data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Parameter names, callees and
counts only, no string or fixture values.

## Completeness deepening round 47: live-test helper-body aggregate literal surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-46 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/reference
and closure surfaces, but no round extracted the
aggregate forms the 141 helper fns themselves spell --
the argv arrays handed to every command builder, the
vec! event scripts, the (key, value) pairs the
scenario tables are built from and the tuple
destructures that take them apart, each previously
counted only outside another round's taxonomy (round
41 registered the 308 [ tokens, round 39 the 16 tuple
bindings and the one array binding, round 45 the 27
slice borrows, round 46 the 6 closure destructures).
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent and
counted in their own row, closure bodies included,
attribute spans excluded; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set and
order equal the round-20 Helper_fn set and the
round-46 rows with async agreement): 301 entries in 70
helpers, 71 spelling no aggregate in-body.  Async-led:
36 of 55 async helpers carry entries (243) against 34
of 86 sync (58).  Domains integration 251/43, exec
38/20, doctor 8/4, support 4/3; 27 of 39 helper files
carry entries; max 84 in daemon_startup, then
worktree_start_and_fork 76 -- the two hold 160 of the
301.  Array_literal 128 in 45 (ctx arg 48, borrow 27
with 6 empty &[], json 23 all json! values with 9
object-elems and 6 empty, for 17 with 8 tuple-elems,
bind 6, block 5, mut-borrow 2; elems:3 29, elems:2 27,
elems:1 20, elems:0 12, repeat 6, widest elems:14;
trailing 27), Vec_macro 21 in 16 (every bracket macro
a vec!; elems:1 7, trailing 12, tuple-elems 5;
exec-led 12 against integration 9), Tuple_literal 111
in 25 (arity:2 99, arity:3 7, arity:4 5; ctx arg 55
with 33 push_back/push_front steps, elem 51, arm 2,
closure-body 2, tail 1; trailing 13), Tuple_pattern
39 in 20 (arity:2 34; ctx let 16, for 9, let-ctor 8,
closure 6; no match-arm or parameter pattern, support
none), Tuple_type 2 both daemon_startup arity:2 (the
VecDeque/Vec<(&str, &[u8])> queues).  15 distinct
subjects, arity:2 135 the mode, elems:3/elems:2 33
each, 6 subjects >= 13 hold 254, elems:11/elems:14 the
only singletons; 29 distinct details, ctx:arg 89 the
mode, then ctx:elem 42; depth 0 holds 118, depth >= 4
holds 18, max 8; kinds per helper 47 one, 12 two, 9
three, 1 four, 1 five (daemon_startup all five).
Outside the taxonomy, counted: the 308 [ tokens
reconcile as 123 indexes + 128 arrays + 21 vec![ + 32
attribute + 3 &[u8] slice types + 1 let-else slice
pattern; tuple parens 152 of the helper-body ( tokens,
the rest call/constructor/grouping/empty (Ok/Some
constructors round 44, self.0 fields round 41); no
single-element (value,) tuple, struct literals round
44's 19.  Deepened in
codex_cli_live_test_helper_aggregate_surface (1,157
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,714 + 21 = 1,735 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli47).  Goldens pin every aggregate, the
exact round-20/round-46 row-set and order equality and
async agreement, per-domain splits, subject/detail
shapes and depths.

Recheck of rounds 37/39/41/45/46 against this
extractor (registered, earlier rounds not rewritten):
round 41's bracket decomposition reproduces term for
term (its 123 Index entries are the only bracket form
not re-registered here), round 45's 27 slice borrows
and 6 empty &[] reproduce as the ctx:borrow arrays and
its 3 [u8] reference types as the excluded slice
types, round 39's 16 Tuple_binding as the ctx:let
patterns and its one Array_binding as the excluded
[before, after] pattern, round 46's 6 closure
destructures as the ctx:closure patterns, round 37's
vec! 21 as the Vec_macro count.  The漏登记 is the
aggregate layer itself: 301 arrays, vec! lists and
tuple forms no round registered as a surface, in
particular the 48 argument arrays, 51 element pairs
and 39 tuple destructures.  No production deviation
found this round (test-only surface, no production cli
code touched).  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper aggregate data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Shapes, contexts and counts
only, no string or fixture values.

## Completeness deepening round 48: live-test helper explicit type surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper surface.  Rounds 20/22/24/26-47
transcribed the helper definitions, imports,
attributes and helper-body async/time, filesystem,
JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure and aggregate surfaces, but no
round extracted the explicit type spellings the 141
helper fns themselves carry -- round 20 kept only a
parameter count and the top return type, round 39
counted the 34 let ascriptions as a binding flag,
rounds 34/43/44 each counted one turbofish family,
round 35 four of the casts and round 45 the
reference types.  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans
excluded; the fn census reconciles exactly
565 = 424 cases + 141 helpers, the row set and
order equal the round-20 Helper_fn set and the
round-47 rows with async agreement): 441 entries,
every helper carrying at least one, 358 signature
spellings against 83 in-body (28 helpers spell a
type in-body, 113 signature only).  Async helpers
carry 243 against 198 sync; the in-body layer is
async-led too, 66 of 83 in 18 of 55 async helpers
against 17 in 10 sync.  Domains integration 299,
exec 107, support 27, doctor 8 (doctor signature
only); 39 files define helpers, 18 carry an
in-body type; max 28 in worktree_start_and_fork,
then daemon_startup 15, the two holding 43.
Param_type 222 in 116 (&Path 44, &str 36, &[&str]
15, &AbsolutePathBuf 15; 169 references, 20 of
those slices; self receivers 21 as &Self 16,
&mut Self 4, Self 1, so 201 named parameters over
99 names, codex_home 23 the mode; params per
helper 0 x25, 1 x56, 2 x37, 3 x8, 4 x10, 5 x2,
6 x3), Return_type 128 (13 implicit unit, none
spelling -> (); Result<()> 24,
Result<assert_cmd::Command> 16, Result<Value> 7;
102 Result family, 50 distinct), Generic_param 5
in 4 and Where_bound 3 in 2 (S/R/T/F/Fut, only R
bounded inline, no lifetime or const generic),
Let_annotation 34 in 17 (Value 11 plus
serde_json::Value 4, BTreeMap<_, _> 4, Vec<_> 3,
mut 5, plain 27, the 2 let Ok(item) variant
ascriptions, the sole dyn reader), Turbofish 35
in 10 (method 20 as collect 18 and parse 2, path
15 as Ok::<_, anyhow::Error> 11 and serde_json
from_slice/from_str 2 each; worktree alone 18),
Cast 8 in 4 (value casts usize 2, u32, u64; the
4 *const/*mut libc::c_void FFI pointer casts),
Closure_param_type 5 in 4 (all integration,
&wiremock::Request 4, &str 1, no closure return
annotation), Const_annotation 1 (MODEL_LABEL
&str; no static, no in-body type alias).  128
distinct subjects, &Path 44 the mode, then &str
38; the 11 subjects with >= 10 hold 218, 73
singletons; 144 distinct details, return:explicit
128 the mode; nesting 0 holds 255, 1 holds 125, 2
holds 57, 3 holds 4, none deeper; kinds per
helper 34 one, 80 two, 19 three, 5 four, 3 five.
Deepened in codex_cli_live_test_helper_type_surface
(1,395 lines, typed kind/domain variants, wired
into codex_cli_parse + codex_cli_selftest; selftest
total 1,735 + 21 = 1,756 checks, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli48).  Goldens pin every type
spelling, the exact round-20/round-47 row-set and
order equality and async agreement, per-domain
splits, subject/detail shapes and nesting.

Recheck of rounds 20/34/35/39/43/44/45/47 against
this extractor (registered, earlier rounds not
rewritten): round 39's ascription census reproduces
term for term (34 = Plain 27 + Mut 5 + Variant 2,
Value 15, BTreeMap 5, Vec 6, Result 2, slice and
dyn singletons), round 34's collect turbofish 18
with its Vec<_> 7 / String 6 split, round 44's 11
turbofish Ok constructors, round 43's 20 turbofish
method calls and its 3 serde_json turbofish calls
(the fourth serde spelling here is the
.map(serde_json::from_str::<Value>) fn-pointer
reference in exec worktree, not a call), round
35's Cast 4 as the value casts (the 4 raw-pointer
casts sat outside its conversion taxonomy), round
45's dyn reference type and 3 [u8] slice types
(the &[u8] let annotation plus the two daemon
tuple queues), round 47's 2 tuple types as the
same two queues.  Against round 20 the top returns
reproduce, with three registered deviations in its
detail strings: its () 14 is the 13 implicit
returns plus workspace_fixture, whose tuple return
(TempDir, AbsolutePathBuf) it filed as (); its self
census (&self 13, &mut 4, mut 1, free 123) misses
the 3 pub(super) &self methods of TestDaemon,
filed free with self counted in params
(command/lifecycle/pid, and new filed params:1 for
params:0), so its params distribution and this
round's differ exactly there and at remote_exec
start (6 named parameters here, params:5 there)
and run_code_under_sandbox (3 here, params:4 there
with the where clause folded into its return
detail).  The漏登记 is the explicit-type layer
itself: 441 spellings no round registered as a
surface, in particular the 222 parameter types,
128 returns and 35 turbofish targets.  No
production deviation found this round (test-only
surface, no production cli code touched).
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper type data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Type
spellings, site names and counts only, no string
or fixture values.

## Completeness deepening round 49: live-test helper-body postfix operator surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-48 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate and explicit-type
surfaces, but no round extracted the postfix
operators the 141 helper fns themselves spell -- the
? error propagation every scenario builder returns
through and the .await suspension points of the 55
async helpers, each previously counted only outside
another round's taxonomy (round 32 [?] 580 with 80
[.await?], round 40 await 191, round 39 the
+try/+await flags on let initializers).
Independently re-extracted from upstream 52baeae
over all 67 live-test .rs files (string/comment/
raw-string aware, nested fn bodies excluded from
their parent and counted in their own row, closure
bodies included, attribute spans excluded; the fn
census reconciles exactly 565 = 424 cases + 141
helpers, the row set and order equal the round-20
Helper_fn set and the round-48 rows with async
agreement): 771 entries in 111 helpers, the other
30 spelling neither operator in-body (every one
sync -- all 55 async helpers await).  Async-led:
async helpers carry 587 against 184 sync.  Domains
integration 656/84, exec 59/17, support 36/6,
doctor 20/4; 39 files define helpers, 35 carry
entries; max 176 in worktree_start_and_fork, then
daemon_startup 82 -- the two hold 258 of the 771.
Try_operator 580 in 100 (44 async carrying 396, 56
sync carrying 184; operand path: 246 with write 59,
cargo_bin 28, new 27, method: 167 with context 74
and canonicalize/output 17 each, await 80, call: 52
with git 14, try 25 the second ? of a ?? chain,
name: 8, macro:find_resource 1, paren 1; no field,
index, literal, struct or block operand tried
directly; followed by semi 374, close_paren 71,
comma 43, try 25, method: 41, index 4,
field:status 4, brace/close_brace/op:== 3 each,
else 2, body_tail 2, cast 1), Await_operator 191
in 55, exactly the async set (operand method: 104
with mount 24, send 20, received_requests 11,
path: 48 with timeout 17, call: 36 with timeout 8,
name: 2, async_block 1; followed by try 80, semi
64, method: 36 with context 24 and with_context 4,
brace 5, body_tail 4).  44 helpers spell both, 56
try only, 11 await only, 30 neither.  146 distinct
subjects, await 80 the mode, then method:context
74; 17 subjects >= 10 hold 476, 63 singletons; 38
distinct details, next:semi 438 the mode, then
next:try 105; brace depth 0 holds 465, 1 holds 109,
2 holds 79, 3 holds 46, 5 holds 32, max 9.
Deepened in codex_cli_live_test_helper_postfix_surface
(1,666 lines, typed kind/domain variants, wired
into codex_cli_parse + codex_cli_selftest; selftest
total 1,756 + 21 = 1,777 checks, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli49).  Goldens pin every operand and
following-token shape, the exact round-20/round-48
row-set and order equality and async agreement,
per-domain splits and depths.

Recheck of rounds 26/32/36/39/40/42/43 against this
extractor (registered, earlier rounds not
rewritten): round 32's [?] 580 in 100 helpers with
max 132 and the integration 502 / exec 31 / support
29 / doctor 18 split reproduce term for term as
Try_operator, its 80 [.await?] as the await
operand; rounds 26/40's await 191 reproduces as
Await_operator and round 26's all-55-async-await as
its 55 helpers; round 42's 36 directly
method-chained awaits reproduce as the await
next:method: count; round 43's post-call shapes
reproduce exactly as direct operands -- its 298
?-tried path/free calls are the 246 path: plus 52
call: try operands, its 84 .await-ed the 48 path:
plus 36 call: await operands; round 39's +try 259
/ +await 95 let-initializer flags are the subset of
these operators in a let initializer, not
re-registered here.  The漏登记 is the postfix layer
itself: 771 operators no round registered as a
surface, in particular the 374 statement-position
tries, the 25 ?? double propagations and the 36
await-then-contextualize chains.  No production
deviation found this round (test-only surface, no
production cli code touched).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper postfix data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Operand heads, following tokens and counts only,
no string or fixture values.

## Completeness deepening round 50: live-test helper-body named-entry surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-49 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type and
postfix-operator surfaces, but no round extracted the
named entries the 141 helper fns themselves spell --
every key: value pair inside their json! payloads and
every field of their struct literals, each previously
counted only as a shape or a field count of its own
round's taxonomy (round 28 kept the json! constructed
shape and first key, round 44 the struct literal
fields:<n> count).  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans
excluded; the fn census reconciles exactly 565 = 424
cases + 141 helpers, the row set and order equal the
round-20 Helper_fn set and the round-49 rows with
async agreement): 296 entries in 30 helpers, the
other 111 spelling no named entry in-body.  Async-led:
20 of 55 async helpers carry 215 entries against 10
of 86 sync carrying 81.  Domains integration 195/21,
exec 75/6, support 20/2, doctor 6/1; 39 files define
helpers, 18 carry entries; max 29 in
configured_daybreak_exec, then
respond_to_queue_request 26 and
check_streamed_final_message 24 -- the three hold 79
of the 296.  Json_entry 194 in 16 (integration 161,
exec 33, support/doctor none; keys 102 distinct, 68
singletons, id 14, name 12, source 9,
enterprise_managed 8, config_toml 7, contents 5, 8
camelCase protocol keys, dynamic:flag the sole
computed key; values string 87, object 29, array 23,
name: 16, bool: 10, macro: 8 with format 7, index: 6
with request 5, field:issuer 4, neg-number: 3 the
JSON-RPC error codes, number: 3, call:layer 2, null
2, method:join 1), Struct_field 98 in 16 (exec 42,
integration 30, support 20, doctor 6; explicit 68
against shorthand 30, no struct-update spread;
owners Self 25, ExecParams 11, Turn 10, AgentMessage
9, RemoteAppServerConnectArgs/TerminalSize/
MarketplaceConfigUpdate 8 each; explicit values none
20, string 10, number: 9, path-call: 7, path: 6,
name: 4, bool:/struct: 3 each, method:/borrow:array
2 each, call:Some/macro:vec 1 each; subjects 75
distinct, home/rows/cols 4 each), Pattern_field 4 in
run_probe (the sole SpawnedProcess pattern: shorthand
2, mut-shorthand 1, spread 1, no rename field
anywhere).  27 helpers spell one kind, 3 both json
and struct, none all three.  174 distinct subjects,
id 17 the mode, 127 singletons; 86 distinct details,
value:string 87 the mode; brace depth 1 holds 151, 2
holds 79, 3 holds 29, 4 holds 16, 5 holds 20, 8 the
one dynamic key, none at 0/6/7.  Deepened in
codex_cli_live_test_helper_named_entry_surface
(1,204 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,777 + 22 = 1,799 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli50).  Goldens pin every key, field,
owner and value-head shape, the exact round-20/
round-49 row-set and order equality and async
agreement, per-domain splits and depths.

Recheck of rounds 28/39/44/46 against this extractor
(registered, earlier rounds not rewritten): round
28's 39 json! macros carry these 194 entries, its 36
object first keys the depth-1 object entries' firsts
and its object:dynamic:flag the dynamic:flag entry;
round 44's 19 struct literals, 8 path struct variants
and 1 struct pattern are the 28 owner spans here,
their fields:<n> counts summing to the 98 struct
fields plus 3 pattern fields, the pattern +spread the
fourth Pattern_field; the 302 colon tokens of the 141
bodies reconcile exactly as 193 json string keys + 68
explicit struct fields + round 39's 34 let type
ascriptions + round 46's 5 typed closure parameters +
1 const ascription (MODEL_LABEL) + 1 dynamic json
key.  The漏登记 is the named-entry layer itself: 296
entries no round registered as a surface, in
particular the 87 string-valued json entries, the 30
shorthand struct fields and the 20 none-valued
optional fields.  No production deviation found this
round (test-only surface, no production cli code
touched).  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper named-entry data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Key and
field names, owner types, value-head forms and counts
only, no string or fixture values.

## Completeness deepening round 51: live-test helper-body pattern surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-50 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator and named-entry surfaces, but no
round extracted the patterns the 141 helper fns
themselves spell outside a plain let binding --
every for/if-let/while-let/let-else/match-arm/
select-arm/matches! pattern, every closure parameter
pattern and every destructuring let, each previously
counted only as a shape or a subject head of its own
round's taxonomy (round 39 kept the let forms, round
36 the arm counts, round 46 the closure parameter
subjects).  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files (string/
comment/raw-string aware, nested fn bodies excluded
from their parent and counted in their own row,
closure bodies included, attribute spans excluded
except the one cfg-gated match arm; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-50 rows with async agreement): 261
entries in 48 helpers, the other 93 spelling no
pattern beyond plain lets.  Async-led: 29 of 55 async
helpers carry 197 entries against 19 of 86 sync
carrying 64.  Domains integration 208/30, exec 48/14,
support 2/1, doctor 3/3; 39 files define helpers, 22
carry entries; max 70 in worktree_start_and_fork, then
daemon_startup 56 -- the two hold 126 of the 261.
Closure_param_pattern 107 in 26 (ident 92, typed 5,
wildcard 5, tuple destructure 6; request/metric 9
each; the 106 parameterised closures, 13 empty
closures spelling no pattern), Match_arm_pattern 39
in 10 (unit-path 20 plus the cfg(unix)-gated
UnknownMethodVariant, or-pattern 8, string-literal 4,
variant 4, wildcard/catch-all ident 1 each, no arm
guard), For_pattern 25 in 14 (ident 15, tuple 9, the
sole &byte ref pattern; impl Drop for excluded),
Matches_pattern 23 in 6, all async (or-pattern 12
incl. the 9-word command dispatch, unit-path 6,
variant 5, one guard), If_let_pattern 19 in 10 (15
head plus 4 let-chain, Some 16, Ok 3),
Let_destructure_pattern 17 in 11 (tuple 16, the sole
SpawnedProcess struct pattern fields:3+spread+mut),
Let_else_pattern 14 in 8 (Some 9, Ok 4, the one
[before, after] array), Select_arm_pattern 14 in 5,
all async (ident-form 12, bytes 5, guards 2, wildcard
and unit tuple 1 each, no else branch),
While_let_pattern 3 in 3.  Forms ident 124, variant
44 (every one elements:1; Some 27, Ok 15, Err 2),
tuple 32, unit-path 27, or-pattern 20 holding 59
alternatives, wildcard 7, string-literal 4,
array/struct/ref 1 each.  87 distinct subjects, tuple
32 the mode, 43 singletons; 29 distinct details,
form:ident 119 the mode; brace depth 0 holds 86, 1
holds 73, 2 holds 44, 3 holds 19, 4 holds 12, 5
holds 10, 6 holds 4, 7 holds 9, 8 holds 4.  Deepened
in codex_cli_live_test_helper_pattern_surface (1,215
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,799 + 24 = 1,823 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli51).  Goldens pin every form, subject
and flag shape, the exact round-20/round-50 row-set
and order equality and async agreement, per-domain
splits and depths.

Recheck of rounds 36/39/44/46/50 against this
extractor (registered, earlier rounds not rewritten):
the 588 let keywords reconcile exactly as round 39's
535 plain bindings (419 plain + 98 mut + 18 wildcard,
excluded here) plus 53 pattern entries (if-let 15,
let-chain 4, while-let 3, let-else 14, destructure
17), its Variant_binding 35 plus array let-else as
the 36 refutable lets, its for 26 as 25 For_pattern
plus the impl-for header; round 36's match 15 / 39
arms, matches! 23, guard-if 3 (2 select guards + 1
matches! guard) and => 54 (39 match + 14 select + 1
insta settings arm spelling no pattern) reproduce;
round 46's 119 closures reproduce as 107 parameter
patterns + 13 empty - 1 two-parameter closure, its
251 pipe tokens as 212 closure pipes + 39 or-pattern
separators (59 alternatives of 20 or-patterns);
round 44's tuple pattern-bind 35 sits inside the 32
tuple patterns of all positions here against its
let/for/closure-only census, round 50's Pattern_field
4 as the fields:3+spread of the sole struct pattern.
The漏登记 is the pattern layer itself: 261 patterns
no round registered as a surface, in particular the
39 match-arm patterns, the 20 or-patterns and the 14
select-arm patterns.  No production deviation found
this round (test-only surface, no production cli code
touched).  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper pattern data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Pattern
heads, forms and counts only, no string or fixture
values.

## Completeness deepening round 52: live-test helper-body brace-block surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-51 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry and pattern surfaces,
but no round extracted the brace blocks the 141
helper fns themselves spell -- every if/else/for/
while/loop/match/arm/closure/async/unsafe/let-else/
plain/macro/impl block, each previously counted only
as the keyword, pattern or closure of its own
round's taxonomy (round 36 kept the branching
keywords, round 46 the closures, round 51 the arm
patterns).  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files (string/
comment/raw-string aware, nested fn bodies excluded
from their parent and counted in their own row,
closure bodies included, attribute spans excluded;
the fn census reconciles exactly 565 = 424 cases +
141 helpers, the row set and order equal the
round-20 Helper_fn set and the round-51 rows with
async agreement): 380 entries in 53 helpers, the
other 88 spelling no brace block in-body.  Async-led:
33 of 55 async helpers carry 305 entries against 20
of 86 sync carrying 75.  Domains integration 329/34,
exec 34/11, support 11/5, doctor 6/3; 39 files
define helpers, 21 carry entries; max 123 in
daemon_startup, then worktree_start_and_fork 99 --
the two hold 222 of the 380.  If_block 193 in 34
(plain 61, has-else 74, else-if 33, and 34, negated
23, let 18, matches 16, or 12, cfg 6), Else_block 41
in 10, For_block 25 in 14 (array-literal iterable
17), Closure_block 25 in 8, Async_block 17 in 11,
Arm_block 16 in 7 (select parent 10, match parent
6), Match_block 15 in 10 (arms 2/3/4 as 8/5/2),
Let_else_block 14 in 8 (Some 9, Ok 4, array 1;
diverge continue 6, return/break 3 each,
anyhow::bail/ensure 1 each), Loop_block 10 in 7,
While_block 9 in 7 (negated 6, let 3), Macro_block 8
in 6 (select 7, allow_duplicates 1), Plain_block 4
in 3, Unsafe_block 2 in 2, Impl_block 1 (Drop).
42 distinct subjects, if 193 the mode, 21
singletons; 62 distinct details, cond:plain 61 the
mode; brace depth 0 holds 120, 1 holds 117, 2 holds
54, 3 holds 23, 4 holds 33, 5 holds 20, 6/7 hold 6
each, 8 holds 1.  Deepened in
codex_cli_live_test_helper_block_surface (1,242
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,823 + 20 = 1,843 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli52).  Goldens pin every kind, subject
and flag shape, the exact round-20/round-51 row-set
and order equality and async agreement, per-domain
splits and depths.

Recheck of rounds 36/44/46/50/51 against this
extractor (registered, earlier rounds not rewritten):
the 487 opening braces reconcile exactly as 380
block entries + 76 json! object braces + 27
struct-literal braces + 1 struct-pattern brace + 1
insta settings brace + 1 use-group brace + 1
nested-fn brace; the 196 if keywords as 193 If_block
plus round 36's 3 guard ifs, the 88 else keywords as
41 Else_block + 33 else-if heads + 14 Let_else_block;
round 36's If/For/While/Loop/Match/Let_else counts
and every condition flag reproduce term for term,
round 44/50's 28 struct owner spans as the excluded
27 + 1 struct braces, round 46's 119 closures as 25
Closure_block plus 94 expression bodies, round 51's
39 match-arm and 14 select-arm patterns as the
parents of the 6 + 10 Arm_block entries and its 19
if-let patterns inside the 18 let-flagged If_block
entries.  The漏登记 is the block layer itself: 380
blocks no round registered as a surface, in
particular the 41 else blocks, the 17 async blocks
and the 16 arm blocks.  No production deviation
found this round (test-only surface, no production
cli code touched).  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper block data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Introducers, forms and counts only, no string or
fixture values.

## Completeness deepening round 53: live-test helper-body bracket-group surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-52 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern and
brace-block surfaces, but no round extracted the
square-bracket groups the 141 helper fns themselves
spell as one surface -- every index, array literal,
vec! bracket, json! array, repeat, slice type and
slice pattern, each previously counted only inside
another round's taxonomy (round 41 kept the 123
indexes and tallied the other [ tokens outside its
taxonomy, round 37 the 21 vec! brackets, round 28
the json! values, round 51 the one array pattern).
Independently re-extracted from upstream 52baeae
over all 67 live-test .rs files (string/comment/
raw-string aware, nested fn bodies excluded from
their parent and counted in their own row, closure
bodies included, attribute spans excluded; the fn
census reconciles exactly 565 = 424 cases + 141
helpers, the row set and order equal the round-20
Helper_fn set and the round-52 rows with async
agreement): 276 entries in 63 helpers, the other 78
spelling no bracket group in-body.  Async-led: 35
of 55 async helpers carry 206 entries against 28
of 86 sync carrying 70.  Domains integration
225/37, exec 43/18, support 4/4, doctor 4/4; 39
files define helpers, 27 carry entries; max 87 in
worktree_start_and_fork, then daemon_startup 37 --
the two hold 124 of the 276.  Index_bracket 123 in
16 (string keys 109, number 10, range 3, name 1;
chained 18, try 4, inside json! 8; metric 13,
request 10, attribute 9), Array_bracket 99 in 36
(string-led 76, tuple-led 12, empty 6 all borrowed;
arg 48, borrowed 27, for-iter 17, block tail 5,
assign 1, &mut single 1; elems 3 x28, 2 x27,
trailing comma 27), Json_array_bracket 23 in 11
(object-led 9, empty 6, string-led 5; elems:1 16),
Macro_bracket 21 in 16, every one vec! (exec 12),
Repeat_bracket 6 in 3 ([0; 1], [0i32; 2] x2,
[0u8; 64] x2, [0; 8192] &mut), Type_bracket 3,
all &[u8] in daemon_startup (generic 2, ascription
1), Pattern_bracket 1 (the let-else [before, after]).
50 distinct subjects, string 81 the mode, vec 21,
19 singletons; 58 distinct details, key:string 82
the mode; brace depth 0 holds 92, 1 holds 71, 2
holds 56, 3 holds 26, 4 holds 9, 5/6 hold 4 each,
7 holds 13, 8 holds 1.  Deepened in
codex_cli_live_test_helper_bracket_surface (1,117
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,843 + 20 = 1,863 checks, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli53).  Goldens pin every kind, subject
and flag shape, the exact round-20/round-52 row-set
and order equality and async agreement, per-domain
splits and depths.

Recheck of rounds 28/37/41/51/52 against this
extractor (registered, earlier rounds not rewritten):
the 308 [ tokens reconcile exactly as 276 bracket
entries + 32 attribute brackets, round 41's census
reproducing term for term (123 indexes + 48 after (
+ 32 attribute + 30 after & + 23 after : + 21 vec![
+ 17 for-in + 6 after = + 5 after { + 2 after &mut
+ 1 let-else pattern), its 109 string keys, 18
chained and 4 try receivers reproducing; two
classifications corrected here -- of the 30 after-&
brackets 3 are the &[u8] slice type and only 27
array literals, and of the 2 &mut brackets only
[0; 8192] is a repeat, the other the single-element
[0] array; round 37's Vec_macro 21 in 16 and round
51's sole array pattern reproduce, round 52's 487
opening braces as 486 here plus the one nested-fn
brace excluded with its row; the 3,788 parenthesis
groups stay counted only, outside this round.  The
漏登记 is the bracket layer itself: 276 groups no
round registered as a surface, in particular the 99
array literals, the 23 json! arrays and the 6
repeats.  No production deviation found this round
(test-only surface, no production cli code touched).
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper bracket data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Heads,
forms and counts only, no string key or fixture
values.

## Completeness deepening round 54: live-test helper-body string-escape surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-53 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block
and bracket-group surfaces, but no round extracted
the escape sequences the 141 helper fns themselves
spell inside their string and byte-string literals --
the quote and newline escapes that build every
config.toml fixture line, the hex terminal queries
and replies the daemon scenario feeds and matches,
the carriage returns that submit each PTY prompt,
and the line continuations that fold the long
format! config templates, each previously counted
only as part of a literal another round's taxonomy
named (round 38 counted the string literals outside
its scalar taxonomy, round 33 the format templates,
round 53 the bracket groups).  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent
and counted in their own row, closure bodies
included, attribute spans excluded; the fn census
reconciles exactly 565 = 424 cases + 141 helpers,
the row set and order equal the round-20 Helper_fn
set and the round-53 rows with async agreement):
324 entries in 24 helpers, the other 117 spelling
no escape in-body, carried by 113 escape-bearing
literals (71 plain, 42 byte; 64 literals carry one
escape, the widest format! config template in
cloud_config new carries 36).  Async-led: 17 of 55
async helpers carry 272 entries against 7 of 86 sync
carrying 52.  Domains integration 284/19, exec
10/2, doctor 29/2, support 1/1; 39 files define
helpers, 16 carry entries; max 111 in daemon_startup,
then worktree_start_and_fork 45 and cloud_config new
36 -- the three scenario builders hold 192 of the
324.  Quote_escape 126 in 16, every one in a plain
literal building quoted config text (format-template
72, write 26, format-arg-block 18, replace 4),
Newline_escape 107 in 20 (format-template 67, write
22, join separator 3), Hex_escape 37 in only 3
helpers (x1b 32, x14 3, x03 2; byte 25 against plain
terminal needles 12), Carriage_escape 28 in 3
(push_back prompt 15, array-tuple input table 5,
send 3; byte 21 against plain 7), Line_continuation
22 in 3, every one folding a format! config template
(template 19, format-arg-block 3), Backslash_escape
4 in 2 (the two OSC reply terminators, the
split_once frame needle, the shell-script printf);
zero census tab/null/unicode/single-quote escapes in
any helper string literal.  8 distinct subjects,
quote 126 the mode; 22 distinct details,
ctx:format-template+placeholder 158 the mode (every
one of the 26 escape-bearing format templates and
the sole writeln template carries a placeholder),
then ctx:write 50, ctx:format-arg-block 26,
ctx:push_back-tuple+byte 24; byte-literal entries 48
against plain 276.  Brace depth 0 holds 184, 1 holds
54, 2 holds 46, 3 holds 16, 4 holds 4, 5 holds 17,
7 the 3 deepest, none at 6.  Deepened in
codex_cli_live_test_helper_escape_surface (1,166
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,944 checks incl. 21 new, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli54).  Goldens pin every kind, subject
and container shape, the exact round-20/round-53
row-set and order equality and async agreement,
per-domain splits and depths.

Recheck of rounds 33/38/53 against this extractor
(registered, earlier rounds not rewritten): the
2,011 string literals of the 141 bodies (attribute
spans excluded) reconcile as plain 1,927 (71
escape-bearing), byte 63 (42 escape-bearing -- two
thirds of every byte literal a helper spells carries
an escape), raw 20 and raw-byte 1, the raw forms
carrying one literal backslash between them (the
C:\workspace path), never an escape; round 38's
string census (plain 1,950, byte 63, raw 18 + 1
raw-byte) reproduces exactly once its two
classification differences are named -- it counted
the 21 attribute cfg strings (macos 12, x86_64 6,
linux 3, round 24's surface, excluded here) and
filed the 2 hash-less r-string literals as plain
where this extractor files them raw (1,927 + 21 + 2
= 1,950; 20 - 2 = 18), its byte 63 and char 6 +
byte-char 1 reproducing term for term, the 3
char-literal escapes (two backslash replace
arguments, one byte-newline) sitting with that char
census outside this taxonomy; round 33's 70 format
templates include these 26 escape-bearing ones,
every one placeholder-carrying as its census said;
round 53's bracket census (276 entries, 308 opening
brackets) and brace census (486) reproduce from the
same masked bodies.  The漏登记 is the escape layer
itself: 324 sequences no round registered as a
surface, in particular the 22 line continuations,
the 37 hex terminal bytes and the 48 byte-literal
escapes.  No production deviation found this round
(test-only surface, no production cli code touched).
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper escape data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Spellings, containers and counts only, no string or
fixture values.

## Completeness deepening round 55: live-test helper-body comment surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-54 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group and string-escape surfaces, but every
extractor so far treated comments as mask: no round
registered the comments the 141 helper fns
themselves spell -- the own-line prose recording why
a daemon/worktree scenario is shaped the way it is,
the single TODO(anp) in the sandbox helper, and the
/*name*/ argument labels naming the literal a call
passes.  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans
excluded; the fn census reconciles exactly 565 =
424 cases + 141 helpers, the row set and order equal
the round-20 Helper_fn set and the round-54 rows
with async agreement): 125 entries in 23 helpers,
the other 118 spelling no comment in-body.
Async-led: 12 of 55 async helpers carry 98 entries
against 11 of 86 sync carrying 27.  Domains
integration 95/13, exec 20/7, doctor 7/2, support
3/1; 39 files define helpers, 15 carry entries; max
39 in daemon_startup, then worktree_start_and_fork
33 -- the two hold 72 of the 125.  Prose_line_comment
87 in 15, every one own-line (zero trailing line
comments in any helper body), 8-15 words bar three
short ones, w10 the mode at 20; 73 of the 88 line
comments end in a period, 12 open (wrapped
sentences), 1 colon, 1 comma, 1 paren; 12 carry a
second sentence, 5 a parenthetical, 4 a digit.
Adjacent own-line runs: 69 runs, 53 singletons, 13
pairs, 3 triples.  Opening words A 10, The 9, Keep
5, 62 distinct over the 88 line comments.
Todo_line_comment 1 in 1 (the TODO(anp) PathUri note
in exec sandbox spawn_command_under_sandbox, the
only todo/fixme marker in any helper body).
Argument_label_block_comment 37 in 10, every one a
bare /*identifier*/ naming the following argument:
secs 13, n 6, arg0 4, millis 2, 12 singletons, 16
distinct labels; inline-arg 28 against leading-arg
9; no block comment in a helper body is prose, doc
or multi-word.  78 distinct subjects, secs 13 the
mode; 42 distinct details, inline-arg 28 the mode.
Brace depth 0 holds 47, 1 holds 34, 2 holds 20, 3
holds 5, 4 holds 10, 5 the 9 deepest.  Deepened in
codex_cli_live_test_helper_comment_surface (928
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,963 checks incl. 19 new, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli55).  Goldens pin every kind, subject
and shape, the exact round-20/round-54 row-set and
order equality and async agreement, per-domain
splits and depths.

Outside the taxonomy, counted here: the 67
live-test files spell 527 comments in all (329 line,
198 block, 57 doc), of which these 125 sit in helper
bodies (88 line, 37 block, zero doc) and the other
402 in the 424 cases and at top level; no comment
sits in a nested fn inside a helper or in an
attribute span, so the body-span count and the
taxonomy count agree at 125.  Recheck of rounds
52-54 against this extractor (registered, earlier
rounds not rewritten): the row set, order and async
flags reproduce round 54 exactly, and the masked
bodies behind round 52's 486 braces, round 53's 276
bracket groups and round 54's 324 escapes are the
same bodies whose 125 comments those rounds masked
away.  The漏登记 is the comment layer itself: 125
comments no round registered as a surface, in
particular the 37 argument labels and the sole
TODO(anp).  No production deviation found this round
(test-only surface, no production cli code touched).
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper comment data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Opening words, shapes and counts only, no comment
prose.

## Completeness deepening round 56: live-test helper-body trailing-comma surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-55 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape and comment surfaces,
but no round registered the trailing commas the 141
helper fns themselves spell -- the comma closing a
multiline argument list, array, struct literal,
json! object or match, each previously counted only
inside another round's taxonomy (round 47 flagged
trailing only on its own aggregate literals, round
53 counted the bracket groups, round 52 the brace
blocks).  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans
excluded; the fn census reconciles exactly 565 =
424 cases + 141 helpers, the row set and order equal
the round-20 Helper_fn set and the round-55 rows
with async agreement): 251 entries in 78 helpers,
the other 63 spelling none, every one ending its
line with the closer on the next line (zero
same-line, zero comment gaps).  Async-led: 39 of 55
async helpers carry 177 entries against 39 of 86
sync carrying 74.  Domains integration 185/49, exec
48/23, doctor 10/4, support 8/2; 39 files define
helpers, 29 carry entries; max 50 in
worktree_start_and_fork, then daemon_startup 22 --
the two hold 72 of the 251.  Paren_trailing_comma
150 in 63 (path-call 71 with write 43 in 22 helpers,
free-call 41, macro 13, tuple 13, method-call 10,
variant Some 2; elems:2 mode 88, last call 49 and
string 46), Bracket_trailing_comma 39 in 22 (array
27 -- for-in 10, arg 9, borrow 6, block-tail 2 --
and vec-macro 12; elems:5 mode 10, widest the
14-element local_command flag table),
Brace_trailing_comma 62 in 27 (json-object 23,
struct 19 with Self 6, match 13, struct-variant 6
with TerminalSize 4, select-macro 1; never depth
0).  83 distinct subjects, path-call:write 43 the
mode, 49 singletons; 54 distinct details,
elems:2/last:string 36 the mode.  Brace depth 0
holds 128, 1 holds 63, 2 holds 41, 3 holds 15, 4
holds 3, 5 the deepest 1.  Deepened in
codex_cli_live_test_helper_trailing_comma_surface
(1,052 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
1,982 checks incl. 19 new, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli56).  Goldens pin every kind, subject
and container shape, the exact round-20/round-55
row-set and order equality and async agreement,
per-domain splits and depths.

Outside the taxonomy, counted here: the 141 bodies
spell 1,631 commas in all, 251 trailing and 1,380
separators.  Recheck of rounds 47/52/53/55 against
this extractor (registered, earlier rounds not
rewritten): the row set, order and async flags
reproduce round 55 exactly; round 47's 52 aggregate
trailing flags reconcile term for term as this
surface's array 27 + vec-macro 12 + tuple 13 subset;
round 53's 276 bracket groups contain these 39
trailing brackets and round 52's 486 opening braces
these 62 trailing brace containers, the masked
bodies also reproducing round 49's 580 try operators
and round 39's 588 let bindings.  The漏登记 is the
trailing-comma layer itself: 251 commas no round
registered as a surface, in particular the 43
path-call:write fixture writes, the 23 json!
objects and the 13 match closings.  No production
deviation found this round (test-only surface, no
production cli code touched).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper trailing-comma data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Container heads, shapes and counts only, no argument
values.

## Completeness deepening round 57: live-test helper-body semicolon surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-56 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment and
trailing-comma surfaces, but no round registered the
semicolons the 141 helper fns themselves spell -- the
statement terminators closing every let, assertion
macro and fallible call, plus the six array-repeat
separators that are not terminators at all.
Independently re-extracted from upstream 52baeae over
all 67 live-test .rs files (string/comment/raw-string
aware, nested fn bodies excluded from their parent
and counted in their own row, closure bodies
included, attribute spans excluded from the statement
head; the fn census reconciles exactly 565 = 424
cases + 141 helpers, the row set and order equal the
round-20 Helper_fn set and the round-56 rows with
async agreement): 1,245 entries in 125 helpers, the
other 16 spelling none (single-expression bodies).
Async-led: 49 of 55 async helpers carry 871 entries
against 76 of 86 sync carrying 374.  Domains
integration 993/87, exec 178/24, doctor 29/5,
support 45/9; 39 files define helpers, 38 carry
entries; max 248 in worktree_start_and_fork, then
daemon_startup 232 -- the two hold 480 of the 1,245.
Let_semicolon 566 in 113 (tails try 198, method 141,
path-call 80, control-block 41, macro 32, await 25),
Expression_semicolon 417 in 87 (method 178, try 176,
await 39, macro 17), Macro_semicolon 177 in 42
(assert 68, assert_eq 58, ensure 37, eprintln 7,
assert_ne 6, bail 1), Jump_semicolon 48 in 21 and
never depth 0 (continue 23, return 22 with Ok 17,
break 3), Assignment_semicolon 16 in 10,
Item_semicolon 14 in 5 (use 12, const MODEL_LABEL,
struct StopDaemon), Array_semicolon 6 in 3 (every
one an array repeat [0; N]), Control_semicolon 1
(the match statement in exec server_error_exit
command).  162 distinct subjects, try 374 the mode,
method 324 and macro 228 in aggregate, path-call 81
(new 41), await 64, control-block 42 (else 29, match
13); 77 singletons.  19 distinct details,
next:name/eol 524 the mode, next:let/eol 369,
next:close-brace/eol 178, next:if/eol 88; 1,234 of
1,245 end their line, the 11 same-line exceptions
the 6 array repeats and 5 close-brace followers.
Brace depth 0 holds 625, 1 holds 242, 2 holds 180,
3 holds 77, 4 holds 17, 5 holds 56, 6 holds 22, 7
holds 12, 8 holds 13, 9 the deepest 1.  Deepened in
codex_cli_live_test_helper_semicolon_surface (1,483
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,001 checks incl. 19 new, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli57).  Goldens pin every kind, subject
and tail shape, the exact round-20/round-56 row-set
and order equality and async agreement, per-domain
splits and depths.

Outside the taxonomy, counted here: the 141 bodies
spell 1,246 semicolons in all, these 1,245 plus the
one inside the nested Drop impl in
worktree_start_and_fork counted in its own drop row;
zero empty semicolons anywhere.  Recheck of rounds
37/39/49/56 against this extractor (registered,
earlier rounds not rewritten): the row set, order
and async flags reproduce round 56 exactly; round
39's 552 statement bindings plus 14 let-else equal
the 566 Let_semicolon entries in the same 113
helpers; round 37's 375 macro invocations contain
these 177 macro statements and round 49's 580 try
and 191 await operators these 374 try tails and 64
await tails.  Extractor deviations found and fixed
this round: 11 #[cfg]-prefixed lets first read as
assignments, block statements (if/impl closings)
first swallowed the following statement head,
turbofish callees (collect::<Vec<_>>(), Ok::<_, _>)
first read as bare paren tails, and tuple-field
calls (self.0.output()) first lost their method head
to the number lexer; two golden counters also needed
exact-kind subjects (macro heads recur as expression
tails, try_recv contains try).  The漏登记 is the
semicolon layer itself: 1,245 terminators and
separators no round registered as a surface, in
particular the 177 assertion-macro statements and
the 6 array repeats.  No production deviation found
this round (test-only surface, no production cli
code touched).  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper semicolon data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Statement heads, tail heads and counts only, no
argument values.

## Completeness deepening round 58: live-test helper-body colon surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-57 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma
and semicolon surfaces, but no round registered the
single colons the 141 helper fns themselves spell --
the json! keys that build every RPC fixture, the
struct-literal fields that spell out the protocol
events, and the type ascriptions round 48 counted
only from the type side.  Independently re-extracted
from upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-57 rows with async agreement): 302
entries in 33 helpers, the other 108 spelling none.
Async-led: 21 of 55 async helpers carry 226 entries
against 12 of 86 sync carrying 76.  Domains
integration 211/23, exec 75/8, support 16/2, doctor
0/0; 39 files define helpers, 18 carry entries; max
30 in respond_to_queue_request, then
configured_daybreak_exec 29 and the two scenario
helpers 27 each.  Json_key_colon 194 in 16 (193
string keys plus the one computed (flag) key; 102
distinct keys, id 14, name 12, source 9; value heads
string 87, object 29, array 23, name 22, bool 10,
macro 8, number 6, chain 5, call and null 2 each;
never depth 0), Field_colon 68 in 10 (58 distinct
owner.field over 14 owners, AgentMessage/Turn/
ExecParams 9 each, TerminalSize.rows/.cols 4 each;
value heads name 24 with None 20, number 9,
string-chain 7, path-call 7; the only sync-led kind,
37 against 31; no struct-pattern field colon
anywhere), Let_type_colon 34 in 17 (Value 11 plus
serde_json::Value 4, BTreeMap<_, _> 4, Vec<_> 3),
Closure_param_colon 5 in 4 (&wiremock::Request 4,
contents &str 1), Const_type_colon 1 (MODEL_LABEL).
186 distinct subjects, 138 singletons; 68 distinct
details, string 90 in all the mode.  Brace depth 0
holds 24 (every one a type ascription), 1 holds 126,
2 holds 80, 3 holds 31, 4 holds 16, 5 holds 22, 6
none, 7 holds 2, 8 the deepest 1.  Deepened in
codex_cli_live_test_helper_colon_surface (1,297
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,020 checks incl. 19 new, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli58).  Goldens pin every kind, subject
and value-head shape, the exact round-20/round-57
row-set and order equality and async agreement,
per-domain splits and depths.

Outside the taxonomy, counted here: the 141 bodies
spell 2,714 colon characters in all -- these 302
single colons plus 2,412 inside the 1,206 path
separators ::; signature parameter and bound colons
stay outside the body with round 48.  Recheck of
rounds 28/39/48/51/57 against this extractor
(registered, earlier rounds not rewritten): the row
set, order and async flags reproduce round 57
exactly; the 40 type colons (34 let + 5 closure + 1
const) reproduce round 48's in-body ascription layer
spelling for spelling and round 39's 34 ascribed
bindings; the 194 json! keys sit inside round 28's
39 Json_macro sites; round 51's struct pattern
contributes no field colon.  Extractor deviations
found and fixed this round: the computed (flag)
json! key first read as an odd predecessor, the two
let Ok(item) : Result ascriptions first lost their
subject to the closing paren, and field colons
inside let-bound struct literals first read as type
ascriptions until the intervening = was required to
be absent; two golden counters also needed
kind-scoped details (field string values join the
json string mode, name:paths contains path).  The
漏登记 is the colon layer itself: 302 separators no
round registered as a surface, in particular the 194
json! keys and the 68 spelled-out protocol fields.
No production deviation found this round (test-only
surface, no production cli code touched).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper colon data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Keys, field names, type spellings and counts only,
no fixture values.

## Completeness deepening round 59: live-test helper-body equals surface (2026-12-25)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-58 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon and colon surfaces, but no round registered
the single equals signs the 141 helper fns themselves
spell -- the initializer equals behind every binding
round 39 counted from the name side, the select! arm
equals that bind each future, and the cfg key equals
that gate the platform branches.  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string aware,
nested fn bodies excluded from their parent and
counted in their own row, closure bodies included;
the fn census reconciles exactly 565 = 424 cases +
141 helpers, the row set and order equal the round-20
Helper_fn set and the round-58 rows with async
agreement): 646 entries in 114 helpers, the other 27
spelling none.  Async-led: 47 of 55 async helpers
carry 452 entries against 67 of 86 sync carrying 194.
Domains integration 493/78, exec 101/22, support
34/9, doctor 18/5; 39 files define helpers, 38 carry
entries; max 120 in worktree_start_and_fork, then
daemon_startup 104 -- the two hold 224 of the 646.
Let_equals 552 in 112 (output 23, wildcard 18, mut
cmd 15, mut subjects 98; right hands path-call:new+try
60, path-call:new 25, macro:format 19), Let_else_equals
14 in 8 (Some 9, Ok 4, array 1), Condition_let_equals
22 in 12 (if_let 15, let_chain 4, while_let 3),
Select_arm_equals 14 in 5 and every one async (bytes
5, guarded 2, never depth 0), Assignment_equals 16
in 10 (existing_daemon and skipping 2 each, field,
deref and index pairs; no compound assignment
anywhere), Attribute_cfg_equals 21 in 8 (target_os
15, target_arch 6; cfg 7, cfg-all 8, cfg-not 2,
cfg-not-all 4), Macro_cfg_equals 5 in 3 (target_os 4,
target_env 1), Const_equals 1 (MODEL_LABEL),
Format_arg_equals 1 (width).  358 distinct subjects,
261 singletons; 261 distinct details, path-call:new+try
60 the mode.  Brace depth 0 holds 386, 1 holds 121,
2 holds 49, 3 holds 32, 4 holds 9, 5 holds 26, 6
holds 8, 7 holds 9, 8 the deepest 6.  Deepened in
codex_cli_live_test_helper_equals_surface (1,542
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,040 checks incl. 20 new, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli59).  Goldens pin every kind, subject
and right-hand shape, the exact round-20/round-58
row-set and order equality and async agreement,
per-domain splits and depths.

Outside the taxonomy, counted here: the 141 bodies
spell 973 equals characters outside strings and
comments -- these 646 single equals plus 252 inside
the 126 equality operators, 14 in !=, 5 in >=, 1 in
<=, 54 in the fat arrows and 1 in the inclusive
range 43..=128; signature and generic-default equals
sit outside the body, and no type-alias, static,
discriminant, associated-type or generic-default
equals occurs in-body.  Recheck of rounds 39/57/58
against this extractor (registered, earlier rounds
not rewritten): the row set, order and async flags
reproduce round 58 exactly; the let family
552 + 14 + 22 reproduces round 39's 588 bindings with
its contexts, 98 mut and 18 wildcard subjects and
+try 259 / +await 95 / both 69 flags helper for
helper; the 16 assignments are round 57's 16
Assignment_semicolon entries in the same 10 helpers;
the 14 select! arms are round 39's 14 select branches
inside the 54 fat arrows (39 match, 14 select, 1
insta); the const equals is round 58's MODEL_LABEL
const colon from the value side.  Extractor
deviations found and fixed this round: an if/match
right hand first read its else as let-else (14 false
entries), the inclusive range first split at the
number lexer into a false assignment, a condition-let
name before its block brace first read as a struct
literal, and the const type ascription first hid the
const keyword.  The漏登记 is the equals layer itself:
646 separators no round registered as a surface, in
particular the 14 select! arm equals and the 26 cfg
key equals.  No production deviation found this round
(test-only surface, no production cli code touched).
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper equals data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Pattern, key and head names and counts only, no
fixture values.

## Completeness deepening round 60: live-test helper-body pipe surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-59 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon and equals surfaces, but no round
registered the pipe characters the 141 helper fns
themselves spell -- the closure parameter delimiters
round 46 counted from the closure side, the
or-pattern separators round 51 counted from the
pattern side, and the two halves of every logical-or
round 40 counted as one operator.  Independently
re-extracted from upstream 52baeae over all 67
live-test .rs files (string/comment/raw-string aware,
nested fn bodies excluded from their parent and
counted in their own row, closure bodies included;
the fn census reconciles exactly 565 = 424 cases +
141 helpers, the row set and order equal the round-20
Helper_fn set and the round-59 rows with async
agreement): 317 entries in 34 helpers, the other 107
spelling none.  Async-led: 19 of 55 async helpers
carry 241 entries against 15 of 86 sync carrying 76.
Domains integration 259/20, exec 54/12, support 4/2,
doctor 0/0; 39 files define helpers, 19 carry
entries; max 102 in worktree_start_and_fork, then
daemon_startup 81 -- the two hold 183 of the 317.
Closure_open_pipe 106 and Closure_close_pipe 106 in
the same 26 (request/metric 9, line 7; contexts map
17, any 13, flat_map 12, move 4, let 1; bodies expr
85, block 21, typed block 5), Empty_closure_open_pipe
13 and Empty_closure_close_pipe 13 in the same 7
(with_context 10, iife 1; expr 9, block 4),
Or_pattern_pipe 39 in 3 and every one async (matches
25, match_arm 14, string left heads 26),
Logical_or_left_pipe 20 and Logical_or_right_pipe 20
in the same 7 (matches/literal left heads 4 each,
rhs:paren 3).  67 distinct subjects, () and string 26
the modes; 51 distinct details, body:expr 94 the
mode.  Brace depth 0 holds 116, 1 holds 90, 2 holds
49, 3 holds 18, 4 holds 10, 5 holds 14, 6 holds 4, 7
holds 14, 8 the deepest 2.  Deepened in
codex_cli_live_test_helper_pipe_surface (1,377 lines,
typed kind/domain variants, wired into codex_cli_parse
+ codex_cli_selftest; selftest total 2,061 checks
incl. 21 new, 0 failures; dune build -j 2, isolated
build dir + TMPDIR=~/workspace/.tmp-cache/cli60/tmp).
Goldens pin every kind, subject and shape, the exact
round-20/round-59 row-set and order equality and
async agreement, per-domain splits and depths.

Outside the taxonomy, counted here: the 141 bodies
spell 317 pipe characters outside strings and
comments and every one is entered -- 212 closure
parameter delimiters, 26 inside the 13 empty-closure
pairs, 39 or-pattern separators and 40 inside the 20
logical-or operators; no bitwise-or, or-assign,
closure-parameter or-pattern or leading arm pipe
occurs anywhere.  Recheck of rounds 34/40/46/51/59
against this extractor (registered, earlier rounds
not rewritten): the row set, order and async flags
reproduce round 59 exactly; the 119 closures
reproduce round 46 helper for helper (subject,
context, body form and opening depth agree on all
119; plain 102, empty 13, move 4; the 73
iterator-adapter openings are round 34's closure
arguments); the 39 or-pattern separators are round
51's 251 single pipes minus the 212 closure
delimiters, its 20 or-patterns holding 59
alternatives from the joint side; the 20 logical-or
operators reproduce round 40's Or_or count, helper
set, left heads and depths exactly, its rhs naming
the terminal chain head where this round names the
first right-hand head -- the same 20 operators read
from opposite ends of the right operand.  Extractor
deviations found and fixed this round: the adjacent
empty-closure pair first read as a logical-or until
the preceding open paren was required to decide, the
two comma-led closure openings first lost their
context until the enclosing call paren was recovered,
and the matches! variant separator first read as a
match arm until the matches! span was tracked.  The
漏登记 is the pipe layer itself: 317 separators no
round registered as a surface, in particular the 39
or-pattern joints and the 26 empty-closure halves
that masquerade as logical-or.  No production
deviation found this round (test-only surface, no
production cli code touched).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper pipe data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Pattern, key and head names and counts only, no
fixture values.

## Completeness deepening round 61: live-test helper-body ampersand surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-60 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals and pipe surfaces, but no
round registered the ampersand characters the 141
helper fns themselves spell -- the single borrows
round 45 counted from the operand side and the two
halves of every logical-and round 40 counted as one
operator.  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files (string/
comment/raw-string aware, nested fn bodies excluded
from their parent and counted in their own row, the
nested StopDaemon drop signature's &mut self staying
in the parent row, closure bodies included; the fn
census reconciles exactly 565 = 424 cases + 141
helpers, the row set and order equal the round-20
Helper_fn set and the round-60 rows with async
agreement): 496 entries in 78 helpers, the other 63
spelling none.  Async-led: 40 of 55 async helpers
carry 380 entries against 38 of 86 sync carrying 116.
Domains integration 414/51, exec 42/16, support 21/7,
doctor 19/4; 39 files define helpers, 28 carry
entries; max 155 in worktree_start_and_fork, then
daemon_startup 105 -- the two hold 260 of the 496.
Shared_ampersand 333 in 68 (prev open-paren 252,
comma 70, equals 9; next ident 220, field-chain 70,
path-call 17), Slice_ampersand 27 in 10 (array 21,
empty slice 6), Mutable_ampersand 15 in 12 (prev
open-paren 12; 16 &mut spellings with the dyn type),
Reference_type_ampersand 12 in 6 and every one async
(wiremock::Request and str 4 each, [u8] 3, dyn 1; no
lifetime ever spelled), Reference_pattern_ampersand 1
(for &byte in feed), Logical_and_left_ampersand 54
and Logical_and_right_ampersand 54 in the same 12
(daemon_startup 24, worktree_start_and_fork 13; left
head literal 12, rhs:contains 15, let-chain
rhs:let:Some/Ok 2 each; no bitwise-and or and-assign
anywhere).  147 distinct subjects, literal 26 the
mode; 58 distinct details,
prev:open-paren/next:ident 163 the mode.  Preceding
tokens over the 388 singles: open-paren 272, comma
92, equals 10, colon 10, word:in/pipe/word:for/
open-bracket 1 each.  Brace depth 0 holds 212, 1
holds 102, 2 holds 73, 3 holds 32, 4 holds 23, 5
holds 30, 6 holds 6, 7 holds 16, 8 none, 9 the
deepest 2.  Deepened in
codex_cli_live_test_helper_ampersand_surface (1,575
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,083 checks incl. 22 new, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli61/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-60
row-set and order equality and async agreement, the
single-kind totals against the round-45 registry and
the logical-and total against round 40's And_and
entries, per-domain splits and depths.

Outside the taxonomy, counted here: the 141 bodies
spell 496 ampersand characters outside strings and
comments and every one is entered -- 388 singles and
108 inside the 54 logical-and operators; the 196
ampersand spellings in the helper signatures
themselves (104 helpers, round 45's count) sit
outside the body.  Recheck of rounds 40/45/60 against
this extractor (registered, earlier rounds not
rewritten): the row set, order and async flags
reproduce round 60 exactly; the 388 singles reproduce
round 45 entry for entry (kind, subject and depth
agree on all 388); the 54 logical-ands reproduce
round 40's And_and count, helper set, left/right
heads and depths exactly, entered here as two halves
where it entered one operator.  Extractor deviations
found and fixed this round: the
&String::from_utf8_lossy path first read as a
string-literal borrow until the masked-string
placeholder was required to stand alone, and the
nested drop signature first lost its &mut self until
nested bodies were excluded without their signatures.
The 漏登记 is the ampersand layer itself: 496
characters no round registered as a surface, in
particular the 108 logical-and halves and the 272
open-paren-led argument borrows.  No production
deviation found this round (test-only surface, no
production cli code touched).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper ampersand data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 62: live-test helper-body exclamation surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-61 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe and ampersand
surfaces, but no round registered the exclamation
characters the 141 helper fns themselves spell --
the macro bangs round 37 counted from the invocation
side and the negation and not-equal bangs round 40
counted as operators.  Independently re-extracted
from upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census
reconciles exactly 565 = 424 cases + 141 helpers, the
row set and order equal the round-20 Helper_fn set
and the round-61 rows with async agreement): 464
entries in 79 helpers, the other 62 spelling none.
Async-led: 46 of 55 async helpers carry 354 entries
against 33 of 86 sync carrying 110.  Domains
integration 390/48, exec 58/23, support 12/6, doctor
4/2; 39 files define helpers, 27 carry entries; max
98 in daemon_startup, then worktree_start_and_fork
89 and packaged_daemon_launch 44 -- the three hold
231 of the 464.  Macro_exclamation 375 in 74 (delim
paren 346, bracket 21, brace 8; prev semicolon 136,
open-brace 53, equals 45, open-paren 39; format 70,
assert 68, assert_eq 58, ensure 37; 44
path-qualified), Negation_exclamation 75 in 21 (prev
open-paren 31, word:if 23, and-and 11, word:while 6;
next call 59, name 12, macro 4; exists 16, contains
14, success 9, is_empty 7), Not_equal_exclamation 14
in 5 (rhs Some 7, literal and previous_pid 2;
and_then 3; no never-type, macro-definition or
attribute bang anywhere).  54 distinct subjects,
format 70 the mode; 43 distinct details,
delim:paren/prev:semicolon 135 the mode.  Brace
depth 0 holds 190, 1 holds 123, 2 holds 65, 3 holds
17, 4 holds 12, 5 holds 39, 6 holds 8, 7 holds 4, 8
the deepest 6.  Deepened in
codex_cli_live_test_helper_exclamation_surface (1,478
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,103 checks incl. 20 new, 0 failures; dune build
-j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli62/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-61
row-set and order equality and async agreement, the
macro per-helper counts and names against the
round-37 registry and the negation/not-equal totals
against round 40's entries, per-domain splits and
depths.

Outside the taxonomy, counted here: the 141 bodies
spell 464 exclamation characters outside strings and
comments and every one is entered -- 375 macro
bangs, 75 negations and 14 not-equal bangs.
Recheck of rounds 37/40/61 against this extractor
(registered, earlier rounds not rewritten): the row
set, order and async flags reproduce round 61
exactly; the 375 macro bangs reproduce round 37
entry for entry on per-helper counts and qualified
names; the 75 negations and 14 not-equals reproduce
round 40 entry for entry on subject and depth, the
feed literal-receiver starts_with pair reading
next:call here against its operand:name there.
Extractor deviations found and fixed this round: the
negation operand scan first overran the condition
block brace into the guarded body until the operand
was parsed as a postfix chain, and the not-equal
depth first read 0 until the parenthesis-matching
counter stopped shadowing the brace depth.  The
漏登记 is the exclamation layer itself: 464
characters no round registered as a surface, in
particular the 136 semicolon-led statement macros
and the 31 open-paren-led assert/ensure negations.
No production deviation found this round (test-only
surface, no production cli code touched).  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper exclamation data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 63: live-test helper-body angle-bracket surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-62 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand and
exclamation surfaces, but no round registered the
angle-bracket characters the 141 helper fns themselves
spell -- the turbofish opens round 48 counted from the
type side, the ordering comparisons round 40 counted
as operators and the fat-arrow halves round 57 counted
from the equals side.  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set and
order equal the round-20 Helper_fn set and the round-62
rows with async agreement; extractor validated against
known totals ? 580, ! 464, & 496, | 317 before use):
195 entries in 26 helpers, the other 115 spelling
none.  Async-led: 16 of 55 async helpers carry 164
entries against 10 of 86 sync carrying 31.  Domains
integration 164/16, exec 28/8, support 3/2, doctor
0/0; 39 files define helpers, 16 carry entries; max
76 in worktree_start_and_fork, then daemon_startup 32
-- the two hold 108 of the 195.  Turbofish_open_angle
35 in 10 (collect 18, Ok 11, from_slice/parse/from_str
2 each; arg:_ 11, Vec 7, String 6), Generic_open_angle
31 in 11 (Vec 15, Result 6, BTreeMap 5, HashMap 4,
VecDeque 1; arg:_ 19), Generic_close_angle 66 in 16
stack-paired with the 35+31 opens (next open-paren 34,
equals 15, close-angle 15; no close before question or
dot), Fat_arrow_angle 54 in 12 (recv 7, literal-pattern
5, SlowReplacement 3; next open-brace 16, word:Some 6;
one insta with_settings snapshot_path arm),
Comparison_angle 9 in 5 (>= 5, > 2, < and <= 1 each;
no shift, chained comparison or return arrow anywhere).
48 distinct subjects, collect 36 the mode; 40 distinct
details, next:open-paren 36 the mode.  Brace depth 0
holds 47, 1 holds 52, 2 holds 45, 3 holds 18, 4 holds
10, 5 holds 12, 6 holds 3, 7 none, 8 the deepest 8.
Deepened in codex_cli_live_test_helper_angle_surface
(1,225 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,128 checks incl. 21 new goldens and 4 new parameter
differential probes, 0 failures; dune build -j 2,
isolated build dir + TMPDIR=~/workspace/.tmp-cache/
cli63/tmp).  Goldens pin every kind, subject and shape,
the exact round-20/round-62 row-set and order equality
and async agreement, the turbofish callees against the
round-48 registry entry for entry per helper and the
comparison totals against round 40's Less/Less_equal/
Greater/Greater_equal entries, per-domain splits and
depths.  Parameter differential probes added to
codex_cli_sandbox_argument_probes: changing the -s
value (all three modes pairwise), the -a value, the -c
override value and the -c override key each change the
parsed result, guarding the -s/-a/-c bridges against
regression.

Outside the taxonomy, counted here: the 141 bodies
spell 68 less-than and 127 greater-than characters
outside strings and comments and every one is entered
-- 66 generic opens and 2 ordering less-thans; 66
generic closes, 54 fat-arrow halves and 7 ordering
greater-thans; no for<> bound, qualified path, shift
or return arrow occurs.  Recheck of rounds 40/48/57/62
against this extractor (registered, earlier rounds not
rewritten): the row set, order and async flags
reproduce round 62 exactly; the 35 turbofish opens
reproduce round 48 entry for entry on callee head; the
9 comparisons reproduce round 40 entry for entry on
subject and depth; the 54 fat arrows reproduce round
57's outside-taxonomy count.  Extractor deviations
found and fixed this round: the parse::<u32> close
first read as a comparison until the generic stack was
required to decide, the VecDeque<(&str, &[u8])> close
first read as a comparison until a digit right-hand
side was required for ordering, and the literal:60/
literal:1024 right-hand sides first truncated to one
digit.  The angle layer is the unregistered surface:
195 characters no round registered, in particular the
66 stack-paired closes and the 15 nested close-angle
sequences.  No production deviation found this round
(test-only surface; the only production-adjacent change
is the added differential probes pinning existing
-s/-a/-c behaviour).  Remaining untranscribed cli
surface: none known; live replay of the 424 stays with
the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper angle-bracket data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 64: live-test helper-body sigil surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-63 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand, exclamation
and angle-bracket surfaces, but no round registered
the hash and at sigils the 141 helper fns themselves
spell -- the in-body #[cfg(...)] gates round 43
counted only as 32 attribute spans outside its call
taxonomy and the lone insta inline-snapshot @ no
round counted.  Independently re-extracted from
upstream 52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set and
order equal the round-20 Helper_fn set and the round-63
rows with async agreement; extractor validated against
known totals ? 580, ! 464, & 496, | 317, < 68, > 127
before use): 33 entries in 10 helpers, the other 131
spelling neither sigil.  Async-led: 6 of 55 async
helpers carry 22 entries against 4 of 86 sync carrying
11.  Domains integration 22/6, exec 4/2, support 2/1,
doctor 5/1; 39 files define helpers, 9 carry entries;
max 10 in daemon_startup, then worktree_start_and_fork
6 and the doctor path-safety new 5 -- the three hold
21 of the 33.  Cfg_attribute_hash 32 in 9 (predicate
unix 8, target_os 7, all(target_os,target_arch) 4,
windows 4, not(unix) 4, not(all(...)) 2, not(target_os)
2, not(windows) 1; gated next:let 11, next:if 7,
next:expr:std 4, next:block 3, next:macro:ensure 2,
next:expr:fs 2, next:expr:cli 2, next:match-arm 1; no
any(...), debug_assertions, cfg_attr, inner attribute
or other attribute head in-body), Snapshot_at 1 in 1
(the insta assert_snapshot inline-snapshot raw-string
marker, depth 1; no at-binding or macro metavariable
in-body).  9 distinct subjects, unix 8 the mode; 9
distinct details, next:let 11 the mode.  Brace depth 0
holds 23, 1 holds 8, 2 holds 1, 3 through 7 none, 8
the deepest 1.  Deepened in
codex_cli_live_test_helper_sigil_surface (929 lines,
typed kind/domain variants, wired into codex_cli_parse
+ codex_cli_selftest; selftest total 2,164 checks incl.
20 new goldens and 16 new parameter differential
probes, 0 failures; dune build -j 2, isolated build
dir + TMPDIR=~/workspace/.tmp-cache/cli64/tmp).
Goldens pin every kind, subject and shape, the exact
round-20/round-63 row-set and order equality and async
agreement, per-domain splits and depths.  Parameter
differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9: duplicate -a wording, -c
missing-value wording at root and exec, -c repeatable
accumulation in order with order-swap changing the
result, --config=/-c form agreement, inner-equals and
empty -c values preserved, -s/-a attached/equal form
agreement, exec -s value change, root --help -s/-a/-c
lines and possible values with approval descriptions,
exec --help carrying -s/-c but no --ask-for-approval,
-h differing from --help, and invalid -s/-a error tail
wording.  One oracle/source divergence found and
registered as version drift, not a defect: oracle -c
help still reads Override a configuration value where
upstream 52baeae config_override.rs reads Deprecated.
Override a legacy configuration key; occx matches the
source and the probe pins the source wording.

Outside the taxonomy, counted here: the 141 bodies
spell 32 hash and 1 at characters outside strings and
comments and every one is entered -- 32 cfg gates and
1 snapshot marker; dollar, percent, caret, tilde,
backslash and backtick each occur 0 times outside
strings and comments.  Recheck of rounds 20/43/63
against this extractor (registered, earlier rounds not
rewritten): the row set, order and async flags
reproduce round 63 exactly; the 32 hashes reproduce
round 43's attribute-span total and its 47 inner calls
reconcile as cfg 32 plus not 9 plus all 6, the negated
and conjunction predicate totals here.  Extractor
deviations found and fixed this round: the masked
predicate strings first hid the target_os key shape
until the predicate was re-read unmasked with values
folded to keys, and the at first read as a pattern
binding until its insta context was required.  The
sigil layer is the unregistered surface: 33 characters
no round registered, in particular the 11 cfg-gated
let bindings and the lone snapshot at.  No production
deviation found this round (test-only surface; the
only production-adjacent change is the added
-s/-a/-c help/error differential probes).  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper sigil data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 65: live-test helper-body underscore surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-64 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand, exclamation,
angle-bracket and sigil surfaces, but no round
registered the underscores the 141 helper fns
themselves spell -- the inferred-type arguments round
48 counted only inside its turbofish subjects, the
let-discard bindings round 39 folded into its plain-let
total and the pattern wildcards rounds 46/51 kept as
flags.  Independently re-extracted from upstream
52baeae over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included; the fn census reconciles
exactly 565 = 424 cases + 141 helpers, the row set and
order equal the round-20 Helper_fn set and the round-64
rows with async agreement; extractor validated against
known totals ? 580, ! 464, | 317, < 68, > 127, # 32,
@ 1 before use): 82 entries in 27 helpers, the other
114 spelling no standalone or underscore-prefixed
underscore.  Async-led: 18 of 55 async helpers carry
64 entries against 9 of 86 sync carrying 18.  Domains
integration 65/19, exec 11/6, support 6/2, doctor
0/0; 39 files define helpers, 17 carry entries; max 26
in worktree_start_and_fork, then daemon_startup 13 --
the two hold 39 of the 82.  Type_inference 40 in 14
(Vec 12 all arg:sole, Ok 12 all Ok::<_, anyhow::Error>
arg:first, BTreeMap 8 as four pairs, HashMap 6 as three
nested pairs, Result 3; positions first 18, second 10,
sole 12, 16 nested inside a second angle pair),
Let_discard 18 in 9 (rhs:method 9, rhs:path-call 6
incl. libc::close 4, rhs:free-call and rhs:macro 2
each), Tuple_pattern_wildcard 12 in 7 (elem:second 10,
elem:first 2; let-tuple 4, closure-tuple 3, Some 2,
Ok 2), Closure_param_wildcard 5 (sole 3, second 1,
typed-sole 1), Underscore_prefixed_name 3 (_server and
_model fields, _daemon let-binding),
Variant_pattern_wildcard 2 (Err(_), Ok(Ok(_))),
Match_arm_wildcard 1 (_ => unreachable!()),
Assignment_discard 1 (bare _ = tokio::time::sleep,
depth 5).  28 distinct subjects, Ok 15 the mode; 19
distinct details, elem:second and arg:second 10 each.
Brace depth 0 holds 24, 1 holds 30, 2 holds 10, 3
holds 7, 4 holds 2, 5 holds 6, 6 none, 7 holds 2, 8
the deepest 1.  Deepened in
codex_cli_live_test_helper_underscore_surface (1,011
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,206 checks incl. 23 new goldens and 19 new parameter
differential probes, 0 failures; dune build -j 2,
isolated build dir + TMPDIR=~/workspace/.tmp-cache/
cli65/tmp).  Goldens pin every kind, subject and shape,
the exact round-20/round-64 row-set and order equality
and async agreement, per-domain splits and depths.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9: -a=never/-anever/
--ask-for-approval=never and -s=read-only form
agreement with value change changing the result,
-cfoo=bar attached override kept and value-sensitive,
exec -a rejected with the '-- -a' tip and exec usage,
--sand abbreviation rejected with the '--sandbox'
suggestion, empty -s value and flag/separator as -s
value both missing-value wording, uppercase -s value
rejected, -c dash value rejected as unexpected '-f',
-- separator demoting -s/-c to prompt at root and
exec (a second post-separator token is the excess-
positional error), root -c accumulating in order with
exec -c, and the missing-value precedence: a value arg
followed by an undefined flag reports that flag as
unexpected (-c -foo=bar, -s -x, -c --bogus) while a
defined flag keeps the missing-value wording (-c -s).
One production deviation found and fixed in
codex_clap.ml: occx reported the missing value for
-c -foo=bar where clap reports unexpected '-f'; the
long, short and multi value paths now delegate an
undefined flag token to the ordinary unknown-flag
error, defined flags and -- keeping missing-value.

Outside the taxonomy, counted here: the 141 bodies
spell 79 standalone underscore tokens and 3
underscore-prefixed identifiers outside strings and
comments and every one is entered -- 40 inferred
arguments, 18 let-discards, 12 tuple wildcards, 5
closure-parameter wildcards, 2 variant wildcards, 1
match-arm wildcard, 1 bare assignment discard and 3
prefixed names; the remaining 2,460 underscore
characters sit inside ordinary identifiers and no
identifier ends with an underscore.  Recheck of rounds
20/39/46/48/51/57/64 against this extractor
(registered, earlier rounds not rewritten): the row
set, order and async flags reproduce round 64 exactly;
the 18 let-discards sit inside round 39's 535 plain
lets; the 5 closure-parameter wildcards reproduce
rounds 46/51's wildcard parameters; the 40 inferred
arguments extend round 48's arg:_ turbofish subjects
to annotation spellings; the ampersand total here is
495 against round 57's 496, the one character being
the nested StopDaemon drop signature's &mut self
inside worktree_start_and_fork, excluded with the
nested fn by this extractor and entered in the parent
by round 57 -- registered as an extractor-boundary
difference, not a defect in either round.  Extractor
deviations found and fixed this round: tuple subjects
first read as bare tuple/let until the grandparent
variant head was required, and the nested flag first
marked every second argument until angle balance since
the last statement boundary was required.  The
underscore layer is the unregistered surface: 82
tokens no round registered, in particular the 12
Ok::<_, anyhow::Error> pins and the lone bare
assignment discard.  The one
production deviation above (missing-value precedence
in codex_clap.ml) was fixed this round; the underscore
surface itself is test-only.  Version drift
registered, not a defect: oracle exec -c with a value
lacking '=' passes clap and fails later with Error
parsing -c overrides: Invalid override (missing '='),
a post-parse validation occx performs downstream of
the cli parse surface probed here, so no parse-level
probe pins it; the round-64 -c help-text drift
(oracle Override a configuration value against source
Deprecated/legacy) still stands.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper underscore data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 66: live-test helper-body self/Self surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds 20/22/24/26-65
transcribed the helper definitions, imports, attributes
and helper-body async/time, filesystem, JSON, network,
environment/configuration, process-launch, assertion/
failure, text, collection/iterator, conversion/
ownership, control-flow, macro-invocation, scalar-
literal, binding, value-operator, projection, method-
call, free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type, postfix-
operator, named-entry, pattern, brace-block, bracket-
group, string-escape, comment, trailing-comma, semicolon,
colon, equals, pipe, ampersand, exclamation, angle-
bracket, sigil and underscore surfaces, but no round
registered the self and Self tokens the 141 helper fns
spell in-body.  This round transcribes that surface 1:1
per helper, in body order, over all 67 live-test .rs
files (string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own row,
closure bodies included, receiver signatures outside the
body never counted; fn census reconciles exactly 565 =
424 cases + 141 helpers, row set and order equal the
round-20 Helper_fn set and the round-65 rows with async
agreement; extractor validated against known totals
? 580, ! 464, | 317, < 68, > 127, # 32, @ 1, & 495 and
79 standalone plus 3 prefixed underscores before use):
67 entries in 29 helpers, the other 112 spelling neither
token in-body.  Sync-led, the only such surface so far:
16 of 86 sync helpers carry 40 entries against 13 of 55
async carrying 27.  Domains integration 43/19, support
12/7, doctor 9/2, exec 3/1; 39 files define helpers, 9
carry entries; max 8 in worktree feed and the doctor
path-safety command.  Deepened in
codex_cli_live_test_helper_self_surface (914 lines, typed
kind/domain variants, wired into codex_cli_parse +
codex_cli_selftest; selftest total 2,247 checks
incl. 22 new goldens and 19 new parameter differential
probes, 0 failures; dune build -j 2, isolated build dir
+ TMPDIR=~/workspace/.tmp-cache/cli66/tmp).  Goldens pin
every kind, subject and shape, the exact round-20/
round-65 row-set and order equality and async agreement,
per-domain splits and depths.  Self_field 41 in 14
(home 11, server 7, codex_home/issuer 3 each; plain 29
with 15 chaining into path(), borrow 11 every one
terminal, mut-borrow 1 the transcript; no field assigned
through self), Self_tuple_field 10 in 3 (every one
self.0, feed queue 8), Self_method 5 in 4 (command 2,
lifecycle/pid/run 1 each, none recursive),
Self_struct_literal 6 in 6 (Ok 3, Ok(Some)/Ok(tuple)/let
1 each; fields 3/6/4 as 3/2/1), Self_path_call 2 (both
delegating constructors chaining into await),
Self_variant_pattern 2 plus the lone Self_value sharing
the exec server_error_exit match self dispatch.  31
distinct subjects, home 11 the mode; 22 distinct
details, plain+chain:path 15 the mode, borrow+terminal
13, plain+terminal 9.  Brace depth 0/1/2/3 as
49/13/4/1, none deeper.  Kinds per helper: 27 carry one
kind, 2 carry two, none three.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed against
0.164.0-alpha.9: short clusters bind the rest as the
value (-as invalid 's' for approval, -sa invalid 'a'
for sandbox with the read-only tip), attached
-sread-only/-anever both parse with value change
changing the result, duplicate -a and same-value
duplicate --sandbox both cannot-be-used-multiple-times,
invalid -s before --help/-V is the error while
--help/-V/--version first wins (root and exec), a lone
dash is an invalid value for -s/--sandbox/-a (approval
with the on-request tip), --sandbox=read-only=extra
keeps the inner equals in the invalid value with tip,
-c quoted value kept verbatim, -c lone dash and empty
-c=/--config=/exec -c= and empty separate -c/--config
values pass clap as overrides, -a=never=extra keeps
the inner equals with the never tip, exec -a=never
rejected with the separator tip, excess
positional after valid -s/-a is unrecognized
subcommand, and exec separator excess plain word is
unrecognized subcommand.
No production deviation found this round: every
probe matched the oracle wording on first run, so the
only production-adjacent change is the added probes
pinning existing behaviour (test-only surface
otherwise).
Outside the taxonomy, counted here: the 141 bodies spell
57 self and 10 Self tokens outside strings and comments
and every one is entered -- 41 fields, 10 tuple fields,
5 methods, 1 bare value, 6 struct literals, 2 path
calls, 2 variant patterns; receiver signatures and
return-type Self sit outside the body and are excluded.
Recheck of rounds 41/43/57/65 against this extractor
(registered, earlier rounds not rewritten): the 57 self
entries reproduce round 41's 57 receiver:self projections
exactly; the 6 struct literals reproduce round 43's
Self 6 with field counts 3/4/6/6/3/3 in body order and
the 2 variant patterns its qual:Self pair; the 14
borrow-form entries sit inside round 57's borrow census
as its self subjects, all terminal.  The self layer is
the unregistered surface: 67 tokens no round registered
as a surface, in particular the borrow-terminal
discipline and the sync-led split.  Version drift
registered, not a defect: oracle -c with a lone dash or
empty value passes clap and fails later with Error
parsing -c overrides: Invalid override (missing '='),
the same post-parse validation registered in round 65,
so the probes pin only the clap-level acceptance; the
round-64 -c help-text drift still stands.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper self data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 67: live-test helper-body mut surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-66 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand, exclamation,
angle-bracket, sigil, underscore and self/Self
surfaces, but no round registered the mut keyword the
141 helper fns themselves spell in-body.  This round
transcribes that surface 1:1 per helper, in body
order, over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, signature mut excluded;
fn census reconciles exactly 565 = 424 cases + 141
helpers, row set and order equal the round-20
Helper_fn set and the round-66 rows with async
agreement; extractor validated against known totals
? 580, ! 464, & 495, | 317, < 68, > 127, # 32, @ 1,
79 standalone underscores, 57 self and 10 Self
before use): 123 entries in 59 helpers, the other 82
spelling no in-body mut.  Async-led by entries,
sync-led by carriers: 25 of 55 async helpers carry
81 entries against 34 of 86 sync carrying 42.
Domains integration 93/41, exec 25/13, support 3/3,
doctor 2/2; 39 files define helpers, 32 carry
entries; max 16 in worktree_start_and_fork, then 10
in daemon_startup and 7 in mcp_login start -- the
three hold 33 of the 123.  Deepened in
codex_cli_live_test_helper_mut_surface (927 lines,
typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,289 checks incl. 22 new goldens and 20 new
parameter differential probes, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli67/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-66
row-set and order equality and async agreement,
per-domain splits and depths.  Let_mut 98 in 56
(cmd 15, command 10, stdout/output/child 5 each;
plain 93 against annotated 5; rhs heads
assert_cmd::Command::new 14, Command::new and
String::new 8 each, array 5), Mut_borrow 14 in 11
(call-arg 12 sink discipline, for-iter &mut queries
and select-arm &mut exit 1 each; none stored or
returned), Tuple_pattern_mut 4 (second-position
channel receivers 3, first-position timeout output
1), Variant_pattern_mut 2 (both child: if-let Some,
let-else Ok), For_pattern_mut 1 (reply),
Struct_pattern_mut 1 (stdout_rx), Mut_borrow_type 1
(the lone dyn AsyncRead annotation),
Mut_raw_pointer 2 (both as *mut libc::c_void); no
static mut, mut closure parameter or ref mut
in-body.  63 distinct subjects, cmd 15 the mode; 61
distinct details, plain+rhs:assert_cmd::Command::new
14 the mode.  Brace depth 0/1/2/3 as 81/31/5/6, none
deeper.  Kinds per helper: 43 one, 15 two, 1 three,
82 none.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9: short equal forms
-s=read-only/-c=a=1 parse with value change changing
the result, --ask abbreviation and -z unknown-short
suggestions, prompt-then-flag still parses at root
and exec (invalid -s after the prompt is the invalid
value, valid -s binds), root -s then exec -s is not
a duplicate and the exec value wins in both orders,
valid -s/-a/-c then --version wins, duplicate
--sandbox/-a with no value reports missing value
first, -s/-a followed by the other defined flag is
missing value, attached -sread-only=extra and
-anever=extra keep inner equals with tips, -h first
wins over invalid -s at root and exec, exec -V and
-V exec both version, exec --sandbox=bogus invalid,
--sandbox -- read-only missing value, duplicate -c
key accumulates in order with order-swap changing
the result, and -c before invalid -s/-a reports the
invalid value.  No production deviation found this
round: every probe matched the oracle wording, so
the only production-adjacent change is the added
probes pinning existing behaviour (test-only surface
otherwise).

Outside the taxonomy, counted here: the 141 bodies
spell 123 mut tokens outside strings and comments
and every one is entered -- 98 let-mut, 8 pattern
mut, 14 &mut borrows, 1 &mut type and 2 *mut casts;
signature mut is outside the body and excluded.
Recheck of rounds 39/57/66 against this extractor
(registered, earlier rounds not rewritten): the row
set, order and async flags reproduce round 66
exactly; the 98 let-mut sit inside round 39's
binding census; the 15 &mut forms sit inside round
57's borrow census; the self.transcript borrow
reproduces round 66's lone mut-borrow.  Extractor
deviations found and fixed this round: pattern-mut
rhs heads first read as none until pattern-closing
parens were allowed before the equals, and the
struct-pattern mut first read as unclassified until
the let head was searched in the preceding window.
The mut layer is the unregistered surface: 123
tokens no round registered as a surface, in
particular the channel-receiver tuple discipline
and the sink-only &mut rule.  Version drift
registered, not a defect: the round-64 -c help-text
drift (oracle Override a configuration value against
source Deprecated/legacy) and the round-65/66 -c
post-parse override validation still stand; no new
drift this round.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper mut data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 68: live-test helper-body path-separator surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-67 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self and mut surfaces, but no round registered
the :: path separators the 141 helper fns themselves
spell in-body -- round 58 entered the 302 single
colons and counted the 1,206 separators outside its
taxonomy.  This round transcribes that surface 1:1
per helper, in body order, over all 67 live-test .rs
files (string/comment/raw-string aware, nested fn
bodies excluded from their parent and counted in
their own row, closure bodies included, signature
paths excluded; fn census reconciles exactly
565 = 424 cases + 141 helpers, row set and order
equal the round-20 Helper_fn set and the round-67
rows with async agreement; extractor validated
against known totals ? 580, ! 464, & 495, | 317,
< 68, > 127, # 32, @ 1, 79 standalone underscores,
57 self, 10 Self and 123 mut before use): 1,206
entries in 125 helpers, the other 16 spelling no ::
in-body.  Async-led by entries, sync-led by carriers:
51 of 55 async helpers carry 800 entries against 74
of 86 sync carrying 406.  Domains integration
849/83, exec 241/28, support 68/9, doctor 48/5 --
every support and doctor helper carries at least
one; 39 files define helpers, 38 carry entries; max
219 in worktree_start_and_fork, then 131 in
daemon_startup -- the two hold 350 of the 1,206.
Deepened in
codex_cli_live_test_helper_path_separator_surface
(1,983 lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,335 checks incl. 22 new goldens and 24 new
parameter differential probes, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli68/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-67
row-set and order equality and async agreement,
per-domain splits and depths.  Call_separator 666 in
119 (fs 135, String 58, Command 46; new 151, write
63, from_utf8_lossy 38), Module_separator 204 in 58
(std 115 -- every std separator is a module
separator -- tokio 38; right fs 81, time 28),
Type_separator 81 in 37 (assert_cmd 14, io 13;
right Command 25, Error 11), Terminal_separator 104
in 36 (anyhow 13, libc 9; following close-paren 29,
comma 28, semi 13, gt 12), Macro_separator 44 in 14
(serde_json::json 14, anyhow ensure/bail 14, tokio
select 7), Pattern_separator 41 in 8 (seven enums:
PatCredentialChange 19, WebSearchMode 8;
fat-arrow 28, pipe 13), Turbofish_separator 35 in
10 (collect 18, Ok 11), Variant_call_separator 22
in 9, Struct_separator 8 in 6, Group_separator 1
(the braced base64::{...} import; no glob ::*
anywhere).  154 distinct subjects, fs 136 the mode;
270 distinct details, new+next:open-paren 151 the
mode.  Brace depth 0/1/2/3/4/5/6/7/8 as
689/256/136/41/18/43/8/7/8, none deeper.  Kinds per
helper: 41 one, 46 two, 14 three, 12 four, 6 five,
3 six, daemon_startup all ten, worktree nine, 16
none.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9: mixed short/long duplicate
-s/-a spellings are one occurrence (short-short,
short-long, long-short, equal-form duplicates all
cannot-be-used-multiple-times), long flag followed by
the other defined flag is missing value both ways,
exec sandbox missing value short and long (duplicate
exec --sandbox missing-value precedence), exec
rejects the long --ask-for-approval form with the
separator tip (also after a root -s), unknown long
suggestions --sandboxx/--confi/--approv (the last
suggests --approve-for-me, not --ask-for-approval),
unknown short -x root and exec with separator tip,
dash-led attached -s-read-only/-a-never and equal
--sandbox=-read-only keep the dash in the invalid
value with similar-value tips, second -c missing
value root and exec, invalid -s/-a before -V/--help
is the error while --help first wins root and exec,
root -h/--help before the exec word stays root help,
excess positional wording differs by level (root
unrecognized subcommand 'extra' against exec
unexpected argument 'extra'), separator prompt exec
excess is unexpected argument 'hi', -c followed by a
defined flag is missing config, all three overrides
bind with each value change changing the result,
exec -s/-c bind and change, long-equal and attached
forms bind the same -s/-a values, root -s/-a before
exec bind, and -c=a=1 then separate -c accumulates
in order with order-swap changing the result.
No production deviation found this round: every
probe matched the oracle wording, so the only
production-adjacent change is the added probes
pinning existing behaviour (test-only surface
otherwise).

Outside the taxonomy, counted here: the 141 bodies
spell 1,206 :: separators outside strings and
comments and every one is entered -- 666 call, 285
path-continuing (204 module + 81 type), 104 terminal,
44 macro, 41 pattern, 35 turbofish, 22 variant call,
8 struct, 1 group; the 889 maximal ident(::ident)+
chains hold 1,170 of them (2 segments 650, 3
segments 204, 4 segments 29, 5 segments 5, 6
segments 1), the turbofish and group separators
breaking the other 36.  No crate::, super::, self::
or leading-:: path in-body; 24 separators sit inside
the 12 in-body use declarations.  Recheck of rounds
43/58/65/66/67 against this extractor (registered,
earlier rounds not rewritten): 1,206 separators plus
round 58's 302 single colons reproduce its 2,714
colon characters exactly; 666 call separators plus
the 4 path turbofish calls give 670 lowercase path
calls against round 43's 669, the difference being a
second serde_json::from_str turbofish call its
extractor filed once -- registered as an
extractor-boundary difference; the 11 Ok turbofish
separators reproduce round 65's 11 Type_inference Ok
entries (its prose 12 is a prose miscount, its golden
15 = 11 type + 3 tuple + 1 variant stands); the 4
Self subjects reproduce round 66's 2 path calls and
2 variant patterns; row set, order and async flags
reproduce round 67 exactly.  Extractor deviations
found and fixed this round: pattern pipe first
claimed the 4 wiremock::Request closure-parameter
types, and struct brace first claimed the 7
equality/for-loop block braces.  The path-separator
layer is the unregistered surface: 1,206 separators
no round registered as a surface, in particular the
terminal type/const endings and the seven-enum
pattern discipline.  Version drift registered, not a
defect: the round-64 -c help-text drift (oracle
Override a configuration value against source
Deprecated/legacy) and the round-65/66 -c post-parse
override validation still stand; no new drift this
round.  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper path-separator data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 69: live-test helper-body dot surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-68 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut and path-separator surfaces, but no
round registered the dot tokens the 141 helper fns
themselves spell in-body -- round 41 counted 2,541
dot tokens outside its projection taxonomy and rounds
41/42/49 each entered only their slice.  This round
transcribes that surface 1:1 per helper, in body
order, over all 67 live-test .rs files (string/
comment/raw-string aware, nested fn bodies excluded
from their parent and counted in their own row,
closure bodies included, signature dots excluded; fn
census reconciles exactly 565 = 424 cases + 141
helpers, row set and order equal the round-20
Helper_fn set and the round-68 rows with async
agreement; extractor validated against known totals
:: 1,206, ? 580, ! 464, & 496, | 317, < 68, > 127,
# 32, @ 1, 79 standalone underscores, 57 self, 10
Self and 123 mut before use): 2,548 entries in 132
helpers, the other 9 spelling no dot in-body (all
sync).  Async-led: all 55 async helpers carry 1,845
entries against 77 of 86 sync carrying 703.  Domains
integration 2,031/89, exec 342/29, support 94/9,
doctor 81/5; all 39 files carry entries; max 543 in
worktree_start_and_fork, then 392 in daemon_startup
-- the two hold 935 of the 2,548.  Deepened in
codex_cli_live_test_helper_dot_surface (1,912 lines,
typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,376 checks incl. 19 new goldens and 22 new
parameter differential probes, 0 failures; dune
build -j 2, TMPDIR=~/workspace/.tmp-cache/cli69/tmp).
Goldens pin every kind, subject and shape, the exact
round-20/round-68 row-set and order equality and
async agreement, per-domain splits and depths.
Method 2,141 in 130 (2,121 plain, 20 turbofish;
subjects close-paren 872, string 149, home 67;
members join 192, path 129, into 113), Field 198 in
53 (status 39, stderr 30, stdout 22), Await 191 in
55 (subject close-paren 188), Tuple 10 in 3 (every
one self.0), Range 4, Slice 3, Rest 1 -- no
struct-update, no ellipsis, no float-literal dot.
238 distinct subjects, close-paren 1,061 the mode;
302 distinct details, join+open-paren the mode.
Brace depth 0/1/2/3/4/5/6/7/8 as
1364/435/374/135/41/110/31/40/18, none deeper.  Kinds
per helper: 51 one, 49 two, 29 three, 3 four, 9
none.  Recheck of rounds 41/42/49/68 against this
extractor (registered, earlier rounds not rewritten):
method 2,141, field 198, tuple 10 and await 191
reproduce rounds 42/41/49 exactly and sum to the
2,540 single dots; the 3 slice dots reproduce round
41's 3 range indexes; the 149 string subjects and 36
await subjects reproduce round 42's String_receiver
and Await_receiver counts; row set, order and async
flags reproduce round 68 exactly.  The dot layer is
the unregistered surface: 2,548 dots no round
registered as a surface, in particular the
close-paren chain spine and the eight double dots.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9 (help-tail parse checks, no
inference): --config long form root and exec binds
with value change changing the result, dotted -c key
binds verbatim, --enable accumulates in order with
order-swap changing, --disable binds separately from
--enable, --enable missing-value wording, -m model
binds root/exec/equal with duplicate rejected, -C cd
and -p profile bind and change with duplicates
rejected, --oss toggles, --local-provider binds and
takes a free value, --add-dir accumulates in order,
--search root-only with exec rejection, exec -a
rejected with tip, exec --approve-for-me binds,
review -c binds but -s rejected, sandbox subcommand
rejects -s, resume -s binds and changes, -s with
--yolo both bind at root, --strict-config toggles
root and exec, separator -- makes -s a prompt.
Version drift registered, not a defect: source
mark_tui_args conflicts
dangerously_bypass_approvals_and_sandbox with
approval_policy, but oracle 0.164.0-alpha.9 still
allows -a never --yolo at root and resume; the probe
pins the source conflict wording and the round-64
-c help-text and round-65/66 -c post-parse drifts
still stand.  No other production deviation found
this round.  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper dot data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 70: live-test helper-body comma surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-69 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator and dot surfaces, but
no round registered every comma the 141 helper fns
themselves spell in-body -- round 56 entered only the
251 trailing commas and counted the other 1,380
separators outside its taxonomy.  This round
transcribes that surface 1:1 per helper, in body
order, over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans and
signature commas excluded; fn census reconciles
exactly 565 = 424 cases + 141 helpers, row set and
order equal the round-20 Helper_fn set and the
round-69 rows with async agreement; extractor
validated against known totals :: 1,206, ? 580, @ 1,
79 standalone underscores, 57 self, 10 Self, 123 mut,
588 let, 191 await, 1,245 semicolons and 2,540 single
dots): 1,631 entries in 127 helpers, the other 14
spelling no comma in-body.  Async-led: 52 of 55 async
helpers carry 1,188 entries against 75 of 86 sync
carrying 443.  Domains integration 1,233/85, exec
266/29, doctor 79/5, support 53/8; 39 files define
helpers, 37 carry entries; max 358 in
worktree_start_and_fork, then daemon_startup 245 --
the two hold 603 of the 1,631.  Deepened in
codex_cli_live_test_helper_comma_surface (1,745 lines,
typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,418 checks incl. 19 new goldens and 23 new
parameter differential probes, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli70/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-69
row-set and order equality and async agreement,
per-domain splits and depths.  Paren_separator 862
in 119, Paren_trailing 150 in 63, Bracket_separator
275 in 38, Bracket_trailing 39 in 22, Brace_separator
220 in 31, Brace_trailing 62 in 27, Angle_separator
23 in 11 -- no bare comma and no angle trailing comma
anywhere, every comma inside a delimiter; the one
closure-parameter comma (|key, _| in daemon_startup
env.retain) sits in Brace_separator by its enclosing
delimiter.  Subjects string 550, close-paren 478,
close-bracket 60, try 43; next forms string 623,
ampersand 92, close-paren 150, open-paren 36.  175
distinct subjects, 241 distinct details.  Brace depth
0/1/2/3/4/5/6/7/8/9 as 767/405/282/91/20/51/3/3/6/3.
Kinds per helper: 42 one, 38 two, 18 three, 17 four,
4 five, 5 six, 3 seven, 14 none.  Recheck of rounds
56/69 against this extractor (registered, earlier
rounds not rewritten): trailing 251 (paren 150,
bracket 39, brace 62) and separators 1,380 reproduce
round 56 term for term; row set, order and async
flags reproduce round 69 exactly.  The comma layer is
the unregistered surface: 1,631 commas no round
registered as a surface, in particular the 862 paren
separators and the 23 angle separators (subjects
underscore 18, next anyhow 11 -- the Result<_, _>
generic spine; the 66 generic angle opens close as
42 single > plus 12 >>, the one remaining < the
now() < deadline comparison).
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9 (help-tail parse checks, no
inference): -i/--image binds root and exec with value
change changing the result, repeated accumulates in
order, comma delimiter splits, num_args 1.. greedily
takes following positionals as images, attached short
form binds, missing-value wording; --remote binds and
changes with duplicate and missing-value wording,
--remote-auth-token-env binds without --remote,
equal form equals separate; --no-alt-screen and
--no-daemon root-only with exec rejection, --worktree
and --dangerously-bypass-hook-trust toggle root and
exec; exec --json with --experimental-json alias and
root rejection, exec --color binds/changes with
bogus/duplicate/missing wording and the clap default
auto applied by the consumer not materialised in
occurrences, -o/--output-last-message and
--output-schema bind and change with duplicate
wording, exec --skip-git-repo-check/--ephemeral/
--ignore-user-config/--ignore-rules toggle with root
--ephemeral rejection, --thread-source free value,
--cyber-access-program binds with bogus wording.
Version drift registered, not a defect: source exec
--remote (exec_remote, global) is newer than oracle
0.164.0-alpha.9, which rejects it as unexpected; the
probe pins the source binding.  No other production
deviation found this round.  Remaining untranscribed
cli surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper comma data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 71: live-test helper-body paren-group surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-70 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator, dot and comma
surfaces, but no round registered every paren group
the 141 helper fns themselves spell in-body as one
surface -- bracket groups got round 53 and brace
blocks their own round, but the paren spine was only
counted inside other taxonomies (round 70 the 1,012
commas inside parens, rounds 41-43 the call heads).
This round transcribes that surface 1:1 per helper,
in body order, over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans and
signature parens excluded; fn census reconciles
exactly 565 = 424 cases + 141 helpers, row set and
order equal the round-20 Helper_fn set and the
round-70 rows with async agreement; extractor
validated against known totals :: 1,206, ? 580, @ 1,
79 standalone underscores, 10 Self, 588 let, 191
await, 1,245 semicolons, 2,540 single dots, 1,631
commas and 276 bracket opens): 3,788 entries in 140
helpers, one helper (configured_local_marketplace)
spelling no paren group in-body.  Async-led: 55 of
55 async helpers carry 2,676 entries against 85 of
86 sync carrying 1,112.  Domains integration
3,013/94, exec 517/32, doctor 114/5, support 144/9;
39 files define helpers and all 39 carry entries;
max 777 in worktree_start_and_fork, then
daemon_startup 601 -- the two hold 1,378 of the
3,788.  Deepened in
codex_cli_live_test_helper_paren_surface (1,866
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,459 checks incl. 19 new goldens and 22 new
parameter differential probes, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli71/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-70
row-set and order equality and async agreement,
per-domain splits and depths.  Named 3,194 in 139
(subjects join 192, path 153, new 151, Ok 133, into
113), Macro 346 in 66 (format 70, assert 68,
assert_eq 58, ensure 45, json 39, matches 23, cfg 9
in-body only), Tuple 152 in 35, Unit 43 in 27,
Group 18 in 9, Generic 34 in 10 (turbofish
collect::<..>() seat, subject angle-close), exactly
one Chained.  Arity args:0 1,205, args:1 1,888,
args:2 480 plus 88 trailing, widest args:8t; the
150 trailing-comma groups reproduce round 70
Paren_trailing term for term and top-level commas
inside parens sum to 1,012 = Paren_separator 862 +
Paren_trailing 150.  395 distinct subjects, 15
distinct details.  Brace depth 0/1/2/3/4/5/6/7/8/9
as 2,030/684/536/194/63/161/39/49/31/1.  Kinds per
helper: 51 one, 53 two, 23 three, 9 four, none five,
3 six, 1 seven, 1 none.  Recheck of rounds 53/69/70
against this extractor (registered, earlier rounds
not rewritten): bracket opens 276, single dots
2,540, commas 1,631 and row set/order/async flags
all reproduce exactly.  The paren layer is the
unregistered surface: 3,788 paren groups no round
registered as a surface, in particular the 152 bare
tuples, 43 units and 34 generic-seat groups outside
every call taxonomy.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9 (help-tail parse checks,
required-argument wording probed bare where parse
fails before execution, no inference): resume
--last/--all/--include-non-interactive toggle with
session_id/prompt positional binding and change,
fork --last/--all toggle with
--include-non-interactive rejection wording; review
--uncommitted toggle, --base/--commit/--title bind
and change, --base missing/duplicate wording,
--title without --commit required-argument wording
(requires = commit, help-tail masks it, probed
bare), review prompt positional; login
--with-api-key/--with-access-token/--device-auth
toggle, login status extra-argument wording;
completion shell positional binds/changes with
bogus-shell possible-values wording; archive
session positional binds/changes with
archive/delete/unarchive required-session wording;
queue --thread/--message bind and change with each
missing-required wording; features enable/disable
feature positional binds/changes with missing-
feature and unrecognized-subcommand wording; doctor
--json/--summary toggle with bogus-flag wording.
Version drift registered, not a defect: oracle
0.164.0-alpha.9 has a top-level apply subcommand
(required TASK_ID) that upstream source 52baeae and
therefore occx do not have; no probe pins it.  No
other production deviation found this round.
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper paren data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 72: live-test helper-body brace-group surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-71 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator, dot, comma and
paren-group surfaces, but no round registered every
opening brace the 141 helper fns themselves spell
in-body as one surface -- round 52 entered only the
380 block braces and reconciled the other 107 in
prose, bracket groups got round 53 and paren groups
round 71, so the brace spine was the last delimiter
layer without its own registry.  This round
transcribes that surface 1:1 per helper, in body
order, over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn bodies
excluded from their parent and counted in their own
row, closure bodies included, attribute spans and
the helper's own body brace excluded; fn census
reconciles exactly 565 = 424 cases + 141 helpers,
row set and order equal the round-20 Helper_fn set
and the round-71 rows with async agreement; extractor
validated against known totals ? 580, @ 1, 588 let,
191 await, 10 Self, 196 if, 88 else, 1,245
semicolons and 1,631 commas): 487 entries in 62
helpers, the other 79 spelling no opening brace
in-body.  Async-led: 35 of 55 async helpers carry
389 entries against 27 of 86 sync carrying 98.
Domains integration 408/39, exec 56/15, doctor 7/3,
support 16/5; 39 files define helpers, 24 carry
entries; max 131 in daemon_startup, then
worktree_start_and_fork 112 -- the two hold 243 of
the 487.  Deepened in
codex_cli_live_test_helper_brace_surface (1,190
lines, typed kind/domain variants, wired into
codex_cli_parse + codex_cli_selftest; selftest total
2,500 checks incl. 19 new goldens and 22 new
parameter differential probes, 0 failures; dune
build -j 2, isolated build dir + TMPDIR=~/workspace/
.tmp-cache/cli72/tmp).  Goldens pin every kind,
subject and shape, the exact round-20/round-71
row-set and order equality and async agreement, the
block subsequence against round 52 per helper,
per-domain splits and depths.  Block seats 380 in
53 reproduce round 52 term for term (If_block 193
in 34, Else_block 41, For/Closure_block 25 each,
Async_block 17, Arm_block 16, Match_block 15,
Let_else_block 14, Loop_block 10, While_block 9,
Macro_block 8, Plain_block 4, Unsafe_block 2, one
Impl_block).  Non-block seats 107 in 30, the layer
round 52 only reconciled: Json_object 76 in 16
(fields:1 21, two empty, widest fields:12, depths
0/1/2/3/4/7 as 22/23/18/7/5/1), Struct_literal 27
in 16 (Self 6, TerminalSize 4, widest fields:11t),
and exactly one each of Struct_pattern
(SpawnedProcess fields:4), Insta_settings
(keys:snapshot_path), Use_group (base64 items:2) and
Nested_fn (drop).  64 distinct subjects, 84 distinct
details.  Brace depth 0/1/2/3/4/5/6/7/8 as
162/147/73/30/39/22/6/7/1.  Kinds per helper: 79
none, 26 one, 12 two, 9 three, 10 four, 1 five, 1
six, 1 seven, scenario helpers 14 and 15.  Recheck
of rounds 52/71 against this extractor (registered,
earlier rounds not rewritten): the 487 opening
braces reconcile exactly as 380 block + 76 json + 27
struct-literal + 1 struct-pattern + 1 insta settings
+ 1 use-group + 1 nested-fn, reproducing round 52's
prose reconciliation term for term.  Extractor
deviations found and fixed this round: a comparison
against a capitalised variant and against a string
literal first read as struct literals until a
comparison guard was required, single-field shorthand
structs first missed until end-of-interior was
accepted as a field terminator, and the first ML
emission broke hyphenated detail strings across lines
until text wrapping was made hyphen-safe (caught by
the round-52 subsequence golden).  The brace layer
is the unregistered surface: 487 opening braces no
round registered as one surface, in particular the
107 non-block seats outside every block taxonomy.
Parameter differential probes added to
codex_cli_sandbox_argument_probes, oracle-probed
against 0.164.0-alpha.9 (help-tail parse checks,
required-argument wording probed bare where parse
fails before execution, no inference): mcp list
--json toggle, mcp get name/--json bind and change
with get/remove/logout required-NAME wording, mcp
add name/--url bind and change with duplicate-url
wording, --env appends in order with no-equals
invalid-value wording, --oauth-client-registration
binds/changes with bogus possible-values wording,
--bearer-token-env-var without url/command required
wording, mcp login --no-browser/--scopes delimiter
bind and change, mcp bogus-subcommand wording;
plugin list -m/--json/--available bind with
--available-without---json required wording and
duplicate-marketplace wording, plugin add selector/
--marketplace/--json bind with remove required-
selector wording, plugin marketplace add source/
--ref/--sparse/--json and list/upgrade/remove bind
with required-marketplace-name wording; debug
models --bundled toggle, debug prompt-input prompt
bind/change with bogus-subcommand wording;
execpolicy check --rules appends, --pretty and
command bind with missing-rules wording.  Version
drift registered, not a defect: oracle 0.164.0-
alpha.9 has a cloud subcommand (exec/status/list/
apply/diff) that upstream source 52baeae and
therefore occx do not have; no probe pins it.  No
other production deviation found this round.
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper brace data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 73: live-test helper-body keyword-spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-72 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator, dot, comma,
paren-group and brace-group surfaces, but no round
registered every Rust keyword the 141 helper fns
themselves spell in-body as one spine: let/if/await/
mut/else/_/self/Self had their own rounds or taxonomy
seats, while in, continue, return, async, match, use,
loop, while, as, move, break, const, unsafe, struct,
impl, fn, dyn and true/false were only ever counted
inside another round's taxonomy, and eleven strict
keywords were never registered as absent in-body.
This round transcribes that surface 1:1 per helper,
in body order, over all 67 live-test .rs files
(string/comment/raw-string aware, nested fn interior
excluded from its parent and counted in its own row
while the fn keyword itself is entered in the parent,
closure bodies included, attribute spans and
signatures excluded; fn census reconciles exactly
565 = 424 cases + 141 helpers, row set and order
equal the round-20 Helper_fn set and the round-72
rows with async agreement; extractor validated
against known totals let 588, if 196, else 88, await
191, mut 123, self 57, Self 10 and 79 standalone
underscores, all reproduced exactly): 1,589 entries
in 124 helpers, the other 17 spelling no keyword
in-body.  Async-led: all 55 async helpers carry
1,186 entries against 69 of 86 sync carrying 403.
Domains integration 1,248/84, exec 236/26, doctor
34/5, support 71/9; 39 files define helpers, 38
carry entries; max 313 in worktree_start_and_fork,
then daemon_startup 303 -- the two hold 616 of the
1,589.  Deepened in
codex_cli_live_test_helper_keyword_surface (1,533
lines, typed kind/domain variants, wired into
codex_cli_parse and the cli selftest goldens).  The
kind is the keyword itself, the subject the next
significant token (head name or punctuation class),
the detail prev:<previous significant token class>,
the int the brace depth of the keyword inside the
helper body.  The registered spine: let 588 in 113
(subject mut 98, Some 27, _ 18; prev word:if 15
if-let, word:while 3 while-let, and-and 4
let-chains), if 196 in 34 (prev word:else 33
else-if, subject bang 23), await 191 in 55 (prev dot
always; subject try 80, semi 64), mut 123 in 59,
else 88 in 17 (subject open-brace 55, if 33,
matching the else-if prev count term for term), _ 79
in 26, self 57 in 21, Self 10 in 9, false 39 in 15,
true 30 in 19.  The never-registered layer: for 26
in 14 against in 25 in 14 -- the one for without an
in is the impl Drop for StopDaemon seat (prev
word:Drop); continue 24 in 5, return 23 in 18
(subject Ok 18), async 17 in 11 (open-brace 15,
move 2), match 15 in 10, use 12 in 4, loop 10 in 7,
while 9 in 7, as 8 in 4 (subject star 4 pointer
casts the cast round never entered, usize 2, u32/u64
1 each), move 6 in 5, break 4 in 2, const 3 in 2
(prev star 2 *const libc pointer types, one
MODEL_LABEL const item), unsafe 2 in 2, and exactly
one each of struct (StopDaemon), impl (Drop), fn
(drop, entered in its parent row) and dyn (tokio).
Absent in-body, registered: crate, enum, extern,
mod, pub, ref, static, super, trait, type and where
spell zero times across all 141 helper bodies; 28 of
the 39 strict keywords appear.  356 distinct
subjects, 44 distinct details (prev:semi 505,
prev:dot 191, prev:start 111).  Keyword depth
0/1/2/3/4/5/6/7/8 as 810/373/172/79/51/58/17/18/11.
Kinds per helper: 17 none, 26 one, 28 two, 17 three,
11 four, 17 five, 6 six, 4 seven, 7 eight, 4 nine, 1
ten, 1 eleven, scenario helpers 18 and 20.  Recheck
of rounds 39/49/65/66/67 against this extractor
(registered, earlier rounds not rewritten): let/if/
else/await/mut/self/Self/_ totals reproduce exactly.
The keyword layer is the unregistered surface: 1,589
keyword seats no round registered as one spine, in
particular the 257 seats of the nineteen keywords
outside every prior taxonomy and the eleven absent
keywords.  Parameter differential probes added to
codex_cli_sandbox_argument_probes (23 probes),
oracle-probed against 0.164.0-alpha.9 (help-tail
parse checks, required-argument and conflict wording
probed bare where parse fails before execution, no
inference): agents --remote/-C/--no-alt-screen/
--no-daemon bind and change (no-daemon hidden in
oracle help but accepted, matching occx) with extra-
argument and duplicate-remote wording; logout
config/enable bind with extra wording; update
config/disable bind with bogus wording;
migrate-rollouts --apply/--json/--verbose toggles,
--thread appends in order and changes with invalid-
uuid wording, --max-mib-per-second binds/changes
with bogus and zero wording; app-server --listen
binds/changes (absent at clap, default applied
downstream as with exec --color) with bogus-URL
wording, --stdio conflicts --listen wording,
--ws-auth binds/changes with bogus possible-values
wording, bogus subcommand and daemon bogus wording,
daemon bootstrap --remote-control toggle,
generate-ts --out binds/changes with required-out
wording for generate-ts/generate-json-schema;
remote-control --json/--no-daemon toggles, start/
pair --json global bind with start --no-daemon
rejection wording, bogus subcommand wording;
exec-server --listen/--remote-transport (direct with
its modelled required companions, noise change)/
--environment-id/--name bind and change,
--linux-sandbox-pid-namespace binds/changes with
bogus wording, --remote-transport bogus possible-
values wording, --concurrent-requests binds/changes
with bogus and zero wording, forward required
remote/environment-id/connect wording; help exec
usage and help bogus wording.  True deviations found
and fixed this round, both in codex_clap value
parsers: Thread_id_uuid checked length before
characters, so --thread t1/nope reported a length
error where oracle (uuid::Uuid::parse_str) reports
the invalid character with its position in the
original string (urn:uuid: prefix counted, exact
lowercase prefix only, braced form forces hyphenated
groups); validate_uuid now scans characters first,
then group count and group lengths 8/4/4/4/12, then
simple-format length, matching oracle on t1, nope,
abcd1234, abcd-1234, short-group, braced, URN:UUID:
and urn:uuid:{...} shapes, and the round-5 selftest
expectation was corrected to the oracle wording.
Ranged_u64 with no upper bound rendered the range as
1.. where clap range(1..) renders
1..18446744073709551615; fixed, sole user is
migrate-rollouts --max-mib-per-second.  Version
drift registered, not a defect: oracle has apply
(alias a, required TASK_ID) and cloud subcommands
that upstream source 52baeae and therefore occx do
not have; no probe pins them.  No other production
deviation found this round.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper keyword data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 74: live-test helper-body arithmetic/residual glyph surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-73 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator, dot, comma,
paren-group, brace-group and keyword surfaces, but no
round registered the arithmetic and residual glyphs
the 141 helper fns themselves spell as one spine:
round 40 entered Add/Subtract/Multiply/Deref/
Unary_minus as value-operator semantics and counted
the star/plus tokens only outside its taxonomy, and
the slash, percent, caret, tilde, dollar, backslash,
backtick, tick, shift, arrow and compound-assignment
glyphs were never registered at all, present or
absent.  This round transcribes that surface 1:1 per
helper, in body order, over all 67 live-test .rs
files (string/comment/raw-string aware, nested fn
interior excluded from its parent and counted in its
own row, closure bodies included, attribute spans and
signatures excluded; fn census reconciles exactly
565 = 424 cases + 141 helpers, row set and order
equal the round-20 Helper_fn set and the round-73
rows with async agreement; extractor validated
against known totals let 588, if 196, else 88, await
191, mut 123, self 57, Self 10, 79 standalone
underscores, ? 580, == 126 and the round-73 keyword
depth distribution, all reproduced exactly): 57
entries in 15 helpers, the other 126 spelling no
arithmetic/residual glyph in-body.  Async-led: 9 of
55 async helpers carry 46 entries against 6 of 86
sync carrying 11.  Domains integration 47/11, exec
8/3, doctor 0/0, support 2/1; 39 files define
helpers, 10 carry entries; max 22 in daemon_startup,
then 12 in worktree_start_and_fork -- the two hold
34 of the 57.  Deepened in
codex_cli_live_test_helper_glyph_surface (694 lines,
typed kind/domain variants, wired into
codex_cli_parse and the cli selftest goldens).  The
kind is the glyph itself, the subject the next
significant token (head name or punctuation class;
number for a numeric seat), the detail
prev:<previous significant token class>, the int the
brace depth of the glyph inside the helper body.  The
registered spine: Star_glyph 31 in 8 (deref subject
ready 7, input 4, path 3; multiply subject number 2
with prev:number 2; pointer-type subject const 2 and
mut 2, every one prev:word:as -- 25 + 2 + 4 = 31,
reconciling round 40's star census term for term),
Shr_glyph 12 in 5 (every one a generic closing,
never a shift: prev:word:_ 12, subject open-paren 9
and gt 3; the > glyphs reconcile as 44 single + 5
>= + 54 fat-arrow + 24 in the 12 >> seats = 127),
Char_tick 7 in 5 (every one prev:open-paren, a char
or byte-char argument seat; no lifetime tick and no
raw identifier anywhere in a helper body),
Minus_glyph 4 in 2 (subject number always: prev:colon
3 json! JSON-RPC error codes, one Subtract; no arrow
seat), Plus_glyph 3 in 2 at depth 0 (two now +
from_secs deadline constructions and the dyn
AsyncRead + Unpin trait bound).  Absent in-body,
registered: slash, percent, caret, tilde, dollar,
backslash and backtick spell zero times outside
strings/comments across all 141 helper bodies, as do
the arrow, the left-shift and every compound
assignment (+= -= *= /= %= &= |= ^= <<= >>=); no
division, remainder, bitwise or compound-assignment
operator anywhere, matching round 40's absence
census.  22 distinct subjects, 16 distinct details
(prev:open-paren 14, prev:word:_ 12).  Glyph depth
0/1/2/3/4/5/8 as 13/12/6/7/7/11/1, none at 6/7.
Kinds per helper: 126 none, 10 one, 3 two, 2 three.
With rounds 54-73 every ASCII punctuation glyph now
has a registered helper-body spine, present or
absent.  Parameter differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (help-tail
parse checks, required-argument wording probed bare
where parse fails before execution, no inference):
exec resume -c/--enable/-m/-i/--last bind and change
with -s/-a rejection wording, session flags
--ephemeral/--ignore-user-config/--json toggle with
--color rejection; exec fork session/-c/--disable/-m
bind with missing-SESSION_ID wording; exec review
-c/-m/--uncommitted bind with -s/-a rejection;
features global -c before and after list, list
--enable, extra-argument wording, disable
feature/-c bind with missing-FEATURE wording; doctor
-c/--all/--no-color/--ascii/--json and hidden
--feedback/--probe-filesystem-path bind with bogus
wording; debug global -c before models --bundled and
bogus wording, debug app-server send-message-v2
message/-c bind with bogus wording; sandbox
-P/-p/-C/--include-managed-config/-c bind and change
(parse acceptance oracle-probed to the downstream
permissions error, past clap); queue -s/-m/-p/-c bind
and change with -s bogus possible-values wording,
-a rejection, --add-dir appends, -C/--worktree/-i
bind; login global -c/--enable before status and -c
after status, credential flags combine, status
rejects --with-api-key; mcp/plugin global -c before
and after list bind and change; app-server daemon
-c before and after version; remote-control -c stop
--json; archive/delete -c/-s/--force bind with -a
rejection and missing-SESSION wording; exec resume
--image and exec fork --model missing-value wording.
No true production deviation found this round.
Version drift registered, not defects: oracle
rejects doctor --network-only and queue --resume,
both present in upstream source 52baeae and
therefore occx; no probe pins the oracle rejection.
Remaining untranscribed cli surface: none known;
live replay of the 424 stays with the differential
loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper glyph data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Head names and counts only, no fixture values.

## Completeness deepening round 75: live-test helper-body string-literal spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; this round
deepens the helper-body surface.  Rounds
20/22/24/26-74 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator, dot, comma,
paren-group, brace-group, keyword and
arithmetic/residual-glyph surfaces, but no round
registered every string literal the 141 helper fns
themselves spell in-body as one spine: round 38
counted them outside its scalar taxonomy and round 54
entered only the 113 escape-bearing ones by their
escapes, while the plain/raw/byte form, seat and
spelled length of each of the 2,011 literals were
never entered per helper.  This round transcribes that
surface 1:1 per helper, in body order, over all 67
live-test .rs files (string/comment/raw-string aware,
nested fn interior excluded from its parent and counted
in its own row, closure bodies included, attribute
spans and signatures excluded; fn census reconciles
exactly 565 = 424 cases + 141 helpers, row set and
order equal the round-20 Helper_fn set and the round-74
rows with async agreement; extractor validated against
known totals let 588, if 196, else 88, await 191, mut
123, self 57, Self 10, ? 580, == 126 and the round-54
literal census plain 1,927 + byte 63 + raw 20 +
raw-byte 1 = 2,011, all reproduced exactly): 2,011
entries in 128 helpers, the other 13 spelling no string
literal in-body.  Async-led: 49 of 55 async helpers
carry 1,457 entries against 79 of 86 sync carrying
554.  Domains integration 1,679/87, exec 189/27,
doctor 96/5, support 47/9; 39 files define helpers, 37
carry entries; max 438 in daemon_startup, then 416 in
worktree_start_and_fork -- the two scenario helpers
hold 854 of the 2,011.  Deepened in
codex_cli_live_test_helper_string_literal_surface
(1,840 lines, typed kind/domain variants, wired into
codex_cli_parse and the cli selftest goldens;
selftest 2,599 checks, 0 failures, dune build -j 2,
isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli75).  The kind is the
literal form, the subject the next
significant token class, the detail prev:<previous
significant token class>, the first int the brace depth
inside the helper body, the second int the spelled
inner length (escape pairs as spelled, contents never
copied).  The registered spine: Plain_string 1,927 in
121 (prev open-paren 820, comma 566; subject
close-paren 747, comma 530), Byte_string 63 in 7, 46
of them in daemon_startup (prev comma 43, subject
close-paren 47; 2 empty, widest 32), Raw_string 20 in
15 (prev comma 13, subject comma 16; the widest helper
literal is the 581-char raw format template in
worktree_start_and_fork, round 33's longest, then a
464 plain template in cloud_config new),
Raw_byte_string exactly 1 in packaged_daemon_launch
(prev comma, subject comma, length 26); no C string or
raw C string in any helper body.  12 distinct subjects,
every one punctuation (close-paren 795, comma 550,
colon 193 json! key seats, close-bracket 155, dot 149,
close-brace 60, open-brace 52, pipe 26, and-and 12,
semi 10, fat-arrow 5, or-or 4; never a word, number or
try), 15 distinct details (prev:open-paren 831,
prev:comma 623, prev:open-bracket 196,
prev:open-brace 111, prev:colon 97, prev:eq-eq 86
comparison needles, prev:pipe 26, prev:eq 15,
prev:semi 13, prev:fat-arrow 5, prev:not-eq 2,
prev:bang 2, prev:amp 2, prev:at 1, prev:close-brace
1).  Spelled lengths: 6 empty (4 plain, 2 byte), 861
of 1-9 chars, 1,059 of 10-49, 63 of 50-99, 22 of 100
or more; 97 distinct lengths.  Depth
0/1/2/3/4/5/6/7/8 as 862/388/397/160/61/93/14/22/14.
Kinds per helper: 13 none, 115 one form, 10 two forms,
3 three forms, none all four.  Parameter differential
probes added to codex_cli_sandbox_argument_probes (12
probes), oracle-probed against 0.164.0-alpha.9
(--help-tail parse checks, parse error before any
execution, no inference): --mod abbreviation suggestion
and --MODEL pass-as-value tip wording; -m=/-m attached
and --model= empty bind and change; bool equals-value
rejection wording for exec --json, root --search, login
--with-api-key and mcp list --json; help precedence
(--help before --bogus prints help, --bogus before
--help errors, -h exec is root help, exec -h bogus is
exec help); version precedence (-V before --bogus,
error before -V, exec --version arm); exec alias e and
e resume help with Exec/exce/exec-e prompt binding;
duplicate singleton wording for --model, exec --json,
--cd, --oss and --output-last-message; hyphen-led model
value rejected bare (-f wording) and bound via
--model=-foo, --model -- missing-value wording;
-c=a=b/--config=a=b, --enable= append and
--image=a.png,b.png comma split bind; completion BASH
invalid-value, bash extra and features list --json
wording; --remote= empty binds and changes, exec
--color empty-string missing-value wording; missing
value before --help wording for -c, --enable and exec
--output-schema.  No true production deviation found
this round.  Remaining untranscribed cli surface: none
known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper string-literal data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Forms, seats and lengths only,
no string or fixture contents.

## Completeness deepening round 76: live-test helper-body format-placeholder spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-75 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/reference,
closure, aggregate, explicit-type, postfix-operator,
named-entry, pattern, brace-block, bracket-group,
string-escape, comment, trailing-comma, semicolon,
colon, equals, pipe, ampersand, exclamation,
angle-bracket, sigil, underscore, self/Self, mut,
path-separator, dot, comma, paren-group, brace-group,
keyword, arithmetic/residual-glyph and string-literal
surfaces, but no round registered the brace
placeholders spelled inside those string literals:
round 75 entered each of the 2,011 literals by form,
seat and spelled length and round 54 only its escapes,
while the {} / {name} / {:?} substitution points -- and
the escaped and lone braces that must not substitute --
were never entered per helper.  Deepened in
codex_cli_live_test_helper_format_placeholder_surface
(827 lines, typed kind/domain variants, wired into
codex_cli_parse and the cli selftest goldens; selftest
2,632 checks, 0 failures, dune build -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/cli76).
Extractor validated against known totals let 588, if
196, else 88, await 191, mut 123, self 57, Self 10,
? 580, == 126 and the round-75 literal census plain
1,927 + byte 63 + raw 20 + raw-byte 1 = 2,011 with
depths 862/388/397/160/61/93/14/22/14, all reproduced
exactly; escape sequences inside plain/byte literals
are skipped whole, a brace group counts as a
placeholder only when it spells the format grammar
(empty, indexed or named argument with an optional
valid format spec), and every other brace is entered
as escaped ({{ or }}) or lone.  The registered spine:
249 entries in 60 helpers, the other 81 spelling no
brace inside any string literal in-body; only 155 of
the 2,011 literals carry an entry, at most 8 in one
literal.  Async-led: 32 of 55 async helpers carry 173
entries against 28 of 86 sync carrying 76.  Domains
integration 212/42, exec 23/10, support 11/6, doctor
3/2; 39 files define helpers, 27 carry entries; max 51
in worktree_start_and_fork, then 45 in daemon_startup
-- the two scenario helpers hold 96 of the 249.  The
kind is the placeholder form, the subject the
containing literal form, the detail spec:<format-spec
feature class>, the first int the brace depth of the
containing literal inside the helper body, the second
int the spelled placeholder length (contents never
copied).  Named_argument 107 in 37, every one in a
plain literal (91 bare, 13 debug-spec, one each radix,
align+width, zero-pad+width; lengths 5 to 30),
Empty_positional 82 in 34 (76 plain, 6 raw),
Implicit_spec 6 in 4 (every one the debug form spelled
length 4), no Indexed_argument anywhere and no entry
inside a byte literal; Escaped_open 5 and Escaped_close
8 in 2 helpers each (the TOML inline-table escapes of
the two scenario helpers), Lone_open 24 in 10 and
Lone_close 17 in 8, almost all raw-literal JSON object
braces (22 + 16 raw, 1 + 1 the raw-byte shutdown-grace
object, 1 plain lone open) that must reach the fixture
unsubstituted.  Subjects plain 198, raw 49, raw-byte 2;
details spec:none 227, spec:debug 19, three singleton
specs.  Depths 0/1/2/3/4/5/8 as 129/47/41/14/3/10/5
(none at 6 or 7).  Kinds per helper: 81 none, 36 one,
18 two, 3 three, 1 four, 2 six -- the two scenario
helpers.  Parameter differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (--help-tail
parse checks, parse error before any execution, no
inference): short attached and short-equals binds for
sandbox/approval/cd; unknown-short tip and cluster
value wording; help subcommand exec/bogus/help;
duplicate bool wording for --search, --strict-config
and exec --ephemeral; image variadic space values bind
greedily and stop at a flag; possible-value case
wording with similar-value tip; long-prefix
abbreviation suggestion; uppercase EXEC binds as
prompt; path-typed empty values (--cd, --add-dir,
--image, -o, --output-schema) report missing-value
wording; second positional unexpected root/exec;
hyphen-number tip; resume --last duplicate; completion
elvish bind and shell possible-values; remote-auth
token env missing and empty-equals bind; features
enable missing-required and extra wording; bogus
subcommand and extra positional wording; empty prompt
bind; --enable/--disable comma value does not split;
mcp add --env bind and KEY=VALUE validator wording;
doctor --json duplicate.  One true production
deviation found and fixed: PathBuf-typed args accepted
an empty value (--cd=, -C '', --add-dir=, --image=,
-o=, --output-schema=) where clap reports "a value is
required ... but none was supplied"; added a Path_buf
value-parser class in codex_clap (empty = none
supplied, beside the existing NonEmptyString and
possible-values rules) and assigned it to the
oracle-verified path args in codex_cli_spec (cwd x3,
add_dir, images, output_schema, output_last_message).
Version drift registered, not fixed: oracle
0.164.0-alpha.9 has apply (alias a) and cloud
subcommands that upstream 52baeae source does not
(already oracle-only version-skew masks in
codex_cli_capture_goldens); both words bind as the root
prompt here, pinned by probe.  Remaining untranscribed
cli surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper format-placeholder data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Forms, seats and lengths only,
no string or fixture contents.

## Completeness deepening round 77: live-test helper-body identifier vocabulary spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-76 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/reference,
closure, aggregate, explicit-type, postfix-operator,
named-entry, pattern, brace-block, bracket-group,
string-escape, comment, trailing-comma, semicolon,
colon, equals, pipe, ampersand, exclamation,
angle-bracket, sigil, underscore, self/Self, mut,
path-separator, dot, comma, paren-group, brace-group,
keyword, arithmetic/residual-glyph, string-literal and
format-placeholder surfaces, but no round registered
the identifier vocabulary itself: every earlier round
entered only the head names its own taxonomy seated,
so the distinct names a helper spells, their naming
forms and reuse counts were never one spine.
Deepened in
codex_cli_live_test_helper_identifier_surface
(1,940 lines, typed naming-form/domain variants,
wired into codex_cli_parse and the cli selftest
goldens; selftest 2,665 checks, 0 failures,
dune build -j 2, isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli77).  Extractor validated
against known totals let 588, if 196, else 88, await
191, mut 123, self 57, Self 10, ? 580, == 126,
semicolons 1,245, commas 1,631, :: 1,206 and the
2,011 string literals, all reproduced exactly; the
8,101 identifier occurrences are the 8,180 identifier
tokens less the 79 standalone underscores (keywords
and self/Self excluded, nested fn item excluded from
its parent, attribute spans and signatures excluded).
The registered spine: 3,499 distinct-per-helper
entries in 139 helpers, the other 2 the empty Drop
helpers in app_server_daemon_windows and worktree;
1,001 distinct names overall, 73 in at least 10
helpers.  Async-led: all 55 async helpers carry 2,180
entries against 84 of 86 sync carrying 1,319.
Domains integration 2,396/93, exec 754/32, doctor
117/5, support 232/9; 39 files define helpers, 38
carry entries; max 320 in worktree_start_and_fork,
then 294 in daemon_startup.  The kind is the naming
form, the subject the identifier, the detail the
first-occurrence seat class, the first int the
occurrence count, the second int the first-seat brace
depth.  Lower 1,872 in 138 (406 distinct, 5,222
occurrences; dot seat 647), Snake 1,029 in 134 (408
distinct; widest name 53 chars), Camel 542 in 124
(147 distinct; path-head 208; Ok in 97 helpers, join
192 occurrences overall), Screaming 31 in 21, Upper 6
in 6 (ARCH twice, SIGTERM, REGISTER, STANDARD,
MARKETPLACE), Single 16 in 10 (nine letters),
Underscore 3 in 2 (_server, _model, _daemon); no raw
identifier and no lifetime name in any helper body.
Seats dot 1,025, segment 749, binding 487, head 422,
plain 396, call 216, macro 129, type 75.  Reuse:
2,045 entries occur once, 104 at least 10 times,
widest command x60 in daemon_startup.  First-seat
depths 0-9 as 2,412/620/220/101/34/61/18/16/16/1.
Kinds per helper: 2 none, 1 one, 15 two, 97 three,
19 four, 5 five, 2 six.  Parameter differential
probes added to codex_cli_sandbox_argument_probes
(22 probes), oracle-probed against 0.164.0-alpha.9
(parse checks and parse errors before any execution,
no inference): dashdash hyphen prompt and double-dash
prompt with extra unexpected; single-dash prompt;
version after prompt and exec -V; help before a
subcommand word is root help; --oss --local-provider
free value binds (bogus provider is a runtime, not
clap, error); unknown long with equals strips the
value and --=x wording; completion defaults to bash;
review and exec review base/commit and
uncommitted/prompt conflict wording (unknown-arg
errors precede conflict checks, verified separately);
login both credential flags bind at parse (runtime
choice error); archive/delete/mcp get missing-required
wording; --remote duplicate; -c appends and keeps
equals inside values; --image comma delimiter splits
root and exec and an empty segment reports
missing-value wording; --add-dir and --enable append;
exec --skip-git-repo-check duplicate and --yolo alias
duplicate canonical wording; resume session+prompt and
--last+session bind; --strict-config before exec still
dispatches exec and binds inside exec; --color root
unexpected, exec binds; doctor --summary --all both
bind, mcp/plugin list --json duplicate, features list
--json unexpected.  One true production
deviation found and fixed: completion with no shell
bound no positional value where clap binds the
default bash (oracle generates the bash script);
positional default_value now binds at the leaf command
in codex_clap.  The image delimiter, empty-segment
missing-value and greedy variadic behavior already
matched.  No new version drift
observed; the already-masked apply/cloud oracle-only
subcommands were not re-probed this round.
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper identifier data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.  New-write
share: 100%.  Names, seats and counts only, no fixture
values.

## Completeness deepening round 78: live-test helper-body punctuation vocabulary spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-77 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/reference,
closure, aggregate, explicit-type, postfix-operator,
named-entry, pattern, brace-block, bracket-group,
string-escape, comment, trailing-comma, semicolon,
colon, equals, pipe, ampersand, exclamation,
angle-bracket, sigil, underscore, self/Self, mut,
path-separator, dot, comma, paren-group, brace-group,
keyword, arithmetic/residual-glyph, string-literal,
format-placeholder and identifier-vocabulary surfaces,
but no round registered the punctuation vocabulary
itself: every earlier round entered only the glyphs
its own taxonomy seated, so the distinct punctuation
spellings a helper spells, their form classes and
reuse counts were never one spine.  Deepened in
codex_cli_live_test_helper_punctuation_surface
(1,462 lines, typed form-class/domain variants, wired
into codex_cli_parse and the cli selftest goldens;
selftest 2,701 checks, 0 failures, dune build -j 2,
isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli78).  Extractor validated
against known totals let 588, if 196, else 88, await
191, mut 123, self 57, Self 10, ? 580, == 126,
semicolons 1,245, commas 1,631, :: 1,206 and the 79
standalone underscores, all reproduced exactly;
compound spellings are one token and the earlier
single-glyph rounds reconcile by splitting them (dot
2,548 = 2,533 + 2x5 .. + 3 ..=, pipe 317 = 251 +
2x33 ||, exclamation 464 = 450 + 14 !=, angle 195 =
67 < + 44 > + 2x12 >> + 1 <= + 5 >= + 54 =>).  The
registered spine: 1,585 distinct-per-helper entries
in all 141 helpers (even the two empty Drop helpers
spell grouping and separator punctuation), 32 distinct
spellings overall, 18,763 occurrences.  Async 743 in
55 of 55, sync 842 in 86 of 86.  Domains integration
1,063/95, exec 355/32, doctor 59/5, support 108/9;
all 39 helper files carry entries; max 27 distinct
spellings in daemon_startup, then 25 in
worktree_start_and_fork.  The kind is the form class,
the subject the spelling, the detail the previous
significant token class at first occurrence, the
first int the occurrence count, the second int the
first-seat brace depth.  Grouping 530 in 141 (9,098
occurrences; ( and ) in 140 each), Separator 417 in
141 (5,711; . 2,533 in 132, single : only 302 in 33
against :: Path_separator 1,206 in 125), Assignment
114/625, Try 100/580, Bang 78/450, Ampersand 76/387,
Pipe 27/251, Angle 38 in 17 (>> 12 in 5, the
nested-generic close as one token), Comparison 26 in
21 (<= once at brace depth 8 in daemon_startup),
Logic 24 in 19, Fat_arrow 12 in 12, Arithmetic 12 in
11, Range 5 in 5 (..= once), At_sign once.  Absent
in every helper body: / % ^ ~ $ # ->, every compound
assignment, shifts << <<= >>=, ... and the tick.
Reuse: 440 entries occur once, 26 at least 100 times,
widest ) x776 in worktree_start_and_fork.  First-seat
depths 0/1/2/3/4/8 as 1,328/189/51/12/4/1.  Kinds
per helper: 3 two, 10 three, 17 four, 30 five, 19
six, 27 seven, 10 eight, 11 nine, 9 ten, 1 eleven, 2
twelve, 1 thirteen, 1 fourteen.  Parameter
differential probes added to
codex_cli_sandbox_argument_probes (24 probes),
oracle-probed against 0.164.0-alpha.9 (parse checks
and parse errors before any execution, no inference):
abbreviated long flag similar-argument tips (--mod,
doctor --summar); short-equals -s= binds and changes
value; --model missing/duplicate, --cd duplicate and
-C missing wording; logout/update extra positional;
features enable missing FEATURE and list extra; mcp
add missing NAME plus command-group and mcp remove
missing NAME; exec --output-schema/-o missing and
--output-last-message duplicate; exec --ephemeral and
--json duplicate; -p profile duplicate; --disable
appends in order; fork --last+session and resume
--all+--last bind; exec resume --last+session binds
while exec fork --last is unexpected; review
--title+--uncommitted binds; --remote-auth-token-env
missing; help exec and alias e help, help bogus
unrecognized; --ignore-rules root unexpected, exec
binds and duplicates error; bypass-hook-trust
duplicate and --approve-for-me conflicts with -s and
-a (oracle --help short-circuits the conflict check,
verified by re-probing without --help: conflict
wording matches ours, no deviation);
--include-non-interactive resume-only, fork and exec
resume reject; delete --force duplicate, archive
extra; queue --thread duplicate, login status and mcp
list extra; --no-alt-screen root binds/duplicates,
exec unexpected; -c/--enable/--add-dir missing-value
wording; plugin remove missing selector, completion
extra, debug models unknown flag.  No true production
deviation found this round and no new version drift
observed; the already-masked apply/cloud oracle-only
subcommands were not re-probed.  Remaining
untranscribed cli surface: none known; live replay of
the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper punctuation data is upstream
semantics copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Spellings, seats and counts
only, no fixture values.

## Completeness deepening round 79: live-test helper usage / reachability spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-78 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment,
trailing-comma, semicolon, colon, equals, pipe,
ampersand, exclamation, angle-bracket, sigil,
underscore, self/Self, mut, path-separator, dot,
comma, paren-group, brace-group, keyword,
arithmetic/residual-glyph, string-literal,
format-placeholder, identifier-vocabulary and
punctuation-vocabulary surfaces, but no round
registered who actually calls each helper: round 43
kept callee spellings unresolved to definitions, so
helper reachability was never one spine.  Deepened
in codex_cli_live_test_helper_usage_surface (1,441
lines, typed resolved-form/caller-class and domain
variants, wired into codex_cli_parse and the cli
selftest goldens; selftest 2,733 checks, 0 failures,
dune build -j 2, isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli79).  Extractor validated
against round-78 totals let 588, if 196, await 191,
? 580, semicolons 1,245, commas 1,631, :: 1,206,
dots 2,533, parens 3,787, all reproduced exactly;
fn census 565 = 424 cases + 141 helpers, row set
and order equal round-78 rows.  A caller edge is
entered only when it resolves syntactically to the
helper definition (same-file free call; free call
to a uniquely-named helper imported by name or by
super glob from the parent module file; Type::method
path call whose pair is an impl helper in the caller
file or the unique such pair with the type imported;
Self::/self. inside the same impl; super:: path to
a uniquely-named helper).  Receiver method calls are
not resolved -- name collisions with library methods
(success 381, output 145, pid 40, command 36,
lifecycle 30 occurrences across the 565 bodies) are
registered as residual ambiguity, never
fake-resolved; the shadowed local closure named run
(26 free calls) is excluded by the import rule.
The cfg-twin sandbox_available definitions (macos
line 29, linux line 46) share their 6 caller
occurrences on both rows (defs:2), so row sums count
724 entered against 718 distinct call sites.  The
registered spine: 589 distinct-caller entries
reaching 125 of 141 helpers, 355 distinct callers
(317 of 424 cases, 38 helpers) in 42 caller files;
no helper calls itself.  Async 213 in 49 of 55,
sync 376 in 76 of 86.  Domains integration 380/83,
exec 160/31, doctor 19/4, support 30/7; 38 of 39
helper files carry entries (only
app_server_daemon_windows, sole helper a Drop impl,
carries none); max 30 callers for plugin_cli
codex_command (40 occurrences), then
find_session_file_containing_marker 28 occurrences,
daemon_startup 25.  Free_case 472 in 103 helpers
(585 occurrences), Free_helper 43 in 25 (61),
Type_path_case 33 in 6, Type_path_cross_case 16 in
2 (TestDaemon::new, RemoteExecFixture::start),
Free_cross_case 10 in 4 (13; send_json_line and
wait_for_response through the super glob),
Free_cross_helper 3 in 2 (4), Super_path_case 3
(linux_sandbox_test_env), Self_method 5, Self_path
2, one Type_path_helper and one
Type_path_cross_helper.  91 helpers reached only by
cases, 12 only by helpers, 22 by both; 16 carry no
resolved caller (three Drop impls implicit-only and
13 receiver-method-only fixture methods).  Entries
per helper 16 zero, 28 one, 28 two, 16 three, 12
four, tail to 30; reuse hapax 515, 7 at least five,
widest git x14 from worktree_start_and_fork;
first-seat depths 0/1/2/3/9 as 490/87/10/1/1.
Parameter differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (parse errors
and help only, no inference): agents --bogus and
help, unarchive missing/extra, migrate-rollouts and
exec-server --bogus, --search duplicate root / exec
unexpected / root binds, --not-so-yolo alias
duplicate naming --approve-for-me, -i missing value
root and exec, mcp get extra, plugin list extra and
add missing, app-server --listen missing, fork --all
binds, completion --bogus, exec --color invalid
value, queue missing --thread/--message, delete
extra and archive --force unexpected, debug --bogus,
sandbox -P missing, remote-control --bogus, --model=
empty-equals duplicate, login status --bogus,
features --bogus, login --with-api-key binds at
parse (oracle reads stdin, exit 1, not a parse
error).  No true production deviation found; one
version drift registered, not fixed: oracle agents
help about reads "Browse all agent sessions on the
shared local app-server daemon" while upstream
52baeae and our spec read "Open the agent command
center to browse and switch sessions." -- probe pins
the upstream wording.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper usage data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Caller
names, files and counts only, no fixture values.

## Completeness deepening round 80: live-test helper signature spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-79 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment,
trailing-comma, semicolon, colon, equals, pipe,
ampersand, exclamation, angle-bracket, sigil,
underscore, self/Self, mut, path-separator, dot,
comma, paren-group, brace-group, keyword,
arithmetic/residual-glyph, string-literal,
format-placeholder, identifier-vocabulary,
punctuation-vocabulary and usage/reachability
surfaces, but the signature each helper itself
spells was only ever an aggregate (round 20 kept a
params:<n> count and a return-type string, never
parameter names/types in order, receiver form,
visibility, generics or where bounds as one spine).
Deepened in
codex_cli_live_test_helper_signature_surface (1,191
lines, typed slot/domain variants, wired into
codex_cli_parse and the cli selftest goldens;
selftest 2,763 checks, 0 failures, dune build -j 2,
isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli80).  Row set and order
equal the round-79 usage rows exactly (141 helpers,
55 async).  The registered spine: 382 entries --
Param 199 in 105 helpers, Param_mut 2 in 1,
Receiver_ref 16, Receiver_mut_ref 4,
Receiver_mut_value 1 (finish), Return_value 128,
Return_unit 13, Visibility_pub 3,
Visibility_pub_super 8, Generic_param 5 in 4
helpers, Where_bound 3 in 2.  Async 185 entries,
sync 197; domains integration 239/95, exec 102/32,
support 33/9, doctor 8/5.  201 named parameters,
98 distinct names (codex_home 23, args 11), 62
distinct types (&Path 44, &str 36, &[&str] and
&AbsolutePathBuf 15); 149 by reference (7 &mut), 52
owned, impl-trait 5, no dyn/pattern/underscore
parameter; 25 helpers take no parameter, 10 only a
receiver.  Returns 51 distinct types, Result-family
102 of 141 (Result<()> 24,
Result<assert_cmd::Command> 16, Result<Value> 7),
unit 13.  Generics only in
respond_to_queue_request<S>, next_event<R: AsyncRead
+ Unpin>, stop_launcher<T>,
run_code_under_sandbox<F, Fut>; where bounds only
in the first and last.  Entries per helper 23 one,
54 two, 37 three, 10 four, 10 five, 3 six, 1 seven,
2 eight, 1 nine.  Registered discrepancy, not
fake-aligned: round 20's aggregate encoding (free
123, &self 13, params 0 x31/1 x57/2 x31, unit
returns 14) does not reproduce under direct
signature extraction at the same upstream 52baeae
-- impl methods were encoded free with the receiver
counted as a parameter there; this spine pins the
directly extracted forms and the round-20 rows stay
registered for the differential loop to judge.
Parameter differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (parse errors
and help only, no inference): logout/update bogus
and extra, doctor bogus and --summary duplicate,
mcp bogus and get missing, plugin and plugin
marketplace bogus, login bogus and --device-auth
duplicate, resume/fork bogus and --last duplicate,
review bogus, help mcp/plugin/logout/doctor, exec
review bogus, sandbox bogus, app-server bogus,
features list extra, debug prompt-input bogus,
queue extra positional, archive/delete missing
session, --remote missing value,
--remote-auth-token-env duplicate, completion
invalid shell, plugin remove extra.  No true
production deviation found and no new version drift
observed; the already-masked apply/cloud oracle-only
subcommands were not re-probed.  Remaining
untranscribed cli surface: none known; live replay
of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper signature data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Names, types and counts only, no fixture values.

## Completeness deepening round 81: live-test helper definition-context spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-80 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment, trailing-comma,
semicolon, colon, equals, pipe, ampersand,
exclamation, angle-bracket, sigil, underscore,
self/Self, mut, path-separator, dot, comma,
paren-group, brace-group, keyword,
arithmetic/residual-glyph, string-literal,
format-placeholder, identifier-vocabulary,
punctuation-vocabulary, usage/reachability and
signature surfaces, but where each helper is defined
-- the enclosing item chain and the definition
span/depth profile -- was never one spine (round 80
kept the receiver form, which does not name the
enclosing type, and no round kept the definition end
line).  Deepened in
codex_cli_live_test_helper_context_surface (1,177
lines, typed slot/domain variants, wired into
codex_cli_parse and the cli selftest goldens;
selftest 2,793 checks, 0 failures, dune build -j 2,
isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli81).  Row set and order
equal the round-80 signature rows exactly (141
helpers, 55 async).  The registered spine: 425
entries -- Free_context 112, Impl_context 26,
Trait_impl_context 3 (all Drop), Nested_fn_context
2, Span_lines 141, Max_brace_depth 141; no helper
is enclosed by a mod or a trait definition.  29
helpers sit in an impl/trait-impl (13 async) against
112 free (42 async); both nested helpers are Drop
impls defined inside a test-case fn.  Nine enclosing
types across 9 files: Fixture 7, TestDaemon and
CloudManagedConfigFixture 5, RemoteMarketplaceFixture
4, StopDaemon, RemoteExecFixture and Login 2,
TerminalQueries and BlockedPipe 1.  Async 165
entries, sync 260; domains integration 287/95,
exec 96/32, support 27/9, doctor 15/5.  Definition
spans total 4,967 lines (buckets 1-5:20, 6-10:27,
11-20:46, 21-50:32, 51-100:11, over 100:5; widest
worktree_start_and_fork 918, daemon_startup 736);
signature one line in 109 helpers; max brace depth
1 x79, 2 x27, 3 x14, 4 x16, 5 x1, 6 x2, 9 x1,
10 x1; 55 blank lines inside definitions; entries
per helper 139 three, 2 four.  Parameter
differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (parse errors
and help only, no inference): help resume/fork/
review/completion/sandbox/queue/archive/delete/
login/update/features/debug, mcp get extra and login
missing, plugin marketplace add missing and list
extra, plugin add extra, exec resume/fork bogus,
queue --thread/--message missing, archive/delete
bogus, --cd/--config/--disable/--profile missing,
review --uncommitted duplicate, resume/fork --all
duplicate, app-server daemon and remote-control
start bogus, features list and debug bogus, sandbox
--cd and exec --output-last-message missing, login
--device-auth extra, doctor --summary extra,
resume/fork third positional, mcp get bogus.  No
true production deviation found and no new version
drift observed (mcp logout extra and plugin
marketplace upgrade are runtime paths, not parse
surface, and were not pinned); the already-masked
apply/cloud oracle-only subcommands were not
re-probed.  Remaining untranscribed cli surface:
none known; live replay of the 424 stays with the
differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper context data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Names and line spans only, no fixture values.

## Completeness deepening round 82: live-test helper adjacency/position spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-81 transcribed the helper definitions,
imports, attributes and helper-body async/time,
filesystem, JSON, network, environment/configuration,
process-launch, assertion/failure, text,
collection/iterator, conversion/ownership,
control-flow, macro-invocation, scalar-literal,
binding, value-operator, projection, method-call,
free/path-call, constructor/variant, borrow/
reference, closure, aggregate, explicit-type,
postfix-operator, named-entry, pattern, brace-block,
bracket-group, string-escape, comment,
trailing-comma, semicolon, colon, equals, pipe,
ampersand, exclamation, angle-bracket, sigil,
underscore, self/Self, mut, path-separator, dot,
comma, paren-group, brace-group, keyword,
arithmetic/residual-glyph, string-literal,
format-placeholder, identifier-vocabulary,
punctuation-vocabulary, usage/reachability,
signature and definition-context surfaces, but where
each helper sits among its neighbours -- ordinal in
file, gap to previous/next helper or file edge,
attribute/doc lines attached directly above, and
the kind of item immediately before and after -- was
never one spine.  Deepened in
codex_cli_live_test_helper_adjacency_surface (1,597
lines, typed slot/domain variants, wired into
codex_cli_parse and the cli selftest goldens;
selftest 2,824 checks, 0 failures, dune build
-j 2, isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli82).  Row set and order
equal the round-81 context rows exactly (141
helpers, 55 async, 39 files).  The registered
spine: 846 entries, six per helper -- Ordinal_in_
file, Prev_gap, Next_gap, Attachment,
Preceding_item, Following_item, 141 each.  Helpers
per file: 13 files define one, 12 define two,
widest plugin_cli.rs 27 then mcp_login/seatbelt 9;
39 first, 39 last, 13 sole.  102 consecutive pairs,
64 separated by exactly one blank line, one
overlapping pair (nested Drop inside
worktree_start_and_fork, gap -790 kept negative as
containment, not clamped); disjoint inner gaps
4,771 lines, widest 706; edge gaps prev 3,180 /
next 9,704 in total.  Attachment: 124 bare, 17
carry 26 lines -- 10 cfg attributes (only head
attached to a helper) and 16 doc lines.  Preceding
item closing_brace 102, use 20, impl 12, const 6,
type 1; following fn 64 (always the next helper),
attribute 45 (tokio::test 29, test 10, cfg 6),
closing_brace 12, file_end 11, doc_comment 5,
struct 2, const 1, comment 1.  Async 330 entries,
sync 516; domains integration 570/95, exec 192/32,
support 54/9, doctor 30/5.  Parameter differential
probes added to codex_cli_sandbox_argument_probes
(22 probes), oracle-probed against
0.164.0-alpha.9 (parse errors and help only, no
inference): help exec/app-server/remote-control/
mcp get/exec resume, exec output-schema and color
missing/invalid, root color unexpected, model/-m/
add-dir/image missing, exec ephemeral/json/skip-
git-repo-check duplicate, review base/commit/title
missing and uncommitted-base conflict, mcp add/
remove required and list extra, plugin list extra
and marketplace remove required, features enable
required and disable extra, remote-control bogus,
sandbox permission-profile missing, completion
extra, queue thread/message duplicate, resume
include-non-interactive duplicate against fork
unexpected (resume-only upstream too), root search
duplicate, login with-api-key extra, debug models
bogus, app-server listen missing, mcp get named
bogus, features list bogus.  No true production
deviation found and no new version drift observed
(plugin marketplace upgrade extra is a runtime
path, not parse surface, and was not pinned); the
already-masked apply/cloud oracle-only subcommands
were not re-probed.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper adjacency data is
upstream semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.
Names and line positions only, no fixture values.

## Completeness deepening round 83: live-test helper name-morphology spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-82 transcribed the helper definitions,
imports, attributes, helper-body surfaces, usage,
signature, definition context and adjacency, but the
helper name itself was only ever a row label.  This
round deepens that surface in
codex_cli_live_test_helper_name_surface (1,336 lines,
typed kind/domain variants, wired into codex_cli_parse
and the cli selftest goldens; selftest 2,854 checks,
0 failures, dune build -j 2, isolated build dir +
TMPDIR under ~/workspace/.tmp-cache/cli83).  Row set
and order equal the round-82 adjacency rows exactly
(141 helpers, 55 async, 39 files; every name
re-verified against the upstream fn line at 52baeae).
The registered spine: 698 entries -- Segment 416,
Name_length 141, Duplicate_name 141.  114 distinct
names; 10 names repeat (codex_command 13, new 5,
command 4, drop 3, six names twice), 37 rows share a
name with another helper.  Segment counts per name
1x25, 2x37, 3x38, 4x24, 5x6, 6x3, 7x6, 8x1, 9x1;
197 distinct segments (command 27, marketplace 20,
codex 14, run 12, with 11); first segment codex 14,
run 12, assert 10; last segment command 25.  Name
lengths total 2,814 chars, shortest new (3), longest
65; no name carries a digit.  Async 280 entries,
sync 418; domains integration 485/95, exec 165/32,
support 30/9, doctor 18/5.  Parameter differential
probes added to codex_cli_sandbox_argument_probes
(22 probes), oracle-probed against 0.164.0-alpha.9
(parse errors and help only, no inference): help mcp
add/remove/list, plugin marketplace/add/list, features
enable/disable/list, debug models/prompt-input,
app-server daemon, remote-control start/stop, login
status, queue; mcp add env/bearer-token-env-var
missing, plugin add/remove required, features disable
required, debug models extra, exec review commit/title
missing and uncommitted-commit conflict, review base
duplicate, remote-control stop and login status extra,
exec/root -C missing, exec add-dir and queue
thread/message missing, resume/fork cd missing, exec
resume image missing (FILE, not FILE...), sandbox
sandbox-state-json missing, queue bogus, exec/root oss
duplicate, exec full-auto unexpected, debug
prompt-input bogus, completion bogus invalid, doctor
bogus.  No true production deviation found and no new
version drift observed; runtime paths (plugin
marketplace upgrade, sandbox setup) were not pinned.
Remaining untranscribed cli surface: none known; live
replay of the 424 stays with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex live-test
surface); helper name data is upstream semantics
copied 1:1, no link to ocaml_opencode_lib.
New-write share: 100%.  Names only, no fixture values.

## Completeness deepening round 84: live-test helper definition-layout spine surface (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20/22/24/26-83 transcribed the helper definitions,
imports, attributes, helper-body surfaces, usage,
signature, definition context, adjacency and name
morphology, but the physical layout of each helper
definition was never one spine (round 81 kept span,
signature-line and blank-line counts, never indent,
fn column or line widths).  This round deepens that
surface in codex_cli_live_test_helper_layout_surface
(1,520 lines, typed kind/domain variants, wired into
codex_cli_parse and the cli selftest goldens;
selftest 2,884 checks, 0 failures, dune build -j 2,
isolated build dir + TMPDIR under
~/workspace/.tmp-cache/cli84).  Row set and order
equal the round-83 name rows exactly (141 helpers,
55 async, 39 files; spans reused from round 81,
every name re-verified against the upstream fn line
at 52baeae).  The registered spine: 846 entries, six
per helper -- Fn_indent, Closing_indent, Body_step,
Max_line_width, Wide_lines, Span_chars, 141 each.
Layout is rustfmt-uniform: fn and closing indent 0
in 112 helpers, 4 in 27, 8 in the 2 nested Drop
impls, closing always a bare brace at the fn indent,
first body line always steps exactly 4 deeper, no
tab or trailing whitespace in any definition.  Fn
keyword column 0 x68, 6 x39, 10 x13, 4 x9, 15 x4,
8 x3, 11 x2, 14/17 once.  Widest line per helper
36..215 chars; 12 helpers carry a line over 100
chars (64 such lines), widest 215 in local_provider;
definition text 192,101 chars over 4,967 span lines.
Async 330 entries, sync 516; domains integration
570/95, exec 192/32, support 54/9, doctor 30/5.
Parameter differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (parse errors
and help only, no inference): help unarchive/
migrate-rollouts, agents/exec-server, plugin remove/
marketplace add, marketplace list/upgrade, marketplace
remove/mcp login, mcp logout/get, app-server proxy/
generate-json-schema, daemon start/version, debug
app-server/exec-server forward, sandbox uninstall/
generate-ts; marketplace add/remove required, list
extra and mcp login required, mcp logout required and
get extra, generate-json-schema out required/missing,
proxy and daemon start extra, daemon version extra
and debug app-server bogus, exec-server forward
environment-id/connect missing, sandbox uninstall and
migrate-rollouts extra, agents/archive remote missing,
plugin remove marketplace and mcp login scopes
missing, daemon bootstrap extra and remote-control
start bogus, exec-server bogus and mcp logout extra.
No true production deviation found and no new
version drift observed.  Remaining untranscribed cli
surface: none known; live replay of the 424 stays
with the differential loop.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper layout data is upstream
semantics copied 1:1, no link to
ocaml_opencode_lib.  New-write share: 100%.  Names
and line metrics only, no fixture values.

## Completeness deepening round 85: live-test helper bodies embodied (2026-12-26)

Remaining untranscribed cli surface was 0; rounds
20-84 transcribed the 141 live-test helpers as
surfaces only, none executable.  This round embodies
the self-contained helpers as running OCaml in
codex_cli_live_test_helper_bodies (typed command_spec
records, filesystem fixture writers, pure formatters,
rollout scanners; wired into codex_cli_parse and the
cli selftest goldens; selftest 2,914 checks, 0
failures, dune build -j 2, isolated build dir +
TMPDIR under ~/workspace/.tmp-cache/cli85).  Embodied:
32 helper definitions over 17 files, registry
cross-checked against the round-84 layout rows --
codex_command plain (11 files), app_server variant
stripping six credential vars, plugin variant pinning
HOME, codex_command_in, workload_identity_command,
marketplace_list_row, configured_local_marketplace,
configured_marketplace_update, write_file_auth_config,
read_auth_json (bytes; JSON parse stays protocol),
write_plugins_enabled_config,
write_marketplace_source_with_manifest and its debug
and explicit-empty-products forms, the marketplace_add
marked variant, write_installed_marketplace under
.tmp/marketplaces, body_contains with UTF-8 validity,
sandbox_unavailable Linux arm, session_rollout_count,
find_session_file_containing_marker (meta line
skipped), extract_conversation_id and
last_user_image_count (last user message wins).
Goldens execute the bodies in fresh temp dirs and pin
exact bytes, env order and negative cases.  Helpers
needing a live server, spawned binary or wiremock
stay surface-only, not faked; live replay of the 424
stays with the differential loop.  Parameter
differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (parse errors
and help only, no inference): features bogus/
unarchive bogus, features list extra/enable required,
features disable required/queue help, queue extra/
--last, fork/delete bogus, resume bogus/apply prompt
fallback, login bogus/logout extra, completion bogus
shell/doctor bogus, update extra/review bogus, cloud
prompt fallback/bogus flag, delete --force extra/
completion shell values.  Version drift re-confirmed,
not a deviation: oracle 0.164.0-alpha.9 still lists
cloud and apply subcommands, upstream 52baeae removed
both, occx follows source (apply/cloud parse as
prompt, already pinned).  No true production
deviation found.  Remaining untranscribed cli
surface: none known.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper semantics copied 1:1, no
link to ocaml_opencode_lib.  New-write share: 100%.

## Completeness deepening round 86: live-test helper bodies embodied, next face (2026-12-26)

Remaining untranscribed cli surface was 0; round
85 embodied 32 of the 141 live-test helpers.
This round embodies the next 28 definitions over
10 files in
codex_cli_live_test_helper_bodies_extended (941
lines, wired into codex_cli_parse and the cli
selftest goldens; selftest 2,949 checks, 0
failures, dune build -j 2, isolated build dir +
TMPDIR under ~/workspace/.tmp-cache/r86-cli).
Cumulative embodied 60 of 141; the remaining 81
need a live server, a spawned binary, wiremock
or a platform sandbox and stay surface-only, not
faked; live replay of the 424 stays with the
differential loop.  Embodied: the plugin_cli
marketplace setup family (local, unconfigured,
explicit-empty-products, without-manifest,
malformed-manifest, implicit-system-roots,
custom-under-implicit-root, missing-source,
invalid-name), remove_installed_plugin_config,
both marketplace failure predicates,
write_local_curated_marketplace,
expected_remote_installation, queue
socket_test_home (non-macOS arm), doctor
local_command (14 env removals, stdin null),
seatbelt workspace_fixture / permission_profile
(read-only root + workspace write + restricted
entries, network restricted) /
denied_glob_profile / assert_file_contents,
sandbox unix_sock_body (DGRAM and STREAM
socketpair round-trips actually executed),
daybreak and exec-worktree started_thread (skip
vs strict line parsing), both worktree git
command builders, terminal-query feed (reply
once across splits), cloud
assert_user_config_unchanged and
final_answer_events.  record_user_marketplace
(config crate) is reproduced at the byte level
for these shapes -- append or replace the
marketplaces section preserving the rest --
registered as config-track overlap, no link.
Goldens execute the bodies in fresh temp dirs
and pin exact config bytes, env order, profile
entries and negative cases; three golden
expectations were corrected against upstream
semantics during the round (Rust lines() drops
the final empty segment and the blank line
inside a removed section is skipped with it,
Rust trim includes newlines, feed split order).

Parameter differential probes added to
codex_cli_sandbox_argument_probes (22 probes),
oracle-probed against 0.164.0-alpha.9 (parse
errors only, no inference): mcp add url/env
missing, marketplace add ref/sparse missing,
features enable bogus, exec resume and fork
--last duplicate, review --uncommitted and exec
review --base prompt conflicts, debug
prompt-input second positional, completion and
update and agents and login-status bogus,
doctor --json and mcp get --json duplicate,
unarchive second positional, plugin list
--marketplace missing, marketplace upgrade
bogus, exec fork --all, queue message extra,
app-server --listen stdio:// extra.  No true
production deviation found in the pinned set.
One ordering difference observed and registered,
not pinned: app-server --listen with an invalid
URL plus an extra positional reports the
structural error first on the oracle (listen
validation is runtime transport upstream),
while occx validates the value during parsing
(pre-existing pinned wording); with a valid URL
both report the unrecognized subcommand.
Remaining untranscribed cli surface: none known.

Reuse: no ococ code carried verbatim and no ococ
overlap found to register (ococ has no codex
live-test surface); helper semantics copied 1:1,
no link to ocaml_opencode_lib.  New-write share:
100%.

## Unit-test transcription (cli, exec/config-override slice)

Transcribed semantically into
codex_cli_unit_transcription_probes.ml (resident in selftest,
negative neighbours pinned): exec/src/cli_tests.rs 14/14,
exec/src/main_tests.rs 2/2 (unknown-root-override: cli half
only, override order reaching the loader),
cli/src/exec_args_tests.rs 1/1,
cli/src/exec_server_args_tests.rs 1/1 (help golden lines),
cli/src/config_override_args_tests.rs 6/6 cli halves.
Production deviation found and fixed: CloudOptions::validate
(utils/cli cloud_options.rs) was not wired into exec startup
(--env without --cloud, blank --env, cloud+oss/profile/
sandbox/auto-review/bypass/bypass-hook-trust/worktree/
add-dir, resume+env/model saved-settings, config-override
allowlist incl. enable/disable feature expansion), and the
cloud --effort guard rejected known ReasoningEffort levels
(none/minimal/xhigh/max/ultra/persistent) upstream accepts;
only custom levels other than disabled are rejected. Also
retired command names (cloud/cloud-tasks/apply/a) silently
became root prompts; the config_override_args.rs prefix-parse
guard is now in codex_cli_parse.parse (explicit -- prompt
still accepted).
Blocked, not fake-transcribed: app_server_sets_the_allowed_
login_method_at_startup ConfigBuilder/auth-policy half and
rejects_unknown_root_override loader half (config track),
legacy_daemon validate_server_overrides half (main-driver
integrator callback), fork override-usage counting half
(utils/cli OverrideUsage + tui finalize), exec-server help
full insta snapshot (env-value hiding is clap-render detail;
remote-option lines pinned).

## Unit-test surface expansion: doctor/output executable pinning (2026-12-26)

Denominator independently recounted at upstream 52baeae:
447 unit tests (cli/src 357, exec/src 76, arg0/src 14;
359 sync + 88 tokio, 49 files), assertion semantics for
all 447 already transcribed in the unit assertion
registry.  Executably pinned before this round: 34
(fix round 16).  A parallel cli cluster (exec cli_tests
14, exec main_tests 2, exec_args 1, exec_server_args 1,
config_override_args 6 with the config-track half
blocked) was in flight and is registered separately,
not double-counted here.  This round pins 11 more
doctor/output.rs cases executably in
codex_cli_unit_doctor_output_probes (redact_detail
database-path/URL/secret-segment/env-name/missing-env/
boolean-presence semantics, missing-env diagnostics in
JSON and text, detail-value inline-status colour,
update-note styling, colour emission on/off, copyable
no-colour identity), each with a resident negative
probe (neighbouring preserved form).  Cumulative
pinned or in flight: 69 of 447.  Remaining 378 stay
assertion-transcribed only: platform-gated cases
(cfg target_os 8, unix 3, windows 3 gates), 1 ignore,
and the async/network/filesystem-heavy remainder;
snapshot-only render cases stay with the insta
registries.  Long tail registered, not fake-pinned.
Oracle 0.164.0-alpha.9 vs source 52baeae drift remains
registered drift, not a true difference.  ococ
overlap: none found (no codex doctor surface in
ococ), registration only.  New-write share: 100%.

## Unit-test surface expansion round 2: pure-semantic clusters (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 69.  This round pins +37 executably in
codex_cli_unit_pure_semantic_probes (resident in selftest,
negative neighbours pinned): remote_control_cmd 11/11
(8 pure: human start messages/lines, daemon identity
lines, foreground/daemon start JSON, daemon JSON
unstartable rejection, pairing human/JSON/missing-code;
3 mock-IO tokio foreground-wait races as classified
outcomes), doctor/title 8/8, doctor/security 6/6,
doctor/progress 4/4, sandbox_setup 5/5, logs_client 3/5.
Cumulative pinned: 106 of 447; remaining 341 stay
assertion-transcribed only.  Lion classes: pure semantics
34, mock-IO 3, blocked 2 (logs_client direct_db pair needs
resolve_sqlite_config state-DB wiring, protocol track,
plus non-UTF8 OsString argv; not fake-pinned),
implementation-detail snapshot cases stay registered.
Deviation found and fixed (fail-open first): foreground
app-server exit errors appended the cause to the anyhow
context; upstream Display is the outermost context only,
asserted exactly by
foreground_start_wait_reports_app_server_exit_before_ready.
Fixed in codex_cli_remote_control_foreground
(exited-before-ready and wait-foreground arms); no other
consumer pinned the appended form.  Missing production
surface added: rc_daemon_lifecycle_json in
codex_cli_effect_decisions (LifecycleOutput field order,
backend/pid/cliVersion/appServerVersion skip-None,
managedCodexVersion null-allowed) so the daemon start
JSON case runs production semantics.  ococ overlap: none
found.  New-write share: 100%.

## Unit-test surface expansion round 3: exec output + lib pure (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 106; remaining was 341.  This round pins +48
executably in codex_cli_unit_exec_output_probes (resident in
selftest, negative neighbours + parameter differentials):
event_processor_with_human_output_tests 22/22 (mcp progress
sanitize/dedup/active-only, turn-diff change-only rendering
with empty-update memory, final stdout/tty gates, reasoning
summary-vs-raw, permission-profile summaries incl. writable-
roots-only config summary, final-message latest-agent/plan
fallback, turn completed recover/overwrite/preserve and
failed/interrupted clearing), jsonl 3/4 (failed turn does not
overwrite the last-message file, runtime warning non-fatal
error item item_0, mcp result _meta preserved and never bare
meta), exec lib_tests 23/33 (review targets, prompt decode
BOM/UTF-16/UTF-32/invalid-UTF8 offsets, stdin context wrap,
lagged warning, goal completion order, notification filters
incl. cloud first-start-only, turn items, backfill gate,
elicitation cancel meta, active profile id, session-configured
live permissions/source/parent).  Cumulative pinned: 154 of
447; remaining 293 stay assertion-transcribed only.
Lion classes: pure/state semantics 48; blocked 10 in cluster
(jsonl raw-events gap-filling collector not yet in partition,
tracing/otel pair, resume-lookup + 7 thread-params
ConfigBuilder/config-track cases), not fake-pinned; oracle
0.164.0-alpha.9 exec parse-error shape re-confirmed, version
drift registered, not a true difference.
Deviation found and fixed (fail-open first):
should_process_notification accepted any notification for the
primary thread regardless of turn and unknown notifications;
upstream drops both and admits cloud turn/started once.
Fixed to the exact upstream method table (wire names) in
codex_exec_run_logic.  Missing production surface added:
sanitize_terminal_text, human/jsonl processor final-message
state machines, summarize_permission_profile, and the small
lib helpers above, so cases run production semantics.
selftest 3,069 checks, 0 failures (dune -j 2, isolated build
dir + TMPDIR under ~/workspace/.tmp-cache/cli-r3).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 4: cli main.rs pure surface (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 154; remaining was 293.  This round pins
+110 executably in codex_cli_unit_main_probes (resident in
selftest, negative neighbours pinned): cli/src/main.rs
110/124 -- profile-v2 5 (loader overrides, rejected for
config-management, allowed for runtime, import prompt,
non-plain name parse rejection), worktree guard 2 (all 6
supported positions, all 8 snapshot rejection lines exact),
exec resume parse 2, approve-for-me/permission conflicts 9
(interactive preset expansion exact, help scope/alias
hiding, root-to-exec propagation, later sandbox/approval
partial overrides, root-permission preservation for
resume/fork, conflict trio), debug/queue/tcp-tunnel/
responses 5 (queue local-options help snapshot exact),
plugin namespace 8 (marketplace top-level rejection),
update/archive/delete 3 (archive scoped-flag merge,
delete --force UUID wording), sandbox parse 8 (launcher
trailing command, uninstall separator, permission-profile
singular/legacy/short/config forms, profile-control
requirement), resume/fork finalize 21 (picker/last/session/
prompt selection, --last conflict, merged option flags,
no-daemon/no-alt-screen both positions), app-server/
strict-config/exec-server 9 (forward registration
requirements, root strict-config rejection wording),
remote-mode guards 9, app-server transport/auth 18
(code-mode host URL rejection table with credential
redaction, listen ws/stdio/unix/off/invalid, stdio
conflict, daemon subcommands, proxy sock resolution,
capability/signed-bearer flags, removed insecure flag),
features 11 (enable/disable parse, toggle overrides incl.
legacy/removed keys, unknown/compound strict-config
errors).  Cumulative pinned: 264 of 447; remaining 183
stay assertion-transcribed only.  Lion classes: pure
parse/guard/finalize semantics 110; blocked 14 in cluster
(interactive TUI future size = implementation detail,
windows update resolution = platform, updater http
client factory 3 = ConfigBuilder/http-client config+
provider tracks, format_exit_messages 9 = tui
AppExitInfo surface), not fake-pinned.  No production
deviation found: all guard rejections already matched
upstream (fail-open sweep clean); two first-run probe
failures were probe-side representation (socket_path arg
id, listen default kept as declared clap default with
absence meaning stdio in the driver), fixed in the probe
without loosening upstream assertions.  Auto-review
preset is pinned as flag occurrence plus the exact
three-override production expansion, matching occx's
representation of upstream's materialised raw_overrides.
selftest 3,179 checks, 0 failures (dune -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/cli-r4).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 5: doctor submodules (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 264; remaining was 183.  This round pins
+43 executably in codex_cli_unit_doctor_submodule_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): doctor/background 5/5 (not-running,
running version, stale probe unavailable with socket path
redacted from the error, configured updater snapshot exact,
invalid settings unreadable), doctor/desktop_tests 4/4
(latest local handshake wins over remote context, failed
handshake hides sensitive fields, mid-segment failure,
stopped desktop ok; real log files), doctor/disk_tests 4/4
(real statvfs labels, six threshold boundary rows exact
details/issues, PermissionDenied diagnostics exact,
nonexistent relative home measures cwd then "." in order),
doctor/filesystem_paths 2/6 (literal-path dedupe/merge with
deny/glob/special exclusion, bounded probe subprocess
timeout with exit-code neighbours), doctor/git 2/2
(no-git warning, human-report snapshot exact),
doctor/network_tests 1/1 (407 proxy-auth rejection, 200
differential), doctor/system 2/2 (exact detail rows,
missing language), doctor/sandbox_tests 1/4 (missing linux
helper warning, existing helper ok), doctor/thread_inventory
16/16 (parity ok/warn missing+stale+mismatch, metadata id
over filename, invalid UTF-8 after metadata, compressed
canonical paths, plain-over-compressed preference,
compressed metadata + legacy fallback, corrupt compressed
scan error without stale row, temp files ignored, legacy
fallback/malformed name, pre-header metadata, header-line
limit both sides, stops after limit, unusable headers,
source_category, count_summary cap), doctor/updates 3/6
(windows-store four-component compare, is_newer semver,
action labels), doctor/auth_tests 1/1 (workload identity
ok + json, absent credentials fail), doctor.rs route-probe
pair 2 (models 404 fails with remedy, 401 route exists ok).
Cumulative pinned: 307 of 447; remaining 140 stay
assertion-transcribed only.  Lion classes: pure semantics
plus mock-IO at production seams (disk measure, background
socket-status classification, provider probe_status, thread
rows / .zst read_lines / rollout-line verdict); filesystem
scan, parity, desktop inspection and probe subprocess run
for real.  Blocked 10 in cluster, not fake-pinned:
filesystem_paths source attribution 3 (ConfigBuilder
config-layer provenance, config track) + ignored
blocked_probe_fixture, sandbox windows setup-report 3
(windows platform + ConfigBuilder), updates
version_http_probe 1 (http-client pool, provider track) +
macos appcast/staged 2 (macos platform).
Deviations found and fixed (fail-open/loss first): disk
measurement errors were reported as blanket NotFound --
errno kind now flows through the new
disk_check_with_paths (home absolutized, first existing
directory ancestor, CODEX_HOME measured before worktree;
OCaml list-literal evaluation had reversed the measure
order) and statvfs inode exhaustion returns 0;
provider_reachability_check assembly was missing -- added
Doctor_assembly.provider_reachability_check_from_plan
(HEAD inference, GET route probe, issues, outcome,
remediation); filesystem probe had no bounded runner --
added Doctor.fs_probe_command (null stdio, kill on
timeout, no await of termination).  One first-run probe
failure was probe-side (socket path legitimately appears
in the control-socket detail; only the error detail is
redacted), fixed without loosening upstream assertions.
selftest 3,222 checks, 0 failures (dune -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/cli-r5).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 6: arg0 + login pure (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 307; remaining was 140.  This round pins
+21 executably in codex_cli_unit_arg0_login_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): arg0 10/14 (linux_sandbox alias
preference with current-exe fallback, package PATH
prepend order alias > package > existing, temporary-home
warning InvalidInput kind + exact wording with
sibling-prefix differential, package PATH survives alias
setup failure, guard keeps aliases alive until main
returns then releases, helper cleanup isolation across
own/foreign/legacy roots incl. legacy janitor against the
live helper, janitor no-lock/held-lock/unlocked-lock and
keeps-cleaning-after-lock-error on real temp fixtures),
login 6 (config-server device-code prompt both wordings,
formats_long_key, short_key_returns_stars with 13/14 and
non-ASCII boundaries, workload identity chatgpt+email /
chatgpt without email / api snapshots), mcp_login 2/2
(callback CRLF + EOF, 64 KiB bound at/over, empty and
invalid-UTF-8 errors exact and input-free), wsl_paths
2/2 (drive/separator forms, normalize noop with is_wsl
differential), daemon_install 1/1 (replacement prompt
exact, restart line and unknown-version differentials).
Cumulative pinned: 328 of 447; remaining 119 stay
assertion-transcribed only.  Lion classes: pure semantics
plus mock-IO at the alias-prepare seam; filesystem,
symlink aliases and flock run for real.  Blocked 9 in
cluster, not fake-pinned: arg0 windows batch alias 2 +
janitor windows removal/open-lock 2 (windows platform),
login logout config-server 2 (ConfigBuilder +
cloud-config auth manager, config/provider tracks),
clears_existing_auth_before_login + login_storage 2
(codex-login auth store/keyring, provider track).
Deviations found and fixed (fail-open/loss first):
janitor/alias locking used POSIX lockf (per-process:
same-process held lock silently succeeded and closing
the probe fd would drop the owner lock) -- now flock
LOCK_EX|LOCK_NB via codex_arg0_stubs.c, matching
File::try_lock; prepare_path_env dropped the package
codex-path dir entirely -- path_env_with_package_path_dir
+ prepare_path_env_var_with_aliases now compute it first,
hand it to alias preparation, and keep it installed on
alias failure (startup caller still passes no package
dir: install-context supply is integrator wiring);
run_main_with_arg0_guard, config-server sign-in/device
messages and the bounded read_callback_line were missing
production surface and are added; temporary-home
validation now carries the InvalidInput kind.
selftest 3,236 checks, 0 failures (dune -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/ut6-cli).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 7: doctor render + doctor.rs residual (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 328; remaining was 119.  This round pins
+20 executably in codex_cli_unit_doctor_render_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): doctor/output.rs render 10/10
remaining (details-by-default exact, environment-rows
snapshot exact incl. desktop update note available/ready
arms, summary exact, threads row in Environment, memories
DB state-health summary, ascii exact, redacted details,
terminal warning issue expected/remedy rows, notes
promotion without status change, feature-flag --all
expansion), doctor.rs 10/10 remaining
(websocket_probe_human_output snapshot exact with private
close/stream values absent, run_sync/run_async progress
begin/finish lifecycle, config_overrides_from_interactive
preserving global options incl. arg0 exe paths,
provider_specific_auth allow + missing-env-key fail,
http_probe treats 405 as reachable over a real localhost
socket, mcp HEAD-timeout GET fallback over a real socket
with both request lines exact, read_probe_file rejects
unreadable file (nobody-child fixture, root-proof),
terminal windows-console details present/absent).
Cumulative pinned: 348 of 447; remaining 99 stay
assertion-transcribed only.  Lion classes: pure
render/decision semantics, mock-IO at progress/env seams,
real socket + filesystem fixtures.  Blocked in cluster:
none of the 20 fake-pinned; the HTTPS arm of the HTTP
probe stays with the provider track TLS client (plain
HTTP transport is real, HTTPS classifies request-build
until wired, not silently reachable), and the run_async
heartbeat arm needs a pending future (async runtime
detail; begin/finish/duration pinned).
Deviations found and fixed (fail-open/loss first):
config_overrides_from_interactive dropped the arg0
codex_self_exe/codex_linux_sandbox_exe paths entirely and
baked ephemeral=true into the overrides (upstream leaves
it unset, load_config sets it on top) -- both fields now
flow through and ephemeral is None; websocket_probe_warning
and run_async_check were missing production surface and
are added; the HTTP probe transport was classified-input
only -- http_probe_url_with_timeout /
http_get_probe_url_with_timeout /
mcp_http_probe_url_with_timeout now run a real socket
probe (any status reachable, timeout/connect/builder
wording exact, HEAD-then-GET fallback order).
selftest 3,256 checks, 0 failures (dune -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/ut7-cli).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 8: exit messages + marketplace/plugin/mcp/daemon/pid residual (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 348; remaining was 99.  This round pins
+18 executably in codex_cli_unit_exit_marketplace_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): cli/src/main.rs
format_exit_messages 9/9 (zero usage skipped incl.
total=0 with nonzero output, auth-env preserved through
finish_tui disconnect reconnect/stop lines exact plus
idle/fatal/interrupted disconnect arms, session-id
without resume hint plain and fatal, resume hint fatal /
no-colour incl. empty thread name / colour exact ANSI,
picker name line plain and coloured, token-usage
separators + cached + reasoning differential),
marketplace_cmd 3/3 (sparse before/after/repeated,
upgrade optional name, remove required name),
plugin_cmd_tests 2/2 (broken pipe at write and flush in
json and human is success, permission-denied/write-zero
propagate kind+message; empty human/json payloads exact),
mcp_cmd_tests 2/9 (oauth secret redacted in parsed-command
Debug with value preserved, requires url+client-id with
no secret disclosure in any missing-arm error),
daemon_update_tests 1/2 (handoff spawns the selected
executable for real: public-stable vs this-cli argv exact,
exit-7 failure propagates, missing executable error,
begin/done lines), pid_tracker 1/4 (pid_is_alive self /
0 / negative / reaped child).  Cumulative pinned: 366 of
447; remaining 81 stay assertion-transcribed only.  Lion
classes: pure parse/format semantics, mock-IO at the
plugin-list writer seam, real process spawn + filesystem
fixture, real kill(0).  Blocked in cluster, not
fake-pinned: daemon package_update (config-load + daemon
state, config track), mcp application-network 6 +
admin-helper 1 (ConfigBuilder + http-client policy,
config/provider tracks), pid_tracker list/tracker 3
(macOS kqueue/proc_listchildpids, platform),
debug_sandbox config 9 + cloud_config 2 (ConfigBuilder,
config track).  Missing production surface added:
format_exit_messages + token-usage display + shlex
escape_command in codex_cli_dispatch (tui
exit_summary/token_usage overlap registered, no link),
write_plugin_list writer seam and the real
run_daemon_update_action spawn in
codex_cli_effect_decisions, mcp_add_debug redaction in
codex_cli_subcommand_logic, pid_is_alive in
codex_cli_debug_sandbox_launch.  No production deviation
found: secret non-disclosure, broken-pipe success and
guard rejections already matched upstream (fail-open
sweep clean); one first-run probe failure was probe-side
arithmetic in the token-usage differential, fixed without
loosening upstream assertions.  selftest 3,274 checks, 0
failures (dune -j 2, isolated build dir + TMPDIR under
~/workspace/.tmp-cache/ut8-cli).  ococ overlap: none
found.  New-write share: 100%.

## Unit-test surface expansion round 9: desktop app + doctor platform security (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 366; remaining was 81.  This round pins
+21 executably in codex_cli_unit_desktop_platform_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): desktop_app/mac.rs 8/8 (ChatGPT.app
with codex bundle id found, classic com.openai.chat ignored,
unsigned app rejected, valid ad-hoc signature without the
OpenAI team rejected, unsigned existing app refused launch
and never reaches the open runner, hdiutil mount point tab
form and with spaces, deep-link workspace encoding),
desktop_app/windows.rs 5/5 (verbatim prefix display,
UNC preservation, regular path unchanged, windows deep-link
encoding, verbatim path preserved in the link),
doctor/desktop/macos_security_tests 3/3 (only matching
enforced events fail incl. malware/audit/exhaustion table,
gatekeeper actionable-evidence classification, exhaustion
and unavailable-history warnings with remedies),
doctor/desktop/windows_security_tests 5/5 (unavailable
reader warns not clean, every channel audit vs block,
defender detection vs remediation, only trusted Codex
executables reported, evidence bounded/redacted/classified
with exact rendered detail).  Cumulative pinned: 387 of
447; remaining 60 stay assertion-transcribed only.  Lion
classes: A pure classification/parsing semantics, B mock-IO
at the codesign/open/wevtutil process seams with real
filesystem app-bundle fixtures; C platform blocked in
cluster, not fake-pinned: windows_dev_drive 1 (real
DeviceIoControl volume flags), pid_tracker 3, arg0 windows
4, main windows-update 1.  Missing production surface
added: codex_cli_desktop_platform_security (bundle
discovery + plist identifier, codesign requirement/verify
and launch gating, form-urlencoding deep link, verbatim
display path, hdiutil mount parse, gatekeeper/XProtect
evidence classification + enforcement check, Defender/
AppLocker/CodeIntegrity channel table, event XML parsing,
trusted-target classification, bounded redacted classify,
unavailable-reader collect; default runners spawn the real
platform tools with bounded capture, spawn failure never
classifies clean or launches unverified).  No production
deviation found in existing surface (it was absent, not
wrong); fail-open sweep clean.  selftest 3,295 checks, 0
failures (dune -j 2, isolated build dir + TMPDIR under
~/workspace/.tmp-cache/ut9-cli).  ococ overlap: none
found.  New-write share: 100%.

## Unit-test surface expansion round 10: exec thread/jsonl + doctor residual (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 387; remaining was 60.  This round pins
+18 executably in codex_cli_unit_exec_doctor_residual_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): exec lib_tests 8 (resume lookup
provider filter, manual/auto review policy in start params,
resume params only explicit approval overrides, named and
legacy permissions preserve managed fallbacks -- downgraded
danger selector transmitted verbatim and never+danger hard
error, history/persistence matching, hook-trust bypass in
start+resume config, legacy sandbox when no active
profile), jsonl raw_events 1 (typed items replace pending
raw calls without duplication, search/local-shell call-id
scoping, async message id reuse, pending calls flush as
started in invocation order at turn end, code-mode exec
starts immediately), doctor filesystem_paths attribution
3 (managed-profile inheritance with managed-shadow
non-attribution and exact human-report snapshot,
home-relative subtree, scalar grant excludes stale scoped
origins), doctor sandbox Windows setup-report 3 (refresh
failure after complete setup fails with measured code,
oversized report warns larger-than-64-KiB, malformed report
warns unreadable; clean complete setup and locked account
differentials), doctor updates 3 (version HTTP probe over
a real localhost socket: valid/redirect decode, invalid/
503/407/timeout/oversized rejected with exact wording;
macOS appcast persisted production feed with absent/
disabled fallback; staged builds require a newer matching
extracted bundle, foreign/invalid/symlinked ignored).
Cumulative pinned: 405 of 447; remaining 42 stay
assertion-transcribed only.  Lion classes: A pure
semantics, B mock-IO at classified config/origin/account
seams with real filesystem fixtures and a real socket.
Blocked in cluster, not fake-pinned: exec tracing pair 2
(otel subscriber), filesystem_paths blocked_probe_fixture
1 (ignored subprocess fixture by upstream design); the
other 39 remain in their registered clusters
(debug_sandbox 11, mcp 7, login 5, main 5, platform 9,
logs_client 2, daemon 1).  Missing production surface
added: codex_cli_exec_jsonl_collector (raw/typed
reconciliation state machine), codex_cli_doctor_residual_
checks (fs source attribution walk, Windows sandbox check
arm with bounded setup-report reading and account verdicts,
version http_get_json transport, macOS appcast URL, staged
bundle scan), resolve_permission_config + managed-downgrade
validation in codex_cli_exec_thread_resolution.  No
production deviation found in existing surface (it was
absent, not wrong); fail-open sweep clean.  One first-run
probe failure was probe-side (fixture path replaced after
render instead of in details before render, as upstream),
fixed without loosening assertions.  selftest 3,313
checks, 0 failures (dune -j 2, isolated build dir + TMPDIR
under ~/workspace/.tmp-cache/ut10-cli).  ococ overlap:
none found.  New-write share: 100%.

## Unit-test surface expansion round 11: debug_sandbox config + cloud bootstrap (2026-12-26)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 405; remaining was 42.  This round pins
+11 executably in codex_cli_unit_debug_sandbox_probes
(resident in selftest, negative neighbours + parameter
differentials pinned): debug_sandbox.rs 9/9 (active
permission profiles honored over legacy reference,
config-profile loader overrides, explicit legacy
sandbox_mode, legacy default read-only with ambient
sandbox_mode not inherited, explicit built-in :workspace
entries preserved, explicit cloud-managed profile with
network enabled and requirements verbatim, cloud profile
ignored by default under Ignore, explicit named profile,
explicit cwd), debug_sandbox/cloud_config_tests 2/2
(managed profile fetched only when local application
network policy allows the backend: denied phase errors
with the exact destination-denied message and zero
requests reach the real localhost server, allowed phase
fetches over a real socket with bearer + account headers,
applies the profile and writes the bundle cache with
identity + requirements; sandbox state skips cloud
bootstrap without resolving CODEX_HOME).  Cumulative
pinned: 416 of 447; remaining 31 stay assertion-
transcribed only.  Lion classes: B mock-IO at classified
config seams with real filesystem fixtures (config.toml,
profile config, requirements.toml, auth.json, bundle
cache) and a real socket; A pure policy resolution.
Registered discrepancy: the remaining cluster sizes
(mcp 7, login 5, main 5, platform 9, logs_client 2,
daemon 1, exec tracing 2, blocked_probe_fixture 1) sum
to 32, one over 447 - 416; the round-10 enumeration
already summed one over its remainder, so one cluster
is over-counted by 1 -- flagged for re-census, not
silently adjusted.  Missing production surface added:
codex_cli_debug_sandbox_config (TOML reader for the
config surface, named/built-in profile resolution with
extends chains, legacy projection, two-pass legacy
read-only pin, managed requirements apply/ignore,
application-network destination verdicts, cloud bundle
bootstrap gate + real HTTP fetch + cache write; HTTPS
bundle fetch classifies as a load error until the
provider-track TLS client is wired, never plaintext
downgrade).  No production deviation found in existing
surface (it was absent, not wrong); fail-open sweep
clean: unknown profile, extends cycle and malformed
TOML are hard errors, denial precedes any connection.
selftest 3,325 checks, 0 failures (dune -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/ut11-cli).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 12: managed network + login storage + logs + updater + daemon (2026-12-27)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 416; remaining was 31.  Re-census of the
round-11 cluster enumeration: it summed to 32 because
main windows-update was counted in both the main cluster
(5) and the platform cluster (9); unique remainder 31 =
mcp 7, login 5, main 5, platform arg0/pid/dev-drive 8,
logs_client 2, daemon 1, exec tracing 2,
blocked_probe_fixture 1.  This round pins +20 executably
in codex_cli_unit_managed_network_probes (resident in
selftest, negative neighbours + parameter differentials
pinned): mcp_cmd 7/7 remaining (application-network add
denies initial OAuth discovery before connect yet saves
the server, add discovers over a real HTTP server when
policy disabled, login denies even an identity-allowed
server, loader denies unlisted before connect while
allowing listed, loader allows listed HTTPS to connect
at TCP level with non-policy TLS failure, loader rejects
malformed managed policy naming requirements.toml,
unrelated add/remove edits leave admin-helper grants in
the system config and never materialize them into the
user file), login 5/5 remaining (logout rejects an
in-progress first login with WouldBlock, logout respects
local network policy with zero connections, clears
existing auth before login, default filter records the
sanitized storage fallback snapshot exact with no key or
home path, storage error displays context and cause
exact), main updater_http_client_factory 3/3 (respect
system proxy differential, config errors propagate
verbatim, application requirements enforced allow/deny/
unlisted), logs_client 2/2 remaining (direct db skips
invalid codex-home config while home resolution errors
on it, non-UTF8 db path preserved byte-exact), exec
tracing 2/2 (default stderr filter suppresses otel
self-diagnostics while real errors and mcp warn pass,
root span parented from W3C trace context with malformed
header rejected), daemon package_update 1/1 (pnpm runs
outside the project, pinned release and disabled
automatic updates skip with diagnostics, excluded shells
skip even broken daemon settings with exact reasons,
invalid config fails after CLI update succeeded with
daemon recovery wording).  Cumulative pinned: 436 of
447; remaining 11 stay assertion-transcribed only.
Lion classes: B mock-IO at classified config/auth seams
with real filesystem fixtures, real localhost sockets
(denial-before-connect proven by would-block accept), a
real HTTP discovery server and a real package-manager
child; A pure policy/filter/trace-context semantics.
Blocked in cluster, not fake-pinned, needs stated:
platform 8 (arg0 windows batch alias 2 + janitor windows
removal/open-lock 2 need a Windows host, pid_tracker
list/tracker 3 need macOS kqueue/proc_listchildpids,
windows_dev_drive 1 needs real DeviceIoControl volume
flags), main 2 (windows update command resolution needs
Windows PATHEXT/batch-shim semantics, interactive TUI
future size is D-class implementation detail),
blocked_probe_fixture 1 (ignored subprocess fixture by
upstream design; the bounded-probe timeout case it
serves is already pinned).  Skip count: 11 registered
blocked/D, zero silent skips.  Missing production
surface added: codex_cli_managed_network (config load
with exact application-network domain validation, http
client factory + destination policy with real sockets,
mcp add/remove/login, login storage with secrets-file
fallback diagnostics, config-server logout reservation
+ policy gate, logs direct-db resolution, exec log
filter + root span parenting, package update outside
project).  Deviation found and fixed (fail-open):
application_network_allows treated a bare
[application.network] header (no enabled key) as
disabled/allow-all; upstream defaults enabled=true when
the section is present, so unlisted destinations were
silently permitted -- now denied, domains-only sections
likewise, and malformed domains are a load error in the
cloud bootstrap too, never unrestricted.  selftest
3,345 checks, 0 failures (dune -j 2, isolated build dir
+ TMPDIR under ~/workspace/.tmp-cache/ut12-cli).  ococ
overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 13: platform residual (2026-12-27)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 436; remaining was 11, all registered
platform/D-class in round 12.  Reclassification under lion
classes: 9 of the 11 have a semantic core that runs for real
on this host, so this round pins +9 executably in
codex_cli_unit_platform_residual_probes (resident in
selftest, negative neighbours pinned): arg0 windows batch
alias 2/2 (unicode profile path reaches the executable via
%~dp0-relative addressing with an ASCII-only batch body,
cross-volume falls back to the absolute path verbatim),
janitor windows arms 2/2 (removal error keeps the blocked
helper, removes the stale dir, surfaces the error; open-lock
sharing violation skips the initializing dir without error
and a later cleanup removes it; access-denied errors and
keeps, missing/would-block locks skip), pid_tracker 3/3
remaining (list_child_pids includes a real spawned child,
tracker collects spawned children and bash subshell
descendants over the real /proc ppid graph, non-positive
roots rejected, unrelated pids not collected), doctor
windows_dev_drive 1/1 (system-volume flags carry no
DEV_VOLUME via fixed-drive query and via
ERROR_INVALID_PARAMETER, non-fixed drives are flags 0,
unknown/no-root volumes are NotFound inspection errors, all
check verdicts exact), main windows update resolution 1/1
(relative PATH entries never resolve a cwd decoy for
npm.cmd/pnpm.cmd/bun.exe, relative-only PATH gives the exact
manual-update error, PATHEXT order pinned).  Cumulative
pinned: 445 of 447; remaining 2 stay assertion-transcribed
only.  Lion classes: A pure path/classification semantics,
B mock-IO at the classified platform seams (share_mode(0)
open, held-helper removal failure, DeviceIoControl outcome)
with real filesystem fixtures, real PATH dirs and real
spawned processes.  Blocked/D in cluster, not fake-pinned,
needs stated: main interactive_tui_future_stays_bounded 1
(D-class Rust future size, no OCaml counterpart), doctor
blocked_probe_fixture 1 (ignored subprocess fixture by
upstream design; the bounded-probe timeout case it serves is
already pinned).  Skip count: 2 registered blocked/D, zero
silent skips.  Native-arm residual stated, not hidden:
cmd.exe batch execution, share_mode(0) open,
DeviceIoControl/GetVolumePathNameW, kqueue/
proc_listchildpids and PATHEXT batch-shim execution still
need a Windows/macOS host to verify the platform arm itself.
Missing production surface added: windows_batch_executable_
path + batch body in codex_arg0, janitor cleanup core with
windows arm classification, resolve_windows_update_command_
from_path in codex_cli_effect_decisions, list_child_pids +
pid_tracker (Linux /proc collector arm) in
codex_cli_debug_sandbox_launch, codex_cli_doctor_windows_
dev_drive (volume-flag classification + check verdicts).
Deviations found and fixed (fail-open first):
windows_update_path_entries accepted any PATH entry
containing a later colon-backslash segment (e.g. a relative
entry smuggling one) as absolute, letting a relative decoy
reach the updater -- now drive-rooted/UNC/rooted only,
drive-relative rejected; janitor_cleanup swallowed every
read_dir error as Ok (upstream propagates non-NotFound) and
followed symlinked dirs (upstream DirEntry::file_type does
not) -- both fixed in the shared cleanup core; the batch
alias could only embed the absolute executable path, the
unicode-mangling shape the upstream test guards against.
selftest 3,354 checks, 0 failures (dune -j 2, isolated build
dir + TMPDIR under ~/workspace/.tmp-cache/ut13-cli).  ococ
overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 14: tail residual (2026-12-27)

Denominator 447 (cli/src 357, exec/src 76, arg0/src 14).
Pinned before: 445; remaining was 2.  Both have a semantic
core that runs for real on this host, so this round pins +2
executably in codex_cli_unit_tail_residual_probes (resident
in selftest, negative neighbours pinned): doctor
blocked_probe_fixture 1/1 (only the exact upstream harness
argv --ignored --exact
doctor::filesystem_paths::tests::blocked_probe_fixture
enters the 30s fixture sleep, fail-closed against missing
flags, wrong name and extra args; the probe re-invokes this
selftest executable as current_exe through the production
fs_probe_command at the upstream 150ms budget and pins
Fs_timed_out with elapsed in [100ms, 5s), so the sleep is
really entered and really cut short by the probe kill, and
a non-fixture invocation of the same executable resolves
promptly), main interactive_tui_future_stays_bounded 1/1
(captured launch state -- default TuiCli, remote None,
remote_auth_token_env None, default Arg0DispatchPaths --
stays under the upstream 64 * 1024 bound measured as
reachable heap bytes of the production
interactive_tui_launch_state in codex_cli_dispatch; an
ordinary populated neighbour stays bounded and a prompt
larger than the whole bound trips it, so the guard is not
vacuous).  Cumulative pinned: 447 of 447; remaining 0.
Lion classes: B real-process mock-IO at the classified
fixture seam, A pure captured-state bound.  D residual
stated, not hidden: Rust future layout / dispatcher stack
frame size itself has no OCaml counterpart; what is pinned
is the captured-state bound the upstream test guards.
Skip count: 0, zero silent skips.  Missing production
surface added: interactive_tui_launch_state + bound +
reachable-size measurement in codex_cli_dispatch,
Tui_options re-export in codex_cli_parse; the fixture entry
is test-surface only, mirroring upstream.  Deviations
found: none new (fail-open neighbours above all pass).
selftest 3,356 checks, 0 failures (dune -j 2, isolated
build dir + TMPDIR under ~/workspace/.tmp-cache/ut14-cli).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 15: adjacent utils/cli series (2026-12-27)

Cli denominator 447 re-verified closed: 447/447 pinned,
remaining 0, skip 0 (round 14; D-class Rust future layout
and native Windows/macOS arms stated there, not hidden).
This round opens the adjacent series the 447 never counted:
utils/cli unit tests (flattened into the cli spec, previously
only assertion-transcribed in the adjacent registry).
Adjacent denominator 28, separate caliber, never mixed with
the 447 and no cross-track sum: config_override 10,
format_env_display 4, override_usage_tests 4,
resume_command 7, sandbox_mode_cli_arg 1,
shared_options_tests 2.  Pinned before: 0 executable.
This round pins +28 executably in
codex_cli_unit_utils_cli_probes (resident in selftest,
negative neighbours + parameter differentials pinned):
legacy labels masked/deduplicated with no dynamic name
leaking, malformed override does not hide unknown field,
guardian positions in frozen order, TOML scalar/bool/
unquoted-string/array/inline-table, landlock canonicalised,
root overrides prepended in precedence order, env display
dash/sorted-masked, override-usage launch counts with
dynamic names redacted and analytics opt-out suppressing
every counter, alias coalescing to one canonical field,
tui migration/model hints exact, resume command/hint
name-over-id, id format, none, dash/space/quote quoting,
picker hint, direct-id hint, hint requires id, sandbox
cli-arg to protocol mode mapping with unknown spellings
rejected fail-closed, worktree inheritance and subcommand
override never clearing the choice.  Cumulative adjacent
pinned: 28 of 28; remaining 0.  Lion classes: A pure
semantics throughout; B/C/D none in cluster.  Skip count:
0, zero silent skips.  Registered upstream body/test
divergence (body wins, lion): format_env_display
formats_env_vars_with_dollar_prefix and
combines_env_pairs_and_vars expect a redacted form (and
drop PATH) the upstream body at 52baeae does not produce;
both cases pin body semantics (every var masked NAME=*****)
and assert the stale expectation differs, executable-
visible, never loosened.  Deviation found and fixed
(fail-open class): parse_overrides never named guardian
positional arrays -- only legacy_keys did, top level only --
so a housekeeper positional override reached consumers as
a bare array that inserted fields could reinterpret, the
exact failure upstream naming guards.  entries() now runs
name_guardian_positions for both arms: validating names
every level, non-validating keeps guardianv3/reviewer
positional and names the nested housekeeper, nested tables
recurse along the upstream profiles/features/guardianv3/
housekeeper/reviewer path table, too-many-positions errors
in the naming arm instead of truncating.  Missing surface
added: sandbox_mode_cli_arg_to_protocol.  selftest 3,384
checks, 0 failures (dune -j 2, isolated build dir + TMPDIR
under ~/workspace/.tmp-cache/ut15-cli; first run had one
pre-existing pid_tracker bash-subshell race failure under
8-track load, rerun green, unrelated to this change).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 16: flag differential / negative probes (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining 0,
round 14) and adjacent utils/cli 28/28 closed (round 15),
separate calibers, never mixed, no cross-track sum.  This
round is a parameter-differential / negative-probe cluster
over the typed flag surface, +29 cases resident in
codex_cli_unit_flag_differential_probes (selftest): -s forms
(short/long/attached/equals agree, value decides), invalid
sandbox/approval values fail closed exit 2 (read_only,
Read-Only, untrusted, always, NEVER; empty separate value is
the oracle-probed missing-value error), missing values,
same-level repeats cannot-be-used-multiple-times vs
cross-boundary later-level-wins, -a forms and conflicts with
--yolo/--approve-for-me both orders (-a + -s parses), -a
absent on exec / present on resume+fork / root -a bridges
into exec typed view, root/exec sandbox trio bridging matrix,
-c forms, repeat order root and root-before-child across
exec (collect_config_overrides), verbatim =/empty values,
-c vs -s occurrence order preserved, malformed override
rejected by the override parser, unknown long/short/bundled
flags exit 2 with usage, did-you-mean near-miss only (far
miss gets the pass-as-value tip, no similar-argument tip),
-- separator prompts, retired cloud/cloud-tasks/apply/a
each unrecognized-subcommand exit 2 (after root flags and
before --help too; as option value / exec prompt / after --
they parse), unknown word is root prompt vs unknown mcp
subcommand errors, help/version exit 0 vs error exit 2 vs
parsed exit 0, help/version precedence follows argv order
against an unknown flag, anyhow presentation stderr-only
exit 1 vs payload stdout exit 0, doctor fail report stdout
exit 1 / warning exit 0.  Lion classes: A pure
parse/classification semantics; B/C/D none in cluster.
Skip count: 0, zero silent skips.  Deviations found and
fixed (fail-open first): (1) root --yolo survived an
explicit exec -s read-only in the typed view, so the bypass
would silently widen a read-only exec -- normalize now
prefix-parses argv to the exec token and discards the whole
root trio when the exec side selects any trio member
(inherit_exec_root_options), keeping the two oracle-pinned
exceptions (root auto + exec sandbox expands to the
approval preset; bypass + auto discards auto); root sandbox
likewise no longer survives exec --yolo/--approve-for-me.
(2) --approvals-reviewer combined with --approve-for-me
(root or exec scope) parsed cleanly; config_override_args
try_parse_from supplied() check now fires in parse as clap
ArgumentConflict exit 2 with the upstream wording (the two
transcription probes that modelled it as startup exit 1 now
pin the root-entry exit 2; apply_launch_flags anyhow arm
remains the standalone codex-exec entry).  selftest 3,413
checks, 0 failures (dune -j 2, isolated build dir + TMPDIR
under ~/workspace/.tmp-cache/ut16-cli; OCaml toolchain
disappeared once mid-round and was restored from cache by a
sibling track).  ococ overlap: none found.  New-write
share: 100%.

## Unit-test surface expansion round 17: utils/cli zero-test depth (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining 0,
round 14) and adjacent utils/cli unit tests 28/28 closed
(round 15), separate calibers, never mixed, no cross-track
sum.  This round depth-probes the utils/cli production files
carrying zero upstream unit tests, never in either
denominator: terminal_text.rs, cloud_options.rs,
conversation_flag.rs, server_startup.rs.  +25 cases resident
in codex_cli_unit_utils_cli_depth_probes (selftest), negative
neighbours and parameter differentials pinned: sanitize CSI
private params/final-byte range @..~/DEL-not-final/
unterminated-drops-rest/final-search-crosses-controls, C1
CSI, OSC 8 BEL/ST/C1-ST/C1-introducer/visible-URL-kept/
unterminated-and-at-exact-end, non-OSC8 escapes dropping
only the control char (title OSC and DCS payloads stay
visible, upstream 1:1), controls vs tab/newline, multibyte
and continuation-byte preservation, both occx sanitize
copies agreeing case by case; cloud validate allowlist
exact keys vs one-character neighbours (tui bare, tui2.,
TUI., model., features.tui_multi_backend.enabled), first
rejected named, saved-settings resume scope, env trim,
root/exec cloud inherit merging with exec env winning;
conversation flag warn-only-when-legacy-used, None value
warns but pushes nothing, append order, frozen key/usage
table; server startup apply warnings in options() order
with duplicate/spaced/no-= /near-miss raw entries,
local-dev guidance and credential-store differential,
warn_about_server_options path/catalog wording.  Lion
classes: A pure semantics throughout; invalid UTF-8 input
is outside the upstream &str domain (D), pinned only for
copy agreement and ASCII never being swallowed.  Skip
count: 0, zero silent skips.  Deviations found and fixed
(fail-open first): (1) cloud validate scanned raw override
strings, so a malformed override (missing = / empty key)
was silently skipped by the cloud guard instead of
erroring out of parse_overrides as upstream, and
use_legacy_landlock was rejected under its raw name
instead of the canonicalised features.use_legacy_landlock;
the guard now consumes parse_overrides keys/errors in
upstream validate order (local options, env, parse,
saved-settings, allowlist).  (2) toml_render used OCaml %S,
escaping every UTF-8 byte as a decimal escape TOML cannot
parse, so a conversation-flag string value with non-ASCII
rendered unparseable; now TOML basic-string escaping with
non-ASCII readable, float 1.0/inf rendered TOML-style.
(3) startup_path_decision passed any ~-prefixed path
through; upstream Path::starts_with("~") is component-wise,
so ~user/... absolutizes.  (4) the two sanitize copies
diverged on invalid UTF-8 (utils decoder swallowed ASCII
after a bogus lead byte, exec byte scanner kept raw C1
bytes); both now run the same UTF-8-unit algorithm with
continuation validation.  Two probe expectations were
corrected against upstream semantics during the round (raw
0x9B is the CSI introducer and eats the final byte;
non-cloud malformed overrides error via the config-parse
channel with a different prefix) -- assertions were
sharpened, never loosened.  selftest 3,438 checks, 0
failures (dune -j 2, isolated build dir + TMPDIR under
~/workspace/.tmp-cache/ut17-cli).  ococ overlap: none
found.  New-write share: 100%.

## Unit-test surface expansion round 18: websocket-auth adjacent series (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining 0,
round 14) and adjacent utils/cli 28/28 closed (round 15),
separate calibers, never mixed, no cross-track sum.  This
round opens the next adjacent series the 447 never counted:
websocket-auth unit tests (auth_tests.rs, flattened into the
cli spec, previously only assertion-transcribed).
Adjacent denominator 14, separate caliber.  Pinned before: 0
executable.  This round pins +14 executably plus one
policy-file seam case in codex_cli_unit_websocket_auth_probes
(resident in selftest, negative neighbours pinned):
unauthenticated non-loopback detection (127/8, ::1, LAN,
malformed and v4-mapped addresses), capability-token source
requirement/mutual-exclusion/malformed-hash with uppercase
and whitespace-padded hex neighbours, hash policy authorizes
matching bearer only (scheme case, missing/empty/wrong
scheme fail closed), mode-specific flags require --ws-auth
(each flag alone, cross-mode both directions, relative token
path), signed-bearer default skew 30 with trimmed optional
claims, JWT tampering/wrong-secret/segment-count/padding
rejection, valid token with iss/aud and exp-at-skew boundary,
multiple audiences with wrong-typed aud rejection, alg none/
HS384/missing/lowercase rejection even when HMAC-valid,
missing/string/float/duplicate exp rejection, nbf skew
boundary, short-secret rejection at 31 vs 32 bytes, and
policy_from_settings over real secret files (trimmed token
file authorizes, signed secret file verifies, short/empty/
missing/non-UTF8 files fail closed).  The probe signing
helper is independent and anchored by the RFC 7515 A.1 HS256
vector.  Cumulative adjacent pinned: 14 of 14; remaining 0.
Lion classes: A pure semantics; B real filesystem fixtures
at the policy seam; C/D none.  Skip count: 0.
Deviation found and fixed (fail-open class): signed-bearer
authorization had only a classified jwt_claims_of_token
callback and a decode plan -- no real HS256 verification
existed in this partition, so a wired caller could accept
claims without signature/alg checking.  Production now
carries decode_jwt_claims (base64url-no-pad canonical,
alg exactly HS256, constant-time HMAC-SHA256, serde-shaped
claims: exp required i64, duplicate known fields and
wrong-typed nbf/iss/aud rejected), verify_signed_bearer_
token with saturating i64 skew arithmetic,
authorize_upgrade_real, and ws_policy_from_settings reading
trimmed secret files once (invalid UTF-8 is a read error,
matching read_to_string); is_loopback_ip tightened from a
127. prefix to a parsed 127/8 + ::1 check so malformed
addresses no longer count as loopback.  selftest 3,453
checks, 0 failures (dune -j 2, isolated build dir + TMPDIR
under ~/workspace/.tmp-cache/ut18-cli).  ococ overlap: none
found.  New-write share: 100%.

## Unit-test surface expansion round 19: execpolicy adjacent series, amend + migration (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining 0,
round 14), adjacent utils/cli 28/28 (round 15) and
websocket-auth 14/14 (round 18), separate calibers, never
mixed, no cross-track sum.  This round opens the next
adjacent series the 447 never counted: execpolicy unit
tests (flattened into the cli spec, previously only
assertion-transcribed).  Adjacent denominator 38 (amend.rs
6, sandbox_migration_tests.rs 1, tests/basic.rs 31).
Pinned before: 0 executable.  This round pins +8
executably in codex_cli_unit_execpolicy_amend_migration_
probes (resident in selftest, 19 cases, negative
neighbours pinned): the six amend cases (creates
directories, no duplicate newline, inserts missing
newline, network rule host lowercased, prefix+network,
wildcard host rejected with the exact error and no
directory created), the migration case (banned allow
rules removed once, marker v1, post-migration rule kept),
and basic.rs append_allow_prefix_rule_dedupes_existing_
rule.  Neighbours: empty prefix rejected before any
filesystem touch, serde_json token escaping (quote,
backslash, newline, backspace, formfeed, other control,
non-ASCII readable), CRLF dedupe, non-UTF8 policy fails
closed unchanged, parent shapes (root MissingParent, bare
filename parent "" create_dir failure, missing grandparent
single-level create_dir failure, parent-as-file open
ENOTDIR), advisory lock held by a child process delays
append until release, normalize host differential table
(bracketed IPv6 with/without port, numeric port dropped,
non-numeric port and empty candidate kept verbatim,
trailing dots, Unicode trim/whitespace, scheme/path/query/
fragment, bad bracket/suffix, empty, wildcard), network
guard order host then justification then decision
(forbidden serialises deny, prompt-user rejected, protocol
strings), strip strictness (JSON unicode escapes and
in-pattern spacing count; trailing space, spaced decision,
trailing comma, single quotes, missing comma, lone
surrogate and extra justification argument all kept; CRLF
and final-line banned removed; banned list case-folded),
migration missing policy/home creates marker, unchanged
policy not rewritten (mtime preserved), non-UTF8 policy
errors with no marker, pre-existing marker directory
gates everything, home-as-file ENOTDIR from try_exists
before touching the policy.  Cumulative adjacent pinned:
8 of 38; remaining 30 (basic.rs parser/engine cases).
Lion classes: A pure host/line semantics; B real
filesystem append/lock/migration; C/D none.  Skip count:
0.  Registered seam difference: advisory locking uses
Unix.lockf (POSIX fcntl) where upstream File::lock is
flock; cross-process exclusion is pinned, same-process
second-fd exclusion is not.
Deviations found and fixed (fail-open first):
(1) normalize_network_rule_host was a simplified
lowercase/trim/trailing-dot stub that accepted wildcard,
scheme, path and whitespace hosts -- a wildcard network
allow rule would have been written verbatim.  It now
implements upstream rule.rs 1:1 with the invalid-rule
error prefix amend wraps.  (2) No real filesystem bodies
existed: append and migration were plans/decisions only.
Production now carries blocking_append_allow_prefix_rule,
blocking_append_network_rule (parent required, single-
level create_dir tolerating AlreadyExists, locked
read/dedupe/newline-separation/append, non-UTF8 read
fails closed) and prefix_rule_migration (marker gate,
missing/unchanged policy untouched, re-read strip with
truncate, create_dir_all home, temp-file + hard-link
persist_noclobber marker).  (3) parse_json_string_list
split on commas without unescaping, so a banned rule
spelled with JSON escapes survived migration and invalid
JSON shapes could match; it is now a strict serde
Vec<String> parser (escapes, surrogate pairs, control
and trailing-comma rejection).  (4) append dedupe split
on newline keeping CR, missing CRLF duplicates; it now
uses Rust lines semantics.  (5) json_escape rendered
backspace/formfeed as unicode escapes instead of serde
\b/\f.  selftest 3,472 checks, 0 failures (dune
-j 2, isolated build dir + TMPDIR=~/workspace/.tmp-cache/
cli-ut19).  ococ overlap: none found.  New-write share:
100%.

## Unit-test surface expansion round 20: execpolicy basic parser/engine (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining 0,
round 14), adjacent utils/cli 28/28 (round 15),
websocket-auth 14/14 (round 18) and execpolicy 8/38
(round 19), separate calibers, never mixed, no cross-track
sum.  This round pins the remaining 30 execpolicy
tests/basic.rs parser/engine cases executably in
codex_cli_unit_execpolicy_policy_probes (resident in
selftest, 49 cases with negative neighbours and parameter
differentials): network domain compilation with later-rule
override and prompt ignored, wildcard rejection, basic
match, justification on forbidden/allow and empty
rejection, add_prefix_rule extension and empty rejection,
multiple policy files, first-token alias expansion vs tail
aliases not cartesian-expanded, match/not_match example
enforcement (list and shlex string forms), strictest
decision across matches and across commands, heuristics
fallback, host_executable parsing/dedupe, non-absolute /
separator-name / wrong-basename rejection, last definition
wins, basename resolution when allowed, managed basename
restrictions preserved under absolute amendments
(canonical and exact-denial arms), examples honouring host
resolution, canonical resolution using only relevant
declarations, empty allowlist, path-not-in-allowlist,
fallback without mapping, exact match not overridden, and
canonical matching per token (case folding expansion,
long-s, composed/decomposed accents, U+0345 reorder,
fullwidth non-match).  Neighbours: invalid
decision/protocol/pattern/example shapes fail closed with
upstream wording and type names, example-validation errors
carry source location with not_match checked before match,
validation is per-file rules over accumulated host
declarations, Unicode-whitespace justification rejected,
dot host names rejected, host paths lexically normalized
before dedupe, resolve/canonical/decision parameters flip
outcomes, relative program host fallback absolutizes,
unknown globals/assignments/juxtaposed calls/duplicate or
unknown keywords fail closed while positional args,
comments and semicolons parse, allowed-prefix rendering,
merge overlay, fingerprint order independence,
add_network_rule validation, canonical folding neighbours
(ligature, Kelvin, dotted capital I, Hangul jamo), managed
network-denial and host-map preservation.  Cumulative
adjacent pinned: 38 of 38; remaining 0.  Lion class A pure
semantics throughout; B/C/D none in cluster.  Skip count:
0, zero silent skips.  Registered residuals, not hidden:
general Starlark programs beyond the three policy globals
(assignments, control flow, other builtins, f-string
interpolation) are rejected fail-closed instead of
evaluated under upstream standard globals; Windows
executable lookup folding is a cfg arm not executable on
Linux; canonical tables carry Unicode 15.0 data, so
codepoints assigned later fold/decompose as identity.
Deviations found and fixed (fail-open first): (1) no
policy engine existed in this partition -- matched rules
were classified integrator inputs, so a wired caller had
no prefix matching, host resolution, example validation
or managed-preservation logic at all.  Production now
carries codex_cli_execpolicy_policy (PolicyParser over the
three globals with upstream validation order and error
wording, first-token alias expansion, exact-before-host
resolution, canonical NFD/full-fold/NFD matching with
tabled decomposition/folding/combining-class data,
compiled network domains, merge overlay, fingerprint and
preserves_managed_requirements incl. can_weaken_fallback)
plus codex_cli_execpolicy_canonical_tables.  (2)
validate_justification trimmed ASCII only, so a
Unicode-whitespace-only justification passed; now Unicode
trim like upstream.  (3) validate_host_executable_name
accepted "." and ".." as bare names; now rejected per
Path components/file_name semantics.  selftest 3,521
checks, 0 failures (dune -j 2, isolated build dir
_build-ut20-cli + TMPDIR=~/workspace/.tmp-cache/ut20-cli;
first run had the known pid_tracker bash-subshell race
under 8-track load, rerun green, unrelated).  ococ
overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 21: exec-server-cli config + args (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining
0, round 14), adjacent utils/cli 28/28 (round 15),
websocket-auth 14/14 (round 18) and execpolicy 38/38
(rounds 19-20), separate calibers, never mixed, no
cross-track sum.  This round opens the next adjacent
series the 447 never counted: exec-server-cli unit tests
(flattened into the cli spec, previously only assertion-
transcribed).  Adjacent denominator 38 (config_tests.rs
9, exec_server_args_tests.rs 11, exec_server_auth_tests.rs
12, exec_server_credential_tests.rs 5,
exec_server_telemetry_tests.rs 1).  Pinned before: 0
executable.  This round pins +20 executably in
codex_cli_unit_exec_server_config_args_probes (resident in
selftest, 109 cases with negative neighbours): reconcile
ignores trusted project settings (startup vs executor
plugins value, cli override wins both), runtime setup
required for both assertion modes, waits for required
managed configuration, remote auth accepts api-key (and
ChatGPT modes incl. personal access token, rejects agent
identity/headers/bedrock), api-key host accepts HTTPS
OpenAI domains and HTTP loopback, rejects HTTP OpenAI
domain and suffix spoof with exact wording, stdin ChatGPT
account must match token claim, defaults preserve local
and noise modes, remote forwarder skips cloud config,
direct AWS options, executor credential options, missing/
conflicting remote options ErrorKind table, transport/AWS
options require registration arguments, sigv4 does not
enable AWS auth for noise, direct forwarding rejected,
forward parses shared remote options, standalone help
exact snapshot (width 80, env values hidden, trim-end),
inbound Noise requires registered Noise transport.
Neighbours: reconcile rebuild-failure/managed/plugins
gates, host case/userinfo-spoof/trailing-dot/WHATWG IPv4
loopback spellings/IPv6 loopback/invalid URL-port-IPv4
wording, stdin CRLF/no-claim unknown plan/empty/space/
two-segment/fourth-segment-ignored/non-string and
duplicate claims/account graphic checks, cloud-config
load matrix, direct-without-sigv4 and registration+
credential validate rechecks, clap global-before-forward
quirk (parent matcher does not satisfy forward requires),
standalone -c flatten, remote listen hostname/IPv6/stdio/
forward arms, socket-addr leading-zero/scope/range.
Cumulative adjacent pinned: 20 of 38; remaining 18
(auth 12, credential 5, telemetry 1).  Lion classes: A
pure parse/validate/host/JWT semantics; B reconcile
gates over classified config/runtime inputs (config load
and runtime setup bodies are other tracks'); C/D none.
Skip count: 0, zero silent skips.  Registered residuals,
not hidden: URL IDNA/UTS-46 mapping is not modelled, so
a Unicode host that upstream maps onto an OpenAI domain
is rejected here (fail-closed); IPv6 loopback spellings
are enumerated rather than fully canonicalised.
Deviations found and fixed (fail-open first): (1) no
validate_remote_transport / should_load_cloud_config /
chatgpt_auth_from_line / executor_plugin_config bodies
existed -- wording tables only, so a wired caller had no
sigv4/direct pairing, forward, remote-listen, cloud-
config, stdin account-match or reconcile gate at all;
production now carries them 1:1 in
codex_cli_websocket_tunnel_auth with the typed
exec_server_command view of parsed matches.  (2)
validate_api_key_remote_host took pre-classified
scheme/host only; the full-URL form now parses WHATWG
host shapes fail-closed (userinfo and suffix spoofs,
trailing-dot domains and non-OpenAI HTTPS hosts
rejected, loopback spellings accepted).  (3) No
standalone ExecServerCli spec existed (only the
`codex exec-server` arm); spec now carries
standalone_exec_server_command (flattened -c/--config +
command, version flag, forward bin path).  (4)
--concurrent-requests default 32 was missing from the
spec.  (5) registration-bearer help carried an extra
word vs upstream.  (6) clap render_help gained
hide_env_values (upstream snapshot mutation).  selftest
3,630 checks, 0 failures (dune -j 2, isolated build dir
_build-ut21-cli + TMPDIR=~/workspace/.tmp-cache/ut21-cli).
ococ overlap: none found.  New-write share: 100%.

## Unit-test surface expansion round 22: exec-server-cli auth + credential + telemetry (2026-12-27)

Cli denominator 447 re-verified closed (447/447, remaining
0, round 14), adjacent utils/cli 28/28 (round 15),
websocket-auth 14/14 (round 18), execpolicy 38/38
(rounds 19-20) and exec-server-cli config+args 20/38
(round 21), separate calibers, never mixed, no
cross-track sum.  This round pins the remaining 18
exec-server-cli adjacent unit tests executably in
codex_cli_unit_exec_server_auth_probes (resident in
selftest, 175 cases with negative neighbours and
parameter differentials): credential pipe waits for
initial / rotation replaces / EOF clears, malformed
rotations latch failure and clear the existing
credential (wrong env, expired, newline token,
malformed, empty line, oversized), EOF before a
complete frame never authenticates, expiry rechecked
per request, parser rejects unsupported schema without
exposing input; telemetry parent disconnect still stops
the executor after a signal-listener error; ChatGPT
executor follows disk rotation, rejects account switch
and recovers the original identity, does not reuse
credentials after logout, rejects incomplete/empty
bearer, rejects rotation with incomplete identity and
changed user/workspace/fedramp policy, rejects
same-owner agent identity, concurrent rotation checks
identity before refresh (PAT, PAT outage, agent,
kind-switch and ChatGPT modes, 32 callers, whoami once
per token, exactly one OAuth refresh, wrong-identity
file unchanged), refresh survives a cancelled caller
(proactive, recovery, logout, replacement and timeout
modes); SigV4 signs without changing payload/metadata
(GET, POST JSON, POST zstd), invalid signing request
is a permanent Build error, empty service rejected.
Neighbours: exact 16 KiB frame accepted vs +1 too
large, duplicate/missing/float/string-typed frame
fields, expiry boundary, graphic-token neighbours,
signal-ok graceful vs immediate-no-await vs run-error,
profile preference and blank-profile fallback with
trim/filter, signature differentials (body, region,
service, method, query value change it; query order
canonicalises), zstd frame magic/raw-block payload,
30s resolution-timeout default.  Cumulative adjacent
pinned: 38 of 38; remaining 0, exec-server-cli series
closed.  Lion classes: A pure identity/frame/signing
semantics; B real pipe/filesystem/thread fixtures with
injected whoami/OAuth/AWS-loader transport (mock IO
only); C/D none.  Skip count: 0, zero silent skips.
Registered residuals, not hidden: whoami/OAuth/AWS
credential-chain transports are injected callbacks
(default fails closed, no network in this partition);
the AuthManager subset is the auth.json file store
(keyring/env/external-auth and agent-identity record
validation stay with owning tracks); zstd preparation
emits a valid raw-block frame, byte shape differs from
a level-3 compressed frame; shutdown signals are
SIGINT/SIGTERM handlers vs tokio ctrl_c/terminate.
Deviations found and fixed (fail-open first): no real
bodies existed for any of the 18 -- credential frames,
telemetry shutdown, executor identity pinning and
SigV4 signing were wording/plan tables only, so a
wired caller had no frame validation or latched
failure, no identity check before refresh, no
unsettled-refresh quarantine, and no request signing
at all.  Production now carries
codex_cli_exec_server_auth_bodies (credential reader
thread with upstream validation order, shutdown race
with signal-arm disabling, reloading executor provider
with detached resolution/semaphore/headers_valid and
refresh persistence compare-and-swap on the
refresh-token generation, allowed-mode pinning before
PAT hydration, canonical-request SigV4 signing and
prepared-body preservation).  selftest 3,805 checks,
0 failures (dune -j 2, isolated build dir
_build-ut22-cli + TMPDIR=~/workspace/.tmp-cache/
ut22-cli).  ococ overlap: none found.  New-write
share: 100%.
