# T3 cli coverage (second pass, 2026-12-23)

Upstream baseline 52baeae. Scope: codex-rs/cli/src, exec/src,
arg0/src (97 .rs files: 69 non-test + 28 test files), plus the
flag-definition crates they flatten (utils/cli, websocket-auth,
exec-server-cli, tcp-tunnel, execpolicy, app-server startup args).

Legend: [x] surface transcribed (flags/types/wording/pure logic);
effectful bodies that need other tracks are STUBs registered in the
module headers and in the list at the bottom. Test files are covered
by codex_cli_selftest.ml cases for the same surface, not transcribed
line-by-line.

## Upstream module checklist

- [x] `codex-rs/arg0/src/janitor_tests.rs` (test) -> codex_arg0.ml
- [x] `codex-rs/arg0/src/lib.rs` (src) -> codex_arg0.ml
- [x] `codex-rs/arg0/src/linux_startup_env.rs` (src) -> codex_arg0.ml
- [x] `codex-rs/cli/src/app_cmd.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/app_server_proxy.rs` (src) -> codex_cli_spec.ml (flags) + codex_cli_logic.ml (wording/logic)
- [x] `codex-rs/cli/src/bin/logs_client.rs` (src) -> STUB: standalone bin, see below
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

## Remaining STUBs (registered, with upstream file)

1. Byte-exact clap_complete output for all five shells
   (cli/src/main.rs CompletionCommand); functional scripts generated
   for bash/elvish/fish/powershell/zsh. Blocked on upstream binary
   capture (OCCX-001).
2. clap ArgGroup / required_unless_present / num_args=3 semantics:
   mcp add transport group (cli/src/mcp_cmd.rs), tcp-tunnel
   environment_id/target (tcp-tunnel/src/lib.rs), plugin-mcp-launch-*
   num_args=3 (app-server/src/plugin_mcp_launch.rs), startup_mode
   group (app-server/src/startup_config.rs). Flags all present;
   group validation approximated by requires/conflicts.
3. Effectful subcommand bodies: login OAuth (cli/src/login.rs),
   mcp/plugin/marketplace config edits + fetch (mcp_cmd.rs,
   plugin_cmd.rs, marketplace_cmd.rs), daemon lifecycle
   (remote_control_cmd.rs, daemon_install.rs), doctor live probes
   (doctor.rs + doctor/*.rs), debug sandbox execution
   (debug_sandbox.rs), sandbox setup/uninstall provisioning
   (sandbox_setup.rs, sandbox_uninstall.rs), shared sandbox launcher
   process relay (shared_sandbox_launcher.rs), app-server proxy relay
   (app_server_proxy.rs), desktop app launch (app_cmd.rs,
   desktop_app/*, macOS/Windows only upstream), logs_client bin
   (cli/src/bin/logs_client.rs, standalone binary).
4. exec turn loop against app-server client (exec/src/lib.rs
   run_exec_session, exec/src/remote.rs, exec/src/worktree.rs
   fork_source) and arg0 helper-main execution + environ scrub
   (arg0/src/lib.rs, arg0/src/linux_startup_env.rs): decisions and
   wording transcribed, execution is integrator wiring.
5. exec_events raw-JSON fields: WebSearchItem.action,
   McpToolCallItem arguments/result (exec/src/exec_events.rs),
   pending protocol-track typed variants.

## Reuse (ococ)

- codex_clap.ml: did-you-mean technique after ococ lib/cli.ml,
  reimplemented as clap's Jaro-Winkler; help/completion generation
  after ococ lib/completions.ml static generation. No code carried
  verbatim (opencode names/semantics, lion criterion).
- New modules (arg0/exec_logic/doctor/cli_logic): no ococ counterpart
  without opencode semantics; fresh transcription, noted per header.
