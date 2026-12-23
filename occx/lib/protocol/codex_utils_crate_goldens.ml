(* Protocol round 18, part 3: utils-adjacent crate
   goldens registry + combined runner accounting
   (T2 protocol, 2026-12-23; transcription only, hard
   rule until 2026-12-24 07:36 CST: compile sanity only,
   no network/login/dialogue testing, no debugging, NO
   test execution in this round).

   Gap closed: the protocol-adjacent utility crates this
   track's semantics depend on were never registered --
   utils/path-uri (98 tests), utils/absolute-path (35),
   utils/output-truncation (25), utils/string (24),
   secrets (12), utils/model-facing-id (10),
   utils/json-equality (6): 210 tests over 18 files, all
   plain #[test] (no tokio), exactly one #[ignore]
   (absolute-path). Every name registered by file below;
   the pure bodies for output-truncation / string /
   json-equality are transcribed live in part 2
   (codex_output_truncation_utils), path-uri bodies in
   Codex_path_uri (round 4), secrets sanitizer in
   Codex_protocol_error_state_decisions (round 5).

   Reuse (iron rule): runner/verdict shapes from rounds
   14/16, registry shape from part 1; ococ has no codex
   utils test surface to copy; no dune dependency on the
   ococ library. Upstream paths/names verbatim
   (copy-first). *)

