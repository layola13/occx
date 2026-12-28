(* Cli upstream unit-test assertion semantics: main
   (cli/src/main.rs dispatch/parse/update/session guards; upstream 52baeae, 2026-12-24 completeness
   round).  124 cases, 250 assert macros.
   Row shape: codex_cli_unit_assertion_surface. *)

open Codex_cli_unit_assertion_surface

let main_assertion_cases =
  [
    (* cli/src/main.rs *)
    ua "cli/src/main.rs" "interactive_tui_future_stays_bounded" "sync"
      "-" "auth-fixture" "run_interactive_tui,parse_from,size_of_val" 1
      "holds(size < 64 * 1024) ;; literals: codex | interactive TUI future is {size} bytes";
    ua "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" "sync"
      "cfg(windows)" "fs-temp,fs,network/mock,platform" "current_dir,tempdir_in,tempdir,join_paths,resolve_windows_update_command_from_path" 2
      ("eq(resolved = trusted_dir.path().join(command)); eq(err.to_string() = format!( \"Could not find an absolute update command `{command}` on PAT"
       ^ "H. Please update manually: https: )) ;; idioms: expect_errx1, expect-okx11 ;; literals: current directory | relative decoy directory | trust"
       ^ "ed PATH directory | decoy directory should be relative to cwd | npm.cmd | pnpm.cmd | bun.exe | decoy");
    ua "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" "async"
      "-" "fs-temp,network/mock" "tempdir,updater_http_client_factory" 1
      ("eq(updater_http_client_factory(Ok(config)) .expect(\"updater configuration\") .outbound_proxy_\226\128\166 = codex_http_client::OutboundProxyPolicy::Resp"
       ^ "ectSystemProxy) ;; idioms: expect-okx3 ;; literals: temporary Codex home | features.respect_system_proxy | config should load | updater conf"
       ^ "iguration");
    ua "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" "sync"
      "-" "network/mock" "updater_http_client_factory" 1
      ("eq(updater_http_client_factory(Err(anyhow::anyhow!(\"invalid config\"))) .expect_err(\"invalid \226\128\166 = \"invalid config\") ;; idioms: expect_errx1 ;;"
       ^ " literals: invalid config | invalid configuration must prevent updates");
    ua "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" "async"
      "-" "fs-temp,fs,network/mock" "tempdir,without_managed_config_for_tests,updater_http_client_factory" 2
      ("eq(factory .network_policy() .acquire(&format!(\"https: .err() = Some(codex_http_client::NetworkPolicyDenied::Destination)); holds(factory .n"
       ^ "etwork_policy() .acquire( &\"https: .parse() .expect(\"URL\") ) .is_ok()) ;; idioms: is_okx1, expect-okx6 ;; literals: temporary Codex home | r"
       ^ "equirements.toml | \010[application.network]\010enabled = true\010[application.network.domains]\010 |  =  | \010 | write managed requirements | load manage"
       ^ "d configuration | updater configuration");
    ua "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" "sync"
      "-" "fs-temp" "tempdir,loader_overrides_for_profile_at_codex_home,resolve_profile_v2_config_path" 2
      ("eq(overrides.user_config_path = Some(resolve_profile_v2_config_path(codex_home.path(), &profile))); eq(overrides.user_config_profile = Some("
       ^ "profile)) ;; literals: work");
    ua "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" "sync"
      "-" "pure" "profile_v2_for_args" 1
      ("holds(profile_v2_for_args(&[\"codex\", \"--profile\", \"work\", \"features\", \"list\"]).is_err()) ;; idioms: is_errx1 ;; literals: codex | --profile "
       ^ "| work | features | list");
    ua "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" "sync"
      "-" "pure" "profile_v2_for_args" 4
      ("eq(profile_v2_for_args(&[\"codex\", \"--profile\", \"work\", \"resume\"]) .expect(\"resume supports p\226\128\166 = Some(\"work\")); eq(profile_v2_for_args(&[\"cod"
       ^ "ex\", \"--profile\", \"work\", \"debug\", \"prompt-input\"]) .expect(\"de\226\128\166 = Some(\"work\")); eq(profile_v2_for_args(&[\"codex\", \"--profile\", \"work\", \"mc"
       ^ "p\", \"list\"]) .expect(\"mcp supports\226\128\166 = Some(\"work\")); eq(profile_v2_for_args(&[\"codex\", \"--profile\", \"work\", \"sandbox\"]) .expect(\"sandbox sup"
       ^ "ports\226\128\166 = Some(\"work\")) ;; idioms: expect-okx4 ;; literals: codex | --profile | work | resume | resume supports profile-v2 | debug | prompt-i"
       ^ "nput | debug prompt-input supports profile-v2");
    ua "cli/src/main.rs" "import_remains_an_interactive_prompt" "sync"
      "-" "pure" "try_parse_from" 2
      "holds(cli.subcommand.is_none()); eq(cli.interactive.prompt.as_deref() = Some(\"import\")) ;; idioms: expect-okx1 ;; literals: codex | import | parse";
    ua "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" "sync"
      "-" "pure" "try_parse_from" 1
      ("holds(MultitoolCli::try_parse_from([\"codex\", \"--profile\", \"nested/work\", \"resume\"]).is_err()) ;; idioms: is_errx1 ;; literals: codex | --pro"
       ^ "file | nested/work | resume");
    ua "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" "sync"
      "-" "pure" "try_parse_from,reject_unsupported_worktree_for_subcommand" 1
      ("holds(reject_unsupported_worktree_for_subcommand( cli.interactive.shared.worktree, &cli.subcommand, ) .is_ok()) ;; idioms: is_okx1, expect-o"
       ^ "kx1 ;; literals: codex | --worktree | hello | exec | fork | 019f1234-5678-7000-8000-000000000001 | parse worktree command | supported worktr"
       ^ "ee command should be accepted: {arguments:?}");
    ua "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" "sync"
      "-" "snapshot" "try_parse_from,reject_unsupported_worktree_for_subcommand" 1
      ("snapshot(\"unsupported_worktree_commands\") ;; idioms: expect_errx1, expect-okx1 ;; literals: codex | --worktree | login | fork | --last | exe"
       ^ "c | resume | session");
    ua "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" "sync"
      "-" "process" "try_parse_from" 3
      ("holds(args.last); eq(args.session_id = None); eq(args.prompt.as_deref() = Some(\"2+2\")) ;; idioms: expect-okx1 ;; literals: codex | exec | --"
       ^ "json | resume | --last | 2+2 | parse should succeed | expected exec subcommand");
    ua "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" "sync"
      "-" "process" "try_parse_from" 4
      ("eq(exec.last_message_file = Some(std::path::PathBuf::from(\"/tmp/resume-output.md\"))); eq(exec.output_schema = Some(std::path::PathBuf::from("
       ^ "\"/tmp/schema.json\"))); eq(args.session_id.as_deref() = Some(\"session-123\")); eq(args.prompt.as_deref() = Some(\"re-review\")) ;; idioms: expec"
       ^ "t-okx1 ;; literals: codex | exec | resume | session-123 | -o | /tmp/resume-output.md | --output-schema | /tmp/schema.json");
    ua "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(err.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: expect_errx1 ;; literals: codex | --dangerously-bypass-approvals-and-sa"
       ^ "ndbox | <fixture-secret> | on-request | conflicting permission flags should be rejected");
    ua "cli/src/main.rs" "approve_for_me_configures_interactive_mode" "sync"
      "-" "pure" "try_parse_from" 3
      ("holds(cli.interactive.auto_review); eq(cli.interactive.config_overrides.raw_overrides = vec![ r#\"approvals_reviewer=\"auto_review\"\"#.to_strin"
       ^ "g(), r#\"approval_policy=\"on-request\"\"#.to_string(), r#\"sa\226\128\166); holds(!cli.interactive.auto_review) ;; idioms: expect-okx1 ;; literals: --appro"
       ^ "ve-for-me | --not-so-yolo | codex | parse flag | approvals_reviewer= | approval_policy= | sandbox_mode=");
    ua "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" "sync"
      "-" "pure" "for,help_from_args" 3
      ("holds(!help.contains(\"--not-so-yolo\")); eq(help.contains(\"initial conversation\") = interactive); eq(help.contains(\"codex agents\") = interact"
       ^ "ive) ;; literals: codex | --help | exec | --not-so-yolo | {help} | initial conversation | codex agents");
    ua "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" "sync"
      "-" "pure" "finalize_exec_from_args" 2
      ("eq(exec.config_overrides.raw_overrides = vec![ r#\"approvals_reviewer=\"auto_review\"\"#.to_string(), r#\"approval_policy=\"on-request\"\"#.to_strin"
       ^ "g(), r#\"sa\226\128\166); holds(exec.sandbox_mode.is_none()) ;; literals: codex | --approve-for-me | exec | summarize | approvals_reviewer= | approval_p"
       ^ "olicy= | sandbox_mode=");
    ua "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" "sync"
      "-" "pure" "finalize_exec_from_args" 2
      ("matches(exec.sandbox_mode ~ Some(codex_utils_cli::SandboxModeCliArg::ReadOnly)); eq(exec.config_overrides.raw_overrides = vec![ r#\"approvals"
       ^ "_reviewer=\"auto_review\"\"#.to_string(), r#\"approval_policy=\"on-request\"\"#.to_string(), r#\"sa\226\128\166) ;; literals: codex | --approve-for-me | exec |"
       ^ " --sandbox | read-only | approvals_reviewer= | approval_policy= | sandbox_mode=");
    ua "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" "sync"
      "-" "pure" "finalize_exec_from_args" 2
      ("holds(exec.sandbox_mode.is_none()); eq(exec.config_overrides.raw_overrides = vec![ r#\"approvals_reviewer=\"auto_review\"\"#.to_string(), r#\"app"
       ^ "roval_policy=\"on-request\"\"#.to_string(), r#\"sa\226\128\166) ;; literals: codex | --sandbox | read-only | exec | --approve-for-me | approvals_reviewer= "
       ^ "| approval_policy= | sandbox_mode=");
    ua "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("matches(interactive.approval_policy ~ Some(codex_utils_cli::ApprovalModeCliArg::Never)); holds(interactive.config_overrides.raw_overrides.is"
       ^ "_empty()); holds(!preset.overrides_root_permissions); eq(preset.config.raw_overrides = vec![ r#\"approvals_reviewer=\"auto_review\"\"#.to_string"
       ^ "(), r#\"approval_policy=\"on-request\"\"#.to_string(), r#\"sa\226\128\166) ;; idioms: unwrap-okx1 ;; literals: codex | --approve-for-me | resume | <fixture-"
       ^ "secret> | never | approvals_reviewer= | approval_policy= | sandbox_mode=");
    ua "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" "sync"
      "-" "pure" "for,finalize" 4
      ("matches(interactive.approval_policy ~ Some(codex_utils_cli::ApprovalModeCliArg::Never)); matches(interactive.sandbox_mode ~ Some(codex_utils"
       ^ "_cli::SandboxModeCliArg::ReadOnly)); holds(interactive.config_overrides.raw_overrides.is_empty()); holds(interactive .initial_approval_prese"
       ^ "t .unwrap() .overrides_root_permissions) ;; idioms: unwrap-okx1 ;; literals: resume | fork | codex | <fixture-secret> | never | --sandbox | "
       ^ "read-only | --approve-for-me");
    ua "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(error.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: expect_errx1 ;; literals: --sandbox | read-only | <fixture-secret> | "
       ^ "on-request | --dangerously-bypass-approvals-and-sandbox | codex | --approve-for-me | permission flags should conflict");
    ua "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" "sync"
      "-" "pure" "try_parse_from" 2
      ("eq(cmd.prompt.as_deref() = Some(\"hello\")); eq(cmd.images = vec![PathBuf::from(\"/tmp/a.png\"), PathBuf::from(\"/tmp/b.png\")]) ;; idioms: expect"
       ^ "-okx1 ;; literals: codex | debug | prompt-input | hello | --image | /tmp/a.png,/tmp/b.png | parse | expected debug prompt-input subcommand");
    ua "cli/src/main.rs" "debug_models_parses_bundled_flag" "sync"
      "-" "pure" "try_parse_from" 1
      "holds(cmd.bundled) ;; idioms: expect-okx1 ;; literals: codex | debug | models | --bundled | parse | expected debug models subcommand";
    ua "cli/src/main.rs" "responses_subcommand_is_not_registered" "sync"
      "-" "pure" "command" 1
      "holds(command .get_subcommands() .all(|subcommand| subcommand.get_name() != \"responses\")) ;; literals: responses";
    ua "cli/src/main.rs" "queue_help_lists_supported_options" "sync"
      "-" "network/mock,snapshot" "help_from_args,let,options" 4
      ("holds(general.contains(\"--message <TEXT>\")); holds(!general.contains(\"--model\")); holds(!general.contains(\"-c model=\")); snapshot(local_flag"
       ^ "s.join(\"\\n\")) ;; idioms: unwrap-okx1 ;; literals: codex | queue | --help | Local server options (without --remote): | --message <TEXT> | --m"
       ^ "odel | -c model= |   -");
    ua "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" "sync"
      "-" "auth-fixture" "help_from_args,try_parse_from" 2
      ("holds(!root_help.contains(\"tcp-tunnel\")); holds(matches!(cli.subcommand, Some(Subcommand::TcpTunnel(_)))) ;; idioms: expect-okx1 ;; literals"
       ^ ": codex | --help | tcp-tunnel | {root_help} | --environment-id | ccarenv_test | --token-file | /private/token");
    ua "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" "sync"
      "-" "pure" "help_from_args,for" 2
      ("holds(help.contains(\"Usage: codex plugin marketplace [OPTIONS] <COMMAND>\")); holds(help.contains(usage)) ;; literals: codex | plugin | marke"
       ^ "tplace | --help | Usage: codex plugin marketplace [OPTIONS] <COMMAND> | {help} | add | Usage: codex plugin marketplace add");
    ua "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" "sync"
      "-" "pure" "try_parse_from" 1
      ("holds(matches!(cli.subcommand, Some(Subcommand::Plugin(_)))) ;; idioms: expect-okx1 ;; literals: codex | plugin | marketplace | add | owner/"
       ^ "repo | parse");
    ua "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" "sync"
      "-" "pure" "try_parse_from" 1
      ("holds(matches!(cli.subcommand, Some(Subcommand::Plugin(_)))) ;; idioms: expect-okx1 ;; literals: codex | plugin | marketplace | upgrade | de"
       ^ "bug | parse");
    ua "cli/src/main.rs" "plugin_add_parses_under_plugin" "sync"
      "-" "pure" "try_parse_from" 1
      ("holds(matches!(cli.subcommand, Some(Subcommand::Plugin(_)))) ;; idioms: expect-okx1 ;; literals: codex | plugin | add | sample | --marketpla"
       ^ "ce | debug | parse");
    ua "cli/src/main.rs" "plugin_list_parses_under_plugin" "sync"
      "-" "pure" "try_parse_from" 1
      "holds(matches!(cli.subcommand, Some(Subcommand::Plugin(_)))) ;; idioms: expect-okx1 ;; literals: codex | plugin | list | --marketplace | debug | parse";
    ua "cli/src/main.rs" "plugin_remove_parses_under_plugin" "sync"
      "-" "pure" "try_parse_from" 1
      ("holds(matches!(cli.subcommand, Some(Subcommand::Plugin(_)))) ;; idioms: expect-okx1 ;; literals: codex | plugin | remove | sample | --market"
       ^ "place | debug | parse");
    ua "cli/src/main.rs" "update_parses_as_update_subcommand" "sync"
      "-" "pure" "try_parse_from" 1
      "holds(matches!(cli.subcommand, Some(Subcommand::Update))) ;; idioms: expect-okx1 ;; literals: codex | update | parse";
    ua "cli/src/main.rs" "archive_merges_scoped_tui_flags" "sync"
      "-" "platform" "let,finalize_archive_from_args" 7
      ("eq(target = \"my-thread\"); eq(remote.remote.as_deref() = Some(\"unix:); eq(interactive.model.as_deref() = Some(\"gpt-5.1-test\")); eq(interactiv"
       ^ "e.config_profile_v2.as_deref() = Some(\"work\")); eq(interactive.cwd.as_deref() = Some(std::path::Path::new(\"/archive\"))); holds(interactive.s"
       ^ "trict_config); holds(interactive.bypass_hook_trust) ;; literals: codex | -C | /root | archive | --remote | unix://archive.sock | --strict-co"
       ^ "nfig | --dangerously-bypass-hook-trust");
    ua "cli/src/main.rs" "delete_force_requires_uuid" "sync"
      "-" "pure" "delete_action" 2
      ("holds(delete_action(\"123e4567-e89b-12d3-a456-426614174000\", /*force*/ true).is_ok()); eq(err.to_string() = \"--force requires a session UUID;"
       ^ " names must be confirmed interactively\") ;; idioms: expect_errx1, is_okx1 ;; literals: 123e4567-e89b-12d3-a456-426614174000 | my-thread | na"
       ^ "me should require prompt | --force requires a session UUID; names must be confirmed interactively");
    ua "cli/src/main.rs" "sandbox_runs_launcher_executable" "sync"
      "-" "pure" "try_parse_from" 2
      ("holds(command.subcommand.is_none()); eq(command.host.command = vec![\"launcher\", \"--help\"]) ;; idioms: expect-okx1 ;; literals: codex | sandb"
       ^ "ox | launcher | --help | parse sandbox executable | expected sandbox command");
    ua "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" "sync"
      "-" "pure" "try_parse_from" 3
      ("holds(matches!( cli.subcommand, Some(Subcommand::Sandbox(SandboxCommand { subcommand: Some(SandboxSubcommand::Uninstall(_)), .. })) )); hold"
       ^ "s(command.subcommand.is_none()); eq(command.host.command = vec![\"uninstall\", \"--help\"]) ;; idioms: expect-okx2 ;; literals: codex | sandbox "
       ^ "| uninstall | parse | -- | --help | --profile | parse forwarded command");
    ua "cli/src/main.rs" "sandbox_parses_permission_profile" "sync"
      "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))" "pure" "try_parse_from" 2
      ("eq(command.permissions_profile.as_deref() = Some(\":workspace\")); eq(command.command = vec![\"echo\"]) ;; idioms: expect-okx1 ;; literals: code"
       ^ "x | sandbox | --permission-profile | :workspace | -- | echo | parse | expected sandbox command");
    ua "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" "sync"
      "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))" "pure" "try_parse_from" 2
      ("eq(command.permissions_profile.as_deref() = Some(\":workspace\")); eq(command.command = vec![\"echo\"]) ;; idioms: expect-okx1 ;; literals: code"
       ^ "x | sandbox | --permissions-profile | :workspace | -- | echo | parse | expected sandbox command");
    ua "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" "sync"
      "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))" "pure" "help_from_args" 2
      ("holds(help.contains(\"--permission-profile\")); holds(!help.contains(\"--permissions-profile\")) ;; literals: codex | sandbox | --help | --permi"
       ^ "ssion-profile | {help} | --permissions-profile");
    ua "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" "sync"
      "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))" "pure" "try_parse_from" 2
      ("eq(command.permissions_profile.as_deref() = Some(\":workspace\")); eq(command.command = vec![\"echo\"]) ;; idioms: expect-okx1 ;; literals: code"
       ^ "x | sandbox | -P | :workspace | -- | echo | parse | expected sandbox command");
    ua "cli/src/main.rs" "sandbox_parses_config_profile" "sync"
      "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))" "pure" "try_parse_from" 2
      ("eq(command.config_profile.as_deref() = Some(\"work\")); eq(command.command = vec![\"echo\"]) ;; idioms: expect-okx1 ;; literals: codex | sandbox"
       ^ " | --profile | work | -- | echo | parse | expected sandbox command");
    ua "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" "sync"
      "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))" "pure" "try_parse_from" 1
      "eq(err.kind() = clap::error::ErrorKind::MissingRequiredArgument) ;; idioms: expect_errx1 ;; literals: codex | sandbox | -C | /tmp | parse should fail";
    ua "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" "sync"
      "-" "pure" "try_parse_from" 1
      "holds(matches!(cli.subcommand, Some(Subcommand::Plugin(_)))) ;; idioms: expect-okx1 ;; literals: codex | plugin | marketplace | remove | debug | parse";
    ua "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" "sync"
      "-" "pure" "try_parse_from" 3
      ("holds(add_result.is_err()); holds(upgrade_result.is_err()); holds(remove_result.is_err()) ;; idioms: is_errx3 ;; literals: codex | marketpla"
       ^ "ce | add | owner/repo | upgrade | debug | remove");
    ua "cli/src/main.rs" "format_exit_messages_skips_zero_usage" "sync"
      "-" "pure" "-" 1
      "holds(lines.is_empty())";
    ua "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" "sync"
      "-" "auth-fixture" "sample_exit_info,finish_tui" 1
      ("eq(exit_info.format_exit_messages(/*color_enabled*/ false) = vec![ \"Disconnected from this task. Any running work continues.\", \"To reconnect"
       ^ ", run:\", \" codex --remote wss:\226\128\166) ;; idioms: unwrap-okx1 ;; literals: 123e4567-e89b-12d3-a456-426614174000 | codex | --remote | wss://example"
       ^ ".com:443/ | press ctrl + x | CODEX_REMOTE_TOKEN | Disconnected from this task. Any running work continues. | To reconnect, run:");
    ua "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" "sync"
      "-" "snapshot,auth-fixture" "sample_exit_info" 1
      "snapshot(lines.join(\"\\n\")) ;; literals: 123e4567-e89b-12d3-a456-426614174000 | \\n | Session ID: 123e4567-e89b-12d3-a456-426614174000";
    ua "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" "sync"
      "-" "pure" "from_string" 1
      ("eq(lines = vec![\"Session ID: 123e4567-e89b-12d3-a456-426614174000\".to_string()]) ;; idioms: unwrap-okx1 ;; literals: 123e4567-e89b-12d3-a456"
       ^ "-426614174000 | boom | Session ID: 123e4567-e89b-12d3-a456-426614174000");
    ua "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" "sync"
      "-" "pure" "sample_exit_info" 1
      ("eq(lines = vec![ \"Token usage: total=2 input=0 output=2\".to_string(), \"To continue this session, run:\".to_string(), \" co\226\128\166) ;; literals: 123e"
       ^ "4567-e89b-12d3-a456-426614174000 | boom | Token usage: total=2 input=0 output=2 | To continue this session, run: |   codex resume 123e4567-e"
       ^ "89b-12d3-a456-426614174000");
    ua "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" "sync"
      "-" "snapshot" "sample_exit_info" 1
      ("snapshot(lines.join(\"\\n\")) ;; literals: 123e4567-e89b-12d3-a456-426614174000 | \\n | \010                Token usage: total=2 input=0 output=2\010 "
       ^ "             \226\128\166");
    ua "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" "sync"
      "-" "pure" "sample_exit_info" 1
      ("eq(lines = vec![ \"Token usage: total=2 input=0 output=2\", \"To continue this session, run:\", \" \\u{1b}[36mcodex resume 123\226\128\166) ;; literals: 123e"
       ^ "4567-e89b-12d3-a456-426614174000 | Token usage: total=2 input=0 output=2 | To continue this session, run: |   \\u{1b}[36mcodex resume 123e456"
       ^ "7-e89b-12d3-a456-426614174000\\u{1b}[3\226\128\166");
    ua "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" "sync"
      "-" "snapshot" "sample_exit_info" 1
      ("snapshot(lines.join(\"\\n\")) ;; literals: 123e4567-e89b-12d3-a456-426614174000 | my-thread | \\n | \010        Token usage: total=2 input=0 output"
       ^ "=2\010        To continue th\226\128\166");
    ua "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" "sync"
      "-" "pure" "sample_exit_info" 1
      ("eq(lines = vec![ \"Token usage: total=2 input=0 output=2\", \"To continue this session, run:\", \" \\u{1b}[36mcodex resume 123\226\128\166) ;; literals: 123e"
       ^ "4567-e89b-12d3-a456-426614174000 | my-thread | Token usage: total=2 input=0 output=2 | To continue this session, run: |   \\u{1b}[36mcodex re"
       ^ "sume 123e4567-e89b-12d3-a456-426614174000\\u{1b}[3\226\128\166 | Or run \\u{1b}[36mcodex resume --all\\u{1b}[39m and select \\u{1b}[36mmy\226\128\166");
    ua "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("eq(interactive.model.as_deref() = Some(\"gpt-5.1-test\")); holds(interactive.resume_picker); holds(!interactive.resume_last); eq(interactive.r"
       ^ "esume_session_id = None) ;; literals: codex | resume | -m | gpt-5.1-test");
    ua "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" "sync"
      "-" "pure" "for,finalize" 1
      "holds(finalize(&args).no_daemon) ;; literals: resume | fork | codex | --no-daemon | --last";
    ua "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" "sync"
      "-" "pure" "for,finalize" 3
      ("holds(finalize(&[\"codex\", command, \"--no-alt-screen\"]).no_alt_screen); holds(finalize(&[\"codex\", \"--no-alt-screen\", command]).no_alt_screen)"
       ^ "; holds(!finalize(&[\"codex\", command]).no_alt_screen) ;; literals: resume | fork | codex | --no-alt-screen");
    ua "cli/src/main.rs" "resume_picker_logic_none_and_not_last" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("holds(interactive.resume_picker); holds(!interactive.resume_last); eq(interactive.resume_session_id = None); holds(!interactive.resume_show_"
       ^ "all) ;; literals: codex | resume");
    ua "cli/src/main.rs" "resume_picker_logic_last" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("holds(!interactive.resume_picker); holds(interactive.resume_last); eq(interactive.resume_session_id = None); holds(!interactive.resume_show_"
       ^ "all) ;; literals: codex | resume | --last");
    ua "cli/src/main.rs" "resume_last_accepts_prompt_positional" "sync"
      "-" "auth-fixture" "finalize_resume_from_args" 4
      ("holds(!interactive.resume_picker); holds(interactive.resume_last); eq(interactive.resume_session_id = None); eq(interactive.prompt.as_deref("
       ^ ") = Some(\"/compact focus on auth\")) ;; literals: codex | resume | --last | /compact focus on auth");
    ua "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(err.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: expect_errx1 ;; literals: codex | resume | --last | 1234 | continue her"
       ^ "e | --last with an explicit session and prompt should be rejected");
    ua "cli/src/main.rs" "resume_picker_logic_with_session_id" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("holds(!interactive.resume_picker); holds(!interactive.resume_last); eq(interactive.resume_session_id.as_deref() = Some(\"1234\")); holds(!inte"
       ^ "ractive.resume_show_all) ;; literals: codex | resume | 1234");
    ua "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("holds(!interactive.resume_picker); holds(!interactive.resume_last); eq(interactive.resume_session_id.as_deref() = Some(\"1234\")); eq(interact"
       ^ "ive.prompt.as_deref() = Some(\"continue here\")) ;; literals: codex | resume | 1234 | continue here");
    ua "cli/src/main.rs" "resume_all_flag_sets_show_all" "sync"
      "-" "pure" "finalize_resume_from_args" 2
      "holds(interactive.resume_picker); holds(interactive.resume_show_all) ;; literals: codex | resume | --all";
    ua "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" "sync"
      "-" "pure" "finalize_resume_from_args" 2
      "holds(interactive.resume_picker); holds(interactive.resume_include_non_interactive) ;; literals: codex | resume | --include-non-interactive";
    ua "cli/src/main.rs" "resume_merges_option_flags" "sync"
      "-" "pure" "finalize_resume_from_args" 12
      ("eq(interactive.model.as_deref() = Some(\"gpt-5.1-test\")); holds(interactive.oss); eq(interactive.config_profile_v2.as_deref() = Some(\"my-conf"
       ^ "ig\")); matches(interactive.sandbox_mode ~ Some(codex_utils_cli::SandboxModeCliArg::WorkspaceWrite)); matches(interactive.approval_policy ~ S"
       ^ "ome(codex_utils_cli::ApprovalModeCliArg::OnRequest)); eq(interactive.cwd.as_deref() = Some(std::path::Path::new(\"/tmp\"))); holds(interactive"
       ^ ".web_search); holds(interactive.strict_config); holds(has_a && has_b); holds(!interactive.resume_picker); holds(!interactive.resume_last); e"
       ^ "q(interactive.resume_session_id.as_deref() = Some(\"sid\")) ;; literals: codex | resume | sid | --oss | --search | --sandbox | workspace-write"
       ^ " | <fixture-secret>");
    ua "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("holds(interactive.dangerously_bypass_approvals_and_sandbox); holds(interactive.resume_picker); holds(!interactive.resume_last); eq(interacti"
       ^ "ve.resume_session_id = None) ;; literals: codex | resume | --dangerously-bypass-approvals-and-sandbox");
    ua "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" "sync"
      "-" "pure" "finalize_resume_from_args" 4
      ("holds(interactive.bypass_hook_trust); holds(interactive.resume_picker); holds(!interactive.resume_last); eq(interactive.resume_session_id = "
       ^ "None) ;; literals: codex | resume | --dangerously-bypass-hook-trust");
    ua "cli/src/main.rs" "fork_picker_logic_none_and_not_last" "sync"
      "-" "pure" "finalize_fork_from_args" 4
      ("holds(interactive.fork_picker); holds(!interactive.fork_last); eq(interactive.fork_session_id = None); holds(!interactive.fork_show_all) ;; "
       ^ "literals: codex | fork");
    ua "cli/src/main.rs" "fork_picker_logic_last" "sync"
      "-" "pure" "finalize_fork_from_args" 4
      ("holds(!interactive.fork_picker); holds(interactive.fork_last); eq(interactive.fork_session_id = None); holds(!interactive.fork_show_all) ;; "
       ^ "literals: codex | fork | --last");
    ua "cli/src/main.rs" "fork_last_accepts_prompt_positional" "sync"
      "-" "auth-fixture" "finalize_fork_from_args" 4
      ("holds(!interactive.fork_picker); holds(interactive.fork_last); eq(interactive.fork_session_id = None); eq(interactive.prompt.as_deref() = So"
       ^ "me(\"/compact focus on auth\")) ;; literals: codex | fork | --last | /compact focus on auth");
    ua "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(err.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: expect_errx1 ;; literals: codex | fork | --last | 1234 | continue here "
       ^ "| --last with an explicit session and prompt should be rejected");
    ua "cli/src/main.rs" "fork_picker_logic_with_session_id" "sync"
      "-" "pure" "finalize_fork_from_args" 4
      ("holds(!interactive.fork_picker); holds(!interactive.fork_last); eq(interactive.fork_session_id.as_deref() = Some(\"1234\")); holds(!interactiv"
       ^ "e.fork_show_all) ;; literals: codex | fork | 1234");
    ua "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" "sync"
      "-" "pure" "finalize_fork_from_args" 4
      ("holds(!interactive.fork_picker); holds(!interactive.fork_last); eq(interactive.fork_session_id.as_deref() = Some(\"1234\")); eq(interactive.pr"
       ^ "ompt.as_deref() = Some(\"continue here\")) ;; literals: codex | fork | 1234 | continue here");
    ua "cli/src/main.rs" "fork_all_flag_sets_show_all" "sync"
      "-" "pure" "finalize_fork_from_args" 2
      "holds(interactive.fork_picker); holds(interactive.fork_show_all) ;; literals: codex | fork | --all";
    ua "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" "sync"
      "-" "network/mock" "app_server_from_args" 3
      ("holds(!app_server.analytics_default_enabled); holds(!app_server.remote_control); eq(app_server.listen = codex_app_server::AppServerTransport"
       ^ "::Stdio) ;; literals: codex | app-server");
    ua "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" "sync"
      "-" "network/mock" "app_server_from_args" 1
      "holds(enabled.remote_control) ;; literals: codex | app-server | --remote-control";
    ua "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" "sync"
      "-" "network/mock" "app_server_from_args" 1
      "holds(app_server.analytics_default_enabled) ;; literals: codex | app-server | --analytics-default-enabled";
    ua "cli/src/main.rs" "strict_config_parses_for_supported_commands" "sync"
      "-" "network/mock" "try_parse_from" 3
      ("holds(cli.interactive.strict_config); matches(cli.subcommand ~ Some(Subcommand::Review(ReviewCommand { trust: true, strict_config: true, .. "
       ^ "}))); matches(cli.subcommand ~ Some(Subcommand::ExecServer(ExecServerCommand { strict_config: true, .. }))) ;; idioms: expect-okx3 ;; litera"
       ^ "ls: codex | --strict-config | parse | review | --trust | --uncommitted | exec-server");
    ua "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" "sync"
      "-" "network/mock,auth-fixture" "try_parse_from" 3
      ("holds(cli.remote.remote.is_none()); holds(!cli.interactive.strict_config); matches(cli.subcommand ~ Some(Subcommand::ExecServer(ExecServerCo"
       ^ "mmand { strict_config: true, .. }))) ;; idioms: expect-okx1 ;; literals: codex | exec-server | forward | --connect | ws://127.0.0.1:8765 | -"
       ^ "-remote | https://example.openai.com | --environment-id");
    ua "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" "sync"
      "-" "network/mock" "try_parse_from" 1
      ("holds(MultitoolCli::try_parse_from([\"codex\", \"exec-server\"].into_iter().chain(args)) .is_err()) ;; idioms: is_errx1 ;; literals: forward | -"
       ^ "-connect | ws://127.0.0.1:8765 | --remote | https://example.openai.com | --environment-id | env-1 | codex");
    ua "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" "sync"
      "-" "network/mock" "try_parse_from,reject_root_strict_config_for_subcommand" 0
      ("no assert macro; outcome pinned by expect-okx2 ;; literals: codex | --strict-config | exec-server | parse | exec-server should support root "
       ^ "--strict-config");
    ua "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" "sync"
      "-" "pure" "try_parse_from,reject_root_strict_config_for_subcommand" 2
      ("eq(err.to_string() = \"`--strict-config` is not supported for `codex mcp`\"); eq(err.to_string() = \"`--strict-config` is not supported for `co"
       ^ "dex remote-control`\") ;; idioms: expect_errx2, expect-okx2 ;; literals: codex | --strict-config | mcp | list | parse | mcp should not suppor"
       ^ "t root --strict-config | `--strict-config` is not supported for `codex mcp` | remote-control");
    ua "cli/src/main.rs" "app_server_subcommands_reject_strict_config" "sync"
      "-" "network/mock" "app_server_from_args,reject_strict_config_for_app_server_subcommand" 1
      ("eq(err.to_string() = \"`--strict-config` is not supported for `codex app-server proxy`\") ;; idioms: expect_errx1 ;; literals: codex | app-ser"
       ^ "ver | --strict-config | proxy | app-server proxy should not support --strict-config | `--strict-config` is not supported for `codex app-serv"
       ^ "er proxy`");
    ua "cli/src/main.rs" "reject_remote_flag_for_remote_control" "sync"
      "-" "platform,auth-fixture" "try_parse_from,reject_remote_mode_for_subcommand" 2
      ("eq(remote_control.subcommand_name() = \"remote-control\"); holds(err.to_string().contains(\"remote-control\")) ;; idioms: expect_errx1, expect-o"
       ^ "kx1 ;; literals: codex | --remote | unix:// | remote-control | parse | expected remote-control subcommand | remote-control should reject roo"
       ^ "t --remote");
    ua "cli/src/main.rs" "remote_control_pair_parses" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(remote_control.subcommand_name() = \"remote-control pair\") ;; idioms: expect-okx1 ;; literals: codex | remote-control | pair | parse | exp"
       ^ "ected remote-control subcommand | remote-control pair");
    ua "cli/src/main.rs" "remote_flag_parses_for_interactive_root" "sync"
      "-" "platform" "try_parse_from" 1
      "eq(cli.remote.remote.as_deref() = Some(\"unix:) ;; idioms: expect-okx1 ;; literals: codex | --remote | unix://codex.sock | parse";
    ua "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" "sync"
      "-" "auth-fixture" "try_parse_from" 1
      ("eq(cli.remote.remote_auth_token_env.as_deref() = Some(\"CODEX_REMOTE_AUTH_TOKEN\")) ;; idioms: expect-okx1 ;; literals: codex | --remote-auth-"
       ^ "token-env | CODEX_REMOTE_AUTH_TOKEN | --remote | ws://127.0.0.1:4500 | parse");
    ua "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" "sync"
      "-" "platform" "try_parse_from" 1
      ("eq(remote.remote.as_deref() = Some(\"unix:) ;; idioms: expect-okx2 ;; literals: codex | resume | --remote | unix://codex.sock | parse | resum"
       ^ "e present | expected resume subcommand");
    ua "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" "sync"
      "-" "auth-fixture" "try_parse_from" 4
      ("eq(options.remote.remote.as_deref() = Some(\"ws:); eq(options.remote.remote_auth_token_env.as_deref() = Some(\"CODEX_REMOTE_AUTH_TOKEN\")); eq("
       ^ "options.cwd.as_deref() = Some(std::path::Path::new(\"/workspace\"))); holds(options.no_alt_screen) ;; idioms: expect-okx1 ;; literals: codex |"
       ^ " agents | --remote | ws://127.0.0.1:4500 | --remote-auth-token-env | CODEX_REMOTE_AUTH_TOKEN | --cd | /workspace");
    ua "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" "sync"
      "-" "auth-fixture" "reject_remote_mode_for_subcommand" 1
      ("holds(err.to_string() .contains(\"only supported for interactive TUI commands\")) ;; idioms: expect_errx1 ;; literals: 127.0.0.1:4500 | exec |"
       ^ " non-interactive subcommands should reject --remote | only supported for interactive TUI commands");
    ua "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" "sync"
      "-" "auth-fixture" "reject_remote_mode_for_subcommand" 1
      ("holds(err.to_string() .contains(\"only supported for interactive TUI commands\")) ;; idioms: expect_errx1 ;; literals: CODEX_REMOTE_AUTH_TOKEN"
       ^ " | exec | non-interactive subcommands should reject --remote-auth-token-env | only supported for interactive TUI commands");
    ua "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" "sync"
      "-" "network/mock,auth-fixture" "reject_remote_mode_for_app_server_subcommand" 1
      ("holds(err.to_string().contains(\"generate-internal-json-schema\")) ;; idioms: expect_errx1 ;; literals: /tmp/out | CODEX_REMOTE_AUTH_TOKEN | n"
       ^ "on-interactive app-server subcommands should reject --remote-auth-to\226\128\166 | generate-internal-json-schema");
    ua "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" "sync"
      "-" "network/mock" "app_server_from_args,parse" 1
      ("eq(app_server.code_mode_host.code_mode_host = Some(url::Url::parse(\"https:) ;; idioms: expect-okx1 ;; literals: codex | app-server | --code-"
       ^ "mode-host | https://example.test | --listen | ws://127.0.0.1:4500 | test endpoint should parse");
    ua "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" "sync"
      "-" "network/mock,auth-fixture" "try_parse_from" 3
      ("eq(error.kind() = clap::error::ErrorKind::ValueValidation); holds(!rendered_error.contains(\"alice\")); holds(!rendered_error.contains(\"secret"
       ^ "\")) ;; idioms: expect_errx1 ;; literals: ftp://127.0.0.1:8765 | ws:// | ws://127.0.0.1:8765 | wss://example.test/code-mode | ws://alice:secr"
       ^ "et@example.test/code-mode | wss://alice:secret@example.test/code-mode | wss://example.test/code-mode#fragment | http://");
    ua "cli/src/main.rs" "app_server_listen_websocket_url_parses" "sync"
      "-" "network/mock" "app_server_from_args" 1
      ("eq(app_server.listen = codex_app_server::AppServerTransport::WebSocket { bind_address: \"127.0.0.1:4500\".parse().expect(\"valid socket\226\128\166) ;; id"
       ^ "ioms: expect-okx1 ;; literals: codex | app-server | --listen | ws://127.0.0.1:4500 | 127.0.0.1:4500 | valid socket address");
    ua "cli/src/main.rs" "app_server_listen_stdio_url_parses" "sync"
      "-" "network/mock" "app_server_from_args" 1
      "eq(app_server.listen = codex_app_server::AppServerTransport::Stdio) ;; literals: codex | app-server | --listen | stdio://";
    ua "cli/src/main.rs" "app_server_stdio_flag_parses" "sync"
      "-" "network/mock" "app_server_from_args" 1
      "holds(app_server.stdio) ;; literals: codex | app-server | --stdio";
    ua "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" "sync"
      "-" "network/mock" "try_parse_from" 1
      ("eq(err.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: expect_errx1 ;; literals: codex | app-server | --stdio | --listen | std"
       ^ "io:// | --stdio and --listen should be rejected together");
    ua "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" "sync"
      "-" "network/mock,platform" "app_server_from_args,default_app_server_socket_path" 1
      ("eq(app_server.listen = codex_app_server::AppServerTransport::UnixSocket { socket_path: default_app_server_socket_path() }) ;; literals: code"
       ^ "x | app-server | --listen | unix://");
    ua "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" "sync"
      "-" "network/mock,platform" "app_server_from_args,from_absolute_path" 1
      ("eq(app_server.listen = codex_app_server::AppServerTransport::UnixSocket { socket_path: AbsolutePathBuf::from_absolute_path(\"/tmp/cod\226\128\166) ;; id"
       ^ "ioms: expect-okx1 ;; literals: codex | app-server | --listen | unix:///tmp/codex.sock | /tmp/codex.sock | absolute path should parse");
    ua "cli/src/main.rs" "app_server_listen_off_parses" "sync"
      "-" "network/mock" "app_server_from_args" 1
      "eq(app_server.listen = codex_app_server::AppServerTransport::Off) ;; literals: codex | app-server | --listen | off";
    ua "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" "sync"
      "-" "network/mock" "try_parse_from" 1
      "holds(parse_result.is_err()) ;; idioms: is_errx1 ;; literals: codex | app-server | --listen | http://foo";
    ua "cli/src/main.rs" "app_server_proxy_subcommand_parses" "sync"
      "-" "network/mock" "app_server_from_args" 1
      ("holds(matches!( app_server.subcommand, Some(AppServerSubcommand::Proxy(AppServerProxyCommand { socket_path: None })) )) ;; literals: codex |"
       ^ " app-server | proxy");
    ua "cli/src/main.rs" "app_server_daemon_subcommands_parse" "sync"
      "-" "network/mock" "app_server_from_args" 7
      ("holds(matches!( app_server_from_args( [ \"codex\", \"app-server\", \"daemon\", \"bootstrap\", \"--remote-control\" ] .as_ref() ) .subcommand, Som\226\128\166); h"
       ^ "olds(matches!( app_server_from_args([\"codex\", \"app-server\", \"daemon\", \"start\"].as_ref()).subcommand, Some(AppServerSubcommand::Daemon(\226\128\166); ho"
       ^ "lds(matches!( app_server_from_args([\"codex\", \"app-server\", \"daemon\", \"restart\"].as_ref()).subcommand, Some(AppServerSubcommand::Daemo\226\128\166); hol"
       ^ "ds(matches!( app_server_from_args( [\"codex\", \"app-server\", \"daemon\", \"enable-remote-control\"].as_ref() ) .subcommand, Some(AppServer\226\128\166); hold"
       ^ "s(matches!( app_server_from_args( [\"codex\", \"app-server\", \"daemon\", \"disable-remote-control\"].as_ref() ) .subcommand, Some(AppServe\226\128\166); holds"
       ^ "(matches!( app_server_from_args([\"codex\", \"app-server\", \"daemon\", \"stop\"].as_ref()).subcommand, Some(AppServerSubcommand::Daemon(A\226\128\166); holds("
       ^ "matches!( app_server_from_args([\"codex\", \"app-server\", \"daemon\", \"version\"].as_ref()).subcommand, Some(AppServerSubcommand::Daemo\226\128\166) ;; liter"
       ^ "als: codex | app-server | daemon | bootstrap | --remote-control | start | restart | enable-remote-control");
    ua "cli/src/main.rs" "app_server_proxy_sock_path_parses" "sync"
      "-" "network/mock" "app_server_from_args,relative_to_current_dir" 1
      ("eq(proxy.socket_path = Some( AbsolutePathBuf::relative_to_current_dir(\"codex.sock\") .expect(\"relative path should resolve\") )) ;; idioms: ex"
       ^ "pect-okx1 ;; literals: codex | app-server | proxy | --sock | codex.sock | expected proxy subcommand | relative path should resolve");
    ua "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" "sync"
      "-" "network/mock,auth-fixture" "reject_remote_mode_for_app_server_subcommand" 1
      ("holds(err.to_string().contains(\"app-server proxy\")) ;; idioms: expect_errx1 ;; literals: CODEX_REMOTE_AUTH_TOKEN | app-server proxy should r"
       ^ "eject --remote-auth-token-env | app-server proxy");
    ua "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" "sync"
      "-" "network/mock,auth-fixture" "reject_remote_mode_for_app_server_subcommand" 1
      ("holds(err.to_string().contains(\"app-server daemon version\")) ;; idioms: expect_errx1 ;; literals: CODEX_REMOTE_AUTH_TOKEN | app-server daemo"
       ^ "n version should reject --remote-auth-token-env | app-server daemon version");
    ua "cli/src/main.rs" "app_server_capability_token_flags_parse" "sync"
      "-" "network/mock,auth-fixture" "app_server_from_args" 2
      ("eq(app_server.auth.ws_auth = Some(codex_websocket_auth::WebsocketAuthCliMode::CapabilityToken)); eq(app_server.auth.ws_token_file = Some(Pat"
       ^ "hBuf::from(\"/tmp/codex-token\"))) ;; literals: codex | app-server | --ws-auth | capability-token | --ws-token-file | /tmp/codex-token");
    ua "cli/src/main.rs" "app_server_signed_bearer_flags_parse" "sync"
      "-" "network/mock,auth-fixture" "app_server_from_args" 5
      ("eq(app_server.auth.ws_auth = Some(codex_websocket_auth::WebsocketAuthCliMode::SignedBearerToken)); eq(app_server.auth.ws_shared_secret_file "
       ^ "= Some(PathBuf::from(\"/tmp/codex-secret\"))); eq(app_server.auth.ws_issuer.as_deref() = Some(\"issuer\")); eq(app_server.auth.ws_audience.as_de"
       ^ "ref() = Some(\"audience\")); eq(app_server.auth.ws_max_clock_skew_seconds = Some(9)) ;; literals: codex | app-server | --ws-auth | signed-bear"
       ^ "er-token | --ws-shared-secret-file | /tmp/codex-secret | --ws-issuer | issuer");
    ua "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" "sync"
      "-" "network/mock,auth-fixture" "try_parse_from" 1
      "holds(parse_result.is_err()) ;; idioms: is_errx1 ;; literals: codex | app-server | --allow-unauthenticated-non-loopback-ws";
    ua "cli/src/main.rs" "features_enable_parses_feature_name" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(feature = \"unified_exec\") ;; idioms: expect-okx1 ;; literals: codex | features | enable | unified_exec | parse should succeed | expected "
       ^ "features subcommand | expected features enable");
    ua "cli/src/main.rs" "features_disable_parses_feature_name" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(feature = \"shell_tool\") ;; idioms: expect-okx1 ;; literals: codex | features | disable | shell_tool | parse should succeed | expected fea"
       ^ "tures subcommand | expected features disable");
    ua "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" "sync"
      "-" "pure" "-" 1
      ("eq(overrides = vec![ \"features.web_search_request=true\".to_string(), \"features.unified_exec=false\".to_string(), ]) ;; idioms: expect-okx1 ;;"
       ^ " literals: web_search_request | unified_exec | valid features | features.web_search_request=true | features.unified_exec=false");
    ua "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" "sync"
      "-" "platform" "-" 1
      ("eq(overrides = vec![\"features.use_linux_sandbox_bwrap=true\".to_string(),]) ;; idioms: expect-okx1 ;; literals: use_linux_sandbox_bwrap | val"
       ^ "id features | features.use_linux_sandbox_bwrap=true");
    ua "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" "sync"
      "-" "pure" "-" 1
      ("eq(overrides = vec![\"features.image_detail_original=true\".to_string(),]) ;; idioms: expect-okx1 ;; literals: image_detail_original | valid f"
       ^ "eatures | features.image_detail_original=true");
    ua "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" "sync"
      "-" "pure" "-" 1
      ("eq(overrides = vec![\"features.enable_fanout=true\".to_string(),]) ;; idioms: expect-okx1 ;; literals: enable_fanout | valid features | featur"
       ^ "es.enable_fanout=true");
    ua "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" "sync"
      "-" "pure" "-" 1
      "eq(overrides = vec![\"features.item_ids=true\".to_string()]) ;; idioms: expect-okx1 ;; literals: item_ids | valid features | features.item_ids=true";
    ua "cli/src/main.rs" "feature_toggles_unknown_feature_errors" "sync"
      "-" "pure" "-" 1
      ("eq(err.to_string() = \"Unknown feature flag: does_not_exist\") ;; idioms: expect_errx1 ;; literals: does_not_exist | feature should be rejecte"
       ^ "d | Unknown feature flag: does_not_exist");
    ua "cli/src/main.rs" "strict_config_with_unknown_enable_errors" "sync"
      "-" "pure" "strict_config_feature_toggle_error" 1
      "eq(err.to_string() = \"Unknown feature flag: does_not_exist\") ;; literals: --enable | does_not_exist | Unknown feature flag: does_not_exist";
    ua "cli/src/main.rs" "strict_config_with_unknown_disable_errors" "sync"
      "-" "pure" "strict_config_feature_toggle_error" 1
      "eq(err.to_string() = \"Unknown feature flag: does_not_exist\") ;; literals: --disable | does_not_exist | Unknown feature flag: does_not_exist";
    ua "cli/src/main.rs" "strict_config_with_compound_enable_errors" "sync"
      "-" "pure" "strict_config_feature_toggle_error" 1
      ("eq(err.to_string() = \"Unknown feature flag: multi_agent_v2.subagent_usage_hint_text\") ;; literals: --enable | multi_agent_v2.subagent_usage_"
       ^ "hint_text | Unknown feature flag: multi_agent_v2.subagent_usage_hint_text");
  ]

let main_assertion_case_count = List.length main_assertion_cases
let main_assertion_macro_count =
  List.fold_left (fun acc c -> acc + c.ua_assertions) 0 main_assertion_cases
