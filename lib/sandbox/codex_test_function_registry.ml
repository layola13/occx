(* Test-function registry + differential scan extension,
   round 19 (sandbox side). Registration only: nothing here
   runs a test, a differential check, or a platform spawn.
   12h hard rule to 2026-12-24 07:36 CST.

   Every function defined in an upstream sandbox test file
   (linux-sandbox, sandboxing, windows-sandbox-rs,
   windows-sandbox-service, execpolicy, shell-command, arg0,
   bwrap, mxc-sandbox at 52baeae) whose name no earlier
   sandbox module mentions: 639 names in
   91 files, tests and their helpers alike. Each
   entry pins (file, name, execution class) so the
   post-hard-rule differential loop can enumerate exactly
   which upstream expectations still lack a named occx
   counterpart. shell_snapshot_tests.rs is excluded: snapshot
   capture/render/literals stay with the tools track (round
   18). network-proxy test files stay with the network-proxy
   track (OCCX-054/067).

   Also: differential scan extension entries 120-159 (40
   surfaces) for the round-19 modules, continuing the
   round-17 registry (1-79) and round-18 extension (80-119);
   and the managed_tcp_test_bwrap.bzl fixture pin.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): registry shape of
   Codex_differential_goldens + Codex_policy_proxy_test_fixtures,
   classification vocabulary of Codex_sandbox_golden_expectations.
   ococ checked: no sandbox test harness to carry over
   (pty.ml/tool_bash.ml carry opencode semantics, CONTRACT
   section 6), noted here. *)

type test_class =
  | Pure
  | Host_fs
  | Host_bwrap
  | Platform_state

let test_class_name = function
  | Pure -> "pure"
  | Host_fs -> "host-fs"
  | Host_bwrap -> "host-bwrap"
  | Platform_state -> "platform-state"

type test_fn = {
  test_file : string;
  test_name : string;
  test_class : test_class;
}

let tf file name cls =
  { test_file = file; test_name = name; test_class = cls }

(* ---- 1. Unmentioned upstream test-file functions ---- *)

