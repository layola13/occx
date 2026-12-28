(* Protocol round 14, part 4: crate goldens registry (T2
   protocol, 2026-12-23; transcription only, hard rule: the
   goldens are registered and their verdict semantics
   transcribed, NOT executed).

   Upstream: the unit-test surface of the four crates this
   track owns -- protocol (399 tests), history (44), rollout
   (199), app-server-protocol (394) at 52baeae. Rounds 12/13
   transcribed verdict functions for the app-server-protocol
   schema goldens (precomputed exports, schema fixtures,
   export user verification, export.rs, experimental_api
   derive). This module registers the remaining crate test
   surface by file so coverage is auditable name by name,
   and transcribes the shared golden-assertion semantics
   (assert_eq panic wording, snapshot diff shape, ignored
   writer tests, env-gated fixture regeneration) the
   verdict functions in earlier rounds rely on.

   Reuse (iron rule): verdict shapes reuse round-12/13
   golden_verdict conventions; ococ has no codex crate test
   surface to copy; no dune dependency on the ococ library.
   Behaviour stays unexecuted until the hard rule lifts. *)

type golden_verdict = (unit, string) result

let golden_assert cond message = if cond then Ok () else Error message

(* Rust assert_eq! panic wording (core::panicking::assert_failed):
   assertion `left == right` failed: {message}
     left: {left:?}
    right: {right:?} *)
let assert_eq_panic ~left ~right message =
  Printf.sprintf "assertion `left == right` failed: %s\n  left: %s\n right: %s"
    message left right

let golden_assert_eq ~left ~right message =
  if left = right then Ok () else Error (assert_eq_panic ~left ~right message)

(* assert! panic wording with a message. *)
let assert_panic message =
  Printf.sprintf "assertion failed: %s" message

(* Snapshot/golden file comparison classification shared by
   schema_fixtures and precomputed exports: identical,
   missing generated, missing fixture, content differs with
   the first differing line (1-based) for the diff header. *)
type golden_compare =
  | Golden_identical
  | Golden_missing_generated
  | Golden_missing_fixture
  | Golden_differs of int (* first differing line, 1-based *)

let golden_compare_contents ~generated ~fixture =
  match (generated, fixture) with
  | None, None -> Golden_identical
  | None, Some _ -> Golden_missing_generated
  | Some _, None -> Golden_missing_fixture
  | Some g, Some f ->
      if g = f then Golden_identical
      else
        let gl = String.split_on_char '\n' g in
        let fl = String.split_on_char '\n' f in
        let rec go line = function
          | [], [] -> Golden_differs line
          | [], _ | _, [] -> Golden_differs line
          | a :: ar, b :: br ->
              if a = b then go (line + 1) (ar, br)
              else Golden_differs line
        in
        go 1 (gl, fl)

(* Env-gated fixture regeneration (schema_fixtures.rs):
   CODEX_APP_SERVER_SCHEMA_FIXTURES=1 rewrites fixtures,
   CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL=1 selects the
   experimental tree; the writer test is #[ignore]d so a
   plain cargo test never rewrites goldens. *)
let schema_fixtures_env = "CODEX_APP_SERVER_SCHEMA_FIXTURES"
let schema_experimental_env = "CODEX_APP_SERVER_SCHEMA_EXPERIMENTAL"

let golden_writer_enabled env_value =
  match env_value with Some "1" -> true | _ -> false

type crate_golden_file = {
  cgf_crate : string;
  cgf_path : string;
  cgf_tests : string list;
}