type golden_file = {
  gf_crate : string;
  gf_path : string;
  gf_tests : string list;
  gf_async : string list; (* #[tokio::test] names *)
  gf_ignored : string list; (* #[ignore] names *)
}

let file_test_count f = List.length f.gf_tests
let total_tests files =
  List.fold_left (fun a f -> a + file_test_count f) 0 files
let async_total files =
  List.fold_left (fun a f -> a + List.length f.gf_async) 0 files
let ignored_total files =
  List.fold_left (fun a f -> a + List.length f.gf_ignored) 0 files
let crate_count files crate =
  List.fold_left
    (fun a f -> if f.gf_crate = crate then a + file_test_count f else a)
    0 files
let to_test_cases files : Codex_goldens_runner_sdk_samples.test_case list =
  List.concat_map
    (fun f ->
      List.map
        (fun name ->
          { Codex_goldens_runner_sdk_samples.tc_crate = f.gf_crate;
            tc_file = f.gf_path; tc_name = name })
        f.gf_tests)
    files

let utils_golden_files : golden_file list =
  [
    { gf_crate = "secrets"; gf_path = "secrets/src/lib.rs";
      gf_tests =
        [ "environment_id_fallback_has_cwd_prefix";
          "manager_round_trips_local_backend"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "secrets"; gf_path = "secrets/src/local.rs";
      gf_tests =
        [ "load_file_rejects_newer_schema_versions";
          "set_fails_when_keyring_is_unavailable";
          "save_file_does_not_leave_temp_files";
          "local_namespaces_write_separate_files";
          "shared_namespace_caches_reuse_plaintext_and_detect_ciphertext_changes"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "secrets"; gf_path = "secrets/src/local_cache_tests.rs";
      gf_tests =
        [
          "cached_reads_check_file_presence_key_rotation_and_keyring_errors";
          "shared_caches_keep_homes_and_namespaces_isolated";
          "saves_cache_committed_contents_and_preserve_them_after_a_failed_commit"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "secrets"; gf_path = "secrets/src/sanitizer.rs";
      gf_tests =
        [ "redacts_supported_bearer_tokens";
          "avoids_bearer_false_positives"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/absolute-path"; gf_path = "utils/absolute-path/src/absolutize.rs";
      gf_tests =
        [ "absolute_path_without_dots_is_unchanged";
          "absolute_path_dots_are_removed";
          "relative_path_without_dot_uses_base";
          "relative_path_with_current_dir_uses_base";
          "relative_path_with_parent_dir_uses_base_parent";
          "parent_dir_above_root_stays_at_root"; "empty_path_uses_base";
          "windows_root_relative_path_uses_base_prefix";
          "windows_drive_relative_path_uses_path_prefix_and_base_tail"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/absolute-path"; gf_path = "utils/absolute-path/src/lib.rs";
      gf_tests =
        [ "create_with_absolute_path_ignores_base_path";
          "absolute_paths_do_not_read_current_dir";
          "absolute_paths_with_removed_current_dir_child";
          "from_absolute_path_checked_rejects_relative_path";
          "normalize_windows_device_path_strips_supported_verbatim_prefixes";
          "from_absolute_path_strips_windows_verbatim_prefix";
          "relative_path_is_resolved_against_base_path";
          "relative_path_dots_are_normalized_against_base_path";
          "canonicalize_returns_absolute_path_buf";
          "canonicalize_returns_error_for_missing_path";
          "ancestors_returns_absolute_path_bufs";
          "relative_to_current_dir_resolves_relative_path";
          "guard_used_in_deserialization";
          "home_directory_root_is_expanded_in_deserialization";
          "home_directory_subpath_is_expanded_in_deserialization";
          "explicit_home_directory_is_used_with_existing_path_guards";
          "nested_explicit_home_directories_restore_the_previous_home";
          "home_directory_double_slash_is_expanded_in_deserialization";
          "canonicalize_preserving_symlinks_keeps_logical_symlink_path";
          "canonicalize_preserving_symlinks_keeps_logical_missing_child_under_symlink";
          "canonicalize_existing_preserving_symlinks_errors_for_missing_path";
          "canonicalize_existing_preserving_symlinks_keeps_logical_symlink_path";
          "home_directory_backslash_subpath_is_expanded_in_deserialization";
          "canonicalize_preserving_symlinks_avoids_verbatim_prefixes"; ];
      gf_async = [  ];
      gf_ignored = [ "absolute_paths_with_removed_current_dir_child"; ] };
    { gf_crate = "utils/absolute-path"; gf_path = "utils/absolute-path/src/system_aliases_tests.rs";
      gf_tests =
        [
          "system_aliases_preserve_mutable_symlinks_and_missing_descendants";
          "ordinary_paths_keep_missing_descendants"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/json-equality"; gf_path = "utils/json-equality/src/tests.rs";
      gf_tests =
        [
          "reordered_fields_can_skip_over_nested_or_flat_values_after_a_common_prefix";
          "deeply_nested_objects_can_reorder_around_a_large_value_at_every_level";
          "requires_identical_subtrees_at_the_recursion_limit";
          "different_values_and_repeated_keys_do_not_disappear";
          "large_arrays_can_contain_reordered_objects_and_equivalent_decimals";
          "wide_objects_can_match_with_reordered_fields"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/model-facing-id"; gf_path = "utils/model-facing-id/tests/generator.rs";
      gf_tests =
        [ "exhausts_three_digit_ids_before_opening_the_six_digit_pool";
          "persisted_ids_keep_the_allocation_fields_separate";
          "an_allocated_id_recovers_the_next_value_without_a_generator_snapshot";
          "serialized_snapshots_resume_the_sequence"; "v1_known_outputs";
          "v1_known_outputs_at_every_pool_boundary";
          "salts_derive_the_seed_stored_in_snapshots";
          "wraps_after_the_last_u64_ordinal";
          "rejects_unsupported_snapshot_versions";
          "rejects_empty_salts_on_restore"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/output-truncation"; gf_path = "utils/output-truncation/src/truncate_tests.rs";
      gf_tests =
        [ "truncate_mcp_tool_result_borrows_small_result";
          "truncate_mcp_tool_result_compacts_large_result";
          "truncate_bytes_less_than_placeholder_returns_placeholder";
          "truncate_tokens_less_than_placeholder_returns_placeholder";
          "truncate_tokens_under_limit_returns_original";
          "truncate_bytes_under_limit_returns_original";
          "truncate_tokens_over_limit_returns_truncated";
          "truncate_bytes_over_limit_returns_truncated";
          "truncate_bytes_reports_original_line_count_when_truncated";
          "truncate_tokens_reports_original_line_count_when_truncated";
          "truncate_middle_bytes_handles_utf8_content";
          "truncates_across_multiple_under_limit_texts_and_reports_omitted";
          "truncate_function_output_items_with_policy_discards_empty_text";
          "formatted_text_output_reuses_owned_items_under_limit";
          "formatted_text_output_preserves_empty_leading_text_behavior";
          "formatted_mixed_output_budgets_text_and_audio_in_order";
          "formatted_mixed_output_preserves_encrypted_content";
          "truncate_function_output_items_with_policy_omits_audio_over_budget";
          "repeated_file_audio_and_text_share_one_output_budget";
          "truncate_function_output_items_with_policy_charges_audio_against_byte_budget";
          "formatted_text_output_merges_all_text_for_token_budget";
          "byte_count_conversion_clamps_non_positive_values";
          "boundary_formatters_normalize_input_and_remap_truncated_text";
          "owned_mixed_output_moves_a_preserved_image_across_text_truncation";
          "measured_tool_output_keeps_charges_paired_with_retained_clips"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/path-uri"; gf_path = "utils/path-uri/src/api_path_string_tests.rs";
      gf_tests =
        [ "renders_native_paths_from_shared_cases";
          "relative_api_path_serializes_and_deserializes_unchanged";
          "relative_api_path_is_invalid_when_converted_to_a_path_uri";
          "other_non_absolute_api_paths_cannot_be_converted_to_path_uris";
          "infers_absolute_path_conventions_from_api_text";
          "converts_absolute_api_paths_using_the_inferred_convention";
          "resolves_legacy_paths_against_executor_context";
          "rejects_legacy_paths_without_executor_context";
          "ambiguous_absolute_api_paths_preserve_their_inferred_convention";
          "converts_native_api_path_to_inferred_absolute_path";
          "foreign_absolute_syntax_deserializes_without_host_interpretation";
          "from_path_preserves_foreign_absolute_path_for_uri_conversion";
          "renders_an_absolute_path_using_the_host_convention";
          "renders_native_non_unicode_windows_fallback_lossily";
          "serializes_and_deserializes_as_a_string";
          "inferred_unc_paths_accept_forward_and_mixed_slashes_on_every_host";
          "double_slash_posix_paths_require_an_explicit_convention";
          "exact_native_text_preserves_file_identity"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/path-uri"; gf_path = "utils/path-uri/src/config_path_tests.rs";
      gf_tests =
        [
          "configuration_paths_resolve_with_the_supplied_platform_and_home";
          "configuration_paths_reject_ambiguous_or_lossy_denials";
          "glob_resolution_rejects_metacharacters_in_used_directory_facts";
          "glob_directory_validation_rejects_posix_escape_characters"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/path-uri"; gf_path = "utils/path-uri/src/environment_path_uri_tests.rs";
      gf_tests =
        [ "registered_files_round_trip_without_using_the_readers_platform";
          "registrations_and_chat_names_are_distinct";
          "file_readers_check_the_target_not_the_routing_host";
          "reject_ambiguous_or_malformed_references_before_url_normalization";
          "windows_roots_have_one_spelling";
          "equivalent_paths_have_one_file_key"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/path-uri"; gf_path = "utils/path-uri/src/platform_tests.rs";
      gf_tests =
        [ "platform_metadata_preserves_missing_and_unrecognized_values";
          "path_convention_is_derived_from_platform";
          "native_platform_matches_current_process_metadata"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/path-uri"; gf_path = "utils/path-uri/src/tests.rs";
      gf_tests =
        [ "native_parent_segments_are_not_stable_file_urls";
          "native_byte_joins_preserve_foreign_posix_filenames";
          "join_native_no_dotdot_checks_components_using_the_base_convention";
          "file_uri_round_trips_an_absolute_path";
          "non_native_uri_io_conversion_is_invalid_input";
          "windows_uri_native_conversion_rejects_encoded_separators";
          "file_uri_parses_a_windows_path_on_any_host";
          "file_uri_normalizes_windows_drive_letter_case";
          "path_uri_equality_and_hashing_follow_path_convention";
          "infers_path_conventions_from_uri_shape";
          "path_convention_splits_absolute_relative_and_bare_path_text";
          "drive_shaped_posix_uri_is_intentionally_inferred_as_windows";
          "inferred_native_path_string_uses_the_inferred_convention";
          "relative_path_from_is_host_independent";
          "relative_path_from_treats_fallback_uris_as_opaque";
          "file_uri_falls_back_for_windows_prefixes_without_a_uri_representation";
          "file_uri_fallback_round_trips_non_unicode_windows_paths";
          "file_uri_falls_back_for_posix_paths_with_null_bytes";
          "ordinary_bad_path_uri_is_not_decoded_as_a_fallback";
          "malformed_bad_path_uris_are_rejected";
          "structurally_valid_bad_path_uri_with_invalid_native_payload_fails_conversion";
          "bad_path_uris_are_opaque_to_lexical_operations";
          "file_uri_parses_a_posix_path_on_any_host";
          "file_uri_preserves_paths_that_resemble_windows_paths";
          "file_uri_accepts_non_utf8_posix_paths";
          "file_uri_round_trips_literal_percent_characters";
          "host_windows_paths_round_trip_through_file_uris";
          "file_uri_round_trips_windows_unc_paths";
          "file_uri_retains_unc_authority";
          "file_uri_spelling_aliases_have_one_canonical_form";
          "unsupported_schemes_are_rejected_at_construction";
          "path_uri_serializes_as_a_string";
          "path_uri_rejects_native_absolute_paths_during_deserialization";
          "path_uri_rejects_relative_native_paths";
          "path_uri_rejects_relative_strings_during_deserialization";
          "unsupported_scheme_is_rejected_during_deserialization";
          "known_path_uris_reject_queries_and_fragments";
          "path_uris_reject_encoded_null_bytes";
          "encoded_filename_characters_round_trip_without_becoming_uri_metadata";
          "double_encoded_separator_remains_filename_text";
          "basename_uses_decoded_uri_segments";
          "path_buf_uses_the_inferred_native_spelling";
          "parent_stops_at_posix_drive_and_unc_roots";
          "ancestors_include_self_and_stop_at_native_path_roots";
          "join_normalizes_relative_uri_segments";
          "join_descendant_uses_the_base_path_convention";
          "join_descendant_rejects_non_descendant_paths";
          "join_replaces_posix_absolute_path";
          "join_keeps_canonicalized_posix_double_slash_paths_hierarchical";
          "join_normalizes_absolute_parent_segments";
          "absolute_windows_paths_round_trip";
          "windows_namespace_normalization_preserves_opaque_paths";
          "join_absolute_parent_segments_stop_at_native_path_roots";
          "join_collapses_redundant_absolute_separators";
          "join_replaces_windows_absolute_path";
          "windows_relative_paths_accept_both_separators";
          "join_windows_root_relative_path_preserves_drive_or_share";
          "join_resolves_windows_same_drive_relative_path";
          "join_rejects_windows_other_drive_relative_path";
          "join_parent_segments_preserve_windows_drive_or_share_anchor";
          "join_rejects_null_paths";
          "join_uses_the_base_uri_path_convention";
          "starts_with_uses_uri_segment_boundaries";
          "overlaps_uses_lexical_containment";
          "lexical_depth_counts_validated_nonempty_segments";
          "to_url_returns_the_validated_url";
          "relative_and_absolute_paths_preserve_the_same_filename"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/string"; gf_path = "utils/string/src/json.rs";
      gf_tests =
        [ "to_ascii_json_string_escapes_non_ascii_strings";
          "bounded_json_counts_utf8_output_bytes"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/string"; gf_path = "utils/string/src/lib.rs";
      gf_tests =
        [ "find_uuids_finds_multiple"; "find_uuids_ignores_invalid";
          "find_uuids_handles_non_ascii_without_overlap";
          "sanitize_metric_tag_value_trims_and_fills_unspecified";
          "sanitize_metric_tag_value_replaces_invalid_chars";
          "normalize_markdown_hash_location_suffix_converts_single_location";
          "normalize_markdown_hash_location_suffix_converts_ranges"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
    { gf_crate = "utils/string"; gf_path = "utils/string/src/truncate/tests.rs";
      gf_tests =
        [ "split_string_works"; "split_string_handles_empty_string";
          "split_string_only_keeps_prefix_when_tail_budget_is_zero";
          "split_string_only_keeps_suffix_when_prefix_budget_is_zero";
          "split_string_handles_overlapping_budgets_without_removal";
          "split_string_respects_utf8_boundaries";
          "truncate_with_token_budget_returns_original_when_under_limit";
          "truncate_with_token_budget_reports_truncation_at_zero_limit";
          "truncate_middle_tokens_handles_utf8_content";
          "truncate_middle_tokens_keeps_partial_characters_out_of_both_ends";
          "truncate_middle_bytes_handles_utf8_content";
          "truncate_middle_with_marker_enforces_the_total_byte_limit";
          "truncate_middle_with_marker_preserves_utf8_boundaries";
          "truncate_middle_with_marker_returns_input_that_fits";
          "truncate_middle_with_marker_keeps_a_prefix_when_the_marker_does_not_fit"; ];
      gf_async = [  ];
      gf_ignored = [  ] };
  ]

let utils_test_total = total_tests utils_golden_files (* 210 *)
let utils_async_total = async_total utils_golden_files (* 0 *)
let utils_ignored_total = ignored_total utils_golden_files (* 1 *)
let utils_file_total = List.length utils_golden_files (* 18 *)
let utils_test_cases = to_test_cases utils_golden_files

let utils_crate_audit =
  List.map
    (fun crate -> (crate, crate_count utils_golden_files crate))
    [ "utils/path-uri"; "utils/absolute-path";
      "utils/output-truncation"; "utils/string"; "secrets";
      "utils/model-facing-id"; "utils/json-equality" ]
(* = path-uri 98, absolute-path 35, output-truncation 25,
     string 24, secrets 12, model-facing-id 10,
     json-equality 6 *)

(* Full protocol-track registry after round 18:
   1,036 owned crates (r14) + 267 state (part 1)
   + 210 utils-adjacent (here) = 1,513 tests. *)
let protocol_track_test_total =
  Codex_state_crate_goldens.owned_crate_total_with_state
  + utils_test_total

let all_protocol_track_cases =
  Codex_goldens_runner_sdk_samples.all_test_cases
  @ Codex_state_crate_goldens.state_test_cases
  @ utils_test_cases

(* Combined runner body: round-16 libtest semantics over
   the full 1,513-case registry with an injected verdict
   oracle; the single #[ignore]d absolute-path test is
   named here so the deferred pass can gate it exactly
   (libtest skips it unless --ignored/--include-ignored,
   which round 16 models via ro_include_ignored for
   writer tests; this name is the non-writer ignored
   case). Not run this round (hard rule). *)
let utils_ignored_names =
  List.concat_map
    (fun f -> List.map (fun n -> (f.gf_path, n)) f.gf_ignored)
    utils_golden_files

let run_all_protocol_track_goldens options oracle =
  Codex_goldens_runner_sdk_samples.run_test_suite options oracle
    all_protocol_track_cases

let run_utils_goldens options oracle =
  Codex_goldens_runner_sdk_samples.run_test_suite options oracle
    utils_test_cases
