(* Full upstream unit-test registry: protocol crate
   (completeness round, 2026-12-24; user redirect:
   completeness before correctness). Every upstream
   #[test]/#[tokio::test] case in scope is registered
   with its assertion semantics transcribed as the
   semantic descriptor (input/state -> asserted
   outcome named by the case); no test code copied.
   Already_pinned = one of the 109 fix-round-16 cases
   with a selfcheck pin + verdict, plus (2026-12-24
   completeness deepening, protocol line) all 105
   models.rs/openai_models.rs cases, now executable
   semantic 1:1 pins in
   Codex_model_byte_surface_semantics run by the
   selfcheck, all 64 protocol.rs cases in
   Codex_protocol_event_byte_surface_semantics, and
   (round 3) all 55 permissions_tests.rs cases in
   Codex_permissions_byte_surface_semantics, and (round 4)
   all 22 sanitized_git_url_tests.rs + 16
   models/executed_tool_calls_tests.rs cases in
   Codex_sanitized_url_executed_call_semantics and all 10
   permissions/target_tests.rs + 4
   permissions/target_approved_materialization_tests.rs + 3
   permissions/local_aliases_tests.rs cases in
   Codex_permissions_target_local_alias_semantics, and (round 5)
   the last 62 protocol-crate cases in
   Codex_protocol_residual_surface_semantics, leaving zero
   Registered_semantics in this registry;
   Registered_semantics = assertion
   semantics registered against the transcribed
   production body, correctness verdict deferred per
   redirect. Registry re-verified 2026-12-24 against
   upstream 52baeae: 1564 registered unit-test cases
   across the six registry modules, 0 missing,
   0 duplicates.
   Unit-test-surface expansion re-census 2026-12-26
   (protocol line): the fix-round-16 subset was 109
   cases; this registry now holds the full protocol
   crate denominator.  Name-by-name re-extraction from
   upstream 52baeae codex-rs/protocol (398 #[test] +
   1 #[tokio::test], no test_case/rstest/proptest
   expansions in this crate, so no macro-expansion
   exclusion) gives 399 upstream cases, 399 registered
   here, 399 Already_pinned, 0 Registered_semantics,
   0 missing, 0 duplicates, 0 excluded.  Expansion
   therefore moves to assertion depth and to
   absent-wire surfaces outside the denominator:
   protocol-crate files with zero upstream unit tests
   (network_policy, memory_version,
   guardian_transcript, mcp_approval_meta,
   budget_units, hooks constant) are probed in
   Codex_network_policy_absent_wire_negative_probes
   (26 checks, registered separately, not added to
   the 399 denominator and not summed across tracks).
   Long-tail truncation: none for this crate; the
   remaining depth tail is per-case assertion depth
   inside the 399, registered in COVERAGE.md.
   Unit-test round 2 (2026-12-26, protocol line): the
   51 cases no semantics/probes module pinned by name
   (error_tests 33, exec_output 6 of 8,
   request_user_input 2, permission_profile_intersection
   10) are now transcribed in
   Codex_error_intersection_unit_transcription_probes:
   50 run in the selfcheck, 1 blocked
   (macos_system_path_aliases_*, cfg macOS, registered
   not fake-converted).  Denominator unchanged 399. *)

open Codex_upstream_unit_test_registry