let crate_golden_files =
  [
    { cgf_crate = "protocol"; cgf_path = "protocol/src/account.rs";
      cgf_tests =
        [ 
        "business_plan_types_use_expected_wire_names";
        "plan_family_helpers_group_business_variants_with_existing_plans";
        "workspace_account_helper_includes_business_workspace_plans";
        "auth_plan_type_converts_to_account_plan_type";
        "industry_consumption_plans_keep_their_skus_as_workspaces"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/agent_path.rs";
      cgf_tests =
        [ 
        "root_has_expected_name"; "morpheus_has_expected_name"; "join_builds_child_paths";
        "resolve_supports_relative_and_absolute_references";
        "invalid_names_and_paths_are_rejected"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/approvals.rs";
      cgf_tests =
        [ 
        "guardian_assessment_action_deserializes_command_shape";
        "guardian_assessment_action_round_trips_execve_shape"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/auth.rs";
      cgf_tests = [ "plan_type_deserializes_raw_aliases" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/capabilities_tests.rs";
      cgf_tests = [ "environment_capability_root_accepts_foreign_file_uri" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/config_types.rs";
      cgf_tests =
        [ 
        "web_search_mode_restrictions_never_expand_either_mode";
        "apply_mask_can_clear_optional_fields";
        "mode_kind_deserializes_alias_values_to_default";
        "approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent";
        "profile_v2_name_rejects_paths_and_empty_names";
        "tui_visible_collaboration_modes_match_mode_kind_visibility";
        "web_search_location_merge_prefers_overlay_values";
        "web_search_tool_config_merge_prefers_overlay_values"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/context_window_id_tests.rs";
      cgf_tests = [ "restores_allocations_from_the_window_generator" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/conversation_start_params_tests.rs";
      cgf_tests = [ "realtime_start_debug_redacts_text_and_transport" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/error_tests.rs";
      cgf_tests =
        [ 
        "codex_err_debug_preserves_legacy_shape";
        "retryability_preserves_error_details_distinctions";
        "retry_delay_distinguishes_server_advice_backoff_and_terminal_errors";
        "usage_limit_reached_error_formats_plus_plan";
        "usage_limit_reached_error_formats_rate_limit_reached_types";
        "server_overloaded_maps_to_protocol";
        "sandbox_denied_uses_aggregated_output_when_stderr_empty";
        "sandbox_denied_reports_both_streams_when_available";
        "sandbox_denied_reports_stdout_when_no_stderr";
        "to_error_event_handles_response_stream_failed";
        "sandbox_denied_reports_exit_code_when_no_output_available";
        "usage_limit_reached_error_formats_free_plan";
        "usage_limit_reached_error_formats_go_plan";
        "usage_limit_reached_error_formats_default_when_none";
        "usage_limit_reached_error_formats_team_plan";
        "usage_limit_reached_error_formats_business_plan_without_reset";
        "usage_limit_reached_error_formats_self_serve_business_prolite_plan";
        "usage_limit_reached_error_formats_self_serve_business_usage_based_plan";
        "usage_limit_reached_error_formats_enterprise_cbp_usage_based_plan";
        "usage_limit_reached_error_formats_default_for_other_plans";
        "usage_limit_reached_error_formats_pro_plan_with_reset";
        "usage_limit_reached_error_hides_upsell_for_non_codex_limit_name";
        "usage_limit_reached_includes_minutes_when_available";
        "unexpected_status_non_html_is_unchanged";
        "unexpected_status_uses_user_message_and_preserves_response_context";
        "unexpected_status_prefers_error_message_when_present";
        "unexpected_status_truncates_long_body_with_ellipsis";
        "unexpected_status_includes_cf_ray_and_request_id";
        "unexpected_status_includes_identity_auth_details";
        "usage_limit_reached_includes_hours_and_minutes";
        "usage_limit_reached_includes_days_hours_minutes";
        "usage_limit_reached_less_than_minute"; "usage_limit_reached_with_promo_message"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/exec_output_tests.rs";
      cgf_tests =
        [ 
        "test_utf8_shell_output"; "test_cp1251_shell_output"; "test_cp866_shell_output";
        "test_windows_1252_smart_decoding"; "test_smart_decoding_improves_over_lossy_utf8";
        "test_mixed_ascii_and_legacy_encoding"; "test_pure_latin1_shell_output";
        "test_invalid_bytes_still_fall_back_to_lossy"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/items.rs";
      cgf_tests =
        [ 
        "sleep_extension_item_preserves_type_and_kind";
        "user_message_item_extracts_audio_attachments";
        "plugin_relative_paths_use_safe_wire_shape";
        "hook_prompt_roundtrips_multiple_fragments";
        "hook_prompt_parses_legacy_single_hook_run_id"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/mcp.rs";
      cgf_tests =
        [ 
        "node_repl_backed_tool_recognizes_namespaces_and_legacy_names";
        "client_mcp_extensions_for_mcp_servers_excludes_client_only_extensions";
        "resource_size_deserializes_without_narrowing"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/models.rs";
      cgf_tests =
        [ 
        "base_instructions_preserve_provenance_and_accept_legacy_rollouts";
        "plaintext_agent_message_content_rejects_mixed_encrypted_content";
        "response_input_message_conversion_preserves_phase";
        "response_item_passthrough_metadata_round_trips_and_stamps_turn_ids";
        "response_item_id_getter_and_setter"; "image_detail_roundtrips_all_wire_values";
        "sandbox_permissions_helpers_match_documented_semantics";
        "convert_mcp_content_to_items_preserves_data_urls";
        "response_item_parses_image_generation_call";
        "response_item_parses_image_generation_call_without_revised_prompt";
        "additional_permission_profile_is_empty_when_all_fields_are_none";
        "additional_permission_profile_is_not_empty_when_field_is_present_but_nested_empty";
        "permission_profile_round_trip_preserves_glob_scan_max_depth";
        "permission_profile_round_trip_preserves_ambiguous_native_denies";
        "permission_profile_deserializes_legacy_rollout_shape";
        "permission_profile_presets_match_legacy_defaults";
        "permission_profile_round_trip_preserves_disabled_sandbox";
        "disabled_permission_profile_ignores_runtime_network_policy";
        "permission_profile_from_runtime_permissions_preserves_external_sandbox";
        "permission_profile_from_runtime_permissions_preserves_unrestricted_managed_network";
        "permission_profile_round_trip_preserves_external_sandbox";
        "file_system_permissions_with_glob_scan_depth_uses_canonical_json";
        "file_system_permissions_rejects_zero_glob_scan_depth";
        "convert_mcp_content_to_items_builds_data_urls_when_missing_prefix";
        "tool_audio_references_round_trip_in_the_responses_wire_shape";
        "convert_mcp_audio_content_builds_data_urls_and_preserves_existing_data_urls";
        "convert_mcp_content_to_items_converts_text_without_media";
        "function_call_output_content_items_to_text_joins_text_segments";
        "function_call_output_content_items_to_text_ignores_blank_text_and_media";
        "function_call_output_body_to_text_returns_plain_text_content";
        "function_call_output_body_to_text_uses_content_item_fallback";
        "function_call_deserializes_optional_namespace";
        "paired_function_call_output_preserves_existing_wire_shape";
        "named_unpaired_function_call_output_round_trips_without_call_id";
        "function_call_preserves_empty_encrypted_function_args";
        "render_command_prefix_list_sorts_by_len_then_total_len_then_alphabetical";
        "render_command_prefix_list_limits_output_to_max_prefixes";
        "format_allow_prefixes_limits_output"; "serializes_success_as_plain_string";
        "serializes_failure_as_string"; "converts_unstructured_mcp_content_to_items";
        "preserves_structured_and_unstructured_mcp_content";
        "equivalent_mcp_json_fallbacks_leave_a_text_payload";
        "mixed_mcp_output_keeps_distinct_or_annotated_text_and_errors";
        "serializes_image_outputs_as_array"; "serializes_audio_outputs_as_array";
        "serializes_custom_tool_image_outputs_as_array";
        "serializes_encrypted_function_output_content_as_array";
        "preserves_existing_image_data_urls";
        "preserves_original_detail_metadata_on_mcp_images";
        "preserves_standard_detail_metadata_on_mcp_images";
        "deserializes_array_payload_into_items";
        "deserializes_encrypted_array_payload_into_items"; "deserializes_compaction_alias";
        "deserializes_context_compaction"; "serializes_compaction_trigger_without_payload";
        "deserializes_compaction_trigger_without_payload";
        "deserializes_legacy_ghost_snapshot_as_other"; "roundtrips_web_search_call_actions";
        "tool_search_call_roundtrips"; "tool_search_output_roundtrips";
        "tool_search_server_items_allow_null_call_id"; "local_image_open_tag_preserves_path"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models.rs";
      cgf_tests =
        [ 
        "legacy_shell_model_metadata_deserializes_as_unified_exec";
        "model_messages_deserialize_without_optional_sections";
        "model_messages_share_text_across_fields_and_decodes";
        "apps_messages_preserve_nullable_and_literal_wire_values";
        "send_user_message_async_description_preserves_missing_null_and_empty_values";
        "spawn_agent_messages_preserve_sparse_and_empty_values";
        "approval_messages_preserve_missing_and_empty_values";
        "auto_review_messages_preserve_missing_and_empty_values";
        "permission_messages_preserve_missing_and_empty_values";
        "permission_messages_preserve_sparse_wire_values";
        "multi_agent_messages_preserve_missing_and_empty_values";
        "collaboration_mode_messages_preserve_missing_and_empty_values";
        "reasoning_effort_accepts_known_and_custom_values";
        "reasoning_effort_rejects_empty_values";
        "reasoning_effort_json_schema_is_an_open_string";
        "models_response_promotes_legacy_base_instructions";
        "models_response_rejects_model_without_instruction_source";
        "models_response_serializes_literal_legacy_base_instructions";
        "persistent_deadline_renewal_requires_a_positive_catalog_interval";
        "models_response_ignores_a_malformed_intelligent_ui_guide";
        "models_response_prefers_template_and_preserves_message_siblings";
        "model_info_defaults_availability_nux_to_none_when_omitted";
        "model_info_preserves_independent_skill_tool_options";
        "model_info_round_trips_skill_catalog_layout";
        "model_info_preserves_multi_agent_code_mode_presence";
        "model_info_preserves_code_mode_all_tools_schema_presence";
        "model_info_preserves_pathless_host_skills_override";
        "model_info_deserializes_multi_agent_reasoning_effort";
        "model_info_deserializes_optional_upgrade_retirement_at";
        "model_info_preserves_explicit_apps_guidance_opt_out";
        "model_info_deserializes_known_tool_mode";
        "model_info_treats_unknown_tool_mode_as_omitted";
        "model_info_treats_unknown_multi_agent_version_as_omitted";
        "resolved_context_window_prefers_context_window";
        "resolved_context_window_falls_back_to_max_context_window";
        "model_context_window_limits_preserve_their_distinct_meanings";
        "model_preset_preserves_availability_nux";
        "model_access_programs_preserve_explicit_selection_availability";
        "model_preset_supports_fast_mode_from_service_tiers";
        "service_tier_for_request_omits_explicit_default_tier";
        "service_tier_for_request_preserves_flex_without_catalog_support";
        "service_tier_for_request_filters_unsupported_tiers"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/permission_profile_intersection_tests.rs";
      cgf_tests =
        [ 
        "effective_workspace_intersection_preserves_network_metadata_and_temp";
        "exact_denies_nested_read_carveouts_and_reopened_writes_are_preserved";
        "temporary_directory_restrictions_fail_closed";
        "identical_unrestricted_and_disabled_profiles_keep_existing_enforcement";
        "unsupported_unresolved_and_optional_policy_shapes_fail_closed";
        "canonical_grants_cannot_escape_through_readable_or_writable_symlinks";
        "resume_keeps_metadata_link_entries_without_sealing_siblings";
        "resume_protects_a_project_target_when_tmpdir_is_bound_at_launch";
        "shared_slash_tmp_compares_physical_grants_and_keeps_temp_provenance";
        "macos_system_path_aliases_share_the_same_physical_permissions"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/permission_profile_snapshot_tests.rs";
      cgf_tests = [ "executor_profile_root_case_changes_update_snapshot" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/permissions_tests.rs";
      cgf_tests =
        [ 
        "writable_roots_protect_gitdir_target_outside_alias_root";
        "permission_paths_preserve_native_strings_across_path_conventions";
        "writable_root_presence_matches_materialized_roots";
        "permission_paths_preserve_native_slash_unc_strings";
        "native_ambiguous_permission_paths_keep_deny_semantics";
        "uri_matcher_resolves_selected_executor_paths";
        "uri_matcher_uses_validated_native_components_for_precedence";
        "uri_matcher_fails_closed_without_executor_roots_or_lexical_paths";
        "uri_deny_and_metadata_matcher_use_executor_paths";
        "posix_deny_globs_match_literal_backslashes_on_any_host";
        "uri_deny_globs_use_executor_home";
        "unknown_special_paths_are_ignored_by_legacy_bridge";
        "workspace_write_ignores_slash_tmp_special_path_but_preserves_literal_path";
        "writable_roots_proactively_protect_missing_dot_codex";
        "preserving_mutable_paths_normalizes_top_level_aliases_consistently";
        "preserving_writable_roots_cannot_be_rebound_during_projection";
        "legacy_workspace_write_projection_preserves_symbolic_project_root";
        "legacy_current_working_directory_special_path_deserializes_as_project_roots";
        "writable_roots_skip_default_metadata_when_explicit_user_rule_exists";
        "filesystem_policy_blocks_protected_metadata_path_writes_by_default";
        "legacy_workspace_write_projection_accepts_relative_cwd";
        "effective_runtime_roots_preserve_symlinked_paths";
        "project_roots_special_path_preserves_symlinked_root";
        "writable_roots_preserve_symlinked_protected_subpaths";
        "metadata_walk_distinguishes_repeated_links_from_cycles";
        "writable_roots_preserve_explicit_symlinked_carveouts_under_symlinked_roots";
        "writable_roots_preserve_explicit_symlinked_carveouts_that_escape_root";
        "writable_roots_preserve_explicit_symlinked_carveouts_that_alias_root";
        "tmpdir_special_path_preserves_symlinked_tmpdir";
        "resolve_access_for_local_path_with_cwd_uses_most_specific_entry";
        "split_only_nested_carveouts_need_direct_runtime_enforcement";
        "legacy_projection_runtime_enforcement_ignores_entry_order";
        "missing_symbolic_metadata_carveouts_need_direct_runtime_enforcement";
        "compatibility_writable_roots_preserve_the_output_only_fallback";
        "root_write_with_read_only_child_is_not_full_disk_write";
        "root_deny_does_not_materialize_as_unreadable_root";
        "explicit_readable_roots_are_available_under_full_disk_read";
        "root_deny_covers_windows_drives_but_not_the_reverse";
        "duplicate_root_deny_prevents_full_disk_write_access";
        "same_specificity_write_override_keeps_full_disk_write_access";
        "with_additional_readable_roots_skips_existing_effective_access";
        "with_additional_writable_roots_skips_existing_effective_access";
        "with_additional_writable_roots_adds_new_root";
        "materialize_project_roots_with_workspace_roots_expands_exact_and_glob_entries";
        "workspace_write_with_extra_root_protects_metadata";
        "file_system_access_mode_orders_by_conflict_precedence";
        "legacy_bridge_preserves_explicit_deny_entries";
        "preserving_deny_entries_keeps_unrestricted_policy_enforceable";
        "exact_path_and_descendants_are_denied";
        "native_read_deny_matching_uses_uri_matcher_semantics";
        "literal_patterns_and_globs_are_denied"; "glob_patterns_deny_matching_paths";
        "glob_patterns_do_not_cross_path_separators";
        "globstar_patterns_deny_root_and_nested_matches";
        "unclosed_character_classes_match_literal_brackets"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/protocol.rs";
      cgf_tests =
        [ 
        "old_turn_started_records_have_no_root_attribution";
        "review_decision_denied_round_trip"; "hook_builtin_classification_stays_internal";
        "feature_thread_source_serializes_as_its_app_owned_label";
        "session_meta_normalizes_legacy_dynamic_tools";
        "session_source_from_startup_arg_maps_known_values";
        "inter_agent_communication_response_input_item_preserves_commentary_phase";
        "queued_encrypted_inter_agent_communication_renders_message_envelope";
        "session_source_from_startup_arg_normalizes_custom_values";
        "session_source_restriction_product_defaults_non_subagent_sources_to_codex";
        "session_source_restriction_product_does_not_guess_subagent_products";
        "session_source_restriction_product_maps_custom_sources_to_products";
        "session_source_matches_product_restriction";
        "external_sandbox_reports_full_access_flags"; "read_only_reports_network_access_flags";
        "granular_approval_config_mcp_elicitation_flag_is_field_driven";
        "granular_approval_config_skill_approval_flag_is_field_driven";
        "granular_approval_config_request_permissions_flag_is_field_driven";
        "granular_approval_config_defaults_missing_optional_flags_to_false";
        "restricted_file_system_policy_reports_full_access_from_root_entries";
        "restricted_file_system_policy_treats_root_with_carveouts_as_scoped_access";
        "restricted_file_system_policy_derives_effective_paths";
        "restricted_file_system_policy_treats_read_entries_as_read_only_subpaths";
        "file_system_policy_rejects_legacy_bridge_for_non_workspace_writes";
        "legacy_sandbox_policy_semantics_survive_split_bridge";
        "item_started_event_from_web_search_emits_begin_event";
        "item_started_event_from_non_web_search_emits_no_legacy_events";
        "item_started_event_from_image_generation_emits_begin_event";
        "item_started_event_from_file_change_emits_patch_begin_event";
        "item_started_event_from_mcp_tool_call_emits_begin_event";
        "item_completed_event_from_image_generation_emits_end_event";
        "item_completed_event_from_file_change_emits_patch_end_event";
        "item_completed_event_from_mcp_tool_call_emits_end_event";
        "command_execution_item_lifecycle_emits_legacy_exec_events";
        "dynamic_tool_call_item_lifecycle_emits_legacy_dynamic_tool_events";
        "review_mode_item_completion_emits_legacy_events_with_ids";
        "item_started_event_requires_started_at_ms";
        "item_completed_event_defaults_missing_completed_at_ms";
        "review_mode_events_deserialize_legacy_payloads";
        "rollback_failed_error_does_not_affect_turn_status";
        "active_turn_not_steerable_error_does_not_affect_turn_status";
        "generic_error_affects_turn_status";
        "misalignment_explanation_and_steer_are_never_serialized_into_error_events";
        "realtime_conversation_started_event_uses_realtime_session_id";
        "realtime_voice_list_is_stable"; "user_input_text_serializes_empty_text_elements";
        "user_message_event_serializes_empty_metadata_vectors";
        "user_message_event_deserializes_without_image_detail_fields";
        "user_message_item_legacy_event_preserves_attachments";
        "audio_only_user_message_has_placeholder_preview";
        "file_only_user_message_has_placeholder_preview";
        "turn_complete_event_deserializes_without_client_turn_id";
        "turn_aborted_event_deserializes_without_turn_id";
        "session_meta_defaults_legacy_history_mode";
        "turn_context_item_deserializes_without_summary";
        "turn_context_item_deserializes_legacy_on_failure_as_on_request";
        "turn_context_item_normalizes_legacy_permissions_and_writes_profile_only";
        "serialize_event"; "deserialize_legacy_session_configured_event_uses_sandbox_policy";
        "vec_u8_as_base64_serialization_and_deserialization";
        "serialize_mcp_startup_update_event"; "serialize_mcp_startup_complete_event";
        "token_usage_info_new_or_append_updates_context_window_when_provided";
        "token_usage_info_new_or_append_preserves_context_window_when_not_provided"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/realtime_tests.rs";
      cgf_tests = [ "frame_roundtrips_and_requires_a_voice_payload" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/request_country_tests.rs";
      cgf_tests =
        [ 
        "request_country_preserves_tor_marker"; "request_country_rejects_malformed_values"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/request_user_input_tests.rs";
      cgf_tests =
        [ 
        "request_user_input_event_defaults_legacy_missing_is_blocking_to_true";
        "live_reply_ids_do_not_cross_the_wire"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/response_item_id_tests.rs";
      cgf_tests =
        [ 
        "creates_prefixed_ids_with_explicit_suffix"; "accepts_server_ids_verbatim";
        "deserializes_arbitrary_ids_as_strings";
        "structured_ids_round_trip_but_raw_items_only_accept_strings";
        "recognizes_non_empty_prefix_and_suffix"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/sanitized_git_url_tests.rs";
      cgf_tests =
        [ 
        "removes_https_username_and_password";
        "http_query_and_fragment_are_outside_the_authority";
        "non_http_credentials_can_contain_query_and_fragment_delimiters";
        "removes_https_username_without_password"; "removes_percent_encoded_credentials";
        "removes_file_url_credentials"; "sanitizes_remote_helper_urls";
        "sanitizes_deeply_nested_remote_helpers_without_recursion";
        "rejects_remote_helper_command_payloads"; "preserves_percent_encoded_path_delimiters";
        "preserves_git_ssh_username"; "removes_ssh_password_for_git_username";
        "removes_other_ssh_usernames"; "sanitizes_scp_style_ipv6_remotes_with_usernames";
        "preserves_opaque_scp_style_ipv6_paths";
        "rejects_malformed_urls_without_exposing_input";
        "deserialization_sanitizes_credentials"; "preserves_https_remote_without_credentials";
        "git_info_deserialization_sanitizes_legacy_remote_credentials";
        "git_info_deserialization_discards_malformed_legacy_remote";
        "git_info_deserialization_accepts_missing_repository_url";
        "git_info_deserialization_accepts_null_repository_url"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/session_id.rs";
      cgf_tests = [ "test_session_id_default_is_not_zeroes"; "converts_to_and_from_thread_id" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/shell_environment.rs";
      cgf_tests =
        [ 
        "core_inherit_preserves_windows_startup_vars_case_insensitively";
        "create_env_inserts_pathext_on_windows_when_missing";
        "core_inherit_preserves_non_windows_core_vars_case_insensitively"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/shell_environment_tests.rs";
      cgf_tests =
        [ 
        "tool_call_id_replaces_platform_equivalent_names";
        "non_inheritable_environment_is_removed_after_policy_overrides";
        "command_scrubber_removes_names_from_real_child_environment"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/thread_id.rs";
      cgf_tests = [ "test_thread_id_default_is_not_zeroes" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/models/configuration_update_tests.rs";
      cgf_tests =
        [ 
        "configuration_update_round_trips_without_message_fields";
        "configuration_update_preserves_model_defined_effort"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/models/executed_tool_calls_tests.rs";
      cgf_tests =
        [ 
        "result_metadata_comparison_tracks_raw_values_and_call_bindings";
        "metadata_byte_count_matches_serialized_fields";
        "model_arguments_cannot_forge_executed_tool_call_truncation";
        "tool_call_completeness_is_host_only_and_fail_closed";
        "tool_result_source_snapshots_replace_atomically";
        "tool_result_metadata_is_host_only_and_redacted_without_a_per_result_limit";
        "projected_tool_result_preserves_only_eligible_fields_within_receiver_limits";
        "projected_tool_result_rejects_ineligible_results";
        "wire_budget_helpers_preserve_resource_evidence_markers_and_small_values";
        "message_budget_keeps_smaller_resource_evidence_when_larger_evidence_must_be_shed";
        "message_budget_drops_only_the_sources_needed_to_fit";
        "message_budget_removes_generic_fields_before_resources_in_the_same_output";
        "message_budget_preserves_call_inventory_when_arguments_are_truncated";
        "message_budget_carries_argument_savings_across_outputs";
        "inventory_loss_still_clears_completeness";
        "result_metadata_shedding_keeps_smaller_results_within_one_output"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/models/item_metadata_tests.rs";
      cgf_tests =
        [ 
        "content_kinds_round_trip_without_restricting_future_values";
        "malformed_content_kinds_do_not_prevent_loading_response_item";
        "malformed_content_token_counts_do_not_prevent_loading_response_item";
        "content_token_counts_are_not_replayed_into_requests"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models/access_programs_tests.rs";
      cgf_tests =
        [ 
        "unknown_programs_do_not_hide_known_choices_or_change_the_wire_shape";
        "selects_only_advertised_programs_with_blue_preferred"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models/catalog_selection_tests.rs";
      cgf_tests =
        [ 
        "selects_hidden_models_but_only_suggests_visible_names_in_catalog_order";
        "accepts_exactly_the_advertised_efforts"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models/guardian_tests.rs";
      cgf_tests =
        [ 
        "guardian_policy_is_optional_and_tolerates_future_config";
        "guardian_policy_overrides_the_legacy_cua_bit_only_when_present";
        "permission_scope_recognizes_current_and_legacy_tool_names"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models/memento_v2_tests.rs";
      cgf_tests = [ "memento_catalog_round_trip_preserves_sparse_tools_and_explicit_empty" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models/plugins_tests.rs";
      cgf_tests = [ "plugin_messages_preserve_sparse_nested_and_literal_wire_values" ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/openai_models/reasoning_effort_tests.rs";
      cgf_tests =
        [ 
        "resolves_ultra_using_model_override_and_supported_fallbacks";
        "preserves_native_efforts_and_translates_persistent_mode"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/permissions/local_aliases_tests.rs";
      cgf_tests =
        [ 
        "local_aliases_keep_read_only_and_deny_overrides";
        "equivalent_alias_entries_keep_restrictive_precedence";
        "local_metadata_case_aliases_respect_filesystem_and_explicit_grants"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/permissions/target_approved_materialization_tests.rs";
      cgf_tests =
        [ 
        "approved_command_grants_root_metadata_unless_explicitly_denied";
        "linux_root_metadata_writes_inherit_the_root_without_reopening_other_paths";
        "approved_command_discards_other_volume_grants_before_materialization";
        "approved_command_declines_root_or_unresolvable_denials"
        ] };
    { cgf_crate = "protocol"; cgf_path = "protocol/src/permissions/target_tests.rs";
      cgf_tests =
        [ 
        "read_denials_use_target_paths_and_native_glob_semantics";
        "managed_denials_reject_concrete_read_and_write_grants";
        "managed_denials_preserve_native_metadata_read_rejections";
        "malformed_or_unresolvable_denials_fail_closed";
        "slash_tmp_denials_follow_the_executor_convention";
        "full_disk_read_policy_uses_the_executor_convention";
        "remote_workspace_write_keeps_metadata_protected";
        "read_globs_reject_metacharacters_in_home_and_cwd_facts";
        "workspace_globs_fail_closed_on_literal_root_metacharacters_on_every_host";
        "materializing_legacy_home_relative_workspace_denials_removes_all_grants"
        ] };
    { cgf_crate = "history"; cgf_path = "history/src/compaction_checkpoint_tests.rs";
      cgf_tests = [ "latest_checkpoint_keeps_its_own_producer_even_when_unusable" ] };
    { cgf_crate = "history"; cgf_path = "history/src/heartbeat_tests.rs";
      cgf_tests = [ "heartbeat_envelope_newline_preserves_exact_instruction_body" ] };
    { cgf_crate = "history"; cgf_path = "history/src/reconciled_retained_context_tests.rs";
      cgf_tests =
        [ 
        "recovery_preserves_source_identity_acceptance_order_and_checkpoint_gaps";
        "recovery_marks_missing_and_conflicting_orders_incomplete";
        "heartbeat_versions_survive_retention_restore_and_reconciliation"
        ] };
    { cgf_crate = "history"; cgf_path = "history/src/retained_context_tests.rs";
      cgf_tests =
        [ 
        "large_elastic_sender_snapshots_survive_checkpoint_and_rollback";
        "accepted_audio_checkpoint_discards_oversized_and_rolled_back_evidence";
        "retained_evidence_preserves_order_through_recovery_checkpoint_and_rollback";
        "assistant_record_limit_applies_on_capture_and_restore";
        "retained_families_enforce_storage_limits_without_changing_snapshots";
        "recovered_excerpts_obey_record_and_family_limits";
        "legacy_checkpoints_mark_user_messages_incomplete";
        "restored_input_order_accounts_for_surviving_local_sources";
        "accepted_order_survives_delayed_recording_and_checkpoint_replay";
        "adopted_instructions_preserve_local_order_and_rollback_scope"
        ] };
    { cgf_crate = "history"; cgf_path = "history/src/tests.rs";
      cgf_tests =
        [ 
        "legacy_audio_rejection_survives_rollout_rewriting_without_exposing_ids_in_events";
        "accepted_realtime_input_projects_from_the_canonical_response_item";
        "transcript_chunk_projects_from_its_only_model_input";
        "latest_thread_settings_preserve_owned_updates_and_clears";
        "latest_disabled_plugin_ids_falls_back_only_to_latest_turn_context";
        "older_thread_settings_snapshot_defaults_disabled_plugins_to_empty";
        "response_item_envelope_accessors_preserve_item";
        "response_item_rollout_line_preserves_shape";
        "rollout_ids_preserve_allocations_but_responses_ids_are_strings";
        "delivered_assistant_rollout_survives_an_earlier_read_and_rewrite";
        "response_item_envelope_stores_metadata_beside_rollout_payload";
        "response_item_envelope_preserves_harness_authored_configuration_provenance";
        "response_item_envelope_ignores_unknown_harness_metadata_fields";
        "response_item_replacement_history_accepts_legacy_shape";
        "compacted_replacement_history_stores_metadata_in_an_aligned_sidecar";
        "compacted_resume_metadata_presence_round_trips_empty_values";
        "compacted_replacement_history_rejects_misaligned_metadata";
        "compacted_metadata_remains_compatible_with_legacy_response_item_readers";
        "uploaded_audio_round_trips_in_canonical_message_content";
        "rollout_item_variants_preserve_existing_payload_shapes";
        "rollout_item_schema_matches_tagged_payload_and_sibling_metadata";
        "compacted_item_serializes_window_number_and_id";
        "model_id_ordinals_resume_at_the_checkpoint_and_advance_for_local_items";
        "structured_window_ids_round_trip_in_session_metadata_and_compaction";
        "compacted_item_migrates_legacy_numeric_window_id";
        "copied_history_uses_persisted_history_mode";
        "multi_agent_version_uses_newest_present_session_meta_value";
        "multi_agent_version_uses_compaction_metadata_without_turn_context";
        "dynamic_tools_updates_survive_replay_and_explicit_clear"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/compression_tests.rs";
      cgf_tests =
        [ 
        "load_rollout_items_reads_compressed_rollout";
        "full_history_load_preserves_records_and_errors_across_representations";
        "metadata_and_preview_reads_stop_before_invalid_utf8_tail";
        "metadata_and_preview_reads_stop_before_invalid_utf8_compressed_tail";
        "read_session_meta_line_preserves_pre_header_and_error_semantics";
        "rollout_file_from_path_normalizes_compressed_file_names";
        "rollout_file_from_path_hides_compressed_sibling_when_plain_exists";
        "append_rollout_item_materializes_compressed_rollout";
        "search_rollout_matches_uses_logical_path_for_compressed_rollout";
        "compressed_search_preserves_first_visible_snippet_and_no_match";
        "compressed_search_only_reports_stream_errors_before_a_match";
        "compressed_search_stops_between_lines_when_cancelled";
        "worker_compresses_old_active_and_archived_rollouts";
        "worker_waits_for_rollout_maintenance_before_compressing";
        "worker_compresses_archived_fork_chain";
        "worker_skips_unreadable_metadata_without_blocking_other_compression";
        "resume_materializes_compressed_rollout_path";
        "compression_preserves_rollout_permissions";
        "worker_preserves_inherited_acl_through_append";
        "worker_preserves_alternate_group_through_materialization";
        "worker_does_not_leak_temps_for_deletion_protected_rollouts";
        "append_materialization_preserves_compressed_rollout_permissions";
        "persist_temp_file_noclobber_installs_completed_temp";
        "persist_temp_file_noclobber_does_not_replace_existing_destination";
        "compression_preserves_read_only_rollout_permissions";
        "worker_skips_existing_compressed_archived_rollouts";
        "worker_skips_when_fresh_run_marker_exists";
        "worker_interrupted_before_completion_allows_immediate_retry";
        "find_thread_path_by_id_handles_compressed_rollout_filenames";
        "find_thread_path_by_id_ignores_compression_temp_matches";
        "worker_compresses_parallel_cold_candidates_without_skipping_other_publications"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/images_tests.rs";
      cgf_tests =
        [ 
        "identical_user_and_generated_images_share_one_owner_entry";
        "replay_originals_round_trip_in_regular_and_compacted_history";
        "unsupported_images_and_non_user_messages_remain_unchanged";
        "missing_images_become_text_and_malformed_references_still_fail";
        "envelope_only_authorizes_typed_image_slots"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/list_files_tests.rs";
      cgf_tests =
        [ 
        "cwd_filters_preserve_missing_path_fallback";
        "cwd_filters_follow_changed_project_roots_between_rows";
        "sibling_rollout_candidates_prioritize_first_ancestor_at_capacity";
        "dropping_scan_stops_directory_enumeration";
        "updated_candidates_preserve_layout_and_plain_sibling_preference"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/maintenance_tests.rs";
      cgf_tests = [ "dropping_last_guard_releases_lock_with_duplicated_handle" ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/metadata_tests.rs";
      cgf_tests =
        [ 
        "fork_cutoff_distinguishes_logical_parent_from_reverted_rollout";
        "extract_metadata_from_rollout_uses_session_meta";
        "extract_metadata_from_rollout_rejects_unknown_history_mode";
        "extract_metadata_from_rollout_returns_latest_memory_mode";
        "builder_from_items_falls_back_to_filename";
        "backfill_sessions_resumes_from_watermark_and_marks_complete";
        "backfill_sessions_preserves_existing_git_branch_and_fills_missing_git_fields";
        "backfill_sessions_preserves_existing_paginated_memory_mode";
        "backfill_sessions_normalizes_cwd_before_upsert"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/model_context_tests.rs";
      cgf_tests =
        [ 
        "model_context_omits_only_arguments_and_results_for_non_widget_mcp_calls";
        "reverse_model_context_scan_checks_the_line_envelope";
        "model_context_omits_only_command_output";
        "model_context_preserves_the_requested_widget_account";
        "model_context_rejects_missing_arguments_even_when_the_result_is_large";
        "model_context_preserves_function_arguments_with_an_mcp_marker";
        "model_context_keeps_mcp_arguments_until_completion"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/persistence_metrics_tests.rs";
      cgf_tests =
        [ 
        "thread_sampling_is_stable_and_selects_whole_threads";
        "mixed_batch_reports_exact_policy_counts_and_bytes";
        "retained_items_are_byte_identical";
        "turn_measurements_span_batches_and_include_items_before_start";
        "invalid_turn_boundaries_reset_partial_measurements";
        "item_completion_persistence_depends_on_history_mode";
        "projected_items_report_post_projection_bytes";
        "review_mode_persistence_depends_on_history_mode"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/policy_tests.rs";
      cgf_tests =
        [ 
        "legacy_keeps_viewed_image_owner_when_the_transient_event_cannot";
        "paginated_image_generation_preserves_file_reference";
        "legacy_image_generation_preserves_file_reference";
        "inline_image_generation_result_is_preserved"; "mcp_history_omits_auth_challenges";
        "paginated_mcp_arguments_use_encoded_bytes_and_preserve_widget_account_checks";
        "paginated_mcp_caps_arguments_and_results_independently";
        "paginated_mcp_keeps_links_and_account_mismatches_in_large_calls";
        "paginated_mcp_bounds_errors_without_a_result"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/recorder_tests.rs";
      cgf_tests =
        [ 
        "append_repair_terminates_nonempty_rollout_tail";
        "opening_existing_rollout_preserves_modified_time";
        "open_log_file_materializes_rollout_when_acl_denies_timestamp_changes";
        "state_db_init_backfills_before_returning";
        "load_rollout_items_defaults_legacy_session_id";
        "load_rollout_items_ignores_unknown_fork_source_history_mode";
        "load_rollout_items_preserves_legacy_guardian_assessment_lines";
        "load_rollout_items_preserves_security_risk_scores";
        "load_rollout_items_filters_legacy_ghost_snapshots_from_compaction_history";
        "strip_legacy_ghost_snapshot_keeps_checkpoint_metadata_aligned";
        "recorder_preserves_additional_tools_in_both_history_modes";
        "recorder_materializes_on_flush_with_pending_items";
        "only_the_local_writer_with_a_writable_database_externalizes_images";
        "linked_session_roots_keep_images_inline";
        "rollout_image_owner_uses_only_canonical_first_header";
        "rollout_image_owner_ignores_untrusted_image_urls_before_header";
        "referenced_paginated_rollout_starts_at_history_cutoff_and_resumes";
        "rollout_id_preserves_session_meta_thread_id";
        "recorder_omits_ordinals_from_legacy_rollouts"; "resumed_empty_rollout_omits_ordinals";
        "persist_reports_filesystem_error_and_retries_buffered_items";
        "first_realtime_seal_requires_directory_sync_after_ordinary_writes";
        "creation_meta_is_ready_only_after_the_first_line_is_flushed";
        "writer_state_retries_write_error_before_reporting_flush_success";
        "resumed_paginated_rollout_continues_after_ordinal_gap";
        "resumed_paginated_rollout_continues_after_decimal_token_count";
        "resumed_paginated_rollout_repairs_unsafe_tail";
        "paginated_ordinal_overflow_fails_without_appending";
        "resumed_paginated_subagent_rollout_rejects_incomplete_prefix";
        "append_rollout_item_to_path_assigns_next_paginated_ordinal";
        "discovery_without_database_skips_attached_threads_before_pagination";
        "list_archived_threads_without_db_keeps_threads_without_previews";
        "list_threads_db_enabled_preserves_metadata_for_missing_rollout_paths";
        "list_threads_state_db_only_skips_jsonl_repair_scan";
        "list_threads_default_filter_returns_filesystem_scan_results";
        "list_threads_metadata_filter_overlays_state_db_list_metadata";
        "fill_missing_thread_item_metadata_preserves_identity_and_prefers_state_git_fields";
        "list_threads_search_repairs_stale_state_db_hits_before_returning";
        "resume_candidate_matches_cwd_reads_latest_turn_context";
        "compacted_images_round_trip_with_one_blocking_thread"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/reverse_jsonl_scanner_tests.rs";
      cgf_tests =
        [ 
        "scans_jsonl_records_from_end"; "rejects_invalid_json_and_continues_scanning";
        "skips_records_over_the_configured_limit"; "accepts_valid_json_at_eof";
        "scans_from_a_frozen_prefix_end"; "rejects_invalid_json_at_eof_and_continues_scanning";
        "skips_blank_lines_with_or_without_termination"; "scans_across_read_chunk_boundaries";
        "scans_record_spanning_three_read_chunks"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/rollout_file_name_tests.rs";
      cgf_tests = [ "canonical_rollout_file_names_round_trip" ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/rollout_reference_index_tests.rs";
      cgf_tests =
        [ 
        "scans_active_archived_and_compressed_history_bases";
        "active_duplicate_wins_without_double_counting";
        "indexes_multiple_rollouts_for_the_same_thread";
        "unarchived_scan_finds_all_active_rollouts_owned_by_a_thread";
        "filtered_unarchived_scan_includes_reverts_and_requested_descendants";
        "filtered_unarchived_scan_validates_candidate_ownership";
        "filtered_archived_scan_includes_only_owned_archived_candidates";
        "self_history_base_does_not_count_as_reference"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/search_tests.rs";
      cgf_tests =
        [ 
        "plain_snippets_compile_once_and_match_decoded_text_across_files";
        "compressed_search_preserves_error_handling";
        "fallback_reports_plain_and_compressed_candidates";
        "reports_paths_before_ripgrep_exits"; "full_progress_queue_does_not_stall_search";
        "cancellation_reaps_ripgrep"; "search_finds_archive_published_while_ripgrep_is_running"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/seekable_reader_tests.rs";
      cgf_tests =
        [ 
        "dropping_the_caller_stops_compressed_materialization";
        "cancellation_stops_compressed_input_and_output";
        "read_snapshots_preserve_bytes_and_report_cancellation";
        "prefix_bounds_support_sized_unsized_and_concatenated_frames"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/session_index_tests.rs";
      cgf_tests =
        [ 
        "find_thread_id_by_name_prefers_latest_entry";
        "find_thread_meta_by_name_str_skips_newest_entry_without_rollout";
        "find_thread_meta_by_name_str_skips_partial_rollout";
        "find_thread_meta_by_name_str_ignores_historical_name_after_rename";
        "find_thread_meta_candidates_filter_metadata_before_ranking";
        "find_thread_name_by_id_prefers_latest_entry";
        "scan_index_returns_none_when_entry_missing";
        "reverse_lookup_accepts_valid_eof_json_and_skips_invalid";
        "append_and_remove_thread_names_preserves_other_entries";
        "find_thread_names_by_ids_prefers_latest_entry";
        "find_thread_names_by_ids_skips_unusable_names_and_reads_across_chunks";
        "removal_preserves_other_names_and_malformed_lines";
        "index_lock_survives_cancellation_and_times_out_without_writing";
        "cancelled_queued_index_update_preserves_the_next_write";
        "scan_index_finds_latest_match_among_mixed_entries"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/state_db_tests.rs";
      cgf_tests =
        [ 
        "cursor_to_anchor_normalizes_timestamp_format";
        "cursor_to_anchor_preserves_recency_tie_breaker";
        "list_threads_db_rejects_mismatched_sqlite_config_without_cleanup";
        "try_init_waits_for_concurrent_startup_backfill";
        "try_init_times_out_waiting_for_stuck_startup_backfill";
        "reconcile_rollout_preserves_existing_explicit_title";
        "filesystem_repair_preserves_existing_rollout_path";
        "reconcile_rollout_preserves_existing_paginated_memory_mode"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/tests.rs";
      cgf_tests =
        [ 
        "rollout_line_decoder_preserves_canonical_json_compatibility";
        "rollout_line_decoder_preserves_terminal_records_with_unknown_errors";
        "find_thread_path_falls_back_when_db_path_is_stale";
        "filesystem_lookup_distinguishes_thread_ids_from_rollout_ids";
        "sibling_rollout_prefetch_preserves_first_match_for_duplicate_ids";
        "read_thread_item_from_rollout_rejects_unknown_canonical_history_mode";
        "find_thread_path_falls_back_when_db_path_points_to_another_thread";
        "find_thread_path_repairs_missing_db_row_after_filesystem_fallback";
        "find_thread_path_accepts_existing_state_db_path_without_canonical_filename";
        "rollout_date_parts_extracts_directory_components";
        "test_list_conversations_latest_first"; "test_pagination_cursor";
        "test_list_threads_scans_past_head_for_user_event";
        "test_list_threads_uses_goal_objective_as_preview";
        "test_guardian_rollout_uses_compact_preview";
        "test_goal_first_thread_reads_later_user_message"; "test_get_thread_contents";
        "test_base_instructions_missing_in_meta_defaults_to_null";
        "test_base_instructions_present_in_meta_is_preserved";
        "read_head_for_summary_omits_harness_metadata";
        "test_created_at_sort_uses_file_mtime_for_updated_at";
        "test_updated_at_uses_file_mtime";
        "test_filesystem_cursor_pages_through_same_timestamp_ties";
        "test_source_filter_excludes_non_matching_sessions";
        "test_listing_filters_use_canonical_session_metadata";
        "test_model_provider_filter_selects_only_matching_sessions"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/writer_lock_tests.rs";
      cgf_tests =
        [ 
        "writer_locks_reject_competing_owners_and_release_their_files";
        "first_acquisition_removes_stale_locks_without_removing_active_locks";
        "publication_skips_live_writers_and_keeps_coordination_locked"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/compression/blocking_reader_tests.rs";
      cgf_tests =
        [ 
        "cancellation_during_read_does_not_deliver_the_record";
        "cancelling_full_scan_stops_before_the_next_record"
        ] };
    { cgf_crate = "rollout"; cgf_path = "rollout/src/compression/read_diagnostics_tests.rs";
      cgf_tests = [ "incomplete_frames_report_decoded_bytes_and_changes_to_the_open_file" ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/schema_generator.rs";
      cgf_tests = [ "main" ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/experimental_api.rs";
      cgf_tests =
        [ 
        "derive_supports_all_enum_variant_shapes"; "derive_supports_nested_experimental_fields";
        "derive_supports_nested_collections"; "derive_supports_nested_maps";
        "derive_marks_optional_experimental_fields_when_some"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/export.rs";
      cgf_tests =
        [ 
        "generated_ts_optional_nullable_fields_only_in_params";
        "generate_ts_with_experimental_api_retains_experimental_entries";
        "build_schema_bundle_rewrites_root_helper_refs_to_namespaced_defs";
        "build_flat_v2_schema_keeps_shared_root_schemas_and_dependencies";
        "experimental_type_fields_ts_filter_handles_interface_shape";
        "experimental_type_fields_ts_filter_keeps_imports_used_in_intersection_suffix";
        "experimental_type_fields_ts_filter_handles_generated_command_params_shape";
        "generate_json_filters_experimental_fields_and_methods";
        "generate_json_includes_remote_control_methods_with_experimental_api"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/export_user_verification_tests.rs";
      cgf_tests =
        [ 
        "verification_mode_is_removed_from_flattened_typescript_only_for_stable_exports";
        "verification_mode_is_removed_from_inline_json_without_changing_other_modes"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/precomputed_exports_tests.rs";
      cgf_tests =
        [ 
        "precomputed_exports_are_written_to_disk";
        "typescript_export_options_preserve_generator_behavior"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/schema_fixtures.rs";
      cgf_tests =
        [ 
        "canonicalize_json_sorts_string_arrays"; "canonicalize_json_sorts_schema_ref_arrays"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/schema_fixtures_tests.rs";
      cgf_tests =
        [ 
        "typescript_schema_fixtures_match_generated"; "json_schema_fixtures_match_generated";
        "stable_precomputed_exports_match_schema_fixtures";
        "experimental_precomputed_exports_match_generated";
        "bundled_dynamic_tool_response_resolves_content_items_branch";
        "write_schema_fixtures_from_env"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/common.rs";
      cgf_tests =
        [ 
        "jsonrpc_request_conversion_preserves_serde_enum_decoding";
        "thread_section_move_round_trips_and_serializes_by_thread";
        "client_request_serialization_scope_covers_keyed_families";
        "client_request_serialization_scope_covers_unkeyed_representatives";
        "serialize_get_conversation_summary"; "serialize_initialize_capabilities";
        "deserialize_initialize_capabilities"; "conversation_id_serializes_as_plain_string";
        "conversation_id_deserializes_from_plain_string"; "serialize_client_notification";
        "serialize_server_request"; "serialize_chatgpt_auth_tokens_refresh_request";
        "serialize_attestation_generate_request"; "serialize_server_response";
        "serialize_mcp_server_elicitation_request"; "serialize_get_account_rate_limits";
        "serialize_get_account_token_usage"; "serialize_get_account_thread_usage";
        "deserialize_legacy_get_account_token_usage_response";
        "serialize_get_workspace_messages"; "serialize_client_response";
        "serialize_config_requirements_read"; "serialize_account_login_api_key";
        "serialize_account_login_amazon_bedrock"; "serialize_account_login_chatgpt";
        "serialize_account_login_chatgpt_streamlined";
        "serialize_account_login_chatgpt_with_hosted_success_page";
        "serialize_account_login_chatgpt_device_code"; "serialize_account_logout";
        "serialize_account_login_chatgpt_auth_tokens"; "serialize_get_account";
        "account_serializes_fields_in_camel_case";
        "account_defaults_legacy_bedrock_managed_credentials_flag"; "serialize_list_models";
        "serialize_model_provider_capabilities_read"; "serialize_list_collaboration_modes";
        "serialize_list_apps"; "serialize_installed_apps"; "serialize_installed_apps_response";
        "serialize_read_apps"; "serialize_environment_add"; "serialize_fs_get_metadata";
        "serialize_fs_watch"; "serialize_list_experimental_features";
        "serialize_list_experimental_features_with_thread_id";
        "serialize_thread_background_terminals_clean";
        "serialize_thread_background_terminals_list";
        "serialize_thread_background_terminals_terminate"; "serialize_thread_realtime_start";
        "serialize_thread_realtime_start_prompt_default_and_null";
        "serialize_thread_realtime_append_speech";
        "serialize_thread_status_changed_notification";
        "serialize_model_safety_buffering_updated_notification";
        "serialize_thread_realtime_output_audio_delta_notification";
        "environment_add_is_marked_experimental";
        "command_exec_permission_profile_is_marked_experimental";
        "thread_goal_methods_are_not_marked_experimental";
        "thread_goal_notifications_are_not_marked_experimental";
        "thread_settings_updated_notification_is_marked_experimental";
        "turn_moderation_metadata_notification_is_marked_experimental";
        "thread_realtime_started_notification_is_marked_experimental";
        "thread_realtime_output_audio_delta_notification_is_marked_experimental";
        "command_execution_request_approval_additional_permissions_is_marked_experimental"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/common_tests.rs";
      cgf_tests =
        [ 
        "client_response_payload_serializes_without_an_intermediate_json_value";
        "interrupt_conversation_payload_stays_jsonrpc_only";
        "client_response_jsonrpc_parts_preserve_payloads_and_request_ids";
        "client_response_jsonrpc_parts_preserve_legacy_interrupt";
        "client_response_jsonrpc_parts_preserve_serialization_errors"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/event_mapping.rs";
      cgf_tests =
        [ 
        "streamed_rename_uses_the_executors_path_convention";
        "assistant_completion_count_is_optional_envelope_metadata";
        "collab_resume_begin_maps_to_item_started_resume_agent";
        "collab_resume_end_maps_to_item_completed_resume_agent";
        "mcp_tool_call_progress_preserves_the_originating_turn_and_item";
        "exec_command_output_delta_maps_to_command_execution_output_delta"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/item_builders_tests.rs";
      cgf_tests =
        [ 
        "read_command_actions_preserve_native_and_foreign_paths";
        "guardian_stdin_reviews_preserve_parent_command_history";
        "foreign_rename_without_uris_keeps_both_paths";
        "renamed_file_strips_the_exact_display_trailer"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/live_thread_projection_tests.rs";
      cgf_tests =
        [ 
        "snapshots_include_accumulated_agent_message_text";
        "command_output_snapshot_keeps_the_latest_twenty_thousand_characters";
        "replay_only_drops_completed_items"; "replay_preserves_item_order_after_removal";
        "replay_only_includes_the_current_turn";
        "live_summary_keeps_an_opening_delivery_across_a_steer";
        "summary_requires_a_nonblank_string_for_marked_prompts";
        "live_snapshot_selects_items_and_clears_on_completion";
        "snapshots_include_plan_reasoning_and_file_change_updates";
        "corrected_agent_message_text_is_not_evicted"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/thread_history_projection_tests.rs";
      cgf_tests =
        [ 
        "projects_turn_lifecycle_without_prior_builder_state";
        "projects_failed_turn_completion_as_snapshot";
        "projects_completed_canonical_turn_items";
        "foreign_saved_image_keeps_its_location_in_shared_history";
        "projects_optional_completed_item_lifecycle_timestamps";
        "ignores_legacy_abort_without_turn_id_and_context_only_records";
        "projects_identified_turn_aborts"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/thread_history_tests.rs";
      cgf_tests =
        [ 
        "pushed_duplicates_resolve_to_first_occurrence_before_and_after_indexing";
        "builds_multiple_turns_with_reasoning_items"; "review_mode_events_replay_persisted_ids";
        "review_mode_items_replay_without_turn_started";
        "legacy_history_preserves_text_elements_on_blank_messages";
        "rebuilds_user_message_attachments_from_legacy_events";
        "incomplete_image_order_falls_back_to_legacy_order";
        "rebuilds_uploaded_and_inline_audio_in_order_from_legacy_events";
        "ignores_user_message_item_lifecycle_events";
        "rebuilds_sleep_item_from_persisted_completion";
        "indexed_items_stay_with_their_turn_after_rollback";
        "rebuilds_extension_image_generation_item_from_persisted_completion";
        "preserves_command_plugin_id_and_redacts_secrets_across_legacy_upsert";
        "preserves_user_message_client_id_from_legacy_event";
        "preserves_agent_message_metadata_in_legacy_history";
        "replays_file_backed_image_generation_end_events_into_turn_history";
        "splits_reasoning_when_interleaved"; "marks_turn_as_interrupted_when_aborted";
        "drops_last_turns_on_thread_rollback";
        "thread_rollback_clears_all_turns_when_num_turns_exceeds_history";
        "uses_explicit_turn_boundaries_for_mid_turn_steering";
        "reconstructs_tool_items_from_persisted_completion_events";
        "reconstructs_mcp_tool_result_meta_from_persisted_completion_events";
        "reconstructs_dynamic_tool_items_from_request_and_response_events";
        "reconstructs_declined_exec_and_patch_items";
        "reconstructs_declined_guardian_command_item";
        "reconstructs_in_progress_guardian_execve_item";
        "assigns_late_legacy_mcp_completion_to_original_turn";
        "assigns_late_exec_completion_to_original_turn";
        "drops_late_turn_scoped_item_for_unknown_turn_id";
        "active_turn_metadata_snapshot_tracks_turn_lifecycle";
        "patch_apply_begin_records_file_change";
        "apply_patch_approval_request_records_file_change";
        "late_turn_complete_does_not_close_active_turn";
        "late_turn_complete_with_embedded_error_preserves_active_turn";
        "late_turn_aborted_does_not_interrupt_active_turn"; "preserves_compaction_only_turn";
        "reconstructs_collab_resume_end_item";
        "reconstructs_collab_spawn_end_item_with_model_metadata";
        "reconstructs_interrupted_send_input_as_completed_collab_call";
        "rollback_failed_error_does_not_mark_turn_failed";
        "out_of_turn_error_does_not_create_or_fail_a_turn";
        "error_then_turn_complete_preserves_failed_status";
        "turn_complete_with_embedded_error_marks_turn_failed";
        "rebuilds_hook_prompt_items_from_rollout_response_items";
        "legacy_wait_end_preserves_canonical_failure";
        "canonical_hook_prompt_completion_updates_turn_history";
        "completed_sub_agent_activity_updates_completed_parent_turn";
        "ignores_plain_user_response_items_in_rollout_replay";
        "changed_rollout_item_reports_new_item_snapshot";
        "changed_rollout_item_reports_updated_existing_item_snapshot";
        "changed_rollout_item_reports_streaming_item_mutation";
        "changed_rollout_item_reports_turn_completion_metadata";
        "changed_rollout_items_dedupe_updated_item_snapshots";
        "changed_rollout_items_dedupe_turn_metadata_snapshots";
        "changed_rollout_items_drop_prior_changes_for_removed_turns";
        "viewed_image_never_substitutes_a_different_native_filename"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/voice_backend_contract_tests.rs";
      cgf_tests =
        [ 
        "voice_backend_start_preserves_the_start_payload_and_serializes_with_its_thread";
        "existing_call_uses_the_default_observer_for_omitted_or_false"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/v2/config_tests.rs";
      cgf_tests =
        [ 
        "config_read_accepts_null_origins_option_from_python";
        "request_header_debug_redacts_values_without_changing_serialization"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/v2/model_provider_error_tests.rs";
      cgf_tests = [ "provider_error_schema_matches_wire_fields" ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/v2/remote_control_tests.rs";
      cgf_tests =
        [ 
        "remote_control_clients_list_params_serialize_nullable_optional_fields";
        "remote_control_clients_list_params_deserialize_camel_case_fields";
        "remote_control_clients_revoke_response_serializes_as_empty_object"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/v2/tests.rs";
      cgf_tests =
        [ 
        "managed_hooks_requirements_default_interrupt_to_empty";
        "mcp_oauth_login_response_accepts_older_servers_without_login_id";
        "external_agent_config_detect_response_defaults_connectors_for_older_servers";
        "thread_background_terminals_list_response_round_trips_foreign_paths";
        "thread_sources_round_trip_as_scalar_labels";
        "approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent";
        "turn_defaults_legacy_missing_items_view_to_full";
        "thread_turns_list_params_accepts_items_view";
        "thread_resume_params_accept_turns_page_bootstrap";
        "thread_resume_response_round_trips_initial_turns_page";
        "thread_turns_list_reads_older_response_without_items_revision";
        "thread_items_list_round_trips"; "thread_list_params_accepts_single_cwd";
        "thread_list_params_accepts_multiple_cwds";
        "thread_list_params_accepts_state_db_only_flag";
        "thread_list_params_accepts_section_id_filter";
        "thread_section_list_params_and_response_round_trip";
        "thread_section_updates_distinguish_omitted_and_cleared_appearance";
        "collab_agent_state_maps_interrupted_status";
        "external_agent_config_plugins_details_round_trip";
        "external_agent_config_import_params_accept_legacy_plugin_details"; "command_execution_r
        equest_approval_localization_rejects_relative_additional_permission_paths";
        "permissions_request_approval_uses_request_permission_profile";
        "permissions_request_approval_rejects_macos_permissions";
        "additional_file_system_permissions_preserves_canonical_entries";
        "additional_file_system_permissions_populates_entries_for_legacy_roots";
        "additional_file_system_permissions_rejects_zero_glob_scan_depth";
        "legacy_current_working_directory_special_path_deserializes_as_project_roots";
        "permissions_request_approval_response_uses_granted_permission_profile_without_macos";
        "permissions_request_approval_response_defaults_scope_to_turn";
        "permissions_request_approval_response_accepts_strict_auto_review";
        "permission_profile_selection_uses_id_string";
        "thread_path_params_deserialize_empty_path_as_none";
        "thread_fork_last_turn_id_round_trips";
        "fs_get_metadata_response_round_trips_minimal_fields";
        "fs_read_file_response_round_trips_base64_data"; "fs_read_file_params_round_trip";
        "fs_create_directory_params_round_trip_with_default_recursive";
        "fs_write_file_params_round_trip_with_base64_data";
        "fs_copy_params_round_trip_with_recursive_directory_copy";
        "thread_shell_command_params_round_trip";
        "thread_shell_command_params_without_timeout_remain_valid";
        "thread_shell_command_response_round_trip"; "fs_changed_notification_round_trips";
        "command_exec_params_default_optional_streaming_flags";
        "command_exec_params_round_trips_disable_timeout";
        "process_spawn_params_round_trips_without_sandbox_policy";
        "process_spawn_params_distinguish_omitted_null_and_value_limits";
        "command_exec_params_round_trips_disable_output_cap";
        "command_exec_params_round_trips_env_overrides_and_unsets";
        "command_exec_write_round_trips_close_only_payload";
        "command_exec_terminate_round_trips"; "command_exec_params_round_trip_with_size";
        "command_exec_resize_round_trips"; "command_exec_output_delta_round_trips";
        "process_control_params_round_trip"; "process_notifications_round_trip";
        "command_execution_output_delta_round_trips";
        "sandbox_policy_round_trips_external_sandbox_network_access";
        "sandbox_policy_round_trips_read_only_network_access";
        "ask_for_approval_granular_round_trips_request_permissions_flag";
        "ask_for_approval_granular_defaults_missing_optional_flags_to_false";
        "ask_for_approval_granular_is_marked_experimental";
        "config_granular_approval_policy_is_marked_experimental";
        "config_approvals_reviewer_is_marked_experimental";
        "config_requirements_granular_allowed_approval_policy_is_marked_experimental";
        "config_requirements_read_defaults_allow_local_for_older_servers";
        "config_requirements_read_accepts_foreign_path_uris";
        "client_request_thread_start_granular_approval_policy_is_marked_experimental";
        "client_request_thread_resume_granular_approval_policy_is_marked_experimental";
        "client_request_thread_fork_granular_approval_policy_is_marked_experimental";
        "client_request_turn_start_granular_approval_policy_is_marked_experimental";
        "mcp_server_elicitation_response_round_trips_rmcp_result";
        "mcp_server_elicitation_request_from_core_url_request";
        "mcp_server_user_verification_metadata_round_trips_from_core";
        "mcp_server_elicitation_request_from_core_form_request";
        "mcp_server_elicitation_request_from_core_openai_form_request";
        "mcp_elicitation_schema_matches_mcp_2025_11_25_primitives";
        "mcp_elicitation_preserves_integer_and_number_schema_wire_values";
        "mcp_server_elicitation_request_rejects_null_core_form_schema";
        "mcp_server_elicitation_request_rejects_invalid_core_form_schema";
        "mcp_server_elicitation_response_serializes_nullable_content";
        "mcp_server_status_serializes_absent_server_info_as_null";
        "mcp_server_status_accepts_older_inventory_without_runtime_status";
        "mcp_server_status_updated_accepts_missing_thread_id_and_duration";
        "mcp_server_status_updated_serializes_failure_reason_and_duration";
        "mcp_server_status_serializes_absent_server_info_metadata_as_null";
        "sandbox_policy_round_trips_workspace_write_access";
        "sandbox_policy_template_preserves_foreign_writable_roots";
        "sandbox_policy_rejects_home_relative_writable_roots_for_enforcement";
        "sandbox_policy_deserializes_legacy_read_only_full_access_field";
        "sandbox_policy_deserializes_legacy_workspace_write_full_access_field";
        "sandbox_policy_rejects_legacy_read_only_restricted_access_field";
        "sandbox_policy_rejects_legacy_workspace_write_restricted_read_access_field";
        "automatic_approval_review_deserializes_aborted_status";
        "guardian_approval_review_action_round_trips_foreign_command_path";
        "guardian_stdin_review_action_round_trips_native_and_foreign_paths";
        "network_requirements_deserializes_legacy_fields";
        "network_requirements_serializes_canonical_and_legacy_fields";
        "audio_references_round_trip_through_core_and_json";
        "answer_moderation_preserves_the_display_instruction";
        "prompt_wellbeing_results_round_trip_with_or_without_display";
        "agent_message_without_a_saved_cwd_preserves_its_workspace_roots";
        "core_turn_item_into_thread_item_converts_supported_variants";
        "unsupported_answer_display_leaves_the_answer_restricted";
        "mcp_tool_call_app_context_serializes_connector_id";
        "mcp_tool_call_app_context_serializes_missing_mixed_version_fields_as_null";
        "user_input_image_references_round_trip_with_stable_wire_shapes";
        "file_image_user_input_converts_both_directions";
        "user_input_into_core_preserves_media_fields";
        "hook_handler_metadata_only_exposes_async_for_commands";
        "skills_list_params_serialization_uses_force_reload";
        "skills_extra_roots_set_params_serialization_uses_extra_roots";
        "skills_extra_roots_set_params_rejects_relative_roots";
        "plugin_source_serializes_local_git_npm_and_remote_variants";
        "marketplace_add_params_serialization_uses_optional_ref_name_and_sparse_paths";
        "marketplace_upgrade_params_serialization_uses_optional_marketplace_name";
        "plugin_marketplace_entry_serializes_remote_only_path_as_null";
        "plugin_interface_serializes_local_paths_and_remote_urls_separately";
        "plugin_list_params_ignore_removed_force_remote_sync_field";
        "plugin_list_params_deserializes_force_refetch";
        "plugin_list_params_serializes_marketplace_kind_filter";
        "plugin_installed_params_serializes_install_suggestion_names";
        "plugin_read_params_serialization_uses_install_source_fields";
        "plugin_install_params_serialization_omits_force_remote_sync";
        "plugin_skill_read_params_serialization_uses_remote_plugin_id";
        "plugin_share_params_and_response_serialization_use_camel_case_fields";
        "plugin_share_list_response_serializes_share_items";
        "plugin_summary_defaults_missing_availability_to_available";
        "plugin_summary_round_trips_plan_eligibility_metadata";
        "plugin_availability_deserializes_enabled_alias";
        "plugin_uninstall_params_serialization_omits_force_remote_sync";
        "marketplace_remove_response_serializes_nullable_installed_root";
        "marketplace_upgrade_response_serializes_camel_case_fields";
        "codex_error_info_serializes_http_status_code_in_camel_case";
        "core_error_info_converts_to_camel_case";
        "codex_error_info_other_round_trips_as_string";
        "codex_error_info_deserializes_unknown_string_as_other";
        "codex_error_info_deserializes_unknown_object_as_other";
        "codex_error_info_deserializes_known_object_without_falling_back";
        "codex_error_info_rejects_unsupported_wire_shapes";
        "codex_error_info_serializes_active_turn_not_steerable_turn_kind_in_camel_case";
        "dynamic_tool_native_wire_round_trip";
        "dynamic_tool_wire_rejects_ambiguous_results_and_inconsistent_errors";
        "dynamic_tool_call_advertises_native_result_format";
        "dynamic_tool_response_serializes_content_items";
        "dynamic_tool_response_serializes_text_image_and_audio_content_items";
        "thread_start_params_preserve_explicit_null_service_tier";
        "thread_lifecycle_responses_default_missing_optional_fields";
        "thread_recency_sort_key_serializes_as_snake_case";
        "turn_start_params_preserve_explicit_null_service_tier";
        "model_access_programs_preserve_availability_across_wire_formats";
        "turn_start_cyber_access_program_uses_separate_wire_formats";
        "turn_start_params_round_trip_multi_agent_mode";
        "thread_start_params_round_trip_multi_agent_mode";
        "thread_settings_update_params_preserve_explicit_null_service_tier";
        "thread_start_disables_implicit_project_trust_only_when_requested";
        "thread_settings_update_params_preserve_field_level_experimental_gates";
        "turn_start_params_round_trip_environments";
        "turn_start_params_preserve_empty_environments";
        "turn_start_params_treat_null_or_omitted_environments_as_default";
        "realtime_append_text_defaults_role_to_user";
        "realtime_start_omitted_initial_items_remain_none";
        "realtime_start_deserializes_client_handoff_channel_prefixes";
        "tool_request_user_input_params_default_legacy_missing_is_blocking_to_true";
        "feedback_paths_preserve_native_wire_spelling_before_host_validation";
        "an_undated_live_voice_item_preserves_its_wire_shape"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/protocol/v2/user_verification_tests.rs";
      cgf_tests =
        [ 
        "verification_response_accepts_older_servers_without_biometric_method";
        "enrollment_response_accepts_older_servers_without_public_metadata";
        "local_readiness_retains_credential_during_biometric_unavailability";
        "error_details_reject_cross_category_reasons_and_native_payloads"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/turn_metadata_extractors/activity_tests.rs";
      cgf_tests =
        [ 
        "commands_only_need_a_marker_unless_they_show_a_skill";
        "commentary_is_distinct_from_reasoning_and_visible_messages";
        "viewed_image_requires_the_full_turn_even_when_the_owner_is_known"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/turn_metadata_extractors/agents_tests.rs";
      cgf_tests =
        [ 
        "collaboration_preserves_receiver_order_and_additional_agent_states";
        "assignment_preview_omits_context_and_truncates_at_a_character_boundary";
        "preview_keeps_the_request_for_desktop_formatting";
        "ambiguous_followup_defers_only_the_assignment_preview"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/turn_metadata_extractors/attachments_tests.rs";
      cgf_tests = [ "supplied_images_keep_paths_and_original_preview_indexes" ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/turn_metadata_extractors/extraction_tests.rs";
      cgf_tests =
        [ 
        "search_keeps_the_visited_url_with_its_result_links";
        "search_groups_queries_and_links_without_repeating_the_record";
        "search_keeps_the_single_query_when_there_is_no_list";
        "reasoning_checks_every_summary_section_and_ignores_raw_content"
        ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/turn_metadata_extractors/images_tests.rs";
      cgf_tests = [ "generated_image_preserves_prompt_presence_without_prompt_or_pixels" ] };
    { cgf_crate = "app-server-protocol"; cgf_path = "app-server-protocol/src/turn_metadata_extractors/mcp_tests.rs";
      cgf_tests =
        [ 
        "a_call_keeps_all_resource_occurrences_in_source_order";
        "observed_notion_fetch_result_supplies_the_page_read";
        "widgets_and_errors_keep_the_call_listable_but_require_the_original_item";
        "proxy_widgets_prefer_outer_metadata_and_keep_inner_provider_credits";
        "provider_declarations_outside_apps_with_context_do_not_hide_resources";
        "unsafe_urls_and_missing_activities_decline_the_item";
        "provider_credits_preserve_defaults_explicit_empty_and_source_order";
        "hosted_task_stays_listable_but_needs_the_original_assignment";
        "connector_sources_use_outer_activities_and_require_only_missing_details";
        "environment_is_one_card_without_secret_values";
        "created_task_uses_only_the_first_text_block";
        "automation_accepts_a_status_line_but_not_competing_results";
        "automation_view_keeps_its_requested_id_and_declines_unrelated_results";
        "unnamespaced_review_preserves_disclosure_but_cannot_create_a_task";
        "sites_use_the_invocation_uri_without_matching_sharepoint_content";
        "sites_keep_only_publication_and_schedule_display_fields";
        "browser_preserves_call_order_and_session_identity_without_private_details";
        "computer_use_preserves_only_native_app_identity_and_chrome_usage";
        "page_titles_follow_confirmed_operations_in_request_order";
        "drive_keeps_distinct_aliases_even_with_explicitly_empty_resources";
        "drive_uses_outer_proxy_metadata_only";
        "unsupported_hosted_urls_decline_the_item_instead_of_changing_its_links";
        "created_site_schedules_keep_display_fields_and_validate_all_run_times"
        ] };
  ]

let crate_golden_total =
  List.fold_left (fun acc f -> acc + List.length f.cgf_tests) 0
    crate_golden_files

let crate_golden_count crate =
  List.fold_left
    (fun acc f ->
      if f.cgf_crate = crate then acc + List.length f.cgf_tests else acc)
    0 crate_golden_files

let crate_golden_lookup crate test_name =
  List.find_opt
    (fun f -> f.cgf_crate = crate && List.mem test_name f.cgf_tests)
    crate_golden_files
  |> Option.map (fun f -> f.cgf_path)

(* Golden areas already carrying verdict functions in earlier
   rounds, for audit against this registry. *)
let golden_verdict_coverage =
  [
    ("app-server-protocol precomputed_exports_tests",
     "round 12 verdicts");
    ("app-server-protocol schema_fixtures_tests", "round 12 verdicts");
    ("app-server-protocol export_user_verification_tests",
     "round 12 verdicts");
    ("app-server-protocol export.rs tests", "round 13 verdicts");
    ("app-server-protocol experimental_api tests",
     "round 13 verdicts");
    ("protocol/history/rollout unit tests",
     "registered here; semantics in owning modules,       execution deferred by hard rule");
  ]