let unmentioned_test_fns =
  [
    (* linux-sandbox/src/bundled_bwrap_tests.rs: 9 *)
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "finds_package_layout_bwrap_from_install_context" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "finds_legacy_standalone_bundled_bwrap_next_to_exe_resources" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "finds_npm_bundled_bwrap_next_to_target_vendor_dir" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "finds_adjacent_dev_bwrap" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "digest_verification_skips_missing_expected_digest" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "digest_verification_accepts_matching_digest" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "digest_verification_rejects_mismatched_digest" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "parses_sha256_hex_digest" Host_fs;
    tf "linux-sandbox/src/bundled_bwrap_tests.rs" "write_executable" Host_fs;
    (* linux-sandbox/src/bwrap_tests.rs: 58 *)
    tf "linux-sandbox/src/bwrap_tests.rs" "default_unreadable_glob_scan_has_no_depth_cap" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "pid_inheritance_and_legacy_proc_modes_read_only" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "pid_inheritance_and_legacy_proc_modes_full_filesystem" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "assert_pid_namespace_args" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_glob_entry" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "default_policy_with_unreadable_glob" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "proc_self_fd_access_follows_masks_and_the_final_proc_mount" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "full_disk_write_full_network_returns_unwrapped_command" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "full_disk_write_proxy_only_keeps_full_filesystem_but_unshares_network" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "full_disk_write_with_unreadable_glob_still_wraps_and_masks_match" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "only_restricted_filesystems_chdir_to_canonical_command_cwd" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "symlinked_writable_roots_bind_real_target_and_remap_carveouts" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "writable_roots_under_symlinked_ancestors_bind_real_target" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "protected_symlinked_directory_subpaths_fail_closed" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "symlinked_writable_roots_nested_symlink_escape_paths_fail_closed" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "registry_protection_precedes_denied_parent_mask" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "missing_read_only_subpath_uses_empty_file_bind_data" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "transient_empty_preserved_file_uses_empty_file_bind_data" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "missing_child_git_under_parent_repo_is_mounted_read_only" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "symlinked_missing_child_git_under_parent_repo_mounts_effective_path_read_only" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "ignores_missing_writable_roots" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "inaccessible_denial_is_only_harmless_outside_the_mounts" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "missing_denials_keep_masks_for_mutable_parents_and_unpinned_ancestors" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "missing_denials_share_one_visible_mask" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "missing_project_root_metadata_carveouts_use_metadata_path_masks" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "missing_user_project_root_subpath_rules_are_still_enforced" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "mounts_dev_before_writable_dev_binds" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "non_utf8_daemon_socket_mask_path_is_rejected" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "read_only_tmp_carveout_keeps_daemon_sockets_masked" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "restricted_read_only_uses_scoped_read_roots_instead_of_erroring" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "restricted_read_only_with_platform_defaults_includes_usr_when_present" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_reapplies_unreadable_carveouts_after_writable_binds" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_reenables_nested_writable_subpaths_after_read_only_parent" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_reenables_writable_subpaths_after_unreadable_parent" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_reenables_writable_files_after_unreadable_parent" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_reenables_nested_writable_roots_after_unreadable_parent" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_masks_root_read_directory_carveouts" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "denial_uses_the_bound_directory_after_a_host_rename" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "split_policy_masks_root_read_file_carveouts" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "bind_count" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "has_bind" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "is_pinned_bind" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "assert_preserved_mount_fds" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "helper_rejects_plans_with_synthetic_metadata_targets" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "helper_launch_rechecks_masked_file_parent_identity" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "helper_launch_rechecks_globs_and_root_identity_before_mounting" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "cancelled_helper_scan_stops_even_without_matches" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_globs_expand_existing_matches_with_configured_depth" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_globs_add_canonical_targets_for_symlink_matches" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_glob_root_metadata_errors_fail_before_scanning" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_glob_traversal_errors_fail_closed" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_globs_skip_absent_and_non_directory_roots" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "unreadable_globs_follow_symlink_roots" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "root_prefix_unreadable_globs_fail_closed_on_linux" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "assert_file_masked" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "assert_empty_file_bound_without_perms" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "assert_empty_directory_mounted_read_only" Host_fs;
    tf "linux-sandbox/src/bwrap_tests.rs" "synthetic_mount_target_paths" Host_fs;
    (* linux-sandbox/src/bwrap_wslg_tests.rs: 5 *)
    tf "linux-sandbox/src/bwrap_wslg_tests.rs" "wslg_mask_follows_filesystem_grants_and_denials" Host_fs;
    tf "linux-sandbox/src/bwrap_wslg_tests.rs" "wslg_mask_is_omitted_when_policy_already_hides_an_ancestor" Host_fs;
    tf "linux-sandbox/src/bwrap_wslg_tests.rs" "unrestricted_filesystem_preserves_wslg_with_or_without_network_isolation" Host_fs;
    tf "linux-sandbox/src/bwrap_wslg_tests.rs" "explicit_wslg_alias_paths_are_rejected" Host_fs;
    tf "linux-sandbox/src/bwrap_wslg_tests.rs" "wslg_masks_remain_when_glob_skips_directory_symlinks" Host_fs;
    (* linux-sandbox/src/credential_file_env_tests.rs: 1 *)
    tf "linux-sandbox/src/credential_file_env_tests.rs" "rejects_mutable_and_reserved_environments_and_reads_from_offset_zero" Host_fs;
    (* linux-sandbox/src/daemon_mounts_tests.rs: 14 *)
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "check_btrfs_mounts" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "btrfs_bind_mount_masks_aliases_for_both_device_numbers" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "device_mismatch_requires_verified_btrfs_mount" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "btrfs_device_mismatch_still_rejects_unsafe_mounts" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "btrfs_device_mismatch_rejects_duplicate_mount_id" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "accepts_only_mounts_that_can_keep_the_directory_masked" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "validates_namespace_mounts_by_device_and_destination" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "unrelated_namespace_mount_does_not_hide_a_socket_alias" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "masks_alias_when_tmp_is_itself_a_bind_mount" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "accepts_private_tmp_filesystem_and_resolves_stacked_mounts" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "rejects_open_mount_that_has_been_covered" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "rejects_mount_hidden_by_an_ancestor_overmount" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "accepts_private_tmp_bind_and_maskable_aliases" Host_fs;
    tf "linux-sandbox/src/daemon_mounts_tests.rs" "masked_wslg_alias_does_not_skip_other_socket_masks" Host_fs;
    (* linux-sandbox/src/exec_util_tests.rs: 2 *)
    tf "linux-sandbox/src/exec_util_tests.rs" "preserved_files_are_made_inheritable" Host_fs;
    tf "linux-sandbox/src/exec_util_tests.rs" "set_cloexec" Host_fs;
    (* linux-sandbox/src/fd_mount_tests.rs: 6 *)
    tf "linux-sandbox/src/fd_mount_tests.rs" "assert_inherited_descriptor_closed" Host_fs;
    tf "linux-sandbox/src/fd_mount_tests.rs" "matching_mount_closes_inherited_descriptor" Host_fs;
    tf "linux-sandbox/src/fd_mount_tests.rs" "mismatched_mount_closes_inherited_descriptor" Host_fs;
    tf "linux-sandbox/src/fd_mount_tests.rs" "symlinked_mount_destination_closes_inherited_descriptor" Host_fs;
    tf "linux-sandbox/src/fd_mount_tests.rs" "malformed_mount_markers_are_rejected" Host_fs;
    tf "linux-sandbox/src/fd_mount_tests.rs" "duplicate_mount_descriptors_are_rejected" Host_fs;
    (* linux-sandbox/src/helper_mounts_tests.rs: 1 *)
    tf "linux-sandbox/src/helper_mounts_tests.rs" "rejects_a_different_bind_source_at_the_expected_mount_point" Host_fs;
    (* linux-sandbox/src/launcher_tests.rs: 7 *)
    tf "linux-sandbox/src/launcher_tests.rs" "prefers_system_bwrap_when_help_lists_argv0" Host_fs;
    tf "linux-sandbox/src/launcher_tests.rs" "prefers_system_bwrap_when_system_bwrap_lacks_argv0" Host_fs;
    tf "linux-sandbox/src/launcher_tests.rs" "ignores_system_bwrap_when_system_bwrap_lacks_perms" Host_fs;
    tf "linux-sandbox/src/launcher_tests.rs" "detects_fd_backed_mount_support_in_system_bwrap_help" Host_fs;
    tf "linux-sandbox/src/launcher_tests.rs" "translates_multiple_fd_mounts_for_legacy_system_bubblewrap" Host_fs;
    tf "linux-sandbox/src/launcher_tests.rs" "rejects_fd_mounts_without_the_trusted_inner_sandbox_stage" Host_fs;
    tf "linux-sandbox/src/launcher_tests.rs" "ignores_system_bwrap_when_system_bwrap_is_missing" Host_fs;
    (* linux-sandbox/src/linux_run_main_tests.rs: 39 *)
    tf "linux-sandbox/src/linux_run_main_tests.rs" "read_only_permission_profile" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "read_only_file_system_policy" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "reports_install_path_changes_only_for_fd_exec_with_system_bwrap" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "detects_proc_mount_failures" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "ignores_unrelated_mount_errors" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "inserts_bwrap_argv0_before_command_separator" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "rewrites_inner_command_path_when_bwrap_lacks_argv0" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "rewrites_bwrap_helper_command_not_nested_user_command_when_current_exe_appears_later" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "inserts_unshare_net_when_network_isolation_requested" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "inserts_unshare_net_when_proxy_only_network_mode_requested" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "masks_wsl_interop_with_full_network_and_restricted_filesystem" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "masks_inherited_procfs_when_wsl_interop_is_masked_without_fresh_proc" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "proxy_only_mode_takes_precedence_over_full_network_policy" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "split_only_filesystem_policy_requires_direct_runtime_enforcement" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "root_write_read_only_carveout_requires_direct_runtime_enforcement" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "managed_proxy_preflight_argv_unshares_network" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "proc_mount_preflight_does_not_bind_the_full_filesystem" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "proc_mount_preflight_preserves_wsl_masks" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "register_synthetic_mount_targets" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "cleanup_synthetic_mount_targets_removes_only_empty_mount_targets" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "synthetic_mount_registry_root_is_unique_to_effective_user" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "cleanup_follows_the_original_parent_and_preserves_replacements" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "stale_directory_plans_cannot_adopt_replacements" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "older_directory_markers_hold_a_lease_without_proving_cleanup_ownership" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "cleanup_synthetic_mount_targets_removes_transient_file_after_concurrent_owner_exits" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "cleanup_synthetic_mount_targets_preserves_real_pre_existing_empty_file" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "bwrap_signal_forwarder_terminates_child_and_keeps_parent_alive" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "run_bwrap_signal_forwarder_test_supervisor" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "managed_proxy_inner_command_includes_route_spec" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "managed_network_policy_alone_enables_proxy_mode" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "malformed_managed_network_policy_is_rejected" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "inner_command_includes_permission_profile_flag" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "non_managed_inner_command_omits_route_spec" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "managed_proxy_inner_command_requires_route_spec" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "resolve_permission_profile_derives_runtime_policies" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "resolve_permission_profile_preserves_direct_runtime_profile" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "resolve_permission_profile_rejects_missing_configuration" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "apply_seccomp_then_exec_with_legacy_landlock_panics" Host_fs;
    tf "linux-sandbox/src/linux_run_main_tests.rs" "valid_inner_stage_modes_do_not_panic" Host_fs;
    (* linux-sandbox/src/managed_tcp_relay_tests.rs: 1 *)
    tf "linux-sandbox/src/managed_tcp_relay_tests.rs" "denied_socks_connect_never_returns_an_upstream" Host_fs;
    (* linux-sandbox/src/managed_tcp_tests.rs: 3 *)
    tf "linux-sandbox/src/managed_tcp_tests.rs" "both_families_retain_the_original_name_and_literal_ips_are_separate" Host_fs;
    tf "linux-sandbox/src/managed_tcp_tests.rs" "capacity_exhaustion_never_reassigns_an_existing_address" Host_fs;
    tf "linux-sandbox/src/managed_tcp_tests.rs" "malformed_and_unsupported_questions_cannot_allocate_an_alias" Host_fs;
    (* linux-sandbox/src/proxy_lifecycle_tests.rs: 2 *)
    tf "linux-sandbox/src/proxy_lifecycle_tests.rs" "transferred_listener_survives_sender_close_and_is_cloexec" Host_fs;
    tf "linux-sandbox/src/proxy_lifecycle_tests.rs" "send_descriptors" Host_fs;
    (* linux-sandbox/src/proxy_routing_tests.rs: 7 *)
    tf "linux-sandbox/src/proxy_routing_tests.rs" "a_reset_on_either_side_releases_the_bridge_permit" Host_fs;
    tf "linux-sandbox/src/proxy_routing_tests.rs" "upload_failure_drains_the_pending_response" Host_fs;
    tf "linux-sandbox/src/proxy_routing_tests.rs" "parses_loopback_proxy_endpoint" Host_fs;
    tf "linux-sandbox/src/proxy_routing_tests.rs" "ignores_non_loopback_proxy_endpoint" Host_fs;
    tf "linux-sandbox/src/proxy_routing_tests.rs" "rewrites_proxy_url_to_local_loopback_port" Host_fs;
    tf "linux-sandbox/src/proxy_routing_tests.rs" "default_proxy_ports_match_expected_schemes" Host_fs;
    tf "linux-sandbox/src/proxy_routing_tests.rs" "proxy_route_spec_serialization_omits_proxy_urls" Host_fs;
    (* linux-sandbox/src/seccomp_tests.rs: 7 *)
    tf "linux-sandbox/src/seccomp_tests.rs" "managed_network_enforces_seccomp_even_for_full_network_policy" Host_fs;
    tf "linux-sandbox/src/seccomp_tests.rs" "full_network_policy_without_managed_network_skips_seccomp" Host_fs;
    tf "linux-sandbox/src/seccomp_tests.rs" "restricted_network_policy_always_installs_seccomp" Host_fs;
    tf "linux-sandbox/src/seccomp_tests.rs" "managed_proxy_routes_use_proxy_routed_seccomp_mode" Host_fs;
    tf "linux-sandbox/src/seccomp_tests.rs" "restricted_network_without_proxy_routing_uses_restricted_mode" Host_fs;
    tf "linux-sandbox/src/seccomp_tests.rs" "full_network_without_managed_proxy_skips_network_seccomp_mode" Host_fs;
    tf "linux-sandbox/src/seccomp_tests.rs" "syscall_result" Host_fs;
    (* linux-sandbox/src/wslg_tests.rs: 2 *)
    tf "linux-sandbox/src/wslg_tests.rs" "mount_identity_distinguishes_roots_on_the_same_device" Host_fs;
    tf "linux-sandbox/src/wslg_tests.rs" "conflicting_stacked_mounts_are_ambiguous" Host_fs;
    (* linux-sandbox/tests/suite/bundled_bwrap.rs: 1 *)
    tf "linux-sandbox/tests/suite/bundled_bwrap.rs" "packaged_bwrap_rejects_tampering" Host_bwrap;
    (* linux-sandbox/tests/suite/bwrap_path.rs: 1 *)
    tf "linux-sandbox/tests/suite/bwrap_path.rs" "bwrap_tempdir" Host_bwrap;
    (* linux-sandbox/tests/suite/daemon_sockets_tests.rs: 1 *)
    tf "linux-sandbox/tests/suite/daemon_sockets_tests.rs" "private_tmp_client" Host_bwrap;
    (* linux-sandbox/tests/suite/denied_files_tests.rs: 1 *)
    tf "linux-sandbox/tests/suite/denied_files_tests.rs" "minimal_reads" Host_bwrap;
    (* linux-sandbox/tests/suite/managed_proxy.rs: 8 *)
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "create_env_from_core_vars" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "should_skip_bwrap_tests_with_env" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "managed_proxy_skip_reason_with_env" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "run_linux_sandbox_direct" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "linux_sandbox_command_with_options" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "linux_sandbox_launcher" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "assert_seccomp_filtered_namespace_reaper" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy.rs" "handoff_client" Host_bwrap;
    (* linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs: 3 *)
    tf "linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs" "managed_command" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs" "host_bridge_tasks" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy_bridge_lifecycle_tests.rs" "observe_bridge_teardown" Host_bwrap;
    (* linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs: 3 *)
    tf "linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs" "source_label" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs" "maybe_reload" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_proxy_unix_sockets_tests.rs" "reload_now" Host_bwrap;
    (* linux-sandbox/tests/suite/managed_tcp.rs: 2 *)
    tf "linux-sandbox/tests/suite/managed_tcp.rs" "transparent_tcp_rejects_incompatible_options_and_untrusted_proxy_ports" Host_bwrap;
    tf "linux-sandbox/tests/suite/managed_tcp.rs" "managed_tcp_native_client_uses_attributed_socks_and_preserves_restrictions" Host_bwrap;
    (* linux-sandbox/tests/suite/sandbox.rs: 45 *)
    tf "linux-sandbox/tests/suite/sandbox.rs" "create_env_from_core_vars" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "run_cmd" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "run_cmd_output" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "run_cmd_result_with_writable_roots" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "run_cmd_result_with_permission_profile" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "run_cmd_result_with_cwd_and_writable_roots" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "run_cmd_result_with_permission_profile_for_cwd" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "expect_denied" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "wsl_windows_executable" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "wsl_baseline_output" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "wsl_interop_cannot_run_windows_program_with_network_access" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "wsl_interop_bind_alias_cannot_run_windows_program" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "wsl_no_proc_masks_inherited_procfs_and_windows_interop" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "wsl_interop_cannot_reenter_distro_as_root_with_network_access" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "test_root_read" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "test_root_write" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "test_dev_null_write" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "bwrap_populates_minimal_dev_nodes" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "bwrap_preserves_writable_dev_shm_bind_mount" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "test_writable_root" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_ignores_missing_writable_roots_under_bwrap" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "relative_tmpdir_stays_bound_to_the_prepared_working_directory" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "test_no_new_privs_is_enabled" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandboxed_command_has_no_effective_or_permitted_capabilities" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_inner_stage_rejects_retained_capabilities" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "test_timeout" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "assert_network_blocked" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_curl" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_wget" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_ping" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_nc" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_metadata_writes_inside_writable_root" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_codex_symlink_replacement_attack" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_reports_codex_symlink_build_failure_without_panicking" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_rejects_symlinked_synthetic_mount_registry" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_keeps_parent_repo_discovery_while_blocking_child_metadata" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_explicit_split_policy_carveouts_under_bwrap" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_starts_with_denied_tmp_without_exposing_registry" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "writable_aliases_preserve_physical_denials_and_reopened_children" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_reenables_writable_subpaths_under_unreadable_parents" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_root_read_carveouts_under_bwrap" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_ssh" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_getent" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "sandbox_blocks_dev_tcp_redirection" Host_bwrap;
    tf "linux-sandbox/tests/suite/sandbox.rs" "pinned_inner_helper_uses_saved_path_only_when_proc_is_hidden" Host_bwrap;
    (* linux-sandbox/tests/suite/wslg_tests.rs: 1 *)
    tf "linux-sandbox/tests/suite/wslg_tests.rs" "wslg_duplicate_view_is_masked_with_and_without_fresh_procfs" Host_bwrap;
    (* sandboxing/src/bwrap_tests.rs: 20 *)
    tf "sandboxing/src/bwrap_tests.rs" "system_bwrap_warning_reports_missing_system_bwrap" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "system_bwrap_warning_reports_user_namespace_failures" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "system_bwrap_warning_skips_unrelated_bwrap_failures" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "system_bwrap_probe_times_out_without_reporting_a_warning" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "system_bwrap_probe_does_not_wait_for_descendants_holding_stderr_open" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "detects_wsl1_proc_version_formats" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "does_not_treat_wsl2_or_native_linux_as_wsl1" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "finds_first_executable_bwrap_in_joined_search_path" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "skips_workspace_local_bwrap_in_joined_search_path" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "root_cwd_does_not_hide_system_bwrap_candidates" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "skips_bwrap_in_writable_roots_outside_command_cwd" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "skips_bwrap_in_symlinked_writable_root" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "skips_writable_bwrap_symlink_to_read_only_target" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "skips_bwrap_through_symlinked_path_directory_into_writable_root" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "full_disk_write_rejects_owned_bwrap_even_when_chmod_read_only" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "read_only_bwrap_carveout_does_not_trust_a_replaceable_parent" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "root_write_preserves_a_read_only_system_installation" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "write_fake_bwrap" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "write_fake_bwrap_in" Pure;
    tf "sandboxing/src/bwrap_tests.rs" "write_named_fake_bwrap_in" Pure;
    (* sandboxing/src/linux_tests.rs: 4 *)
    tf "sandboxing/src/linux_tests.rs" "legacy_landlock_flag_is_included_when_requested" Pure;
    tf "sandboxing/src/linux_tests.rs" "managed_context_takes_precedence_over_legacy_landlock" Pure;
    tf "sandboxing/src/linux_tests.rs" "wsl1_rejects_linux_bubblewrap_path" Pure;
    tf "sandboxing/src/linux_tests.rs" "wsl1_allows_non_bubblewrap_linux_paths" Pure;
    (* sandboxing/src/manager_tests.rs: 33 *)
    tf "sandboxing/src/manager_tests.rs" "danger_full_access_defaults_to_no_sandbox_without_network_requirements" Pure;
    tf "sandboxing/src/manager_tests.rs" "danger_full_access_uses_platform_sandbox_with_network_requirements" Pure;
    tf "sandboxing/src/manager_tests.rs" "restricted_file_system_uses_platform_sandbox_without_managed_network" Pure;
    tf "sandboxing/src/manager_tests.rs" "explicit_mxc_only_overrides_the_windows_sandbox" Pure;
    tf "sandboxing/src/manager_tests.rs" "unsandboxed_transform_preserves_foreign_cwd_and_unrestricted_file_system_policy" Pure;
    tf "sandboxing/src/manager_tests.rs" "symlinked_workspace_reports_seatbelt_preparation_error" Pure;
    tf "sandboxing/src/manager_tests.rs" "transform_additional_permissions_enable_network_for_external_sandbox" Pure;
    tf "sandboxing/src/manager_tests.rs" "transform_additional_permissions_preserves_denied_entries" Pure;
    tf "sandboxing/src/manager_tests.rs" "managed_mitm_ca_bundle_becomes_readable_for_restricted_sandbox" Pure;
    tf "sandboxing/src/manager_tests.rs" "helper_rebinds_temporary_directory_and_workspace_grants" Pure;
    tf "sandboxing/src/manager_tests.rs" "windows_token_filesystem_helper_is_unavailable_on_unix" Pure;
    tf "sandboxing/src/manager_tests.rs" "transform_linux_seccomp_request" Pure;
    tf "sandboxing/src/manager_tests.rs" "transform_linux_seccomp_preserves_helper_path_in_arg0_when_available" Pure;
    tf "sandboxing/src/manager_tests.rs" "transform_linux_seccomp_uses_helper_alias_when_launcher_is_not_helper_path" Pure;
    tf "sandboxing/src/manager_tests.rs" "inherited_terminal_preserves_native_linux_helper_and_uses_its_dispatch_name" Pure;
    tf "sandboxing/src/manager_tests.rs" "native_launch_preserves_borrowed_proxy_credentials" Pure;
    tf "sandboxing/src/manager_tests.rs" "linux_helper_uses_effective_managed_policy" Pure;
    tf "sandboxing/src/manager_tests.rs" "proxy_allowing_all_unix_sockets" Pure;
    tf "sandboxing/src/manager_tests.rs" "source_label" Pure;
    tf "sandboxing/src/manager_tests.rs" "maybe_reload" Pure;
    tf "sandboxing/src/manager_tests.rs" "reload_now" Pure;
    tf "sandboxing/src/manager_tests.rs" "seatbelt_uses_prepared_route_over_live_proxy" Pure;
    tf "sandboxing/src/manager_tests.rs" "check_linux_managed_policy" Pure;
    tf "sandboxing/src/manager_tests.rs" "test_network_proxy" Pure;
    tf "sandboxing/src/manager_tests.rs" "borrowed_proxy_prepares_matching_child_and_sandbox_routes" Pure;
    tf "sandboxing/src/manager_tests.rs" "borrowed_proxy_child" Pure;
    tf "sandboxing/src/manager_tests.rs" "windows_wrapper_preserves_only_setup_environment" Pure;
    tf "sandboxing/src/manager_tests.rs" "wrapper_runtime_selection_uses_the_parent_not_environment_overrides" Pure;
    tf "sandboxing/src/manager_tests.rs" "windows_file_system_wrapper_materializes_inner_helper" Pure;
    tf "sandboxing/src/manager_tests.rs" "restricted_token_uses_only_the_supplied_workspace_roots" Pure;
    tf "sandboxing/src/manager_tests.rs" "restricted_token_preserves_read_only_carveouts_at_a_volume_root" Pure;
    tf "sandboxing/src/manager_tests.rs" "linux_snapshot_environment_cannot_move_a_tmpdir_grant_or_a_home_denial" Pure;
    tf "sandboxing/src/manager_tests.rs" "self_helper_tracks_gate_changes_after_unlink_without_switching_external_launchers" Pure;
    (* sandboxing/src/policy_transforms_tests.rs: 36 *)
    tf "sandboxing/src/policy_transforms_tests.rs" "symlink_dir" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_with_local_cwd" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "full_access_restricted_policy_skips_platform_sandbox_when_network_is_enabled" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "root_write_policy_with_carveouts_still_uses_platform_sandbox" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "full_access_restricted_policy_still_uses_platform_sandbox_for_restricted_network" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "normalize_additional_permissions_preserves_network" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "normalize_additional_permissions_only_checks_convention_with_context" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "normalize_additional_permissions_preserves_symlinked_write_paths" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "normalize_additional_permissions_rejects_glob_read_grants" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "normalize_additional_permissions_preserves_deny_globs" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "normalize_additional_permissions_drops_empty_nested_profiles" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "materialize_additional_permissions_preserves_authority_and_constraints" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "materialize_additional_permissions_ignores_empty_tmpdir_deny" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_preserves_explicit_empty_requested_reads" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_drops_ungranted_nonempty_path_requests" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_drops_explicit_empty_reads_without_grant" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_preserves_parent_relative_project_root_restriction" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_rejects_symbolic_slash_tmp_grants" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_preserves_deny_across_case_variant_grant" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_preserves_denies_for_unresolved_tmpdir" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_preserves_rooted_first_segment_glob_deny" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_preserves_opaque_child_deny" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_accepts_child_path_granted_for_requested_cwd" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_materializes_cwd_grant_for_reuse" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_deduplicates_materialized_grants" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_materializes_cwd_deny_entries" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_drops_deny_entries_without_filesystem_grants" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_rejects_concrete_grants_matched_by_requested_deny_globs" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_materializes_relative_deny_globs_for_reuse" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_drops_broader_cwd_grant_for_requested_child_path" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_uses_granted_bounded_glob_scan_depth" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "intersect_permission_profiles_uses_granted_unbounded_glob_scan_depth" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "merge_file_system_policy_with_additional_permissions_preserves_unreadable_roots" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "merge_file_system_policy_with_additional_permissions_carries_bounded_glob_scan_depth" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "effective_file_system_sandbox_policy_returns_base_policy_without_additional_permissions" Pure;
    tf "sandboxing/src/policy_transforms_tests.rs" "effective_file_system_sandbox_policy_merges_additional_write_roots" Pure;
    (* sandboxing/src/seatbelt_credential_files_tests.rs: 6 *)
    tf "sandboxing/src/seatbelt_credential_files_tests.rs" "credential_file_clonefile_probe" Platform_state;
    tf "sandboxing/src/seatbelt_credential_files_tests.rs" "credential_file_policy_denies_clonefile_of_readable_siblings" Platform_state;
    tf "sandboxing/src/seatbelt_credential_files_tests.rs" "rejects_existing_hardlinks_and_keeps_command_on_error" Platform_state;
    tf "sandboxing/src/seatbelt_credential_files_tests.rs" "rejects_symlink_ancestors_without_changing_the_command" Platform_state;
    tf "sandboxing/src/seatbelt_credential_files_tests.rs" "credential_file_ancestor_retarget_does_not_block_unrelated_reads" Platform_state;
    tf "sandboxing/src/seatbelt_credential_files_tests.rs" "credential_file_denials_preserve_siblings_and_close_inherited_fds" Platform_state;
    (* sandboxing/src/seatbelt_fcntl_tests.rs: 1 *)
    tf "sandboxing/src/seatbelt_fcntl_tests.rs" "fcntl_child" Platform_state;
    (* sandboxing/src/seatbelt_network_tests.rs: 1 *)
    tf "sandboxing/src/seatbelt_network_tests.rs" "external_dns_child" Platform_state;
    (* sandboxing/src/seatbelt_tests.rs: 59 *)
    tf "sandboxing/src/seatbelt_tests.rs" "assert_seatbelt_denied" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_policy_arg" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "restricted_write_policy" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_protected_metadata_name_requirements" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "source_label" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "maybe_reload" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "reload_now" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "base_policy_allows_node_cpu_sysctls" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_allows_semaphore_limit_sysconf" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "base_policy_allows_kmp_registration_shm_read_create_and_unlink" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "filesystem_helper_platform_defaults_do_not_grant_applications_directory" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "process_platform_defaults_allow_scratch_without_granting_it_to_filesystem_helpers" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_routes_network_through_proxy_ports" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "dynamic_network_policy_allows_tls_without_darwin_user_cache_write" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "explicit_unreadable_paths_are_excluded_from_full_disk_read_and_write_access" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "global_literal_basename_denies_survive_directory_moves" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "scoped_or_nonliteral_basename_denies_still_block_directory_moves" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "nested_protected_paths_cannot_be_bypassed_by_renaming_ancestors" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "prepared_managed_network_context_allows_only_its_proxy_ports" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "explicit_unreadable_paths_are_excluded_from_readable_roots" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unreadable_globstar_slash_matches_zero_or_more_directories" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unreadable_globs_use_git_style_component_matching" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unreadable_globs_support_brace_alternation" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "glob_ancestors_close_brace_alternatives_split_by_path_separators" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unreadable_globs_support_backslash_escapes" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unreadable_globs_treat_unclosed_character_classes_as_literals" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unreadable_glob_policy_includes_canonicalized_static_prefix" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "preferences_access_requires_unrestricted_reads" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "restricted_reads_cannot_read_preferences_outside_allowed_roots" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_allows_local_binding_when_explicitly_enabled" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "dynamic_network_policy_preserves_restricted_policy_when_proxy_config_without_ports" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "dynamic_network_policy_blocks_dns_when_local_binding_has_no_proxy_ports" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "dynamic_network_policy_preserves_restricted_policy_for_managed_network_without_proxy_config" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_allowlists_unix_socket_paths" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_allowlists_explicit_unix_socket_paths_without_proxy" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_merges_proxy_and_explicit_unix_socket_paths" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_preserves_full_network_with_explicit_unix_socket_paths" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "unix_socket_policy_non_empty_output_is_newline_terminated" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "normalize_path_for_sandbox_rejects_relative_paths" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_allows_all_unix_sockets_when_enabled" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_full_network_with_proxy_is_still_proxy_only" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_with_read_only_git_and_codex_subpaths" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_rejects_symlinked_writable_root" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_prevents_writable_root_replacement" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_uses_literal_non_directory_writable_roots" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_allows_file_root_replacement_and_deletion" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_file_root_does_not_follow_replacement_symlink" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_protects_file_root_replaced_with_directory" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_does_not_follow_rebound_writable_root_ancestor" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_prevents_writable_directory_root_rename" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_protects_writable_root_created_as_directory" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_protects_aws_in_extra_writable_home" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_protects_case_variants_of_metadata" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "seatbelt_protects_resolved_target_of_symlinked_metadata_directory" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_block_first_time_dot_codex_creation_with_metadata_name_regex" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_with_read_only_git_pointer_file" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "workspace_write_protects_linked_worktree_gitdir_under_tmp" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "create_seatbelt_args_for_cwd_as_git_repo" Platform_state;
    tf "sandboxing/src/seatbelt_tests.rs" "populate_tmpdir" Platform_state;
    (* sandboxing/src/seatbelt_tls_tests.rs: 2 *)
    tf "sandboxing/src/seatbelt_tls_tests.rs" "sandbox_check" Platform_state;
    tf "sandboxing/src/seatbelt_tls_tests.rs" "trust_evaluation_agent_child" Platform_state;
    (* sandboxing/src/terminal_queries_tests.rs: 2 *)
    tf "sandboxing/src/terminal_queries_tests.rs" "driver_backed_terminal_queries_are_answered" Pure;
    tf "sandboxing/src/terminal_queries_tests.rs" "direct_terminal_queries_are_answered" Pure;
    (* sandboxing/src/violation_tests.rs: 5 *)
    tf "sandboxing/src/violation_tests.rs" "make_exec_output" Pure;
    tf "sandboxing/src/violation_tests.rs" "normalizes_backend_keywords_as_policy_denied" Pure;
    tf "sandboxing/src/violation_tests.rs" "classifies_filesystem_violation_from_aggregated_output" Pure;
    tf "sandboxing/src/violation_tests.rs" "extracts_the_path_from_the_first_matching_stream" Pure;
    tf "sandboxing/src/violation_tests.rs" "does_not_classify_non_sandbox_mode" Pure;
    (* windows-sandbox-rs/src/acl_tests.rs: 6 *)
    tf "windows-sandbox-rs/src/acl_tests.rs" "deny_ace_update_failure_is_an_error" Platform_state;
    tf "windows-sandbox-rs/src/acl_tests.rs" "deny_read_root_check_uses_the_open_handle" Platform_state;
    tf "windows-sandbox-rs/src/acl_tests.rs" "existing_deny_ace_is_visible_without_write_dac" Platform_state;
    tf "windows-sandbox-rs/src/acl_tests.rs" "revoking_absent_sid_preserves_child_null_dacl" Platform_state;
    tf "windows-sandbox-rs/src/acl_tests.rs" "acl_snapshot" Platform_state;
    tf "windows-sandbox-rs/src/acl_tests.rs" "noninheriting_read_attributes_preserve_unprotected_child_dacl" Platform_state;
    (* windows-sandbox-rs/src/app_package_tests.rs: 4 *)
    tf "windows-sandbox-rs/src/app_package_tests.rs" "only_exact_opt_in_requests_registered_core" Platform_state;
    tf "windows-sandbox-rs/src/app_package_tests.rs" "runner_receipt_distinguishes_incomplete_setup_from_owner_and_removal" Platform_state;
    tf "windows-sandbox-rs/src/app_package_tests.rs" "package_query_distinguishes_absence_from_failure_and_bounds_allocation" Platform_state;
    tf "windows-sandbox-rs/src/app_package_tests.rs" "package_query_validates_returned_length_termination_and_utf16" Platform_state;
    (* windows-sandbox-rs/src/bin/command_runner/win/input_loop_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/bin/command_runner/win/input_loop_tests.rs" "disconnected_control_pipe_terminates_elevated_helper_and_descendants" Platform_state;
    (* windows-sandbox-rs/src/cmd_script_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/cmd_script_tests.rs" "preserves_quotes_in_the_hash_command" Platform_state;
    (* windows-sandbox-rs/src/deny_read_resolver_access_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/deny_read_resolver_access_tests.rs" "protected_directory_does_not_discard_accessible_deny_matches" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_resolver_access_tests.rs" "assert_accessible_deny_matches" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_resolver_access_tests.rs" "glob_scans_skip_child_directory_links_but_follow_linked_roots" Platform_state;
    (* windows-sandbox-rs/src/deny_read_state_tests.rs: 7 *)
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "load_propagates_io_errors_and_preserves_missing_file_behavior" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "load_waits_for_a_legacy_writer_without_recovering_over_it" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "sync_rebuilds_corrupt_bookkeeping_only_after_successful_apply" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "sync_rejects_linked_state_before_changing_acls" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "store_keeps_file_identity_permissions_and_legacy_writer_compatibility" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "store_times_out_without_modifying_state_held_for_delete" Platform_state;
    tf "windows-sandbox-rs/src/deny_read_state_tests.rs" "recovered_bookkeeping_tracks_repeated_calls_and_a_later_profile_change" Platform_state;
    (* windows-sandbox-rs/src/desktop/ssh_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/desktop/ssh_tests.rs" "only_grants_access_to_the_current_logon_service_desktop" Platform_state;
    tf "windows-sandbox-rs/src/desktop/ssh_tests.rs" "runner_grant_is_additive_and_idempotent" Platform_state;
    (* windows-sandbox-rs/src/desktop_tests.rs: 8 *)
    tf "windows-sandbox-rs/src/desktop_tests.rs" "private_desktop_uses_process_window_station" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "private_desktop_rejects_interactive_and_injected_names" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "opening_missing_private_desktop_does_not_create_or_fall_back" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "shared_desktop_survives_launch_handles_and_concurrent_requests" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "shared_desktop_reuses_only_equivalent_permissions" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "legacy_desktop_reuses_only_equivalent_permissions" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "current_account_name" Platform_state;
    tf "windows-sandbox-rs/src/desktop_tests.rs" "workspace_permissions" Platform_state;
    (* windows-sandbox-rs/src/elevated/runner_metrics_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/elevated/runner_metrics_tests.rs" "command_results_distinguish_timeouts_transport_errors_and_nonzero_exits" Platform_state;
    (* windows-sandbox-rs/src/environment_transport_tests.rs: 7 *)
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "unicode_payload_roundtrips_and_stale_chunks_are_replaced" Platform_state;
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "malformed_transport_is_rejected_and_scrubbed" Platform_state;
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "rejected_payload_preserves_environment" Platform_state;
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "native_environment_ignores_unrelated_non_unicode_and_rejects_invalid_transport" Platform_state;
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "windows_equivalent_names_are_scrubbed_decoded_and_deduplicated" Platform_state;
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "large_payload_survives_windows_process_creation" Platform_state;
    tf "windows-sandbox-rs/src/environment_transport_tests.rs" "environment_child" Platform_state;
    (* windows-sandbox-rs/src/file_write_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/file_write_tests.rs" "replaces_hard_link_without_writing_to_its_target" Platform_state;
    tf "windows-sandbox-rs/src/file_write_tests.rs" "failed_replacement_does_not_truncate_target_or_leave_temporary_file" Platform_state;
    tf "windows-sandbox-rs/src/file_write_tests.rs" "fresh_output_cannot_be_written_or_replaced_while_held" Platform_state;
    (* windows-sandbox-rs/src/helper_materialization/copy_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/helper_materialization/copy_tests.rs" "copy_from_source_if_needed_copies_missing_destination" Platform_state;
    tf "windows-sandbox-rs/src/helper_materialization/copy_tests.rs" "destination_is_fresh_uses_size_and_mtime" Platform_state;
    tf "windows-sandbox-rs/src/helper_materialization/copy_tests.rs" "copy_from_source_if_needed_reuses_fresh_destination" Platform_state;
    (* windows-sandbox-rs/src/identity_integration_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/identity_integration_tests.rs" "only_native_bad_or_expired_passwords_trigger_credential_repair" Platform_state;
    tf "windows-sandbox-rs/src/identity_integration_tests.rs" "credential_setup_repairs_expired_accounts_once_and_reloads_credentials" Platform_state;
    tf "windows-sandbox-rs/src/identity_integration_tests.rs" "credential_setup_reconciles_policy_and_repairs_accounts" Platform_state;
    (* windows-sandbox-rs/src/launch_environment_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/launch_environment_tests.rs" "only_large_payloads_use_environment_transport" Platform_state;
    (* windows-sandbox-rs/src/no_reparse_dir_tests.rs: 9 *)
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "open_for_acl" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "creates_and_opens_plain_directory_leaf" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "opens_drive_root_without_following_filesystem_reparses" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "disk_volume_mapping_excludes_other_devices_and_subpaths" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "rejects_final_directory_junction" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "rejects_ancestor_directory_junction" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "open_existing_does_not_create_missing_directory" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "local_directory_path_accepts_drive_and_verbatim_drive_paths" Platform_state;
    tf "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "local_directory_path_rejects_relative_network_parent_and_stream_paths" Platform_state;
    (* windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs: 6 *)
    tf "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" "authentication_failure_cannot_write_or_replay_the_request" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" "permits_two_response_disconnects_but_not_a_third" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" "accepts_only_response_pipe_disconnect_errors" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" "explicit_replies_never_consume_a_restart" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" "timeout_permission_and_protocol_errors_do_not_consume_a_restart" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client/refresh_retry_tests.rs" "disconnect_after_original_deadline_is_not_retried" Platform_state;
    (* windows-sandbox-rs/src/provisioning_client_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/provisioning_client_tests.rs" "workload_identity_selects_helper_fallback_except_for_registered_core" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client_tests.rs" "workload_identity_child" Platform_state;
    tf "windows-sandbox-rs/src/provisioning_client_tests.rs" "registered_setup_retains_the_transport_cause_for_metrics" Platform_state;
    (* windows-sandbox-rs/src/runtime_ownership_tests.rs: 14 *)
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "ready_runtime" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "readiness_requires_a_receipt_for_the_current_package_version" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "readiness_requires_both_distinct_account_receipts" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "readiness_is_revoked_by_the_retirement_fence" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "admission_accepts_package_family_casing" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "admission_rejects_other_owner_home_and_family" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "returned_owner_cannot_cancel_a_persisted_retirement_fence" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "journal_round_trip_retains_desktop_ownership_and_retirement_fence" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "production_record_without_optional_core_or_desktop_fields_still_loads" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "metadata_root_history_survives_record_round_trip" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "older_runtime_receipts_default_to_no_metadata_roots_or_cleanup_logon" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "legacy_null_cleanup_alias_preserves_the_active_record" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "legacy_non_null_cleanup_journal_cannot_silently_drop_its_fence" Platform_state;
    tf "windows-sandbox-rs/src/runtime_ownership_tests.rs" "interrupted_cleanup_logon_blocks_admission_after_record_reload" Platform_state;
    (* windows-sandbox-rs/src/service_identity_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/service_identity_tests.rs" "service_routing_accepts_package_families" Platform_state;
    tf "windows-sandbox-rs/src/service_identity_tests.rs" "service_routing_rejects_paths_and_malformed_families" Platform_state;
    (* windows-sandbox-rs/src/setup_acl_error_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/setup_acl_error_tests.rs" "records_each_acl_operation_with_its_native_error_chain" Platform_state;
    tf "windows-sandbox-rs/src/setup_acl_error_tests.rs" "log_failure_preserves_acl_failure_and_previous_roots" Platform_state;
    (* windows-sandbox-rs/src/setup_launch_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/setup_launch_tests.rs" "child_retains_directory_pin_until_exit" Platform_state;
    tf "windows-sandbox-rs/src/setup_launch_tests.rs" "missing_executable_returns_spawn_error_without_closing_retained_handles" Platform_state;
    tf "windows-sandbox-rs/src/setup_launch_tests.rs" "retained_handles_child" Platform_state;
    (* windows-sandbox-rs/src/setup_provisioning/acl_tests.rs: 4 *)
    tf "windows-sandbox-rs/src/setup_provisioning/acl_tests.rs" "bin_lock_report_retains_native_open_error" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/acl_tests.rs" "provision_only_locks_plain_directory_via_handle" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/acl_tests.rs" "repeated_registered_setup_keeps_existing_file_permissions" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/acl_tests.rs" "lock_sandbox_dir_blocks_inherited_write_for_runner_files" Platform_state;
    (* windows-sandbox-rs/src/setup_provisioning/firewall_apartment_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/setup_provisioning/firewall_apartment_tests.rs" "firewall_access_preserves_the_services_existing_mta" Platform_state;
    (* windows-sandbox-rs/src/setup_provisioning/registered_tests.rs: 5 *)
    tf "windows-sandbox-rs/src/setup_provisioning/registered_tests.rs" "payload_runtime_wire_normalization_preserves_opt_in" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/registered_tests.rs" "registered_payload_never_creates_or_locks_legacy_bin" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/registered_tests.rs" "unverified_payload_cannot_create_legacy_bin" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/registered_tests.rs" "helper_account_gate_covers_actual_provisioning_modes" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/registered_tests.rs" "parsed_provision_only_cannot_claim_the_private_service_entry" Platform_state;
    (* windows-sandbox-rs/src/setup_provisioning/sandbox_users_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/setup_provisioning/sandbox_users_tests.rs" "generated_passwords_meet_sandbox_account_policy" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/sandbox_users_tests.rs" "repairs_existing_account_password_without_changing_account_policy" Platform_state;
    (* windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs: 5 *)
    tf "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs" "runtime_repair_preserves_other_trustees_inherited_file_denial" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs" "runtime_repair_does_not_follow_directory_junctions" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs" "repairs_children_when_runtime_root_already_has_read_execute_access" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs" "runtime_paths_include_desktop_parent_and_primary_runtime_roots" Platform_state;
    tf "windows-sandbox-rs/src/setup_provisioning/setup_runtime_bin_tests.rs" "primary_runtime_path_does_not_depend_on_local_app_data" Platform_state;
    (* windows-sandbox-rs/src/setup_provisioning/setup_runtime_long_paths_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/setup_provisioning/setup_runtime_long_paths_tests.rs" "runtime_repair_handles_long_directory_and_file_paths" Platform_state;
    (* windows-sandbox-rs/src/setup_refresh_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/setup_refresh_tests.rs" "refresh_helper_has_no_console" Platform_state;
    tf "windows-sandbox-rs/src/setup_refresh_tests.rs" "refresh_console_probe" Platform_state;
    (* windows-sandbox-rs/src/stdio_bridge_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/stdio_bridge_tests.rs" "input_forwarder_sends_chunks_and_reports_eof" Platform_state;
    tf "windows-sandbox-rs/src/stdio_bridge_tests.rs" "output_forwarder_writes_all_chunks" Platform_state;
    (* windows-sandbox-rs/src/token_groups_tests.rs: 5 *)
    tf "windows-sandbox-rs/src/token_groups_tests.rs" "group_buffer" Platform_state;
    tf "windows-sandbox-rs/src/token_groups_tests.rs" "owns_sids_and_preserves_duplicate_order_and_attributes" Platform_state;
    tf "windows-sandbox-rs/src/token_groups_tests.rs" "rejects_truncated_group_layout" Platform_state;
    tf "windows-sandbox-rs/src/token_groups_tests.rs" "rejects_malformed_and_out_of_buffer_sids" Platform_state;
    tf "windows-sandbox-rs/src/token_groups_tests.rs" "queries_current_token_with_a_caller_size_limit" Platform_state;
    (* windows-sandbox-rs/src/token_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/token_tests.rs" "elevated_token_includes_network_proxy_restricting_sid" Platform_state;
    tf "windows-sandbox-rs/src/token_tests.rs" "default_objects_deny_other_logons_even_with_the_same_owner" Platform_state;
    (* windows-sandbox-rs/src/token_user_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/token_user_tests.rs" "user_sid_is_owned_after_the_query_buffer_is_dropped" Platform_state;
    tf "windows-sandbox-rs/src/token_user_tests.rs" "rejects_truncated_user_and_malformed_sid" Platform_state;
    tf "windows-sandbox-rs/src/token_user_tests.rs" "queries_current_user_and_rejects_invalid_token" Platform_state;
    (* windows-sandbox-rs/src/unified_exec/backends/elevated_tests.rs: 3 *)
    tf "windows-sandbox-rs/src/unified_exec/backends/elevated_tests.rs" "runner_transport_request" Platform_state;
    tf "windows-sandbox-rs/src/unified_exec/backends/elevated_tests.rs" "retry_uses_original_unified_exec_request_and_stops_after_second_failure" Platform_state;
    tf "windows-sandbox-rs/src/unified_exec/backends/elevated_tests.rs" "unified_exec_logon_1056_retries_original_request_and_runs_command_once" Platform_state;
    (* windows-sandbox-rs/src/unified_exec/backends/windows_common_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/unified_exec/backends/windows_common_tests.rs" "runner_result_reporting_preserves_exit_and_closed_pipe_results" Platform_state;
    (* windows-sandbox-rs/src/uninstall_windows/principals_tests.rs: 1 *)
    tf "windows-sandbox-rs/src/uninstall_windows/principals_tests.rs" "profile_cleanup_preserves_account_until_profile_can_be_deleted" Platform_state;
    (* windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs: 6 *)
    tf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" "current_process_token" Platform_state;
    tf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" "matches_only_the_complete_retained_authentication_id" Platform_state;
    tf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" "rejects_more_than_two_tokens_before_admission" Platform_state;
    tf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" "rejects_a_token_without_a_captured_managed_sid" Platform_state;
    tf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" "rejects_distinct_handles_for_the_same_managed_sid" Platform_state;
    tf "windows-sandbox-rs/src/uninstall_windows/retained_logons_tests.rs" "retained_token_remains_queryable_after_the_borrowed_handle_is_closed" Platform_state;
    (* windows-sandbox-rs/src/wrapper_tests.rs: 2 *)
    tf "windows-sandbox-rs/src/wrapper_tests.rs" "large_deny_list_uses_environment_without_changing_the_request" Platform_state;
    tf "windows-sandbox-rs/src/wrapper_tests.rs" "windows_wrapper_args_round_trip" Platform_state;
    (* windows-sandbox-rs/tests/helper_manifest.rs: 2 *)
    tf "windows-sandbox-rs/tests/helper_manifest.rs" "setup_helper_embeds_as_invoker_manifest" Platform_state;
    tf "windows-sandbox-rs/tests/helper_manifest.rs" "staging_replaces_a_stale_setup_then_reuses_its_mapped_image" Platform_state;
    (* windows-sandbox-rs/tests/support/src/lib.rs: 1 *)
    tf "windows-sandbox-rs/tests/support/src/lib.rs" "stage_helpers" Platform_state;
    (* windows-sandbox-service/src/installation_record_tests.rs: 1 *)
    tf "windows-sandbox-service/src/installation_record_tests.rs" "only_the_saved_junction_needs_migration" Platform_state;
    (* windows-sandbox-service/src/ipc_tests.rs: 28 *)
    tf "windows-sandbox-service/src/ipc_tests.rs" "repair_legacy_bin_as_its_owner" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "provisioning_error_response_preserves_causes_within_message_limits" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "session_refresh_observes_cleanup_completion_before_dispatch" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "session_refresh_preserves_authoritative_stop" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "session_refresh_keeps_admission_open_without_cleanup" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "session_refresh_propagates_cleanup_failure" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "provisioning_request_rejects_malformed_registered_flag" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "runtime_registration_is_an_explicit_wire_opt_in" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "registration_refresh_is_explicit_and_requires_registered_core" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "runtime_registration_has_no_unpackaged_or_foreground_identity_exemption" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "framed_request" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "unavailable_response_round_trips_through_provisioning_frame" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "config_parse_errors_are_distinguished_from_policy_and_io_failures" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "policy_event_excludes_real_parser_values_but_retains_safe_codes" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "provisioning_request_preserves_home_spaces_and_unicode" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "structured_provisioning_request_carries_normalized_proxy_settings" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "structured_provisioning_request_accepts_independent_and_additional_proxy_ports" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "structured_provisioning_request_accepts_disabled_listeners" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "structured_provisioning_request_requires_exact_version_fields_and_framing" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "structured_provisioning_request_rejects_invalid_or_inconsistent_ports" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "provisioning_request_rejects_empty_control_characters_and_invalid_utf8" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "unpackaged_pipe_clients_are_rejected_before_sending_a_request" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "disconnected_pipe_clients_do_not_prevent_subsequent_connections" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "unexpected_pipe_connection_errors_remain_fatal" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "pin_existing_ancestors_accepts_drive_and_verbatim_drive_roots" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "pipe_descriptor_denies_sandbox_group_before_interactive_users" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "registered_home_preparation_does_not_touch_the_legacy_bin" Platform_state;
    tf "windows-sandbox-service/src/ipc_tests.rs" "installation_registration_requires_no_sandbox_settings" Platform_state;
    (* windows-sandbox-service/src/machine_policy_tests.rs: 15 *)
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "only_registered_refresh_skips_configuration_loading" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "unmanaged_policy_allows_default_and_requested_network_settings" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "elevated_sandbox_is_allowed_when_included" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "elevated_sandbox_is_rejected_when_prohibited_or_empty" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "forbidden_local_binding_is_rejected" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "disabled_network_rejects_proxy_ports_and_local_binding" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "enabled_network_allows_unrestricted_proxy_ports" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "disabled_local_binding_is_allowed_when_policy_permits_binding" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "managed_proxy_ports_allow_only_configured_ports" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "managed_http_port_does_not_restrict_the_unmanaged_socks_listener" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "managed_socks_port_does_not_restrict_the_unmanaged_http_listener" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "managed_proxy_ports_reject_swapped_listener_roles" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "managed_socks_port_rejects_a_mismatched_socks_listener" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "managed_socks_port_does_not_require_a_disabled_socks_listener" Platform_state;
    tf "windows-sandbox-service/src/machine_policy_tests.rs" "malformed_machine_policy_fails_closed" Platform_state;
    (* windows-sandbox-service/src/main_tests.rs: 6 *)
    tf "windows-sandbox-service/src/main_tests.rs" "defaults_to_service_mode" Platform_state;
    tf "windows-sandbox-service/src/main_tests.rs" "accepts_explicit_service_mode" Platform_state;
    tf "windows-sandbox-service/src/main_tests.rs" "accepts_foreground_mode" Platform_state;
    tf "windows-sandbox-service/src/main_tests.rs" "rejects_foreground_mode_in_release_builds" Platform_state;
    tf "windows-sandbox-service/src/main_tests.rs" "rejects_unknown_arguments" Platform_state;
    tf "windows-sandbox-service/src/main_tests.rs" "rejects_multiple_arguments" Platform_state;
    (* windows-sandbox-service/src/provisioning/registered_tests.rs: 4 *)
    tf "windows-sandbox-service/src/provisioning/registered_tests.rs" "recorded_installation" Platform_state;
    tf "windows-sandbox-service/src/provisioning/registered_tests.rs" "unrelated_errors_never_admit_password_repair" Platform_state;
    tf "windows-sandbox-service/src/provisioning/registered_tests.rs" "malformed_records_never_admit_password_repair" Platform_state;
    tf "windows-sandbox-service/src/provisioning/registered_tests.rs" "native_successful_sibling_validation" Platform_state;
    (* windows-sandbox-service/src/registered_runtime/metadata_tests.rs: 4 *)
    tf "windows-sandbox-service/src/registered_runtime/metadata_tests.rs" "ace_bytes" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/metadata_tests.rs" "existing_acl" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/metadata_tests.rs" "metadata_grant_and_cleanup_preserve_broader_and_inherited_aces" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/metadata_tests.rs" "metadata_cleanup_handles_duplicates_without_touching_another_principal" Platform_state;
    (* windows-sandbox-service/src/registered_runtime/registration_result_tests.rs: 4 *)
    tf "windows-sandbox-service/src/registered_runtime/registration_result_tests.rs" "retains_different_async_and_deployment_errors_with_activity" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/registration_result_tests.rs" "get_results_errors_keep_original_hresult_and_phase" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/registration_result_tests.rs" "diagnostic_getter_failures_do_not_mask_completion_or_leak_text" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/registration_result_tests.rs" "requires_a_ready_target_on_success_or_a_terminal_service_privilege_error" Platform_state;
    (* windows-sandbox-service/src/registered_runtime/removal_tests.rs: 2 *)
    tf "windows-sandbox-service/src/registered_runtime/removal_tests.rs" "finalizer_script_parses_and_native_bindings_compile" Platform_state;
    tf "windows-sandbox-service/src/registered_runtime/removal_tests.rs" "finalizer_preserves_utf8_plan_and_requires_commit_and_stdin_eof" Platform_state;
    (* windows-sandbox-service/src/service/runtime_lifecycle_tests.rs: 2 *)
    tf "windows-sandbox-service/src/service/runtime_lifecycle_tests.rs" "fatal_diagnostics_keep_typed_codes_without_error_text" Platform_state;
    tf "windows-sandbox-service/src/service/runtime_lifecycle_tests.rs" "cleanup_retries_after_scm_stop_but_not_system_shutdown" Platform_state;
    (* windows-sandbox-service/src/uninstall_policy_tests.rs: 4 *)
    tf "windows-sandbox-service/src/uninstall_policy_tests.rs" "missing_preference_uses_preinstall_default" Platform_state;
    tf "windows-sandbox-service/src/uninstall_policy_tests.rs" "explicit_preference_overrides_preinstall_default" Platform_state;
    tf "windows-sandbox-service/src/uninstall_policy_tests.rs" "malformed_or_invalid_preference_preserves_home" Platform_state;
    tf "windows-sandbox-service/src/uninstall_policy_tests.rs" "unreadable_config_preserves_home" Platform_state;
    (* execpolicy/src/sandbox_migration_tests.rs: 1 *)
    tf "execpolicy/src/sandbox_migration_tests.rs" "removes_banned_allow_rules_once" Pure;
    (* execpolicy/tests/basic.rs: 4 *)
    tf "execpolicy/tests/basic.rs" "prompt_all" Pure;
    tf "execpolicy/tests/basic.rs" "host_absolute_path" Pure;
    tf "execpolicy/tests/basic.rs" "starlark_string" Pure;
    tf "execpolicy/tests/basic.rs" "rule_snapshots" Pure;
    (* shell-command/src/command_safety/powershell_tree_sitter_tests.rs: 2 *)
    tf "shell-command/src/command_safety/powershell_tree_sitter_tests.rs" "lowers_compact_literal_fixture" Pure;
    tf "shell-command/src/command_safety/powershell_tree_sitter_tests.rs" "rejects_requires_directives" Pure;
    (* mxc-sandbox/src/policy_tests.rs: 25 *)
    tf "mxc-sandbox/src/policy_tests.rs" "launch_failures_preserve_only_known_sdk_diagnostics" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "reports_only_lexical_matches_for_absolute_programs" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "symbolic_root_precedence_is_independent_of_drive_and_cwd" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "approved_command_expands_volume_roots_without_retaining_original_grants" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "canonical_root" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "wrapper_preserves_exact_argv_and_separate_command_cwd" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "empty_command_is_rejected_before_native_launch" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "native_grants_preserve_denies_and_read_only_carveouts" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "volume_expansion_does_not_turn_read_only_child_writable" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "volume_expansion_skips_broken_links_and_preserves_other_grants" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "volume_expansion_respects_a_restricted_root_alias" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "only_write_access_expands_volume_children" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "managed_network_allows_authorized_loopback_without_lan_or_dns_access" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "invalid_managed_network_is_rejected_at_both_boundaries" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "deny_globs_expand_files_and_directories_before_launch" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "denied_parents_are_created_before_glob_expansion" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "deny_parent_cannot_use_sentinel_name" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "root_deny_keeps_only_narrow_explicit_grants" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "windows_temp_roots_use_filtered_environment_and_keep_explicit_denies" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "minimal_platform_roots_preserve_explicit_denies" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "symbolic_root_preserves_equal_path_precedence_and_denies" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "narrowing_one_volume_keeps_the_other_volume_root_grant" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "volume_enumeration_uses_windows_identity_for_read_write_overrides" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "relative_working_directories_fail_before_launch" Platform_state;
    tf "mxc-sandbox/src/policy_tests.rs" "non_unicode_paths_fail_before_launch" Platform_state;
    (* mxc-sandbox/src/transport_tests.rs: 1 *)
    tf "mxc-sandbox/src/transport_tests.rs" "large_unicode_launch_roundtrips_and_never_reaches_child_environment" Platform_state;
  ]

let unmentioned_test_fn_count = List.length unmentioned_test_fns
let unmentioned_test_fn_expected = 639

let unmentioned_test_files =
  List.sort_uniq String.compare
    (List.map (fun t -> t.test_file) unmentioned_test_fns)

let unmentioned_test_file_count =
  List.length unmentioned_test_files

let unmentioned_test_file_expected = 91

(* (file, name) pairs are unique; names alone may repeat
   across files (helpers such as canonical_root). *)
let test_fn_pairs_unique =
  let pairs =
    List.map (fun t -> t.test_file ^ "\000" ^ t.test_name)
      unmentioned_test_fns
  in
  List.length (List.sort_uniq String.compare pairs)
  = List.length pairs

let test_fn_class_count cls =
  List.length
    (List.filter (fun t -> t.test_class = cls)
       unmentioned_test_fns)

(* ---- 2. managed_tcp_test_bwrap.bzl fixture pin ----
   Bazel repository rule exposing the Ubuntu 24.04 bubblewrap
   executable as a test fixture: downloads
   bubblewrap_0.9.0-1ubuntu0.3_amd64.deb from
   archive.ubuntu.com, extracts data.tar.zst, exports
   usr/bin/bwrap, reproducible repo metadata. The sha256 is
   an upstream embedded constant, copied 1:1 (copy-first
   rule). Registration only; nothing is downloaded. *)

let managed_tcp_bwrap_deb_url =
  "https://archive.ubuntu.com/ubuntu/pool/main/b/bubblewrap/\
   bubblewrap_0.9.0-1ubuntu0.3_amd64.deb"

let managed_tcp_bwrap_deb_sha256 =
  "2461f1beee9cb04c8942739fe1a2b37e7b7c2a3d518f0779dc75f9245baa3094"

let managed_tcp_bwrap_export = "usr/bin/bwrap"
let managed_tcp_bwrap_version = "0.9.0-1ubuntu0.3"

(* ---- 3. Differential scan extension 120-159 ----
   (id, surface, upstream, occx module, method). Methods and
   deviation rules as in the round-17 registry: bwrap-behavior
   / policy-bytes / golden-bytes / state-compare on Linux,
   platform-state on macOS/Windows only (OCCX-057/058).
   Registration only; execution stays post-hard-rule. *)

type scan_surface = {
  scan_id : int;
  scan_surface : string;
  scan_upstream : string;
  scan_module : string;
  scan_method : string;
}

let scan id surface upstream modul method_ =
  {
    scan_id = id;
    scan_surface = surface;
    scan_upstream = upstream;
    scan_module = modul;
    scan_method = method_;
  }

let differential_surfaces_round19 =
  [
    scan 120 "powershell parser script bytes"
      "shell-command/src/command_safety/powershell_parser.ps1" "codex_embedded_assets" "golden-bytes";
    scan 121 "removal script bytes"
      "windows-sandbox-service/src/registered_runtime/removal.ps1" "codex_embedded_assets" "golden-bytes";
    scan 122 "setup manifest + build.rs embed arms"
      "windows-sandbox-rs/build.rs" "codex_embedded_assets" "golden-bytes";
    scan 123 "example codexpolicy load + match examples"
      "execpolicy/examples/example.codexpolicy" "codex_embedded_assets" "golden-bytes";
    scan 124 "credential file probe fixture rotation"
      "linux-sandbox/tests/suite/credential_file_probe.py" "codex_embedded_assets" "bwrap-behavior";
    scan 125 "windows smoketests RO/WS write cases"
      "windows-sandbox-rs/sandbox_smoketests.py" "codex_embedded_assets" "platform-state";
    scan 126 "windows smoketests junction/symlink/ADS cases"
      "windows-sandbox-rs/sandbox_smoketests.py" "codex_embedded_assets" "platform-state";
    scan 127 "windows smoketests loopback proxy fixtures"
      "windows-sandbox-rs/sandbox_smoketests.py" "codex_embedded_assets" "platform-state";
    scan 128 "linux README transparent-tcp contract"
      "linux-sandbox/README.md" "codex_embedded_assets" "state-compare";
    scan 129 "linux README bwrap selection + WSL contract"
      "linux-sandbox/README.md" "codex_embedded_assets" "state-compare";
    scan 130 "linux README mount layering + glob contract"
      "linux-sandbox/README.md" "codex_embedded_assets" "policy-bytes";
    scan 131 "linux README proc + inherit-pid contract"
      "linux-sandbox/README.md" "codex_embedded_assets" "state-compare";
    scan 132 "mxc README selection + rollout contract"
      "mxc-sandbox/README.md" "codex_embedded_assets" "platform-state";
    scan 133 "mxc README exit-code taxonomy"
      "mxc-sandbox/README.md" "codex_embedded_assets" "golden-bytes";
    scan 134 "mxc README volume-root + identity contract"
      "mxc-sandbox/README.md" "codex_embedded_assets" "platform-state";
    scan 135 "mxc README limits contract"
      "mxc-sandbox/README.md" "codex_embedded_assets" "platform-state";
    scan 136 "execpolicy README shapes + host-executable contract"
      "execpolicy/README.md" "codex_embedded_assets" "golden-bytes";
    scan 137 "execpolicy README CLI + response contract"
      "execpolicy/README.md" "codex_embedded_assets" "golden-bytes";
    scan 138 "test-fn registry linux unit suites"
      "linux-sandbox/src/*_tests.rs" "codex_test_function_registry" "golden-bytes";
    scan 139 "test-fn registry linux suite sandbox.rs"
      "linux-sandbox/tests/suite/sandbox.rs" "codex_test_function_registry" "bwrap-behavior";
    scan 140 "test-fn registry sandboxing manager/policy"
      "sandboxing/src/{manager,policy_transforms}_tests.rs" "codex_test_function_registry" "golden-bytes";
    scan 141 "test-fn registry seatbelt suites"
      "sandboxing/src/seatbelt*_tests.rs" "codex_test_function_registry" "platform-state";
    scan 142 "test-fn registry windows unit suites"
      "windows-sandbox-rs/src/**/*_tests.rs" "codex_test_function_registry" "platform-state";
    scan 143 "test-fn registry windows service suites"
      "windows-sandbox-service/src/**/*_tests.rs" "codex_test_function_registry" "platform-state";
    scan 144 "test-fn registry mxc policy/transport"
      "mxc-sandbox/src/{policy,transport}_tests.rs" "codex_test_function_registry" "platform-state";
    scan 145 "test-fn registry execpolicy/shell remainder"
      "execpolicy/tests/basic.rs" "codex_test_function_registry" "golden-bytes";
    scan 146 "managed tcp bwrap bazel fixture pin"
      "linux-sandbox/managed_tcp_test_bwrap.bzl" "codex_test_function_registry" "golden-bytes";
    scan 147 "bwrap suite signal forwarder + pid namespace"
      "linux-sandbox/tests/suite/sandbox.rs" "codex_test_function_registry" "bwrap-behavior";
    scan 148 "seatbelt args unix-socket matrix"
      "sandboxing/src/seatbelt_tests.rs" "codex_test_function_registry" "policy-bytes";
    scan 149 "windows runtime ownership suite"
      "windows-sandbox-rs/src/runtime_ownership_tests.rs" "codex_test_function_registry" "platform-state";
    scan 150 "windows no-reparse-dir suite"
      "windows-sandbox-rs/src/no_reparse_dir_tests.rs" "codex_test_function_registry" "platform-state";
    scan 151 "service ipc + machine policy suites"
      "windows-sandbox-service/src/{ipc,machine_policy}_tests.rs" "codex_test_function_registry" "platform-state";
    scan 152 "linux run-main unit suite"
      "linux-sandbox/src/linux_run_main_tests.rs" "codex_test_function_registry" "state-compare";
    scan 153 "bwrap unit suite mount masking"
      "linux-sandbox/src/bwrap_tests.rs" "codex_test_function_registry" "policy-bytes";
    scan 154 "daemon mounts + fd mount suites"
      "linux-sandbox/src/{daemon_mounts,fd_mount}_tests.rs" "codex_test_function_registry" "state-compare";
    scan 155 "violation + terminal queries suites"
      "sandboxing/src/{violation,terminal_queries}_tests.rs" "codex_test_function_registry" "golden-bytes";
    scan 156 "windows token/desktop/acl suites"
      "windows-sandbox-rs/src/{token,desktop,acl}_tests.rs" "codex_test_function_registry" "platform-state";
    scan 157 "helper manifest + support harness"
      "windows-sandbox-rs/tests/helper_manifest.rs" "codex_test_function_registry" "platform-state";
    scan 158 "asset byte-length registry self-check"
      "occx/lib/sandbox/codex_embedded_assets.ml" "codex_embedded_assets" "golden-bytes";
    scan 159 "scan registry 120-159 uniqueness"
      "occx/lib/sandbox/codex_test_function_registry.ml" "codex_test_function_registry" "golden-bytes";
  ]

let differential_round19_count =
  List.length differential_surfaces_round19

let differential_round19_ids_unique =
  let ids =
    List.map (fun s -> s.scan_id) differential_surfaces_round19
  in
  List.length (List.sort_uniq compare ids) = List.length ids
  && List.for_all (fun id -> id >= 120 && id <= 159) ids

let differential_round19_nonempty =
  List.for_all
    (fun s ->
      s.scan_surface <> "" && s.scan_upstream <> ""
      && s.scan_module <> "" && s.scan_method <> "")
    differential_surfaces_round19

let round19_registry_hold =
  unmentioned_test_fn_count = unmentioned_test_fn_expected
  && unmentioned_test_file_count = unmentioned_test_file_expected
  && test_fn_pairs_unique
  && differential_round19_count = 40
  && differential_round19_ids_unique
  && differential_round19_nonempty
  && String.length managed_tcp_bwrap_deb_sha256 = 64

