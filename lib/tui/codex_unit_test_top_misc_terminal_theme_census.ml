(* Unit-test surface, tui support round 7 line F census
   (2026-12-27).  Top-level misc / keymap-adjacent
   terminal / theme-adjacent cluster on the round-6
   integrated base (registered 4,922, residual 2,485 of
   7,407): terminal_hyperlinks 18 + debug_config 14 +
   tooltips 14 + update_versions 11 + additional_dirs 6
   + branch_summary 6 + git_action_directives 6 +
   exec_command 4 + external_editor 3 + npm_registry 3
   = 85 gross, all net new (every name checked against
   all prior codex_unit_test_*census*.ml and COVERAGE.md
   first: 0 already registered; keymap/terminal/theme
   subdirectories were already fully registered in
   earlier rounds, so this line takes the remaining
   top-level terminal/tooltip/misc surface).  Lion
   four-way: Pure_semantic = A 56, Mock_io = B 19
   (config-layer rendering, fake git/gh runner, env/fs
   editor harness, trusted-file fs checks),
   Snapshot_golden = D 9 (buffer/debug-config/tooltip/
   directive snapshots; format frozen, state/wording
   pinned, never auto-accepted), Platform_blocked = C 1
   (cfg(windows) device/pipe hyperlink arm, skip-counted,
   never fake-cleared).  Dual caliber, never mixed: A+B
   semantic pins 75 versus D snapshot entries 9; gross
   85, net 84 after the blocked arm.  Census alone does
   not reduce the residual; executable pins live in
   codex_unit_test_top_misc_terminal_theme_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/terminal_hyperlinks.rs";
    "src/debug_config.rs";
    "src/tooltips.rs";
    "src/update_versions.rs";
    "src/additional_dirs.rs";
    "src/branch_summary.rs";
    "src/git_action_directives.rs";
    "src/exec_command.rs";
    "src/external_editor.rs";
    "src/npm_registry.rs";
  ]

