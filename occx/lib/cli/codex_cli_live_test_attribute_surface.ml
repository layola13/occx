(* Cli completeness deepening round 24: live-test
   attribute surface (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   2 and 4-10, 14-16, 20 and 22 pinned the 424 live
   cases (doctor 18 + integration 270 + exec 136)
   by outcome, failure channel, stimulus, expected
   output, exit status, filesystem fixture, JSON,
   process lifecycle, network, environment,
   configuration, fixture/helper definitions and
   imports -- but the attribute layer every case,
   helper and file stands under was never
   transcribed as its own surface (round 2 recorded
   only the per-case kind and cfg gate).  Scope is
   all 67 live-test .rs files (63 round-2 registry
   files + 4 support files).  This module
   transcribes every attribute 1:1 in file/line
   order (string/comment/raw-string aware; an
   independent line-anchored census reconciles
   exactly: 579 outer attributes, and the 31 inner
   #![...] attributes are precisely what that
   census cannot see): 610 attributes in 66 files;
   only cli/tests/common/remote_exec.rs carries
   none.

   - Heads: tokio::test 284, cfg 162, test 140,
     allow 12, path 7, derive 3, cfg_attr 2; zero
     census ignore (the only ignores ride inside
     the 2 cfg_attr), should_panic, doc, inline,
     must_use, deprecated, non_exhaustive and every
     other attribute -- the live suite annotates
     with exactly seven heads, 32 distinct bodies.
   - Test attributes are the registry: test 140 +
     tokio::test 284 = 424, target fn set equal to
     the round-2 live_cases exactly, kind agreement
     per case (Sync 140, Tokio_current 189,
     Tokio_multi 95 = worker_threads 2 x89, 4 x5,
     1 x1; doctor 9/2/7, integration 91/163/16,
     exec 40/24/72).  No case is stacked with
     anything but cfg (47 cfg-gated cases, matching
     round 2: cfg(unix) 32, linux 4,
     not(windows-target) 4, any(linux, macos) 2,
     windows 2, macos 2, debug_assertions 1) or
     cfg_attr(windows, ignore = ...) x2, the sole
     multiline attributes, reasons verbatim.
   - Inner attributes 31 in 25 files: cfg 19
     whole-file gates (cfg(unix) 7,
     cfg(not(target_os = "windows")) 7,
     any(linux, macos) 2, windows/linux/macos 1
     each) and allow 12 (clippy::unwrap_used 10,
     expect_used 1 in exec/tests/all.rs,
     unwrap_used + unused_imports 1); 6 exec suite
     files carry both.  Every allow is inner --
     no item-level lint suppression anywhere.
   - Outer cfg 143 by target: fn 57 (47 cases +
     10 helpers, sandbox_available twice under
     macos/linux), let 29, use 21, if 10, expr 6,
     block 4, macro 3, mod 3, const 2 (the
     LOOPBACK pair), tuple element 2, statement 2,
     enum variant 1, match arm 1, enum 1, impl 1.
     13 distinct cfg bodies, heaviest cfg(unix) 69
     of 162, then linux 23, macos 19.  Complementary
     cfg pairs on same-named let/const (elevated,
     home, argv, root, LOOPBACK) are alternatives,
     not stacks, and are not flagged stacked.
   - Stacking: 51 adjacent outer pairs (102
     attributes), never a triple: cfg + tokio::test
     22, tokio::test + cfg 18, cfg + test 7,
     cfg + path 2 (exec_server pid_namespace,
     queue remote_exec_support; the other two
     #[path] under a whole-file inner cfg are not
     stacks), test/tokio::test + cfg_attr 1 each.
     path 7 all target mod, common/remote_exec.rs
     mounted twice; derive 3 (2 enum, 1 struct,
     one fn-parented inside a case).
   - Placement: top-level 551, fn-parented 58
     (cfg 57 + the fn-local derive), enum-parented
     1 (the cfg(unix) QueueResponse variant).
     Domains: integration 380 in 39 files, exec
     194 in 22, doctor 30 in 2, support 6 in 3
     (support carries no test attribute).
     Heaviest file daemon_startup.rs 54, then
     plugin_cli.rs 41.

   Detail is the attribute body with whitespace
   normalized; name is the head path; target is
   the annotated item/statement (crate for inner).
   Flags: i = inner, a = parenthesized args,
   e = name = value form, m = multiline,
   s = stacked with an adjacent outer attribute.
   Goldens pin every aggregate, the 66 = 63
   registry + 3 support file relation, exact
   test-target set and kind agreement against the
   round-2 registry, stacking, parenting and
   shape/flag agreement.  Nothing here expands an
   attribute; correctness replay of the 424 stays
   with the differential loop.

   Reuse: no ococ code carried verbatim and no
   ococ overlap found to register (ococ has no
   codex live-test surface); attribute data is
   upstream semantics copied 1:1, no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

type attribute_kind =
  | Test_attr
  | Tokio_test_attr
  | Cfg_gate
  | Cfg_attr_gate
  | Allow_attr
  | Path_attr
  | Derive_attr
  | Other_attr

type attribute_domain =
  | Doctor_attr
  | Integration_attr
  | Exec_attr
  | Support_attr

type live_attribute_item = {
  la_file : string;
  la_kind : attribute_kind;
  la_name : string; (* head path *)
  la_parent : string;
      (* "" = top-level, else "fn:<enclosing fn>" etc. *)
  la_line : int;
  la_end_line : int;
  la_target : string;
      (* annotated item/statement, "crate" if inner *)
  la_flags : string; (* i inner, a args, e eq, m multi, s stacked *)
  la_detail : string; (* normalized attribute body *)
}

let la file kind name parent line end_line target flags detail =
  {
    la_file = file;
    la_kind = kind;
    la_name = name;
    la_parent = parent;
    la_line = line;
    la_end_line = end_line;
    la_target = target;
    la_flags = flags;
    la_detail = detail;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_attr
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_attr
  else if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_attr
  else Integration_attr

let live_attribute_items =
  [


    (* cli/tests/app_server.rs *)
    la "cli/tests/app_server.rs" Test_attr "test" "" 26 26 "fn:strict_config_rejects_unknown_config_fields_for_app_server" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 45 45 "fn:startup_helpers_report_unknown_overrides_as_json" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 69 69 "fn:app_server_preserves_config_overrides_across_subcommand" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 87 87 "fn:agents_accept_interactive_configuration_overrides" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 113 113 "fn:agents_reject_inputs_that_cannot_be_applied" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 159 159 "fn:app_server_respects_nonempty_log_filters_for_migration_warnings" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 175 175 "fn:app_server_emits_json_info_events" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 197 197 "fn:managed_daemon_rejects_the_server_login_method" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 214 214 "fn:app_server_loads_the_catalog_relative_to_the_launch_directory" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 236 236 "fn:app_server_selects_a_configured_model_provider" "" "test";
    la "cli/tests/app_server.rs" Tokio_test_attr "tokio::test" "" 260 260 "fn:app_server_uses_the_selected_credential_store_in_startup_config" "" "tokio::test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 293 293 "fn:app_server_log_dir_is_relative_to_the_launch_directory" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 324 324 "fn:app_server_warns_when_explicit_log_dir_is_a_file" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 342 342 "fn:tui_without_daemon_explains_log_dir_paths_without_a_restart" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 381 381 "fn:tui_groups_model_and_file_guidance_into_one_warning" "" "test";
    la "cli/tests/app_server.rs" Cfg_gate "cfg" "fn:tui_groups_model_and_file_guidance_into_one_warning" 402 402 "let:elevated" "a" "cfg(windows)";
    la "cli/tests/app_server.rs" Cfg_gate "cfg" "fn:tui_groups_model_and_file_guidance_into_one_warning" 404 404 "let:elevated" "a" "cfg(not(windows))";
    la "cli/tests/app_server.rs" Test_attr "test" "" 413 413 "fn:exec_explains_how_to_keep_the_same_paths" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 429 429 "fn:app_server_keeps_sqlite_logs_in_overridden_sqlite_home" "" "test";
    la "cli/tests/app_server.rs" Cfg_gate "cfg" "" 456 456 "fn:app_server_preserves_the_existing_sqlite_logs_symlink" "as" "cfg(unix)";
    la "cli/tests/app_server.rs" Test_attr "test" "" 457 457 "fn:app_server_preserves_the_existing_sqlite_logs_symlink" "s" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 487 487 "fn:print_startup_config_preserves_project_login_restrictions" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 521 521 "fn:print_startup_config_rejects_sign_out_with_environment_access_token" "" "test";
    la "cli/tests/app_server.rs" Test_attr "test" "" 543 543 "fn:print_startup_config_validates_configuration" "" "test";
    la "cli/tests/app_server.rs" Tokio_test_attr "tokio::test" "" 581 581 "fn:print_startup_config_is_independent_of_a_locked_history_database" "" "tokio::test";

    (* cli/tests/app_server_daemon.rs *)
    la "cli/tests/app_server_daemon.rs" Cfg_gate "cfg" "" 2 2 "crate" "ia" "cfg(unix)";
    la "cli/tests/app_server_daemon.rs" Path_attr "path" "" 4 4 "mod:support" "e" "path = \"app_server_daemon/support.rs\"";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 22 22 "fn:managed_daemon_restarts_from_deleted_working_directory" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 79 79 "fn:bootstrap_updater_is_ready_in_deep_codex_home" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 105 105 "fn:bootstrap_reports_updater_bind_failure" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 125 125 "fn:start_applies_feature_overrides_only_when_launching" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 161 161 "fn:explicit_restart_applies_feature_overrides_and_preserves_saved_settings" "" "test";
    la "cli/tests/app_server_daemon.rs" Cfg_gate "cfg" "" 255 255 "fn:managed_identity_survives_locale_and_timezone_changes" "as" "cfg(any(target_os = \"linux\", target_os = \"macos\"))";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 256 256 "fn:managed_identity_survives_locale_and_timezone_changes" "s" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 348 348 "fn:package_ownership_check_does_not_start_an_updater" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 371 371 "fn:managed_starts_ensure_one_updater_and_recover_a_missing_one" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 431 431 "fn:managed_start_succeeds_when_updater_record_is_invalid" "" "test";
    la "cli/tests/app_server_daemon.rs" Cfg_gate "cfg" "" 445 445 "fn:wall_clock_shift_keeps_server_and_updater_managed" "as" "cfg(any(target_os = \"linux\", target_os = \"macos\"))";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 446 446 "fn:wall_clock_shift_keeps_server_and_updater_managed" "s" "test";
    la "cli/tests/app_server_daemon.rs" Cfg_gate "cfg" "" 474 474 "fn:managed_daemon_and_updater_start_with_busybox_ps" "as" "cfg(target_os = \"linux\")";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 475 475 "fn:managed_daemon_and_updater_start_with_busybox_ps" "s" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 513 513 "fn:managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 551 551 "fn:restart_applies_saved_updater_preference" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 583 583 "fn:unmanaged_app_server_does_not_launch_updater" "" "test";
    la "cli/tests/app_server_daemon.rs" Test_attr "test" "" 621 621 "fn:manual_update_rejects_an_unowned_installation" "" "test";

    (* cli/tests/app_server_daemon/package.rs *)
    la "cli/tests/app_server_daemon/package.rs" Cfg_gate "cfg" "" 3 3 "crate" "ia" "cfg(unix)";
    la "cli/tests/app_server_daemon/package.rs" Derive_attr "derive" "" 15 15 "enum:InitialDaemon" "a" "derive(Clone, Copy, PartialEq, Eq)";
    la "cli/tests/app_server_daemon/package.rs" Test_attr "test" "" 206 206 "fn:packaged_daemon_start_and_explicit_replacement" "" "test";
    la "cli/tests/app_server_daemon/package.rs" Test_attr "test" "" 211 211 "fn:packaged_daemon_restart_seeds_local_package" "" "test";
    la "cli/tests/app_server_daemon/package.rs" Test_attr "test" "" 216 216 "fn:packaged_daemon_bootstrap_seeds_local_package" "" "test";
    la "cli/tests/app_server_daemon/package.rs" Test_attr "test" "" 221 221 "fn:packaged_daemon_explicit_replacement_migrates_running_legacy" "" "test";

    (* cli/tests/app_server_daemon/support.rs *)
    la "cli/tests/app_server_daemon/support.rs" Cfg_gate "cfg" "fn:new" 41 41 "block" "a" "cfg(all(target_os = \"macos\", target_arch = \"x86_64\"))";
    la "cli/tests/app_server_daemon/support.rs" Cfg_gate "cfg" "fn:new" 55 55 "if:std::fs::hard_link" "a" "cfg(not(all(target_os = \"macos\", target_arch = \"x86_64\")))";

    (* cli/tests/app_server_daemon_windows.rs *)
    la "cli/tests/app_server_daemon_windows.rs" Cfg_gate "cfg" "" 2 2 "crate" "ia" "cfg(windows)";
    la "cli/tests/app_server_daemon_windows.rs" Test_attr "test" "" 13 13 "fn:winget_package_starts_and_reselects_daemon" "" "test";

    (* cli/tests/app_server_proxy.rs *)
    la "cli/tests/app_server_proxy.rs" Tokio_test_attr "tokio::test" "" 10 10 "fn:pipes_stdin_and_stdout_through_socket" "" "tokio::test";

    (* cli/tests/arg0_dispatch.rs *)
    la "cli/tests/arg0_dispatch.rs" Cfg_gate "cfg" "" 2 2 "crate" "ia" "cfg(target_os = \"linux\")";
    la "cli/tests/arg0_dispatch.rs" Test_attr "test" "" 4 4 "fn:fd_launch_dispatches_to_linux_sandbox" "" "test";

    (* cli/tests/cloud_config.rs *)
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 182 182 "fn:list_and_get_resolve_cloud_managed_mcp_without_writing_user_config" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 213 213 "fn:login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 417 417 "fn:add_and_remove_preserve_cloud_managed_resources" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 493 493 "fn:tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection" "" "tokio::test";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 541 541 "fn:startup_config_loads_managed_policy_or_reports_cloud_failure" "" "tokio::test";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 589 589 "fn:startup_config_sign_out_reloads_policy_without_starting_runtime" "" "tokio::test";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 656 656 "fn:supplied_tokens_fetch_managed_policy_for_consumption_workspaces" "" "tokio::test";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 725 725 "fn:remote_exec_server_loads_cloud_provider_with_chatgpt_auth" "" "tokio::test";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 740 740 "fn:remote_exec_server_api_key_skips_chatgpt_cloud_config" "" "tokio::test";
    la "cli/tests/cloud_config.rs" Tokio_test_attr "tokio::test" "" 752 752 "fn:remote_exec_server_cloud_policy_denies_registration" "" "tokio::test";

    (* cli/tests/daemon_startup.rs *)
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 15 15 "fn:check_terminal_resume_procfs" "a" "cfg(target_os = \"linux\")";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 47 47 "fn:auto_daemon_start_attaches_to_shared_server" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 48 48 "fn:auto_daemon_start_attaches_to_shared_server" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 53 53 "fn:terminal_resume_reports_the_native_executable_and_clears_on_quit" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 54 54 "fn:terminal_resume_reports_the_native_executable_and_clears_on_quit" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 59 59 "fn:agents_can_offer_restart_for_managed_daemon" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 60 60 "fn:agents_can_offer_restart_for_managed_daemon" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 65 65 "fn:agents_no_daemon_uses_embedded_even_with_a_running_daemon" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 66 66 "fn:agents_no_daemon_uses_embedded_even_with_a_running_daemon" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 71 71 "fn:signed_out_custom_oss_provider_skips_a_running_daemon" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 72 72 "fn:signed_out_custom_oss_provider_skips_a_running_daemon" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 77 77 "fn:signed_out_configured_oss_provider_skips_daemon_auto_start" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 78 78 "fn:signed_out_configured_oss_provider_skips_daemon_auto_start" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 83 83 "fn:agents_defers_launch_directory_trust_until_starting_a_task" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 84 84 "fn:agents_defers_launch_directory_trust_until_starting_a_task" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 89 89 "fn:agents_cancels_folder_consent_when_daemon_restarts" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 90 90 "fn:agents_cancels_folder_consent_when_daemon_restarts" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 95 95 "fn:startup_folder_consent_explains_connection_loss" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 96 96 "fn:startup_folder_consent_explains_connection_loss" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 101 101 "fn:discovered_managed_daemon_can_restart_with_auto_start_disabled" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 102 102 "fn:discovered_managed_daemon_can_restart_with_auto_start_disabled" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 107 107 "fn:incompatible_daemon_can_cancel" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 108 108 "fn:incompatible_daemon_can_cancel" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 113 113 "fn:incompatible_daemon_can_run_embedded" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 114 114 "fn:incompatible_daemon_can_run_embedded" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 119 119 "fn:incompatible_daemon_can_restart_with_confirmed_settings" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 120 120 "fn:incompatible_daemon_can_restart_with_confirmed_settings" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 125 125 "fn:fresh_daemon_requires_confirmation_to_disable_shared_features" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 126 126 "fn:fresh_daemon_requires_confirmation_to_disable_shared_features" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 131 131 "fn:stopped_daemon_requires_confirmation_to_disable_persisted_features" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 132 132 "fn:stopped_daemon_requires_confirmation_to_disable_persisted_features" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 137 137 "fn:daemon_exclusion_survives_resume_picker" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 142 142 "fn:missing_resume_prints_the_migration_hint_once_before_the_error" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 147 147 "fn:database_recovery_prints_the_migration_hint_once_before_the_error" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 152 152 "fn:add_dir_failure_prints_the_migration_hint_once_before_exiting" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 157 157 "fn:resume_picker_escape_preserves_approve_for_me" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 162 162 "fn:daemon_exclusion_survives_fork_picker" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 167 167 "fn:daemon_auto_start_preserves_bedrock_onboarding" "" "tokio::test";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 172 172 "fn:elevated_local_tui_uses_embedded_without_starting_daemon" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 173 173 "fn:elevated_local_tui_uses_embedded_without_starting_daemon" "as" "cfg(windows)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 203 203 "fn:restrictive_launcher_uses_embedded_if_daemon_cannot_start" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 204 204 "fn:restrictive_launcher_uses_embedded_if_daemon_cannot_start" "as" "cfg(windows)";
    la "cli/tests/daemon_startup.rs" Tokio_test_attr "tokio::test" "" 235 235 "fn:bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" "s" "tokio::test";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "" 236 236 "fn:bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials" "as" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 245 245 "let:elevated" "a" "cfg(windows)";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 247 247 "let:elevated" "a" "cfg(not(windows))";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 254 254 "let:home" "a" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 256 256 "let:home" "a" "cfg(not(unix))";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 259 259 "macro:anyhow::ensure" "a" "cfg(all(target_os = \"macos\", target_arch = \"x86_64\"))";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 378 378 "let:user_home" "a" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 380 380 "if:command" "a" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 431 431 "expr:std::os::unix::fs::symlink" "a" "cfg(unix)";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 433 433 "expr:fs::hard_link" "a" "cfg(not(unix))";
    la "cli/tests/daemon_startup.rs" Cfg_gate "cfg" "fn:daemon_startup" 852 852 "if:action" "a" "cfg(target_os = \"linux\")";

    (* cli/tests/daemon_telemetry.rs *)
    la "cli/tests/daemon_telemetry.rs" Tokio_test_attr "tokio::test" "" 10 10 "fn:foreground_update_honors_metrics_exporter_and_reports_unconfirmed" "" "tokio::test";

    (* cli/tests/debug_clear_memories.rs *)
    la "cli/tests/debug_clear_memories.rs" Tokio_test_attr "tokio::test" "" 15 15 "fn:debug_clear_memories_resets_state_and_removes_memory_dir" "" "tokio::test";
    la "cli/tests/debug_clear_memories.rs" Tokio_test_attr "tokio::test" "" 137 137 "fn:debug_clear_memories_resets_memories_db_without_state_db" "" "tokio::test";

    (* cli/tests/debug_models.rs *)
    la "cli/tests/debug_models.rs" Test_attr "test" "" 12 12 "fn:debug_models_bundled_prints_json" "" "test";
    la "cli/tests/debug_models.rs" Test_attr "test" "" 27 27 "fn:debug_models_default_prints_json_without_auth" "" "test";

    (* cli/tests/delete.rs *)
    la "cli/tests/delete.rs" Test_attr "test" "" 3 3 "fn:missing_session_fails_before_delete_confirmation" "" "test";

    (* cli/tests/doctor_enterprise_network.rs *)
    la "cli/tests/doctor_enterprise_network.rs" Cfg_gate "cfg" "" 1 1 "use:std::path::Path" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 75 75 "fn:network_only_selects_checks_without_database_or_mcp_scans" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 110 110 "fn:network_only_reports_recoverable_config_warnings_and_effective_config" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 183 183 "fn:network_only_config_failure_does_not_guess_probe_targets" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 209 209 "fn:network_only_human_output" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 227 227 "fn:network_only_config_failure_human_output" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 250 250 "fn:doctor_reports_cloud_filesystem_policy_and_rejects_invalid_requirements" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Tokio_test_attr "tokio::test" "" 368 368 "fn:invalid_custom_ca_falls_back_to_system_roots" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/doctor_enterprise_network.rs" Cfg_gate "cfg" "" 427 427 "fn:doctor_reports_macos_system_proxy_configuration_and_policy" "as" "cfg(target_os = \"macos\")";
    la "cli/tests/doctor_enterprise_network.rs" Test_attr "test" "" 428 428 "fn:doctor_reports_macos_system_proxy_configuration_and_policy" "s" "test";
    la "cli/tests/doctor_enterprise_network.rs" Cfg_gate "cfg" "" 453 453 "fn:doctor_report" "a" "cfg(target_os = \"macos\")";

    (* cli/tests/doctor_path_safety.rs *)
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "" 7 7 "use:anyhow::Context" "a" "cfg(unix)";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "fn:new" 47 47 "block" "a" "cfg(all(target_os = \"macos\", target_arch = \"x86_64\"))";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "fn:new" 61 61 "if:std::fs::hard_link" "a" "cfg(not(all(target_os = \"macos\", target_arch = \"x86_64\")))";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "fn:new" 87 87 "block" "a" "cfg(unix)";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "fn:new" 95 95 "expr:std::fs::write" "a" "cfg(windows)";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "fn:new" 103 103 "expr:std::fs::write" "a" "cfg(windows)";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 155 155 "fn:startup_and_doctor_do_not_execute_path_helpers" "s" "test";
    la "cli/tests/doctor_path_safety.rs" Cfg_attr_gate "cfg_attr" "" 156 159 "fn:startup_and_doctor_do_not_execute_path_helpers" "ams" "cfg_attr(windows, ignore = \"Windows doctor fixture does not discover the synthetic Git executable\")";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 200 200 "fn:non_interactive_dumb_terminal_preserves_other_doctor_failures" "" "test";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 219 219 "fn:doctor_reports_failed_database_paths" "" "test";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 313 313 "fn:doctor_redacts_failed_database_paths_in_json" "" "test";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 347 347 "fn:doctor_reports_only_safe_config_error_metadata" "" "test";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 421 421 "fn:doctor_reports_configured_tui_mode" "" "test";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 439 439 "fn:doctor_reports_configured_filesystem_paths" "" "test";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "fn:doctor_reports_configured_filesystem_paths" 464 464 "macro:assert_eq" "a" "cfg(windows)";
    la "cli/tests/doctor_path_safety.rs" Test_attr "test" "" 491 491 "fn:filesystem_probe_does_not_load_configuration" "" "test";
    la "cli/tests/doctor_path_safety.rs" Cfg_gate "cfg" "" 513 513 "fn:interactive_tmux_startup_does_not_execute_workspace_helpers" "as" "cfg(unix)";
    la "cli/tests/doctor_path_safety.rs" Tokio_test_attr "tokio::test" "" 514 514 "fn:interactive_tmux_startup_does_not_execute_workspace_helpers" "s" "tokio::test";
    la "cli/tests/doctor_path_safety.rs" Tokio_test_attr "tokio::test" "" 619 619 "fn:feedback_with_logs_does_not_execute_path_helpers" "" "tokio::test";

    (* cli/tests/exec_mcp_shutdown.rs *)
    la "cli/tests/exec_mcp_shutdown.rs" Cfg_gate "cfg" "" 2 2 "crate" "ia" "cfg(unix)";
    la "cli/tests/exec_mcp_shutdown.rs" Tokio_test_attr "tokio::test" "" 52 52 "fn:exec_cleans_up_stdio_mcp_grandchildren" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* cli/tests/exec_server.rs *)
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 1 1 "mod:pid_namespace_tests" "as" "cfg(target_os = \"linux\")";
    la "cli/tests/exec_server.rs" Path_attr "path" "" 2 2 "mod:pid_namespace_tests" "es" "path = \"exec_server/pid_namespace_tests.rs\"";
    la "cli/tests/exec_server.rs" Path_attr "path" "" 5 5 "mod:auth_refresh_tests" "e" "path = \"exec_server/auth_refresh_tests.rs\"";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 9 9 "use:std::io::BufRead as _" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 11 11 "use:std::io::BufReader as StdBufReader" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 13 13 "use:std::io::Read as _" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 15 15 "use:std::io::Write as _" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 17 17 "use:std::net::TcpStream" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 21 21 "use:std::thread" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 24 24 "use:std::time::Instant" "a" "cfg(unix)";
    la "cli/tests/exec_server.rs" Test_attr "test" "" 70 70 "fn:strict_config_rejects_unknown_config_fields_for_exec_server" "" "test";
    la "cli/tests/exec_server.rs" Test_attr "test" "" 94 94 "fn:local_exec_server_ignores_invalid_config_without_strict_config" "" "test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 109 109 "fn:local_exec_server_projects_global_mxc_preference" "" "tokio::test";
    la "cli/tests/exec_server.rs" Test_attr "test" "" 178 178 "fn:local_exec_server_accepts_concurrent_requests_flag" "" "test";
    la "cli/tests/exec_server.rs" Test_attr "test" "" 195 195 "fn:local_exec_server_allows_disabled_parent_lifetime_environment_variable" "" "test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 424 424 "fn:remote_exec_server_pat_follows_stored_rotation" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 429 429 "fn:remote_exec_server_pat_rejects_account_switch" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 434 434 "fn:remote_exec_server_pat_stops_using_removed_credentials" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 439 439 "fn:remote_exec_server_pat_reuses_metadata_during_authapi_outage" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 444 444 "fn:remote_exec_server_pat_recovers_after_replacement_metadata_outage" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 449 449 "fn:remote_exec_server_pat_recovers_after_replacement_metadata_timeout" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 454 454 "fn:remote_exec_server_gracefully_stops_when_parent_stdin_closes" "" "tokio::test";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "fn:remote_exec_server_gracefully_stops_when_parent_stdin_closes" 633 633 "let:argv" "a" "cfg(windows)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "fn:remote_exec_server_gracefully_stops_when_parent_stdin_closes" 642 642 "let:argv" "a" "cfg(not(windows))";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 715 715 "fn:forward_rejects_stdin_credentials_on_opposite_sides_of_subcommand" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 752 752 "fn:remote_exec_server_scoped_credentials_authenticate_only_register_and_validate" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 987 987 "fn:remote_exec_server_scoped_credentials_never_fall_back_for_another_environment" "" "tokio::test";
    la "cli/tests/exec_server.rs" Tokio_test_attr "tokio::test" "" 1092 1092 "fn:local_exec_server_flushes_telemetry_on_stdio_disconnect" "" "tokio::test";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "fn:local_exec_server_flushes_telemetry_on_stdio_disconnect" 1118 1118 "let:argv" "a" "cfg(windows)";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "fn:local_exec_server_flushes_telemetry_on_stdio_disconnect" 1120 1120 "let:argv" "a" "cfg(not(windows))";
    la "cli/tests/exec_server.rs" Cfg_gate "cfg" "" 1252 1252 "fn:local_exec_server_exits_successfully_on_sigterm" "as" "cfg(unix)";
    la "cli/tests/exec_server.rs" Test_attr "test" "" 1253 1253 "fn:local_exec_server_exits_successfully_on_sigterm" "s" "test";

    (* cli/tests/exec_server/auth_refresh_tests.rs *)
    la "cli/tests/exec_server/auth_refresh_tests.rs" Tokio_test_attr "tokio::test" "" 19 19 "fn:executor_startup_rejects_agent_identity_before_cloud_config" "" "tokio::test";
    la "cli/tests/exec_server/auth_refresh_tests.rs" Tokio_test_attr "tokio::test" "" 75 75 "fn:noise_executor_refreshes_on_401_and_reloads_rotated_credentials" "" "tokio::test";

    (* cli/tests/exec_server/pid_namespace_tests.rs *)
    la "cli/tests/exec_server/pid_namespace_tests.rs" Tokio_test_attr "tokio::test" "" 15 15 "fn:pid_inheritance_is_startup_only_for_process_and_filesystem_helpers" "" "tokio::test";

    (* cli/tests/exec_server_websocket_auth.rs *)
    la "cli/tests/exec_server_websocket_auth.rs" Tokio_test_attr "tokio::test" "" 30 30 "fn:exec_server_websocket_auth_gates_rpc_connections" "" "tokio::test";
    la "cli/tests/exec_server_websocket_auth.rs" Test_attr "test" "" 151 151 "fn:exec_server_websocket_auth_rejects_inapplicable_transports" "" "test";
    la "cli/tests/exec_server_websocket_auth.rs" Test_attr "test" "" 197 197 "fn:exec_server_websocket_auth_rejects_invalid_configuration" "" "test";
    la "cli/tests/exec_server_websocket_auth.rs" Tokio_test_attr "tokio::test" "" 225 225 "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" "" "tokio::test";
    la "cli/tests/exec_server_websocket_auth.rs" Derive_attr "derive" "fn:app_server_executor_auth_supports_tokens_and_legacy_configuration" 232 232 "enum:Source" "a" "derive(Debug, PartialEq)";

    (* cli/tests/execpolicy.rs *)
    la "cli/tests/execpolicy.rs" Test_attr "test" "" 8 8 "fn:execpolicy_check_matches_expected_json" "" "test";
    la "cli/tests/execpolicy.rs" Test_attr "test" "" 63 63 "fn:execpolicy_check_includes_justification_when_present" "" "test";

    (* cli/tests/features.rs *)
    la "cli/tests/features.rs" Test_attr "test" "" 28 28 "fn:reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 55 55 "fn:config_overrides_reject_new_fields_even_without_strict_config" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 85 85 "fn:mcp_list_reports_invalid_keybinding_reason" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 110 110 "fn:interactive_validates_config_before_requiring_terminal" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 169 169 "fn:interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal" "" "test";
    la "cli/tests/features.rs" Tokio_test_attr "tokio::test" "" 198 198 "fn:features_enable_writes_feature_flag_to_config" "" "tokio::test";
    la "cli/tests/features.rs" Tokio_test_attr "tokio::test" "" 219 219 "fn:features_disable_writes_feature_flag_to_config" "" "tokio::test";
    la "cli/tests/features.rs" Tokio_test_attr "tokio::test" "" 240 240 "fn:features_enable_under_development_feature_prints_warning" "" "tokio::test";
    la "cli/tests/features.rs" Tokio_test_attr "tokio::test" "" 255 255 "fn:features_list_is_sorted_alphabetically_by_feature_name" "" "tokio::test";
    la "cli/tests/features.rs" Tokio_test_attr "tokio::test" "" 285 285 "fn:features_list_honors_cloud_managed_feature_requirements" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/features.rs" Test_attr "test" "" 380 380 "fn:cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 417 417 "fn:cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 432 432 "fn:cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 464 464 "fn:cloud_resume_rejects_include_non_interactive_before_connecting" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 485 485 "fn:cloud_launch_rejects_unsupported_execution_settings_before_connecting" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 500 500 "fn:remote_start_rejects_add_dir_before_connecting" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 515 515 "fn:remote_start_rejects_writable_root_overrides_before_connecting" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 538 538 "fn:remote_start_allows_network_access_overrides_before_requiring_terminal" "" "test";
    la "cli/tests/features.rs" Test_attr "test" "" 555 555 "fn:no_daemon_rejects_queue_and_explicit_remote_targets" "" "test";

    (* cli/tests/login.rs *)
    la "cli/tests/login.rs" Test_attr "test" "" 66 66 "fn:git_credential_advertises_authtype_before_login" "" "test";
    la "cli/tests/login.rs" Test_attr "test" "" 77 77 "fn:git_credential_reads_only_the_first_record" "" "test";
    la "cli/tests/login.rs" Tokio_test_attr "tokio::test" "" 91 91 "fn:git_credential_declines_personal_access_tokens_without_a_lookup" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/login.rs" Test_attr "test" "" 110 110 "fn:login_with_api_key_reads_stdin_and_writes_auth_json" "" "test";
    la "cli/tests/login.rs" Test_attr "test" "" 163 163 "fn:api_key_auth_commands_work_when_log_dir_is_unavailable" "" "test";
    la "cli/tests/login.rs" Test_attr "test" "" 200 200 "fn:login_status_reports_auth_storage_errors" "" "test";
    la "cli/tests/login.rs" Test_attr "test" "" 215 215 "fn:login_status_validates_configured_workload_identity" "" "test";
    la "cli/tests/login.rs" Test_attr "test" "" 241 241 "fn:login_status_explains_unsupported_workload_identity_routing" "" "test";
    la "cli/tests/login.rs" Test_attr "test" "" 263 263 "fn:logout_clears_only_the_selected_bedrock_provider" "" "test";
    la "cli/tests/login.rs" Tokio_test_attr "tokio::test" "" 342 342 "fn:logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities" "" "tokio::test";
    la "cli/tests/login.rs" Tokio_test_attr "tokio::test" "" 399 399 "fn:logout_survives_enterprise_cleanup_failure_with_xaa_disabled" "" "tokio::test";
    la "cli/tests/login.rs" Test_attr "test" "" 503 503 "fn:login_with_access_token_rejects_invalid_jwt" "" "test";
    la "cli/tests/login.rs" Tokio_test_attr "tokio::test" "" 518 518 "fn:debug_prompt_input_follows_authenticated_attribution_setting" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/login.rs" Tokio_test_attr "tokio::test" "" 568 568 "fn:device_login_revokes_existing_auth_before_requesting_new_tokens" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* cli/tests/marketplace_add.rs *)
    la "cli/tests/marketplace_add.rs" Tokio_test_attr "tokio::test" "" 43 43 "fn:marketplace_add_git_source_cleans_staging_after_failures" "" "tokio::test";
    la "cli/tests/marketplace_add.rs" Tokio_test_attr "tokio::test" "" 141 141 "fn:marketplace_add_local_directory_source" "" "tokio::test";
    la "cli/tests/marketplace_add.rs" Tokio_test_attr "tokio::test" "" 173 173 "fn:marketplace_add_json_prints_add_outcome" "" "tokio::test";
    la "cli/tests/marketplace_add.rs" Tokio_test_attr "tokio::test" "" 208 208 "fn:marketplace_add_rejects_local_manifest_file_source" "" "tokio::test";
    la "cli/tests/marketplace_add.rs" Tokio_test_attr "tokio::test" "" 231 231 "fn:marketplace_add_rejects_sparse_for_local_directory_source" "" "tokio::test";

    (* cli/tests/marketplace_remove.rs *)
    la "cli/tests/marketplace_remove.rs" Tokio_test_attr "tokio::test" "" 35 35 "fn:marketplace_remove_deletes_config_and_installed_root" "" "tokio::test";
    la "cli/tests/marketplace_remove.rs" Tokio_test_attr "tokio::test" "" 58 58 "fn:marketplace_remove_json_prints_remove_outcome" "" "tokio::test";
    la "cli/tests/marketplace_remove.rs" Tokio_test_attr "tokio::test" "" 84 84 "fn:marketplace_remove_rejects_unknown_marketplace" "" "tokio::test";
    la "cli/tests/marketplace_remove.rs" Tokio_test_attr "tokio::test" "" 99 99 "fn:marketplace_remove_preserves_marketplace_referenced_by_session_config" "" "tokio::test";

    (* cli/tests/marketplace_upgrade.rs *)
    la "cli/tests/marketplace_upgrade.rs" Tokio_test_attr "tokio::test" "" 16 16 "fn:marketplace_upgrade_runs_under_plugin" "" "tokio::test";
    la "cli/tests/marketplace_upgrade.rs" Tokio_test_attr "tokio::test" "" 37 37 "fn:marketplace_upgrade_json_prints_upgrade_outcome" "" "tokio::test";
    la "cli/tests/marketplace_upgrade.rs" Tokio_test_attr "tokio::test" "" 107 107 "fn:marketplace_upgrade_no_longer_runs_at_top_level" "" "tokio::test";

    (* cli/tests/mcp_add_remove.rs *)
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 23 23 "fn:add_and_remove_server_updates_global_config" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 78 78 "fn:npm_server_names_round_trip_through_cli" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 125 125 "fn:disabled_oauth_store_skips_local_login_and_reports_skipped_logout" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 190 190 "fn:add_and_login_discover_oauth_through_configured_http_proxy" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 312 312 "fn:profile_mcp_reports_legacy_profile_migration" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 334 334 "fn:add_with_env_preserves_key_order_and_values" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 370 370 "fn:add_streamable_http_without_manual_token" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 417 417 "fn:add_rejects_blank_client_credentials_before_saving" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 451 451 "fn:add_streamable_http_with_custom_env_var" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 490 490 "fn:add_streamable_http_with_oauth_options" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 537 537 "fn:add_persists_issuer_bound_callback_before_starting_oauth" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 598 598 "fn:add_streamable_http_rejects_removed_flag" "" "tokio::test";
    la "cli/tests/mcp_add_remove.rs" Tokio_test_attr "tokio::test" "" 622 622 "fn:add_cant_add_command_and_url" "" "tokio::test";

    (* cli/tests/mcp_list.rs *)
    la "cli/tests/mcp_list.rs" Cfg_gate "cfg" "" 21 21 "use:wiremock::Mock" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/mcp_list.rs" Cfg_gate "cfg" "" 23 23 "use:wiremock::MockServer" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/mcp_list.rs" Cfg_gate "cfg" "" 25 25 "use:wiremock::ResponseTemplate" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/mcp_list.rs" Cfg_gate "cfg" "" 27 27 "use:wiremock::matchers::method" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/mcp_list.rs" Cfg_gate "cfg" "" 29 29 "use:wiremock::matchers::path" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/mcp_list.rs" Test_attr "test" "" 50 50 "fn:list_shows_empty_state" "" "test";
    la "cli/tests/mcp_list.rs" Test_attr "test" "" 63 63 "fn:api_key_auth_exposes_api_curated_plugin_mcp_servers" "" "test";
    la "cli/tests/mcp_list.rs" Tokio_test_attr "tokio::test" "" 115 115 "fn:list_discovers_local_oauth_server_through_environment_proxy" "" "tokio::test";
    la "cli/tests/mcp_list.rs" Tokio_test_attr "tokio::test" "" 237 237 "fn:list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/mcp_list.rs" Cfg_gate "cfg" "" 267 267 "fn:list_with_macos_proxy_resolution_does_not_panic" "as" "cfg(target_os = \"macos\")";
    la "cli/tests/mcp_list.rs" Tokio_test_attr "tokio::test" "" 268 268 "fn:list_with_macos_proxy_resolution_does_not_panic" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/mcp_list.rs" Tokio_test_attr "tokio::test" "" 316 316 "fn:list_and_get_render_expected_output" "" "tokio::test";
    la "cli/tests/mcp_list.rs" Test_attr "test" "" 424 424 "fn:get_reports_removal_scope_for_profile_servers" "" "test";
    la "cli/tests/mcp_list.rs" Test_attr "test" "" 474 474 "fn:list_and_get_redact_http_headers_helper" "" "test";
    la "cli/tests/mcp_list.rs" Tokio_test_attr "tokio::test" "" 562 562 "fn:get_disabled_server_shows_single_line" "" "tokio::test";

    (* cli/tests/mcp_login.rs *)
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 226 226 "fn:no_browser_exchanges_pasted_callback_and_saves_credentials" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 235 235 "fn:no_browser_prefers_challenge_scopes_for_preregistered_client" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 261 261 "fn:no_browser_exchanges_pasted_callback_with_client_secret" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 271 271 "fn:add_persists_client_secret_for_subsequent_login_without_disclosure" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 415 415 "fn:no_browser_rejects_invalid_callbacks_without_exchanging_tokens" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 470 470 "fn:no_browser_accepts_http_callback_while_terminal_input_remains_open" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 502 502 "fn:no_browser_retries_rejected_discovered_scopes_with_pasteback" "" "tokio::test";
    la "cli/tests/mcp_login.rs" Cfg_gate "cfg" "" 566 566 "fn:no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" "as" "cfg(unix)";
    la "cli/tests/mcp_login.rs" Tokio_test_attr "tokio::test" "" 567 567 "fn:no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback" "s" "tokio::test";

    (* cli/tests/migrate_nfs_db.rs *)
    la "cli/tests/migrate_nfs_db.rs" Cfg_gate "cfg" "" 3 3 "crate" "ia" "cfg(unix)";
    la "cli/tests/migrate_nfs_db.rs" Tokio_test_attr "tokio::test" "" 12 12 "fn:migration_requires_consent_and_preserves_shared_database_mode" "" "tokio::test";

    (* cli/tests/plugin_cli.rs *)
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 346 346 "fn:marketplace_list_shows_configured_marketplace_names" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 362 362 "fn:marketplace_list_json_prints_configured_marketplaces" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 393 393 "fn:marketplace_list_json_includes_configured_git_marketplace_source" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 438 438 "fn:marketplace_list_json_keys_configured_source_by_root" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 490 490 "fn:marketplace_list_includes_home_marketplace_when_present" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 510 510 "fn:marketplace_list_includes_root_when_plugins_are_filtered_out" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 525 525 "fn:marketplace_list_fails_when_configured_marketplace_snapshot_is_missing" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 541 541 "fn:marketplace_list_fails_when_configured_marketplace_name_is_invalid" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 557 557 "fn:marketplace_list_fails_when_configured_local_marketplace_source_is_missing" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 576 576 "fn:marketplace_list_fails_when_home_marketplace_is_malformed" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 601 601 "fn:marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 617 617 "fn:plugin_list_prints_plugins_in_a_table" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 644 644 "fn:plugin_list_succeeds_when_stdout_closes_early" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 649 649 "fn:plugin_list_json_succeeds_when_stdout_closes_early" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 702 702 "fn:plugin_list_json_prints_available_plugins_when_requested" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 745 745 "fn:plugin_list_json_includes_configured_git_marketplace_source" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 802 802 "fn:plugin_list_json_prints_installed_plugins" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 850 850 "fn:plugin_list_available_requires_json" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 866 866 "fn:plugin_list_shows_installed_version_when_plugin_is_installed" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 886 886 "fn:plugin_list_excludes_unconfigured_repo_local_marketplaces" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 900 900 "fn:plugin_list_fails_when_configured_marketplace_snapshot_is_missing" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 915 915 "fn:plugin_list_ignores_implicit_system_marketplace_roots_without_manifests" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 942 942 "fn:plugin_list_fails_for_custom_marketplace_under_system_root" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 962 962 "fn:plugin_list_hides_version_for_cached_but_unconfigured_plugin" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 984 984 "fn:plugin_add_and_remove_updates_installed_plugin_config" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1011 1011 "fn:plugin_add_json_prints_install_outcome" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1039 1039 "fn:plugin_remove_json_prints_remove_outcome" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1074 1074 "fn:plugin_add_rejects_unconfigured_repo_local_marketplaces" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1089 1089 "fn:plugin_add_fails_when_configured_marketplace_snapshot_is_malformed" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1104 1104 "fn:plugin_add_reinstalls_from_configured_marketplace_snapshot" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1129 1129 "fn:plugin_remove_works_after_marketplace_is_removed" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1157 1157 "fn:plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1329 1329 "fn:remote_plugin_list_json_reads_only_the_installed_inventory" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1374 1374 "fn:remote_plugin_list_json_falls_back_to_catalog_for_missing_version" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1398 1398 "fn:remote_plugin_listing_replaces_local_curated_catalog" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1459 1459 "fn:remote_plugin_listing_preserves_local_curated_only_when_fetch_fails" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1514 1514 "fn:remote_plugin_add_list_and_remove" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1665 1665 "fn:remote_plugin_add_refreshes_cached_catalog_on_name_miss" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1783 1783 "fn:remote_plugin_add_limits_catalog_refresh_without_mutation" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1931 1931 "fn:remote_plugin_install_checks_policy_and_bundle_before_mutation" "" "tokio::test";
    la "cli/tests/plugin_cli.rs" Tokio_test_attr "tokio::test" "" 1980 1980 "fn:remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled" "" "tokio::test";

    (* cli/tests/queue.rs *)
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 1 1 "mod:remote_exec_support" "as" "cfg(unix)";
    la "cli/tests/queue.rs" Path_attr "path" "" 2 2 "mod:remote_exec_support" "es" "path = \"common/remote_exec.rs\"";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "enum:QueueResponse" 26 26 "variant:UnknownMethodVariant" "a" "cfg(unix)";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 30 30 "fn:socket_test_home" "a" "cfg(unix)";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "fn:socket_test_home" 33 33 "let:home" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "fn:socket_test_home" 35 35 "let:home" "a" "cfg(not(target_os = \"macos\"))";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "fn:respond_to_queue_request" 97 97 "arm:QueueResponse::UnknownMethodVariant" "a" "cfg(unix)";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 133 133 "fn:queue_submits_message_to_remote_app_server" "" "tokio::test";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 151 151 "fn:queue_succeeds_when_another_server_owns_the_thread" "" "tokio::test";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 167 167 "fn:queue_does_not_fallback_from_unsupported_explicit_remote" "" "tokio::test";
    la "cli/tests/queue.rs" Test_attr "test" "" 179 179 "fn:queue_rejects_empty_message" "" "test";
    la "cli/tests/queue.rs" Test_attr "test" "" 188 188 "fn:queue_rejects_unsupported_options" "" "test";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 272 272 "fn:wait_for_socket" "a" "cfg(unix)";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 286 286 "fn:exec_keeps_saved_approval_settings_for_local_and_remote" "as" "cfg(unix)";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 287 287 "fn:exec_keeps_saved_approval_settings_for_local_and_remote" "s" "tokio::test";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 505 505 "fn:remote_session_commands_with_workload_identity_use_server_auth" "as" "cfg(unix)";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 506 506 "fn:remote_session_commands_with_workload_identity_use_server_auth" "s" "tokio::test";
    la "cli/tests/queue.rs" Test_attr "test" "" 828 828 "fn:remote_exec_rejects_conflicting_endpoints" "" "test";
    la "cli/tests/queue.rs" Test_attr "test" "" 848 848 "fn:tui_session_commands_reject_conflicting_remotes_before_token_lookup" "" "test";
    la "cli/tests/queue.rs" Test_attr "test" "" 878 878 "fn:remote_session_commands_validate_config" "" "test";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 928 928 "fn:queue_rejects_local_daemon_that_does_not_support_queueing" "as" "cfg(unix)";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 929 929 "fn:queue_rejects_local_daemon_that_does_not_support_queueing" "s" "tokio::test";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 978 978 "fn:queue_rejects_overrides_that_bypass_local_daemon" "as" "cfg(unix)";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 979 979 "fn:queue_rejects_overrides_that_bypass_local_daemon" "s" "tokio::test";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 984 984 "fn:queue_rejects_fallback_when_daemon_refuses_handshake" "as" "cfg(unix)";
    la "cli/tests/queue.rs" Tokio_test_attr "tokio::test" "" 985 985 "fn:queue_rejects_fallback_when_daemon_refuses_handshake" "s" "tokio::test";
    la "cli/tests/queue.rs" Cfg_gate "cfg" "" 990 990 "fn:assert_queue_rejects_daemon_bypass" "a" "cfg(unix)";

    (* cli/tests/remote_exec.rs *)
    la "cli/tests/remote_exec.rs" Cfg_gate "cfg" "" 2 2 "crate" "ia" "cfg(unix)";
    la "cli/tests/remote_exec.rs" Path_attr "path" "" 4 4 "mod:remote_exec_support" "e" "path = \"common/remote_exec.rs\"";
    la "cli/tests/remote_exec.rs" Tokio_test_attr "tokio::test" "" 27 27 "fn:remote_exec_forwards_model_and_effort_and_preserves_omitted_settings" "" "tokio::test";
    la "cli/tests/remote_exec.rs" Test_attr "test" "" 212 212 "fn:remote_exec_rejects_invalid_or_unrelated_overrides_before_connecting" "" "test";

    (* cli/tests/rollout_trace.rs *)
    la "cli/tests/rollout_trace.rs" Tokio_test_attr "tokio::test" "" 32 32 "fn:enabled_recording_cannot_silently_fail_to_start" "" "tokio::test";
    la "cli/tests/rollout_trace.rs" Tokio_test_attr "tokio::test" "" 102 102 "fn:accepted_output_survives_success_and_stream_failure" "" "tokio::test";
    la "cli/tests/rollout_trace.rs" Tokio_test_attr "tokio::test" "" 232 232 "fn:accepted_output_survives_interruption_and_shutdown" "" "tokio::test";

    (* cli/tests/sandbox_cloud_config.rs *)
    la "cli/tests/sandbox_cloud_config.rs" Cfg_gate "cfg" "" 15 15 "use:pretty_assertions::assert_ne" "a" "cfg(target_os = \"linux\")";
    la "cli/tests/sandbox_cloud_config.rs" Tokio_test_attr "tokio::test" "" 40 40 "fn:sandbox_fetches_and_enforces_cloud_managed_permission_profile" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/sandbox_cloud_config.rs" Tokio_test_attr "tokio::test" "" 64 64 "fn:sandbox_loads_cloud_provider_for_cua_style_invocation" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/sandbox_cloud_config.rs" Cfg_gate "cfg" "" 86 86 "fn:credential_masking_keeps_files_unchanged_without_file_opt_in" "as" "cfg(target_os = \"linux\")";
    la "cli/tests/sandbox_cloud_config.rs" Tokio_test_attr "tokio::test" "" 87 87 "fn:credential_masking_keeps_files_unchanged_without_file_opt_in" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/sandbox_cloud_config.rs" Cfg_gate "cfg" "" 132 132 "fn:sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" "as" "cfg(target_os = \"linux\")";
    la "cli/tests/sandbox_cloud_config.rs" Tokio_test_attr "tokio::test" "" 133 133 "fn:sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/sandbox_cloud_config.rs" Cfg_gate "cfg" "" 215 215 "fn:conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" "as" "cfg(target_os = \"linux\")";
    la "cli/tests/sandbox_cloud_config.rs" Test_attr "test" "" 216 216 "fn:conflicting_file_rules_do_not_append_a_diagnostic_to_the_credential" "s" "test";

    (* cli/tests/sandbox_network_proxy.rs *)
    la "cli/tests/sandbox_network_proxy.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(any(target_os = \"linux\", target_os = \"macos\"))";
    la "cli/tests/sandbox_network_proxy.rs" Cfg_gate "cfg" "" 13 13 "const:LOOPBACK" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/sandbox_network_proxy.rs" Cfg_gate "cfg" "" 15 15 "const:LOOPBACK" "a" "cfg(target_os = \"linux\")";
    la "cli/tests/sandbox_network_proxy.rs" Cfg_gate "cfg" "fn:sandbox_unavailable" 19 19 "if:stderr.contains" "a" "cfg(target_os = \"linux\")";
    la "cli/tests/sandbox_network_proxy.rs" Cfg_gate "cfg" "fn:sandbox_unavailable" 26 26 "if:stderr.contains" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/sandbox_network_proxy.rs" Test_attr "test" "" 41 41 "fn:sandbox_with_network_proxy_blocks_direct_loopback_access" "" "test";
    la "cli/tests/sandbox_network_proxy.rs" Tokio_test_attr "tokio::test" "" 102 102 "fn:sandbox_with_network_proxy_allows_explicit_loopback_access" "" "tokio::test";

    (* cli/tests/sandbox_tty.rs *)
    la "cli/tests/sandbox_tty.rs" Cfg_gate "cfg" "" 3 3 "crate" "ia" "cfg(target_os = \"macos\")";
    la "cli/tests/sandbox_tty.rs" Tokio_test_attr "tokio::test" "" 43 43 "fn:sandbox_blocks_terminal_input_injection" "" "tokio::test";

    (* cli/tests/sandbox_uninstall.rs *)
    la "cli/tests/sandbox_uninstall.rs" Test_attr "test" "" 8 8 "fn:uninstall_help_and_invalid_arguments_preserve_user_data" "" "test";

    (* cli/tests/shared_sandbox_launcher.rs *)
    la "cli/tests/shared_sandbox_launcher.rs" Cfg_gate "cfg" "" 2 2 "crate" "ia" "cfg(any(target_os = \"linux\", target_os = \"macos\"))";
    la "cli/tests/shared_sandbox_launcher.rs" Cfg_gate "cfg" "" 28 28 "fn:sandbox_available" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/shared_sandbox_launcher.rs" Cfg_gate "cfg" "" 45 45 "fn:sandbox_available" "a" "cfg(target_os = \"linux\")";
    la "cli/tests/shared_sandbox_launcher.rs" Test_attr "test" "" 71 71 "fn:terminal_resume_credentials_stay_out_of_sandbox_children" "" "test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 129 129 "fn:launcher_accepts_socket_backed_controller_stdio" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 170 170 "fn:helper_cwd_symlinks_do_not_skip_project_config" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 212 212 "fn:helpers_cannot_write_to_each_others_roots" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 254 254 "fn:stdin_backpressure_preserves_input" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Cfg_gate "cfg" "fn:stdin_backpressure_preserves_input" 279 279 "block" "a" "cfg(target_os = \"macos\")";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 299 299 "fn:exited_ids_can_be_reused_immediately" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 321 321 "fn:exited_helper_preserves_output_without_waiting_for_its_descendant" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 378 378 "fn:invalid_request_exits_while_controller_stdin_is_open" "" "tokio::test";
    la "cli/tests/shared_sandbox_launcher.rs" Tokio_test_attr "tokio::test" "" 393 393 "fn:controller_eof_stops_a_launcher_with_blocked_output" "" "tokio::test";

    (* cli/tests/statsig_startup.rs *)
    la "cli/tests/statsig_startup.rs" Tokio_test_attr "tokio::test" "" 25 25 "fn:harness_startup_requests_statsig_evaluations" "" "tokio::test";
    la "cli/tests/statsig_startup.rs" Cfg_gate "cfg" "fn:harness_startup_requests_statsig_evaluations" 69 69 "tuple_elem" "a" "cfg(unix)";
    la "cli/tests/statsig_startup.rs" Cfg_gate "cfg" "fn:harness_startup_requests_statsig_evaluations" 73 73 "tuple_elem" "a" "cfg(unix)";
    la "cli/tests/statsig_startup.rs" Cfg_gate "cfg" "fn:harness_startup_requests_statsig_evaluations" 83 83 "let:home" "a" "cfg(unix)";
    la "cli/tests/statsig_startup.rs" Cfg_gate "cfg" "fn:harness_startup_requests_statsig_evaluations" 85 85 "let:home" "a" "cfg(not(unix))";

    (* cli/tests/update.rs *)
    la "cli/tests/update.rs" Cfg_gate "cfg" "" 12 12 "fn:update_does_not_start_interactive_prompt" "as" "cfg(debug_assertions)";
    la "cli/tests/update.rs" Tokio_test_attr "tokio::test" "" 13 13 "fn:update_does_not_start_interactive_prompt" "s" "tokio::test";

    (* cli/tests/worktree.rs *)
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "" 14 14 "use:tempfile::TempDir" "a" "cfg(not(unix))";
    la "cli/tests/worktree.rs" Derive_attr "derive" "" 40 40 "struct:TerminalQueries" "a" "derive(Default)";
    la "cli/tests/worktree.rs" Test_attr "test" "" 64 64 "fn:terminal_queries_reply_once_across_every_split" "" "test";
    la "cli/tests/worktree.rs" Tokio_test_attr "tokio::test" "" 137 137 "fn:interactive_worktree_start_and_fork_bind_owner_before_turn" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/worktree.rs" Tokio_test_attr "tokio::test" "" 142 142 "fn:daemon_worktree_start_and_fork_bind_owner_before_turn" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "cli/tests/worktree.rs" Cfg_attr_gate "cfg_attr" "" 143 146 "fn:daemon_worktree_start_and_fork_bind_owner_before_turn" "ams" "cfg_attr(windows, ignore = \"requires a non-elevated terminal with daemon breakaway support\")";
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "fn:worktree_start_and_fork" 153 153 "let:root" "a" "cfg(unix)";
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "fn:worktree_start_and_fork" 155 155 "let:root" "a" "cfg(not(unix))";
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "fn:worktree_start_and_fork" 241 241 "macro:anyhow::ensure" "a" "cfg(all(target_os = \"macos\", target_arch = \"x86_64\"))";
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "fn:worktree_start_and_fork" 288 288 "expr:std::os::unix::fs::symlink" "a" "cfg(unix)";
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "fn:worktree_start_and_fork" 290 290 "expr:fs::hard_link" "a" "cfg(not(unix))";
    la "cli/tests/worktree.rs" Cfg_gate "cfg" "fn:worktree_start_and_fork" 770 770 "if:codex_app_server_daemon::is_elevated" "a" "cfg(windows)";

    (* exec/tests/all.rs *)
    la "exec/tests/all.rs" Allow_attr "allow" "" 1 1 "crate" "ia" "allow(clippy::expect_used)";

    (* exec/tests/event_processor_with_json_output.rs *)
    la "exec/tests/event_processor_with_json_output.rs" Tokio_test_attr "tokio::test" "" 88 88 "fn:json_reports_tool_attempts_without_thread_items" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 131 131 "fn:map_todo_items_preserves_text_and_completion_state" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 159 159 "fn:session_configured_produces_thread_started_event" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 191 191 "fn:turn_started_emits_turn_started_event" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 221 221 "fn:command_execution_started_and_completed_translate_to_thread_events" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 312 312 "fn:empty_reasoning_items_are_ignored" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 339 339 "fn:unsupported_items_do_not_consume_synthetic_ids" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 401 401 "fn:reasoning_items_emit_summary_not_raw_content" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 435 435 "fn:web_search_completion_preserves_query_and_action" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 479 479 "fn:web_search_page_actions_and_results_survive_json_output" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 537 537 "fn:web_search_start_and_completion_reuse_item_id" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 619 619 "fn:mcp_tool_call_begin_and_end_emit_item_events" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 767 767 "fn:mcp_tool_call_failure_sets_failed_status" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 822 822 "fn:mcp_tool_call_defaults_arguments_and_preserves_structured_content" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 930 930 "fn:collab_spawn_begin_and_end_emit_item_events" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1056 1056 "fn:file_change_completion_maps_change_kinds" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1136 1136 "fn:file_change_declined_maps_to_failed_status" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1184 1184 "fn:agent_message_item_preserves_phase_and_updates_final_message" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1227 1227 "fn:agent_message_item_started_is_ignored" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1259 1259 "fn:reasoning_item_completed_uses_synthetic_id" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1293 1293 "fn:warning_event_produces_error_item" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1318 1318 "fn:plan_update_emits_started_then_updated_then_completed" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1451 1451 "fn:plan_update_after_completion_starts_new_todo_list_with_new_id" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1515 1515 "fn:token_usage_update_is_emitted_on_turn_completion" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1613 1613 "fn:turn_completion_recovers_final_message_from_turn_items" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1655 1655 "fn:turn_completion_reconciles_started_items_from_turn_items" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1759 1759 "fn:turn_completion_overwrites_stale_final_message_from_turn_items" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1820 1820 "fn:turn_completion_preserves_streamed_final_message_without_repeating_it" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1883 1883 "fn:failed_turn_clears_stale_final_message" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1937 1937 "fn:turn_completion_falls_back_to_final_plan_text" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 1974 1974 "fn:turn_failure_prefers_structured_error_message" "" "test";
    la "exec/tests/event_processor_with_json_output.rs" Test_attr "test" "" 2029 2029 "fn:model_reroute_surfaces_as_error_item" "" "test";

    (* exec/tests/suite/add_dir.rs *)
    la "exec/tests/suite/add_dir.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/add_dir.rs" Allow_attr "allow" "" 2 2 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/add_dir.rs" Tokio_test_attr "tokio::test" "" 9 9 "fn:accepts_add_dir_flag" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 1)";
    la "exec/tests/suite/add_dir.rs" Tokio_test_attr "tokio::test" "" 41 41 "fn:accepts_multiple_add_dir_flags" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/agents_md.rs *)
    la "exec/tests/suite/agents_md.rs" Allow_attr "allow" "" 1 1 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/agents_md.rs" Tokio_test_attr "tokio::test" "" 6 6 "fn:exec_includes_workspace_agents_md_in_request" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/agents_md.rs" Tokio_test_attr "tokio::test" "" 36 36 "fn:exec_prefers_workspace_agents_override_md" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/apply_patch.rs *)
    la "exec/tests/suite/apply_patch.rs" Allow_attr "allow" "" 1 1 "crate" "ia" "allow(clippy::unwrap_used, unused_imports)";
    la "exec/tests/suite/apply_patch.rs" Test_attr "test" "" 21 21 "fn:test_standalone_exec_cli_can_use_apply_patch" "" "test";
    la "exec/tests/suite/apply_patch.rs" Cfg_gate "cfg" "" 50 50 "fn:test_apply_patch_tool" "as" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/apply_patch.rs" Tokio_test_attr "tokio::test" "" 51 51 "fn:test_apply_patch_tool" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 4)";
    la "exec/tests/suite/apply_patch.rs" Cfg_gate "cfg" "" 98 98 "fn:human_output_prints_unchanged_turn_diff_once" "as" "cfg(unix)";
    la "exec/tests/suite/apply_patch.rs" Tokio_test_attr "tokio::test" "" 99 99 "fn:human_output_prints_unchanged_turn_diff_once" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 4)";
    la "exec/tests/suite/apply_patch.rs" Cfg_gate "cfg" "" 204 204 "fn:nested_apply_patch_alias_works_with_restricted_reads" "as" "cfg(unix)";
    la "exec/tests/suite/apply_patch.rs" Tokio_test_attr "tokio::test" "" 205 205 "fn:nested_apply_patch_alias_works_with_restricted_reads" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 4)";
    la "exec/tests/suite/apply_patch.rs" Cfg_gate "cfg" "fn:nested_apply_patch_alias_works_with_restricted_reads" 213 213 "if:super::sandbox::linux_sandbox_test_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/apply_patch.rs" Cfg_gate "cfg" "" 299 299 "fn:test_apply_patch_freeform_tool" "as" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/apply_patch.rs" Tokio_test_attr "tokio::test" "" 300 300 "fn:test_apply_patch_freeform_tool" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 4)";
    la "exec/tests/suite/apply_patch.rs" Cfg_gate "cfg" "" 353 353 "fn:shutdown_flushes_completed_turn_and_file_diff" "as" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/apply_patch.rs" Tokio_test_attr "tokio::test" "" 354 354 "fn:shutdown_flushes_completed_turn_and_file_diff" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 4)";

    (* exec/tests/suite/approval_policy.rs *)
    la "exec/tests/suite/approval_policy.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/approval_policy.rs" Allow_attr "allow" "" 2 2 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/approval_policy.rs" Tokio_test_attr "tokio::test" "" 46 46 "fn:exec_resume_last_without_a_thread_uses_fresh_exec_policy" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/approval_policy.rs" Tokio_test_attr "tokio::test" "" 54 54 "fn:exec_warns_about_human_approval_for_granular_policy" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/approval_policy.rs" Tokio_test_attr "tokio::test" "" 69 69 "fn:exec_preserves_on_request_for_auto_review_config" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/approval_policy.rs" Tokio_test_attr "tokio::test" "" 80 80 "fn:exec_approve_for_me_flag_sets_approval_mode_and_sandbox" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/approval_policy.rs" Tokio_test_attr "tokio::test" "" 95 95 "fn:exec_bypass_preserves_never_for_auto_review_config" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/approval_policy.rs" Tokio_test_attr "tokio::test" "" 107 107 "fn:exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/auth_env.rs *)
    la "exec/tests/suite/auth_env.rs" Allow_attr "allow" "" 1 1 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/auth_env.rs" Test_attr "test" "" 16 16 "fn:exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" "" "test";
    la "exec/tests/suite/auth_env.rs" Tokio_test_attr "tokio::test" "" 40 40 "fn:exec_uses_codex_api_key_env_var" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/auth_env.rs" Tokio_test_attr "tokio::test" "" 64 64 "fn:exec_api_key_cannot_discard_stored_workspace_network_policy" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/auth_env.rs" Tokio_test_attr "tokio::test" "" 123 123 "fn:exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/completion_backfill_tests.rs *)
    la "exec/tests/suite/completion_backfill_tests.rs" Tokio_test_attr "tokio::test" "" 21 21 "fn:ignores_unrelated_turn_completion_before_backfilling_primary_turn" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/completion_backfill_tests.rs" Test_attr "test" "" 192 192 "fn:failed_review_target_ends_turn_with_git_error" "" "test";
    la "exec/tests/suite/completion_backfill_tests.rs" Tokio_test_attr "tokio::test" "" 221 221 "fn:failed_fork_recovers_only_its_own_turn" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/completion_backfill_tests.rs" Tokio_test_attr "tokio::test" "" 284 284 "fn:follows_active_goal_until_final_answer" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/cyber_access_program_tests.rs *)
    la "exec/tests/suite/cyber_access_program_tests.rs" Tokio_test_attr "tokio::test" "" 10 10 "fn:cyber_access_program_is_selected_per_turn" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/cyber_access_program_tests.rs" Test_attr "test" "" 85 85 "fn:cyber_access_program_requires_a_supported_turn" "" "test";

    (* exec/tests/suite/daybreak.rs *)
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 23 23 "fn:exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 73 73 "fn:exec_rejects_daybreak_for_non_openai_provider" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 101 101 "fn:exec_custom_provider_daybreak_uses_capability" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 162 162 "fn:exec_command_auth_selects_daybreak_without_openai_sign_in" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 281 281 "fn:exec_resumes_and_forks_the_saved_daybreak_choice" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 367 367 "fn:exec_explicit_cyber_program_overrides_daybreak_for_one_turn" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/daybreak.rs" Tokio_test_attr "tokio::test" "" 409 409 "fn:exec_resume_override_does_not_change_a_standard_thread" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/ephemeral.rs *)
    la "exec/tests/suite/ephemeral.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/ephemeral.rs" Allow_attr "allow" "" 2 2 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/ephemeral.rs" Tokio_test_attr "tokio::test" "" 32 32 "fn:persists_rollout_file_by_default" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/ephemeral.rs" Tokio_test_attr "tokio::test" "" 50 50 "fn:does_not_persist_rollout_file_in_ephemeral_mode" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/hooks.rs *)
    la "exec/tests/suite/hooks.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/hooks.rs" Tokio_test_attr "tokio::test" "" 7 7 "fn:exec_hook_trust_bypass_runs_session_start_and_end_hooks" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/mcp_required_exit.rs *)
    la "exec/tests/suite/mcp_required_exit.rs" Tokio_test_attr "tokio::test" "" 18 18 "fn:optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/mcp_required_exit.rs" Tokio_test_attr "tokio::test" "" 96 96 "fn:failed_discovery_reports_the_initialize_status_once" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/mcp_required_exit.rs" Tokio_test_attr "tokio::test" "" 161 161 "fn:optional_http_mcp_pending_at_grace_is_reported" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/mcp_required_exit.rs" Tokio_test_attr "tokio::test" "" 194 194 "fn:explicit_rust_log_preserves_http_mcp_worker_diagnostics" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/mcp_required_exit.rs" Tokio_test_attr "tokio::test" "" 215 215 "fn:exits_non_zero_when_required_mcp_server_fails_to_initialize" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/memories.rs *)
    la "exec/tests/suite/memories.rs" Tokio_test_attr "tokio::test" "" 6 6 "fn:memory_preference_overrides_the_profile_for_one_prompt" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/mod.rs *)
    la "exec/tests/suite/mod.rs" Path_attr "path" "" 7 7 "mod:completion_backfill" "e" "path = \"completion_backfill_tests.rs\"";
    la "exec/tests/suite/mod.rs" Path_attr "path" "" 9 9 "mod:cyber_access_program" "e" "path = \"cyber_access_program_tests.rs\"";
    la "exec/tests/suite/mod.rs" Cfg_gate "cfg" "" 22 22 "mod:seatbelt" "a" "cfg(target_os = \"macos\")";

    (* exec/tests/suite/originator.rs *)
    la "exec/tests/suite/originator.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/originator.rs" Allow_attr "allow" "" 2 2 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/originator.rs" Tokio_test_attr "tokio::test" "" 11 11 "fn:send_codex_exec_originator" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/originator.rs" Tokio_test_attr "tokio::test" "" 33 33 "fn:supports_originator_override" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/output_last_message.rs *)
    la "exec/tests/suite/output_last_message.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(unix)";
    la "exec/tests/suite/output_last_message.rs" Tokio_test_attr "tokio::test" "" 9 9 "fn:human_output_to_redirected_stdout_prints_one_answer" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/output_last_message.rs" Tokio_test_attr "tokio::test" "" 39 39 "fn:sandbox_link_cannot_redirect_this_or_the_next_invocation" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/output_last_message.rs" Cfg_gate "cfg" "fn:sandbox_link_cannot_redirect_this_or_the_next_invocation" 43 43 "if:super::sandbox::linux_sandbox_test_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/output_last_message.rs" Tokio_test_attr "tokio::test" "" 112 112 "fn:sigterm_interrupts_a_blocked_last_message_pipe" "" "tokio::test";

    (* exec/tests/suite/output_schema.rs *)
    la "exec/tests/suite/output_schema.rs" Allow_attr "allow" "" 1 1 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/output_schema.rs" Cfg_gate "cfg" "" 3 3 "use:core_test_support::responses" "a" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/output_schema.rs" Cfg_gate "cfg" "" 6 6 "use:serde_json::Value" "a" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/output_schema.rs" Test_attr "test" "" 9 9 "fn:exec_review_rejects_output_schema" "" "test";
    la "exec/tests/suite/output_schema.rs" Cfg_gate "cfg" "" 44 44 "fn:exec_includes_output_schema_in_request" "as" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/output_schema.rs" Tokio_test_attr "tokio::test" "" 45 45 "fn:exec_includes_output_schema_in_request" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/prompt_stdin.rs *)
    la "exec/tests/suite/prompt_stdin.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/prompt_stdin.rs" Allow_attr "allow" "" 2 2 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/prompt_stdin.rs" Tokio_test_attr "tokio::test" "" 8 8 "fn:exec_appends_piped_stdin_to_prompt_argument" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/prompt_stdin.rs" Tokio_test_attr "tokio::test" "" 42 42 "fn:exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/prompt_stdin.rs" Tokio_test_attr "tokio::test" "" 75 75 "fn:exec_dash_prompt_reads_stdin_as_the_prompt" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/prompt_stdin.rs" Tokio_test_attr "tokio::test" "" 109 109 "fn:exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/prompt_stdin.rs" Test_attr "test" "" 142 142 "fn:exec_without_prompt_argument_rejects_empty_piped_stdin" "" "test";
    la "exec/tests/suite/prompt_stdin.rs" Test_attr "test" "" 157 157 "fn:exec_dash_prompt_rejects_empty_piped_stdin" "" "test";

    (* exec/tests/suite/resume.rs *)
    la "exec/tests/suite/resume.rs" Allow_attr "allow" "" 1 1 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 130 130 "fn:exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 153 153 "fn:exec_resume_last_appends_to_existing_file" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 254 254 "fn:exec_resume_last_repairs_rollout_missing_from_state_db" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 301 301 "fn:exec_resume_last_trusts_usable_state_db_candidate" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 365 365 "fn:exec_resume_last_skips_mismatched_state_db_candidate" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 422 422 "fn:exec_resume_last_accepts_prompt_after_flag_in_json_mode" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 470 470 "fn:exec_resume_last_respects_cwd_filter_and_all_flag" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 583 583 "fn:exec_resume_accepts_global_flags_after_subcommand" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 631 631 "fn:exec_resume_includes_output_schema_in_request" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 687 687 "fn:exec_resume_and_fork_append_piped_stdin_to_prompt" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 737 737 "fn:exec_resume_by_id_appends_to_existing_file" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 826 826 "fn:exec_oss_uses_the_provider_default_unless_a_model_is_requested" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Cfg_gate "cfg" "" 873 873 "fn:exec_resume_enforces_read_only_on_first_shell_call" "as" "cfg(unix)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 874 874 "fn:exec_resume_enforces_read_only_on_first_shell_call" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Cfg_gate "cfg" "fn:exec_resume_enforces_read_only_on_first_shell_call" 878 878 "if:super::sandbox::linux_sandbox_test_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 954 954 "fn:exec_resume_adds_only_requested_roots_to_saved_workspace" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 1018 1018 "fn:exec_resume_restores_unnamed_read_only_from_legacy_history" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Cfg_gate "cfg" "" 1074 1074 "fn:exec_resume_preserves_explicit_legacy_workspace_settings" "as" "cfg(unix)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 1075 1075 "fn:exec_resume_preserves_explicit_legacy_workspace_settings" "as" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 1182 1182 "fn:exec_resume_preserves_cli_configuration_overrides" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 1257 1257 "fn:exec_resume_accepts_images_after_subcommand" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 1312 1312 "fn:exec_fork_rejects_turn_options_without_a_prompt" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/resume.rs" Tokio_test_attr "tokio::test" "" 1360 1360 "fn:exec_fork_creates_distinct_threads_with_and_without_a_prompt" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/sandbox.rs *)
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(unix)";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:spawn_command_under_sandbox" 30 30 "let:codex_linux_sandbox_exe" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:spawn_command_under_sandbox" 35 35 "let:codex_linux_sandbox_exe" "a" "cfg(target_os = \"macos\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "" 96 96 "fn:linux_sandbox_test_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "" 121 121 "fn:can_apply_linux_sandbox_policy" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Tokio_test_attr "tokio::test" "" 149 149 "fn:python_multiprocessing_lock_works_under_sandbox" "" "tokio::test";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:python_multiprocessing_lock_works_under_sandbox" 152 152 "let:sandbox_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:python_multiprocessing_lock_works_under_sandbox" 157 157 "let:sandbox_env" "a" "cfg(not(target_os = \"linux\"))";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:python_multiprocessing_lock_works_under_sandbox" 159 159 "let:writable_roots" "a" "cfg(target_os = \"macos\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:python_multiprocessing_lock_works_under_sandbox" 166 166 "let:writable_roots" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Tokio_test_attr "tokio::test" "" 211 211 "fn:python_getpwuid_works_under_sandbox" "" "tokio::test";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:python_getpwuid_works_under_sandbox" 214 214 "let:sandbox_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:python_getpwuid_works_under_sandbox" 219 219 "let:sandbox_env" "a" "cfg(not(target_os = \"linux\"))";
    la "exec/tests/suite/sandbox.rs" Tokio_test_attr "tokio::test" "" 257 257 "fn:sandbox_distinguishes_command_and_policy_cwds" "" "tokio::test";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:sandbox_distinguishes_command_and_policy_cwds" 260 260 "let:sandbox_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:sandbox_distinguishes_command_and_policy_cwds" 265 265 "let:sandbox_env" "a" "cfg(not(target_os = \"linux\"))";
    la "exec/tests/suite/sandbox.rs" Tokio_test_attr "tokio::test" "" 348 348 "fn:sandbox_blocks_first_time_dot_codex_creation" "" "tokio::test";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:sandbox_blocks_first_time_dot_codex_creation" 351 351 "let:sandbox_env" "a" "cfg(target_os = \"linux\")";
    la "exec/tests/suite/sandbox.rs" Cfg_gate "cfg" "fn:sandbox_blocks_first_time_dot_codex_creation" 356 356 "let:sandbox_env" "a" "cfg(not(target_os = \"linux\"))";
    la "exec/tests/suite/sandbox.rs" Tokio_test_attr "tokio::test" "" 492 492 "fn:allow_unix_socketpair_recvfrom" "" "tokio::test";

    (* exec/tests/suite/seatbelt.rs *)
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 18 18 "fn:codex_home_symlink_opt_out_uses_loaded_user_config" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 290 290 "fn:seatbelt_enforces_brace_alternation_and_escaped_deny_globs" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 330 330 "fn:seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 366 366 "fn:seatbelt_blocks_renaming_dynamic_glob_ancestors" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 405 405 "fn:seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 448 448 "fn:seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 473 473 "fn:seatbelt_deny_globs_block_writes_to_existing_and_new_files" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 537 537 "fn:seatbelt_standard_profiles_preserve_expected_filesystem_access" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 574 574 "fn:seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 717 717 "fn:seatbelt_globstar_protects_files_and_ancestors_at_every_depth" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 759 759 "fn:seatbelt_brace_alternatives_with_slashes_protect_each_branch" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 810 810 "fn:seatbelt_protects_directory_trees_created_after_policy_application" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 850 850 "fn:seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 892 892 "fn:seatbelt_blocks_protected_ancestor_moves_across_writable_roots" "" "tokio::test";
    la "exec/tests/suite/seatbelt.rs" Tokio_test_attr "tokio::test" "" 948 948 "fn:seatbelt_blocks_creating_files_matched_by_denied_globs" "" "tokio::test";

    (* exec/tests/suite/server_error_exit.rs *)
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(not(target_os = \"windows\"))";
    la "exec/tests/suite/server_error_exit.rs" Allow_attr "allow" "" 2 2 "crate" "ia" "allow(clippy::unwrap_used)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 6 6 "use:pretty_assertions::assert_eq" "a" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 8 8 "use:std::process::Stdio" "a" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 10 10 "use:tokio::io::AsyncReadExt" "a" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 13 13 "fn:sigterm_stops_the_command_and_child_with_blocked_json_stdout" "as" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Tokio_test_attr "tokio::test" "" 14 14 "fn:sigterm_stops_the_command_and_child_with_blocked_json_stdout" "s" "tokio::test";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 19 19 "fn:sigterm_stops_the_command_and_child_with_blocked_human_stderr" "as" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Tokio_test_attr "tokio::test" "" 20 20 "fn:sigterm_stops_the_command_and_child_with_blocked_human_stderr" "s" "tokio::test";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 25 25 "enum:BlockedPipe" "a" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 31 31 "impl:BlockedPipe" "a" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 57 57 "fn:nonblocking_output_delivers_the_whole_message_once" "as" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Tokio_test_attr "tokio::test" "" 58 58 "fn:nonblocking_output_delivers_the_whole_message_once" "s" "tokio::test";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "" 101 101 "fn:check_sigterm_cleanup" "a" "cfg(unix)";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "fn:check_sigterm_cleanup" 133 133 "stmt:cli.args" "a" "cfg(target_os = \"macos\")";
    la "exec/tests/suite/server_error_exit.rs" Cfg_gate "cfg" "fn:check_sigterm_cleanup" 135 135 "stmt:cli.arg" "a" "cfg(not(target_os = \"macos\"))";
    la "exec/tests/suite/server_error_exit.rs" Tokio_test_attr "tokio::test" "" 163 163 "fn:exits_non_zero_when_server_reports_error" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/server_error_exit.rs" Tokio_test_attr "tokio::test" "" 189 189 "fn:gateway_spend_limit_sanitizes_only_human_output" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";

    (* exec/tests/suite/worktree.rs *)
    la "exec/tests/suite/worktree.rs" Tokio_test_attr "tokio::test" "" 61 61 "fn:worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" "a" "tokio::test(flavor = \"multi_thread\", worker_threads = 2)";
    la "exec/tests/suite/worktree.rs" Tokio_test_attr "tokio::test" "" 400 400 "fn:rejected_thread_start_reports_the_unbound_checkout" "" "tokio::test";
    la "exec/tests/suite/worktree.rs" Test_attr "test" "" 464 464 "fn:worktree_rejects_remote_defaults_before_allocation" "" "test";
    la "exec/tests/suite/worktree.rs" Test_attr "test" "" 491 491 "fn:worktree_rejects_ignored_config_before_allocation" "" "test";
  ]


let kind_count k =
  List.length
    (List.filter (fun i -> i.la_kind = k) live_attribute_items)

let domain_count d =
  List.length
    (List.filter
       (fun i -> domain_of_file i.la_file = d)
       live_attribute_items)

let has_flag ch i =
  String.fold_left (fun acc c -> acc || c = ch) false i.la_flags

let count_where p =
  List.length (List.filter p live_attribute_items)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains needle s =
  let n = String.length needle and m = String.length s in
  let rec go k =
    k + n <= m && (String.sub s k n = needle || go (k + 1))
  in
  n = 0 || go 0

let distinct_item_files =
  List.sort_uniq String.compare
    (List.map (fun i -> i.la_file) live_attribute_items)

let registry_files =
  Codex_cli_doctor_integration_exec_outcomes.distinct_files

let test_items =
  List.filter
    (fun i -> i.la_kind = Test_attr || i.la_kind = Tokio_test_attr)
    live_attribute_items

let live_attribute_goldens_check () =
  [
    ("610 attributes", List.length live_attribute_items = 610);
    ("284 tokio::test attributes", kind_count Tokio_test_attr = 284);
    ("162 cfg attributes", kind_count Cfg_gate = 162);
    ("140 test attributes", kind_count Test_attr = 140);
    ("12 allow attributes", kind_count Allow_attr = 12);
    ("7 path attributes", kind_count Path_attr = 7);
    ("3 derive attributes", kind_count Derive_attr = 3);
    ("2 cfg_attr attributes", kind_count Cfg_attr_gate = 2);
    ("no other attribute heads", kind_count Other_attr = 0);
    ( "380 integration attributes",
      domain_count Integration_attr = 380 );
    ("194 exec attributes", domain_count Exec_attr = 194);
    ("30 doctor attributes", domain_count Doctor_attr = 30);
    ("6 support attributes", domain_count Support_attr = 6);
    ( "support carries no test attribute",
      List.for_all
        (fun i -> domain_of_file i.la_file <> Support_attr)
        test_items );
    ("424 test attributes", List.length test_items = 424);
    ( "189 bare tokio::test",
      count_where (fun i -> i.la_detail = "tokio::test") = 189 );
    ( "89 tokio multi_thread worker_threads 2",
      count_where
        (fun i ->
          i.la_detail
          = "tokio::test(flavor = \"multi_thread\", worker_threads = 2)")
      = 89 );
    ( "5 tokio multi_thread worker_threads 4",
      count_where
        (fun i -> contains "worker_threads = 4" i.la_detail)
      = 5 );
    ( "1 tokio multi_thread worker_threads 1",
      count_where
        (fun i -> contains "worker_threads = 1" i.la_detail)
      = 1 );
    ( "test targets equal round-2 registry exactly",
      List.sort_uniq String.compare
        (List.map
           (fun i -> i.la_file ^ "\x00" ^ i.la_target)
           test_items)
      = List.sort_uniq String.compare
          (List.map
             (fun c ->
               c.Codex_cli_doctor_integration_exec_outcomes
                .lc_file
               ^ "\x00fn:"
               ^ c.Codex_cli_doctor_integration_exec_outcomes
                  .lc_name)
             Codex_cli_doctor_integration_exec_outcomes
             .live_cases) );
    ( "test kind agrees with round-2 registry per case",
      List.for_all
        (fun c ->
          let open Codex_cli_doctor_integration_exec_outcomes in
          match
            List.find_opt
              (fun i ->
                i.la_file = c.lc_file
                && i.la_target = "fn:" ^ c.lc_name)
              test_items
          with
          | None -> false
          | Some i -> (
              match c.lc_kind with
              | Sync -> i.la_detail = "test"
              | Tokio_current -> i.la_detail = "tokio::test"
              | Tokio_multi n ->
                  i.la_detail
                  = "tokio::test(flavor = \"multi_thread\", worker_threads = "
                    ^ string_of_int n ^ ")"))
        Codex_cli_doctor_integration_exec_outcomes.live_cases );
    ("31 inner attributes", count_where (has_flag 'i') = 31);
    ( "19 inner cfg whole-file gates",
      count_where
        (fun i -> has_flag 'i' i && i.la_kind = Cfg_gate)
      = 19 );
    ( "12 inner allow, every allow is inner",
      count_where
        (fun i -> has_flag 'i' i && i.la_kind = Allow_attr)
      = 12
      && List.for_all
           (fun i ->
             i.la_kind <> Allow_attr || has_flag 'i' i)
           live_attribute_items );
    ( "inner attributes target crate",
      List.for_all
        (fun i -> has_flag 'i' i = (i.la_target = "crate"))
        live_attribute_items );
    ( "25 files carry inner attributes",
      List.length
        (List.sort_uniq String.compare
           (List.map
              (fun i -> i.la_file)
              (List.filter (has_flag 'i')
                 live_attribute_items)))
      = 25 );
    ( "579 outer attributes",
      count_where (fun i -> not (has_flag 'i' i)) = 579 );
    ( "143 outer cfg attributes",
      count_where
        (fun i ->
          i.la_kind = Cfg_gate && not (has_flag 'i' i))
      = 143 );
    ( "57 outer cfg on fn",
      count_where
        (fun i ->
          i.la_kind = Cfg_gate
          && starts_with "fn:" i.la_target)
      = 57 );
    ( "29 outer cfg on let",
      count_where
        (fun i ->
          i.la_kind = Cfg_gate
          && starts_with "let:" i.la_target)
      = 29 );
    ( "21 outer cfg on use",
      count_where
        (fun i ->
          i.la_kind = Cfg_gate
          && starts_with "use:" i.la_target)
      = 21 );
    ( "69 cfg(unix) attributes",
      count_where (fun i -> i.la_detail = "cfg(unix)") = 69 );
    ( "32 distinct attribute bodies",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun i -> i.la_detail)
              live_attribute_items))
      = 32 );
    ( "102 stacked outer attributes in 51 pairs",
      count_where (has_flag 's') = 102 );
    ( "47 cfg-gated cases stacked with a test attribute",
      count_where
        (fun i ->
          i.la_kind = Cfg_gate && has_flag 's' i
          && starts_with "fn:" i.la_target)
      = 47 );
    ( "2 cfg_attr ignore, both multiline and stacked",
      count_where
        (fun i ->
          i.la_kind = Cfg_attr_gate && has_flag 'm' i
          && has_flag 's' i
          && contains "ignore = " i.la_detail)
      = 2
      && count_where (has_flag 'm') = 2 );
    ( "7 eq-form attributes, all path on mod",
      count_where (has_flag 'e') = 7
      && List.for_all
           (fun i ->
             not (has_flag 'e' i)
             || (i.la_kind = Path_attr
                 && starts_with "mod:" i.la_target))
           live_attribute_items );
    ( "551 top-level attributes",
      count_where (fun i -> i.la_parent = "") = 551 );
    ( "58 fn-parented attributes",
      count_where (fun i -> starts_with "fn:" i.la_parent)
      = 58 );
    ( "1 enum-parented attribute",
      count_where (fun i -> starts_with "enum:" i.la_parent)
      = 1 );
    ( "test attributes are all top-level fn targets",
      List.for_all
        (fun i ->
          i.la_parent = "" && starts_with "fn:" i.la_target)
        test_items );
    ("66 files carry attributes",
     List.length distinct_item_files = 66);
    ( "item files are 63 registry + 3 support",
      List.for_all
        (fun f ->
          List.mem f registry_files || List.mem f support_files)
        distinct_item_files
      && List.length
           (List.filter
              (fun f -> List.mem f registry_files)
              distinct_item_files)
         = 63
      && List.length
           (List.filter
              (fun f -> List.mem f support_files)
              distinct_item_files)
         = 3 );
    ( "only common/remote_exec.rs carries no attribute",
      not
        (List.mem "cli/tests/common/remote_exec.rs"
           distinct_item_files) );
    ( "54 attributes in heaviest file daemon_startup.rs",
      count_where
        (fun i -> i.la_file = "cli/tests/daemon_startup.rs")
      = 54 );
    ( "attribute lines unique per file",
      let keys =
        List.map
          (fun i -> i.la_file ^ "\x00" ^ string_of_int i.la_line)
          live_attribute_items
      in
      List.length (List.sort_uniq String.compare keys)
      = List.length keys );
    ( "detail starts with head path",
      List.for_all
        (fun i -> starts_with i.la_name i.la_detail)
        live_attribute_items );
    ( "args flag matches detail",
      List.for_all
        (fun i -> has_flag 'a' i = contains "(" i.la_detail)
        live_attribute_items );
    ( "multiline flag matches line span",
      List.for_all
        (fun i ->
          has_flag 'm' i = (i.la_line <> i.la_end_line))
        live_attribute_items );
    ( "kind matches head path",
      List.for_all
        (fun i ->
          match i.la_kind with
          | Test_attr -> i.la_name = "test"
          | Tokio_test_attr -> i.la_name = "tokio::test"
          | Cfg_gate -> i.la_name = "cfg"
          | Cfg_attr_gate -> i.la_name = "cfg_attr"
          | Allow_attr -> i.la_name = "allow"
          | Path_attr -> i.la_name = "path"
          | Derive_attr -> i.la_name = "derive"
          | Other_attr -> false)
        live_attribute_items );
  ]
