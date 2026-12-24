(* Cli completeness deepening round 11: unit-test
   filesystem + environment fixture surface
   (2026-12-24; upstream 52baeae).

   Remaining untranscribed cli surface was 0; the
   447 unit cases (cli/src 357 + exec/src 76 +
   arg0/src 14, 49 files) were pinned by assertion
   arms (977 = 564 eq + 364 holds + 37 snapshot +
   9 matches + 3 ne, independently re-extracted
   this round and exact; src-tree total 981 with
   the 4 helper-body macros already registered),
   outcome ontology and failure channels, but not
   by the on-disk / environment state each case
   seeds, reads back or demands absent -- the
   unit-test analogue of live-test round 8.  This
   module transcribes that surface 1:1 per case,
   in body order (string/comment/raw-string
   aware; the extracted (file, name) set is
   checked below against the assertion registry
   exactly, 447 cases, no duplicates): 458
   entries in 120 cases (cli 327 in 94, exec 39
   in 14, arg0 92 in 12; max 38 in
   package_update_runs_outside_the_project); the
   other 327 cases seed state wholly through
   helpers or are pure.  Detail is the syntactic
   spelling / path segment / env key as written,
   never a copied file payload or env value.

   - Temp roots: Tempdir_new 93 in 74 cases
     (tempfile::tempdir 50, bare tempdir 22,
     TempDir::new 20, tempfile::tempdir_in 1 --
     the cwd-relative decoy), Tempfile_new 3 in
     3 (tempfile::NamedTempFile::new 2, the
     doctor permission probes; tempfile::Builder
     with .suffix(".cmd").tempfile_in 1).
   - Path building: Join_segment 118 in 48
     (83 distinct literal segments, config.toml
     12, requirements.toml 6, ChatGPT.app /
     Codex.app 4 each; the 16 string joins --
     "\\n" 14, " " 2 -- and 3 thread .join()
     are excluded and counted here, reconciling
     the raw 160 .join( census) and Join_dynamic
     23 in 14 (LOCK_FILENAME 5, command 3,
     SETTINGS_FILE_NAME 2, name 2, 6 format!
     templates, 1 if-cfg!(windows) segment pair
     apply_patch.bat/apply_patch, rest single
     bindings/constants).  Pathbuf_from 36 in 21
     (21 distinct, /workspace/project 7,
     /usr/bin/codex 4, 2 dynamic) and Path_new
     26 in 18 (19 distinct, "." 7, /tmp 2,
     2 dynamic; Windows spellings verbatim).
   - Seeding: Write_file 61 in 38 (std::fs 56,
     fs 5), Write_executable 3 in 2 (the
     codex_utils_cargo_bin helper), Create_dir
     11 in 9 + Create_dir_all 13 in 11,
     Remove_file 2, Symlink_create 2 (both
     std::os::unix::fs::symlink), File_create
     5 in 4, File_open_options 1 (fs::File::
     options write+create_new+share_mode, the
     held janitor lock).  29 cases both take a
     tempdir and write; 10 write without one
     (helper-owned roots).  Permissions:
     Set_mode 4 in 2 (0o600 x2, 0o000, 0o700)
     feeding Set_permissions 5 in 3 (4 via the
     mutated permissions value, 1 from_mode:
     0o700 inline).
   - Reading back: Read_to_string 11 in 11 (all
     std::fs), Read_bytes 6 in 5, Read_dir 4
     in 3 (all fs, arg0 janitor).  Probes:
     Exists_probe 8 in 6 (4 negated -- the
     must-not-exist surface -- 4 asserted),
     Is_file_probe 2 asserted, Is_dir_probe 1
     asserted, negation only on Exists_probe;
     Canonicalize_path 1 (project.path()).
   - Environment: no case mutates the process
     environment -- set_var / remove_var census
     is zero, as are env! / option_env!; env
     enters only through child-command builders
     and reads.  Env_read 5 in 5 (std::env::
     var_os, const:CHILD 3 -- the re-exec child
     guards -- SystemRoot 2), Env_set 8 in 3
     (CODEX_HOME 2, TMPDIR, PATH, const:CHILD
     3, dynamic key 1; keys only, never
     values), Env_remove 1 (dynamic key),
     Env_clear 1.  Current_dir_read 2
     (std::env::current_dir), Current_dir_set
     1 (.current_dir(project.path())),
     Home_directory 1 (AbsolutePathBufGuard::
     home_directory; the user_home_dir field
     spelling is not a call and is excluded).
   - Zero census in the 447 bodies: remove_dir
     / remove_dir_all, rename, fs::copy,
     hard_link, read_link, symlink_metadata,
     .metadata(, OpenOptions, File::open,
     tokio::fs, persist, set_var / remove_var.

   Goldens cross-check the row set against the
   assertion registry (exact set equality), pin
   every aggregate and per-area split above, the
   tempdir/write overlap and detail shapes, so
   the transcription cannot drift.  Nothing here
   touches the filesystem; correctness replay of
   the 447 stays with the differential loop.

   Reuse: ococ has no codex unit-test surface;
   nothing carried verbatim per lion criterion,
   no link to ocaml_opencode_lib.  New-write
   share: 100% (fixture data is upstream
   semantics copied 1:1).  Env values and seeded
   file contents are deliberately not copied. *)

type fixture_kind =
  | Tempdir_new
  | Tempfile_new
  | Join_segment
  | Join_dynamic
  | Write_file
  | Write_executable
  | Create_dir
  | Create_dir_all
  | Remove_file
  | Set_mode
  | Set_permissions
  | Symlink_create
  | File_create
  | File_open_options
  | Read_to_string
  | Read_bytes
  | Read_dir
  | Exists_probe
  | Is_file_probe
  | Is_dir_probe
  | Canonicalize_path
  | Pathbuf_from
  | Path_new
  | Env_read
  | Env_set
  | Env_remove
  | Env_clear
  | Current_dir_read
  | Current_dir_set
  | Home_directory

type unit_fixture_case = {
  uf_file : string;
  uf_name : string;
  uf_entries : (fixture_kind * string) list;
      (* kind, syntactic detail (spelling / segment /
         env key / mode), in body order *)
}

let uf file name entries =
  { uf_file = file; uf_name = name; uf_entries = entries }

let unit_fixture_cases =
  [
    uf "cli/src/config_override_args_tests.rs" "retired_command_names_require_an_explicit_root_prompt" [];
    uf "cli/src/config_override_args_tests.rs" "preserves_scoped_overrides_and_forwarded_arguments" [];
    uf "cli/src/config_override_args_tests.rs" "fork_keeps_explicit_overrides_in_a_single_prefix_for_usage_counting" [];
    uf "cli/src/config_override_args_tests.rs" "app_server_sets_the_allowed_login_method_at_startup" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/config_override_args_tests.rs" "legacy_daemon_can_replay_saved_toggles_on_the_control_socket" [];
    uf "cli/src/config_override_args_tests.rs" "conflicting_approvals_reviewer_choices_across_scopes" [];
    uf "cli/src/daemon_install_tests.rs" "running_daemon_replacement_prompt" [];
    uf "cli/src/daemon_update_tests.rs" "package_update_runs_outside_the_project" [(Env_read, "const:CHILD"); (Tempdir_new, "tempfile::tempdir"); (Tempdir_new, "tempfile::tempdir"); (Write_executable, "codex_utils_cargo_bin::write_executable"); (Join_segment, "pnpm"); (Current_dir_set, "project.path()"); (Env_clear, "env_clear"); (Env_set, "CODEX_HOME"); (Join_segment, "missing"); (Env_set, "TMPDIR"); (Env_set, "PATH"); (Env_set, "const:CHILD"); (Env_set, "CODEX_HOME"); (Read_to_string, "std::fs"); (Join_segment, "pnpm.cwd"); (Path_new, "ident:cwd"); (Canonicalize_path, "project.path()"); (Join_segment, "packages/app-server-daemon"); (Join_segment, "releases"); (Join_dynamic, "release"); (Create_dir_all, "std::fs"); (Join_segment, "bin"); (Write_file, "std::fs"); (Join_segment, "bin/codex"); (Symlink_create, "std::os::unix::fs"); (Join_segment, "current"); (Write_file, "std::fs"); (Join_segment, "auto-update-version"); (Join_segment, "app-server-daemon"); (Create_dir_all, "std::fs"); (Join_segment, "settings.json"); (Write_file, "std::fs"); (Write_file, "std::fs"); (Env_set, "ident:key"); (Env_remove, "ident:key"); (Remove_file, "std::fs"); (Write_file, "std::fs"); (Join_segment, "config.toml")];
    uf "cli/src/daemon_update_tests.rs" "daemon_handoff_uses_selected_executable_and_propagates_failure" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "launching CLI"); (Join_segment, "launching CLI.args"); (Write_executable, "codex_utils_cargo_bin::write_executable"); (Set_permissions, "from_mode:0o700"); (Read_to_string, "std::fs"); (Write_executable, "codex_utils_cargo_bin::write_executable")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_honors_active_permission_profiles" [(Tempdir_new, "TempDir::new"); (Tempdir_new, "TempDir::new"); (Join_segment, "docs"); (Join_segment, "private")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_honors_config_profile_loader_overrides" [(Tempdir_new, "TempDir::new"); (Tempdir_new, "TempDir::new"); (Join_segment, "docs"); (Join_segment, "private"); (Join_segment, "work.config.toml")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_legacy_sandbox_mode" [(Tempdir_new, "TempDir::new")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_defaults_legacy_configs_to_read_only" [(Tempdir_new, "TempDir::new")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_builtin_permission_profile" [(Tempdir_new, "TempDir::new")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_cloud_managed_permission_profile" [(Tempdir_new, "TempDir::new")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_ignores_cloud_managed_permission_profiles_by_default" [(Tempdir_new, "TempDir::new")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_honors_explicit_named_permission_profile" [(Tempdir_new, "TempDir::new"); (Tempdir_new, "TempDir::new"); (Join_segment, "docs"); (Join_segment, "private")];
    uf "cli/src/debug_sandbox.rs" "debug_sandbox_uses_explicit_cwd" [(Tempdir_new, "TempDir::new"); (Tempdir_new, "TempDir::new")];
    uf "cli/src/doctor.rs" "overall_status_prefers_fail" [];
    uf "cli/src/doctor.rs" "websocket_probe_human_output" [];
    uf "cli/src/doctor.rs" "websocket_error_detail_preserves_categories_without_wire_values" [];
    uf "cli/src/doctor.rs" "run_sync_check_notifies_progress" [];
    uf "cli/src/doctor.rs" "run_async_check_notifies_progress" [];
    uf "cli/src/doctor.rs" "startup_warning_counts_group_known_sources" [];
    uf "cli/src/doctor.rs" "config_overrides_from_interactive_preserves_global_options" [(Pathbuf_from, "/bin/codex"); (Pathbuf_from, "/bin/codex-linux-sandbox"); (Path_new, "/tmp"); (Pathbuf_from, "/var/tmp")];
    uf "cli/src/doctor.rs" "redacted_json_report_structures_and_sanitizes_details" [];
    uf "cli/src/doctor.rs" "mcp_check_ignores_disabled_servers" [];
    uf "cli/src/doctor.rs" "mcp_check_warns_for_optional_http_reachability" [];
    uf "cli/src/doctor.rs" "mcp_check_reports_both_missing_token_and_unreachable_url" [];
    uf "cli/src/doctor.rs" "mcp_check_fails_required_remote_stdio_env_var" [];
    uf "cli/src/doctor.rs" "mcp_check_does_not_probe_environment_stdio_on_the_host" [];
    uf "cli/src/doctor.rs" "provider_specific_auth_allows_non_openai_provider_without_env_key" [];
    uf "cli/src/doctor.rs" "provider_specific_auth_fails_when_provider_env_key_is_missing" [];
    uf "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_api_key" [];
    uf "cli/src/doctor.rs" "stored_auth_validation_rejects_missing_chatgpt_tokens" [];
    uf "cli/src/doctor.rs" "stored_auth_validation_handles_personal_access_token" [];
    uf "cli/src/doctor.rs" "provider_reachability_mode_uses_api_key_auth" [];
    uf "cli/src/doctor.rs" "provider_reachability_uses_active_provider_endpoint" [];
    uf "cli/src/doctor.rs" "provider_reachability_adds_models_route_probe_for_openai_compatible_base_urls" [];
    uf "cli/src/doctor.rs" "provider_reachability_skips_route_probe_for_bedrock" [];
    uf "cli/src/doctor.rs" "provider_reachability_api_key_does_not_require_chatgpt" [];
    uf "cli/src/doctor.rs" "provider_reachability_chatgpt_uses_inference_endpoint" [];
    uf "cli/src/doctor.rs" "provider_reachability_outcome_reports_required_failures" [];
    uf "cli/src/doctor.rs" "provider_reachability_route_404_fails_bad_base_url_path" [];
    uf "cli/src/doctor.rs" "provider_reachability_route_401_keeps_reachability_ok" [];
    uf "cli/src/doctor.rs" "rollout_stats_details_count_plain_and_compressed_files" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "sessions"); (Join_segment, "2026"); (Join_segment, "05"); (Join_segment, "13"); (Create_dir_all, "std::fs"); (Write_file, "std::fs"); (Join_segment, "rollout-2026-05-13T00-00-00-test.jsonl"); (Write_file, "std::fs"); (Join_segment, "rollout-2026-05-13T00-00-00-test.jsonl.zst"); (Write_file, "std::fs"); (Join_segment, "rollout-2026-05-13T01-00-00-compressed.jsonl.zst"); (Write_file, "std::fs"); (Join_segment, "not-a-rollout.jsonl"); (Write_file, "std::fs"); (Join_segment, "not-a-rollout.jsonl.zst"); (Write_file, "std::fs"); (Join_segment, "rollout-2026-05-13T01-00-00-compressed.jsonl.zst.tmp"); (Join_segment, "archived_sessions"); (Create_dir, "std::fs"); (Write_file, "std::fs"); (Join_segment, "rollout-2026-05-13T02-00-00-archived.jsonl.zst")];
    uf "cli/src/doctor.rs" "http_probe_treats_http_status_as_reachable" [];
    uf "cli/src/doctor.rs" "mcp_http_probe_falls_back_to_get_when_head_times_out" [];
    uf "cli/src/doctor.rs" "mcp_check_fails_required_missing_stdio_command" [];
    uf "cli/src/doctor.rs" "mcp_check_skips_host_path_checks_for_remote_stdio" [];
    uf "cli/src/doctor.rs" "mcp_check_validates_remote_stdio_cwd" [];
    uf "cli/src/doctor.rs" "read_probe_file_rejects_unreadable_file" [(Tempfile_new, "tempfile::NamedTempFile::new"); (Write_file, "std::fs"); (Set_mode, "0o000"); (Set_permissions, "std::fs:permissions"); (Set_mode, "0o600"); (Set_permissions, "std::fs:permissions")];
    uf "cli/src/doctor.rs" "executable_path_exists_rejects_non_executable_file" [(Tempfile_new, "tempfile::NamedTempFile::new"); (Write_file, "std::fs"); (Set_mode, "0o600"); (Set_permissions, "std::fs:permissions"); (Set_mode, "0o700"); (Set_permissions, "std::fs:permissions")];
    uf "cli/src/doctor.rs" "should_enable_color_respects_terminal_inputs" [];
    uf "cli/src/doctor.rs" "terminal_check_dumb_requires_interactive_stream" [];
    uf "cli/src/doctor.rs" "terminal_check_warns_for_narrow_terminal" [];
    uf "cli/src/doctor.rs" "terminal_check_warns_for_declared_narrow_terminal" [];
    uf "cli/src/doctor.rs" "terminal_check_warns_for_non_utf8_locale" [];
    uf "cli/src/doctor.rs" "terminal_check_prioritizes_unreadable_terminfo_over_warnings" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "missing-terminfo")];
    uf "cli/src/doctor.rs" "terminal_check_reports_remote_indicators_as_present_only" [];
    uf "cli/src/doctor.rs" "terminal_check_includes_windows_console_details" [];
    uf "cli/src/doctor.rs" "terminal_check_allows_missing_tmux_details" [];
    uf "cli/src/doctor.rs" "color_output_summary_reports_disabled_reasons" [];
    uf "cli/src/exec_args_tests.rs" "exec_help_documents_cyber_access_program" [];
    uf "cli/src/exec_server_args_tests.rs" "exec_server_help_documents_remote_options" [];
    uf "cli/src/login.rs" "config_server_device_code_prompt_shows_verification_url_and_code" [];
    uf "cli/src/login.rs" "logout_config_server_rejects_an_in_progress_first_login" [(Tempdir_new, "tempdir"); (Join_segment, "requirements.toml"); (Write_file, "std::fs")];
    uf "cli/src/login.rs" "logout_config_server_respects_local_network_policy" [(Tempdir_new, "tempdir"); (Join_segment, "requirements.toml"); (Write_file, "std::fs")];
    uf "cli/src/login.rs" "clears_existing_auth_before_login" [(Tempdir_new, "tempdir")];
    uf "cli/src/login.rs" "formats_long_key" [];
    uf "cli/src/login.rs" "short_key_returns_stars" [];
    uf "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_principal_workspace_and_email" [];
    uf "cli/src/login_status_tests.rs" "workload_identity_status_shows_chatgpt_identity_without_email" [];
    uf "cli/src/login_status_tests.rs" "workload_identity_status_shows_api_service_account_and_project" [];
    uf "cli/src/login_storage_tests.rs" "login_default_filter_records_sanitized_storage_fallback" [(Tempdir_new, "tempdir"); (Join_segment, "secrets"); (Join_segment, "codex_auth.age"); (Create_dir_all, "std::fs"); (Join_segment, "login.log"); (File_create, "std::fs"); (Read_to_string, "std::fs"); (Read_bytes, "std::fs")];
    uf "cli/src/login_storage_tests.rs" "login_storage_error_displays_context_and_cause" [(Tempdir_new, "tempdir"); (Join_segment, "secrets"); (Join_segment, "codex_auth.age"); (Create_dir_all, "std::fs"); (Read_bytes, "std::fs")];
    uf "cli/src/main.rs" "interactive_tui_future_stays_bounded" [];
    uf "cli/src/main.rs" "windows_update_command_resolution_ignores_relative_path_entries" [(Current_dir_read, "std::env::current_dir"); (Tempdir_new, "tempfile::tempdir_in"); (Tempdir_new, "tempfile::tempdir"); (Write_file, "std::fs"); (Join_dynamic, "command"); (Write_file, "std::fs"); (Join_dynamic, "command"); (Join_dynamic, "command"); (Tempfile_new, "tempfile::Builder::tempfile_in")];
    uf "cli/src/main.rs" "updater_http_client_factory_honors_respect_system_proxy" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/main.rs" "updater_http_client_factory_propagates_config_errors" [];
    uf "cli/src/main.rs" "updater_http_client_factory_enforces_application_requirements" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "requirements.toml"); (Write_file, "std::fs")];
    uf "cli/src/main.rs" "profile_loader_overrides_use_explicit_codex_home" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/main.rs" "profile_v2_is_rejected_for_config_management_subcommands" [];
    uf "cli/src/main.rs" "profile_v2_is_allowed_for_runtime_subcommands" [];
    uf "cli/src/main.rs" "import_remains_an_interactive_prompt" [];
    uf "cli/src/main.rs" "profile_v2_rejects_non_plain_names_at_parse_time" [];
    uf "cli/src/main.rs" "worktree_flag_supports_interactive_exec_and_explicit_fork_positions" [];
    uf "cli/src/main.rs" "worktree_flag_rejects_unsupported_session_and_management_commands" [];
    uf "cli/src/main.rs" "exec_resume_last_accepts_prompt_positional" [];
    uf "cli/src/main.rs" "exec_resume_accepts_output_flags_after_subcommand" [(Pathbuf_from, "/tmp/resume-output.md"); (Pathbuf_from, "/tmp/schema.json")];
    uf "cli/src/main.rs" "dangerous_bypass_conflicts_with_approval_policy" [];
    uf "cli/src/main.rs" "approve_for_me_configures_interactive_mode" [];
    uf "cli/src/main.rs" "approve_for_me_help_explains_interactive_scope_and_hides_alias" [];
    uf "cli/src/main.rs" "approve_for_me_defaults_propagate_from_root_to_exec" [];
    uf "cli/src/main.rs" "later_exec_sandbox_partially_overrides_approve_for_me" [];
    uf "cli/src/main.rs" "later_approve_for_me_overrides_root_exec_sandbox" [];
    uf "cli/src/main.rs" "later_resume_approval_policy_partially_overrides_approve_for_me" [];
    uf "cli/src/main.rs" "approve_for_me_preserves_root_permissions_for_later_sessions" [];
    uf "cli/src/main.rs" "approve_for_me_conflicts_with_explicit_interactive_permissions" [];
    uf "cli/src/main.rs" "debug_prompt_input_parses_prompt_and_images" [(Pathbuf_from, "/tmp/a.png"); (Pathbuf_from, "/tmp/b.png")];
    uf "cli/src/main.rs" "debug_models_parses_bundled_flag" [];
    uf "cli/src/main.rs" "responses_subcommand_is_not_registered" [];
    uf "cli/src/main.rs" "queue_help_lists_supported_options" [];
    uf "cli/src/main.rs" "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route" [];
    uf "cli/src/main.rs" "plugin_marketplace_help_uses_plugin_namespace" [];
    uf "cli/src/main.rs" "plugin_marketplace_add_parses_under_plugin" [];
    uf "cli/src/main.rs" "plugin_marketplace_upgrade_parses_under_plugin" [];
    uf "cli/src/main.rs" "plugin_add_parses_under_plugin" [];
    uf "cli/src/main.rs" "plugin_list_parses_under_plugin" [];
    uf "cli/src/main.rs" "plugin_remove_parses_under_plugin" [];
    uf "cli/src/main.rs" "update_parses_as_update_subcommand" [];
    uf "cli/src/main.rs" "archive_merges_scoped_tui_flags" [(Path_new, "/archive")];
    uf "cli/src/main.rs" "delete_force_requires_uuid" [];
    uf "cli/src/main.rs" "sandbox_runs_launcher_executable" [];
    uf "cli/src/main.rs" "sandbox_uninstall_respects_command_separator" [];
    uf "cli/src/main.rs" "sandbox_parses_permission_profile" [];
    uf "cli/src/main.rs" "sandbox_parses_legacy_permissions_profile_alias" [];
    uf "cli/src/main.rs" "sandbox_help_only_shows_singular_permission_profile" [];
    uf "cli/src/main.rs" "sandbox_parses_permissions_profile_short_alias" [];
    uf "cli/src/main.rs" "sandbox_parses_config_profile" [];
    uf "cli/src/main.rs" "sandbox_rejects_explicit_profile_controls_without_profile" [];
    uf "cli/src/main.rs" "plugin_marketplace_remove_parses_under_plugin" [];
    uf "cli/src/main.rs" "marketplace_no_longer_parses_at_top_level" [];
    uf "cli/src/main.rs" "format_exit_messages_skips_zero_usage" [];
    uf "cli/src/main.rs" "format_exit_messages_preserves_auth_env_through_tui_runner" [];
    uf "cli/src/main.rs" "format_exit_messages_includes_session_id_without_resume_hint" [];
    uf "cli/src/main.rs" "format_exit_messages_includes_session_id_for_fatal_exit_without_resume_hint" [];
    uf "cli/src/main.rs" "format_exit_messages_includes_resume_hint_for_fatal_exit" [];
    uf "cli/src/main.rs" "format_exit_messages_includes_resume_hint_without_color" [];
    uf "cli/src/main.rs" "format_exit_messages_applies_color_when_enabled" [];
    uf "cli/src/main.rs" "format_exit_messages_names_picker_item_when_thread_has_name" [];
    uf "cli/src/main.rs" "format_exit_messages_colors_commands_and_thread_name" [];
    uf "cli/src/main.rs" "resume_model_flag_applies_when_no_root_flags" [];
    uf "cli/src/main.rs" "resume_and_fork_preserve_no_daemon" [];
    uf "cli/src/main.rs" "resume_and_fork_preserve_no_alt_screen" [];
    uf "cli/src/main.rs" "resume_picker_logic_none_and_not_last" [];
    uf "cli/src/main.rs" "resume_picker_logic_last" [];
    uf "cli/src/main.rs" "resume_last_accepts_prompt_positional" [];
    uf "cli/src/main.rs" "resume_last_rejects_explicit_session_and_prompt" [];
    uf "cli/src/main.rs" "resume_picker_logic_with_session_id" [];
    uf "cli/src/main.rs" "resume_with_session_id_accepts_prompt_positional" [];
    uf "cli/src/main.rs" "resume_all_flag_sets_show_all" [];
    uf "cli/src/main.rs" "resume_include_non_interactive_flag_sets_source_filter_override" [];
    uf "cli/src/main.rs" "resume_merges_option_flags" [(Path_new, "/tmp"); (Path_new, "/tmp/a.png"); (Path_new, "/tmp/b.png")];
    uf "cli/src/main.rs" "resume_merges_dangerously_bypass_flag" [];
    uf "cli/src/main.rs" "resume_merges_bypass_hook_trust_flag" [];
    uf "cli/src/main.rs" "fork_picker_logic_none_and_not_last" [];
    uf "cli/src/main.rs" "fork_picker_logic_last" [];
    uf "cli/src/main.rs" "fork_last_accepts_prompt_positional" [];
    uf "cli/src/main.rs" "fork_last_rejects_explicit_session_and_prompt" [];
    uf "cli/src/main.rs" "fork_picker_logic_with_session_id" [];
    uf "cli/src/main.rs" "fork_with_session_id_accepts_prompt_positional" [];
    uf "cli/src/main.rs" "fork_all_flag_sets_show_all" [];
    uf "cli/src/main.rs" "app_server_analytics_default_disabled_without_flag" [];
    uf "cli/src/main.rs" "app_server_remote_control_startup_flag_enables_remote_control" [];
    uf "cli/src/main.rs" "app_server_analytics_default_enabled_with_flag" [];
    uf "cli/src/main.rs" "strict_config_parses_for_supported_commands" [];
    uf "cli/src/main.rs" "exec_server_forward_parses_shared_remote_options" [];
    uf "cli/src/main.rs" "exec_server_forward_requires_registration_and_destination" [];
    uf "cli/src/main.rs" "root_strict_config_is_supported_for_exec_server" [];
    uf "cli/src/main.rs" "root_strict_config_is_rejected_for_unsupported_subcommands" [];
    uf "cli/src/main.rs" "app_server_subcommands_reject_strict_config" [];
    uf "cli/src/main.rs" "reject_remote_flag_for_remote_control" [];
    uf "cli/src/main.rs" "remote_control_pair_parses" [];
    uf "cli/src/main.rs" "remote_flag_parses_for_interactive_root" [];
    uf "cli/src/main.rs" "remote_auth_token_env_flag_parses_for_interactive_root" [];
    uf "cli/src/main.rs" "remote_flag_parses_for_resume_subcommand" [];
    uf "cli/src/main.rs" "agents_subcommand_accepts_remote_session_options" [(Path_new, "/workspace")];
    uf "cli/src/main.rs" "reject_remote_mode_for_non_interactive_subcommands" [];
    uf "cli/src/main.rs" "reject_remote_auth_token_env_for_non_interactive_subcommands" [];
    uf "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema" [(Pathbuf_from, "/tmp/out")];
    uf "cli/src/main.rs" "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport" [];
    uf "cli/src/main.rs" "app_server_rejects_invalid_code_mode_host_urls" [];
    uf "cli/src/main.rs" "app_server_listen_websocket_url_parses" [];
    uf "cli/src/main.rs" "app_server_listen_stdio_url_parses" [];
    uf "cli/src/main.rs" "app_server_stdio_flag_parses" [];
    uf "cli/src/main.rs" "app_server_stdio_flag_conflicts_with_listen" [];
    uf "cli/src/main.rs" "app_server_listen_unix_socket_url_parses" [];
    uf "cli/src/main.rs" "app_server_listen_unix_socket_path_parses" [];
    uf "cli/src/main.rs" "app_server_listen_off_parses" [];
    uf "cli/src/main.rs" "app_server_listen_invalid_url_fails_to_parse" [];
    uf "cli/src/main.rs" "app_server_proxy_subcommand_parses" [];
    uf "cli/src/main.rs" "app_server_daemon_subcommands_parse" [];
    uf "cli/src/main.rs" "app_server_proxy_sock_path_parses" [];
    uf "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_proxy" [];
    uf "cli/src/main.rs" "reject_remote_auth_token_env_for_app_server_version" [];
    uf "cli/src/main.rs" "app_server_capability_token_flags_parse" [(Pathbuf_from, "/tmp/codex-token")];
    uf "cli/src/main.rs" "app_server_signed_bearer_flags_parse" [(Pathbuf_from, "/tmp/codex-secret")];
    uf "cli/src/main.rs" "app_server_rejects_removed_insecure_non_loopback_flag" [];
    uf "cli/src/main.rs" "features_enable_parses_feature_name" [];
    uf "cli/src/main.rs" "features_disable_parses_feature_name" [];
    uf "cli/src/main.rs" "feature_toggles_known_features_generate_overrides" [];
    uf "cli/src/main.rs" "feature_toggles_accept_legacy_linux_sandbox_flag" [];
    uf "cli/src/main.rs" "feature_toggles_accept_removed_image_detail_original_flag" [];
    uf "cli/src/main.rs" "feature_toggles_accept_removed_enable_fanout_flag" [];
    uf "cli/src/main.rs" "feature_toggles_accept_removed_item_ids_flag" [];
    uf "cli/src/main.rs" "feature_toggles_unknown_feature_errors" [];
    uf "cli/src/main.rs" "strict_config_with_unknown_enable_errors" [];
    uf "cli/src/main.rs" "strict_config_with_unknown_disable_errors" [];
    uf "cli/src/main.rs" "strict_config_with_compound_enable_errors" [];
    uf "cli/src/marketplace_cmd.rs" "sparse_paths_parse_before_or_after_source" [];
    uf "cli/src/marketplace_cmd.rs" "upgrade_subcommand_parses_optional_marketplace_name" [];
    uf "cli/src/marketplace_cmd.rs" "remove_subcommand_parses_marketplace_name" [];
    uf "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_is_redacted_in_parsed_command_debug" [];
    uf "cli/src/mcp_cmd_tests.rs" "oauth_client_secret_requires_url_and_client_id_without_disclosure" [];
    uf "cli/src/mcp_cmd_tests.rs" "unrelated_edits_leave_admin_helper_grants_in_system_config" [(Join_segment, "system.toml"); (Join_segment, "header helper"); (Write_file, "std::fs"); (Join_segment, "config.toml"); (Write_file, "std::fs"); (Read_to_string, "std::fs")];
    uf "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_denies_initial_oauth_discovery_before_connect" [(Read_to_string, "std::fs"); (Join_segment, "config.toml")];
    uf "cli/src/mcp_cmd_tests.rs" "application_network_mcp_add_discovers_when_policy_is_disabled" [];
    uf "cli/src/mcp_cmd_tests.rs" "application_network_mcp_login_denies_even_an_allowed_mcp_server" [];
    uf "cli/src/mcp_cmd_tests.rs" "application_network_loader_denies_unlisted_destination_before_connect" [];
    uf "cli/src/mcp_cmd_tests.rs" "application_network_loader_allows_listed_https_destination_to_connect" [];
    uf "cli/src/mcp_cmd_tests.rs" "application_network_loader_rejects_malformed_managed_policy" [];
    uf "cli/src/mcp_login_tests.rs" "callback_line_accepts_crlf_and_eof_after_input" [];
    uf "cli/src/mcp_login_tests.rs" "callback_line_is_bounded_and_does_not_expose_input_in_errors" [];
    uf "cli/src/plugin_cmd_tests.rs" "plugin_list_treats_broken_pipe_as_success" [];
    uf "cli/src/plugin_cmd_tests.rs" "plugin_list_preserves_other_output_errors" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_human_start_messages_use_server_name" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_human_lines_include_foreground_stop_hint_only" [];
    uf "cli/src/remote_control_cmd.rs" "daemon_app_server_human_lines_include_path_and_version" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_json_output_marks_foreground_or_daemon" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_daemon_json_rejects_unstartable_status" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_labels_the_manual_code" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_pairing_json_output_preserves_pairing_artifacts" [];
    uf "cli/src/remote_control_cmd.rs" "remote_control_pairing_human_output_requires_manual_code" [];
    uf "cli/src/remote_control_cmd.rs" "foreground_wait_aborts_app_server_on_stop_signal" [];
    uf "cli/src/remote_control_cmd.rs" "foreground_start_wait_stops_before_ready" [];
    uf "cli/src/remote_control_cmd.rs" "foreground_start_wait_reports_app_server_exit_before_ready" [];
    uf "cli/src/sandbox_setup.rs" "parses_managed_user_identity" [(Path_new, "C:\\Users\\alice\\.codex")];
    uf "cli/src/sandbox_setup.rs" "requires_explicit_user_identity" [];
    uf "cli/src/sandbox_setup.rs" "requires_codex_home_for_managed_user" [];
    uf "cli/src/sandbox_setup.rs" "parses_setup_from_sandbox_command_args" [];
    uf "cli/src/sandbox_setup.rs" "ignores_non_setup_sandbox_command_args" [];
    uf "cli/src/wsl_paths.rs" "win_to_wsl_basic" [];
    uf "cli/src/wsl_paths.rs" "normalize_is_noop_on_unix_paths" [];
    uf "cli/src/bin/logs_client.rs" "log_level_threshold_includes_more_severe_levels" [];
    uf "cli/src/bin/logs_client.rs" "log_level_rejects_aliases_and_unknown_values" [];
    uf "cli/src/bin/logs_client.rs" "log_level_accepts_canonical_values_case_insensitively" [];
    uf "cli/src/bin/logs_client.rs" "direct_db_skips_codex_home_config" [(Tempdir_new, "tempfile::tempdir"); (Write_file, "std::fs"); (Join_segment, "config.toml"); (Tempdir_new, "tempfile::tempdir"); (Join_segment, "logs_2.sqlite")];
    uf "cli/src/bin/logs_client.rs" "direct_db_preserves_non_utf8_path" [(Tempdir_new, "tempfile::tempdir"); (Pathbuf_from, "ident:OsString::from_vec")];
    uf "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_fetches_managed_profile_only_when_local_policy_allows_backend" [(Tempdir_new, "TempDir::new"); (Write_file, "std::fs"); (Join_segment, "config.toml"); (Join_segment, "requirements.toml"); (Write_file, "std::fs"); (Read_bytes, "std::fs"); (Join_segment, "cloud-config-bundle-cache.json")];
    uf "cli/src/debug_sandbox/cloud_config_tests.rs" "sandbox_state_skips_cloud_bootstrap" [];
    uf "cli/src/debug_sandbox/pid_tracker.rs" "pid_is_alive_detects_current_process" [];
    uf "cli/src/debug_sandbox/pid_tracker.rs" "list_child_pids_includes_spawned_child" [];
    uf "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_spawned_children" [];
    uf "cli/src/debug_sandbox/pid_tracker.rs" "pid_tracker_collects_bash_subshell_descendants" [];
    uf "cli/src/desktop_app/mac.rs" "finds_chatgpt_app_with_codex_bundle_identifier" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "ChatGPT.app")];
    uf "cli/src/desktop_app/mac.rs" "ignores_classic_chatgpt_app" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "ChatGPT.app"); (Join_segment, "Codex.app")];
    uf "cli/src/desktop_app/mac.rs" "rejects_unsigned_app_with_codex_bundle_identifier" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "Codex.app")];
    uf "cli/src/desktop_app/mac.rs" "rejects_valid_signature_without_openai_signing_identity" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "Codex.app"); (Join_segment, "Contents"); (Join_segment, "MacOS/Codex"); (Create_dir_all, "fs"); (Path_new, "/usr/bin/true"); (Write_file, "fs"); (Join_segment, "Info.plist")];
    uf "cli/src/desktop_app/mac.rs" "refuses_to_launch_unsigned_existing_codex_app" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "Codex.app")];
    uf "cli/src/desktop_app/mac.rs" "parses_mount_point_from_tab_separated_hdiutil_output" [];
    uf "cli/src/desktop_app/mac.rs" "parses_mount_point_with_spaces" [];
    uf "cli/src/desktop_app/mac.rs" "codex_new_thread_url_encodes_workspace_path" [(Path_new, "/tmp/codex workspace/#1")];
    uf "cli/src/desktop_app/windows.rs" "display_workspace_path_removes_windows_extended_prefix" [(Path_new, "\\\\?\\C:\\Users\\fcoury\\code\\codex")];
    uf "cli/src/desktop_app/windows.rs" "display_workspace_path_preserves_unc_prefix" [(Path_new, "\\\\?\\UNC\\server\\share\\codex")];
    uf "cli/src/desktop_app/windows.rs" "display_workspace_path_leaves_regular_paths_unchanged" [(Path_new, "C:\\Users\\fcoury\\code\\codex")];
    uf "cli/src/desktop_app/windows.rs" "codex_new_thread_url_encodes_windows_workspace_path" [];
    uf "cli/src/desktop_app/windows.rs" "codex_new_thread_url_preserves_verbatim_workspace_path" [];
    uf "cli/src/doctor/auth_tests.rs" "auth_check_reports_authenticated_workload_identity_without_stored_credentials" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/background.rs" "not_running_background_server_stays_ok_without_version" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/background.rs" "running_background_server_reports_app_server_version" [];
    uf "cli/src/doctor/background.rs" "failed_version_probe_reports_unavailable" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/background.rs" "configured_updates_and_missing_updater_record_are_visible" [(Tempdir_new, "tempfile::tempdir"); (Join_dynamic, "STATE_DIR_NAME"); (Create_dir, "std::fs"); (Write_file, "std::fs"); (Join_dynamic, "SETTINGS_FILE_NAME")];
    uf "cli/src/doctor/background.rs" "invalid_settings_are_not_reported_as_effective" [(Tempdir_new, "tempfile::tempdir"); (Join_dynamic, "SETTINGS_FILE_NAME"); (Write_file, "std::fs")];
    uf "cli/src/doctor/desktop_tests.rs" "current_desktop_session_reports_the_latest_local_handshake" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/desktop_tests.rs" "failed_handshake_does_not_expose_sensitive_log_fields" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/desktop_tests.rs" "handshake_failure_in_the_middle_of_a_log_segment_is_detected" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/desktop_tests.rs" "stopped_desktop_does_not_report_a_failure" [(Tempdir_new, "tempfile::tempdir")];
    uf "cli/src/doctor/disk_tests.rs" "disk_capacity_is_reported_without_loaded_configuration" [(Path_new, ".")];
    uf "cli/src/doctor/disk_tests.rs" "disk_capacity_thresholds_produce_complete_diagnostics" [(Path_new, "."); (Path_new, ".")];
    uf "cli/src/doctor/disk_tests.rs" "disk_measurement_errors_produce_complete_warning_diagnostics" [(Path_new, "."); (Path_new, ".")];
    uf "cli/src/doctor/disk_tests.rs" "nonexistent_relative_codex_home_uses_current_directory_capacity" [(Path_new, "doctor-nonexistent-relative-home/nested"); (Path_new, "."); (Current_dir_read, "std::env::current_dir"); (Path_new, ".")];
    uf "cli/src/doctor/filesystem_paths_tests.rs" "deduplicates_literal_paths_without_expanding_globs_or_special_paths" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "private-policy-path"); (Join_dynamic, "suffix")];
    uf "cli/src/doctor/filesystem_paths_tests.rs" "attributes_paths_inherited_through_managed_profiles_to_their_config_layer" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "unavailable"); (Join_segment, "config.toml"); (Write_file, "std::fs"); (Join_segment, "requirements.toml"); (Write_file, "std::fs"); (Join_segment, ".git"); (Join_segment, "subtree"); (Join_segment, "overridden")];
    uf "cli/src/doctor/filesystem_paths_tests.rs" "returns_when_a_probe_process_does_not_exit" [];
    uf "cli/src/doctor/filesystem_paths_tests.rs" "blocked_probe_fixture" [];
    uf "cli/src/doctor/filesystem_paths_tests.rs" "attributes_home_relative_subtree_paths_to_their_config_layer" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "config.toml"); (Write_file, "std::fs"); (Home_directory, "AbsolutePathBufGuard::home_directory"); (Join_segment, "doctor-provenance")];
    uf "cli/src/doctor/filesystem_paths_tests.rs" "excludes_scoped_origins_replaced_by_a_scalar_grant" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "cache.v1"); (Write_file, "std::fs"); (Join_segment, "config.toml")];
    uf "cli/src/doctor/git.rs" "warns_when_git_repo_has_no_git_executable" [(Pathbuf_from, "/repo")];
    uf "cli/src/doctor/git.rs" "reports_git_candidates_and_repo_metadata" [(Pathbuf_from, "/usr/bin/git"); (Pathbuf_from, "/usr/bin/git"); (Pathbuf_from, "/opt/bin/git"); (Pathbuf_from, "/repo")];
    uf "cli/src/doctor/network_tests.rs" "provider_reachability_rejects_proxy_authentication_challenges" [];
    uf "cli/src/doctor/output.rs" "render_human_report_includes_details_by_default_without_color" [];
    uf "cli/src/doctor/output.rs" "render_human_report_snapshot_covers_environment_rows" [];
    uf "cli/src/doctor/output.rs" "render_human_report_supports_summary_output_without_color" [];
    uf "cli/src/doctor/output.rs" "render_human_report_includes_threads_row_in_environment" [];
    uf "cli/src/doctor/output.rs" "render_human_report_includes_memories_db_in_state_health_summary" [];
    uf "cli/src/doctor/output.rs" "render_human_report_supports_ascii_output" [];
    uf "cli/src/doctor/output.rs" "render_human_report_includes_redacted_details" [];
    uf "cli/src/doctor/output.rs" "render_human_report_explains_terminal_warning_issue" [];
    uf "cli/src/doctor/output.rs" "render_human_report_promotes_notes_without_changing_statuses" [];
    uf "cli/src/doctor/output.rs" "render_human_report_expands_feature_flags_with_all" [];
    uf "cli/src/doctor/output.rs" "detail_value_colors_inline_statuses_and_low_signal_values" [];
    uf "cli/src/doctor/output.rs" "update_note_emphasizes_available_version_and_dims_context" [];
    uf "cli/src/doctor/output.rs" "redact_detail_distinguishes_database_paths_from_field_labels" [];
    uf "cli/src/doctor/output.rs" "redact_detail_sanitizes_urls" [];
    uf "cli/src/doctor/output.rs" "redact_detail_sanitizes_secret_url_path_segments" [];
    uf "cli/src/doctor/output.rs" "redact_detail_preserves_env_var_names" [];
    uf "cli/src/doctor/output.rs" "redact_detail_preserves_missing_env_diagnostics" [];
    uf "cli/src/doctor/output.rs" "missing_env_diagnostics_in_json_and_text" [];
    uf "cli/src/doctor/output.rs" "redact_detail_preserves_secret_presence_booleans" [];
    uf "cli/src/doctor/output.rs" "render_human_report_can_emit_color" [];
    uf "cli/src/doctor/output.rs" "copyable_items_use_check_status" [];
    uf "cli/src/doctor/progress.rs" "progress_is_quiet_for_json" [];
    uf "cli/src/doctor/progress.rs" "progress_is_quiet_for_non_tty" [];
    uf "cli/src/doctor/progress.rs" "progress_is_quiet_for_dumb_terminal" [];
    uf "cli/src/doctor/progress.rs" "progress_is_shown_for_human_tty_output" [];
    uf "cli/src/doctor/sandbox_tests.rs" "reports_missing_linux_sandbox_helper" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "missing-linux-helper")];
    uf "cli/src/doctor/sandbox_tests.rs" "reports_refresh_failure_after_setup_completed" [(Tempdir_new, "tempfile::tempdir"); (Join_dynamic, "path"); (Create_dir_all, "std::fs"); (Write_file, "std::fs"); (Write_file, "std::fs"); (Join_segment, "config.toml")];
    uf "cli/src/doctor/sandbox_tests.rs" "rejects_oversized_setup_failure_reports" [(Tempdir_new, "tempfile::tempdir"); (Write_file, "std::fs"); (Join_segment, "config.toml")];
    uf "cli/src/doctor/sandbox_tests.rs" "reports_malformed_setup_failure_reports" [(Tempdir_new, "tempfile::tempdir"); (Create_dir_all, "std::fs"); (Write_file, "std::fs"); (Write_file, "std::fs"); (Join_segment, "config.toml")];
    uf "cli/src/doctor/security_tests.rs" "no_endpoint_products_require_no_remediation" [];
    uf "cli/src/doctor/security_tests.rs" "unavailable_endpoint_inspection_does_not_require_remediation" [];
    uf "cli/src/doctor/security_tests.rs" "each_endpoint_product_requires_vendor_specific_app_exclusions" [];
    uf "cli/src/doctor/security_tests.rs" "multiple_endpoint_products_each_get_distinct_guidance" [];
    uf "cli/src/doctor/security_tests.rs" "endpoint_product_guidance_preserves_structured_json_contract" [];
    uf "cli/src/doctor/security_tests.rs" "detected_products_preserve_partial_inspection_visibility" [];
    uf "cli/src/doctor/system.rs" "system_check_reports_os_language_locale_editor_and_pager_env" [];
    uf "cli/src/doctor/system.rs" "system_check_handles_missing_os_language" [];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ok_when_rollouts_match_db" [];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_warns_for_missing_stale_and_mismatched_rows" [(Join_segment, "sessions/2025/01/02/rollout-2025-01-02T12-00-00-00000000-0000-0000-0000-000000000003.jsonl"); (Path_new, "ident:missing_sample")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_metadata_id_when_filename_and_db_disagree" [(Read_to_string, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_invalid_utf8_after_session_metadata" [(Read_bytes, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_matches_compressed_rollouts_to_canonical_db_paths" [];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_prefers_plain_rollout_over_compressed_sibling" [];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_uses_compressed_metadata_id_and_legacy_filename_fallback" [(Read_to_string, "std::fs"); (Write_file, "std::fs"); (Join_dynamic, "format:sessions/2025/01/02/rollout-2025-01-02T11-00-00-{legacy_id}.jsonl"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_reports_corrupt_compressed_rollout_without_stale_row" [(Write_file, "std::fs"); (Remove_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_inventory_check_ignores_compression_temp_files" [(Join_segment, "sessions/2025/01/02/rollout-2025-01-02T10-00-00-00000000-0000-0000-0000-000000000001.jsonl.zst.compress.1.0.tmp"); (Create_dir_all, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_falls_back_for_legacy_non_meta_record" [(Tempdir_new, "TempDir::new"); (Join_dynamic, "format:rollout-2025-01-02T10-00-00-{thread_id}.jsonl"); (Join_segment, "rollout-not-a-valid-name.jsonl"); (Write_file, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_after_pre_header_record" [(Read_to_string, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_uses_metadata_at_header_line_limit" [(Read_to_string, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_stops_after_legacy_header_line_limit" [(Tempdir_new, "TempDir::new"); (Join_dynamic, "format:rollout-2025-01-02T10-00-00-{thread_id}.jsonl"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "thread_id_from_rollout_rejects_unusable_headers" [(Tempdir_new, "TempDir::new"); (Join_segment, "rollout-2025-01-02T10-00-00-00000000-0000-0000-0000-000000000001.jsonl"); (Join_segment, "rollout-2025-01-02T10-00-01-00000000-0000-0000-0000-000000000002.jsonl"); (Join_segment, "rollout-2025-01-02T10-00-02-00000000-0000-0000-0000-000000000003.jsonl"); (Join_segment, "rollout-2025-01-02T10-00-03-00000000-0000-0000-0000-000000000004.jsonl"); (Join_segment, "rollout-2025-01-02T10-00-04-00000000-0000-0000-0000-000000000005.jsonl"); (Write_file, "std::fs"); (Write_file, "std::fs"); (Write_file, "std::fs"); (Write_file, "std::fs")];
    uf "cli/src/doctor/thread_inventory.rs" "source_category_coarsens_structured_sources" [];
    uf "cli/src/doctor/thread_inventory.rs" "count_summary_caps_distinct_values" [];
    uf "cli/src/doctor/title.rs" "terminal_title_reports_default_items_and_git_project_name" [(Pathbuf_from, "/repo/subdir"); (Pathbuf_from, "/repo")];
    uf "cli/src/doctor/title.rs" "terminal_title_reports_disabled_configuration" [(Pathbuf_from, "/workspace")];
    uf "cli/src/doctor/title.rs" "terminal_title_reports_project_config_fallback" [(Pathbuf_from, "/workspace/project/subdir"); (Pathbuf_from, "/workspace/project")];
    uf "cli/src/doctor/title.rs" "terminal_title_accepts_configured_items" [(Pathbuf_from, "/workspace/project")];
    uf "cli/src/doctor/title.rs" "terminal_title_omits_project_when_project_item_is_not_selected" [(Pathbuf_from, "/workspace/project"); (Pathbuf_from, "/workspace/project")];
    uf "cli/src/doctor/title.rs" "terminal_title_warns_for_invalid_configured_items" [(Pathbuf_from, "/workspace/project"); (Pathbuf_from, "/workspace/project")];
    uf "cli/src/doctor/title.rs" "terminal_title_warns_when_all_configured_items_are_invalid" [(Pathbuf_from, "/workspace/project")];
    uf "cli/src/doctor/title.rs" "terminal_title_project_value_uses_tui_truncation_shape" [(Pathbuf_from, "/workspace/abcdefghijklmnopqrstuvwxyz"); (Pathbuf_from, "/workspace/abcdefghijklmnopqrstuvwxyz")];
    uf "cli/src/doctor/updates.rs" "version_http_probe_decodes_json_and_rejects_invalid_responses" [];
    uf "cli/src/doctor/updates.rs" "macos_update_probe_uses_the_persisted_production_appcast_feed" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "Library/Application Support/com.openai.codex"); (Create_dir_all, "std::fs"); (Write_file, "std::fs"); (Join_segment, "production-appcast-bootstrap.json")];
    uf "cli/src/doctor/updates.rs" "macos_staged_updates_require_a_newer_matching_extracted_bundle" [(Tempdir_new, "tempfile::tempdir"); (Create_dir, "std::fs"); (Join_dynamic, "format:unrelated-{index}"); (Join_dynamic, "name"); (Join_segment, "extracted/ChatGPT.app"); (Tempdir_new, "tempfile::tempdir"); (Join_segment, "ChatGPT.app"); (Symlink_create, "std::os::unix::fs"); (Join_segment, "ChatGPT.app")];
    uf "cli/src/doctor/updates.rs" "windows_store_updates_compare_all_four_production_build_components" [];
    uf "cli/src/doctor/updates.rs" "is_newer_compares_plain_semver" [];
    uf "cli/src/doctor/updates.rs" "update_action_labels_install_contexts" [];
    uf "cli/src/doctor/windows_dev_drive_tests.rs" "the_windows_system_volume_is_not_a_dev_drive" [(Env_read, "SystemRoot")];
    uf "cli/src/doctor/desktop/macos_security_tests.rs" "only_matching_enforced_apple_security_events_are_failures" [];
    uf "cli/src/doctor/desktop/macos_security_tests.rs" "gatekeeper_failures_require_actionable_security_evidence" [];
    uf "cli/src/doctor/desktop/macos_security_tests.rs" "exhaustion_and_unavailable_history_have_actionable_warnings" [];
    uf "cli/src/doctor/desktop/windows_security_tests.rs" "an_unavailable_reader_is_not_reported_as_clean" [];
    uf "cli/src/doctor/desktop/windows_security_tests.rs" "every_source_distinguishes_audits_from_blocks" [];
    uf "cli/src/doctor/desktop/windows_security_tests.rs" "defender_distinguishes_detection_and_remediation" [];
    uf "cli/src/doctor/desktop/windows_security_tests.rs" "only_trusted_codex_executables_are_reported" [];
    uf "cli/src/doctor/desktop/windows_security_tests.rs" "evidence_is_bounded_redacted_and_correctly_classified" [];
    uf "exec/src/cli_tests.rs" "cloud_exec_rejects_unsupported_options_before_starting_a_thread" [];
    uf "exec/src/cli_tests.rs" "cloud_exec_keeps_explicit_effort_out_of_config_overrides" [];
    uf "exec/src/cli_tests.rs" "resume_parses_prompt_after_global_flags" [];
    uf "exec/src/cli_tests.rs" "resume_accepts_output_flags_after_subcommand" [(Pathbuf_from, "/tmp/resume-output.md"); (Pathbuf_from, "/tmp/schema.json")];
    uf "exec/src/cli_tests.rs" "fork_parses_prompt_after_global_flags" [];
    uf "exec/src/cli_tests.rs" "parses_config_isolation_flags" [];
    uf "exec/src/cli_tests.rs" "approve_for_me_flag_applies_to_resume_when_passed_at_exec_root" [];
    uf "exec/src/cli_tests.rs" "approve_for_me_flag_conflicts_with_other_sandbox_modes" [];
    uf "exec/src/cli_tests.rs" "worktree_flag_is_accepted_after_fork_subcommand" [];
    uf "exec/src/cli_tests.rs" "worktree_flag_is_accepted_before_fork_subcommand" [];
    uf "exec/src/cli_tests.rs" "prompt_options_require_a_local_exec_prompt_resume_or_fork" [];
    uf "exec/src/cli_tests.rs" "reviewer_option_rejects_the_auto_review_preset" [];
    uf "exec/src/cli_tests.rs" "subagent_preference_follows_the_last_flag_on_local_prompts" [];
    uf "exec/src/cli_tests.rs" "subagent_flags_require_a_fresh_local_exec_prompt" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "mcp_progress_prints_changed_messages_for_active_calls" [(Env_read, "const:CHILD"); (Env_set, "const:CHILD")];
    uf "exec/src/event_processor_with_human_output_tests.rs" "turn_diff_notifications_render_only_changes" [(Env_read, "const:CHILD"); (Env_set, "const:CHILD")];
    uf "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_both_streams_are_terminals" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stdout_is_not_terminal" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "prints_final_stdout_message_when_stderr_is_not_terminal" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_stdout_message_when_missing" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "prints_final_tty_message_when_not_yet_rendered" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "suppresses_final_tty_message_when_already_rendered" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_prefers_summary_when_raw_reasoning_is_hidden" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "reasoning_text_uses_raw_content_when_enabled" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "summarizes_disabled_permission_profile_as_danger_full_access" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "summarizes_external_permission_profile" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_workspace_write_permission_profile" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "summarizes_managed_read_only_permission_profile" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "config_summary_entries_include_only_writable_workspace_roots" [(Tempdir_new, "tempfile::tempdir"); (Tempdir_new, "tempfile::tempdir"); (Tempdir_new, "tempfile::tempdir"); (Tempdir_new, "tempfile::tempdir")];
    uf "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_uses_latest_agent_message" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "final_message_from_turn_items_falls_back_to_latest_plan" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_recovers_final_message_from_turn_items" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_overwrites_stale_final_message_from_turn_items" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "turn_completed_preserves_streamed_final_message_when_turn_items_are_empty" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "turn_failed_clears_stale_final_message" [];
    uf "exec/src/event_processor_with_human_output_tests.rs" "turn_interrupted_clears_stale_final_message" [];
    uf "exec/src/event_processor_with_jsonl_output_tests.rs" "failed_turn_does_not_overwrite_output_last_message_file" [(Tempdir_new, "tempdir"); (Join_segment, "last-message.txt"); (Write_file, "std::fs"); (Read_to_string, "std::fs")];
    uf "exec/src/event_processor_with_jsonl_output_tests.rs" "runtime_warning_emits_a_non_fatal_error_item" [];
    uf "exec/src/event_processor_with_jsonl_output_tests.rs" "raw_events_fill_gaps_without_duplicating_typed_items" [];
    uf "exec/src/event_processor_with_jsonl_output_tests.rs" "mcp_tool_call_result_preserves_meta_in_jsonl_event" [];
    uf "exec/src/lib_tests.rs" "exec_default_stderr_filter_suppresses_otel_self_diagnostics" [];
    uf "exec/src/lib_tests.rs" "exec_root_span_can_be_parented_from_trace_context" [];
    uf "exec/src/lib_tests.rs" "builds_uncommitted_review_request" [];
    uf "exec/src/lib_tests.rs" "builds_commit_review_request_with_title" [];
    uf "exec/src/lib_tests.rs" "builds_custom_review_request_trims_prompt" [];
    uf "exec/src/lib_tests.rs" "decode_prompt_bytes_strips_utf8_bom" [];
    uf "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16le_bom" [];
    uf "exec/src/lib_tests.rs" "decode_prompt_bytes_decodes_utf16be_bom" [];
    uf "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32le_bom" [];
    uf "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_utf32be_bom" [];
    uf "exec/src/lib_tests.rs" "decode_prompt_bytes_rejects_invalid_utf8" [];
    uf "exec/src/lib_tests.rs" "prompt_with_stdin_context_wraps_stdin_block" [];
    uf "exec/src/lib_tests.rs" "prompt_with_stdin_context_preserves_trailing_newline" [];
    uf "exec/src/lib_tests.rs" "lagged_event_warning_message_is_explicit" [];
    uf "exec/src/lib_tests.rs" "goal_updates_take_effect_in_turn_completion_order" [];
    uf "exec/src/lib_tests.rs" "mcp_progress_is_filtered_to_the_primary_turn" [];
    uf "exec/src/lib_tests.rs" "runtime_warnings_are_filtered_to_the_primary_thread" [];
    uf "exec/src/lib_tests.rs" "cloud_exec_emits_only_the_first_start_for_the_admitted_turn" [];
    uf "exec/src/lib_tests.rs" "resume_lookup_model_providers_filters_only_last_lookup" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "turn_items_for_thread_returns_matching_turn_items" [];
    uf "exec/src/lib_tests.rs" "should_backfill_turn_completed_items_backfills_persisted_summaries_only" [];
    uf "exec/src/lib_tests.rs" "canceled_mcp_server_elicitation_response_uses_cancel_action" [];
    uf "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_review_policy_is_manual_only" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "thread_start_params_include_review_policy_when_auto_review_is_enabled" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "thread_resume_params_only_include_explicit_approval_overrides" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "named_and_legacy_permissions_preserve_managed_fallbacks" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir"); (Join_segment, "config.toml"); (Write_file, "std::fs"); (Join_segment, "requirements.toml"); (Write_file, "std::fs"); (Write_file, "std::fs")];
    uf "exec/src/lib_tests.rs" "thread_start_params_match_history_to_persistence" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "thread_lifecycle_params_preserve_hook_trust_bypass" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "active_profile_selection_uses_profile_id_only" [];
    uf "exec/src/lib_tests.rs" "thread_lifecycle_params_include_legacy_sandbox_when_no_active_profile" [(Tempdir_new, "tempdir"); (Tempdir_new, "tempdir")];
    uf "exec/src/lib_tests.rs" "session_configured_from_thread_response_uses_live_permissions_and_review_policy" [];
    uf "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_thread_source" [];
    uf "exec/src/lib_tests.rs" "session_configured_from_thread_response_preserves_parent_thread_id" [];
    uf "exec/src/main_tests.rs" "top_cli_parses_resume_prompt_after_config_flag" [];
    uf "exec/src/main_tests.rs" "rejects_unknown_root_override_even_with_resume_overrides" [];
    uf "exec/src/remote_tests.rs" "cloud_exec_only_replaces_output_after_recovering_the_completed_turn" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "last-message"); (Write_file, "std::fs"); (Read_to_string, "std::fs")];
    uf "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_lock_error" [(Tempdir_new, "tempfile::tempdir"); (Create_dir, "fs"); (Join_dynamic, "name"); (Read_dir, "fs"); (Create_dir, "fs"); (Join_dynamic, "LOCK_FILENAME"); (File_create, "fs"); (Join_dynamic, "LOCK_FILENAME"); (Write_file, "fs"); (Join_segment, "helper"); (Read_dir, "fs")];
    uf "arg0/src/janitor_tests.rs" "janitor_keeps_cleaning_after_a_removal_error" [(Tempdir_new, "tempfile::tempdir"); (Create_dir, "fs"); (Join_segment, "one"); (Create_dir, "fs"); (Join_segment, "two"); (Read_dir, "fs"); (File_create, "fs"); (Join_dynamic, "LOCK_FILENAME"); (File_create, "fs"); (Join_dynamic, "LOCK_FILENAME"); (Join_segment, "helper.bat"); (File_open_options, "fs::File::options:create_new"); (Is_file_probe, "pos:helper"); (Exists_probe, "neg:stale")];
    uf "arg0/src/janitor_tests.rs" "janitor_skips_dirs_with_open_lock_before_the_owner_locks_it" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "initializing"); (Create_dir, "fs"); (File_create, "fs"); (Join_dynamic, "LOCK_FILENAME"); (Is_dir_probe, "pos:dir"); (Exists_probe, "neg:dir")];
    uf "arg0/src/lib.rs" "windows_batch_alias_preserves_unicode_executable_paths" [(Tempdir_new, "TempDir::new"); (Join_segment, "用户"); (Join_segment, ".codex"); (Join_segment, "tmp"); (Join_segment, "arg0"); (Join_segment, "bin"); (Create_dir_all, "fs"); (Create_dir_all, "fs"); (Env_read, "SystemRoot"); (Pathbuf_from, "ident:system_root"); (Join_segment, "System32"); (Join_segment, "cmd.exe"); (Join_segment, "cmd.exe"); (Join_segment, "apply_patch.bat"); (Write_file, "fs")];
    uf "arg0/src/lib.rs" "windows_batch_alias_preserves_cross_volume_executable_paths" [(Path_new, "D:\\Tools\\codex.exe"); (Path_new, "C:\\Users\\person\\.codex\\tmp\\arg0")];
    uf "arg0/src/lib.rs" "linux_sandbox_exe_path_prefers_codex_linux_sandbox_alias" [(Tempdir_new, "TempDir::new"); (Join_segment, "codex-linux-sandbox"); (Pathbuf_from, "/usr/bin/codex"); (Pathbuf_from, "/usr/bin/codex")];
    uf "arg0/src/lib.rs" "path_env_can_prepend_package_path_before_arg0_alias_dir" [];
    uf "arg0/src/lib.rs" "temporary_codex_home_warning_explains_how_to_fix_path" [(Path_new, "/system-temp/codex"); (Path_new, "/system-temp")];
    uf "arg0/src/lib.rs" "package_path_survives_arg0_alias_setup_failure" [];
    uf "arg0/src/lib.rs" "run_main_with_arg0_guard_keeps_aliases_alive_until_main_returns" [(Tempdir_new, "TempDir::new"); (Join_segment, "codex-helper-alias"); (Write_file, "fs"); (Pathbuf_from, "/usr/bin/codex"); (Pathbuf_from, "/usr/bin/codex"); (Exists_probe, "pos:alias_path"); (Exists_probe, "pos:alias_path"); (Exists_probe, "neg:temp_path")];
    uf "arg0/src/lib.rs" "helper_cleanup_is_isolated_from_other_platforms_and_legacy_clients" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "tmp"); (Join_dynamic, "format:arg0-{}"); (Join_dynamic, "format:arg0-{foreign_os}"); (Join_segment, "arg0"); (Join_segment, "codex-arg0-existing"); (Create_dir_all, "fs"); (Write_file, "fs"); (Join_segment, "helper"); (Join_segment, "codex-arg0-existing"); (Exists_probe, "neg:chain:own_root"); (Read_bytes, "fs"); (Join_segment, "codex-arg0-existing/helper"); (Join_dynamic, "if-cfg:apply_patch.bat/apply_patch"); (Is_file_probe, "pos:helper"); (Read_bytes, "fs"); (Join_segment, "codex-arg0-existing/helper")];
    uf "arg0/src/lib.rs" "janitor_skips_dirs_without_lock_file" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "no-lock"); (Create_dir, "fs"); (Exists_probe, "pos:dir")];
    uf "arg0/src/lib.rs" "janitor_skips_dirs_with_held_lock" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "locked"); (Create_dir, "fs"); (Exists_probe, "pos:dir")];
    uf "arg0/src/lib.rs" "janitor_removes_dirs_with_unlocked_lock" [(Tempdir_new, "tempfile::tempdir"); (Join_segment, "stale"); (Create_dir, "fs"); (Read_dir, "fs")];
  ]

