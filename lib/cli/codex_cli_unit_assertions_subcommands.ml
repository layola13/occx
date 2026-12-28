(* Cli upstream unit-test assertion semantics: subcommands
   (remaining cli/src subcommands + arg0/src; upstream 52baeae, 2026-12-24 completeness
   round).  103 cases, 183 assert macros.
   Row shape: codex_cli_unit_assertion_surface. *)

open Codex_cli_unit_assertion_surface

let subcommands_assertion_cases =
  [
    (* cli/src/bin/logs_client.rs *)
    ua "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" "sync"
      "-" "pure" "-" 2
      ("eq(LogLevelThreshold::Warn.levels_upper() = vec![\"WARN\".to_string(), \"ERROR\".to_string()]); eq(LogLevelThreshold::Trace.levels_upper() = vec"
       ^ "![ \"TRACE\".to_string(), \"DEBUG\".to_string(), \"INFO\".to_string(), \"WARN\".to_string(), \"ERROR\".to_string(), ]) ;; literals: WARN | ERROR | TRA"
       ^ "CE | DEBUG | INFO");
    ua "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" "sync"
      "-" "pure" "try_parse_from" 3
      ("holds(Args::try_parse_from([\"codex-state-logs\", \"--level\", \"warning\"]).is_err()); holds(Args::try_parse_from([\"codex-state-logs\", \"--level\","
       ^ " \"err\"]).is_err()); holds(Args::try_parse_from([\"codex-state-logs\", \"--level\", \"warn,error\"]).is_err()) ;; idioms: is_errx3 ;; literals: cod"
       ^ "ex-state-logs | --level | warning | err | warn,error");
    ua "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" "sync"
      "-" "pure" "try_parse_from" 1
      "eq(args.level = Some(LogLevelThreshold::Warn)) ;; idioms: expect-okx1 ;; literals: codex-state-logs | --level | WARN | parse uppercase log level";
    ua "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" "async"
      "-" "fs-temp,fs,db" "tempdir,try_parse_from,resolve_sqlite_config" 1
      ("eq(sqlite.logs_db_path() = db_path) ;; idioms: expect-okx5 ;; literals: create Codex home | config.toml | model = [ | write invalid config |"
       ^ " create SQLite home | logs_2.sqlite | codex-state-logs | --codex-home");
    ua "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" "async"
      "cfg(unix)" "fs-temp,platform,db" "tempdir,from_vec,try_parse_from,resolve_sqlite_config" 1
      ("eq(sqlite.logs_db_path() = db_path) ;; idioms: expect-okx3 ;; literals: create temp dir | /non-utf8-\\xff/logs_2.sqlite | codex-state-logs | "
       ^ "--db | parse arguments | resolve SQLite config");
    (* cli/src/config_override_args_tests.rs *)
    ua "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" "sync"
      "-" "pure" "try_parse_from" 2
      ("eq(try_parse_from(args).unwrap_err().kind() = clap::error::ErrorKind::InvalidSubcommand); eq(cli.interactive.prompt.as_deref() = Some(name))"
       ^ " ;; idioms: unwrap_errx1, expect-okx1 ;; literals: cloud | cloud-tasks | apply | a | codex | --help | exec | work");
    ua "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" "sync"
      "-" "pure" "try_parse_from,expand_flags,prepend_config_flags" 3
      ("eq(cli.config_overrides.raw_overrides = [ \"features.unified_exec=true\", \"model=example\", \"features.unified_exec=true\" ]); eq(mcp.config_over"
       ^ "rides.raw_overrides = [ \"features.unified_exec=true\", \"model=example\", \"features.unified_exec=true\", \"features.unified_exec=false\",\226\128\166); eq(ad"
       ^ "d.transport_args.stdio.expect(\"stdio transport\").command = [\"program\", \"-c\", \"payload\"]) ;; idioms: expect-okx3 ;; literals: codex | --confi"
       ^ "g=features.unified_exec=true | --disable | unified_exec | mcp | -cmodel=example | add | example");
    ua "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" "sync"
      "-" "pure" "try_parse_from,capture,expand_flags,finalize_fork_interactive" 2
      ("eq(tui.shared.override_usage.explicit_entries() = 1); eq(tui.config_overrides.raw_overrides = [\"model=example\", \"features.unified_exec=false"
       ^ "\"]) ;; idioms: expect-okx3 ;; literals: codex | --disable | unified_exec | fork | --last | -c | model=example | parse");
    ua "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" "async"
      "-" "fs-temp,network/mock,auth-fixture" "tempdir,for,try_parse_from,without_managed_config_for_tests" 1
      ("eq(auth.managed_auth_policy.allowed_login_methods( auth.forced_login_method, auth.forced_cha\226\128\166 = [expected]) ;; idioms: expect-okx1 ;; litera"
       ^ "ls: api | chatgpt | codex | app-server | --forced-login-method | expected app-server | parse overrides");
    ua "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" "sync"
      "-" "network/mock,platform" "for,try_parse_from,validate_server_overrides" 1
      ("eq(result.is_ok() = accepted) ;; idioms: is_okx1, unwrap-okx1 ;; literals: unix:// | unix://other.sock | codex | app-server | --listen | -c "
       ^ "| features.retired_toggle=true | expected app-server");
    ua "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" "sync"
      "-" "pure" "try_parse_from" 1
      ("eq(error.kind() = clap::error::ErrorKind::ArgumentConflict) ;; idioms: unwrap_errx1 ;; literals: codex | --approve-for-me | exec | resume | "
       ^ "--last | --approvals-reviewer | user");
    (* cli/src/daemon_install_tests.rs *)
    ua "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" "sync"
      "-" "network/mock,snapshot" "describe_install" 1
      ("snapshot(describe_install(&request)) ;; literals: /cli/package | 0.0.0 | /home/packages/app-server-daemon | 0.152.0 | \010    Replace installed"
       ^ " daemon version 0.152.0 with CLI version 0.0.0 \226\128\166");
    (* cli/src/daemon_update_tests.rs *)
    ua "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" "async"
      "-" "fs-temp,fs,env,process,network/mock,platform" "var_os,update_cli_and_daemon,tempdir,write_executable,current_exe,read_to_string,symlink" 1
      ("holds(!std::path::Path::new(cwd.trim_end()).starts_with(project.path().canonicalize()?)) ;; idioms: assert_cmdx1, cmd-successx5, cmd-failure"
       ^ "x1 ;; literals: CODEX_TEST_PACKAGE_UPDATE_CHILD | pnpm | #!/bin/sh\\npwd -P > \\\"$0.cwd\\\"\\n | --exact | daemon_update_tests::package_update_ru"
       ^ "ns_outside_the_project | CODEX_HOME | missing | TMPDIR");
    ua "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" "sync"
      "-" "fs-temp,fs,network/mock" "tempdir,write_executable,set_permissions,from_mode,for,run_update_action,read_to_string" 2
      ("eq(std::fs::read_to_string(&receipt)? = expected); holds(error.to_string().contains(\"Daemon update failed\")) ;; idioms: unwrap_errx1 ;; lite"
       ^ "rals: launching CLI | launching CLI.args | #!/bin/sh\\nprintf '%s\\\\n' \\\"$@\\\" > \\\"$0.args\\\"\\n | app-server\\ndaemon\\nupdate\\n | app-server\\ndae"
       ^ "mon\\nupdate\\n--from-cli\\n--yes\\n | #!/bin/sh\\nexit 7\\n | Daemon update failed");
    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    ua "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" "async"
      "-" "fs-temp,fs,network/mock,platform,auth-fixture" "start,given,method,path,header,write_chatgpt_auth,without_managed_config_for_tests" 6
      ("eq(denied.to_string() = \"destination denied by application network policy\"); holds(server .received_requests() .await .context(\"mock request"
       ^ " log\")? .is_empty()); eq(config .permissions .active_permission_profile() .map(|profile| profile.id) = Some(\"managed-cloud\".to_string())); e"
       ^ "q(config.permissions.network_sandbox_policy() = NetworkSandboxPolicy::Enabled); eq(config.config_layer_stack.requirements_toml() = &toml::fr"
       ^ "om_str::<ConfigRequirementsToml>(CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS,)?); eq(json!({ \"chatgpt_user_id\": cache[\"signed_payload\"][\"c"
       ^ "hatgpt_user_id\"], \"account_id\": cach\226\128\166 = json!({ \"chatgpt_user_id\": \"user-123\", \"account_id\": \"workspace-123\", \"requirements_toml\": { \"enterp"
       ^ "rise_mana\226\128\166) ;; idioms: expect_errx1, expect-okx1 ;; literals: id | req-managed-cloud | name | Managed permissions | contents | GET | /backen"
       ^ "d-api/wham/config/bundle | authorization");
    ua "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" "async"
      "-" "pure" "without_managed_config_for_tests,bootstrap_cloud_config_bundle" 0
      "no assert macro; outcome pinned by call completion / returned Result ;; literals: {} | supplied state must skip CODEX_HOME resolution";
    (* cli/src/debug_sandbox/pid_tracker.rs *)
    ua "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" "sync"
      "-" "process" "pid_is_alive" 1
      "holds(pid_is_alive(pid))";
    ua "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" "sync"
      "cfg(target_os = \"macos\")" "process,time" "null,list_child_pids,sleep,from_millis" 1
      "holds(found) ;; idioms: expect-okx1 ;; literals: /bin/sleep | 5 | failed to spawn child process | expected to find child pid {child_pid} in list";
    ua "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" "async"
      "cfg(target_os = \"macos\")" "process,time" "null" 2
      ("holds(seen.contains(&parent_pid)); holds(seen.contains(&child_pid)) ;; idioms: expect-okx2 ;; literals: failed to create tracker | /bin/slee"
       ^ "p | 0.1 | failed to spawn child process | expected tracker to include parent pid {parent_pid} | expected tracker to include child pid {child"
       ^ "_pid}");
    ua "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" "async"
      "cfg(target_os = \"macos\")" "process,time" "null,piped,from_utf8_lossy" 1
      ("holds(seen.contains(&subshell_pid)) ;; idioms: expect-okx3, unwrap-okx1 ;; literals: failed to create tracker | /bin/bash | -c | (sleep 0.1 "
       ^ "& echo $!; wait) | failed to spawn bash | failed to parse subshell pid | expected tracker to include subshell pid {subshell_pid}");
    (* cli/src/debug_sandbox.rs *)
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" "async"
      "-" "fs-temp,platform" "write_permissions_profile_config,build_debug_sandbox_config,load_debug_sandbox_config_with_codex_home,config_uses_permission_profiles" 4
      ("holds(config_uses_permission_profiles(&config)); holds(profile_config.permissions.file_system_sandbox_policy() != legacy_config.permissions."
       ^ "file_system_sandbox_policy()); eq(config.permissions.file_system_sandbox_policy() = profile_config.permissions.file_system_sandbox_policy())"
       ^ "; ne(config.permissions.file_system_sandbox_policy() != legacy_config.permissions.file_system_sandbox_policy()) ;; literals: docs | private "
       ^ "| test fixture should distinguish profile syntax from legacy sandbox_mo\226\128\166");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" "async"
      "-" "fs-temp,platform" "write_permissions_profile_config_to_path,from_absolute_path,build_debug_sandbox_config_with_loader_overrides,build_debug_sandbox_config,load_debug_sandbox_config_with_codex_home,config_uses_permission_profiles" 3
      ("holds(config_uses_permission_profiles(&config)); ne(profile_config.permissions.file_system_sandbox_policy() != read_only_config.permissions."
       ^ "file_system_sandbox_policy()); eq(config.permissions.file_system_sandbox_policy() = profile_config.permissions.file_system_sandbox_policy())"
       ^ " ;; idioms: expect-okx1 ;; literals: docs | private | work.config.toml | work | profile name should parse | test fixture should distinguish "
       ^ "the profile config from read-only");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" "async"
      "-" "fs-temp,platform" "build_debug_sandbox_config,load_debug_sandbox_config_with_codex_home" 3
      ("eq(workspace_write_config .permissions .file_system_sandbox_policy() = read_only_config.permissions.file_system_sandbox_policy()); ne(worksp"
       ^ "ace_write_config .permissions .file_system_sandbox_policy() != read_only_config.permissions.file_system_sandbox_policy()); eq(config.permiss"
       ^ "ions.file_system_sandbox_policy() = workspace_write_config .permissions .file_system_sandbox_policy()) ;; literals: sandbox_mode | workspace"
       ^ "-write | windows | workspace-write downgrades to read-only when the Windows sandbox is d\226\128\166 | test fixture should distinguish explicit workspa"
       ^ "ce-write from read-on\226\128\166");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" "async"
      "-" "fs-temp,platform" "build_debug_sandbox_config,load_debug_sandbox_config_with_codex_home,config_uses_permission_profiles" 2
      ("holds(!config_uses_permission_profiles(&config)); eq(config.permissions.file_system_sandbox_policy() = read_only_config.permissions.file_sys"
       ^ "tem_sandbox_policy())");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" "async"
      "-" "fs-temp,fs,platform" "load_debug_sandbox_config_with_codex_home,workspace_write" 1
      ("holds(expected .entries .iter() .all(|entry| actual.entries.contains(entry))) ;; literals: :workspace | explicit workspace profile should pr"
       ^ "eserve the built-in workspace rul\226\128\166");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" "async"
      "-" "fs-temp,platform" "load_debug_sandbox_config_with_codex_home,without_managed_config_for_tests,loader_with_enterprise_requirement" 3
      ("eq(config .permissions .active_permission_profile() .map(|profile| profile.id) = Some(\"managed-cloud\".to_string())); eq(config.permissions.n"
       ^ "etwork_sandbox_policy() = NetworkSandboxPolicy::Enabled); eq(config.config_layer_stack.requirements_toml() = &toml::from_str::<ConfigRequire"
       ^ "mentsToml>( CLOUD_MANAGED_PERMISSION_PROFILE_REQUIREMENTS, )?) ;; literals: managed-cloud");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" "async"
      "-" "fs-temp,platform" "load_debug_sandbox_config_with_codex_home,without_managed_config_for_tests,loader_with_enterprise_requirement" 3
      ("eq(config .permissions .active_permission_profile() .map(|profile| profile.id) = Some(\":workspace\".to_string())); eq(config.permissions.netw"
       ^ "ork_sandbox_policy() = NetworkSandboxPolicy::Restricted); eq(config.config_layer_stack.requirements_toml() = &ConfigRequirementsToml::defaul"
       ^ "t()) ;; literals: :workspace");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" "async"
      "-" "fs-temp,platform" "write_permissions_profile_config,load_debug_sandbox_config_with_codex_home,build_debug_sandbox_config" 1
      ("eq(config.permissions.file_system_sandbox_policy() = expected.permissions.file_system_sandbox_policy()) ;; literals: docs | private | limite"
       ^ "d-read-test | default_permissions");
    ua "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" "async"
      "-" "fs-temp,platform" "load_debug_sandbox_config_with_codex_home" 1
      "eq(config.cwd.as_path() = cwd.path()) ;; literals: :workspace";
    (* cli/src/desktop_app/mac.rs *)
    ua "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" "sync"
      "-" "fs-temp" "tempdir,write_app_bundle,find_existing_codex_app_path" 1
      ("eq(find_existing_codex_app_path(&[temp_dir.path().to_path_buf()]) = Some(app_path)) ;; idioms: expect-okx1 ;; literals: create temp dir | Ch"
       ^ "atGPT.app | com.openai.codex");
    ua "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" "sync"
      "-" "fs-temp" "tempdir,write_app_bundle,find_existing_codex_app_path" 1
      ("eq(find_existing_codex_app_path(&[temp_dir.path().to_path_buf()]) = Some(codex_app_path)) ;; idioms: expect-okx1 ;; literals: create temp di"
       ^ "r | ChatGPT.app | com.openai.chat | Codex.app | com.openai.codex");
    ua "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" "async"
      "-" "fs-temp" "tempdir,write_app_bundle,verify_codex_app_bundle" 1
      ("holds(err.to_string() .contains(\"failed OpenAI signature verification\")) ;; idioms: expect_errx1, expect-okx1 ;; literals: create temp dir |"
       ^ " Codex.app | com.openai.codex | unsigned app should not satisfy the OpenAI signing requirement | failed OpenAI signature verification | unex"
       ^ "pected verification error: {err}");
    ua "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" "async"
      "-" "fs-temp,fs,process" "tempdir,copy_executable,verify_codex_app_bundle" 3
      ("holds(sign_status.success()); holds(verify_status.success()); holds(err.to_string() .contains(\"failed OpenAI signature verification\")) ;; id"
       ^ "ioms: expect_errx1, expect-okx7, cmd-successx2 ;; literals: create temp dir | Codex.app | Contents | MacOS/Codex | executable parent | creat"
       ^ "e executable directory | /usr/bin/true | copy executable into app bundle");
    ua "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" "async"
      "-" "fs-temp" "tempdir,write_app_bundle,open_codex_app" 1
      ("holds(err.to_string() .contains(\"failed OpenAI signature verification\")) ;; idioms: expect_errx1, expect-okx1 ;; literals: create temp dir |"
       ^ " Codex.app | com.openai.codex | unsigned existing app should not be launched | failed OpenAI signature verification | unexpected launch erro"
       ^ "r: {err}");
    ua "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" "sync"
      "-" "pure" "parse_hdiutil_attach_mount_point" 1
      ("eq(parse_hdiutil_attach_mount_point(output).as_deref() = Some(\"/Volumes/Codex\")) ;; literals: /dev/disk2s1\\tApple_HFS\\tCodex\\t/Volumes/Codex"
       ^ "\\n | /Volumes/Codex");
    ua "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" "sync"
      "-" "pure" "parse_hdiutil_attach_mount_point" 1
      ("eq(parse_hdiutil_attach_mount_point(output).as_deref() = Some(\"/Volumes/Codex Installer\")) ;; literals: /dev/disk2s1\\tApple_HFS\\tCodex Insta"
       ^ "ller\\t/Volumes/Codex Installer\\n | /Volumes/Codex Installer");
    ua "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" "sync"
      "-" "pure" "parse,codex_new_thread_url" 1
      ("eq(( url.scheme().to_string(), url.host_str().map(str::to_string), url.path().to_string(), u\226\128\166 = )) ;; idioms: expect-okx1 ;; literals: /tmp/"
       ^ "codex workspace/#1 | deep link should parse | codex | threads | /new | path");
    (* cli/src/desktop_app/windows.rs *)
    ua "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" "sync"
      "-" "pure" "display_workspace_path" 1
      ("eq(display_workspace_path(Path::new(r\"\\\\?\\C:\\Users\\fcoury\\code\\codex\")) = r\"C:\\Users\\fcoury\\code\\codex\") ;; literals: \\\\?\\C:\\Users\\fcoury\\co"
       ^ "de\\codex | C:\\Users\\fcoury\\code\\codex");
    ua "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" "sync"
      "-" "network/mock" "display_workspace_path" 1
      ("eq(display_workspace_path(Path::new(r\"\\\\?\\UNC\\server\\share\\codex\")) = r\"\\\\server\\share\\codex\") ;; literals: \\\\?\\UNC\\server\\share\\codex | \\\\s"
       ^ "erver\\share\\codex");
    ua "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" "sync"
      "-" "pure" "display_workspace_path" 1
      "eq(display_workspace_path(Path::new(r\"C:\\Users\\fcoury\\code\\codex\")) = r\"C:\\Users\\fcoury\\code\\codex\") ;; literals: C:\\Users\\fcoury\\code\\codex";
    ua "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" "sync"
      "-" "pure" "codex_new_thread_url" 1
      ("eq(codex_new_thread_url(r\"C:\\Users\\akuma\\repos\\koba\") = r\"codex:) ;; literals: C:\\Users\\akuma\\repos\\koba | codex://threads/new?path=C%3A%5CU"
       ^ "sers%5Cakuma%5Crepos%5Ckoba");
    ua "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" "sync"
      "-" "pure" "codex_new_thread_url" 1
      ("eq(codex_new_thread_url(r\"\\\\?\\C:\\Users\\akuma\\repos\\koba\") = r\"codex:) ;; literals: \\\\?\\C:\\Users\\akuma\\repos\\koba | codex://threads/new?path="
       ^ "%5C%5C%3F%5CC%3A%5CUsers%5Cakuma%5Crepos%5Ck\226\128\166");
    (* cli/src/exec_args_tests.rs *)
    ua "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" "sync"
      "-" "network/mock,snapshot" "command,turn" 3
      ("eq(help.kind() = clap::error::ErrorKind::DisplayHelp); snapshot(remote_help.trim()); snapshot(program_help.trim()) ;; idioms: expect_errx1 ;"
       ^ "; literals: codex | exec | --help | help should short-circuit | --remote <ADDR> | \\n | \010    --remote <ADDR>\010              Connect to an exis"
       ^ "ting app server.\226\128\166 | --cyber-access-program");
    (* cli/src/exec_server_args_tests.rs *)
    ua "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" "sync"
      "-" "network/mock,snapshot" "command" 2
      ("eq(help.kind() = ErrorKind::DisplayHelp); snapshot(help_text) ;; idioms: expect_errx1 ;; literals: exec-server | exit_on_stdin_close | proxy"
       ^ "_private_ips_via_upstream | codex | --help | help should exit before running the executor | \\n");
    (* cli/src/login.rs *)
    ua "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" "sync"
      "-" "network/mock,snapshot,auth-fixture" "config_server_sign_in_message,config_server_device_code_message" 2
      ("snapshot(codex_cloud_config::config_server_sign_in_message(\"https:); snapshot(config_server_device_code_message(&prompt)) ;; idioms: expect-"
       ^ "okx1 ;; literals: https://login.example/authorize | To sign in to the config server, open https://login.example/authorize | https://login.ex"
       ^ "ample/device | valid verification URL | ABCD-EFGH | To sign in to the config server, open https://login.example/device an\226\128\166");
    ua "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" "async"
      "-" "fs-temp,fs,process,network/mock,auth-fixture" "tempdir,without_managed_config_for_tests,load,let,managed_config_auth_manager,logout_config_server" 1
      ("eq(error.kind() = ErrorKind::WouldBlock) ;; idioms: expect_errx1, expect-okx1, unwrap-okx1 ;; literals: requirements.toml | \010[config_server]"
       ^ "\010base_url =  | \010[config_server.oauth]\010authorization_url =  | \010token_url =  | \010client_id =  | \010 | config server | first login still owns the "
       ^ "grant reservation");
    ua "cli/src/login.rs" "logout_config_server_respects_local_network_policy" "async"
      "-" "fs-temp,fs,network/mock" "tempdir,bind,without_managed_config_for_tests,logout_config_server" 2
      ("eq(error.to_string() = \"OAuth discovery failed\"); eq(listener .accept() .expect_err(\"logout discovery connected to a denied destination\") .k"
       ^ "in\226\128\166 = ErrorKind::WouldBlock) ;; idioms: expect_errx2 ;; literals: 127.0.0.1:0 | requirements.toml | \010[config_server]\010base_url =  | \010\010[applic"
       ^ "ation.network.domains]\010 |  =  | \010 | logout discovery should fail for a denied destination | OAuth discovery failed");
    ua "cli/src/login.rs" "clears_existing_auth_before_login" "async"
      "-" "fs-temp,auth-fixture" "tempdir,login_with_api_key,clear_existing_auth_before_login,transport_default_auth_route_config,load_auth_dot_json" 1
      "eq(auth = None) ;; idioms: expect-okx3 ;; literals: create temporary Codex home | <fixture-secret> | save existing auth | load auth after cleanup";
    ua "cli/src/login.rs" "formats_long_key" "sync"
      "-" "pure" "safe_format_key" 1
      "eq(safe_format_key(key) = \"sk-proj-***ABCDE\") ;; literals: <fixture-secret> | sk-proj-***ABCDE";
    ua "cli/src/login.rs" "short_key_returns_stars" "sync"
      "-" "pure" "safe_format_key" 1
      "eq(safe_format_key(key) = \"***\") ;; literals: <fixture-secret> | ***";
    (* cli/src/login_status_tests.rs *)
    ua "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" "sync"
      "-" "snapshot" "workload_identity_status" 1
      ("snapshot(workload_identity_status(Some(account))) ;; literals: user-one | workspace-one | service@example.com | \010    Logged in using workloa"
       ^ "d identity\010    ChatGPT principal ID: user\226\128\166");
    ua "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" "sync"
      "-" "snapshot" "workload_identity_status" 1
      ("snapshot(workload_identity_status(Some(account))) ;; literals: user-one | workspace-one | \010    Logged in using workload identity\010    ChatGPT"
       ^ " principal ID: user\226\128\166");
    ua "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" "sync"
      "-" "snapshot" "workload_identity_status" 1
      ("snapshot(workload_identity_status(Some(account))) ;; literals: service-account-one | project-one | \010    Logged in using workload identity\010  "
       ^ "  API service account ID: se\226\128\166");
    (* cli/src/login_storage_tests.rs *)
    ua "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" "sync"
      "-" "fs-temp,fs,snapshot,auth-fixture" "tempdir,fmt,create,with_default,login_with_api_key,read_to_string" 9
      ("eq(logs.lines().count() = 2); holds(failure.contains(\"failed to save auth to keyring, falling back to file storage\")); holds(failure.contain"
       ^ "s(\"failed to read secrets file\")); holds(logs.contains(\"credential storage file fallback completed\")); holds(logs.contains(\"fallback_reason="
       ^ "\\\"secure_error\\\"\")); holds(logs.contains(\"outcome=\\\"success\\\"\")); holds(!logs.contains(\"private-api-key\")); holds(!completion.contains(home."
       ^ "path().to_str().unwrap())); snapshot(logs.replace(secrets_path.to_str().unwrap(), \"[SECRETS_PATH\226\128\166) ;; idioms: unwrap_errx1, unwrap-okx4 ;; l"
       ^ "iterals: secrets | codex_auth.age | login.log | private-api-key | failed to save auth to keyring, falling back to file storage | {logs} | fa"
       ^ "iled to read secrets file | credential storage file fallback completed");
    ua "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" "sync"
      "-" "fs-temp,fs,snapshot,auth-fixture" "tempdir,login_with_api_key" 3
      ("holds(message.contains(&cause)); holds(!message.contains(\"private-api-key\")); snapshot(message .replace(secrets_path.to_str().unwrap(), \"[SE"
       ^ "CRETS_\226\128\166) ;; idioms: unwrap_errx2, unwrap-okx1 ;; literals: secrets | codex_auth.age | private-api-key | {message} | [SECRETS_PATH] | [OS_ERR"
       ^ "OR]");
    (* cli/src/marketplace_cmd.rs *)
    ua "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" "sync"
      "-" "pure" "try_parse_from" 6
      ("eq(sparse_before_source.source = \"owner/repo\"); eq(sparse_before_source.sparse_paths = vec![\"plugins/foo\"]); eq(sparse_after_source.source ="
       ^ " \"owner/repo\"); eq(sparse_after_source.sparse_paths = vec![\"plugins/foo\"]); eq(repeated_sparse.source = \"owner/repo\"); eq(repeated_sparse.sp"
       ^ "arse_paths = vec![\"plugins/foo\", \"skills/bar\"]) ;; idioms: unwrap-okx3 ;; literals: add | --sparse | plugins/foo | owner/repo | skills/bar");
    ua "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" "sync"
      "-" "pure" "try_parse_from" 2
      ("eq(upgrade_all.marketplace_name = None); eq(upgrade_one.marketplace_name.as_deref() = Some(\"debug\")) ;; idioms: unwrap-okx2 ;; literals: upg"
       ^ "rade | debug");
    ua "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" "sync"
      "-" "pure" "try_parse_from" 1
      "eq(remove.marketplace_name = \"debug\") ;; idioms: unwrap-okx1 ;; literals: remove | debug";
    (* cli/src/mcp_cmd_tests.rs *)
    ua "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" "sync"
      "-" "network/mock,auth-fixture" "try_parse_from" 3
      ("holds(!debug.contains(\"cli-secret-marker\")); holds(debug.contains(\"oauth_client_secret: Some(<redacted>)\")); eq(http.oauth_client_secret .as"
       ^ "_ref() .map(|secret| secret.as_str()) = Some(\"cli-secret-marker\")) ;; idioms: expect-okx2 ;; literals: mcp | add | private | --url | https:/"
       ^ "/example.com/mcp | --oauth-client-id | registered-client | --oauth-client-secret");
    ua "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" "sync"
      "-" "network/mock,auth-fixture" "try_parse_from" 2
      ("eq(error.kind() = clap::error::ErrorKind::MissingRequiredArgument); holds(!error.to_string().contains(\"cli-secret-marker\")) ;; idioms: expec"
       ^ "t_errx1 ;; literals: --url | https://example.com/mcp | --oauth-client-id | registered-client | mcp | add | private | --oauth-client-secret");
    ua "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" "async"
      "-" "fs,network/mock" "isolated_test_home,without_managed_config_for_tests,try_parse_from,from_str,read_to_string" 1
      ("eq(saved[\"mcp_servers\"][\"gateway\"] = user[\"mcp_servers\"][\"gateway\"]) ;; idioms: unwrap-okx1 ;; literals: unrelated_edits_leave_admin_helper_"
       ^ "grants_in_system_config | system.toml | header helper | https://example.com/mcp | HTTPS_PROXY | config.toml | mcp | add");
    ua "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" "async"
      "-" "fs,network/mock,time,auth-fixture" "isolated_test_home,bind,config_with_application_network,timeout,from_secs,run_add,http_add_args" 2
      ("eq(saved[\"mcp_servers\"][\"policy-probe\"][\"url\"].as_str() = Some(url.as_str())); eq(listener.accept().unwrap_err().kind() = std::io::ErrorKind"
       ^ "::WouldBlock) ;; idioms: unwrap_errx1 ;; literals: application_network_mcp_add_denies_initial_oauth_discovery_before_con\226\128\166 | 127.0.0.1:0 | ht"
       ^ "tps://{}/mcp | [application.network]\\n | config.toml | mcp_servers | policy-probe | url");
    ua "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" "async"
      "-" "network/mock,time" "isolated_test_home,start,given,any,config_with_application_network,timeout,from_secs" 1
      ("holds(requests.iter().any(|request| request.url.path() == \"/mcp\")) ;; idioms: expect-okx1 ;; literals: application_network_mcp_add_discovers"
       ^ "_when_policy_is_disabled | {}/mcp | [application.network]\\nenabled = false\\n | recorded requests | /mcp | the positive control must perform "
       ^ "real OAuth discovery");
    ua "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" "async"
      "-" "network/mock,time,auth-fixture" "isolated_test_home,bind,config_with_application_network,timeout,from_secs,run_login" 4
      ("holds(server.enabled); holds(server.disabled_reason.is_none()); holds(message.contains(\"destination denied by application network policy\"));"
       ^ " eq(listener.accept().unwrap_err().kind() = std::io::ErrorKind::WouldBlock) ;; idioms: expect_errx1, unwrap_errx1 ;; literals: application_n"
       ^ "etwork_mcp_login_denies_even_an_allowed_mcp_server | 127.0.0.1:0 | https://{}/mcp | [application.network]\\n[mcp_servers.policy-probe.identit"
       ^ "y]\\nurl = {ur\226\128\166 | [mcp_servers.policy-probe]\\nurl = {url:?}\\n | policy-probe | MCP identity allowlist must permit this server | MCP permissio"
       ^ "n must not override application network restrictions");
    ua "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" "async"
      "-" "network/mock,time" "isolated_test_home,bind,config_with_application_network,timeout,from_secs" 2
      ("holds(matches!( timeout(Duration::from_secs(2), client.get(&url).send()).await?, Err(HttpError::Policy(NetworkPolicyDenied::Destination\226\128\166); e"
       ^ "q(listener.accept().unwrap_err().kind() = std::io::ErrorKind::WouldBlock) ;; idioms: unwrap_errx1 ;; literals: application_network_loader_de"
       ^ "nies_unlisted_destination_before_connect | 127.0.0.1:0 | https://{}/must-not-connect | [application.network.domains]\\n'allowed.example' = 'a"
       ^ "llow'\\n | https://allowed.example/v1");
    ua "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" "async"
      "-" "network/mock,time" "isolated_test_home,bind,config_with_application_network,let,timeout,from_secs,drop" 2
      ("holds(response.is_err()); holds(!matches!(response, Err(HttpError::Policy(_)))) ;; idioms: is_errx1 ;; literals: application_network_loader_"
       ^ "allows_listed_https_destination_to_connect | 127.0.0.1:0 | https://{}/allowed | [application.network.domains]\\n'127.0.0.1' = 'allow'\\n | the"
       ^ " raw listener cannot complete TLS");
    ua "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" "async"
      "-" "pure" "isolated_test_home,config_with_application_network" 2
      ("holds(message.contains(\"requirements.toml\")); holds(message.contains(\"application.network.domains requires exact ASCII domain names\")) ;; id"
       ^ "ioms: expect_errx1 ;; literals: application_network_loader_rejects_malformed_managed_policy | [application.network.domains]\\n'*.example.com'"
       ^ " = 'allow'\\n | invalid application policy must not load as unrestricted | {error:#} | requirements.toml | {message} | application.network.do"
       ^ "mains requires exact ASCII domain names");
    (* cli/src/mcp_login_tests.rs *)
    ua "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" "sync"
      "-" "network/mock" "read_callback_line" 1
      ("eq(read_callback_line(Cursor::new(input)).expect(\"read callback URL\") = \"https:) ;; idioms: expect-okx1 ;; literals: https://example.test/ca"
       ^ "llback?code=abc\\r\\n | https://example.test/callback?code=abc | read callback URL");
    ua "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" "sync"
      "-" "pure" "read_callback_line" 4
      ("eq(read_callback_line(Cursor::new(format!(\"{maximum_input}\\r\\n\"))).expect(\"bounded input\") = maximum_input); eq(read_callback_line(Cursor::n"
       ^ "ew(input)) .unwrap_err() .to_string() = \"OAuth callback URL exceeds 64 KiB\"); eq(read_callback_line(Cursor::new(\"\")).unwrap_err().to_string("
       ^ ") = \"No OAuth callback URL received before input closed\"); eq(format!( \"{:?}\", read_callback_line(Cursor::new(b\"sensitive\\xff\")).unwrap_err("
       ^ ") ) = \"OAuth callback URL must be valid UTF-8\") ;; idioms: unwrap_errx3, expect-okx1 ;; literals: s | {maximum_input}\\r\\n | bounded input | "
       ^ "OAuth callback URL exceeds 64 KiB | No OAuth callback URL received before input closed | {:?} | sensitive\\xff | OAuth callback URL must be v"
       ^ "alid UTF-8");
    (* cli/src/plugin_cmd_tests.rs *)
    ua "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" "sync"
      "-" "pure" "write_plugin_list" 0
      "no assert macro; outcome pinned by unwrap-okx1";
    ua "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" "sync"
      "-" "pure" "write_plugin_list" 2
      "eq(error.kind() = kind); eq(error.to_string() = \"output failed\") ;; idioms: unwrap_errx1, unwrap-okx1 ;; literals: output failed";
    (* cli/src/remote_control_cmd.rs *)
    ua "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" "sync"
      "-" "pure" "remote_control_start_human_message,remote_control_status" 4
      ("eq(remote_control_start_human_message(&remote_control_status( RemoteControlConnectionStatus:\226\128\166 = \"This machine is available for remote contro"
       ^ "l as owen-mbp.\"); eq(remote_control_start_human_message(&remote_control_status( RemoteControlConnectionStatus:\226\128\166 = \"Remote control is enabled"
       ^ " on owen-mbp and still connecting.\"); eq(remote_control_start_human_message(&remote_control_status( RemoteControlConnectionStatus:\226\128\166 = \"Remot"
       ^ "e control is enabled on owen-mbp but the connection is errored.\"); eq(remote_control_start_human_message(&remote_control_status( RemoteContr"
       ^ "olConnectionStatus:\226\128\166 = \"Remote control is disabled on owen-mbp.\") ;; idioms: expect_errx2, expect-okx2 ;; literals: connected message | This"
       ^ " machine is available for remote control as owen-mbp. | connecting message | Remote control is enabled on owen-mbp and still connecting. | e"
       ^ "rrored status should fail | Remote control is enabled on owen-mbp but the connection is errored. | disabled status should fail | Remote cont"
       ^ "rol is disabled on owen-mbp.");
    ua "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" "sync"
      "-" "pure" "remote_control_status,remote_control_start_human_lines" 2
      ("eq(remote_control_start_human_lines(&summary, RemoteControlHumanOutputMode::Foreground) .exp\226\128\166 = vec![ \"This machine is available for remote "
       ^ "control as owen-mbp.\".to_string(), \"Press Ctrl-C to stop.\".to_str\226\128\166); eq(remote_control_start_human_lines(&summary, RemoteControlHumanOutputM"
       ^ "ode::Daemon) .expect(\226\128\166 = vec![\"This machine is available for remote control as owen-mbp.\".to_string()]) ;; idioms: expect-okx2 ;; literals: "
       ^ "foreground lines | This machine is available for remote control as owen-mbp. | Press Ctrl-C to stop. | daemon lines");
    ua "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" "sync"
      "-" "network/mock" "daemon_app_server_human_lines,daemon_ready_output" 1
      ("eq(daemon_app_server_human_lines( &daemon_ready_output(RemoteControlConnectionStatus::Connec\226\128\166 = vec![ \"Daemon used app-server:\".to_string(),"
       ^ " \" path: /opt/codex/bin/codex\".to_string(), \" version: 1.0.0\".to_\226\128\166) ;; literals: Daemon used app-server: |   path: /opt/codex/bin/codex |   "
       ^ "version: 1.0.0");
    ua "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" "sync"
      "-" "network/mock" "remote_control_status,to_value,foreground,daemon_ready_output,daemon" 2
      ("eq(serde_json::to_value(RemoteControlStartJsonOutput::foreground( &foreground_summary )) .ex\226\128\166 = json!({ \"mode\": \"foreground\", \"status\": \"con"
       ^ "nected\", \"serverName\": \"owen-mbp\", \"environmentId\": \"env_test\", \"\226\128\166); eq(serde_json::to_value(RemoteControlStartJsonOutput::daemon(&daemon_ou"
       ^ "tput)) .expect(\"daemo\226\128\166 = json!({ \"mode\": \"daemon\", \"status\": \"connected\", \"serverName\": \"owen-mbp\", \"environmentId\": \"env_test\", \"time\226\128\166) ;; "
       ^ "idioms: expect-okx2 ;; literals: foreground JSON | mode | foreground | status | connected | serverName | owen-mbp | environmentId");
    ua "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" "sync"
      "-" "pure" "print_remote_control_start_output,daemon_ready_output" 1
      ("eq(print_remote_control_start_output( &daemon_ready_output(RemoteControlConnectionStatus::Er\226\128\166 = \"Remote control is enabled on owen-mbp but t"
       ^ "he connection is errored.\") ;; idioms: expect_errx1 ;; literals: errored daemon status should fail | Remote control is enabled on owen-mbp b"
       ^ "ut the connection is errored.");
    ua "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" "sync"
      "-" "pure" "format_remote_control_pairing_output,pairing_response" 1
      ("eq(format_remote_control_pairing_output( &pairing_response(Some(\"ABCD-EFGH\")), /*json*/ fals\226\128\166 = \"Pairing code: ABCD-EFGH\") ;; idioms: expect"
       ^ "-okx1 ;; literals: ABCD-EFGH | manual pairing output | Pairing code: ABCD-EFGH");
    ua "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" "sync"
      "-" "pure" "format_remote_control_pairing_output,pairing_response" 1
      ("eq(serde_json::from_str::<serde_json::Value>(&output).expect(\"valid JSON\") = json!({ \"pairingCode\": \"pairing-code\", \"manualPairingCode\": \"AB"
       ^ "CD-EFGH\", \"environmentId\": \"env_test\", \"expire\226\128\166) ;; idioms: expect-okx2 ;; literals: ABCD-EFGH | pairing JSON output | valid JSON | pairingC"
       ^ "ode | pairing-code | manualPairingCode | environmentId | env_test");
    ua "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" "sync"
      "-" "pure" "format_remote_control_pairing_output,pairing_response" 1
      ("eq(format_remote_control_pairing_output( &pairing_response(/*manual_pairing_code*/ None), /*\226\128\166 = \"remote-control pairing response did not inc"
       ^ "lude a manual pairing code\") ;; idioms: expect_errx1 ;; literals: missing manual pairing code should fail | remote-control pairing response "
       ^ "did not include a manual pairing code");
    ua "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" "async"
      "-" "process,network/mock,time" "spawn,let,channel,timeout,from_secs,wait_for_foreground_app_server" 0
      ("no assert macro; outcome pinned by expect-okx3 ;; literals: send stop signal | foreground wait should return after stop signal | stop signal"
       ^ " should shut down cleanly");
    ua "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" "async"
      "-" "process,network/mock,time" "spawn,let,channel,timeout,from_secs,wait_for_foreground_remote_control_start" 1
      ("holds(matches!(startup, ForegroundStartupResult::Stopped)) ;; idioms: expect-okx2 ;; literals: send stop signal | foreground startup wait sh"
       ^ "ould return after stop signal");
    ua "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" "async"
      "-" "process,network/mock,time" "spawn,other,let,channel,timeout,from_secs,wait_for_foreground_remote_control_start" 1
      ("eq(error.to_string() = \"foreground app-server exited before remote control became ready\") ;; idioms: expect-okx1 ;; literals: startup failed"
       ^ " before socket bind | foreground startup wait should return after app-server exits | expected app-server exit before ready | foreground app-"
       ^ "server exited before remote control became ready");
    (* cli/src/sandbox_setup.rs *)
    ua "cli/src/sandbox_setup.rs" "parses_managed_user_identity" "sync"
      "-" "process" "try_parse_from" 4
      ("holds(command.elevated_sandbox_level); eq(command.user.as_deref() = Some(r\"DOMAIN\\alice\")); holds(!command.current_user); eq(command.codex_h"
       ^ "ome.as_deref() = Some(std::path::Path::new(r\"C:\\Users\\alice\\.codex\"))) ;; idioms: expect-okx1 ;; literals: setup | --elevated | --user | DOM"
       ^ "AIN\\\\alice | --codex-home | C:\\Users\\alice\\.codex | parse | DOMAIN\\alice");
    ua "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" "sync"
      "-" "process" "try_parse_from" 1
      "eq(err.kind() = clap::error::ErrorKind::MissingRequiredArgument) ;; idioms: expect_errx1 ;; literals: setup | --elevated | parse should fail";
    ua "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" "sync"
      "-" "process" "try_parse_from" 1
      ("eq(err.kind() = clap::error::ErrorKind::MissingRequiredArgument) ;; idioms: expect_errx1 ;; literals: setup | --elevated | --user | DOMAIN\\\\"
       ^ "alice | parse should fail");
    ua "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" "sync"
      "-" "pure" "parse_setup_command" 1
      ("eq(command.user.as_deref() = Some(r\"DOMAIN\\alice\")) ;; idioms: expect-okx2 ;; literals: setup | --elevated | --user | DOMAIN\\alice | --codex"
       ^ "-home | C:\\Users\\alice\\.codex | parse | setup command");
    ua "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" "sync"
      "-" "pure" "parse_setup_command" 1
      "holds(command.is_none()) ;; idioms: expect-okx1 ;; literals: echo | hello | parse";
    (* cli/src/wsl_paths.rs *)
    ua "cli/src/wsl_paths.rs" "win_to_wsl_basic" "sync"
      "-" "pure" "win_path_to_wsl" 3
      ("eq(win_path_to_wsl(r\"C:\\Temp\\codex.zip\").as_deref() = Some(\"/mnt/c/Temp/codex.zip\")); eq(win_path_to_wsl(\"D:/Work/codex.tgz\").as_deref() = S"
       ^ "ome(\"/mnt/d/Work/codex.tgz\")); holds(win_path_to_wsl(\"/home/user/codex\").is_none()) ;; literals: C:\\Temp\\codex.zip | /mnt/c/Temp/codex.zip |"
       ^ " D:/Work/codex.tgz | /mnt/d/Work/codex.tgz | /home/user/codex");
    ua "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" "sync"
      "-" "pure" "normalize_for_wsl" 1
      "eq(normalize_for_wsl(\"/home/u/x\") = \"/home/u/x\") ;; literals: /home/u/x";
    (* arg0/src/janitor_tests.rs *)
    ua "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" "sync"
      "-" "fs-temp,fs" "tempdir,create_dir,read_dir,create,janitor_cleanup" 2
      ("holds(janitor_cleanup(root.path()).is_err()); eq(remaining = vec![broken]) ;; idioms: is_errx1, expect-okx1 ;; literals: one | two | three |"
       ^ " first helper directory | helper | stale helper");
    ua "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" "sync"
      "cfg(windows)" "fs-temp,fs" "tempdir,create_dir,read_dir,create,options,janitor_cleanup,drop" 3
      ("holds(janitor_cleanup(root.path()).is_err()); holds(helper.is_file()); holds(!stale.exists()) ;; idioms: is_errx1, expect-okx2 ;; literals: "
       ^ "one | two | first helper directory | second helper directory | helper.bat");
    ua "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" "sync"
      "cfg(windows)" "fs-temp,fs" "tempdir,create_dir,create,janitor_cleanup,drop" 2
      "holds(dir.is_dir()); holds(!dir.exists()) ;; literals: initializing";
    (* arg0/src/lib.rs *)
    ua "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" "sync"
      "cfg(windows)" "fs-temp,fs,env,process,platform" "var_os,copy_executable,windows_batch_executable_path" 1
      "eq(output.status.code() = Some(37)) ;; literals: \231\148\168\230\136\183 | .codex | tmp | arg0 | bin | SystemRoot | missing Windows system root | System32";
    ua "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" "sync"
      "cfg(windows)" "platform" "windows_batch_executable_path" 1
      ("eq(super::windows_batch_executable_path( Path::new(r\"D:\\Tools\\codex.exe\"), Path::new(r\"C:\\Us\226\128\166 = r\"D:\\Tools\\codex.exe\") ;; literals: D:\\Tools"
       ^ "\\codex.exe | C:\\Users\\person\\.codex\\tmp\\arg0");
    ua "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" "sync"
      "-" "fs-temp,platform" "create_lock,linux_sandbox_exe_path" 1
      ("eq(linux_sandbox_exe_path(Some(&path_entry), Some(PathBuf::from(\"/usr/bin/codex\"))) = Some(alias_path)) ;; literals: codex-linux-sandbox | /"
       ^ "usr/bin/codex");
    ua "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" "sync"
      "-" "pure" "package_path_test_fixture,path_env_with_package_path_dir,path_env_with_entry,split_paths" 1
      ("eq(std::env::split_paths(&updated_path).collect::<Vec<_>>() = vec![ fixture.arg0_dir, fixture.path_dir.as_path().to_path_buf(), fixture.exis"
       ^ "ting_dir ]) ;; idioms: expect-okx1 ;; literals: package path dir should update PATH");
    ua "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" "sync"
      "-" "snapshot" "validate_codex_home_for_aliases" 2
      ("eq(error.kind() = std::io::ErrorKind::InvalidInput); snapshot(error.to_string()) ;; idioms: expect_errx1 ;; literals: /system-temp/codex | /"
       ^ "system-temp | temporary Codex home should be rejected | Cannot create Codex helper binaries because CODEX_HOME resolves to  |  under the sys"
       ^ "tem temporary directory  | . Set CODEX_HOME to an existing writable directory outside the system\226\128\166");
    ua "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" "sync"
      "-" "pure" "package_path_test_fixture,let,prepare_path_env_var_with_aliases,split_paths,other" 3
      ("eq(std::env::split_paths( &path_for_aliases.expect(\"package PATH should be passed to alias s\226\128\166 = vec![ fixture.path_dir.as_path().to_path_buf"
       ^ "(), fixture.existing_dir.clone() ]); holds(path_entry_guard.is_none()); eq(std::env::split_paths(&updated_path_env_var).collect::<Vec<_>>() "
       ^ "= vec![ fixture.path_dir.as_path().to_path_buf(), fixture.existing_dir ]) ;; idioms: expect-okx2 ;; literals: package PATH should be passed "
       ^ "to alias setup | alias setup failed | package PATH should survive alias setup failure");
    ua "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" "sync"
      "-" "fs-temp,fs,platform" "create_lock,build_runtime,run_main_with_arg0_guard,yield_now" 1
      ("holds(!temp_path.exists()) ;; literals: codex-helper-alias | /usr/bin/codex | alias path disappeared before main future was polled: {} | ali"
       ^ "as path disappeared while main future was running: {}");
    ua "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" "sync"
      "-" "fs-temp,fs,platform" "tempdir,create_lock,let,prepare_aliases_in_home,janitor_cleanup" 4
      ("holds(!own_root.join(\"codex-arg0-existing\").exists()); eq([&foreign_root, &legacy_root] .map(|root| fs::read(root.join(\"codex-arg0-existing/"
       ^ "helper\"\226\128\166 = vec![b\"keep foreign helpers\".to_vec(); 2]); holds(helper.is_file()); eq(fs::read(foreign_root.join(\"codex-arg0-existing/helper\"))"
       ^ "? = b\"keep foreign helpers\") ;; literals: tmp | arg0-{} | linux | windows | arg0-{foreign_os} | arg0 | codex-arg0-existing | helper");
    ua "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" "sync"
      "-" "fs-temp,fs" "tempdir,create_dir,janitor_cleanup" 1
      "holds(dir.exists()) ;; literals: no-lock";
    ua "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" "sync"
      "-" "fs-temp,fs" "tempdir,create_dir,create_lock,janitor_cleanup" 1
      "holds(dir.exists()) ;; literals: locked";
    ua "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" "sync"
      "-" "fs-temp,fs" "tempdir,create_dir,create_lock,janitor_cleanup,read_dir" 1
      "eq(fs::read_dir(root.path())?.count() = 0) ;; literals: stale";
  ]

let subcommands_assertion_case_count = List.length subcommands_assertion_cases
let subcommands_assertion_macro_count =
  List.fold_left (fun acc c -> acc + c.ua_assertions) 0 subcommands_assertion_cases