let entries =
  [
    ("src/terminal_hyperlinks.rs", 1267, "terminal_links_exclude_devices_and_pipes", Platform_blocked);
    ("src/terminal_hyperlinks.rs", 1275, "local_file_links_keep_drive_like_posix_directories_distinct", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1288, "only_web_destinations_receive_osc8", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1302, "discovers_punctuated_web_url_columns", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1318, "hyperlink_columns_follow_a_long_prefix_without_wrapping", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1337, "preserves_balanced_parentheses_in_bare_web_urls", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1353, "decorates_a_contiguous_web_link_with_one_osc8_pair", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1375, "wrapping_maps_repeated_link_labels_by_source_position", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1394, "wrapping_maps_multiple_links_across_indented_unicode_lines", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1442, "buffer_hyperlinks_follow_word_wrapping", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1469, "buffer_hyperlinks_follow_scrolled_wrapped_rows", Snapshot_golden);
    ("src/terminal_hyperlinks.rs", 1516, "buffer_hyperlinks_follow_wrapped_wide_glyphs", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1544, "buffer_hyperlinks_follow_wrapped_halfwidth_dakuten", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1572, "forced_width_hyperlinks_render_wide_and_halfwidth_cells_snapshot", Snapshot_golden);
    ("src/terminal_hyperlinks.rs", 1607, "buffer_hyperlinks_preserve_visible_cell_width_for_ratatui_diff", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1644, "matching_hyperlinks_preserve_visible_cell_width_for_ratatui_diff", Pure_semantic);
    ("src/terminal_hyperlinks.rs", 1682, "trusted_file_destination_receives_osc8_without_enabling_plain_file_links", Mock_io);
    ("src/terminal_hyperlinks.rs", 1707, "trusted_workspace_files_require_confined_regular_inert_sources", Mock_io);
    ("src/debug_config.rs", 717, "debug_config_output_lists_agents_fields", Snapshot_golden);
    ("src/debug_config.rs", 778, "debug_config_output_lists_all_layers_including_disabled", Mock_io);
    ("src/debug_config.rs", 819, "debug_config_output_lists_requirement_sources", Snapshot_golden);
    ("src/debug_config.rs", 1099, "debug_config_output_filters_sandbox_modes_blocked_by_deny_read_requirements", Snapshot_golden);
    ("src/debug_config.rs", 1186, "debug_config_output_lists_approvals_reviewer_as_requirement", Mock_io);
    ("src/debug_config.rs", 1209, "debug_config_output_formats_unix_socket_permissions", Mock_io);
    ("src/debug_config.rs", 1244, "debug_config_network_requirement_surfaces", Snapshot_golden);
    ("src/debug_config.rs", 1272, "debug_config_output_lists_session_flag_key_value_pairs", Mock_io);
    ("src/debug_config.rs", 1302, "debug_config_output_shows_legacy_mdm_layer_value", Mock_io);
    ("src/debug_config.rs", 1336, "debug_config_output_shows_enterprise_managed_layer_value", Mock_io);
    ("src/debug_config.rs", 1374, "debug_config_output_normalizes_empty_web_search_mode_list", Mock_io);
    ("src/debug_config.rs", 1423, "debug_config_output_lists_managed_hooks_requirement", Mock_io);
    ("src/debug_config.rs", 1472, "session_all_proxy_url_uses_socks_when_enabled", Pure_semantic);
    ("src/debug_config.rs", 1484, "session_all_proxy_url_uses_http_when_socks_disabled", Pure_semantic);
    ("src/tooltips.rs", 384, "random_tooltip_returns_some_tip_when_available", Pure_semantic);
    ("src/tooltips.rs", 390, "random_tooltip_is_reproducible_with_seed", Pure_semantic);
    ("src/tooltips.rs", 401, "desktop_app_tips_render_at_narrow_width", Snapshot_golden);
    ("src/tooltips.rs", 418, "desktop_app_tooltip_uses_supported_platform_launcher", Mock_io);
    ("src/tooltips.rs", 440, "linux_desktop_app_tooltip_requires_graphical_native_session", Pure_semantic);
    ("src/tooltips.rs", 466, "plans_use_platform_app_tip", Mock_io);
    ("src/tooltips.rs", 487, "announcement_tip_toml_picks_last_matching", Pure_semantic);
    ("src/tooltips.rs", 530, "announcement_tip_toml_picks_no_match", Pure_semantic);
    ("src/tooltips.rs", 553, "announcement_tip_toml_bad_deserialization", Pure_semantic);
    ("src/tooltips.rs", 567, "announcement_tip_toml_parse_comments", Pure_semantic);
    ("src/tooltips.rs", 595, "announcement_tip_toml_matches_target_plan_type", Pure_semantic);
    ("src/tooltips.rs", 626, "announcement_tip_toml_rejects_unknown_target_plan_type", Pure_semantic);
    ("src/tooltips.rs", 643, "announcement_tip_toml_matches_target_os", Pure_semantic);
    ("src/tooltips.rs", 672, "announcement_tip_toml_rejects_unknown_target_os", Pure_semantic);
    ("src/update_versions.rs", 77, "search_mcp_requires_a_compatible_daemon", Pure_semantic);
    ("src/update_versions.rs", 97, "extracts_version_from_latest_tag", Pure_semantic);
    ("src/update_versions.rs", 105, "latest_tag_without_prefix_is_invalid", Pure_semantic);
    ("src/update_versions.rs", 110, "prerelease_version_is_not_considered_newer", Pure_semantic);
    ("src/update_versions.rs", 116, "plain_semver_comparisons_work", Pure_semantic);
    ("src/update_versions.rs", 124, "source_build_version_is_not_checked", Pure_semantic);
    ("src/update_versions.rs", 130, "whitespace_is_ignored", Pure_semantic);
    ("src/update_versions.rs", 136, "stable_clients_only_warn_for_older_releases", Pure_semantic);
    ("src/update_versions.rs", 162, "prerelease_clients_compare_within_the_same_release_line", Pure_semantic);
    ("src/update_versions.rs", 182, "prerelease_clients_on_other_release_lines_and_local_clients_warn_for_mismatches", Pure_semantic);
    ("src/update_versions.rs", 200, "unknown_or_malformed_versions_do_not_produce_notices", Pure_semantic);
    ("src/additional_dirs.rs", 60, "returns_none_for_workspace_write", Pure_semantic);
    ("src/additional_dirs.rs", 70, "returns_none_for_danger_full_access", Pure_semantic);
    ("src/additional_dirs.rs", 80, "returns_none_for_external_sandbox", Pure_semantic);
    ("src/additional_dirs.rs", 92, "warns_for_read_only", Pure_semantic);
    ("src/additional_dirs.rs", 104, "warns_when_profile_can_write_elsewhere_but_not_cwd", Pure_semantic);
    ("src/additional_dirs.rs", 140, "returns_none_when_no_additional_dirs", Pure_semantic);
    ("src/branch_summary.rs", 536, "branch_diff_stats_prefers_remote_default_ref_over_stale_local_branch", Mock_io);
    ("src/branch_summary.rs", 587, "open_pull_request_uses_current_branch_view_first", Mock_io);
    ("src/branch_summary.rs", 613, "stalled_policy_read_skips_gh_and_commit_fallback", Mock_io);
    ("src/branch_summary.rs", 640, "open_pull_request_falls_back_to_parent_repo_commit_lookup", Mock_io);
    ("src/branch_summary.rs", 699, "status_line_pr_view_parser_requires_open_pr", Pure_semantic);
    ("src/branch_summary.rs", 719, "status_line_pr_fallback_searches_parent_repo_first", Pure_semantic);
    ("src/git_action_directives.rs", 214, "strips_and_parses_git_action_directives", Pure_semantic);
    ("src/git_action_directives.rs", 243, "hides_malformed_directives_without_materializing_rows", Pure_semantic);
    ("src/git_action_directives.rs", 251, "parses_unquoted_git_flags_and_quoted_closing_braces", Snapshot_golden);
    ("src/git_action_directives.rs", 270, "renders_code_comment_directives_as_markdown", Snapshot_golden);
    ("src/git_action_directives.rs", 291, "preserves_non_directive_and_malformed_code_comment_text", Pure_semantic);
    ("src/git_action_directives.rs", 299, "last_created_branch_cwd_uses_the_last_matching_directive", Pure_semantic);
    ("src/exec_command.rs", 57, "test_escape_command", Pure_semantic);
    ("src/exec_command.rs", 64, "test_strip_bash_lc_and_escape", Pure_semantic);
    ("src/exec_command.rs", 87, "split_command_string_round_trips_shell_wrappers", Pure_semantic);
    ("src/exec_command.rs", 102, "split_command_string_preserves_non_roundtrippable_windows_commands", Pure_semantic);
    ("src/external_editor.rs", 271, "resolve_editor_prefers_visual", Mock_io);
    ("src/external_editor.rs", 283, "resolve_editor_errors_when_unset", Mock_io);
    ("src/external_editor.rs", 297, "run_editor_returns_updated_content", Mock_io);
    ("src/npm_registry.rs", 95, "ready_version_requires_latest_dist_tag_and_root_dist", Pure_semantic);
    ("src/npm_registry.rs", 103, "ready_version_rejects_stale_latest_dist_tag", Pure_semantic);
    ("src/npm_registry.rs", 115, "ready_version_rejects_missing_root_dist", Pure_semantic);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let skipped_platform_blocked = count Platform_blocked

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 56
  && count Mock_io = 19
  && count Render_frame = 0
  && count Snapshot_golden = 9
  && count Platform_blocked = 1
  && skipped_platform_blocked = 1