let all_entries =
  List.concat_map (fun c -> c.uf_entries) unit_fixture_cases

let kind_count kind =
  List.length (List.filter (fun (k, _) -> k = kind) all_entries)

let kind_cases kind =
  List.length
    (List.filter
       (fun c -> List.exists (fun (k, _) -> k = kind) c.uf_entries)
       unit_fixture_cases)

let detail_count kind detail =
  List.length
    (List.filter (fun (k, d) -> k = kind && d = detail) all_entries)

let area_entries prefix =
  List.fold_left
    (fun acc c ->
      if String.starts_with ~prefix c.uf_file then
        acc + List.length c.uf_entries
      else acc)
    0 unit_fixture_cases

let area_cases_with prefix =
  List.length
    (List.filter
       (fun c ->
         String.starts_with ~prefix c.uf_file && c.uf_entries <> [])
       unit_fixture_cases)

let cases_with kinds =
  List.length
    (List.filter
       (fun c ->
         List.for_all
           (fun kind ->
             List.exists (fun (k, _) -> k = kind) c.uf_entries)
           kinds)
       unit_fixture_cases)

let has_prefix prefix s = String.starts_with ~prefix s

let unit_fixture_goldens_check () =
  let key file name = file ^ "\x00" ^ name in
  let row_keys =
    List.sort String.compare
      (List.map (fun c -> key c.uf_file c.uf_name) unit_fixture_cases)
  in
  let registry_keys =
    List.sort String.compare
      (List.map
         (fun c ->
           key
             c.Codex_cli_unit_assertion_surface.ua_file
             c.Codex_cli_unit_assertion_surface.ua_name)
         Codex_cli_unit_assertion_registry.all_assertion_cases)
  in
  [
    ("447 unit fixture rows, set equals assertion registry",
     List.length unit_fixture_cases = 447 && row_keys = registry_keys);
    ("458 fixture entries in 120 cases, max 38",
     List.length all_entries = 458
     && List.length
          (List.filter (fun c -> c.uf_entries <> []) unit_fixture_cases)
        = 120
     && List.fold_left
          (fun acc c -> max acc (List.length c.uf_entries))
          0 unit_fixture_cases
        = 38);
    ("per-area splits cli 327/94 exec 39/14 arg0 92/12",
     area_entries "cli/" = 327 && area_cases_with "cli/" = 94
     && area_entries "exec/" = 39 && area_cases_with "exec/" = 14
     && area_entries "arg0/" = 92 && area_cases_with "arg0/" = 12);
    ("93 tempdir-new, 3 tempfile-new",
     kind_count Tempdir_new = 93 && kind_cases Tempdir_new = 74
     && detail_count Tempdir_new "tempfile::tempdir" = 50
     && detail_count Tempdir_new "tempdir" = 22
     && detail_count Tempdir_new "TempDir::new" = 20
     && detail_count Tempdir_new "tempfile::tempdir_in" = 1
     && kind_count Tempfile_new = 3
     && detail_count Tempfile_new "tempfile::NamedTempFile::new" = 2
     && detail_count Tempfile_new "tempfile::Builder::tempfile_in" = 1);
    ("118 join segments, 23 dynamic joins",
     kind_count Join_segment = 118 && kind_cases Join_segment = 48
     && detail_count Join_segment "config.toml" = 12
     && detail_count Join_segment "requirements.toml" = 6
     && kind_count Join_dynamic = 23 && kind_cases Join_dynamic = 14
     && detail_count Join_dynamic "LOCK_FILENAME" = 5
     && detail_count Join_dynamic "command" = 3
     && List.length
          (List.filter
             (fun (k, d) -> k = Join_dynamic && has_prefix "format:" d)
             all_entries)
        = 6
     && List.length
          (List.filter
             (fun (k, d) -> k = Join_dynamic && has_prefix "if-cfg:" d)
             all_entries)
        = 1);
    ("61 write-file, 3 write-executable, tempdir overlap",
     kind_count Write_file = 61 && kind_cases Write_file = 38
     && detail_count Write_file "std::fs" = 56
     && detail_count Write_file "fs" = 5
     && kind_count Write_executable = 3
     && cases_with [ Tempdir_new; Write_file ] = 28);
    ("11 create-dir, 13 create-dir-all, 2 remove, 2 symlink",
     kind_count Create_dir = 11 && kind_cases Create_dir = 9
     && kind_count Create_dir_all = 13
     && kind_cases Create_dir_all = 11
     && kind_count Remove_file = 2 && kind_count Symlink_create = 2
     && detail_count Symlink_create "std::os::unix::fs" = 2
     && kind_count File_create = 5 && kind_count File_open_options = 1);
    ("4 set-mode feeding 5 set-permissions",
     kind_count Set_mode = 4 && kind_cases Set_mode = 2
     && detail_count Set_mode "0o600" = 2
     && kind_count Set_permissions = 5
     && kind_cases Set_permissions = 3
     && detail_count Set_permissions "from_mode:0o700" = 1
     && detail_count Set_permissions "std::fs:permissions" = 4);
    ("11 read-to-string, 6 read-bytes, 4 read-dir",
     kind_count Read_to_string = 11
     && detail_count Read_to_string "std::fs" = 11
     && kind_count Read_bytes = 6 && kind_cases Read_bytes = 5
     && kind_count Read_dir = 4 && kind_cases Read_dir = 3
     && detail_count Read_dir "fs" = 4);
    ("8 exists probes split neg/pos, is-file/is-dir asserted",
     kind_count Exists_probe = 8 && kind_cases Exists_probe = 6
     && List.length
          (List.filter
             (fun (k, d) -> k = Exists_probe && has_prefix "neg:" d)
             all_entries)
        = 4
     && List.length
          (List.filter
             (fun (k, d) -> k = Exists_probe && has_prefix "pos:" d)
             all_entries)
        = 4
     && kind_count Is_file_probe = 2
     && detail_count Is_file_probe "pos:helper" = 2
     && kind_count Is_dir_probe = 1
     && kind_count Canonicalize_path = 1);
    ("36 pathbuf-from, 26 path-new",
     kind_count Pathbuf_from = 36 && kind_cases Pathbuf_from = 21
     && detail_count Pathbuf_from "/workspace/project" = 7
     && kind_count Path_new = 26 && kind_cases Path_new = 18
     && detail_count Path_new "." = 7
     && List.length
          (List.filter
             (fun (k, d) ->
               (k = Pathbuf_from || k = Path_new)
               && has_prefix "ident:" d)
             all_entries)
        = 4);
    ("env only via builders and reads, keys not values",
     kind_count Env_read = 5 && kind_cases Env_read = 5
     && detail_count Env_read "const:CHILD" = 3
     && detail_count Env_read "SystemRoot" = 2
     && kind_count Env_set = 8 && kind_cases Env_set = 3
     && detail_count Env_set "CODEX_HOME" = 2
     && detail_count Env_set "const:CHILD" = 3
     && kind_count Env_remove = 1 && kind_count Env_clear = 1);
    ("current-dir read 2 set 1, home-directory 1",
     kind_count Current_dir_read = 2
     && kind_count Current_dir_set = 1
     && detail_count Current_dir_set "project.path()" = 1
     && kind_count Home_directory = 1);
    ("detail shapes bounded per kind",
     List.for_all
       (fun (k, d) ->
         d <> "" && String.length d <= 111
         && String.for_all (fun ch -> ch >= ' ' && ch <> '\x7f') d
         &&
         match k with
         | Env_clear -> d = "env_clear"
         | Current_dir_read -> d = "std::env::current_dir"
         | Set_mode -> has_prefix "0o" d
         | Exists_probe | Is_file_probe | Is_dir_probe ->
             has_prefix "neg:" d || has_prefix "pos:" d
         | Write_file | Create_dir | Create_dir_all | Remove_file
         | Read_to_string | Read_bytes | Read_dir | File_create ->
             d = "fs" || d = "std::fs"
         | _ -> true)
       all_entries);
  ]
