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
- json_value parse errors carry byte offset but not serde_json's
  exact wording; completion byte-identity vs oracle remains the
  registered version-skew known diff (see above).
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
