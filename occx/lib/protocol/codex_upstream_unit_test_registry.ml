(* Upstream unit-test surface registry (T2 protocol, fix
   round 16 redirect, 2026-12-24).

   Scope: protocol-priority subset selected by main path +
   existing true-diff clusters, not the full upstream suite:
   response_item_id (assemble/record ids), exec_output
   (#337), precomputed_exports (generate), absolute-path +
   absolutize + system_aliases (#49), rollout policy
   (record persistence), rollout list_files (#8/#146),
   request_user_input (#39), error (#155), permission
   profile intersection (#2/#229/#230). 109 cases.

   Method: semantic 1:1 only -- upstream assertion meaning
   (input -> output/state/error) pinned in occx protocol
   selfcheck under occx names; no test code copied, no
   test-file shape pursued. Verdict口径 matches the
   differential registry: Consistent / Version_drift /
   True_diff / Blocked_live (platform/async host).
   Failures found this round were pinned first, then fixed
   by root cluster: raw wire id object, reply_id extra-field
   leak, policy MCP camelCase wire names, symlinked rollout
   candidates, CodexErr Debug shape. Remaining true cases
   name their root cluster for the coordinator. *)

type unit_test_verdict =
  | Consistent
  | Version_drift
  | True_diff
  | Blocked_live

type unit_test_case = {
  utc_suite : string;
  utc_upstream_file : string;
  utc_name : string;
  utc_verdict : unit_test_verdict;
  utc_occx_pin : string;
  utc_note : string;
}

let case suite file name verdict pin note =
  { utc_suite = suite; utc_upstream_file = file;
    utc_name = name; utc_verdict = verdict;
    utc_occx_pin = pin; utc_note = note }

let upstream_unit_test_registry : unit_test_case list =
  [
    case "response_item_id" "codex-rs/protocol/src/response_item_id_tests.rs" "creates_prefixed_ids_with_explicit_suffix" Consistent "upstream id structured roundtrip prefixed" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "response_item_id" "codex-rs/protocol/src/response_item_id_tests.rs" "accepts_server_ids_verbatim" Consistent "upstream id structured roundtrip prefixed" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "response_item_id" "codex-rs/protocol/src/response_item_id_tests.rs" "deserializes_arbitrary_ids_as_strings" Consistent "upstream id structured roundtrip prefixed" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "response_item_id" "codex-rs/protocol/src/response_item_id_tests.rs" "structured_ids_round_trip_but_raw_items_only_accept_strings" Consistent "upstream raw item only accepts string id" "fix16 raw wire id object rejected";
    case "response_item_id" "codex-rs/protocol/src/response_item_id_tests.rs" "recognizes_non_empty_prefix_and_suffix" Consistent "upstream id structured roundtrip prefixed" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_utf8_shell_output" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_cp1251_shell_output" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_cp866_shell_output" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_windows_1252_smart_decoding" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_smart_decoding_improves_over_lossy_utf8" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_mixed_ascii_and_legacy_encoding" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_pure_latin1_shell_output" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "exec_output" "codex-rs/protocol/src/exec_output_tests.rs" "test_invalid_bytes_still_fall_back_to_lossy" Consistent "smart cp1251 cyrillic / cp866 / windows-1252 / latin1 / invalid lossy" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "precomputed_exports" "codex-rs/app-server-protocol/src/precomputed_exports_tests.rs" "precomputed_exports_are_written_to_disk" Consistent "upstream generate options no index header + generate entries write stable trees" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "precomputed_exports" "codex-rs/app-server-protocol/src/precomputed_exports_tests.rs" "typescript_export_options_preserve_generator_behavior" Consistent "upstream generate options no index header + generate entries write stable trees" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "create_with_absolute_path_ignores_base_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "absolute_paths_do_not_read_current_dir" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "absolute_paths_with_removed_current_dir_child" Blocked_live "-" "upstream ignored child harness; semantics in absolute_paths_do_not_read_current_dir";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "from_absolute_path_checked_rejects_relative_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "normalize_windows_device_path_strips_supported_verbatim_prefixes" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "from_absolute_path_strips_windows_verbatim_prefix" Blocked_live "-" "windows cfg arm; pure normalize_windows_device_path consistent";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "relative_path_is_resolved_against_base_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "relative_path_dots_are_normalized_against_base_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_returns_absolute_path_buf" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_returns_error_for_missing_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "ancestors_returns_absolute_path_bufs" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "relative_to_current_dir_resolves_relative_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "guard_used_in_deserialization" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "home_directory_root_is_expanded_in_deserialization" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "home_directory_subpath_is_expanded_in_deserialization" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "explicit_home_directory_is_used_with_existing_path_guards" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "nested_explicit_home_directories_restore_the_previous_home" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "home_directory_double_slash_is_expanded_in_deserialization" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_preserving_symlinks_keeps_logical_symlink_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_preserving_symlinks_keeps_logical_missing_child_under_symlink" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_existing_preserving_symlinks_errors_for_missing_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_existing_preserving_symlinks_keeps_logical_symlink_path" Consistent "absolute path absolutize upstream vectors + guard deserialize + checked/home" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "home_directory_backslash_subpath_is_expanded_in_deserialization" Blocked_live "-" "windows cfg arm";
    case "absolute_path" "codex-rs/utils/absolute-path/src/lib.rs" "canonicalize_preserving_symlinks_avoids_verbatim_prefixes" Blocked_live "-" "windows verbatim prefix host";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "absolute_path_without_dots_is_unchanged" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "absolute_path_dots_are_removed" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "relative_path_without_dot_uses_base" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "relative_path_with_current_dir_uses_base" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "relative_path_with_parent_dir_uses_base_parent" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "parent_dir_above_root_stays_at_root" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "empty_path_uses_base" Consistent "absolute path absolutize upstream vectors" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "windows_root_relative_path_uses_base_prefix" Blocked_live "-" "windows cfg arm";
    case "absolutize" "codex-rs/utils/absolute-path/src/absolutize.rs" "windows_drive_relative_path_uses_path_prefix_and_base_tail" Blocked_live "-" "windows cfg arm";
    case "system_aliases" "codex-rs/utils/absolute-path/src/system_aliases_tests.rs" "system_aliases_preserve_mutable_symlinks_and_missing_descendants" Consistent "normalize_system_aliases body (filesystem_facts)" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "system_aliases" "codex-rs/utils/absolute-path/src/system_aliases_tests.rs" "ordinary_paths_keep_missing_descendants" Consistent "normalize_system_aliases body (filesystem_facts)" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "legacy_keeps_viewed_image_owner_when_the_transient_event_cannot" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "paginated_image_generation_preserves_file_reference" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "legacy_image_generation_preserves_file_reference" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "inline_image_generation_result_is_preserved" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "mcp_history_omits_auth_challenges" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "paginated_mcp_arguments_use_encoded_bytes_and_preserve_widget_account_checks" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "paginated_mcp_caps_arguments_and_results_independently" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "paginated_mcp_keeps_links_and_account_mismatches_in_large_calls" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_policy" "codex-rs/rollout/src/policy_tests.rs" "paginated_mcp_bounds_errors_without_a_result" Consistent "upstream policy mcp auth/camel/error/image view" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_list_files" "codex-rs/rollout/src/list_files_tests.rs" "cwd_filters_preserve_missing_path_fallback" Consistent "upstream list cwd filters + candidates exclude symlink" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_list_files" "codex-rs/rollout/src/list_files_tests.rs" "cwd_filters_follow_changed_project_roots_between_rows" Consistent "upstream list cwd filters + candidates exclude symlink" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "rollout_list_files" "codex-rs/rollout/src/list_files_tests.rs" "sibling_rollout_candidates_prioritize_first_ancestor_at_capacity" True_diff "-" "root cluster sibling-candidate-collect: only prefetch gate transcribed, no collect_sibling_rollout_ids body/capacity";
    case "rollout_list_files" "codex-rs/rollout/src/list_files_tests.rs" "dropping_scan_stops_directory_enumeration" Blocked_live "-" "async scan cancellation host; occx collect is synchronous";
    case "rollout_list_files" "codex-rs/rollout/src/list_files_tests.rs" "updated_candidates_preserve_layout_and_plain_sibling_preference" Consistent "upstream list cwd filters + candidates exclude symlink" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "request_user_input" "codex-rs/protocol/src/request_user_input_tests.rs" "request_user_input_event_defaults_legacy_missing_is_blocking_to_true" Consistent "upstream request user input defaults reply skip" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "request_user_input" "codex-rs/protocol/src/request_user_input_tests.rs" "live_reply_ids_do_not_cross_the_wire" Consistent "upstream request user input defaults reply skip" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "codex_err_debug_preserves_legacy_shape" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "retryability_preserves_error_details_distinctions" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "retry_delay_distinguishes_server_advice_backoff_and_terminal_errors" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_plus_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_rate_limit_reached_types" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "server_overloaded_maps_to_protocol" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_uses_aggregated_output_when_stderr_empty" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_reports_both_streams_when_available" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_reports_stdout_when_no_stderr" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "to_error_event_handles_response_stream_failed" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_reports_exit_code_when_no_output_available" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_free_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_go_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_default_when_none" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_team_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_business_plan_without_reset" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_self_serve_business_prolite_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_self_serve_business_usage_based_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_enterprise_cbp_usage_based_plan" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_default_for_other_plans" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_pro_plan_with_reset" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_hides_upsell_for_non_codex_limit_name" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_includes_minutes_when_available" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_non_html_is_unchanged" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_uses_user_message_and_preserves_response_context" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_prefers_error_message_when_present" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_truncates_long_body_with_ellipsis" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_includes_cf_ray_and_request_id" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_includes_identity_auth_details" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_includes_hours_and_minutes" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_includes_days_hours_minutes" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_less_than_minute" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "error" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_with_promo_message" Consistent "upstream error debug/retryability/sandbox/usage/unexpected" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "effective_workspace_intersection_preserves_network_metadata_and_temp" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "exact_denies_nested_read_carveouts_and_reopened_writes_are_preserved" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "temporary_directory_restrictions_fail_closed" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "identical_unrestricted_and_disabled_profiles_keep_existing_enforcement" Consistent "upstream intersection disabled unrestricted identity" "semantic assertion pinned in protocol selfcheck or transcribed body audited";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "unsupported_unresolved_and_optional_policy_shapes_fail_closed" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "canonical_grants_cannot_escape_through_readable_or_writable_symlinks" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "resume_keeps_metadata_link_entries_without_sealing_siblings" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "resume_protects_a_project_target_when_tmpdir_is_bound_at_launch" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "shared_slash_tmp_compares_physical_grants_and_keeps_temp_provenance" True_diff "-" "root cluster intersection-host-facts: intersect body present, per-case host-fact semantics unpinned (#229/#230 residual)";
    case "permission_intersection" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "macos_system_path_aliases_share_the_same_physical_permissions" Blocked_live "-" "macOS host aliases OCCX-057";
  ]

let upstream_unit_test_count =
  List.length upstream_unit_test_registry

let upstream_unit_test_verdict_count verdict =
  List.length
    (List.filter
       (fun c -> c.utc_verdict = verdict)
       upstream_unit_test_registry)

(* Completeness round (2026-12-24, user redirect:
   completeness before correctness): the full upstream
   unit-test surface of the protocol-owned scope is
   registered in the per-crate registry modules
   (codex_protocol_crate_unit_test_registry,
   codex_rollout_history_unit_test_registry,
   codex_state_crate_unit_test_registry,
   codex_app_server_protocol_unit_test_registry,
   codex_prompts_utils_unit_test_registry): 1,564 cases
   total, of which the 109 above are Already_pinned with
   selfcheck pins + verdicts and 1,455 are
   Registered_semantics (assertion semantics transcribed
   as descriptor against the transcribed production body;
   correctness verdict deferred). Production surface:
   codex_production_surface_registry (287 modules, 478
   absent-exact-name pub fns classified) +
   codex_production_pubfn_registry (1,590 pub fns). *)

type full_case_status =
  | Already_pinned
  | Registered_semantics

type full_unit_test_case = {
  fut_crate : string;
  fut_file : string;
  fut_name : string;
  fut_semantics : string;
  fut_status : full_case_status;
}

let full_case crate file name semantics status =
  { fut_crate = crate; fut_file = file; fut_name = name;
    fut_semantics = semantics; fut_status = status }
