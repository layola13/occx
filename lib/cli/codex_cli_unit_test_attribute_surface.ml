(* Cli completeness deepening round 25: unit-test
   attribute surface (2026-12-25; upstream 52baeae).

   Remaining untranscribed cli surface was 0; round
   24 transcribed the live-test attribute layer, and
   rounds 17-19, 21 and 23 pinned the 447 unit cases
   (cli/src 357 + exec/src 76 + arg0/src 14, 49
   files) by environment/configuration, network,
   async/time, fixture/helper definitions and
   imports -- but the unit attribute layer, and the
   mounting attributes that wire the test modules
   in, were never transcribed as their own surface
   (round 19 recorded only the per-case kind, round
   21 the 28 #[path] module declarations).  Scope is
   the test scope of the 49 registry files (whole
   file for the 28 *_tests.rs, the #[cfg(test)] mod
   tests body for the 21 inline files) plus the 77
   mounting attributes in the 69-file universe (49
   registry + 20 wiring-only parents): 28 wiring
   cfg + path pairs and 21 inline cfg(test) gates.
   This module transcribes every attribute 1:1 in
   file/line order (string/comment/raw-string
   aware; the r"..." raw strings in desktop_app/
   windows.rs and doctor/output.rs initially hid
   their 26 cases from a hash-only raw-string
   mask, caught by exact reconciliation against
   the registry): 562 attributes in all 69 files,
   485 in test scope + 77 mounting.

   - Heads: test 359, tokio::test 88, cfg 83,
     path 28, derive 3, ignore 1; zero census
     allow, cfg_attr, should_panic, doc, inline,
     must_use, deprecated and every other attribute
     -- six heads, 44 distinct bodies.  Unlike the
     live suite (ignore only inside cfg_attr), the
     unit suite has the sole bare ignore in either
     suite: blocked_probe_fixture, reason verbatim,
     stacked under its test attribute; that gate
     was registered nowhere before this round.
   - Test attributes are the registry: test 359 +
     tokio::test 88 = 447, target fn set equal to
     the round-19 unit_test_cases exactly, kind
     agreement per case (359 sync, 87 bare tokio,
     1 start_paused -- the doctor MCP HEAD-timeout
     case; no multi_thread flavor anywhere, where
     live had 95).  23 cases are cfg-gated
     (cfg + test 13, cfg + tokio::test 8,
     test + cfg 2), plus the ignore stack.
   - Mounting: cfg(test) 48 (27 wiring + 21
     inline, matching round 19's 48 cfg(test)
     sites) and cfg(all(test, unix)) 1 wiring
     daemon_update_tests, each wiring cfg stacked
     with its path (28 cfg + path pairs, targets
     mod:tests 20 + 8 file-named mods); the 21
     inline gates target mod:tests and stack with
     nothing.  Inner attributes 6, all cfg(test)
     at line 1 of a *_tests.rs file (janitor,
     daemon_update, doctor auth, exec_server_args,
     login_status, exec remote) -- no inner allow
     anywhere, where live had 12.
   - Test-scope cfg 34 by target: fn 24 (23 cases
     + the macos-only helper write_macos_bundle,
     sole unstacked test-scope cfg on a fn), crate
     6 (the inner gates), use 2 (both cfg(windows)
     arg0 std windows extension traits, matching
     round 23), let 2 (the complementary
     cfg(not(windows))/cfg(windows) cwd pair in
     one doctor case, the only fn-parented
     attributes).  cfg bodies: cfg(test) 54,
     cfg(windows) 8, macos 6, any(macos, linux,
     windows) 6, unix 3, target_os windows 3,
     not(windows)/not(target_os windows)/
     all(test, unix) 1 each.
   - Stacking: 52 adjacent outer pairs (104
     attributes), never a triple: cfg + path 28,
     cfg + test 13, cfg + tokio::test 8,
     test + cfg 2, test + ignore 1.  No attribute
     is multiline (live had 2).  derive 3, all
     top-level (RecordingProgress Default,
     Failure Clone+Copy, TestLogWriter Clone).
     Placement: top-level 560, fn-parented 2.
     Areas: cli 448, exec 90, arg0 24; heaviest
     file cli/src/main.rs 138, then doctor.rs 55.

   Detail is the attribute body with whitespace
   normalized; name is the head path; target is
   the annotated item/statement (crate for inner).
   Flags: i = inner, a = parenthesized args,
   e = name = value form, m = multiline,
   s = stacked with an adjacent outer attribute,
   w = mounting (wiring/inline gate).  Goldens
   pin every aggregate, the 69 = 49 registry + 20
   wiring-only file relation, exact test-target
   set and kind agreement against the round-19
   registry, stacking, parenting and shape/flag
   agreement.  Nothing here expands an attribute;
   correctness replay of the 447 stays with the
   differential loop.

   Reuse: no ococ code carried verbatim and no
   ococ overlap found to register (ococ has no
   codex unit-test surface); attribute data is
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
  | Ignore_attr
  | Other_attr

type attribute_area = Cli_attr | Exec_attr | Arg0_attr

type unit_attribute_item = {
  ua_file : string;
  ua_kind : attribute_kind;
  ua_name : string; (* head path *)
  ua_parent : string;
      (* "" = top-level, else "fn:<enclosing fn>" etc. *)
  ua_line : int;
  ua_end_line : int;
  ua_target : string;
      (* annotated item/statement, "crate" if inner *)
  ua_flags : string;
      (* i inner, a args, e eq, m multi, s stacked, w mounting *)
  ua_detail : string; (* normalized attribute body *)
}

let ua file kind name parent line end_line target flags detail =
  {
    ua_file = file;
    ua_kind = kind;
    ua_name = name;
    ua_parent = parent;
    ua_line = line;
    ua_end_line = end_line;
    ua_target = target;
    ua_flags = flags;
    ua_detail = detail;
  }

let wiring_only_files =
  [
    "cli/src/config_override_args.rs";
    "cli/src/daemon_install.rs";
    "cli/src/debug_sandbox/cloud_config.rs";
    "cli/src/doctor/desktop/macos_security.rs";
    "cli/src/doctor/desktop/windows_security.rs";
    "cli/src/doctor/disk.rs";
    "cli/src/doctor/filesystem_paths.rs";
    "cli/src/doctor/network.rs";
    "cli/src/doctor/sandbox.rs";
    "cli/src/doctor/security.rs";
    "cli/src/doctor/windows_dev_drive.rs";
    "cli/src/mcp_cmd.rs";
    "cli/src/mcp_login.rs";
    "cli/src/plugin_cmd.rs";
    "exec/src/cli.rs";
    "exec/src/event_processor_with_human_output.rs";
    "exec/src/event_processor_with_jsonl_output.rs";
    "exec/src/lib.rs";
    "exec/src/main.rs";
    "exec/src/remote.rs";
  ]

let area_of_file file =
  if String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_attr
  else if
    String.length file >= 5 && String.sub file 0 5 = "arg0/"
  then Arg0_attr
  else Cli_attr

let unit_attribute_items =
  [


    (* arg0/src/janitor_tests.rs *)
    ua "arg0/src/janitor_tests.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(test)";
    ua "arg0/src/janitor_tests.rs" Cfg_gate "cfg" "" 10 10 "use:std::os::windows::fs::OpenOptionsExt" "a" "cfg(windows)";
    ua "arg0/src/janitor_tests.rs" Test_attr "test" "" 15 15 "fn:janitor_keeps_cleaning_after_a_lock_error" "" "test";
    ua "arg0/src/janitor_tests.rs" Test_attr "test" "" 45 45 "fn:janitor_keeps_cleaning_after_a_removal_error" "s" "test";
    ua "arg0/src/janitor_tests.rs" Cfg_gate "cfg" "" 46 46 "fn:janitor_keeps_cleaning_after_a_removal_error" "as" "cfg(windows)";
    ua "arg0/src/janitor_tests.rs" Test_attr "test" "" 81 81 "fn:janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" "s" "test";
    ua "arg0/src/janitor_tests.rs" Cfg_gate "cfg" "" 82 82 "fn:janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" "as" "cfg(windows)";

    (* arg0/src/lib.rs *)
    ua "arg0/src/lib.rs" Cfg_gate "cfg" "" 591 591 "mod:janitor_tests" "asw" "cfg(test)";
    ua "arg0/src/lib.rs" Path_attr "path" "" 592 592 "mod:janitor_tests" "esw" "path = \"janitor_tests.rs\"";
    ua "arg0/src/lib.rs" Cfg_gate "cfg" "" 595 595 "mod:tests" "aw" "cfg(test)";
    ua "arg0/src/lib.rs" Cfg_gate "cfg" "" 611 611 "use:std::os::windows::process::CommandExt" "a" "cfg(windows)";
    ua "arg0/src/lib.rs" Cfg_gate "cfg" "" 667 667 "fn:windows_batch_alias_preserves_unicode_executable_paths" "as" "cfg(windows)";
    ua "arg0/src/lib.rs" Test_attr "test" "" 668 668 "fn:windows_batch_alias_preserves_unicode_executable_paths" "s" "test";
    ua "arg0/src/lib.rs" Cfg_gate "cfg" "" 699 699 "fn:windows_batch_alias_preserves_cross_volume_executable_paths" "as" "cfg(windows)";
    ua "arg0/src/lib.rs" Test_attr "test" "" 700 700 "fn:windows_batch_alias_preserves_cross_volume_executable_paths" "s" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 711 711 "fn:linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 733 733 "fn:path_env_can_prepend_package_path_before_arg0_alias_dir" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 755 755 "fn:temporary_codex_home_warning_explains_how_to_fix_path" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 766 766 "fn:package_path_survives_arg0_alias_setup_failure" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 801 801 "fn:run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 842 842 "fn:helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 885 885 "fn:janitor_skips_dirs_without_lock_file" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 897 897 "fn:janitor_skips_dirs_with_held_lock" "" "test";
    ua "arg0/src/lib.rs" Test_attr "test" "" 911 911 "fn:janitor_removes_dirs_with_unlocked_lock" "" "test";

    (* cli/src/bin/logs_client.rs *)
    ua "cli/src/bin/logs_client.rs" Cfg_gate "cfg" "" 381 381 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/bin/logs_client.rs" Test_attr "test" "" 387 387 "fn:log_level_threshold_includes_more_severe_levels" "" "test";
    ua "cli/src/bin/logs_client.rs" Test_attr "test" "" 405 405 "fn:log_level_rejects_aliases_and_unknown_values" "" "test";
    ua "cli/src/bin/logs_client.rs" Test_attr "test" "" 412 412 "fn:log_level_accepts_canonical_values_case_insensitively" "" "test";
    ua "cli/src/bin/logs_client.rs" Tokio_test_attr "tokio::test" "" 421 421 "fn:direct_db_skips_codex_home_config" "" "tokio::test";
    ua "cli/src/bin/logs_client.rs" Cfg_gate "cfg" "" 445 445 "fn:direct_db_preserves_non_utf8_path" "as" "cfg(unix)";
    ua "cli/src/bin/logs_client.rs" Tokio_test_attr "tokio::test" "" 446 446 "fn:direct_db_preserves_non_utf8_path" "s" "tokio::test";

    (* cli/src/config_override_args.rs *)
    ua "cli/src/config_override_args.rs" Cfg_gate "cfg" "" 111 111 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/config_override_args.rs" Path_attr "path" "" 112 112 "mod:tests" "esw" "path = \"config_override_args_tests.rs\"";

    (* cli/src/config_override_args_tests.rs *)
    ua "cli/src/config_override_args_tests.rs" Test_attr "test" "" 11 11 "fn:retired_command_names_require_an_explicit_root_prompt" "" "test";
    ua "cli/src/config_override_args_tests.rs" Test_attr "test" "" 31 31 "fn:preserves_scoped_overrides_and_forwarded_arguments" "" "test";
    ua "cli/src/config_override_args_tests.rs" Test_attr "test" "" 82 82 "fn:fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" "" "test";
    ua "cli/src/config_override_args_tests.rs" Tokio_test_attr "tokio::test" "" 115 115 "fn:app_server_sets_the_allowed_login_method_at_startup" "" "tokio::test";
    ua "cli/src/config_override_args_tests.rs" Test_attr "test" "" 150 150 "fn:legacy_daemon_can_replay_saved_toggles_on_the_control_socket" "" "test";
    ua "cli/src/config_override_args_tests.rs" Test_attr "test" "" 170 170 "fn:conflicting_approvals_reviewer_choices_across_scopes" "" "test";

    (* cli/src/daemon_install.rs *)
    ua "cli/src/daemon_install.rs" Cfg_gate "cfg" "" 40 40 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/daemon_install.rs" Path_attr "path" "" 41 41 "mod:tests" "esw" "path = \"daemon_install_tests.rs\"";

    (* cli/src/daemon_install_tests.rs *)
    ua "cli/src/daemon_install_tests.rs" Test_attr "test" "" 3 3 "fn:running_daemon_replacement_prompt" "" "test";

    (* cli/src/daemon_update_tests.rs *)
    ua "cli/src/daemon_update_tests.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(test)";
    ua "cli/src/daemon_update_tests.rs" Tokio_test_attr "tokio::test" "" 12 12 "fn:package_update_runs_outside_the_project" "" "tokio::test";
    ua "cli/src/daemon_update_tests.rs" Test_attr "test" "" 107 107 "fn:daemon_handoff_uses_selected_executable_and_propagates_failure" "" "test";

    (* cli/src/debug_sandbox.rs *)
    ua "cli/src/debug_sandbox.rs" Cfg_gate "cfg" "" 890 890 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 968 968 "fn:debug_sandbox_honors_active_permission_profiles" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1031 1031 "fn:debug_sandbox_honors_config_profile_loader_overrides" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1098 1098 "fn:debug_sandbox_honors_explicit_legacy_sandbox_mode" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1170 1170 "fn:debug_sandbox_defaults_legacy_configs_to_read_only" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1212 1212 "fn:debug_sandbox_honors_explicit_builtin_permission_profile" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1249 1249 "fn:debug_sandbox_honors_explicit_cloud_managed_permission_profile" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1293 1293 "fn:debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1335 1335 "fn:debug_sandbox_honors_explicit_named_permission_profile" "" "tokio::test";
    ua "cli/src/debug_sandbox.rs" Tokio_test_attr "tokio::test" "" 1379 1379 "fn:debug_sandbox_uses_explicit_cwd" "" "tokio::test";

    (* cli/src/debug_sandbox/cloud_config.rs *)
    ua "cli/src/debug_sandbox/cloud_config.rs" Cfg_gate "cfg" "" 55 55 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/debug_sandbox/cloud_config.rs" Path_attr "path" "" 56 56 "mod:tests" "esw" "path = \"cloud_config_tests.rs\"";

    (* cli/src/debug_sandbox/cloud_config_tests.rs *)
    ua "cli/src/debug_sandbox/cloud_config_tests.rs" Tokio_test_attr "tokio::test" "" 39 39 "fn:sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" "" "tokio::test";
    ua "cli/src/debug_sandbox/cloud_config_tests.rs" Tokio_test_attr "tokio::test" "" 165 165 "fn:sandbox_state_skips_cloud_bootstrap" "" "tokio::test";

    (* cli/src/debug_sandbox/pid_tracker.rs *)
    ua "cli/src/debug_sandbox/pid_tracker.rs" Cfg_gate "cfg" "" 277 277 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Test_attr "test" "" 284 284 "fn:pid_is_alive_detects_current_process" "" "test";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Cfg_gate "cfg" "" 290 290 "fn:list_child_pids_includes_spawned_child" "as" "cfg(target_os = \"macos\")";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Test_attr "test" "" 291 291 "fn:list_child_pids_includes_spawned_child" "s" "test";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Cfg_gate "cfg" "" 317 317 "fn:pid_tracker_collects_spawned_children" "as" "cfg(target_os = \"macos\")";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Tokio_test_attr "tokio::test" "" 318 318 "fn:pid_tracker_collects_spawned_children" "s" "tokio::test";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Cfg_gate "cfg" "" 345 345 "fn:pid_tracker_collects_bash_subshell_descendants" "as" "cfg(target_os = \"macos\")";
    ua "cli/src/debug_sandbox/pid_tracker.rs" Tokio_test_attr "tokio::test" "" 346 346 "fn:pid_tracker_collects_bash_subshell_descendants" "s" "tokio::test";

    (* cli/src/desktop_app/mac.rs *)
    ua "cli/src/desktop_app/mac.rs" Cfg_gate "cfg" "" 352 352 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/desktop_app/mac.rs" Test_attr "test" "" 375 375 "fn:finds_chatgpt_app_with_codex_bundle_identifier" "" "test";
    ua "cli/src/desktop_app/mac.rs" Test_attr "test" "" 387 387 "fn:ignores_classic_chatgpt_app" "" "test";
    ua "cli/src/desktop_app/mac.rs" Tokio_test_attr "tokio::test" "" 400 400 "fn:rejects_unsigned_app_with_codex_bundle_identifier" "" "tokio::test";
    ua "cli/src/desktop_app/mac.rs" Tokio_test_attr "tokio::test" "" 417 417 "fn:rejects_valid_signature_without_openai_signing_identity" "" "tokio::test";
    ua "cli/src/desktop_app/mac.rs" Tokio_test_attr "tokio::test" "" 458 458 "fn:refuses_to_launch_unsigned_existing_codex_app" "" "tokio::test";
    ua "cli/src/desktop_app/mac.rs" Test_attr "test" "" 475 475 "fn:parses_mount_point_from_tab_separated_hdiutil_output" "" "test";
    ua "cli/src/desktop_app/mac.rs" Test_attr "test" "" 484 484 "fn:parses_mount_point_with_spaces" "" "test";
    ua "cli/src/desktop_app/mac.rs" Test_attr "test" "" 493 493 "fn:codex_new_thread_url_encodes_workspace_path" "" "test";

    (* cli/src/desktop_app/windows.rs *)
    ua "cli/src/desktop_app/windows.rs" Cfg_gate "cfg" "" 87 87 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/desktop_app/windows.rs" Test_attr "test" "" 94 94 "fn:display_workspace_path_removes_windows_extended_prefix" "" "test";
    ua "cli/src/desktop_app/windows.rs" Test_attr "test" "" 102 102 "fn:display_workspace_path_preserves_unc_prefix" "" "test";
    ua "cli/src/desktop_app/windows.rs" Test_attr "test" "" 110 110 "fn:display_workspace_path_leaves_regular_paths_unchanged" "" "test";
    ua "cli/src/desktop_app/windows.rs" Test_attr "test" "" 118 118 "fn:codex_new_thread_url_encodes_windows_workspace_path" "" "test";
    ua "cli/src/desktop_app/windows.rs" Test_attr "test" "" 126 126 "fn:codex_new_thread_url_preserves_verbatim_workspace_path" "" "test";

    (* cli/src/doctor.rs *)
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "" 95 95 "mod:auth_tests" "asw" "cfg(test)";
    ua "cli/src/doctor.rs" Path_attr "path" "" 96 96 "mod:auth_tests" "esw" "path = \"doctor/auth_tests.rs\"";
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "" 98 98 "mod:desktop_tests" "asw" "cfg(test)";
    ua "cli/src/doctor.rs" Path_attr "path" "" 99 99 "mod:desktop_tests" "esw" "path = \"doctor/desktop_tests.rs\"";
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "" 3209 3209 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor.rs" Derive_attr "derive" "" 3222 3222 "struct:RecordingProgress" "a" "derive(Default)";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3270 3270 "fn:overall_status_prefers_fail" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3279 3279 "fn:websocket_probe_human_output" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3361 3361 "fn:websocket_error_detail_preserves_categories_without_wire_values" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3455 3455 "fn:run_sync_check_notifies_progress" "" "test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 3471 3471 "fn:run_async_check_notifies_progress" "" "tokio::test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3488 3488 "fn:startup_warning_counts_group_known_sources" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3513 3513 "fn:config_overrides_from_interactive_preserves_global_options" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3556 3556 "fn:redacted_json_report_structures_and_sanitizes_details" "" "test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 3662 3662 "fn:mcp_check_ignores_disabled_servers" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 3694 3694 "fn:mcp_check_warns_for_optional_http_reachability" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 3717 3717 "fn:mcp_check_reports_both_missing_token_and_unreachable_url" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 3734 3734 "fn:mcp_check_fails_required_remote_stdio_env_var" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 3762 3762 "fn:mcp_check_does_not_probe_environment_stdio_on_the_host" "" "tokio::test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3782 3782 "fn:provider_specific_auth_allows_non_openai_provider_without_env_key" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3800 3800 "fn:provider_specific_auth_fails_when_provider_env_key_is_missing" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3822 3822 "fn:stored_auth_validation_rejects_missing_api_key" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3842 3842 "fn:stored_auth_validation_rejects_missing_chatgpt_tokens" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3864 3864 "fn:stored_auth_validation_handles_personal_access_token" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3888 3888 "fn:provider_reachability_mode_uses_api_key_auth" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3959 3959 "fn:provider_reachability_uses_active_provider_endpoint" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 3984 3984 "fn:provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4022 4022 "fn:provider_reachability_skips_route_probe_for_bedrock" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4037 4037 "fn:provider_reachability_api_key_does_not_require_chatgpt" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4060 4060 "fn:provider_reachability_chatgpt_uses_inference_endpoint" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4073 4073 "fn:provider_reachability_outcome_reports_required_failures" "" "test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4091 4091 "fn:provider_reachability_route_404_fails_bad_base_url_path" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4132 4132 "fn:provider_reachability_route_401_keeps_reachability_ok" "" "tokio::test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4168 4168 "fn:rollout_stats_details_count_plain_and_compressed_files" "" "test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4219 4219 "fn:http_probe_treats_http_status_as_reachable" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4242 4242 "fn:mcp_http_probe_falls_back_to_get_when_head_times_out" "a" "tokio::test(start_paused = true)";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4291 4291 "fn:mcp_check_fails_required_missing_stdio_command" "" "tokio::test";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4317 4317 "fn:mcp_check_skips_host_path_checks_for_remote_stdio" "" "tokio::test";
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "fn:mcp_check_skips_host_path_checks_for_remote_stdio" 4319 4319 "let:cwd" "a" "cfg(not(windows))";
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "fn:mcp_check_skips_host_path_checks_for_remote_stdio" 4321 4321 "let:cwd" "a" "cfg(windows)";
    ua "cli/src/doctor.rs" Tokio_test_attr "tokio::test" "" 4342 4342 "fn:mcp_check_validates_remote_stdio_cwd" "" "tokio::test";
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "" 4381 4381 "fn:read_probe_file_rejects_unreadable_file" "as" "cfg(unix)";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4382 4382 "fn:read_probe_file_rejects_unreadable_file" "s" "test";
    ua "cli/src/doctor.rs" Cfg_gate "cfg" "" 4404 4404 "fn:executable_path_exists_rejects_non_executable_file" "as" "cfg(unix)";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4405 4405 "fn:executable_path_exists_rejects_non_executable_file" "s" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4428 4428 "fn:should_enable_color_respects_terminal_inputs" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4499 4499 "fn:terminal_check_dumb_requires_interactive_stream" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4553 4553 "fn:terminal_check_warns_for_narrow_terminal" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4572 4572 "fn:terminal_check_warns_for_declared_narrow_terminal" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4588 4588 "fn:terminal_check_warns_for_non_utf8_locale" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4607 4607 "fn:terminal_check_prioritizes_unreadable_terminfo_over_warnings" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4653 4653 "fn:terminal_check_reports_remote_indicators_as_present_only" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4673 4673 "fn:terminal_check_includes_windows_console_details" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4689 4689 "fn:terminal_check_allows_missing_tmux_details" "" "test";
    ua "cli/src/doctor.rs" Test_attr "test" "" 4700 4700 "fn:color_output_summary_reports_disabled_reasons" "" "test";

    (* cli/src/doctor/auth_tests.rs *)
    ua "cli/src/doctor/auth_tests.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(test)";
    ua "cli/src/doctor/auth_tests.rs" Tokio_test_attr "tokio::test" "" 12 12 "fn:auth_check_reports_authenticated_workload_identity_without_stored_credentials" "" "tokio::test";

    (* cli/src/doctor/background.rs *)
    ua "cli/src/doctor/background.rs" Cfg_gate "cfg" "" 233 233 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/background.rs" Tokio_test_attr "tokio::test" "" 258 258 "fn:not_running_background_server_stays_ok_without_version" "" "tokio::test";
    ua "cli/src/doctor/background.rs" Test_attr "test" "" 276 276 "fn:running_background_server_reports_app_server_version" "" "test";
    ua "cli/src/doctor/background.rs" Tokio_test_attr "tokio::test" "" 289 289 "fn:failed_version_probe_reports_unavailable" "" "tokio::test";
    ua "cli/src/doctor/background.rs" Tokio_test_attr "tokio::test" "" 315 315 "fn:configured_updates_and_missing_updater_record_are_visible" "" "tokio::test";
    ua "cli/src/doctor/background.rs" Test_attr "test" "" 347 347 "fn:invalid_settings_are_not_reported_as_effective" "" "test";

    (* cli/src/doctor/desktop/macos_security.rs *)
    ua "cli/src/doctor/desktop/macos_security.rs" Cfg_gate "cfg" "" 234 234 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/desktop/macos_security.rs" Path_attr "path" "" 235 235 "mod:tests" "esw" "path = \"macos_security_tests.rs\"";

    (* cli/src/doctor/desktop/macos_security_tests.rs *)
    ua "cli/src/doctor/desktop/macos_security_tests.rs" Test_attr "test" "" 11 11 "fn:only_matching_enforced_apple_security_events_are_failures" "" "test";
    ua "cli/src/doctor/desktop/macos_security_tests.rs" Test_attr "test" "" 37 37 "fn:gatekeeper_failures_require_actionable_security_evidence" "" "test";
    ua "cli/src/doctor/desktop/macos_security_tests.rs" Test_attr "test" "" 52 52 "fn:exhaustion_and_unavailable_history_have_actionable_warnings" "" "test";

    (* cli/src/doctor/desktop/windows_security.rs *)
    ua "cli/src/doctor/desktop/windows_security.rs" Cfg_gate "cfg" "" 230 230 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/desktop/windows_security.rs" Path_attr "path" "" 231 231 "mod:tests" "esw" "path = \"windows_security_tests.rs\"";

    (* cli/src/doctor/desktop/windows_security_tests.rs *)
    ua "cli/src/doctor/desktop/windows_security_tests.rs" Cfg_gate "cfg" "" 9 9 "fn:an_unavailable_reader_is_not_reported_as_clean" "as" "cfg(not(target_os = \"windows\"))";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" Tokio_test_attr "tokio::test" "" 10 10 "fn:an_unavailable_reader_is_not_reported_as_clean" "s" "tokio::test";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" Test_attr "test" "" 15 15 "fn:every_source_distinguishes_audits_from_blocks" "" "test";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" Test_attr "test" "" 32 32 "fn:defender_distinguishes_detection_and_remediation" "" "test";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" Test_attr "test" "" 48 48 "fn:only_trusted_codex_executables_are_reported" "" "test";
    ua "cli/src/doctor/desktop/windows_security_tests.rs" Test_attr "test" "" 62 62 "fn:evidence_is_bounded_redacted_and_correctly_classified" "" "test";

    (* cli/src/doctor/desktop_tests.rs *)
    ua "cli/src/doctor/desktop_tests.rs" Test_attr "test" "" 12 12 "fn:current_desktop_session_reports_the_latest_local_handshake" "" "test";
    ua "cli/src/doctor/desktop_tests.rs" Test_attr "test" "" 37 37 "fn:failed_handshake_does_not_expose_sensitive_log_fields" "" "test";
    ua "cli/src/doctor/desktop_tests.rs" Test_attr "test" "" 57 57 "fn:handshake_failure_in_the_middle_of_a_log_segment_is_detected" "" "test";
    ua "cli/src/doctor/desktop_tests.rs" Test_attr "test" "" 74 74 "fn:stopped_desktop_does_not_report_a_failure" "" "test";

    (* cli/src/doctor/disk.rs *)
    ua "cli/src/doctor/disk.rs" Cfg_gate "cfg" "" 176 176 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/disk.rs" Path_attr "path" "" 177 177 "mod:tests" "esw" "path = \"disk_tests.rs\"";

    (* cli/src/doctor/disk_tests.rs *)
    ua "cli/src/doctor/disk_tests.rs" Test_attr "test" "" 15 15 "fn:disk_capacity_is_reported_without_loaded_configuration" "" "test";
    ua "cli/src/doctor/disk_tests.rs" Test_attr "test" "" 29 29 "fn:disk_capacity_thresholds_produce_complete_diagnostics" "" "test";
    ua "cli/src/doctor/disk_tests.rs" Test_attr "test" "" 103 103 "fn:disk_measurement_errors_produce_complete_warning_diagnostics" "" "test";
    ua "cli/src/doctor/disk_tests.rs" Test_attr "test" "" 143 143 "fn:nonexistent_relative_codex_home_uses_current_directory_capacity" "" "test";

    (* cli/src/doctor/filesystem_paths.rs *)
    ua "cli/src/doctor/filesystem_paths.rs" Cfg_gate "cfg" "" 373 373 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/filesystem_paths.rs" Path_attr "path" "" 374 374 "mod:tests" "esw" "path = \"filesystem_paths_tests.rs\"";

    (* cli/src/doctor/filesystem_paths_tests.rs *)
    ua "cli/src/doctor/filesystem_paths_tests.rs" Test_attr "test" "" 22 22 "fn:deduplicates_literal_paths_without_expanding_globs_or_special_paths" "" "test";
    ua "cli/src/doctor/filesystem_paths_tests.rs" Tokio_test_attr "tokio::test" "" 91 91 "fn:attributes_paths_inherited_through_managed_profiles_to_their_config_layer" "" "tokio::test";
    ua "cli/src/doctor/filesystem_paths_tests.rs" Tokio_test_attr "tokio::test" "" 198 198 "fn:returns_when_a_probe_process_does_not_exit" "" "tokio::test";
    ua "cli/src/doctor/filesystem_paths_tests.rs" Test_attr "test" "" 214 214 "fn:blocked_probe_fixture" "s" "test";
    ua "cli/src/doctor/filesystem_paths_tests.rs" Ignore_attr "ignore" "" 215 215 "fn:blocked_probe_fixture" "es" "ignore = \"subprocess fixture for the bounded filesystem probe test\"";
    ua "cli/src/doctor/filesystem_paths_tests.rs" Tokio_test_attr "tokio::test" "" 220 220 "fn:attributes_home_relative_subtree_paths_to_their_config_layer" "" "tokio::test";
    ua "cli/src/doctor/filesystem_paths_tests.rs" Tokio_test_attr "tokio::test" "" 251 251 "fn:excludes_scoped_origins_replaced_by_a_scalar_grant" "" "tokio::test";

    (* cli/src/doctor/git.rs *)
    ua "cli/src/doctor/git.rs" Cfg_gate "cfg" "" 114 114 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/git.rs" Test_attr "test" "" 120 120 "fn:warns_when_git_repo_has_no_git_executable" "" "test";
    ua "cli/src/doctor/git.rs" Test_attr "test" "" 134 134 "fn:reports_git_candidates_and_repo_metadata" "" "test";

    (* cli/src/doctor/network.rs *)
    ua "cli/src/doctor/network.rs" Cfg_gate "cfg" "" 222 222 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/network.rs" Path_attr "path" "" 223 223 "mod:tests" "esw" "path = \"network_tests.rs\"";

    (* cli/src/doctor/network_tests.rs *)
    ua "cli/src/doctor/network_tests.rs" Tokio_test_attr "tokio::test" "" 12 12 "fn:provider_reachability_rejects_proxy_authentication_challenges" "" "tokio::test";

    (* cli/src/doctor/output.rs *)
    ua "cli/src/doctor/output.rs" Cfg_gate "cfg" "" 1198 1198 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1352 1352 "fn:render_human_report_includes_details_by_default_without_color" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1415 1415 "fn:render_human_report_snapshot_covers_environment_rows" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1496 1496 "fn:render_human_report_supports_summary_output_without_color" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1543 1543 "fn:render_human_report_includes_threads_row_in_environment" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1565 1565 "fn:render_human_report_includes_memories_db_in_state_health_summary" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1596 1596 "fn:render_human_report_supports_ascii_output" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1651 1651 "fn:render_human_report_includes_redacted_details" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1665 1665 "fn:render_human_report_explains_terminal_warning_issue" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1704 1704 "fn:render_human_report_promotes_notes_without_changing_statuses" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1782 1782 "fn:render_human_report_expands_feature_flags_with_all" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1811 1811 "fn:detail_value_colors_inline_statuses_and_low_signal_values" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1826 1826 "fn:update_note_emphasizes_available_version_and_dims_context" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1837 1837 "fn:redact_detail_distinguishes_database_paths_from_field_labels" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1858 1858 "fn:redact_detail_sanitizes_urls" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1870 1870 "fn:redact_detail_sanitizes_secret_url_path_segments" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1880 1880 "fn:redact_detail_preserves_env_var_names" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1888 1888 "fn:redact_detail_preserves_missing_env_diagnostics" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1925 1925 "fn:missing_env_diagnostics_in_json_and_text" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1955 1955 "fn:redact_detail_preserves_secret_presence_booleans" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1967 1967 "fn:render_human_report_can_emit_color" "" "test";
    ua "cli/src/doctor/output.rs" Test_attr "test" "" 1981 1981 "fn:copyable_items_use_check_status" "" "test";

    (* cli/src/doctor/progress.rs *)
    ua "cli/src/doctor/progress.rs" Cfg_gate "cfg" "" 100 100 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/progress.rs" Test_attr "test" "" 104 104 "fn:progress_is_quiet_for_json" "" "test";
    ua "cli/src/doctor/progress.rs" Test_attr "test" "" 113 113 "fn:progress_is_quiet_for_non_tty" "" "test";
    ua "cli/src/doctor/progress.rs" Test_attr "test" "" 122 122 "fn:progress_is_quiet_for_dumb_terminal" "" "test";
    ua "cli/src/doctor/progress.rs" Test_attr "test" "" 131 131 "fn:progress_is_shown_for_human_tty_output" "" "test";

    (* cli/src/doctor/sandbox.rs *)
    ua "cli/src/doctor/sandbox.rs" Cfg_gate "cfg" "" 359 359 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/sandbox.rs" Path_attr "path" "" 360 360 "mod:tests" "esw" "path = \"sandbox_tests.rs\"";

    (* cli/src/doctor/sandbox_tests.rs *)
    ua "cli/src/doctor/sandbox_tests.rs" Tokio_test_attr "tokio::test" "" 8 8 "fn:reports_missing_linux_sandbox_helper" "" "tokio::test";
    ua "cli/src/doctor/sandbox_tests.rs" Cfg_gate "cfg" "" 27 27 "fn:reports_refresh_failure_after_setup_completed" "as" "cfg(target_os = \"windows\")";
    ua "cli/src/doctor/sandbox_tests.rs" Tokio_test_attr "tokio::test" "" 28 28 "fn:reports_refresh_failure_after_setup_completed" "s" "tokio::test";
    ua "cli/src/doctor/sandbox_tests.rs" Cfg_gate "cfg" "" 92 92 "fn:rejects_oversized_setup_failure_reports" "as" "cfg(target_os = \"windows\")";
    ua "cli/src/doctor/sandbox_tests.rs" Tokio_test_attr "tokio::test" "" 93 93 "fn:rejects_oversized_setup_failure_reports" "s" "tokio::test";
    ua "cli/src/doctor/sandbox_tests.rs" Cfg_gate "cfg" "" 133 133 "fn:reports_malformed_setup_failure_reports" "as" "cfg(target_os = \"windows\")";
    ua "cli/src/doctor/sandbox_tests.rs" Tokio_test_attr "tokio::test" "" 134 134 "fn:reports_malformed_setup_failure_reports" "s" "tokio::test";

    (* cli/src/doctor/security.rs *)
    ua "cli/src/doctor/security.rs" Cfg_gate "cfg" "" 252 252 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/security.rs" Path_attr "path" "" 253 253 "mod:tests" "esw" "path = \"security_tests.rs\"";

    (* cli/src/doctor/security_tests.rs *)
    ua "cli/src/doctor/security_tests.rs" Test_attr "test" "" 8 8 "fn:no_endpoint_products_require_no_remediation" "" "test";
    ua "cli/src/doctor/security_tests.rs" Test_attr "test" "" 17 17 "fn:unavailable_endpoint_inspection_does_not_require_remediation" "" "test";
    ua "cli/src/doctor/security_tests.rs" Test_attr "test" "" 28 28 "fn:each_endpoint_product_requires_vendor_specific_app_exclusions" "" "test";
    ua "cli/src/doctor/security_tests.rs" Test_attr "test" "" 135 135 "fn:multiple_endpoint_products_each_get_distinct_guidance" "" "test";
    ua "cli/src/doctor/security_tests.rs" Test_attr "test" "" 159 159 "fn:endpoint_product_guidance_preserves_structured_json_contract" "" "test";
    ua "cli/src/doctor/security_tests.rs" Test_attr "test" "" 173 173 "fn:detected_products_preserve_partial_inspection_visibility" "" "test";

    (* cli/src/doctor/system.rs *)
    ua "cli/src/doctor/system.rs" Cfg_gate "cfg" "" 105 105 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/system.rs" Test_attr "test" "" 111 111 "fn:system_check_reports_os_language_locale_editor_and_pager_env" "" "test";
    ua "cli/src/doctor/system.rs" Test_attr "test" "" 154 154 "fn:system_check_handles_missing_os_language" "" "test";

    (* cli/src/doctor/thread_inventory.rs *)
    ua "cli/src/doctor/thread_inventory.rs" Cfg_gate "cfg" "" 744 744 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 753 753 "fn:thread_inventory_check_ok_when_rollouts_match_db" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 796 796 "fn:thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 855 855 "fn:thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 891 891 "fn:thread_inventory_check_ignores_invalid_utf8_after_session_metadata" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 916 916 "fn:thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 950 950 "fn:thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 974 974 "fn:thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1030 1030 "fn:thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1059 1059 "fn:thread_inventory_check_ignores_compression_temp_files" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1081 1081 "fn:thread_id_from_rollout_falls_back_for_legacy_non_meta_record" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1107 1107 "fn:thread_id_from_rollout_uses_metadata_after_pre_header_record" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1141 1141 "fn:thread_id_from_rollout_uses_metadata_at_header_line_limit" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1182 1182 "fn:thread_id_from_rollout_stops_after_legacy_header_line_limit" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Tokio_test_attr "tokio::test" "" 1208 1208 "fn:thread_id_from_rollout_rejects_unusable_headers" "" "tokio::test";
    ua "cli/src/doctor/thread_inventory.rs" Test_attr "test" "" 1410 1410 "fn:source_category_coarsens_structured_sources" "" "test";
    ua "cli/src/doctor/thread_inventory.rs" Test_attr "test" "" 1425 1425 "fn:count_summary_caps_distinct_values" "" "test";

    (* cli/src/doctor/title.rs *)
    ua "cli/src/doctor/title.rs" Cfg_gate "cfg" "" 226 226 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 232 232 "fn:terminal_title_reports_default_items_and_git_project_name" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 261 261 "fn:terminal_title_reports_disabled_configuration" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 288 288 "fn:terminal_title_reports_project_config_fallback" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 312 312 "fn:terminal_title_accepts_configured_items" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 332 332 "fn:terminal_title_omits_project_when_project_item_is_not_selected" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 352 352 "fn:terminal_title_warns_for_invalid_configured_items" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 386 386 "fn:terminal_title_warns_when_all_configured_items_are_invalid" "" "test";
    ua "cli/src/doctor/title.rs" Test_attr "test" "" 407 407 "fn:terminal_title_project_value_uses_tui_truncation_shape" "" "test";

    (* cli/src/doctor/updates.rs *)
    ua "cli/src/doctor/updates.rs" Cfg_gate "cfg" "" 497 497 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/doctor/updates.rs" Tokio_test_attr "tokio::test" "" 502 502 "fn:version_http_probe_decodes_json_and_rejects_invalid_responses" "" "tokio::test";
    ua "cli/src/doctor/updates.rs" Cfg_gate "cfg" "" 569 569 "fn:macos_update_probe_uses_the_persisted_production_appcast_feed" "as" "cfg(target_os = \"macos\")";
    ua "cli/src/doctor/updates.rs" Test_attr "test" "" 570 570 "fn:macos_update_probe_uses_the_persisted_production_appcast_feed" "s" "test";
    ua "cli/src/doctor/updates.rs" Cfg_gate "cfg" "" 608 608 "fn:macos_staged_updates_require_a_newer_matching_extracted_bundle" "as" "cfg(target_os = \"macos\")";
    ua "cli/src/doctor/updates.rs" Tokio_test_attr "tokio::test" "" 609 609 "fn:macos_staged_updates_require_a_newer_matching_extracted_bundle" "s" "tokio::test";
    ua "cli/src/doctor/updates.rs" Test_attr "test" "" 642 642 "fn:windows_store_updates_compare_all_four_production_build_components" "" "test";
    ua "cli/src/doctor/updates.rs" Cfg_gate "cfg" "" 664 664 "fn:write_macos_bundle" "a" "cfg(target_os = \"macos\")";
    ua "cli/src/doctor/updates.rs" Test_attr "test" "" 680 680 "fn:is_newer_compares_plain_semver" "" "test";
    ua "cli/src/doctor/updates.rs" Test_attr "test" "" 687 687 "fn:update_action_labels_install_contexts" "" "test";

    (* cli/src/doctor/windows_dev_drive.rs *)
    ua "cli/src/doctor/windows_dev_drive.rs" Cfg_gate "cfg" "" 158 158 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/doctor/windows_dev_drive.rs" Path_attr "path" "" 159 159 "mod:tests" "esw" "path = \"windows_dev_drive_tests.rs\"";

    (* cli/src/doctor/windows_dev_drive_tests.rs *)
    ua "cli/src/doctor/windows_dev_drive_tests.rs" Test_attr "test" "" 8 8 "fn:the_windows_system_volume_is_not_a_dev_drive" "" "test";

    (* cli/src/exec_args_tests.rs *)
    ua "cli/src/exec_args_tests.rs" Test_attr "test" "" 7 7 "fn:exec_help_documents_cyber_access_program" "" "test";

    (* cli/src/exec_server_args_tests.rs *)
    ua "cli/src/exec_server_args_tests.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(test)";
    ua "cli/src/exec_server_args_tests.rs" Test_attr "test" "" 7 7 "fn:exec_server_help_documents_remote_options" "" "test";

    (* cli/src/login.rs *)
    ua "cli/src/login.rs" Cfg_gate "cfg" "" 798 798 "mod:status_tests" "asw" "cfg(test)";
    ua "cli/src/login.rs" Path_attr "path" "" 799 799 "mod:status_tests" "esw" "path = \"login_status_tests.rs\"";
    ua "cli/src/login.rs" Cfg_gate "cfg" "" 802 802 "mod:storage_tests" "asw" "cfg(test)";
    ua "cli/src/login.rs" Path_attr "path" "" 803 803 "mod:storage_tests" "esw" "path = \"login_storage_tests.rs\"";
    ua "cli/src/login.rs" Cfg_gate "cfg" "" 806 806 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/login.rs" Test_attr "test" "" 825 825 "fn:config_server_device_code_prompt_shows_verification_url_and_code" "" "test";
    ua "cli/src/login.rs" Tokio_test_attr "tokio::test" "" 837 837 "fn:logout_config_server_rejects_an_in_progress_first_login" "" "tokio::test";
    ua "cli/src/login.rs" Tokio_test_attr "tokio::test" "" 878 878 "fn:logout_config_server_respects_local_network_policy" "" "tokio::test";
    ua "cli/src/login.rs" Tokio_test_attr "tokio::test" "" 923 923 "fn:clears_existing_auth_before_login" "" "tokio::test";
    ua "cli/src/login.rs" Test_attr "test" "" 951 951 "fn:formats_long_key" "" "test";
    ua "cli/src/login.rs" Test_attr "test" "" 957 957 "fn:short_key_returns_stars" "" "test";

    (* cli/src/login_status_tests.rs *)
    ua "cli/src/login_status_tests.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(test)";
    ua "cli/src/login_status_tests.rs" Test_attr "test" "" 7 7 "fn:workload_identity_status_shows_chatgpt_principal_workspace_and_email" "" "test";
    ua "cli/src/login_status_tests.rs" Test_attr "test" "" 23 23 "fn:workload_identity_status_shows_chatgpt_identity_without_email" "" "test";
    ua "cli/src/login_status_tests.rs" Test_attr "test" "" 38 38 "fn:workload_identity_status_shows_api_service_account_and_project" "" "test";

    (* cli/src/login_storage_tests.rs *)
    ua "cli/src/login_storage_tests.rs" Test_attr "test" "" 11 11 "fn:login_default_filter_records_sanitized_storage_fallback" "" "test";
    ua "cli/src/login_storage_tests.rs" Test_attr "test" "" 67 67 "fn:login_storage_error_displays_context_and_cause" "" "test";

    (* cli/src/main.rs *)
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 59 59 "mod:exec_args_tests" "asw" "cfg(test)";
    ua "cli/src/main.rs" Path_attr "path" "" 60 60 "mod:exec_args_tests" "esw" "path = \"exec_args_tests.rs\"";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 62 62 "mod:exec_server_args_tests" "asw" "cfg(test)";
    ua "cli/src/main.rs" Path_attr "path" "" 63 63 "mod:exec_server_args_tests" "esw" "path = \"exec_server_args_tests.rs\"";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 2882 2882 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/main.rs" Test_attr "test" "" 2890 2890 "fn:interactive_tui_future_stays_bounded" "" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 2903 2903 "fn:windows_update_command_resolution_ignores_relative_path_entries" "as" "cfg(windows)";
    ua "cli/src/main.rs" Test_attr "test" "" 2904 2904 "fn:windows_update_command_resolution_ignores_relative_path_entries" "s" "test";
    ua "cli/src/main.rs" Tokio_test_attr "tokio::test" "" 2949 2949 "fn:updater_http_client_factory_honors_respect_system_proxy" "" "tokio::test";
    ua "cli/src/main.rs" Test_attr "test" "" 2970 2970 "fn:updater_http_client_factory_propagates_config_errors" "" "test";
    ua "cli/src/main.rs" Tokio_test_attr "tokio::test" "" 2980 2980 "fn:updater_http_client_factory_enforces_application_requirements" "" "tokio::test";
    ua "cli/src/main.rs" Test_attr "test" "" 3137 3137 "fn:profile_loader_overrides_use_explicit_codex_home" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3153 3153 "fn:profile_v2_is_rejected_for_config_management_subcommands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3158 3158 "fn:profile_v2_is_allowed_for_runtime_subcommands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3186 3186 "fn:import_remains_an_interactive_prompt" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3194 3194 "fn:profile_v2_rejects_non_plain_names_at_parse_time" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3201 3201 "fn:worktree_flag_supports_interactive_exec_and_explicit_fork_positions" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3236 3236 "fn:worktree_flag_rejects_unsupported_session_and_management_commands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3270 3270 "fn:exec_resume_last_accepts_prompt_positional" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3288 3288 "fn:exec_resume_accepts_output_flags_after_subcommand" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3322 3322 "fn:dangerous_bypass_conflicts_with_approval_policy" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3335 3335 "fn:approve_for_me_configures_interactive_mode" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3356 3356 "fn:approve_for_me_help_explains_interactive_scope_and_hides_alias" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3369 3369 "fn:approve_for_me_defaults_propagate_from_root_to_exec" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3384 3384 "fn:later_exec_sandbox_partially_overrides_approve_for_me" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3408 3408 "fn:later_approve_for_me_overrides_root_exec_sandbox" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3429 3429 "fn:later_resume_approval_policy_partially_overrides_approve_for_me" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3456 3456 "fn:approve_for_me_preserves_root_permissions_for_later_sessions" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3489 3489 "fn:approve_for_me_conflicts_with_explicit_interactive_permissions" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3519 3519 "fn:debug_prompt_input_parses_prompt_and_images" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3545 3545 "fn:debug_models_parses_bundled_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3560 3560 "fn:responses_subcommand_is_not_registered" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3576 3576 "fn:queue_help_lists_supported_options" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3593 3593 "fn:tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3609 3609 "fn:plugin_marketplace_help_uses_plugin_namespace" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3628 3628 "fn:plugin_marketplace_add_parses_under_plugin" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3637 3637 "fn:plugin_marketplace_upgrade_parses_under_plugin" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3646 3646 "fn:plugin_add_parses_under_plugin" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3661 3661 "fn:plugin_list_parses_under_plugin" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3670 3670 "fn:plugin_remove_parses_under_plugin" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3685 3685 "fn:update_parses_as_update_subcommand" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3691 3691 "fn:archive_merges_scoped_tui_flags" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3726 3726 "fn:delete_force_requires_uuid" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3738 3738 "fn:sandbox_runs_launcher_executable" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3749 3749 "fn:sandbox_uninstall_respects_command_separator" "" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 3781 3781 "fn:sandbox_parses_permission_profile" "as" "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))";
    ua "cli/src/main.rs" Test_attr "test" "" 3782 3782 "fn:sandbox_parses_permission_profile" "s" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 3802 3802 "fn:sandbox_parses_legacy_permissions_profile_alias" "as" "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))";
    ua "cli/src/main.rs" Test_attr "test" "" 3803 3803 "fn:sandbox_parses_legacy_permissions_profile_alias" "s" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 3823 3823 "fn:sandbox_help_only_shows_singular_permission_profile" "as" "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))";
    ua "cli/src/main.rs" Test_attr "test" "" 3824 3824 "fn:sandbox_help_only_shows_singular_permission_profile" "s" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 3831 3831 "fn:sandbox_parses_permissions_profile_short_alias" "as" "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))";
    ua "cli/src/main.rs" Test_attr "test" "" 3832 3832 "fn:sandbox_parses_permissions_profile_short_alias" "s" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 3846 3846 "fn:sandbox_parses_config_profile" "as" "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))";
    ua "cli/src/main.rs" Test_attr "test" "" 3847 3847 "fn:sandbox_parses_config_profile" "s" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 3861 3861 "fn:sandbox_rejects_explicit_profile_controls_without_profile" "as" "cfg(any(target_os = \"macos\", target_os = \"linux\", target_os = \"windows\"))";
    ua "cli/src/main.rs" Test_attr "test" "" 3862 3862 "fn:sandbox_rejects_explicit_profile_controls_without_profile" "s" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3870 3870 "fn:plugin_marketplace_remove_parses_under_plugin" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3879 3879 "fn:marketplace_no_longer_parses_at_top_level" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3914 3914 "fn:format_exit_messages_skips_zero_usage" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3921 3921 "fn:format_exit_messages_preserves_auth_env_through_tui_runner" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3948 3948 "fn:format_exit_messages_includes_session_id_without_resume_hint" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3960 3960 "fn:format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3974 3974 "fn:format_exit_messages_includes_resume_hint_for_fatal_exit" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 3992 3992 "fn:format_exit_messages_includes_resume_hint_without_color" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4008 4008 "fn:format_exit_messages_applies_color_when_enabled" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4025 4025 "fn:format_exit_messages_names_picker_item_when_thread_has_name" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4040 4040 "fn:format_exit_messages_colors_commands_and_thread_name" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4058 4058 "fn:resume_model_flag_applies_when_no_root_flags" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4069 4069 "fn:resume_and_fork_preserve_no_daemon" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4084 4084 "fn:resume_and_fork_preserve_no_alt_screen" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4096 4096 "fn:resume_picker_logic_none_and_not_last" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4105 4105 "fn:resume_picker_logic_last" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4114 4114 "fn:resume_last_accepts_prompt_positional" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4129 4129 "fn:resume_last_rejects_explicit_session_and_prompt" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4138 4138 "fn:resume_picker_logic_with_session_id" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4147 4147 "fn:resume_with_session_id_accepts_prompt_positional" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4158 4158 "fn:resume_all_flag_sets_show_all" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4165 4165 "fn:resume_include_non_interactive_flag_sets_source_filter_override" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4174 4174 "fn:resume_merges_option_flags" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4231 4231 "fn:resume_merges_dangerously_bypass_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4247 4247 "fn:resume_merges_bypass_hook_trust_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4259 4259 "fn:fork_picker_logic_none_and_not_last" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4268 4268 "fn:fork_picker_logic_last" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4277 4277 "fn:fork_last_accepts_prompt_positional" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4291 4291 "fn:fork_last_rejects_explicit_session_and_prompt" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4300 4300 "fn:fork_picker_logic_with_session_id" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4309 4309 "fn:fork_with_session_id_accepts_prompt_positional" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4320 4320 "fn:fork_all_flag_sets_show_all" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4327 4327 "fn:app_server_analytics_default_disabled_without_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4338 4338 "fn:app_server_remote_control_startup_flag_enables_remote_control" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4344 4344 "fn:app_server_analytics_default_enabled_with_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4351 4351 "fn:strict_config_parses_for_supported_commands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4384 4384 "fn:exec_server_forward_parses_shared_remote_options" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4413 4413 "fn:exec_server_forward_requires_registration_and_destination" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4439 4439 "fn:root_strict_config_is_supported_for_exec_server" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4448 4448 "fn:root_strict_config_is_rejected_for_unsupported_subcommands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4477 4477 "fn:app_server_subcommands_reject_strict_config" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4493 4493 "fn:reject_remote_flag_for_remote_control" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4512 4512 "fn:remote_control_pair_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4521 4521 "fn:remote_flag_parses_for_interactive_root" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4528 4528 "fn:remote_auth_token_env_flag_parses_for_interactive_root" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4544 4544 "fn:remote_flag_parses_for_resume_subcommand" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4557 4557 "fn:agents_subcommand_accepts_remote_session_options" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4590 4590 "fn:reject_remote_mode_for_non_interactive_subcommands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4604 4604 "fn:reject_remote_auth_token_env_for_non_interactive_subcommands" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4618 4618 "fn:reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4633 4633 "fn:app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4653 4653 "fn:app_server_rejects_invalid_code_mode_host_urls" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4681 4681 "fn:app_server_listen_websocket_url_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4694 4694 "fn:app_server_listen_stdio_url_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4704 4704 "fn:app_server_stdio_flag_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4710 4710 "fn:app_server_stdio_flag_conflicts_with_listen" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4723 4723 "fn:app_server_listen_unix_socket_url_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4735 4735 "fn:app_server_listen_unix_socket_path_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4749 4749 "fn:app_server_listen_off_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4755 4755 "fn:app_server_listen_invalid_url_fails_to_parse" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4762 4762 "fn:app_server_proxy_subcommand_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4773 4773 "fn:app_server_daemon_subcommands_parse" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4837 4837 "fn:app_server_proxy_sock_path_parses" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4853 4853 "fn:reject_remote_auth_token_env_for_app_server_proxy" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4865 4865 "fn:reject_remote_auth_token_env_for_app_server_version" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4879 4879 "fn:app_server_capability_token_flags_parse" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4902 4902 "fn:app_server_signed_bearer_flags_parse" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4934 4934 "fn:app_server_rejects_removed_insecure_non_loopback_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4944 4944 "fn:features_enable_parses_feature_name" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4957 4957 "fn:features_disable_parses_feature_name" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4970 4970 "fn:feature_toggles_known_features_generate_overrides" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4986 4986 "fn:feature_toggles_accept_legacy_linux_sandbox_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 4999 4999 "fn:feature_toggles_accept_removed_image_detail_original_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 5012 5012 "fn:feature_toggles_accept_removed_enable_fanout_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 5022 5022 "fn:feature_toggles_accept_removed_item_ids_flag" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 5032 5032 "fn:feature_toggles_unknown_feature_errors" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 5044 5044 "fn:strict_config_with_unknown_enable_errors" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 5050 5050 "fn:strict_config_with_unknown_disable_errors" "" "test";
    ua "cli/src/main.rs" Test_attr "test" "" 5056 5056 "fn:strict_config_with_compound_enable_errors" "" "test";
    ua "cli/src/main.rs" Cfg_gate "cfg" "" 5079 5079 "mod:daemon_update_tests" "asw" "cfg(all(test, unix))";
    ua "cli/src/main.rs" Path_attr "path" "" 5080 5080 "mod:daemon_update_tests" "esw" "path = \"daemon_update_tests.rs\"";

    (* cli/src/marketplace_cmd.rs *)
    ua "cli/src/marketplace_cmd.rs" Cfg_gate "cfg" "" 539 539 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/marketplace_cmd.rs" Test_attr "test" "" 544 544 "fn:sparse_paths_parse_before_or_after_source" "" "test";
    ua "cli/src/marketplace_cmd.rs" Test_attr "test" "" 574 574 "fn:upgrade_subcommand_parses_optional_marketplace_name" "" "test";
    ua "cli/src/marketplace_cmd.rs" Test_attr "test" "" 583 583 "fn:remove_subcommand_parses_marketplace_name" "" "test";

    (* cli/src/mcp_cmd.rs *)
    ua "cli/src/mcp_cmd.rs" Cfg_gate "cfg" "" 54 54 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/mcp_cmd.rs" Path_attr "path" "" 55 55 "mod:tests" "esw" "path = \"mcp_cmd_tests.rs\"";

    (* cli/src/mcp_cmd_tests.rs *)
    ua "cli/src/mcp_cmd_tests.rs" Test_attr "test" "" 16 16 "fn:oauth_client_secret_is_redacted_in_parsed_command_debug" "" "test";
    ua "cli/src/mcp_cmd_tests.rs" Test_attr "test" "" 45 45 "fn:oauth_client_secret_requires_url_and_client_id_without_disclosure" "" "test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 106 106 "fn:unrelated_edits_leave_admin_helper_grants_in_system_config" "" "tokio::test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 184 184 "fn:application_network_mcp_add_denies_initial_oauth_discovery_before_connect" "" "tokio::test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 219 219 "fn:application_network_mcp_add_discovers_when_policy_is_disabled" "" "tokio::test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 249 249 "fn:application_network_mcp_login_denies_even_an_allowed_mcp_server" "" "tokio::test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 296 296 "fn:application_network_loader_denies_unlisted_destination_before_connect" "" "tokio::test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 330 330 "fn:application_network_loader_allows_listed_https_destination_to_connect" "" "tokio::test";
    ua "cli/src/mcp_cmd_tests.rs" Tokio_test_attr "tokio::test" "" 365 365 "fn:application_network_loader_rejects_malformed_managed_policy" "" "tokio::test";

    (* cli/src/mcp_login.rs *)
    ua "cli/src/mcp_login.rs" Cfg_gate "cfg" "" 264 264 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/mcp_login.rs" Path_attr "path" "" 265 265 "mod:tests" "esw" "path = \"mcp_login_tests.rs\"";

    (* cli/src/mcp_login_tests.rs *)
    ua "cli/src/mcp_login_tests.rs" Test_attr "test" "" 8 8 "fn:callback_line_accepts_crlf_and_eof_after_input" "" "test";
    ua "cli/src/mcp_login_tests.rs" Test_attr "test" "" 21 21 "fn:callback_line_is_bounded_and_does_not_expose_input_in_errors" "" "test";

    (* cli/src/plugin_cmd.rs *)
    ua "cli/src/plugin_cmd.rs" Cfg_gate "cfg" "" 1193 1193 "mod:tests" "asw" "cfg(test)";
    ua "cli/src/plugin_cmd.rs" Path_attr "path" "" 1194 1194 "mod:tests" "esw" "path = \"plugin_cmd_tests.rs\"";

    (* cli/src/plugin_cmd_tests.rs *)
    ua "cli/src/plugin_cmd_tests.rs" Derive_attr "derive" "" 9 9 "enum:Failure" "a" "derive(Clone, Copy)";
    ua "cli/src/plugin_cmd_tests.rs" Test_attr "test" "" 36 36 "fn:plugin_list_treats_broken_pipe_as_success" "" "test";
    ua "cli/src/plugin_cmd_tests.rs" Test_attr "test" "" 55 55 "fn:plugin_list_preserves_other_output_errors" "" "test";

    (* cli/src/remote_control_cmd.rs *)
    ua "cli/src/remote_control_cmd.rs" Cfg_gate "cfg" "" 582 582 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 633 633 "fn:remote_control_human_start_messages_use_server_name" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 667 667 "fn:remote_control_human_lines_include_foreground_stop_hint_only" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 686 686 "fn:daemon_app_server_human_lines_include_path_and_version" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 700 700 "fn:remote_control_json_output_marks_foreground_or_daemon" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 740 740 "fn:remote_control_daemon_json_rejects_unstartable_status" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 753 753 "fn:remote_control_pairing_human_output_labels_the_manual_code" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 765 765 "fn:remote_control_pairing_json_output_preserves_pairing_artifacts" "" "test";
    ua "cli/src/remote_control_cmd.rs" Test_attr "test" "" 783 783 "fn:remote_control_pairing_human_output_requires_manual_code" "" "test";
    ua "cli/src/remote_control_cmd.rs" Tokio_test_attr "tokio::test" "" 796 796 "fn:foreground_wait_aborts_app_server_on_stop_signal" "" "tokio::test";
    ua "cli/src/remote_control_cmd.rs" Tokio_test_attr "tokio::test" "" 811 811 "fn:foreground_start_wait_stops_before_ready" "" "tokio::test";
    ua "cli/src/remote_control_cmd.rs" Tokio_test_attr "tokio::test" "" 833 833 "fn:foreground_start_wait_reports_app_server_exit_before_ready" "" "tokio::test";

    (* cli/src/sandbox_setup.rs *)
    ua "cli/src/sandbox_setup.rs" Cfg_gate "cfg" "" 165 165 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/sandbox_setup.rs" Test_attr "test" "" 169 169 "fn:parses_managed_user_identity" "" "test";
    ua "cli/src/sandbox_setup.rs" Test_attr "test" "" 190 190 "fn:requires_explicit_user_identity" "" "test";
    ua "cli/src/sandbox_setup.rs" Test_attr "test" "" 198 198 "fn:requires_codex_home_for_managed_user" "" "test";
    ua "cli/src/sandbox_setup.rs" Test_attr "test" "" 207 207 "fn:parses_setup_from_sandbox_command_args" "" "test";
    ua "cli/src/sandbox_setup.rs" Test_attr "test" "" 223 223 "fn:ignores_non_setup_sandbox_command_args" "" "test";

    (* cli/src/wsl_paths.rs *)
    ua "cli/src/wsl_paths.rs" Cfg_gate "cfg" "" 38 38 "mod:tests" "aw" "cfg(test)";
    ua "cli/src/wsl_paths.rs" Test_attr "test" "" 42 42 "fn:win_to_wsl_basic" "" "test";
    ua "cli/src/wsl_paths.rs" Test_attr "test" "" 55 55 "fn:normalize_is_noop_on_unix_paths" "" "test";

    (* exec/src/cli.rs *)
    ua "exec/src/cli.rs" Cfg_gate "cfg" "" 424 424 "mod:tests" "asw" "cfg(test)";
    ua "exec/src/cli.rs" Path_attr "path" "" 425 425 "mod:tests" "esw" "path = \"cli_tests.rs\"";

    (* exec/src/cli_tests.rs *)
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 4 4 "fn:cloud_exec_rejects_unsupported_options_before_starting_a_thread" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 19 19 "fn:cloud_exec_keeps_explicit_effort_out_of_config_overrides" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 37 37 "fn:resume_parses_prompt_after_global_flags" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 77 77 "fn:resume_accepts_output_flags_after_subcommand" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 103 103 "fn:fork_parses_prompt_after_global_flags" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 133 133 "fn:parses_config_isolation_flags" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 146 146 "fn:approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 155 155 "fn:approve_for_me_flag_conflicts_with_other_sandbox_modes" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 170 170 "fn:worktree_flag_is_accepted_after_fork_subcommand" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 179 179 "fn:worktree_flag_is_accepted_before_fork_subcommand" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 188 188 "fn:prompt_options_require_a_local_exec_prompt_resume_or_fork" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 208 208 "fn:reviewer_option_rejects_the_auto_review_preset" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 222 222 "fn:subagent_preference_follows_the_last_flag_on_local_prompts" "" "test";
    ua "exec/src/cli_tests.rs" Test_attr "test" "" 240 240 "fn:subagent_flags_require_a_fresh_local_exec_prompt" "" "test";

    (* exec/src/event_processor_with_human_output.rs *)
    ua "exec/src/event_processor_with_human_output.rs" Cfg_gate "cfg" "" 646 646 "mod:tests" "asw" "cfg(test)";
    ua "exec/src/event_processor_with_human_output.rs" Path_attr "path" "" 647 647 "mod:tests" "esw" "path = \"event_processor_with_human_output_tests.rs\"";

    (* exec/src/event_processor_with_human_output_tests.rs *)
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 35 35 "fn:mcp_progress_prints_changed_messages_for_active_calls" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 103 103 "fn:turn_diff_notifications_render_only_changes" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 215 215 "fn:suppresses_final_stdout_message_when_both_streams_are_terminals" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 224 224 "fn:prints_final_stdout_message_when_stdout_is_not_terminal" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 233 233 "fn:prints_final_stdout_message_when_stderr_is_not_terminal" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 242 242 "fn:suppresses_final_stdout_message_when_missing" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 250 250 "fn:prints_final_tty_message_when_not_yet_rendered" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 260 260 "fn:suppresses_final_tty_message_when_already_rendered" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 270 270 "fn:reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 281 281 "fn:reasoning_text_uses_raw_content_when_enabled" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 292 292 "fn:summarizes_disabled_permission_profile_as_danger_full_access" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 306 306 "fn:summarizes_external_permission_profile" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 322 322 "fn:summarizes_managed_workspace_write_permission_profile" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 354 354 "fn:summarizes_managed_read_only_permission_profile" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Tokio_test_attr "tokio::test" "" 368 368 "fn:config_summary_entries_include_only_writable_workspace_roots" "" "tokio::test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 434 434 "fn:final_message_from_turn_items_uses_latest_agent_message" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 468 468 "fn:final_message_from_turn_items_falls_back_to_latest_plan" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 489 489 "fn:turn_completed_recovers_final_message_from_turn_items" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 547 547 "fn:turn_completed_overwrites_stale_final_message_from_turn_items" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 606 606 "fn:turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 655 655 "fn:turn_failed_clears_stale_final_message" "" "test";
    ua "exec/src/event_processor_with_human_output_tests.rs" Test_attr "test" "" 705 705 "fn:turn_interrupted_clears_stale_final_message" "" "test";

    (* exec/src/event_processor_with_jsonl_output.rs *)
    ua "exec/src/event_processor_with_jsonl_output.rs" Cfg_gate "cfg" "" 903 903 "mod:tests" "asw" "cfg(test)";
    ua "exec/src/event_processor_with_jsonl_output.rs" Path_attr "path" "" 904 904 "mod:tests" "esw" "path = \"event_processor_with_jsonl_output_tests.rs\"";

    (* exec/src/event_processor_with_jsonl_output_tests.rs *)
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" Test_attr "test" "" 6 6 "fn:failed_turn_does_not_overwrite_output_last_message_file" "" "test";
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" Test_attr "test" "" 72 72 "fn:runtime_warning_emits_a_non_fatal_error_item" "" "test";
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" Test_attr "test" "" 100 100 "fn:raw_events_fill_gaps_without_duplicating_typed_items" "" "test";
    ua "exec/src/event_processor_with_jsonl_output_tests.rs" Test_attr "test" "" 181 181 "fn:mcp_tool_call_result_preserves_meta_in_jsonl_event" "" "test";

    (* exec/src/lib.rs *)
    ua "exec/src/lib.rs" Cfg_gate "cfg" "" 3080 3080 "mod:tests" "asw" "cfg(test)";
    ua "exec/src/lib.rs" Path_attr "path" "" 3081 3081 "mod:tests" "esw" "path = \"lib_tests.rs\"";

    (* exec/src/lib_tests.rs *)
    ua "exec/src/lib_tests.rs" Derive_attr "derive" "" 29 29 "struct:TestLogWriter" "a" "derive(Clone)";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 59 59 "fn:exec_default_stderr_filter_suppresses_otel_self_diagnostics" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 84 84 "fn:exec_root_span_can_be_parented_from_trace_context" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 103 103 "fn:builds_uncommitted_review_request" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 124 124 "fn:builds_commit_review_request_with_title" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 148 148 "fn:builds_custom_review_request_trims_prompt" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 171 171 "fn:decode_prompt_bytes_strips_utf8_bom" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 180 180 "fn:decode_prompt_bytes_decodes_utf16le_bom" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 190 190 "fn:decode_prompt_bytes_decodes_utf16be_bom" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 200 200 "fn:decode_prompt_bytes_rejects_utf32le_bom" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 218 218 "fn:decode_prompt_bytes_rejects_utf32be_bom" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 236 236 "fn:decode_prompt_bytes_rejects_invalid_utf8" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 246 246 "fn:prompt_with_stdin_context_wraps_stdin_block" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 256 256 "fn:prompt_with_stdin_context_preserves_trailing_newline" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 266 266 "fn:lagged_event_warning_message_is_explicit" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 274 274 "fn:goal_updates_take_effect_in_turn_completion_order" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 294 294 "fn:mcp_progress_is_filtered_to_the_primary_turn" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 317 317 "fn:runtime_warnings_are_filtered_to_the_primary_thread" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 376 376 "fn:cloud_exec_emits_only_the_first_start_for_the_admitted_turn" "" "test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 393 393 "fn:resume_lookup_model_providers_filters_only_last_lookup" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 429 429 "fn:turn_items_for_thread_returns_matching_turn_items" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 527 527 "fn:should_backfill_turn_completed_items_backfills_persisted_summaries_only" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 556 556 "fn:canceled_mcp_server_elicitation_response_uses_cancel_action" "" "test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 582 582 "fn:thread_start_params_include_review_policy_when_review_policy_is_manual_only" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 611 611 "fn:thread_start_params_include_review_policy_when_auto_review_is_enabled" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 634 634 "fn:thread_resume_params_only_include_explicit_approval_overrides" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 680 680 "fn:named_and_legacy_permissions_preserve_managed_fallbacks" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 794 794 "fn:thread_start_params_match_history_to_persistence" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 824 824 "fn:thread_lifecycle_params_preserve_hook_trust_bypass" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 855 855 "fn:active_profile_selection_uses_profile_id_only" "" "test";
    ua "exec/src/lib_tests.rs" Tokio_test_attr "tokio::test" "" 864 864 "fn:thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" "" "tokio::test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 904 904 "fn:session_configured_from_thread_response_uses_live_permissions_and_review_policy" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 924 924 "fn:session_configured_from_thread_response_preserves_thread_source" "" "test";
    ua "exec/src/lib_tests.rs" Test_attr "test" "" 938 938 "fn:session_configured_from_thread_response_preserves_parent_thread_id" "" "test";

    (* exec/src/main.rs *)
    ua "exec/src/main.rs" Cfg_gate "cfg" "" 59 59 "mod:tests" "asw" "cfg(test)";
    ua "exec/src/main.rs" Path_attr "path" "" 60 60 "mod:tests" "esw" "path = \"main_tests.rs\"";

    (* exec/src/main_tests.rs *)
    ua "exec/src/main_tests.rs" Test_attr "test" "" 4 4 "fn:top_cli_parses_resume_prompt_after_config_flag" "" "test";
    ua "exec/src/main_tests.rs" Test_attr "test" "" 41 41 "fn:rejects_unknown_root_override_even_with_resume_overrides" "" "test";

    (* exec/src/remote.rs *)
    ua "exec/src/remote.rs" Cfg_gate "cfg" "" 357 357 "mod:tests" "asw" "cfg(test)";
    ua "exec/src/remote.rs" Path_attr "path" "" 358 358 "mod:tests" "esw" "path = \"remote_tests.rs\"";

    (* exec/src/remote_tests.rs *)
    ua "exec/src/remote_tests.rs" Cfg_gate "cfg" "" 1 1 "crate" "ia" "cfg(test)";
    ua "exec/src/remote_tests.rs" Tokio_test_attr "tokio::test" "" 9 9 "fn:cloud_exec_only_replaces_output_after_recovering_the_completed_turn" "" "tokio::test";
  ]