let codex_protocol_crate_unit_test_registry_cases : full_unit_test_case list =
  [
    full_case "protocol" "codex-rs/protocol/src/account.rs" "business_plan_types_use_expected_wire_names" "business plan types use expected wire names" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/account.rs" "plan_family_helpers_group_business_variants_with_existing_plans" "plan family helpers group business variants with existing plans" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/account.rs" "workspace_account_helper_includes_business_workspace_plans" "workspace account helper includes business workspace plans" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/account.rs" "auth_plan_type_converts_to_account_plan_type" "auth plan type converts to account plan type" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/account.rs" "industry_consumption_plans_keep_their_skus_as_workspaces" "industry consumption plans keep their skus as workspaces" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/agent_path.rs" "root_has_expected_name" "root has expected name" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/agent_path.rs" "morpheus_has_expected_name" "morpheus has expected name" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/agent_path.rs" "join_builds_child_paths" "join builds child paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/agent_path.rs" "resolve_supports_relative_and_absolute_references" "resolve supports relative and absolute references" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/agent_path.rs" "invalid_names_and_paths_are_rejected" "invalid names and paths are rejected" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/approvals.rs" "guardian_assessment_action_deserializes_command_shape" "guardian assessment action deserializes command shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/approvals.rs" "guardian_assessment_action_round_trips_execve_shape" "guardian assessment action round trips execve shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/auth.rs" "plan_type_deserializes_raw_aliases" "plan type deserializes raw aliases" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/capabilities_tests.rs" "environment_capability_root_accepts_foreign_file_uri" "environment capability root accepts foreign file uri" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "web_search_mode_restrictions_never_expand_either_mode" "web search mode restrictions never expand either mode" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "apply_mask_can_clear_optional_fields" "apply mask can clear optional fields" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "mode_kind_deserializes_alias_values_to_default" "mode kind deserializes alias values to default" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "approvals_reviewer_serializes_auto_review_and_accepts_legacy_guardian_subagent" "approvals reviewer serializes auto review and accepts legacy guardian subagent" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "profile_v2_name_rejects_paths_and_empty_names" "profile v2 name rejects paths and empty names" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "tui_visible_collaboration_modes_match_mode_kind_visibility" "tui visible collaboration modes match mode kind visibility" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "web_search_location_merge_prefers_overlay_values" "web search location merge prefers overlay values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/config_types.rs" "web_search_tool_config_merge_prefers_overlay_values" "web search tool config merge prefers overlay values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/context_window_id_tests.rs" "restores_allocations_from_the_window_generator" "restores allocations from the window generator" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/conversation_start_params_tests.rs" "realtime_start_debug_redacts_text_and_transport" "realtime start debug redacts text and transport" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "codex_err_debug_preserves_legacy_shape" "codex err debug preserves legacy shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "retryability_preserves_error_details_distinctions" "retryability preserves error details distinctions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "retry_delay_distinguishes_server_advice_backoff_and_terminal_errors" "retry delay distinguishes server advice backoff and terminal errors" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_plus_plan" "usage limit reached error formats plus plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_rate_limit_reached_types" "usage limit reached error formats rate limit reached types" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "server_overloaded_maps_to_protocol" "server overloaded maps to protocol" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_uses_aggregated_output_when_stderr_empty" "sandbox denied uses aggregated output when stderr empty" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_reports_both_streams_when_available" "sandbox denied reports both streams when available" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_reports_stdout_when_no_stderr" "sandbox denied reports stdout when no stderr" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "to_error_event_handles_response_stream_failed" "to error event handles response stream failed" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "sandbox_denied_reports_exit_code_when_no_output_available" "sandbox denied reports exit code when no output available" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_free_plan" "usage limit reached error formats free plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_go_plan" "usage limit reached error formats go plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_default_when_none" "usage limit reached error formats default when none" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_team_plan" "usage limit reached error formats team plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_business_plan_without_reset" "usage limit reached error formats business plan without reset" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_self_serve_business_prolite_plan" "usage limit reached error formats self serve business prolite plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_self_serve_business_usage_based_plan" "usage limit reached error formats self serve business usage based plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_enterprise_cbp_usage_based_plan" "usage limit reached error formats enterprise cbp usage based plan" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_default_for_other_plans" "usage limit reached error formats default for other plans" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_formats_pro_plan_with_reset" "usage limit reached error formats pro plan with reset" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_error_hides_upsell_for_non_codex_limit_name" "usage limit reached error hides upsell for non codex limit name" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_includes_minutes_when_available" "usage limit reached includes minutes when available" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_non_html_is_unchanged" "unexpected status non html is unchanged" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_uses_user_message_and_preserves_response_context" "unexpected status uses user message and preserves response context" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_prefers_error_message_when_present" "unexpected status prefers error message when present" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_truncates_long_body_with_ellipsis" "unexpected status truncates long body with ellipsis" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_includes_cf_ray_and_request_id" "unexpected status includes cf ray and request id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "unexpected_status_includes_identity_auth_details" "unexpected status includes identity auth details" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_includes_hours_and_minutes" "usage limit reached includes hours and minutes" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_includes_days_hours_minutes" "usage limit reached includes days hours minutes" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_less_than_minute" "usage limit reached less than minute" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/error_tests.rs" "usage_limit_reached_with_promo_message" "usage limit reached with promo message" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_utf8_shell_output" "test utf8 shell output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_cp1251_shell_output" "test cp1251 shell output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_cp866_shell_output" "test cp866 shell output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_windows_1252_smart_decoding" "test windows 1252 smart decoding" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_smart_decoding_improves_over_lossy_utf8" "test smart decoding improves over lossy utf8" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_mixed_ascii_and_legacy_encoding" "test mixed ascii and legacy encoding" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_pure_latin1_shell_output" "test pure latin1 shell output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/exec_output_tests.rs" "test_invalid_bytes_still_fall_back_to_lossy" "test invalid bytes still fall back to lossy" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/items.rs" "sleep_extension_item_preserves_type_and_kind" "sleep extension item preserves type and kind" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/items.rs" "user_message_item_extracts_audio_attachments" "user message item extracts audio attachments" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/items.rs" "plugin_relative_paths_use_safe_wire_shape" "plugin relative paths use safe wire shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/items.rs" "hook_prompt_roundtrips_multiple_fragments" "hook prompt roundtrips multiple fragments" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/items.rs" "hook_prompt_parses_legacy_single_hook_run_id" "hook prompt parses legacy single hook run id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/mcp.rs" "node_repl_backed_tool_recognizes_namespaces_and_legacy_names" "node repl backed tool recognizes namespaces and legacy names" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/mcp.rs" "client_mcp_extensions_for_mcp_servers_excludes_client_only_extensions" "client mcp extensions for mcp servers excludes client only extensions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/mcp.rs" "resource_size_deserializes_without_narrowing" "resource size deserializes without narrowing" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "base_instructions_preserve_provenance_and_accept_legacy_rollouts" "base instructions preserve provenance and accept legacy rollouts" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "plaintext_agent_message_content_rejects_mixed_encrypted_content" "plaintext agent message content rejects mixed encrypted content" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "response_input_message_conversion_preserves_phase" "response input message conversion preserves phase" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "response_item_passthrough_metadata_round_trips_and_stamps_turn_ids" "response item passthrough metadata round trips and stamps turn ids" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "response_item_id_getter_and_setter" "response item id getter and setter" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "image_detail_roundtrips_all_wire_values" "image detail roundtrips all wire values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "sandbox_permissions_helpers_match_documented_semantics" "sandbox permissions helpers match documented semantics" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "convert_mcp_content_to_items_preserves_data_urls" "convert mcp content to items preserves data urls" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "response_item_parses_image_generation_call" "response item parses image generation call" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "response_item_parses_image_generation_call_without_revised_prompt" "response item parses image generation call without revised prompt" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "additional_permission_profile_is_empty_when_all_fields_are_none" "additional permission profile is empty when all fields are none" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "additional_permission_profile_is_not_empty_when_field_is_present_but_nested_empty" "additional permission profile is not empty when field is present but nested empty" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_round_trip_preserves_glob_scan_max_depth" "permission profile round trip preserves glob scan max depth" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_round_trip_preserves_ambiguous_native_denies" "permission profile round trip preserves ambiguous native denies" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_deserializes_legacy_rollout_shape" "permission profile deserializes legacy rollout shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_presets_match_legacy_defaults" "permission profile presets match legacy defaults" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_round_trip_preserves_disabled_sandbox" "permission profile round trip preserves disabled sandbox" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "disabled_permission_profile_ignores_runtime_network_policy" "disabled permission profile ignores runtime network policy" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_from_runtime_permissions_preserves_external_sandbox" "permission profile from runtime permissions preserves external sandbox" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_from_runtime_permissions_preserves_unrestricted_managed_network" "permission profile from runtime permissions preserves unrestricted managed network" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "permission_profile_round_trip_preserves_external_sandbox" "permission profile round trip preserves external sandbox" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "file_system_permissions_with_glob_scan_depth_uses_canonical_json" "file system permissions with glob scan depth uses canonical json" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "file_system_permissions_rejects_zero_glob_scan_depth" "file system permissions rejects zero glob scan depth" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "convert_mcp_content_to_items_builds_data_urls_when_missing_prefix" "convert mcp content to items builds data urls when missing prefix" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "tool_audio_references_round_trip_in_the_responses_wire_shape" "tool audio references round trip in the responses wire shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "convert_mcp_audio_content_builds_data_urls_and_preserves_existing_data_urls" "convert mcp audio content builds data urls and preserves existing data urls" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "convert_mcp_content_to_items_converts_text_without_media" "convert mcp content to items converts text without media" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "function_call_output_content_items_to_text_joins_text_segments" "function call output content items to text joins text segments" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "function_call_output_content_items_to_text_ignores_blank_text_and_media" "function call output content items to text ignores blank text and media" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "function_call_output_body_to_text_returns_plain_text_content" "function call output body to text returns plain text content" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "function_call_output_body_to_text_uses_content_item_fallback" "function call output body to text uses content item fallback" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "function_call_deserializes_optional_namespace" "function call deserializes optional namespace" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "paired_function_call_output_preserves_existing_wire_shape" "paired function call output preserves existing wire shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "named_unpaired_function_call_output_round_trips_without_call_id" "named unpaired function call output round trips without call id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "function_call_preserves_empty_encrypted_function_args" "function call preserves empty encrypted function args" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "render_command_prefix_list_sorts_by_len_then_total_len_then_alphabetical" "render command prefix list sorts by len then total len then alphabetical" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "render_command_prefix_list_limits_output_to_max_prefixes" "render command prefix list limits output to max prefixes" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "format_allow_prefixes_limits_output" "format allow prefixes limits output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_success_as_plain_string" "serializes success as plain string" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_failure_as_string" "serializes failure as string" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "converts_unstructured_mcp_content_to_items" "converts unstructured mcp content to items" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "preserves_structured_and_unstructured_mcp_content" "preserves structured and unstructured mcp content" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "equivalent_mcp_json_fallbacks_leave_a_text_payload" "equivalent mcp json fallbacks leave a text payload" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "mixed_mcp_output_keeps_distinct_or_annotated_text_and_errors" "mixed mcp output keeps distinct or annotated text and errors" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_image_outputs_as_array" "serializes image outputs as array" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_audio_outputs_as_array" "serializes audio outputs as array" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_custom_tool_image_outputs_as_array" "serializes custom tool image outputs as array" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_encrypted_function_output_content_as_array" "serializes encrypted function output content as array" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "preserves_existing_image_data_urls" "preserves existing image data urls" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "preserves_original_detail_metadata_on_mcp_images" "preserves original detail metadata on mcp images" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "preserves_standard_detail_metadata_on_mcp_images" "preserves standard detail metadata on mcp images" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "deserializes_array_payload_into_items" "deserializes array payload into items" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "deserializes_encrypted_array_payload_into_items" "deserializes encrypted array payload into items" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "deserializes_compaction_alias" "deserializes compaction alias" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "deserializes_context_compaction" "deserializes context compaction" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "serializes_compaction_trigger_without_payload" "serializes compaction trigger without payload" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "deserializes_compaction_trigger_without_payload" "deserializes compaction trigger without payload" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "deserializes_legacy_ghost_snapshot_as_other" "deserializes legacy ghost snapshot as other" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "roundtrips_web_search_call_actions" "roundtrips web search call actions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "tool_search_call_roundtrips" "tool search call roundtrips" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "tool_search_output_roundtrips" "tool search output roundtrips" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "tool_search_server_items_allow_null_call_id" "tool search server items allow null call id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models.rs" "local_image_open_tag_preserves_path" "local image open tag preserves path" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/configuration_update_tests.rs" "configuration_update_round_trips_without_message_fields" "configuration update round trips without message fields" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/configuration_update_tests.rs" "configuration_update_preserves_model_defined_effort" "configuration update preserves model defined effort" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "result_metadata_comparison_tracks_raw_values_and_call_bindings" "result metadata comparison tracks raw values and call bindings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "metadata_byte_count_matches_serialized_fields" "metadata byte count matches serialized fields" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "model_arguments_cannot_forge_executed_tool_call_truncation" "model arguments cannot forge executed tool call truncation" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "tool_call_completeness_is_host_only_and_fail_closed" "tool call completeness is host only and fail closed" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "tool_result_source_snapshots_replace_atomically" "tool result source snapshots replace atomically" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "tool_result_metadata_is_host_only_and_redacted_without_a_per_result_limit" "tool result metadata is host only and redacted without a per result limit" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "projected_tool_result_preserves_only_eligible_fields_within_receiver_limits" "projected tool result preserves only eligible fields within receiver limits" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "projected_tool_result_rejects_ineligible_results" "projected tool result rejects ineligible results" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "wire_budget_helpers_preserve_resource_evidence_markers_and_small_values" "wire budget helpers preserve resource evidence markers and small values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "message_budget_keeps_smaller_resource_evidence_when_larger_evidence_must_be_shed" "message budget keeps smaller resource evidence when larger evidence must be shed" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "message_budget_drops_only_the_sources_needed_to_fit" "message budget drops only the sources needed to fit" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "message_budget_removes_generic_fields_before_resources_in_the_same_output" "message budget removes generic fields before resources in the same output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "message_budget_preserves_call_inventory_when_arguments_are_truncated" "message budget preserves call inventory when arguments are truncated" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "message_budget_carries_argument_savings_across_outputs" "message budget carries argument savings across outputs" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "inventory_loss_still_clears_completeness" "inventory loss still clears completeness" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/executed_tool_calls_tests.rs" "result_metadata_shedding_keeps_smaller_results_within_one_output" "result metadata shedding keeps smaller results within one output" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/item_metadata_tests.rs" "content_kinds_round_trip_without_restricting_future_values" "content kinds round trip without restricting future values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/item_metadata_tests.rs" "malformed_content_kinds_do_not_prevent_loading_response_item" "malformed content kinds do not prevent loading response item" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/item_metadata_tests.rs" "malformed_content_token_counts_do_not_prevent_loading_response_item" "malformed content token counts do not prevent loading response item" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/models/item_metadata_tests.rs" "content_token_counts_are_not_replayed_into_requests" "content token counts are not replayed into requests" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "legacy_shell_model_metadata_deserializes_as_unified_exec" "legacy shell model metadata deserializes as unified exec" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_messages_deserialize_without_optional_sections" "model messages deserialize without optional sections" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_messages_share_text_across_fields_and_decodes" "model messages share text across fields and decodes" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "apps_messages_preserve_nullable_and_literal_wire_values" "apps messages preserve nullable and literal wire values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "send_user_message_async_description_preserves_missing_null_and_empty_values" "send user message async description preserves missing null and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "spawn_agent_messages_preserve_sparse_and_empty_values" "spawn agent messages preserve sparse and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "approval_messages_preserve_missing_and_empty_values" "approval messages preserve missing and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "auto_review_messages_preserve_missing_and_empty_values" "auto review messages preserve missing and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "permission_messages_preserve_missing_and_empty_values" "permission messages preserve missing and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "permission_messages_preserve_sparse_wire_values" "permission messages preserve sparse wire values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "multi_agent_messages_preserve_missing_and_empty_values" "multi agent messages preserve missing and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "collaboration_mode_messages_preserve_missing_and_empty_values" "collaboration mode messages preserve missing and empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "reasoning_effort_accepts_known_and_custom_values" "reasoning effort accepts known and custom values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "reasoning_effort_rejects_empty_values" "reasoning effort rejects empty values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "reasoning_effort_json_schema_is_an_open_string" "reasoning effort json schema is an open string" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "models_response_promotes_legacy_base_instructions" "models response promotes legacy base instructions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "models_response_rejects_model_without_instruction_source" "models response rejects model without instruction source" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "models_response_serializes_literal_legacy_base_instructions" "models response serializes literal legacy base instructions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "persistent_deadline_renewal_requires_a_positive_catalog_interval" "persistent deadline renewal requires a positive catalog interval" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "models_response_ignores_a_malformed_intelligent_ui_guide" "models response ignores a malformed intelligent ui guide" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "models_response_prefers_template_and_preserves_message_siblings" "models response prefers template and preserves message siblings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_defaults_availability_nux_to_none_when_omitted" "model info defaults availability nux to none when omitted" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_preserves_independent_skill_tool_options" "model info preserves independent skill tool options" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_round_trips_skill_catalog_layout" "model info round trips skill catalog layout" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_preserves_multi_agent_code_mode_presence" "model info preserves multi agent code mode presence" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_preserves_code_mode_all_tools_schema_presence" "model info preserves code mode all tools schema presence" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_preserves_pathless_host_skills_override" "model info preserves pathless host skills override" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_deserializes_multi_agent_reasoning_effort" "model info deserializes multi agent reasoning effort" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_deserializes_optional_upgrade_retirement_at" "model info deserializes optional upgrade retirement at" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_preserves_explicit_apps_guidance_opt_out" "model info preserves explicit apps guidance opt out" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_deserializes_known_tool_mode" "model info deserializes known tool mode" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_treats_unknown_tool_mode_as_omitted" "model info treats unknown tool mode as omitted" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_info_treats_unknown_multi_agent_version_as_omitted" "model info treats unknown multi agent version as omitted" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "resolved_context_window_prefers_context_window" "resolved context window prefers context window" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "resolved_context_window_falls_back_to_max_context_window" "resolved context window falls back to max context window" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_context_window_limits_preserve_their_distinct_meanings" "model context window limits preserve their distinct meanings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_preset_preserves_availability_nux" "model preset preserves availability nux" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_access_programs_preserve_explicit_selection_availability" "model access programs preserve explicit selection availability" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "model_preset_supports_fast_mode_from_service_tiers" "model preset supports fast mode from service tiers" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "service_tier_for_request_omits_explicit_default_tier" "service tier for request omits explicit default tier" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "service_tier_for_request_preserves_flex_without_catalog_support" "service tier for request preserves flex without catalog support" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models.rs" "service_tier_for_request_filters_unsupported_tiers" "service tier for request filters unsupported tiers" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/access_programs_tests.rs" "unknown_programs_do_not_hide_known_choices_or_change_the_wire_shape" "unknown programs do not hide known choices or change the wire shape" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/access_programs_tests.rs" "selects_only_advertised_programs_with_blue_preferred" "selects only advertised programs with blue preferred" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/catalog_selection_tests.rs" "selects_hidden_models_but_only_suggests_visible_names_in_catalog_order" "selects hidden models but only suggests visible names in catalog order" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/catalog_selection_tests.rs" "accepts_exactly_the_advertised_efforts" "accepts exactly the advertised efforts" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/guardian_tests.rs" "guardian_policy_is_optional_and_tolerates_future_config" "guardian policy is optional and tolerates future config" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/guardian_tests.rs" "guardian_policy_overrides_the_legacy_cua_bit_only_when_present" "guardian policy overrides the legacy cua bit only when present" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/guardian_tests.rs" "permission_scope_recognizes_current_and_legacy_tool_names" "permission scope recognizes current and legacy tool names" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/memento_v2_tests.rs" "memento_catalog_round_trip_preserves_sparse_tools_and_explicit_empty" "memento catalog round trip preserves sparse tools and explicit empty" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/plugins_tests.rs" "plugin_messages_preserve_sparse_nested_and_literal_wire_values" "plugin messages preserve sparse nested and literal wire values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/reasoning_effort_tests.rs" "resolves_ultra_using_model_override_and_supported_fallbacks" "resolves ultra using model override and supported fallbacks" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/openai_models/reasoning_effort_tests.rs" "preserves_native_efforts_and_translates_persistent_mode" "preserves native efforts and translates persistent mode" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "effective_workspace_intersection_preserves_network_metadata_and_temp" "effective workspace intersection preserves network metadata and temp" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "exact_denies_nested_read_carveouts_and_reopened_writes_are_preserved" "exact denies nested read carveouts and reopened writes are preserved" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "temporary_directory_restrictions_fail_closed" "temporary directory restrictions fail closed" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "identical_unrestricted_and_disabled_profiles_keep_existing_enforcement" "identical unrestricted and disabled profiles keep existing enforcement" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "unsupported_unresolved_and_optional_policy_shapes_fail_closed" "unsupported unresolved and optional policy shapes fail closed" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "canonical_grants_cannot_escape_through_readable_or_writable_symlinks" "canonical grants cannot escape through readable or writable symlinks" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "resume_keeps_metadata_link_entries_without_sealing_siblings" "resume keeps metadata link entries without sealing siblings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "resume_protects_a_project_target_when_tmpdir_is_bound_at_launch" "resume protects a project target when tmpdir is bound at launch" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "shared_slash_tmp_compares_physical_grants_and_keeps_temp_provenance" "shared slash tmp compares physical grants and keeps temp provenance" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_intersection_tests.rs" "macos_system_path_aliases_share_the_same_physical_permissions" "macos system path aliases share the same physical permissions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permission_profile_snapshot_tests.rs" "executor_profile_root_case_changes_update_snapshot" "executor profile root case changes update snapshot" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/local_aliases_tests.rs" "local_aliases_keep_read_only_and_deny_overrides" "local aliases keep read only and deny overrides" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/local_aliases_tests.rs" "equivalent_alias_entries_keep_restrictive_precedence" "equivalent alias entries keep restrictive precedence" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/local_aliases_tests.rs" "local_metadata_case_aliases_respect_filesystem_and_explicit_grants" "local metadata case aliases respect filesystem and explicit grants" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_approved_materialization_tests.rs" "approved_command_grants_root_metadata_unless_explicitly_denied" "approved command grants root metadata unless explicitly denied" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_approved_materialization_tests.rs" "linux_root_metadata_writes_inherit_the_root_without_reopening_other_paths" "linux root metadata writes inherit the root without reopening other paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_approved_materialization_tests.rs" "approved_command_discards_other_volume_grants_before_materialization" "approved command discards other volume grants before materialization" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_approved_materialization_tests.rs" "approved_command_declines_root_or_unresolvable_denials" "approved command declines root or unresolvable denials" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "read_denials_use_target_paths_and_native_glob_semantics" "read denials use target paths and native glob semantics" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "managed_denials_reject_concrete_read_and_write_grants" "managed denials reject concrete read and write grants" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "managed_denials_preserve_native_metadata_read_rejections" "managed denials preserve native metadata read rejections" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "malformed_or_unresolvable_denials_fail_closed" "malformed or unresolvable denials fail closed" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "slash_tmp_denials_follow_the_executor_convention" "slash tmp denials follow the executor convention" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "full_disk_read_policy_uses_the_executor_convention" "full disk read policy uses the executor convention" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "remote_workspace_write_keeps_metadata_protected" "remote workspace write keeps metadata protected" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "read_globs_reject_metacharacters_in_home_and_cwd_facts" "read globs reject metacharacters in home and cwd facts" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "workspace_globs_fail_closed_on_literal_root_metacharacters_on_every_host" "workspace globs fail closed on literal root metacharacters on every host" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions/target_tests.rs" "materializing_legacy_home_relative_workspace_denials_removes_all_grants" "materializing legacy home relative workspace denials removes all grants" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_protect_gitdir_target_outside_alias_root" "writable roots protect gitdir target outside alias root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "permission_paths_preserve_native_strings_across_path_conventions" "permission paths preserve native strings across path conventions" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_root_presence_matches_materialized_roots" "writable root presence matches materialized roots" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "permission_paths_preserve_native_slash_unc_strings" "permission paths preserve native slash unc strings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "native_ambiguous_permission_paths_keep_deny_semantics" "native ambiguous permission paths keep deny semantics" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "uri_matcher_resolves_selected_executor_paths" "uri matcher resolves selected executor paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "uri_matcher_uses_validated_native_components_for_precedence" "uri matcher uses validated native components for precedence" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "uri_matcher_fails_closed_without_executor_roots_or_lexical_paths" "uri matcher fails closed without executor roots or lexical paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "uri_deny_and_metadata_matcher_use_executor_paths" "uri deny and metadata matcher use executor paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "posix_deny_globs_match_literal_backslashes_on_any_host" "posix deny globs match literal backslashes on any host" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "uri_deny_globs_use_executor_home" "uri deny globs use executor home" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "unknown_special_paths_are_ignored_by_legacy_bridge" "unknown special paths are ignored by legacy bridge" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "workspace_write_ignores_slash_tmp_special_path_but_preserves_literal_path" "workspace write ignores slash tmp special path but preserves literal path" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_proactively_protect_missing_dot_codex" "writable roots proactively protect missing dot codex" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "preserving_mutable_paths_normalizes_top_level_aliases_consistently" "preserving mutable paths normalizes top level aliases consistently" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "preserving_writable_roots_cannot_be_rebound_during_projection" "preserving writable roots cannot be rebound during projection" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "legacy_workspace_write_projection_preserves_symbolic_project_root" "legacy workspace write projection preserves symbolic project root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "legacy_current_working_directory_special_path_deserializes_as_project_roots" "legacy current working directory special path deserializes as project roots" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_skip_default_metadata_when_explicit_user_rule_exists" "writable roots skip default metadata when explicit user rule exists" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "filesystem_policy_blocks_protected_metadata_path_writes_by_default" "filesystem policy blocks protected metadata path writes by default" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "legacy_workspace_write_projection_accepts_relative_cwd" "legacy workspace write projection accepts relative cwd" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "effective_runtime_roots_preserve_symlinked_paths" "effective runtime roots preserve symlinked paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "project_roots_special_path_preserves_symlinked_root" "project roots special path preserves symlinked root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_preserve_symlinked_protected_subpaths" "writable roots preserve symlinked protected subpaths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "metadata_walk_distinguishes_repeated_links_from_cycles" "metadata walk distinguishes repeated links from cycles" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_preserve_explicit_symlinked_carveouts_under_symlinked_roots" "writable roots preserve explicit symlinked carveouts under symlinked roots" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_preserve_explicit_symlinked_carveouts_that_escape_root" "writable roots preserve explicit symlinked carveouts that escape root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "writable_roots_preserve_explicit_symlinked_carveouts_that_alias_root" "writable roots preserve explicit symlinked carveouts that alias root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "tmpdir_special_path_preserves_symlinked_tmpdir" "tmpdir special path preserves symlinked tmpdir" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "resolve_access_for_local_path_with_cwd_uses_most_specific_entry" "resolve access for local path with cwd uses most specific entry" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "split_only_nested_carveouts_need_direct_runtime_enforcement" "split only nested carveouts need direct runtime enforcement" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "legacy_projection_runtime_enforcement_ignores_entry_order" "legacy projection runtime enforcement ignores entry order" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "missing_symbolic_metadata_carveouts_need_direct_runtime_enforcement" "missing symbolic metadata carveouts need direct runtime enforcement" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "compatibility_writable_roots_preserve_the_output_only_fallback" "compatibility writable roots preserve the output only fallback" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "root_write_with_read_only_child_is_not_full_disk_write" "root write with read only child is not full disk write" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "root_deny_does_not_materialize_as_unreadable_root" "root deny does not materialize as unreadable root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "explicit_readable_roots_are_available_under_full_disk_read" "explicit readable roots are available under full disk read" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "root_deny_covers_windows_drives_but_not_the_reverse" "root deny covers windows drives but not the reverse" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "duplicate_root_deny_prevents_full_disk_write_access" "duplicate root deny prevents full disk write access" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "same_specificity_write_override_keeps_full_disk_write_access" "same specificity write override keeps full disk write access" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "with_additional_readable_roots_skips_existing_effective_access" "with additional readable roots skips existing effective access" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "with_additional_writable_roots_skips_existing_effective_access" "with additional writable roots skips existing effective access" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "with_additional_writable_roots_adds_new_root" "with additional writable roots adds new root" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "materialize_project_roots_with_workspace_roots_expands_exact_and_glob_entries" "materialize project roots with workspace roots expands exact and glob entries" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "workspace_write_with_extra_root_protects_metadata" "workspace write with extra root protects metadata" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "file_system_access_mode_orders_by_conflict_precedence" "file system access mode orders by conflict precedence" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "legacy_bridge_preserves_explicit_deny_entries" "legacy bridge preserves explicit deny entries" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "preserving_deny_entries_keeps_unrestricted_policy_enforceable" "preserving deny entries keeps unrestricted policy enforceable" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "exact_path_and_descendants_are_denied" "exact path and descendants are denied" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "native_read_deny_matching_uses_uri_matcher_semantics" "native read deny matching uses uri matcher semantics" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "literal_patterns_and_globs_are_denied" "literal patterns and globs are denied" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "glob_patterns_deny_matching_paths" "glob patterns deny matching paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "glob_patterns_do_not_cross_path_separators" "glob patterns do not cross path separators" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "globstar_patterns_deny_root_and_nested_matches" "globstar patterns deny root and nested matches" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/permissions_tests.rs" "unclosed_character_classes_match_literal_brackets" "unclosed character classes match literal brackets" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "old_turn_started_records_have_no_root_attribution" "old turn started records have no root attribution" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "review_decision_denied_round_trip" "review decision denied round trip" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "hook_builtin_classification_stays_internal" "hook builtin classification stays internal" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "feature_thread_source_serializes_as_its_app_owned_label" "feature thread source serializes as its app owned label" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_meta_normalizes_legacy_dynamic_tools" "session meta normalizes legacy dynamic tools" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_source_from_startup_arg_maps_known_values" "session source from startup arg maps known values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "inter_agent_communication_response_input_item_preserves_commentary_phase" "inter agent communication response input item preserves commentary phase" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "queued_encrypted_inter_agent_communication_renders_message_envelope" "queued encrypted inter agent communication renders message envelope" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_source_from_startup_arg_normalizes_custom_values" "session source from startup arg normalizes custom values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_source_restriction_product_defaults_non_subagent_sources_to_codex" "session source restriction product defaults non subagent sources to codex" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_source_restriction_product_does_not_guess_subagent_products" "session source restriction product does not guess subagent products" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_source_restriction_product_maps_custom_sources_to_products" "session source restriction product maps custom sources to products" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_source_matches_product_restriction" "session source matches product restriction" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "external_sandbox_reports_full_access_flags" "external sandbox reports full access flags" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "read_only_reports_network_access_flags" "read only reports network access flags" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "granular_approval_config_mcp_elicitation_flag_is_field_driven" "granular approval config mcp elicitation flag is field driven" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "granular_approval_config_skill_approval_flag_is_field_driven" "granular approval config skill approval flag is field driven" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "granular_approval_config_request_permissions_flag_is_field_driven" "granular approval config request permissions flag is field driven" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "granular_approval_config_defaults_missing_optional_flags_to_false" "granular approval config defaults missing optional flags to false" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "restricted_file_system_policy_reports_full_access_from_root_entries" "restricted file system policy reports full access from root entries" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "restricted_file_system_policy_treats_root_with_carveouts_as_scoped_access" "restricted file system policy treats root with carveouts as scoped access" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "restricted_file_system_policy_derives_effective_paths" "restricted file system policy derives effective paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "restricted_file_system_policy_treats_read_entries_as_read_only_subpaths" "restricted file system policy treats read entries as read only subpaths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "file_system_policy_rejects_legacy_bridge_for_non_workspace_writes" "file system policy rejects legacy bridge for non workspace writes" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "legacy_sandbox_policy_semantics_survive_split_bridge" "legacy sandbox policy semantics survive split bridge" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_started_event_from_web_search_emits_begin_event" "item started event from web search emits begin event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_started_event_from_non_web_search_emits_no_legacy_events" "item started event from non web search emits no legacy events" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_started_event_from_image_generation_emits_begin_event" "item started event from image generation emits begin event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_started_event_from_file_change_emits_patch_begin_event" "item started event from file change emits patch begin event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_started_event_from_mcp_tool_call_emits_begin_event" "item started event from mcp tool call emits begin event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_completed_event_from_image_generation_emits_end_event" "item completed event from image generation emits end event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_completed_event_from_file_change_emits_patch_end_event" "item completed event from file change emits patch end event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_completed_event_from_mcp_tool_call_emits_end_event" "item completed event from mcp tool call emits end event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "command_execution_item_lifecycle_emits_legacy_exec_events" "command execution item lifecycle emits legacy exec events" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "dynamic_tool_call_item_lifecycle_emits_legacy_dynamic_tool_events" "dynamic tool call item lifecycle emits legacy dynamic tool events" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "review_mode_item_completion_emits_legacy_events_with_ids" "review mode item completion emits legacy events with ids" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_started_event_requires_started_at_ms" "item started event requires started at ms" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "item_completed_event_defaults_missing_completed_at_ms" "item completed event defaults missing completed at ms" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "review_mode_events_deserialize_legacy_payloads" "review mode events deserialize legacy payloads" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "rollback_failed_error_does_not_affect_turn_status" "rollback failed error does not affect turn status" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "active_turn_not_steerable_error_does_not_affect_turn_status" "active turn not steerable error does not affect turn status" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "generic_error_affects_turn_status" "generic error affects turn status" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "misalignment_explanation_and_steer_are_never_serialized_into_error_events" "misalignment explanation and steer are never serialized into error events" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "realtime_conversation_started_event_uses_realtime_session_id" "realtime conversation started event uses realtime session id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "realtime_voice_list_is_stable" "realtime voice list is stable" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "user_input_text_serializes_empty_text_elements" "user input text serializes empty text elements" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "user_message_event_serializes_empty_metadata_vectors" "user message event serializes empty metadata vectors" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "user_message_event_deserializes_without_image_detail_fields" "user message event deserializes without image detail fields" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "user_message_item_legacy_event_preserves_attachments" "user message item legacy event preserves attachments" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "audio_only_user_message_has_placeholder_preview" "audio only user message has placeholder preview" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "file_only_user_message_has_placeholder_preview" "file only user message has placeholder preview" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "turn_complete_event_deserializes_without_client_turn_id" "turn complete event deserializes without client turn id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "turn_aborted_event_deserializes_without_turn_id" "turn aborted event deserializes without turn id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "session_meta_defaults_legacy_history_mode" "session meta defaults legacy history mode" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "turn_context_item_deserializes_without_summary" "turn context item deserializes without summary" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "turn_context_item_deserializes_legacy_on_failure_as_on_request" "turn context item deserializes legacy on failure as on request" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "turn_context_item_normalizes_legacy_permissions_and_writes_profile_only" "turn context item normalizes legacy permissions and writes profile only" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "serialize_event" "serialize event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "deserialize_legacy_session_configured_event_uses_sandbox_policy" "deserialize legacy session configured event uses sandbox policy" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "vec_u8_as_base64_serialization_and_deserialization" "vec u8 as base64 serialization and deserialization" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "serialize_mcp_startup_update_event" "serialize mcp startup update event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "serialize_mcp_startup_complete_event" "serialize mcp startup complete event" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "token_usage_info_new_or_append_updates_context_window_when_provided" "token usage info new or append updates context window when provided" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/protocol.rs" "token_usage_info_new_or_append_preserves_context_window_when_not_provided" "token usage info new or append preserves context window when not provided" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/realtime_tests.rs" "frame_roundtrips_and_requires_a_voice_payload" "frame roundtrips and requires a voice payload" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/request_country_tests.rs" "request_country_preserves_tor_marker" "request country preserves tor marker" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/request_country_tests.rs" "request_country_rejects_malformed_values" "request country rejects malformed values" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/request_user_input_tests.rs" "request_user_input_event_defaults_legacy_missing_is_blocking_to_true" "request user input event defaults legacy missing is blocking to true" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/request_user_input_tests.rs" "live_reply_ids_do_not_cross_the_wire" "live reply ids do not cross the wire" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/response_item_id_tests.rs" "creates_prefixed_ids_with_explicit_suffix" "creates prefixed ids with explicit suffix" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/response_item_id_tests.rs" "accepts_server_ids_verbatim" "accepts server ids verbatim" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/response_item_id_tests.rs" "deserializes_arbitrary_ids_as_strings" "deserializes arbitrary ids as strings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/response_item_id_tests.rs" "structured_ids_round_trip_but_raw_items_only_accept_strings" "structured ids round trip but raw items only accept strings" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/response_item_id_tests.rs" "recognizes_non_empty_prefix_and_suffix" "recognizes non empty prefix and suffix" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "removes_https_username_and_password" "removes https username and password" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "http_query_and_fragment_are_outside_the_authority" "http query and fragment are outside the authority" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "non_http_credentials_can_contain_query_and_fragment_delimiters" "non http credentials can contain query and fragment delimiters" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "removes_https_username_without_password" "removes https username without password" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "removes_percent_encoded_credentials" "removes percent encoded credentials" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "removes_file_url_credentials" "removes file url credentials" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "sanitizes_remote_helper_urls" "sanitizes remote helper urls" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "sanitizes_deeply_nested_remote_helpers_without_recursion" "sanitizes deeply nested remote helpers without recursion" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "rejects_remote_helper_command_payloads" "rejects remote helper command payloads" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "preserves_percent_encoded_path_delimiters" "preserves percent encoded path delimiters" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "preserves_git_ssh_username" "preserves git ssh username" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "removes_ssh_password_for_git_username" "removes ssh password for git username" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "removes_other_ssh_usernames" "removes other ssh usernames" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "sanitizes_scp_style_ipv6_remotes_with_usernames" "sanitizes scp style ipv6 remotes with usernames" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "preserves_opaque_scp_style_ipv6_paths" "preserves opaque scp style ipv6 paths" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "rejects_malformed_urls_without_exposing_input" "rejects malformed urls without exposing input" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "deserialization_sanitizes_credentials" "deserialization sanitizes credentials" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "preserves_https_remote_without_credentials" "preserves https remote without credentials" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "git_info_deserialization_sanitizes_legacy_remote_credentials" "git info deserialization sanitizes legacy remote credentials" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "git_info_deserialization_discards_malformed_legacy_remote" "git info deserialization discards malformed legacy remote" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "git_info_deserialization_accepts_missing_repository_url" "git info deserialization accepts missing repository url" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/sanitized_git_url_tests.rs" "git_info_deserialization_accepts_null_repository_url" "git info deserialization accepts null repository url" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/session_id.rs" "test_session_id_default_is_not_zeroes" "test session id default is not zeroes" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/session_id.rs" "converts_to_and_from_thread_id" "converts to and from thread id" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/shell_environment.rs" "core_inherit_preserves_windows_startup_vars_case_insensitively" "core inherit preserves windows startup vars case insensitively" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/shell_environment.rs" "create_env_inserts_pathext_on_windows_when_missing" "create env inserts pathext on windows when missing" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/shell_environment.rs" "core_inherit_preserves_non_windows_core_vars_case_insensitively" "core inherit preserves non windows core vars case insensitively" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/shell_environment_tests.rs" "tool_call_id_replaces_platform_equivalent_names" "tool call id replaces platform equivalent names" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/shell_environment_tests.rs" "non_inheritable_environment_is_removed_after_policy_overrides" "non inheritable environment is removed after policy overrides" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/shell_environment_tests.rs" "command_scrubber_removes_names_from_real_child_environment" "command scrubber removes names from real child environment" Already_pinned;
    full_case "protocol" "codex-rs/protocol/src/thread_id.rs" "test_thread_id_default_is_not_zeroes" "test thread id default is not zeroes" Already_pinned;
  ]

let codex_protocol_crate_unit_test_registry_count = List.length codex_protocol_crate_unit_test_registry_cases
