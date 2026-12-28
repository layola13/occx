(* Cli completeness deepening round 79: live-test
   helper usage / reachability spine surface
   (2026-12-26; upstream 52baeae).

   Remaining untranscribed cli surface was 0; rounds
   20/22/24/26-78 transcribed the helper definitions,
   imports, attributes and helper-body async/time,
   filesystem, JSON, network, environment/
   configuration, process-launch, assertion/failure,
   text, collection/iterator, conversion/ownership,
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
   registered who actually calls each helper: every
   earlier round entered only the spellings inside a
   helper body, so helper reachability -- which of
   the 141 helpers the 424 cases and the other
   helpers reach, through which call form, and which
   no resolved call reaches at all -- was never one
   spine (round 43 kept callee spellings, unresolved
   to definitions).  This module transcribes that
   surface 1:1 per helper, distinct callers in
   caller-census order, over all 67 live-test .rs
   files (string/comment/raw-string/char aware,
   nested fn item excluded from its parent and
   counted in its own row, closure bodies included,
   attribute spans and signatures excluded; fn
   census reconciles exactly 565 = 424 cases + 141
   helpers, row set and order equal the round-78
   punctuation rows with async agreement; extractor
   validated against round-78 totals let 588, if
   196, await 191, ? 580, semicolons 1,245, commas
   1,631, :: 1,206, dots 2,533 and parens 3,787,
   all reproduced exactly).  A caller edge is
   entered only when it resolves syntactically to
   the helper definition: a free call to a same-file
   helper, a free call to a uniquely-named helper
   the caller file imports (named import or
   a super glob from the parent module file),
   a Type::method path call whose (type, method)
   pair is an impl helper in the caller file or the
   unique such pair with the type imported, a
   Self::method / self.method call inside the same
   impl, or a super:: path call to a uniquely-named
   helper.  Receiver method calls are not resolved:
   their names collide with library methods
   (success 381, output 145, pid 40, command 36,
   lifecycle 30 name-collision occurrences across
   the 565 bodies), so they are registered here as
   residual ambiguity, never fake-resolved; the
   shadowed local closure named run (26 free calls)
   is likewise excluded by the import rule.  The
   cfg-twin sandbox_available definitions (macos
   line 29, linux line 46) share their 6 caller
   occurrences on both rows, detail defs:2, so row
   occurrence sums count them twice: 724 entered
   against 718 distinct call sites.  The registered
   spine: 589 distinct-caller entries reaching 125
   of 141 helpers, 724 occurrences, 355 distinct
   callers (317 of 424 cases, 38 helpers) in 42
   caller files; no helper calls itself.  Async
   213 entries in 49 of 55, sync 376 in 76 of 86.
   Domains integration 380/83, exec 160/31, doctor
   19/4, support 30/7; 38 of 39 helper files carry
   entries (only app_server_daemon_windows, whose
   sole helper is a Drop impl, carries none); max
   30 callers for plugin_cli codex_command (40
   occurrences, the widest helper), then
   find_session_file_containing_marker 28
   occurrences and daemon_startup 25.  The kind is
   the resolved call form and caller class, the
   subject the caller fn name, the detail the
   caller file (plus qual:<path> for path forms and
   defs:2 for the cfg twin), the first int the
   occurrence count, the second int the brace depth
   of the first occurrence inside the caller body.

   - Free_case 472 entries in 103 helpers (585
     occurrences) and Free_helper 43 in 25 (61):
     same-file free calls are the whole working
     surface, and 38 helpers call other helpers.
   - Type_path_case 33 in 6 helpers, Type_path_
     cross_case 16 in 2 (TestDaemon::new from the
     daemon package cases, RemoteExecFixture::start
     cross-file), one Type_path_helper and one
     Type_path_cross_helper: impl constructors are
     reached by path, not by free name.
   - Free_cross_case 10 in 4 helpers (13
     occurrences; send_json_line and
     wait_for_response through a super glob import),
     Free_cross_helper 3 in 2 (4), Super_path_case
     3 (linux_sandbox_test_env from sibling suite
     modules), Self_method 5 in 5, Self_path 2.
   - 91 helpers are reached only by cases, 12 only
     by other helpers, 22 by both; 16 carry no
     resolved caller: the three Drop impls (implicit
     only) and 13 receiver-method-only fixture
     methods (output, command x2,
     assert_user_config_unchanged, caller_command,
     mount_oauth, mount_resource_metadata, start,
     callback, finish, write_local_curated_
     marketplace, success, feed).  Entries per
     helper: 16 zero, 28 one, 28 two, 16 three, 12
     four, then a long tail to 30.  Reuse: 515
     entries occur once, 7 at least five times,
     widest git x14 from worktree_start_and_fork.
     First-seat depths 0/1/2/3/9 as 490/87/10/1/1
     (the depth-9 seat is a json!-nested call).
   Goldens cross-check the row set against the
   round-78 punctuation rows (exact set and order
   equality on file/name/line, async agreement) and
   pin every kind, domain and caller-class count,
   occurrence sums, depths and the unreachable set
   size.  Nothing here runs a test; live replay of
   the 424 stays with the differential loop.

   Reuse: ococ has no codex live-test surface;
   nothing carried verbatim per lion criterion, no
   link to ocaml_opencode_lib.  New-write share:
   100% (helper usage data is upstream semantics
   copied 1:1; caller names, files and counts only,
   no fixture values). *)

type helper_usage_kind =
  | Free_case
  | Free_helper
  | Free_cross_case
  | Free_cross_helper
  | Type_path_case
  | Type_path_helper
  | Type_path_cross_case
  | Type_path_cross_helper
  | Self_method
  | Self_path
  | Super_path_case

type helper_usage_domain =
  | Doctor_helper
  | Integration_helper
  | Exec_helper
  | Support_helper

type live_helper_usage_case = {
  hu_file : string;
  hu_name : string;
  hu_line : int;
  hu_async : bool;
  hu_entries :
    (helper_usage_kind * string * string * int * int)
    list;
      (* resolved call form + caller class, caller fn
         name, caller file (+ qual/defs suffix),
         occurrence count, first-seat brace depth in
         the caller body, in caller-census order *)
}

let hu file name line async_ entries =
  {
    hu_file = file;
    hu_name = name;
    hu_line = line;
    hu_async = async_;
    hu_entries = entries;
  }

let support_files =
  [
    "cli/tests/app_server_daemon/support.rs";
    "cli/tests/common/remote_exec.rs";
    "exec/tests/all.rs";
    "exec/tests/suite/mod.rs";
  ]

let domain_of_file file =
  if List.mem file support_files then Support_helper
  else if
    file = "cli/tests/doctor_enterprise_network.rs"
    || file = "cli/tests/doctor_path_safety.rs"
  then Doctor_helper
  else if
    String.length file >= 5 && String.sub file 0 5 = "exec/"
  then Exec_helper
  else Integration_helper