let kind_count k =
  List.length
    (List.filter (fun i -> i.ua_kind = k) unit_attribute_items)

let area_count d =
  List.length
    (List.filter
       (fun i -> area_of_file i.ua_file = d)
       unit_attribute_items)

let has_flag ch i =
  String.fold_left (fun acc c -> acc || c = ch) false i.ua_flags

let count_where p =
  List.length (List.filter p unit_attribute_items)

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
    (List.map (fun i -> i.ua_file) unit_attribute_items)

let registry_files =
  List.map
    (fun f -> f.Codex_cli_src_unit_tests.utf_path)
    Codex_cli_src_unit_tests.unit_test_files

let test_items =
  List.filter
    (fun i -> i.ua_kind = Test_attr || i.ua_kind = Tokio_test_attr)
    unit_attribute_items

let unit_attribute_goldens_check () =
  [
    ("562 attributes", List.length unit_attribute_items = 562);
    ("359 test attributes", kind_count Test_attr = 359);
    ("88 tokio::test attributes", kind_count Tokio_test_attr = 88);
    ("83 cfg attributes", kind_count Cfg_gate = 83);
    ("28 path attributes", kind_count Path_attr = 28);
    ("3 derive attributes", kind_count Derive_attr = 3);
    ("1 ignore attribute", kind_count Ignore_attr = 1);
    ( "no allow/cfg_attr/other attribute heads",
      kind_count Allow_attr = 0 && kind_count Cfg_attr_gate = 0
      && kind_count Other_attr = 0 );
    ("448 cli attributes", area_count Cli_attr = 448);
    ("90 exec attributes", area_count Exec_attr = 90);
    ("24 arg0 attributes", area_count Arg0_attr = 24);
    ( "485 test-scope attributes",
      count_where (fun i -> not (has_flag 'w' i)) = 485 );
    ("77 mounting attributes", count_where (has_flag 'w') = 77);
    ( "28 wiring cfg stacked with path on mod",
      count_where
        (fun i ->
          i.ua_kind = Cfg_gate && has_flag 'w' i
          && has_flag 's' i)
      = 28
      && count_where
           (fun i ->
             i.ua_kind = Path_attr && has_flag 'w' i
             && has_flag 's' i && starts_with "mod:" i.ua_target)
         = 28 );
    ( "21 inline cfg(test) gates on mod:tests, unstacked",
      count_where
        (fun i ->
          i.ua_detail = "cfg(test)" && has_flag 'w' i
          && not (has_flag 's' i) && i.ua_target = "mod:tests")
      = 21 );
    ( "48 mounting cfg(test), 1 cfg(all(test, unix))",
      count_where
        (fun i -> i.ua_detail = "cfg(test)" && has_flag 'w' i)
      = 48
      && count_where
           (fun i -> i.ua_detail = "cfg(all(test, unix))")
         = 1 );
    ("447 test attributes", List.length test_items = 447);
    ( "87 bare tokio::test, 1 start_paused, no multi_thread",
      count_where (fun i -> i.ua_detail = "tokio::test") = 87
      && count_where
           (fun i ->
             i.ua_detail = "tokio::test(start_paused = true)")
         = 1
      && count_where (fun i -> contains "multi_thread" i.ua_detail)
         = 0 );
    ( "test targets equal round-19 registry exactly",
      List.sort_uniq String.compare
        (List.map
           (fun i -> i.ua_file ^ "\x00" ^ i.ua_target)
           test_items)
      = List.sort_uniq String.compare
          (List.map
             (fun c ->
               c.Codex_cli_src_unit_tests.utc_file
               ^ "\x00fn:"
               ^ c.Codex_cli_src_unit_tests.utc_name)
             Codex_cli_src_unit_tests.unit_test_cases) );
    ( "test kind agrees with round-19 registry per case",
      List.for_all
        (fun c ->
          let open Codex_cli_src_unit_tests in
          match
            List.find_opt
              (fun i ->
                i.ua_file = c.utc_file
                && i.ua_target = "fn:" ^ c.utc_name)
              test_items
          with
          | None -> false
          | Some i -> (
              match c.utc_kind with
              | Unit_sync -> i.ua_detail = "test"
              | Unit_async -> i.ua_detail = "tokio::test"
              | Unit_async_paused ->
                  i.ua_detail
                  = "tokio::test(start_paused = true)"))
        Codex_cli_src_unit_tests.unit_test_cases );
    ( "sole bare ignore stacked under its test attribute",
      count_where
        (fun i ->
          i.ua_kind = Ignore_attr && has_flag 's' i
          && i.ua_target = "fn:blocked_probe_fixture"
          && contains "subprocess fixture" i.ua_detail)
      = 1 );
    ( "6 inner attributes, all cfg(test) at line 1 on crate",
      count_where (has_flag 'i') = 6
      && List.for_all
           (fun i ->
             not (has_flag 'i' i)
             || (i.ua_detail = "cfg(test)" && i.ua_line = 1
                 && i.ua_target = "crate"
                 && not (has_flag 'w' i)))
           unit_attribute_items );
    ( "54 cfg(test) attributes",
      count_where (fun i -> i.ua_detail = "cfg(test)") = 54 );
    ( "34 test-scope cfg attributes",
      count_where
        (fun i ->
          i.ua_kind = Cfg_gate && not (has_flag 'w' i))
      = 34 );
    ( "24 test-scope cfg on fn, 23 stacked cases",
      count_where
        (fun i ->
          i.ua_kind = Cfg_gate && not (has_flag 'w' i)
          && starts_with "fn:" i.ua_target)
      = 24
      && count_where
           (fun i ->
             i.ua_kind = Cfg_gate && not (has_flag 'w' i)
             && has_flag 's' i && starts_with "fn:" i.ua_target)
         = 23 );
    ( "sole unstacked test-scope cfg on fn is the macos helper",
      count_where
        (fun i ->
          i.ua_kind = Cfg_gate && not (has_flag 'w' i)
          && not (has_flag 's' i)
          && starts_with "fn:" i.ua_target
          && i.ua_target = "fn:write_macos_bundle")
      = 1 );
    ( "2 test-scope cfg on use, both cfg(windows)",
      count_where
        (fun i ->
          i.ua_kind = Cfg_gate && starts_with "use:" i.ua_target
          && i.ua_detail = "cfg(windows)")
      = 2 );
    ( "44 distinct attribute bodies",
      List.length
        (List.sort_uniq String.compare
           (List.map (fun i -> i.ua_detail)
              unit_attribute_items))
      = 44 );
    ( "104 stacked outer attributes in 52 pairs",
      count_where (has_flag 's') = 104 );
    ( "no multiline attribute",
      count_where (has_flag 'm') = 0
      && List.for_all
           (fun i -> i.ua_line = i.ua_end_line)
           unit_attribute_items );
    ( "29 eq-form attributes: 28 path + 1 ignore",
      count_where (has_flag 'e') = 29
      && List.for_all
           (fun i ->
             not (has_flag 'e' i)
             || i.ua_kind = Path_attr || i.ua_kind = Ignore_attr)
           unit_attribute_items );
    ( "560 top-level attributes",
      count_where (fun i -> i.ua_parent = "") = 560 );
    ( "2 fn-parented attributes, the complementary cwd pair",
      count_where (fun i -> starts_with "fn:" i.ua_parent) = 2
      && count_where
           (fun i -> i.ua_target = "let:cwd" && has_flag 'a' i)
         = 2 );
    ( "test attributes are all top-level fn targets",
      List.for_all
        (fun i ->
          i.ua_parent = "" && starts_with "fn:" i.ua_target
          && not (has_flag 'w' i))
        test_items );
    ("69 files carry attributes",
     List.length distinct_item_files = 69);
    ( "item files are 49 registry + 20 wiring-only",
      List.for_all
        (fun f ->
          List.mem f registry_files
          || List.mem f wiring_only_files)
        distinct_item_files
      && List.length
           (List.filter
              (fun f -> List.mem f registry_files)
              distinct_item_files)
         = 49
      && List.length
           (List.filter
              (fun f -> List.mem f wiring_only_files)
              distinct_item_files)
         = 20 );
    ( "138 attributes in heaviest file cli/src/main.rs",
      count_where (fun i -> i.ua_file = "cli/src/main.rs") = 138 );
    ( "55 attributes in cli/src/doctor.rs",
      count_where (fun i -> i.ua_file = "cli/src/doctor.rs") = 55 );
    ( "attribute lines unique per file",
      let keys =
        List.map
          (fun i -> i.ua_file ^ "\x00" ^ string_of_int i.ua_line)
          unit_attribute_items
      in
      List.length (List.sort_uniq String.compare keys)
      = List.length keys );
    ( "detail starts with head path",
      List.for_all
        (fun i -> starts_with i.ua_name i.ua_detail)
        unit_attribute_items );
    ( "args flag matches detail",
      List.for_all
        (fun i -> has_flag 'a' i = contains "(" i.ua_detail)
        unit_attribute_items );
    ( "kind matches head path",
      List.for_all
        (fun i ->
          match i.ua_kind with
          | Test_attr -> i.ua_name = "test"
          | Tokio_test_attr -> i.ua_name = "tokio::test"
          | Cfg_gate -> i.ua_name = "cfg"
          | Cfg_attr_gate -> i.ua_name = "cfg_attr"
          | Allow_attr -> i.ua_name = "allow"
          | Path_attr -> i.ua_name = "path"
          | Derive_attr -> i.ua_name = "derive"
          | Ignore_attr -> i.ua_name = "ignore"
          | Other_attr -> false)
        unit_attribute_items );
  ]