let live_helper_usage_cases =
  [


    (* cli/tests/app_server.rs *)
    hu "cli/tests/app_server.rs" "codex_command" 14 false
      [ (Free_case,"strict_config_rejects_unknown_config_fields_for_app_server","cli/tests/app_server.rs",1,0);
        (Free_case,"startup_helpers_report_unknown_overrides_as_json","cli/tests/app_server.rs",2,0);
        (Free_case,"app_server_preserves_config_overrides_across_subcommand","cli/tests/app_server.rs",1,0);
        (Free_case,"agents_accept_interactive_configuration_overrides","cli/tests/app_server.rs",1,1);
        (Free_case,"agents_reject_inputs_that_cannot_be_applied","cli/tests/app_server.rs",1,1);
        (Free_case,"app_server_respects_nonempty_log_filters_for_migration_warnings","cli/tests/app_server.rs",1,1);
        (Free_case,"managed_daemon_rejects_the_server_login_method","cli/tests/app_server.rs",1,0);
        (Free_case,"app_server_loads_the_catalog_relative_to_the_launch_directory","cli/tests/app_server.rs",1,0);
        (Free_case,"app_server_selects_a_configured_model_provider","cli/tests/app_server.rs",1,0);
        (Free_case,"app_server_log_dir_is_relative_to_the_launch_directory","cli/tests/app_server.rs",1,0);
        (Free_case,"app_server_warns_when_explicit_log_dir_is_a_file","cli/tests/app_server.rs",1,0);
        (Free_case,"tui_without_daemon_explains_log_dir_paths_without_a_restart","cli/tests/app_server.rs",1,1);
        (Free_case,"tui_groups_model_and_file_guidance_into_one_warning","cli/tests/app_server.rs",1,0);
        (Free_case,"exec_explains_how_to_keep_the_same_paths","cli/tests/app_server.rs",1,0);
        (Free_case,"app_server_keeps_sqlite_logs_in_overridden_sqlite_home","cli/tests/app_server.rs",1,0);
        (Free_case,"app_server_preserves_the_existing_sqlite_logs_symlink","cli/tests/app_server.rs",1,0);
        (Free_case,"print_startup_config_preserves_project_login_restrictions","cli/tests/app_server.rs",1,2);
        (Free_case,"print_startup_config_rejects_sign_out_with_environment_access_token","cli/tests/app_server.rs",1,1);
        (Free_case,"print_startup_config_validates_configuration","cli/tests/app_server.rs",1,1) ];

    (* cli/tests/app_server_daemon/package.rs *)
    hu "cli/tests/app_server_daemon/package.rs" "packaged_daemon_launch" 21 false
      [ (Free_case,"packaged_daemon_start_and_explicit_replacement","cli/tests/app_server_daemon/package.rs",1,0);
        (Free_case,"packaged_daemon_restart_seeds_local_package","cli/tests/app_server_daemon/package.rs",1,0);
        (Free_case,"packaged_daemon_bootstrap_seeds_local_package","cli/tests/app_server_daemon/package.rs",1,0);
        (Free_case,"packaged_daemon_explicit_replacement_migrates_running_legacy","cli/tests/app_server_daemon/package.rs",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "new" 24 false
      [ (Type_path_cross_case,"managed_daemon_restarts_from_deleted_working_directory","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"bootstrap_updater_is_ready_in_deep_codex_home","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"bootstrap_reports_updater_bind_failure","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"start_applies_feature_overrides_only_when_launching","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"explicit_restart_applies_feature_overrides_and_preserves_saved_settings","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"managed_identity_survives_locale_and_timezone_changes","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"package_ownership_check_does_not_start_an_updater","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"managed_starts_ensure_one_updater_and_recover_a_missing_one","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"managed_start_succeeds_when_updater_record_is_invalid","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"wall_clock_shift_keeps_server_and_updater_managed","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"managed_daemon_and_updater_start_with_busybox_ps","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"restart_applies_saved_updater_preference","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"unmanaged_app_server_does_not_launch_updater","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_case,"manual_update_rejects_an_unowned_installation","cli/tests/app_server_daemon.rs/qual:TestDaemon",1,0);
        (Type_path_cross_helper,"packaged_daemon_launch","cli/tests/app_server_daemon/package.rs/qual:TestDaemon",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "command" 75 false
      [ (Self_method,"lifecycle","cli/tests/app_server_daemon/support.rs",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "lifecycle" 81 false
      [ (Self_method,"drop","cli/tests/app_server_daemon/support.rs",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "pid" 94 false
      [ (Self_method,"drop","cli/tests/app_server_daemon/support.rs",1,0) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "drop" 104 false [];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "signal" 116 false
      [ (Free_cross_case,"managed_daemon_restarts_from_deleted_working_directory","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_case,"bootstrap_updater_is_ready_in_deep_codex_home","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_case,"managed_starts_ensure_one_updater_and_recover_a_missing_one","cli/tests/app_server_daemon.rs",1,0);
        (Free_helper,"drop","cli/tests/app_server_daemon/support.rs",1,1) ];

    (* cli/tests/app_server_daemon/support.rs *)
    hu "cli/tests/app_server_daemon/support.rs" "wait_for_exit" 126 false
      [ (Free_cross_case,"managed_daemon_restarts_from_deleted_working_directory","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_case,"managed_starts_ensure_one_updater_and_recover_a_missing_one","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_case,"wall_clock_shift_keeps_server_and_updater_managed","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_case,"managed_start_keeps_updater_on_marker_mismatch_but_stops_it_for_pin","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_case,"restart_applies_saved_updater_preference","cli/tests/app_server_daemon.rs",1,0);
        (Free_cross_helper,"packaged_daemon_launch","cli/tests/app_server_daemon/package.rs",2,1) ];

    (* cli/tests/app_server_daemon_windows.rs *)
    hu "cli/tests/app_server_daemon_windows.rs" "drop" 56 false [];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "for_backend" 59 true
      [ (Self_path,"new","cli/tests/cloud_config.rs/qual:Self",1,0);
        (Type_path_case,"tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,1);
        (Type_path_helper,"check_registration","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "new" 105 true
      [ (Type_path_case,"list_and_get_resolve_cloud_managed_mcp_without_writing_user_config","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,0);
        (Type_path_case,"login_and_logout_persist_only_cloud_managed_mcp_oauth_credentials","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,0);
        (Type_path_case,"add_and_remove_preserve_cloud_managed_resources","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,0);
        (Type_path_case,"startup_config_loads_managed_policy_or_reports_cloud_failure","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,1);
        (Type_path_case,"startup_config_sign_out_reloads_policy_without_starting_runtime","cli/tests/cloud_config.rs/qual:CloudManagedConfigFixture",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "command" 142 false
      [ (Self_method,"output","cli/tests/cloud_config.rs",1,0) ];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "output" 160 true [];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "assert_user_config_unchanged" 173 false [];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "mock_startup_bundle" 475 true
      [ (Free_case,"tcp_tunnel_ssh_enforces_cloud_requirements_before_gateway_connection","cli/tests/cloud_config.rs",1,1);
        (Free_case,"startup_config_loads_managed_policy_or_reports_cloud_failure","cli/tests/cloud_config.rs",1,1);
        (Free_case,"startup_config_sign_out_reloads_policy_without_starting_runtime","cli/tests/cloud_config.rs",1,1);
        (Free_helper,"check_registration","cli/tests/cloud_config.rs",1,1) ];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "successful_json" 535 true
      [ (Free_case,"startup_config_sign_out_reloads_policy_without_starting_runtime","cli/tests/cloud_config.rs",2,1) ];

    (* cli/tests/cloud_config.rs *)
    hu "cli/tests/cloud_config.rs" "check_registration" 764 true
      [ (Free_case,"remote_exec_server_loads_cloud_provider_with_chatgpt_auth","cli/tests/cloud_config.rs",1,0);
        (Free_case,"remote_exec_server_api_key_skips_chatgpt_cloud_config","cli/tests/cloud_config.rs",1,0);
        (Free_case,"remote_exec_server_cloud_policy_denies_registration","cli/tests/cloud_config.rs",1,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hu "cli/tests/common/remote_exec.rs" "start" 38 true
      [ (Type_path_cross_case,"remote_exec_forwards_model_and_effort_and_preserves_omitted_settings","cli/tests/remote_exec.rs/qual:RemoteExecFixture",1,0) ];

    (* cli/tests/common/remote_exec.rs *)
    hu "cli/tests/common/remote_exec.rs" "caller_command" 109 false [];

    (* cli/tests/daemon_startup.rs *)
    hu "cli/tests/daemon_startup.rs" "check_terminal_resume_procfs" 16 false
      [ (Free_helper,"daemon_startup","cli/tests/daemon_startup.rs",1,9) ];

    (* cli/tests/daemon_startup.rs *)
    hu "cli/tests/daemon_startup.rs" "daemon_startup" 241 true
      [ (Free_case,"auto_daemon_start_attaches_to_shared_server","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"terminal_resume_reports_the_native_executable_and_clears_on_quit","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"agents_can_offer_restart_for_managed_daemon","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"agents_no_daemon_uses_embedded_even_with_a_running_daemon","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"signed_out_custom_oss_provider_skips_a_running_daemon","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"signed_out_configured_oss_provider_skips_daemon_auto_start","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"agents_defers_launch_directory_trust_until_starting_a_task","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"agents_cancels_folder_consent_when_daemon_restarts","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"startup_folder_consent_explains_connection_loss","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"discovered_managed_daemon_can_restart_with_auto_start_disabled","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"incompatible_daemon_can_cancel","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"incompatible_daemon_can_run_embedded","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"incompatible_daemon_can_restart_with_confirmed_settings","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"fresh_daemon_requires_confirmation_to_disable_shared_features","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"stopped_daemon_requires_confirmation_to_disable_persisted_features","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"daemon_exclusion_survives_resume_picker","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"missing_resume_prints_the_migration_hint_once_before_the_error","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"database_recovery_prints_the_migration_hint_once_before_the_error","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"add_dir_failure_prints_the_migration_hint_once_before_exiting","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"resume_picker_escape_preserves_approve_for_me","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"daemon_exclusion_survives_fork_picker","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"daemon_auto_start_preserves_bedrock_onboarding","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"elevated_local_tui_uses_embedded_without_starting_daemon","cli/tests/daemon_startup.rs",1,1);
        (Free_case,"restrictive_launcher_uses_embedded_if_daemon_cannot_start","cli/tests/daemon_startup.rs",1,0);
        (Free_case,"bedrock_onboarding_starts_runtime_thread_with_running_daemon_credentials","cli/tests/daemon_startup.rs",1,0) ];

    (* cli/tests/debug_clear_memories.rs *)
    hu "cli/tests/debug_clear_memories.rs" "codex_command" 9 false
      [ (Free_case,"debug_clear_memories_resets_state_and_removes_memory_dir","cli/tests/debug_clear_memories.rs",1,0);
        (Free_case,"debug_clear_memories_resets_memories_db_without_state_db","cli/tests/debug_clear_memories.rs",1,0) ];

    (* cli/tests/debug_models.rs *)
    hu "cli/tests/debug_models.rs" "codex_command" 6 false
      [ (Free_case,"debug_models_bundled_prints_json","cli/tests/debug_models.rs",1,0);
        (Free_case,"debug_models_default_prints_json_without_auth","cli/tests/debug_models.rs",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hu "cli/tests/doctor_enterprise_network.rs" "local_provider" 24 true
      [ (Free_case,"network_only_selects_checks_without_database_or_mcp_scans","cli/tests/doctor_enterprise_network.rs",1,0);
        (Free_case,"network_only_reports_recoverable_config_warnings_and_effective_config","cli/tests/doctor_enterprise_network.rs",1,0);
        (Free_case,"network_only_human_output","cli/tests/doctor_enterprise_network.rs",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hu "cli/tests/doctor_enterprise_network.rs" "local_command" 46 false
      [ (Free_case,"network_only_selects_checks_without_database_or_mcp_scans","cli/tests/doctor_enterprise_network.rs",1,0);
        (Free_case,"network_only_reports_recoverable_config_warnings_and_effective_config","cli/tests/doctor_enterprise_network.rs",2,0);
        (Free_case,"network_only_config_failure_does_not_guess_probe_targets","cli/tests/doctor_enterprise_network.rs",1,0);
        (Free_case,"network_only_human_output","cli/tests/doctor_enterprise_network.rs",1,0);
        (Free_case,"network_only_config_failure_human_output","cli/tests/doctor_enterprise_network.rs",1,0) ];

    (* cli/tests/doctor_enterprise_network.rs *)
    hu "cli/tests/doctor_enterprise_network.rs" "doctor_report" 454 false
      [ (Free_case,"doctor_reports_macos_system_proxy_configuration_and_policy","cli/tests/doctor_enterprise_network.rs",2,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hu "cli/tests/doctor_path_safety.rs" "new" 36 false
      [ (Type_path_case,"startup_and_doctor_do_not_execute_path_helpers","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"non_interactive_dumb_terminal_preserves_other_doctor_failures","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"doctor_reports_failed_database_paths","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"doctor_redacts_failed_database_paths_in_json","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"doctor_reports_only_safe_config_error_metadata","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"doctor_reports_configured_tui_mode","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"doctor_reports_configured_filesystem_paths","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"filesystem_probe_does_not_load_configuration","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"interactive_tmux_startup_does_not_execute_workspace_helpers","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0);
        (Type_path_case,"feedback_with_logs_does_not_execute_path_helpers","cli/tests/doctor_path_safety.rs/qual:Fixture",1,0) ];

    (* cli/tests/doctor_path_safety.rs *)
    hu "cli/tests/doctor_path_safety.rs" "command" 118 false [];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "codex_command" 64 false
      [ (Free_case,"strict_config_rejects_unknown_config_fields_for_exec_server","cli/tests/exec_server.rs",1,0);
        (Free_case,"local_exec_server_ignores_invalid_config_without_strict_config","cli/tests/exec_server.rs",1,0);
        (Free_case,"local_exec_server_accepts_concurrent_requests_flag","cli/tests/exec_server.rs",1,0);
        (Free_case,"local_exec_server_allows_disabled_parent_lifetime_environment_variable","cli/tests/exec_server.rs",1,0) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "assert_pat_registry_reload" 219 true
      [ (Free_case,"remote_exec_server_pat_follows_stored_rotation","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_pat_rejects_account_switch","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_pat_stops_using_removed_credentials","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_pat_reuses_metadata_during_authapi_outage","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_pat_recovers_after_replacement_metadata_outage","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_pat_recovers_after_replacement_metadata_timeout","cli/tests/exec_server.rs",1,0) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "accept_parent_lifetime_websocket" 1041 true
      [ (Free_case,"remote_exec_server_gracefully_stops_when_parent_stdin_closes","cli/tests/exec_server.rs",2,1);
        (Free_case,"remote_exec_server_scoped_credentials_authenticate_only_register_and_validate","cli/tests/exec_server.rs",1,0) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "registered_parent_lifetime_executor_public_key" 1054 true
      [ (Free_case,"remote_exec_server_gracefully_stops_when_parent_stdin_closes","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_scoped_credentials_authenticate_only_register_and_validate","cli/tests/exec_server.rs",1,0) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "proxy_parent_lifetime_relay" 1069 true
      [ (Free_case,"remote_exec_server_gracefully_stops_when_parent_stdin_closes","cli/tests/exec_server.rs",1,0);
        (Free_case,"remote_exec_server_scoped_credentials_authenticate_only_register_and_validate","cli/tests/exec_server.rs",1,0) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "send_json_line" 1241 true
      [ (Free_case,"local_exec_server_projects_global_mxc_preference","cli/tests/exec_server.rs",3,1);
        (Free_case,"remote_exec_server_scoped_credentials_authenticate_only_register_and_validate","cli/tests/exec_server.rs",2,0);
        (Free_case,"remote_exec_server_scoped_credentials_never_fall_back_for_another_environment","cli/tests/exec_server.rs",1,0);
        (Free_case,"local_exec_server_flushes_telemetry_on_stdio_disconnect","cli/tests/exec_server.rs",3,1);
        (Free_cross_case,"pid_inheritance_is_startup_only_for_process_and_filesystem_helpers","cli/tests/exec_server/pid_namespace_tests.rs",4,2) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "wait_for_response" 1300 true
      [ (Free_case,"local_exec_server_projects_global_mxc_preference","cli/tests/exec_server.rs",2,1);
        (Free_case,"local_exec_server_flushes_telemetry_on_stdio_disconnect","cli/tests/exec_server.rs",2,1);
        (Free_cross_case,"pid_inheritance_is_startup_only_for_process_and_filesystem_helpers","cli/tests/exec_server/pid_namespace_tests.rs",1,2) ];

    (* cli/tests/exec_server.rs *)
    hu "cli/tests/exec_server.rs" "assert_metric_point" 1320 false
      [ (Free_case,"remote_exec_server_gracefully_stops_when_parent_stdin_closes","cli/tests/exec_server.rs",3,0);
        (Free_case,"local_exec_server_flushes_telemetry_on_stdio_disconnect","cli/tests/exec_server.rs",7,0) ];

    (* cli/tests/features.rs *)
    hu "cli/tests/features.rs" "codex_command" 22 false
      [ (Free_case,"reviewer_migration_accounts_for_the_approval_preset_on_either_side_of_exec","cli/tests/features.rs",1,1);
        (Free_case,"config_overrides_reject_new_fields_even_without_strict_config","cli/tests/features.rs",1,1);
        (Free_case,"mcp_list_reports_invalid_keybinding_reason","cli/tests/features.rs",1,1);
        (Free_case,"interactive_validates_config_before_requiring_terminal","cli/tests/features.rs",1,1);
        (Free_case,"interactive_remote_default_preserves_remote_working_directory_before_requiring_terminal","cli/tests/features.rs",1,0);
        (Free_case,"features_enable_writes_feature_flag_to_config","cli/tests/features.rs",1,1);
        (Free_case,"features_disable_writes_feature_flag_to_config","cli/tests/features.rs",1,1);
        (Free_case,"features_enable_under_development_feature_prints_warning","cli/tests/features.rs",1,0);
        (Free_case,"features_list_is_sorted_alphabetically_by_feature_name","cli/tests/features.rs",1,0);
        (Free_case,"features_list_honors_cloud_managed_feature_requirements","cli/tests/features.rs",1,0);
        (Free_case,"cloud_exec_preserves_chatgpt_login_when_an_api_key_is_exported","cli/tests/features.rs",1,0);
        (Free_case,"cloud_launch_uses_the_interactive_terminal_with_or_without_a_prompt","cli/tests/features.rs",1,1);
        (Free_case,"cloud_launch_rejects_overrides_that_cannot_apply_to_a_saved_thread","cli/tests/features.rs",1,1);
        (Free_case,"cloud_resume_rejects_include_non_interactive_before_connecting","cli/tests/features.rs",1,1);
        (Free_case,"cloud_launch_rejects_unsupported_execution_settings_before_connecting","cli/tests/features.rs",1,0);
        (Free_case,"remote_start_rejects_add_dir_before_connecting","cli/tests/features.rs",1,0);
        (Free_case,"remote_start_rejects_writable_root_overrides_before_connecting","cli/tests/features.rs",1,1);
        (Free_case,"remote_start_allows_network_access_overrides_before_requiring_terminal","cli/tests/features.rs",1,1);
        (Free_case,"no_daemon_rejects_queue_and_explicit_remote_targets","cli/tests/features.rs",1,1) ];

    (* cli/tests/login.rs *)
    hu "cli/tests/login.rs" "codex_command" 33 false
      [ (Free_helper,"workload_identity_command","cli/tests/login.rs",1,0);
        (Free_case,"git_credential_advertises_authtype_before_login","cli/tests/login.rs",1,0);
        (Free_case,"git_credential_reads_only_the_first_record","cli/tests/login.rs",1,0);
        (Free_case,"git_credential_declines_personal_access_tokens_without_a_lookup","cli/tests/login.rs",1,0);
        (Free_case,"login_with_api_key_reads_stdin_and_writes_auth_json","cli/tests/login.rs",3,0);
        (Free_case,"api_key_auth_commands_work_when_log_dir_is_unavailable","cli/tests/login.rs",3,0);
        (Free_case,"login_status_reports_auth_storage_errors","cli/tests/login.rs",1,0);
        (Free_case,"logout_clears_only_the_selected_bedrock_provider","cli/tests/login.rs",1,1);
        (Free_case,"logout_attempts_enterprise_cleanup_for_personal_tokens_and_agent_identities","cli/tests/login.rs",1,1);
        (Free_case,"logout_survives_enterprise_cleanup_failure_with_xaa_disabled","cli/tests/login.rs",2,1);
        (Free_case,"login_with_access_token_rejects_invalid_jwt","cli/tests/login.rs",1,0);
        (Free_case,"debug_prompt_input_follows_authenticated_attribution_setting","cli/tests/login.rs",1,1);
        (Free_case,"device_login_revokes_existing_auth_before_requesting_new_tokens","cli/tests/login.rs",1,0) ];

    (* cli/tests/login.rs *)
    hu "cli/tests/login.rs" "workload_identity_command" 39 false
      [ (Free_case,"login_status_validates_configured_workload_identity","cli/tests/login.rs",1,1);
        (Free_case,"login_status_explains_unsupported_workload_identity_routing","cli/tests/login.rs",1,0) ];

    (* cli/tests/login.rs *)
    hu "cli/tests/login.rs" "write_file_auth_config" 51 false
      [ (Free_case,"git_credential_declines_personal_access_tokens_without_a_lookup","cli/tests/login.rs",1,0);
        (Free_case,"login_with_api_key_reads_stdin_and_writes_auth_json","cli/tests/login.rs",1,0);
        (Free_case,"login_status_reports_auth_storage_errors","cli/tests/login.rs",1,0);
        (Free_case,"login_status_validates_configured_workload_identity","cli/tests/login.rs",1,0);
        (Free_case,"login_status_explains_unsupported_workload_identity_routing","cli/tests/login.rs",1,0);
        (Free_case,"login_with_access_token_rejects_invalid_jwt","cli/tests/login.rs",1,0);
        (Free_case,"device_login_revokes_existing_auth_before_requesting_new_tokens","cli/tests/login.rs",1,0) ];

    (* cli/tests/login.rs *)
    hu "cli/tests/login.rs" "read_auth_json" 59 false
      [ (Free_case,"login_with_api_key_reads_stdin_and_writes_auth_json","cli/tests/login.rs",2,0);
        (Free_case,"api_key_auth_commands_work_when_log_dir_is_unavailable","cli/tests/login.rs",1,0);
        (Free_case,"logout_survives_enterprise_cleanup_failure_with_xaa_disabled","cli/tests/login.rs",2,0);
        (Free_case,"device_login_revokes_existing_auth_before_requesting_new_tokens","cli/tests/login.rs",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hu "cli/tests/marketplace_add.rs" "codex_command" 11 false
      [ (Free_case,"marketplace_add_git_source_cleans_staging_after_failures","cli/tests/marketplace_add.rs",3,2);
        (Free_case,"marketplace_add_local_directory_source","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_json_prints_add_outcome","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_rejects_local_manifest_file_source","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_rejects_sparse_for_local_directory_source","cli/tests/marketplace_add.rs",1,0) ];

    (* cli/tests/marketplace_add.rs *)
    hu "cli/tests/marketplace_add.rs" "write_marketplace_source" 17 false
      [ (Free_case,"marketplace_add_git_source_cleans_staging_after_failures","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_local_directory_source","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_json_prints_add_outcome","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_rejects_local_manifest_file_source","cli/tests/marketplace_add.rs",1,0);
        (Free_case,"marketplace_add_rejects_sparse_for_local_directory_source","cli/tests/marketplace_add.rs",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hu "cli/tests/marketplace_remove.rs" "codex_command" 12 false
      [ (Free_case,"marketplace_remove_deletes_config_and_installed_root","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_json_prints_remove_outcome","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_rejects_unknown_marketplace","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_preserves_marketplace_referenced_by_session_config","cli/tests/marketplace_remove.rs",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hu "cli/tests/marketplace_remove.rs" "configured_marketplace_update" 18 false
      [ (Free_case,"marketplace_remove_deletes_config_and_installed_root","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_json_prints_remove_outcome","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_preserves_marketplace_referenced_by_session_config","cli/tests/marketplace_remove.rs",1,0) ];

    (* cli/tests/marketplace_remove.rs *)
    hu "cli/tests/marketplace_remove.rs" "write_installed_marketplace" 27 false
      [ (Free_case,"marketplace_remove_deletes_config_and_installed_root","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_json_prints_remove_outcome","cli/tests/marketplace_remove.rs",1,0);
        (Free_case,"marketplace_remove_preserves_marketplace_referenced_by_session_config","cli/tests/marketplace_remove.rs",1,0) ];

    (* cli/tests/marketplace_upgrade.rs *)
    hu "cli/tests/marketplace_upgrade.rs" "codex_command" 10 false
      [ (Free_case,"marketplace_upgrade_runs_under_plugin","cli/tests/marketplace_upgrade.rs",1,0);
        (Free_case,"marketplace_upgrade_json_prints_upgrade_outcome","cli/tests/marketplace_upgrade.rs",1,0);
        (Free_case,"marketplace_upgrade_no_longer_runs_at_top_level","cli/tests/marketplace_upgrade.rs",1,0) ];

    (* cli/tests/mcp_add_remove.rs *)
    hu "cli/tests/mcp_add_remove.rs" "codex_command" 17 false
      [ (Free_case,"add_and_remove_server_updates_global_config","cli/tests/mcp_add_remove.rs",3,0);
        (Free_case,"npm_server_names_round_trip_through_cli","cli/tests/mcp_add_remove.rs",4,0);
        (Free_case,"disabled_oauth_store_skips_local_login_and_reports_skipped_logout","cli/tests/mcp_add_remove.rs",4,0);
        (Free_case,"add_and_login_discover_oauth_through_configured_http_proxy","cli/tests/mcp_add_remove.rs",2,0);
        (Free_case,"profile_mcp_reports_legacy_profile_migration","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_with_env_preserves_key_order_and_values","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_streamable_http_without_manual_token","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_rejects_blank_client_credentials_before_saving","cli/tests/mcp_add_remove.rs",1,1);
        (Free_case,"add_streamable_http_with_custom_env_var","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_streamable_http_with_oauth_options","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_persists_issuer_bound_callback_before_starting_oauth","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_streamable_http_rejects_removed_flag","cli/tests/mcp_add_remove.rs",1,0);
        (Free_case,"add_cant_add_command_and_url","cli/tests/mcp_add_remove.rs",1,0) ];

    (* cli/tests/mcp_list.rs *)
    hu "cli/tests/mcp_list.rs" "codex_command" 32 false
      [ (Free_case,"list_shows_empty_state","cli/tests/mcp_list.rs",1,0);
        (Free_case,"api_key_auth_exposes_api_curated_plugin_mcp_servers","cli/tests/mcp_list.rs",2,0);
        (Free_case,"list_discovers_local_oauth_server_through_environment_proxy","cli/tests/mcp_list.rs",1,0);
        (Free_case,"list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited","cli/tests/mcp_list.rs",1,0);
        (Free_case,"list_with_macos_proxy_resolution_does_not_panic","cli/tests/mcp_list.rs",1,1);
        (Free_case,"list_and_get_render_expected_output","cli/tests/mcp_list.rs",5,0);
        (Free_case,"get_reports_removal_scope_for_profile_servers","cli/tests/mcp_list.rs",2,1);
        (Free_case,"list_and_get_redact_http_headers_helper","cli/tests/mcp_list.rs",2,0);
        (Free_case,"get_disabled_server_shows_single_line","cli/tests/mcp_list.rs",2,0) ];

    (* cli/tests/mcp_list.rs *)
    hu "cli/tests/mcp_list.rs" "configure_http_oauth_server" 38 true
      [ (Free_case,"list_discovers_local_oauth_server_through_environment_proxy","cli/tests/mcp_list.rs",1,0);
        (Free_case,"list_reports_unknown_auth_status_when_oauth_discovery_is_rate_limited","cli/tests/mcp_list.rs",1,0);
        (Free_case,"list_with_macos_proxy_resolution_does_not_panic","cli/tests/mcp_list.rs",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "new" 41 true
      [ (Type_path_case,"no_browser_exchanges_pasted_callback_and_saves_credentials","cli/tests/mcp_login.rs/qual:Fixture",1,0);
        (Type_path_case,"no_browser_exchanges_pasted_callback_with_client_secret","cli/tests/mcp_login.rs/qual:Fixture",1,0);
        (Type_path_case,"add_persists_client_secret_for_subsequent_login_without_disclosure","cli/tests/mcp_login.rs/qual:Fixture",1,0);
        (Type_path_case,"no_browser_rejects_invalid_callbacks_without_exchanging_tokens","cli/tests/mcp_login.rs/qual:Fixture",1,1);
        (Type_path_case,"no_browser_accepts_http_callback_while_terminal_input_remains_open","cli/tests/mcp_login.rs/qual:Fixture",1,0);
        (Type_path_case,"no_browser_sigint_cancels_token_exchange_after_pasted_or_http_callback","cli/tests/mcp_login.rs/qual:Fixture",1,1) ];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "with_scopes" 45 true
      [ (Self_path,"new","cli/tests/mcp_login.rs/qual:Self",1,0);
        (Type_path_case,"no_browser_prefers_challenge_scopes_for_preregistered_client","cli/tests/mcp_login.rs/qual:Fixture",1,0);
        (Type_path_case,"no_browser_retries_rejected_discovered_scopes_with_pasteback","cli/tests/mcp_login.rs/qual:Fixture",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "mount_oauth" 75 true [];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "mount_resource_metadata" 112 true [];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "start" 136 true [];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "read_authorization_url" 173 true
      [ (Free_helper,"start","cli/tests/mcp_login.rs",1,0);
        (Free_case,"no_browser_retries_rejected_discovered_scopes_with_pasteback","cli/tests/mcp_login.rs",1,0) ];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "callback" 201 false [];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "finish" 212 true [];

    (* cli/tests/mcp_login.rs *)
    hu "cli/tests/mcp_login.rs" "assert_no_browser_exchanges_pasted_callback_and_saves_credentials" 332 true
      [ (Free_case,"no_browser_exchanges_pasted_callback_and_saves_credentials","cli/tests/mcp_login.rs",1,0);
        (Free_case,"no_browser_prefers_challenge_scopes_for_preregistered_client","cli/tests/mcp_login.rs",1,0);
        (Free_case,"no_browser_exchanges_pasted_callback_with_client_secret","cli/tests/mcp_login.rs",1,0);
        (Free_case,"add_persists_client_secret_for_subsequent_login_without_disclosure","cli/tests/mcp_login.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "marketplace_list_row" 38 false
      [ (Free_case,"marketplace_list_shows_configured_marketplace_names","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_includes_home_marketplace_when_present","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_includes_root_when_plugins_are_filtered_out","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "codex_command" 46 false
      [ (Free_helper,"codex_command_in","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_shows_configured_marketplace_names","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_prints_configured_marketplaces","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_includes_configured_git_marketplace_source","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_keys_configured_source_by_root","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_includes_home_marketplace_when_present","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_includes_root_when_plugins_are_filtered_out","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_configured_marketplace_snapshot_is_missing","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_configured_marketplace_name_is_invalid","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_configured_local_marketplace_source_is_missing","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_home_marketplace_is_malformed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_prints_plugins_in_a_table","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"assert_plugin_list_succeeds_when_stdout_closes_early","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_prints_available_plugins_when_requested","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_includes_configured_git_marketplace_source","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_prints_installed_plugins","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"plugin_list_available_requires_json","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_shows_installed_version_when_plugin_is_installed","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"plugin_list_fails_when_configured_marketplace_snapshot_is_missing","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_ignores_implicit_system_marketplace_roots_without_manifests","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_fails_for_custom_marketplace_under_system_root","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_hides_version_for_cached_but_unconfigured_plugin","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"plugin_add_and_remove_updates_installed_plugin_config","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"plugin_add_json_prints_install_outcome","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_remove_json_prints_remove_outcome","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"plugin_add_fails_when_configured_marketplace_snapshot_is_malformed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_reinstalls_from_configured_marketplace_snapshot","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"plugin_remove_works_after_marketplace_is_removed","cli/tests/plugin_cli.rs",3,0);
        (Free_case,"plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot","cli/tests/plugin_cli.rs",3,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "codex_command_in" 53 false
      [ (Free_case,"plugin_list_excludes_unconfigured_repo_local_marketplaces","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_rejects_unconfigured_repo_local_marketplaces","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "configured_local_marketplace" 59 false
      [ (Free_helper,"setup_local_marketplace","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_local_marketplace_with_explicit_empty_products","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_configured_marketplace_without_manifest","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_configured_marketplace_with_malformed_manifest","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_local_marketplace_with_implicit_system_roots","cli/tests/plugin_cli.rs",2,0);
        (Free_helper,"setup_custom_marketplace_under_implicit_system_root","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "write_plugins_enabled_config" 68 false
      [ (Free_helper,"setup_local_marketplace","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_unconfigured_local_marketplace","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_local_marketplace_with_explicit_empty_products","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_configured_marketplace_without_manifest","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_configured_marketplace_with_malformed_manifest","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_custom_marketplace_under_implicit_system_root","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_includes_configured_git_marketplace_source","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_keys_configured_source_by_root","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_includes_home_marketplace_when_present","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_home_marketplace_is_malformed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_includes_configured_git_marketplace_source","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "write_marketplace_source_with_manifest" 78 false
      [ (Free_helper,"write_marketplace_source","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"write_marketplace_source_with_explicit_empty_products","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"assert_plugin_list_succeeds_when_stdout_closes_early","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"write_local_curated_marketplace","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "write_marketplace_source" 99 false
      [ (Free_helper,"setup_local_marketplace","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"setup_unconfigured_local_marketplace","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_includes_configured_git_marketplace_source","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_keys_configured_source_by_root","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"marketplace_list_includes_home_marketplace_when_present","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_includes_configured_git_marketplace_source","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "write_marketplace_source_with_explicit_empty_products" 117 false
      [ (Free_helper,"setup_local_marketplace_with_explicit_empty_products","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_local_marketplace" 138 false
      [ (Free_helper,"setup_local_marketplace_with_implicit_system_roots","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_shows_configured_marketplace_names","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_json_prints_configured_marketplaces","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_prints_plugins_in_a_table","cli/tests/plugin_cli.rs",1,0);
        (Free_helper,"assert_plugin_list_succeeds_when_stdout_closes_early","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_prints_available_plugins_when_requested","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_prints_installed_plugins","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_available_requires_json","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_shows_installed_version_when_plugin_is_installed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_hides_version_for_cached_but_unconfigured_plugin","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_and_remove_updates_installed_plugin_config","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_json_prints_install_outcome","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_remove_json_prints_remove_outcome","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_reinstalls_from_configured_marketplace_snapshot","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_remove_works_after_marketplace_is_removed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_rejects_cached_plugins_without_authorizing_marketplace_snapshot","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_unconfigured_local_marketplace" 152 false
      [ (Free_case,"plugin_list_excludes_unconfigured_repo_local_marketplaces","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_rejects_unconfigured_repo_local_marketplaces","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_explicit_empty_products" 160 false
      [ (Free_case,"marketplace_list_includes_root_when_plugins_are_filtered_out","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_configured_marketplace_without_manifest" 174 false
      [ (Free_case,"marketplace_list_fails_when_configured_marketplace_snapshot_is_missing","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_fails_when_configured_marketplace_snapshot_is_missing","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_configured_marketplace_with_malformed_manifest" 187 false
      [ (Free_case,"marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_fails_when_configured_marketplace_snapshot_is_malformed","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_local_marketplace_with_implicit_system_roots" 209 false
      [ (Free_case,"plugin_list_ignores_implicit_system_marketplace_roots_without_manifests","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_custom_marketplace_under_implicit_system_root" 244 false
      [ (Free_case,"plugin_list_fails_for_custom_marketplace_under_system_root","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "remove_installed_plugin_config" 264 false
      [ (Free_case,"plugin_list_hides_version_for_cached_but_unconfigured_plugin","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_missing_source" 288 false
      [ (Free_case,"marketplace_list_fails_when_configured_local_marketplace_source_is_missing","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "setup_configured_local_marketplace_with_invalid_name" 302 false
      [ (Free_case,"marketplace_list_fails_when_configured_marketplace_name_is_invalid","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "assert_configured_marketplace_snapshot_failure" 317 false
      [ (Free_case,"plugin_list_fails_when_configured_marketplace_snapshot_is_missing","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_add_fails_when_configured_marketplace_snapshot_is_malformed","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "assert_marketplace_failure" 332 false
      [ (Free_case,"marketplace_list_fails_when_configured_marketplace_snapshot_is_missing","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_configured_marketplace_name_is_invalid","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"marketplace_list_fails_when_configured_marketplace_snapshot_is_malformed","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "assert_plugin_list_succeeds_when_stdout_closes_early" 654 true
      [ (Free_case,"plugin_list_succeeds_when_stdout_closes_early","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"plugin_list_json_succeeds_when_stdout_closes_early","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "sample_remote_plugin_bundle" 1194 false
      [ (Free_case,"remote_plugin_add_list_and_remove","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"remote_plugin_add_refreshes_cached_catalog_on_name_miss","cli/tests/plugin_cli.rs",1,1) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "new" 1222 true
      [ (Type_path_case,"remote_plugin_list_json_reads_only_the_installed_inventory","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,0);
        (Type_path_case,"remote_plugin_list_json_falls_back_to_catalog_for_missing_version","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,0);
        (Type_path_case,"remote_plugin_listing_replaces_local_curated_catalog","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,0);
        (Type_path_case,"remote_plugin_listing_preserves_local_curated_only_when_fetch_fails","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,1);
        (Type_path_case,"remote_plugin_add_list_and_remove","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,0);
        (Type_path_case,"remote_plugin_add_refreshes_cached_catalog_on_name_miss","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,1);
        (Type_path_case,"remote_plugin_add_limits_catalog_refresh_without_mutation","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,2);
        (Type_path_case,"remote_plugin_install_checks_policy_and_bundle_before_mutation","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,0);
        (Type_path_case,"remote_plugin_listing_uses_collection_when_remote_catalog_is_disabled","cli/tests/plugin_cli.rs/qual:RemoteMarketplaceFixture",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "write_local_curated_marketplace" 1262 false [];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "run" 1295 true
      [ (Self_method,"success","cli/tests/plugin_cli.rs",1,0) ];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "success" 1309 true [];

    (* cli/tests/plugin_cli.rs *)
    hu "cli/tests/plugin_cli.rs" "expected_remote_installation" 1320 false
      [ (Free_case,"remote_plugin_list_json_reads_only_the_installed_inventory","cli/tests/plugin_cli.rs",2,0);
        (Free_case,"remote_plugin_list_json_falls_back_to_catalog_for_missing_version","cli/tests/plugin_cli.rs",1,0);
        (Free_case,"remote_plugin_listing_replaces_local_curated_catalog","cli/tests/plugin_cli.rs",2,0) ];

    (* cli/tests/queue.rs *)
    hu "cli/tests/queue.rs" "socket_test_home" 31 false
      [ (Free_case,"exec_keeps_saved_approval_settings_for_local_and_remote","cli/tests/queue.rs",1,0);
        (Free_case,"remote_session_commands_with_workload_identity_use_server_auth","cli/tests/queue.rs",1,0);
        (Free_case,"queue_rejects_local_daemon_that_does_not_support_queueing","cli/tests/queue.rs",1,0);
        (Free_helper,"assert_queue_rejects_daemon_bypass","cli/tests/queue.rs",1,0) ];

    (* cli/tests/queue.rs *)
    hu "cli/tests/queue.rs" "respond_to_queue_request" 40 true
      [ (Free_helper,"run_remote_queue_command","cli/tests/queue.rs",1,1);
        (Free_case,"queue_rejects_local_daemon_that_does_not_support_queueing","cli/tests/queue.rs",1,1) ];

    (* cli/tests/queue.rs *)
    hu "cli/tests/queue.rs" "run_remote_queue_command" 225 true
      [ (Free_case,"queue_submits_message_to_remote_app_server","cli/tests/queue.rs",1,0);
        (Free_case,"queue_succeeds_when_another_server_owns_the_thread","cli/tests/queue.rs",1,0);
        (Free_case,"queue_does_not_fallback_from_unsupported_explicit_remote","cli/tests/queue.rs",1,0) ];

    (* cli/tests/queue.rs *)
    hu "cli/tests/queue.rs" "wait_for_socket" 273 true
      [ (Free_case,"exec_keeps_saved_approval_settings_for_local_and_remote","cli/tests/queue.rs",1,0) ];

    (* cli/tests/queue.rs *)
    hu "cli/tests/queue.rs" "assert_queue_rejects_daemon_bypass" 991 true
      [ (Free_case,"queue_rejects_overrides_that_bypass_local_daemon","cli/tests/queue.rs",1,0);
        (Free_case,"queue_rejects_fallback_when_daemon_refuses_handshake","cli/tests/queue.rs",1,0) ];

    (* cli/tests/rollout_trace.rs *)
    hu "cli/tests/rollout_trace.rs" "reduce_with_recording_binary" 333 true
      [ (Free_case,"enabled_recording_cannot_silently_fail_to_start","cli/tests/rollout_trace.rs",1,0);
        (Free_case,"accepted_output_survives_success_and_stream_failure","cli/tests/rollout_trace.rs",1,1);
        (Free_case,"accepted_output_survives_interruption_and_shutdown","cli/tests/rollout_trace.rs",1,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hu "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox" 253 true
      [ (Free_case,"sandbox_fetches_and_enforces_cloud_managed_permission_profile","cli/tests/sandbox_cloud_config.rs",1,0);
        (Free_case,"sandbox_loads_cloud_provider_for_cua_style_invocation","cli/tests/sandbox_cloud_config.rs",1,0) ];

    (* cli/tests/sandbox_cloud_config.rs *)
    hu "cli/tests/sandbox_cloud_config.rs" "run_cloud_sandbox_command" 271 true
      [ (Free_case,"credential_masking_keeps_files_unchanged_without_file_opt_in","cli/tests/sandbox_cloud_config.rs",1,0);
        (Free_case,"sandbox_masks_a_credential_file_read_by_path_and_redirected_stdin","cli/tests/sandbox_cloud_config.rs",1,0);
        (Free_helper,"run_cloud_sandbox","cli/tests/sandbox_cloud_config.rs",1,0) ];

    (* cli/tests/sandbox_network_proxy.rs *)
    hu "cli/tests/sandbox_network_proxy.rs" "sandbox_unavailable" 18 false
      [ (Free_case,"sandbox_with_network_proxy_blocks_direct_loopback_access","cli/tests/sandbox_network_proxy.rs",1,0);
        (Free_case,"sandbox_with_network_proxy_allows_explicit_loopback_access","cli/tests/sandbox_network_proxy.rs",1,0) ];

    (* cli/tests/sandbox_tty.rs *)
    hu "cli/tests/sandbox_tty.rs" "run_probe" 93 true
      [ (Free_case,"sandbox_blocks_terminal_input_injection","cli/tests/sandbox_tty.rs",2,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hu "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 29 false
      [ (Free_case,"terminal_resume_credentials_stay_out_of_sandbox_children","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"helpers_cannot_write_to_each_others_roots","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"stdin_backpressure_preserves_input","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"exited_ids_can_be_reused_immediately","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"exited_helper_preserves_output_without_waiting_for_its_descendant","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"controller_eof_stops_a_launcher_with_blocked_output","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hu "cli/tests/shared_sandbox_launcher.rs" "sandbox_available" 46 false
      [ (Free_case,"terminal_resume_credentials_stay_out_of_sandbox_children","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"helpers_cannot_write_to_each_others_roots","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"stdin_backpressure_preserves_input","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"exited_ids_can_be_reused_immediately","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"exited_helper_preserves_output_without_waiting_for_its_descendant","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0);
        (Free_case,"controller_eof_stops_a_launcher_with_blocked_output","cli/tests/shared_sandbox_launcher.rs/defs:2",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hu "cli/tests/shared_sandbox_launcher.rs" "spawn_launcher" 95 false
      [ (Free_helper,"start_launcher","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"launcher_accepts_socket_backed_controller_stdio","cli/tests/shared_sandbox_launcher.rs",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hu "cli/tests/shared_sandbox_launcher.rs" "start_launcher" 111 true
      [ (Free_case,"helper_cwd_symlinks_do_not_skip_project_config","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"helpers_cannot_write_to_each_others_roots","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"stdin_backpressure_preserves_input","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"exited_ids_can_be_reused_immediately","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"exited_helper_preserves_output_without_waiting_for_its_descendant","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"invalid_request_exits_while_controller_stdin_is_open","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"controller_eof_stops_a_launcher_with_blocked_output","cli/tests/shared_sandbox_launcher.rs",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hu "cli/tests/shared_sandbox_launcher.rs" "next_event" 120 true
      [ (Free_helper,"start_launcher","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"launcher_accepts_socket_backed_controller_stdio","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"helpers_cannot_write_to_each_others_roots","cli/tests/shared_sandbox_launcher.rs",1,1);
        (Free_case,"stdin_backpressure_preserves_input","cli/tests/shared_sandbox_launcher.rs",8,0);
        (Free_case,"exited_ids_can_be_reused_immediately","cli/tests/shared_sandbox_launcher.rs",1,2);
        (Free_case,"exited_helper_preserves_output_without_waiting_for_its_descendant","cli/tests/shared_sandbox_launcher.rs",2,0);
        (Free_case,"controller_eof_stops_a_launcher_with_blocked_output","cli/tests/shared_sandbox_launcher.rs",1,0) ];

    (* cli/tests/shared_sandbox_launcher.rs *)
    hu "cli/tests/shared_sandbox_launcher.rs" "stop_launcher" 160 true
      [ (Free_case,"launcher_accepts_socket_backed_controller_stdio","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"helper_cwd_symlinks_do_not_skip_project_config","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"helpers_cannot_write_to_each_others_roots","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"stdin_backpressure_preserves_input","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"exited_ids_can_be_reused_immediately","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"exited_helper_preserves_output_without_waiting_for_its_descendant","cli/tests/shared_sandbox_launcher.rs",1,0);
        (Free_case,"controller_eof_stops_a_launcher_with_blocked_output","cli/tests/shared_sandbox_launcher.rs",1,0) ];

    (* cli/tests/update.rs *)
    hu "cli/tests/update.rs" "codex_command" 6 false
      [ (Free_case,"update_does_not_start_interactive_prompt","cli/tests/update.rs",1,0) ];

    (* cli/tests/worktree.rs *)
    hu "cli/tests/worktree.rs" "git" 20 false
      [ (Free_helper,"worktree_start_and_fork","cli/tests/worktree.rs",14,0) ];

    (* cli/tests/worktree.rs *)
    hu "cli/tests/worktree.rs" "feed" 44 false [];

    (* cli/tests/worktree.rs *)
    hu "cli/tests/worktree.rs" "rejected_start" 77 true
      [ (Free_helper,"worktree_start_and_fork","cli/tests/worktree.rs",5,3) ];

    (* cli/tests/worktree.rs *)
    hu "cli/tests/worktree.rs" "worktree_start_and_fork" 151 true
      [ (Free_case,"interactive_worktree_start_and_fork_bind_owner_before_turn","cli/tests/worktree.rs",1,0);
        (Free_case,"daemon_worktree_start_and_fork_bind_owner_before_turn","cli/tests/worktree.rs",1,0) ];

    (* cli/tests/worktree.rs *)
    hu "cli/tests/worktree.rs" "drop" 279 false [];

    (* exec/tests/event_processor_with_json_output.rs *)
    hu "exec/tests/event_processor_with_json_output.rs" "final_answer_events" 1596 false
      [ (Free_case,"turn_completion_recovers_final_message_from_turn_items","exec/tests/event_processor_with_json_output.rs",1,1);
        (Free_case,"turn_completion_overwrites_stale_final_message_from_turn_items","exec/tests/event_processor_with_json_output.rs",1,1) ];

    (* exec/tests/event_processor_with_json_output.rs *)
    hu "exec/tests/event_processor_with_json_output.rs" "check_streamed_final_message" 1831 false
      [ (Free_case,"turn_completion_preserves_streamed_final_message_without_repeating_it","exec/tests/event_processor_with_json_output.rs",2,0) ];

    (* exec/tests/suite/approval_policy.rs *)
    hu "exec/tests/suite/approval_policy.rs" "run_exec_with_config" 7 true
      [ (Free_helper,"run_exec_with_auto_review_config","exec/tests/suite/approval_policy.rs",1,0);
        (Free_case,"exec_resume_last_without_a_thread_uses_fresh_exec_policy","exec/tests/suite/approval_policy.rs",1,0);
        (Free_case,"exec_warns_about_human_approval_for_granular_policy","exec/tests/suite/approval_policy.rs",1,1);
        (Free_case,"exec_approve_for_me_flag_sets_approval_mode_and_sandbox","exec/tests/suite/approval_policy.rs",1,0);
        (Free_case,"exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals","exec/tests/suite/approval_policy.rs",1,0) ];

    (* exec/tests/suite/approval_policy.rs *)
    hu "exec/tests/suite/approval_policy.rs" "run_exec_with_auto_review_config" 34 true
      [ (Free_case,"exec_preserves_on_request_for_auto_review_config","exec/tests/suite/approval_policy.rs",1,0);
        (Free_case,"exec_bypass_preserves_never_for_auto_review_config","exec/tests/suite/approval_policy.rs",1,0) ];

    (* exec/tests/suite/completion_backfill_tests.rs *)
    hu "exec/tests/suite/completion_backfill_tests.rs" "body_contains" 17 false
      [ (Free_case,"ignores_unrelated_turn_completion_before_backfilling_primary_turn","exec/tests/suite/completion_backfill_tests.rs",6,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hu "exec/tests/suite/daybreak.rs" "started_thread" 9 false
      [ (Free_case,"exec_command_auth_selects_daybreak_without_openai_sign_in","exec/tests/suite/daybreak.rs",1,1);
        (Free_case,"exec_resumes_and_forks_the_saved_daybreak_choice","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_explicit_cyber_program_overrides_daybreak_for_one_turn","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_resume_override_does_not_change_a_standard_thread","exec/tests/suite/daybreak.rs",1,0) ];

    (* exec/tests/suite/daybreak.rs *)
    hu "exec/tests/suite/daybreak.rs" "configured_daybreak_exec" 225 true
      [ (Free_case,"exec_resolves_daybreak_for_api_keys_and_allows_an_off_override","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_custom_provider_daybreak_uses_capability","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_command_auth_selects_daybreak_without_openai_sign_in","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_resumes_and_forks_the_saved_daybreak_choice","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_explicit_cyber_program_overrides_daybreak_for_one_turn","exec/tests/suite/daybreak.rs",1,0);
        (Free_case,"exec_resume_override_does_not_change_a_standard_thread","exec/tests/suite/daybreak.rs",1,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hu "exec/tests/suite/ephemeral.rs" "exec_sse_response" 10 false
      [ (Free_case,"persists_rollout_file_by_default","exec/tests/suite/ephemeral.rs",1,0);
        (Free_case,"does_not_persist_rollout_file_in_ephemeral_mode","exec/tests/suite/ephemeral.rs",1,0) ];

    (* exec/tests/suite/ephemeral.rs *)
    hu "exec/tests/suite/ephemeral.rs" "session_rollout_count" 18 false
      [ (Free_case,"persists_rollout_file_by_default","exec/tests/suite/ephemeral.rs",1,0);
        (Free_case,"does_not_persist_rollout_file_in_ephemeral_mode","exec/tests/suite/ephemeral.rs",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hu "exec/tests/suite/resume.rs" "find_session_file_containing_marker" 20 false
      [ (Free_case,"exec_resume_last_appends_to_existing_file","exec/tests/suite/resume.rs",2,0);
        (Free_case,"exec_resume_last_repairs_rollout_missing_from_state_db","exec/tests/suite/resume.rs",2,0);
        (Free_case,"exec_resume_last_trusts_usable_state_db_candidate","exec/tests/suite/resume.rs",3,0);
        (Free_case,"exec_resume_last_skips_mismatched_state_db_candidate","exec/tests/suite/resume.rs",3,0);
        (Free_case,"exec_resume_last_accepts_prompt_after_flag_in_json_mode","exec/tests/suite/resume.rs",2,0);
        (Free_case,"exec_resume_last_respects_cwd_filter_and_all_flag","exec/tests/suite/resume.rs",4,0);
        (Free_case,"exec_resume_and_fork_append_piped_stdin_to_prompt","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_by_id_appends_to_existing_file","exec/tests/suite/resume.rs",2,0);
        (Free_case,"exec_resume_enforces_read_only_on_first_shell_call","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_adds_only_requested_roots_to_saved_workspace","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_restores_unnamed_read_only_from_legacy_history","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_preserves_explicit_legacy_workspace_settings","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_preserves_cli_configuration_overrides","exec/tests/suite/resume.rs",2,0);
        (Free_case,"exec_resume_accepts_images_after_subcommand","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_fork_creates_distinct_threads_with_and_without_a_prompt","exec/tests/suite/resume.rs",2,0) ];

    (* exec/tests/suite/resume.rs *)
    hu "exec/tests/suite/resume.rs" "extract_conversation_id" 68 false
      [ (Free_case,"exec_resume_last_repairs_rollout_missing_from_state_db","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_trusts_usable_state_db_candidate","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_skips_mismatched_state_db_candidate","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_respects_cwd_filter_and_all_flag","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_and_fork_append_piped_stdin_to_prompt","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_by_id_appends_to_existing_file","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_enforces_read_only_on_first_shell_call","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_adds_only_requested_roots_to_saved_workspace","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_restores_unnamed_read_only_from_legacy_history","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_preserves_explicit_legacy_workspace_settings","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_fork_creates_distinct_threads_with_and_without_a_prompt","exec/tests/suite/resume.rs",2,0) ];

    (* exec/tests/suite/resume.rs *)
    hu "exec/tests/suite/resume.rs" "last_user_image_count" 80 false
      [ (Free_case,"exec_resume_accepts_images_after_subcommand","exec/tests/suite/resume.rs",1,0) ];

    (* exec/tests/suite/resume.rs *)
    hu "exec/tests/suite/resume.rs" "exec_sse_response" 113 false
      [ (Free_case,"exec_resume_last_appends_to_existing_file","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_enforces_read_only_on_first_shell_call","exec/tests/suite/resume.rs",2,0) ];

    (* exec/tests/suite/resume.rs *)
    hu "exec/tests/suite/resume.rs" "mount_exec_responses" 123 true
      [ (Free_case,"exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_repairs_rollout_missing_from_state_db","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_trusts_usable_state_db_candidate","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_skips_mismatched_state_db_candidate","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_accepts_prompt_after_flag_in_json_mode","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_last_respects_cwd_filter_and_all_flag","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_accepts_global_flags_after_subcommand","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_includes_output_schema_in_request","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_and_fork_append_piped_stdin_to_prompt","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_by_id_appends_to_existing_file","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_oss_uses_the_provider_default_unless_a_model_is_requested","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_adds_only_requested_roots_to_saved_workspace","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_restores_unnamed_read_only_from_legacy_history","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_preserves_explicit_legacy_workspace_settings","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_preserves_cli_configuration_overrides","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_resume_accepts_images_after_subcommand","exec/tests/suite/resume.rs",1,0);
        (Free_case,"exec_fork_creates_distinct_threads_with_and_without_a_prompt","exec/tests/suite/resume.rs",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hu "exec/tests/suite/sandbox.rs" "spawn_command_under_sandbox" 15 true
      [ (Free_helper,"can_apply_linux_sandbox_policy","exec/tests/suite/sandbox.rs",1,0);
        (Free_case,"python_multiprocessing_lock_works_under_sandbox","exec/tests/suite/sandbox.rs",1,0);
        (Free_case,"python_getpwuid_works_under_sandbox","exec/tests/suite/sandbox.rs",1,0);
        (Free_case,"sandbox_distinguishes_command_and_policy_cwds","exec/tests/suite/sandbox.rs",2,0);
        (Free_case,"sandbox_blocks_first_time_dot_codex_creation","exec/tests/suite/sandbox.rs",1,0);
        (Free_helper,"run_code_under_sandbox","exec/tests/suite/sandbox.rs",1,1);
        (Free_cross_helper,"run_sandboxed_command","exec/tests/suite/seatbelt.rs",1,0);
        (Free_cross_helper,"run_after_policy_applied","exec/tests/suite/seatbelt.rs",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hu "exec/tests/suite/sandbox.rs" "linux_sandbox_test_env" 101 true
      [ (Super_path_case,"nested_apply_patch_alias_works_with_restricted_reads","exec/tests/suite/apply_patch.rs/qual:super::sandbox",1,0);
        (Super_path_case,"sandbox_link_cannot_redirect_this_or_the_next_invocation","exec/tests/suite/output_last_message.rs/qual:super::sandbox",1,0);
        (Super_path_case,"exec_resume_enforces_read_only_on_first_shell_call","exec/tests/suite/resume.rs/qual:super::sandbox",1,0);
        (Free_case,"python_multiprocessing_lock_works_under_sandbox","exec/tests/suite/sandbox.rs",1,0);
        (Free_case,"python_getpwuid_works_under_sandbox","exec/tests/suite/sandbox.rs",1,0);
        (Free_case,"sandbox_distinguishes_command_and_policy_cwds","exec/tests/suite/sandbox.rs",1,0);
        (Free_case,"sandbox_blocks_first_time_dot_codex_creation","exec/tests/suite/sandbox.rs",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hu "exec/tests/suite/sandbox.rs" "can_apply_linux_sandbox_policy" 124 true
      [ (Free_helper,"linux_sandbox_test_env","exec/tests/suite/sandbox.rs",1,0) ];

    (* exec/tests/suite/sandbox.rs *)
    hu "exec/tests/suite/sandbox.rs" "unix_sock_body" 419 false
      [ (Free_case,"allow_unix_socketpair_recvfrom","exec/tests/suite/sandbox.rs",1,1) ];

    (* exec/tests/suite/sandbox.rs *)
    hu "exec/tests/suite/sandbox.rs" "run_code_under_sandbox" 505 true
      [ (Free_case,"allow_unix_socketpair_recvfrom","exec/tests/suite/sandbox.rs",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "workspace_fixture" 122 false
      [ (Free_case,"seatbelt_enforces_brace_alternation_and_escaped_deny_globs","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_renaming_ancestors_of_explicit_protected_files","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_renaming_dynamic_glob_ancestors","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_renaming_protected_workspace_into_another_writable_root","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_ancestor_protection_does_not_block_unlinking_regular_files","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_deny_globs_block_writes_to_existing_and_new_files","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_standard_profiles_preserve_expected_filesystem_access","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_globstar_protects_files_and_ancestors_at_every_depth","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_brace_alternatives_with_slashes_protect_each_branch","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_protects_directory_trees_created_after_policy_application","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_atomic_rename_exchange_and_destination_replacement","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_protected_ancestor_moves_across_writable_roots","exec/tests/suite/seatbelt.rs",1,2);
        (Free_case,"seatbelt_blocks_creating_files_matched_by_denied_globs","exec/tests/suite/seatbelt.rs",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "permission_profile" 133 false
      [ (Free_helper,"denied_glob_profile","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_renaming_ancestors_of_explicit_protected_files","exec/tests/suite/seatbelt.rs",2,1);
        (Free_case,"seatbelt_blocks_renaming_dynamic_glob_ancestors","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_renaming_protected_workspace_into_another_writable_root","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_ancestor_protection_does_not_block_unlinking_regular_files","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_standard_profiles_preserve_expected_filesystem_access","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",3,1);
        (Free_case,"seatbelt_blocks_atomic_rename_exchange_and_destination_replacement","exec/tests/suite/seatbelt.rs",2,1);
        (Free_case,"seatbelt_blocks_protected_ancestor_moves_across_writable_roots","exec/tests/suite/seatbelt.rs",1,2) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "denied_glob_profile" 154 false
      [ (Free_case,"seatbelt_blocks_renaming_dynamic_glob_ancestors","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_deny_globs_block_writes_to_existing_and_new_files","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_globstar_protects_files_and_ancestors_at_every_depth","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_brace_alternatives_with_slashes_protect_each_branch","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_protects_directory_trees_created_after_policy_application","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_creating_files_matched_by_denied_globs","exec/tests/suite/seatbelt.rs",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "run_sandboxed_command" 164 true
      [ (Free_helper,"run_path_command","exec/tests/suite/seatbelt.rs",1,0);
        (Free_helper,"run_shell_command","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_renaming_ancestors_of_explicit_protected_files","exec/tests/suite/seatbelt.rs",2,1);
        (Free_case,"seatbelt_blocks_renaming_dynamic_glob_ancestors","exec/tests/suite/seatbelt.rs",2,1);
        (Free_case,"seatbelt_blocks_renaming_protected_workspace_into_another_writable_root","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_globstar_protects_files_and_ancestors_at_every_depth","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_brace_alternatives_with_slashes_protect_each_branch","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_atomic_rename_exchange_and_destination_replacement","exec/tests/suite/seatbelt.rs",2,1);
        (Free_case,"seatbelt_blocks_protected_ancestor_moves_across_writable_roots","exec/tests/suite/seatbelt.rs",1,2) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "run_path_command" 184 true
      [ (Free_helper,"assert_denied_read","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_enforces_brace_alternation_and_escaped_deny_globs","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_ancestor_protection_does_not_block_unlinking_regular_files","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_deny_globs_block_writes_to_existing_and_new_files","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_standard_profiles_preserve_expected_filesystem_access","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",2,0);
        (Free_case,"seatbelt_brace_alternatives_with_slashes_protect_each_branch","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_creating_files_matched_by_denied_globs","exec/tests/suite/seatbelt.rs",1,0) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "assert_denied_read" 198 true
      [ (Free_case,"seatbelt_enforces_brace_alternation_and_escaped_deny_globs","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",3,1);
        (Free_case,"seatbelt_globstar_protects_files_and_ancestors_at_every_depth","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_brace_alternatives_with_slashes_protect_each_branch","exec/tests/suite/seatbelt.rs",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "assert_file_contents" 212 false
      [ (Free_case,"seatbelt_blocks_renaming_ancestors_of_explicit_protected_files","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_renaming_dynamic_glob_ancestors","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_renaming_protected_workspace_into_another_writable_root","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_deny_globs_block_writes_to_existing_and_new_files","exec/tests/suite/seatbelt.rs",4,1);
        (Free_case,"seatbelt_standard_profiles_preserve_expected_filesystem_access","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_protects_directory_trees_created_after_policy_application","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_atomic_rename_exchange_and_destination_replacement","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_protected_ancestor_moves_across_writable_roots","exec/tests/suite/seatbelt.rs",1,2) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "run_shell_command" 216 true
      [ (Free_case,"seatbelt_deny_globs_block_writes_to_existing_and_new_files","exec/tests/suite/seatbelt.rs",2,1);
        (Free_case,"seatbelt_standard_profiles_preserve_expected_filesystem_access","exec/tests/suite/seatbelt.rs",3,0);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_creating_files_matched_by_denied_globs","exec/tests/suite/seatbelt.rs",1,1) ];

    (* exec/tests/suite/seatbelt.rs *)
    hu "exec/tests/suite/seatbelt.rs" "run_after_policy_applied" 236 true
      [ (Free_case,"seatbelt_deny_globs_block_writes_to_existing_and_new_files","exec/tests/suite/seatbelt.rs",1,1);
        (Free_case,"seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases","exec/tests/suite/seatbelt.rs",1,0);
        (Free_case,"seatbelt_protects_directory_trees_created_after_policy_application","exec/tests/suite/seatbelt.rs",1,1) ];

    (* exec/tests/suite/server_error_exit.rs *)
    hu "exec/tests/suite/server_error_exit.rs" "command" 33 false [];

    (* exec/tests/suite/server_error_exit.rs *)
    hu "exec/tests/suite/server_error_exit.rs" "check_sigterm_cleanup" 102 true
      [ (Free_case,"sigterm_stops_the_command_and_child_with_blocked_json_stdout","exec/tests/suite/server_error_exit.rs",1,0);
        (Free_case,"sigterm_stops_the_command_and_child_with_blocked_human_stderr","exec/tests/suite/server_error_exit.rs",1,0) ];

    (* exec/tests/suite/worktree.rs *)
    hu "exec/tests/suite/worktree.rs" "git" 24 false
      [ (Free_case,"worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume","exec/tests/suite/worktree.rs",5,0);
        (Free_case,"rejected_thread_start_reports_the_unbound_checkout","exec/tests/suite/worktree.rs",2,0) ];

    (* exec/tests/suite/worktree.rs *)
    hu "exec/tests/suite/worktree.rs" "started_thread" 43 false
      [ (Free_case,"worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume","exec/tests/suite/worktree.rs",3,0) ];
  ]


let all_entries =
  List.concat_map (fun c -> c.hu_entries)
    live_helper_usage_cases

let distinct xs =
  List.length (List.sort_uniq compare xs)

let kind_count kind =
  List.length
    (List.filter (fun (k, _, _, _, _) -> k = kind)
       all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c ->
         List.exists (fun (k, _, _, _, _) -> k = kind)
           c.hu_entries)
       live_helper_usage_cases)

let kind_occurrences kind =
  List.fold_left
    (fun acc (k, _, _, n, _) ->
      if k = kind then acc + n else acc)
    0 all_entries

let depth_count depth =
  List.length
    (List.filter (fun (_, _, _, _, d) -> d = depth)
       all_entries)

let entries_of_async async_ =
  List.fold_left
    (fun acc c ->
      if c.hu_async = async_ then
        acc + List.length c.hu_entries
      else acc)
    0 live_helper_usage_cases

let cases_with_entries_of_async async_ =
  List.length
    (List.filter
       (fun c -> c.hu_async = async_ && c.hu_entries <> [])
       live_helper_usage_cases)

let domain_rows domain =
  List.length
    (List.filter
       (fun c -> domain_of_file c.hu_file = domain)
       live_helper_usage_cases)

let domain_entries domain =
  List.fold_left
    (fun acc c ->
      if domain_of_file c.hu_file = domain then
        acc + List.length c.hu_entries
      else acc)
    0 live_helper_usage_cases

let domain_cases_with_entries domain =
  List.length
    (List.filter
       (fun c ->
         domain_of_file c.hu_file = domain
         && c.hu_entries <> [])
       live_helper_usage_cases)

let entries_of_helper name =
  List.fold_left
    (fun acc c ->
      if c.hu_name = name then
        acc + List.length c.hu_entries
      else acc)
    0 live_helper_usage_cases

let occurrences_of_helper name =
  List.fold_left
    (fun acc c ->
      if c.hu_name = name then
        acc
        + List.fold_left
            (fun a (_, _, _, n, _) -> a + n)
            0 c.hu_entries
      else acc)
    0 live_helper_usage_cases

let max_entries =
  List.fold_left
    (fun acc c -> max acc (List.length c.hu_entries))
    0 live_helper_usage_cases

let cases_with_entry_count n =
  List.length
    (List.filter
       (fun c -> List.length c.hu_entries = n)
       live_helper_usage_cases)

let live_helper_usage_goldens_check () =
  [
    ( "141 helper rows, 55 async, row set equals \
       round-78 punctuation rows",
      List.length live_helper_usage_cases = 141
      && List.length
           (List.filter (fun c -> c.hu_async)
              live_helper_usage_cases)
         = 55
      && List.for_all2
           (fun c d ->
             let open
               Codex_cli_live_test_helper_punctuation_surface
             in
             c.hu_file = d.px_file
             && c.hu_name = d.px_name
             && c.hu_line = d.px_line
             && c.hu_async = d.px_async)
           live_helper_usage_cases
           Codex_cli_live_test_helper_punctuation_surface
           .live_helper_punctuation_cases );
    ( "589 entries reaching 125 of 141 helpers, 724 \
       occurrences, 382 caller-detail pairs",
      List.length all_entries = 589
      && List.length
           (List.filter (fun c -> c.hu_entries <> [])
              live_helper_usage_cases)
         = 125
      && List.fold_left
           (fun acc (_, _, _, n, _) -> acc + n)
           0 all_entries
         = 724
      && distinct
           (List.map (fun (_, s, d, _, _) -> (s, d))
              all_entries)
         = 382 );
    ( "async 213 in 49 of 55, sync 376 in 76 of 86",
      entries_of_async true = 213
      && cases_with_entries_of_async true = 49
      && entries_of_async false = 376
      && cases_with_entries_of_async false = 76 );
    ( "domains integration 380/83 exec 160/31 doctor \
       19/4 support 30/7",
      domain_entries Integration_helper = 380
      && domain_cases_with_entries Integration_helper
         = 83
      && domain_entries Exec_helper = 160
      && domain_cases_with_entries Exec_helper = 31
      && domain_entries Doctor_helper = 19
      && domain_cases_with_entries Doctor_helper = 4
      && domain_entries Support_helper = 30
      && domain_cases_with_entries Support_helper = 7
      && domain_rows Integration_helper = 95
      && domain_rows Exec_helper = 32
      && domain_rows Doctor_helper = 5
      && domain_rows Support_helper = 9 );
    ( "39 files define helpers, 38 carry entries, max \
       30 callers plugin codex_command",
      distinct
        (List.map (fun c -> c.hu_file)
           live_helper_usage_cases)
      = 39
      && distinct
           (List.map (fun c -> c.hu_file)
              (List.filter (fun c -> c.hu_entries <> [])
                 live_helper_usage_cases))
         = 38
      && max_entries = 30
      && occurrences_of_helper "codex_command" = 159
      && occurrences_of_helper
           "find_session_file_containing_marker"
         = 28
      && occurrences_of_helper "daemon_startup" = 25 );
    ( "every resolved form and carrier count",
      kind_count Free_case = 472
      && kind_count Free_helper = 43
      && kind_count Free_cross_case = 10
      && kind_count Free_cross_helper = 3
      && kind_count Type_path_case = 33
      && kind_count Type_path_helper = 1
      && kind_count Type_path_cross_case = 16
      && kind_count Type_path_cross_helper = 1
      && kind_count Self_method = 5
      && kind_count Self_path = 2
      && kind_count Super_path_case = 3
      && kind_cases Free_case = 103
      && kind_cases Free_helper = 25
      && kind_cases Free_cross_case = 4
      && kind_cases Free_cross_helper = 2
      && kind_cases Type_path_case = 6
      && kind_cases Type_path_cross_case = 2
      && kind_cases Self_method = 5
      && kind_cases Self_path = 2
      && kind_cases Super_path_case = 1 );
    ( "occurrence sums 724 by form, cfg twin counted \
       on both rows",
      kind_occurrences Free_case = 585
      && kind_occurrences Free_helper = 61
      && kind_occurrences Free_cross_case = 13
      && kind_occurrences Free_cross_helper = 4
      && kind_occurrences Type_path_case = 33
      && kind_occurrences Type_path_cross_case = 16
      && kind_occurrences Self_method = 5
      && kind_occurrences Self_path = 2
      && kind_occurrences Super_path_case = 3 );
    ( "16 helpers carry no resolved caller, entries \
       per helper head distribution",
      cases_with_entry_count 0 = 16
      && cases_with_entry_count 1 = 28
      && cases_with_entry_count 2 = 28
      && cases_with_entry_count 3 = 16
      && cases_with_entry_count 4 = 12
      && entries_of_helper "drop" = 0
      && entries_of_helper "success" = 0
      && entries_of_helper "feed" = 0 );
    ( "reuse hapax 515, at least five in 7 entries",
      List.length
        (List.filter
           (fun (_, _, _, n, _) -> n = 1)
           all_entries)
      = 515
      && List.length
           (List.filter
              (fun (_, _, _, n, _) -> n >= 5)
              all_entries)
         = 7 );
    ( "first-seat depths 490/87/10/1/1",
      depth_count 0 = 490 && depth_count 1 = 87
      && depth_count 2 = 10 && depth_count 3 = 1
      && depth_count 9 = 1 );
  ]

