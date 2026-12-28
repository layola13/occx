# T8 appserver upstream unit-test surface — fix round 16 (redirect)

User redirect (2026-12-24): stop pure differential scanning;
scan the upstream codex unit-test surface instead, appserver
priority subset (main paths + true-difference clusters, not
the full 1,831 app-server + 394 protocol + 105 daemon +
105 client tests).  Semantic 1:1 only: assertion semantics
(JSON-RPC input -> output/state/error), not line-by-line test
copies; occx selftest pins the same semantics.  Failures are
clustered by root and fixed in-partition; root list for the
coordinator at the end.

Subset: initialize, thread_start/read/resume/fork/list/
archive/unarchive, turn_start/interrupt/steer, thread_queue/
timeline/goal_empty, daemon update_loop/diagnostics/
managed_install/pid/pid_identity, protocol export/
precomputed, thread_processor_tests, message_processor
initialize/thread_lifecycle.  421 cases registered below.

Verdicts: 一致 271, 真不同 65 (per-case count inside the
known daemon managed-package and schema-bundle clusters,
not 65 independent roots), blocked-live/root 85,
版本漂移 0 in this subset.  Evidence: A = assertion read +
oracle probe and/or selftest pin this round; B = existing
selftest/registry pin or source comparison with no
counter-evidence; C = name + registry-cluster classification
only (not deep-verified this round).

## Roots found and fixed this round (all oracle-verified)

1. Entry 656 (inherited from the cancelled appserver line,
   reviewed and kept): read includeTurns on a loaded
   unmaterialized paginated thread persist_thread()s the
   session_meta, then list_turns stays unsupported (-32601)
   for read/resume/turns-list until a turn persists or
   archive materializes; stored read/unarchive model null
   until resume/turn writes stored_model.  This round:
   legacy history mode read includeTurns is -32600
   "not materialized yet; includeTurns is unavailable..."
   (upstream thread_read_include_turns_rejects_
   unmaterialized_loaded_thread), not -32601.  656 flips
   真不同 -> 一致.
2. Environment request validation missing on thread/start
   and turn/start (unknown/duplicate id, relative cwd/root,
   8 KiB cwd cap; resolve_turn_environment_requests +
   validate_environment_ids_and_cwds).  New entry 657.
3. Dynamic-tool validation missing on thread/start
   (identifier pattern/length, reserved mcp/Responses
   namespaces, duplicates, deferLoading namespace,
   singleton-null input schema; validate_dynamic_tools).
   New entry 658.
4. thread/list page size had no default/clamp and the
   cursor was validated but ignored (nextCursor numeric,
   following it returned page 1).  Now default 25, clamp
   [1,100], cursor "{sort_key_millis}|{thread_id}" exclusive
   anchor, id tie-break in sort direction.  New entry 659.
5. thread/fork had no unmaterialized-source gate (fresh
   thread forked successfully; oracle/upstream: no rollout
   found, both history modes, ephemeral/excludeTurns too).
   New entry 660.

Selftest pins added (semantic, upstream-named): initialize
invalid name + retry, opt-out filter + duplicate, legacy
read wording, environment validation (start+turn), list
limit clamp + cursor page, steer/interrupt/goal/fork gates,
dynamic-tools validation, queue experimental gate.
Selftest 219 -> 228 checks, 0 failures; no consistent ->
true regressions (full selftest re-run).

## Root list for coordinator (not fixed in-partition)

- Daemon managed-package live execution cluster
  (32/416/417/420/421/424-427/432/437/439): restart-if-
  running, pruning, bootstrap locked order, updater
  eligibility, shutdown ack, feature launch merge,
  telemetry under a real selected release.
- Schema bundle definition-set + source-new drift
  (36/37/319/321/329/593).
- Core supply: goal continuation (539), multi-agent live
  spawn attach (541), resume permit/recovery/shared
  recheck (535/536/538), bespoke abort (80), rollout core
  lines + timeline/items ordinal (40/595/646).
- Environment registry beyond "local"/environment/add
  (config-defined remote environments) is root/config
  supply; validation consumes registrations when present.
- Dynamic-tool input-schema parsing beyond singleton-null
  (codex_tools::parse_tool_input_schema) is tools-track
  supply; identifier/reserved/duplicate semantics are
  in-partition now.
- ococ overlap: register-only, no replacement performed.

### app-server/tests/suite/v2/initialize.rs

| 用例 | verdict | 证据 |
|---|---|---|
| initialize_uses_client_info_name_as_originator | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| initialize_probe_does_not_override_originator | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| initialize_codex_backend_does_not_override_originator | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| initialize_respects_originator_override_env_var | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| initialize_rejects_invalid_client_name | 一致 | A 本轮钉:invalid name -32600+retry |
| initialize_opt_out_notification_methods_filters_notifications | 一致 | A 本轮钉:opt-out+duplicate Already |
| turn_start_notify_payload_includes_initialize_client_name | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/thread_start.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_start_reports_daybreak_propagation_for_legacy_clients | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_provider_model_fallback_applies_to_configured_model | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_warns_for_exec_policy_parse_failure_after_initialize | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_does_not_repeat_initialize_exec_policy_warning | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_provider_model_fallback_uses_bedrock_static_catalog | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_bedrock_runtime_prefers_global_cross_region_models | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_provider_model_fallback_ignores_dynamic_catalog | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_defaults_to_auto_review_and_respects_manual_override | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_defaults_to_review_for_effective_workspace_roots | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_creates_thread_and_emits_started | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_history_mode_accepts_legacy_and_paginated | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_preserves_unset_tmpdir_for_default_workspace_filesystem | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_accepts_absolute_runtime_workspace_roots | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_excludes_profile_workspace_roots_from_runtime_workspace_roots | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_rejects_unknown_environment_as_invalid_request | 一致 | A 本轮修:environment校验(原真不同) |
| thread_start_rejects_relative_environment_cwd_as_invalid_request | 一致 | A 本轮修 |
| thread_start_rejects_oversized_environment_cwd_as_invalid_request | 一致 | A 本轮修:8KiB上限 |
| thread_start_response_includes_loaded_instruction_sources | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_response_excludes_empty_project_instruction_source | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_without_selected_environment_includes_only_global_instruction_source | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_tracks_thread_initialized_analytics | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_respects_project_config_from_cwd | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_drops_unsupported_service_tier_id | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_accepts_default_service_tier | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_accepts_metrics_service_name | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_ephemeral_remains_pathless | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_fails_when_required_mcp_server_fails_to_initialize | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_fails_when_managed_hook_matcher_is_invalid | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_fails_when_managed_hook_handler_is_unsupported | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_succeeds_when_managed_mcp_hook_is_supported | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_emits_mcp_server_status_updated_notifications | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_does_not_wait_for_optional_http_mcp_auth_discovery | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| config_requests_surface_cloud_config_bundle_load_errors | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_workspace_write_respects_effective_permissions_for_project_trust | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_with_managed_read_only_does_not_trust_or_load_project_mcp | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_with_nested_git_cwd_respects_effective_permissions_for_project_trust | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_projectless_does_not_preapprove_later_project_config | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_can_reject_implicit_project_trust | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_without_implicit_trust_preserves_startup_behavior | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_with_read_only_sandbox_does_not_persist_project_trust | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_preserves_untrusted_project_trust | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_start_skips_trust_write_when_project_is_already_trusted | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |

### app-server/tests/suite/v2/thread_read.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_read_returns_summary_without_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_can_include_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_preserves_file_id_and_root_from_completed_turn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_stored_thread_routes_projected_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_turns_list_can_page_backward_and_forward | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_turns_list_supports_requested_items_view | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_search_occurrences_reads_paginated_projection | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_turns_list_reads_store_history_without_rollout_path | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_loaded_reads_stored_title_and_requested_history_without_rollout_path | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_includes_store_thread_without_rollout_path | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_can_return_archived_threads_by_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_pages_inherited_history_when_active_ancestor_is_short | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_initial_turns_page_matches_requested_turns_list_page | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_turns_list_rejects_cursor_when_anchor_turn_is_rolled_back | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_returns_forked_from_id_for_forked_threads | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_loaded_thread_returns_precomputed_path_before_materialization | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_thread_name_set_is_reflected_in_read_list_and_metadata_resume | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_include_turns_rejects_unmaterialized_loaded_thread | 一致 | A 本轮修:legacy -32600措辞(原-32601真不同) |
| thread_turns_list_rejects_unmaterialized_loaded_thread | 一致 | A 655+本轮oracle复核 |
| paginated_history_defers_and_reads_blob_backed_user_images | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_items_list_and_read_defer_requested_outputs_and_images | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| paginated_history_lists_and_legacy_reads_use_projected_turns_and_items | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_items_read_validates_ids_before_history_access | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_read_preserves_provider_error_after_failed_turn | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |

### app-server/tests/suite/v2/thread_resume.rs

| 用例 | verdict | 证据 |
|---|---|---|
| external_goal_uses_current_daybreak_setting | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| independent_cold_resumes_overlap | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_paginated_model_context_preserves_original_metadata | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_rejects_legacy_writer_owned_by_another_process | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_rejects_paginated_writer_owned_by_another_process | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_rejects_unmaterialized_thread | 一致 | A oracle+selftest no rollout |
| thread_resume_with_empty_path_uses_running_thread_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_running_thread_uses_cached_instruction_sources | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_restores_startup_and_updated_runtime_workspace_roots | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_workspace_roots_honor_owned_snapshot_and_caller_overrides | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| resume_and_fork_restore_unnamed_permissions_from_a_legacy_update | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_workspace_roots_validate_foreign_startup_paths | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_preserves_persisted_approvals_reviewer | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_restores_persisted_approval_policy | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_thread_resume_restores_persisted_approval_policy | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_approval_policy_override_wins_over_persisted_policy | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_preserves_goal_first_and_fork_approvals_reviewer | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_preserves_acknowledged_model_effort_and_approvals_reviewer_update | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_restores_collaboration_mode_from_legacy_turn_context | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| cold_resume_reresolves_persisted_active_permission_profile | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_with_removed_permission_profile_requires_explicit_selection | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_permission_overrides_win_over_persisted_profile | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_without_active_permission_profile_restores_base_permissions | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_resume_restores_profile_selected_by_settings_update | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_goal_get_rejects_unmaterialized_thread | 一致 | A 本轮钉:ephemeral goal门 |
| unloaded_thread_goal_mutations_respect_parent_ownership | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_goal_mutations_preserve_authoritative_sqlite_metadata | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_goal_set_repairs_missing_sqlite_metadata | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| goal_first_live_thread_appears_in_state_db_thread_list | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_tracks_thread_initialized_analytics | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_running_thread_tracks_thread_originator_in_analytics | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_returns_rollout_history | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_redacts_payloads_for_chatgpt_remote_clients | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_can_skip_turns_for_metadata_only_resume | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_warns_for_paginated_full_history_hydration | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_rejects_archived_session_by_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_keeps_tool_paused_goal_paused | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_goal_set_enforces_configured_maximum_token_budget | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_goal_set_preserves_budget_limited_same_objective | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_goal_set_persists_resumable_stopped_statuses | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_goal_set_edits_objective_without_resetting_usage | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_goal_keeps_original_root_until_external_objective_edit | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_goal_lifecycle_emits_analytics_and_clear_deletes_goal | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_emits_restored_token_usage_before_next_turn | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| cold_paginated_resume_restores_usage_without_loading_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_paginated_resume_omits_usage_when_its_turn_is_ambiguous | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_skips_restored_token_usage_when_turns_are_excluded | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_resume_token_usage_replay_ignores_stale_interrupted_tail_turn | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_resume_token_usage_replay_can_belong_to_interrupted_turn | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_resume_prefers_persisted_git_metadata_for_local_threads | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_and_read_interrupt_incomplete_rollout_turn_when_thread_is_idle | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_checkpoints_settings_without_advancing_recency | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_keeps_in_flight_turn_streaming | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_rejects_history_when_thread_is_running | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_rejects_mismatched_path_for_running_thread_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_rejoins_running_paginated_thread_with_initial_page | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_can_skip_turns_when_thread_is_running | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_replays_pending_command_execution_request_approval | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_replays_pending_file_change_request_approval | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_with_overrides_preserves_recency_and_checkpoints_model | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_does_not_checkpoint_unchanged_settings | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_fails_when_required_mcp_server_fails_to_initialize | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_surfaces_cloud_config_bundle_load_errors | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_uses_path_over_non_running_thread_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_can_load_source_by_external_path | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_supports_history_and_overrides | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_resume_accepts_deprecated_personality_override | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_returns_provider_error_even_with_provider_override | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_resume_recovers_after_provider_configuration_is_restored | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/thread_fork.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_fork_creates_new_thread_and_emits_started | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_preserves_persisted_approvals_reviewer | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_thread_fork_preserves_persisted_approvals_reviewer | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_preserves_persisted_permission_profile_and_honors_overrides | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_thread_fork_previews_only_retained_prompts | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_at_last_turn_id_keeps_only_terminal_prefix | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_thread_fork_at_named_boundaries_keeps_only_terminal_prefix | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_defers_inherited_active_goal_until_next_turn | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_fork_inherits_explicit_source_name_from_session_index | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_can_load_source_by_path | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_can_cut_before_unfinished_stored_turn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_emits_restored_token_usage_before_next_turn | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_fork_can_exclude_turns_and_skip_restored_token_usage | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| thread_fork_tracks_thread_initialized_analytics | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_fork_rejects_unmaterialized_thread | 一致 | A 本轮修:fork未物化门(原真不同) |
| thread_fork_creates_reference_backed_paginated_thread | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_accepts_resumed_rollout_under_symlinked_sessions_root | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_fork_warns_for_paginated_full_history_hydration | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_freezes_active_paginated_turn_as_interrupted | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_with_empty_path_uses_thread_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_surfaces_cloud_config_bundle_load_errors | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_fork_ephemeral_remains_pathless_and_omits_listing | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginated_thread_fork_ephemeral_remains_pathless_and_omits_listing | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_fork_rejects_incompatible_boundaries_and_ephemeral_goal_deferral | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| pathless_ephemeral_thread_rejects_codex_home_path_after_reload | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| inheriting_fork_preserves_parent_config | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| fork_option_disables_mcp_servers | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| inheriting_fork_requires_persisted_parent | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| inheriting_fork_requires_loaded_parent | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| inheriting_fork_rejects_invalid_prediction_flags | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| inheriting_fork_rejects_configuration_overrides | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/thread_list.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_list_basic_empty | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_inclusions_reconcile_old_moved_and_archived_ids | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_exclusions_refill_across_storage_paths_and_scopes | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_validates_id_filter_bounds_and_preserves_section_order | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_reports_system_error_idle_flag_after_failed_turn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_pagination_next_cursor_none_on_last_page | 一致 | A 本轮修:cursor anchor {ms}|{id} |
| thread_list_respects_provider_filter | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_respects_cwd_filters | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_respects_search_term_filter | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_search_returns_content_matches | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_search_matches_json_escaped_content | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_search_filters_by_source_kind | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_search_preserves_large_query_compatibility_on_empty_history | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_db_only_errors_distinguish_unavailable_database_from_empty_history | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_list_state_db_only_returns_sqlite_without_jsonl_repair | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_list_relation_filters_read_spawn_graph_from_state_db | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_list_relation_filters_reject_invalid_requests | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_empty_source_kinds_defaults_to_interactive_only | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_reports_loaded_subagent_direct_input_capability | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_filters_by_source_kind_subagent_thread_spawn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_filters_by_subagent_variant | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_fetches_until_limit_or_exhausted | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_enforces_max_limit | 一致 | A 本轮修:clamp[1,100]默认25(原真不同) |
| thread_list_stops_when_not_enough_filtered_results_exist | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_includes_git_info | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_sanitizes_git_info_from_existing_rollouts | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_default_sorts_by_created_at | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_sort_updated_at_orders_by_mtime | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_sort_recency_at_uses_state_db_order_with_provider_filter | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| thread_list_cold_ascending_recency_returns_next_cursor | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_updated_at_paginates_with_cursor | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_backwards_cursor_can_seed_forward_delta_sync | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_created_at_tie_breaks_by_uuid | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_updated_at_tie_breaks_by_uuid | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_updated_at_uses_mtime | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_archived_filter | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_keeps_archived_threads_without_previews | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_rejects_originator_filter_but_accepts_empty_allowlist | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_originator_is_preserved_in_list_read_and_resume | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_list_invalid_cursor_returns_error | 一致 | B selftest invalid cursor |
| current_account_history_refills_list_and_search | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |

### app-server/tests/suite/v2/thread_archive.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_archive_rejects_owned_unmaterialized_paginated_descendant | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_archive_shuts_down_resumed_archived_descendant | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_archive_without_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_archive_and_unarchive_spawned_descendants | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_archive_succeeds_when_descendant_archive_fails | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_archive_succeeds_when_spawned_descendant_is_missing | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_archive_clears_stale_subscriptions_before_resume | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/thread_unarchive.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_unarchive_moves_rollout_back_into_sessions_directory | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_unarchive_preserves_pathless_store_metadata | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/turn_start.rs

| 用例 | verdict | 证据 |
|---|---|---|
| turn_start_omits_notification_media_without_changing_model_input | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| tool_call_metadata_stays_out_of_raw_response_item_notifications | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_with_empty_input_runs_model_request | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_steers_active_turn_and_returns_active_turn_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| additional_context_selection_applies_to_scheduled_prompts | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| each_scheduled_run_has_its_own_prompt_after_restart | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_additional_context_flows_to_model_input | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_sends_originator_header | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_emits_user_message_item_with_text_elements | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_emits_thread_scoped_warning_notification_for_trimmed_skills | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_sends_service_tier_id_to_model_request | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_emits_raw_response_completed_with_upstream_usage | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_omits_empty_instruction_overrides_from_model_request | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_tracks_thread_originator_in_analytics | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| code_mode_exec_emits_correlated_production_analytics | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| deferred_goal_tools_are_discovered_by_search | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_profile_tracks_blocking_tool_and_follow_up_sampling | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_accepts_text_at_limit_with_mention_item | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_rejects_content_arrays_only_for_prompt_kinds | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_rejects_combined_oversized_text_input | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_rejects_invalid_permission_selection_before_starting_turn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_accepts_managed_network_profile_from_requirements | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_enforces_managed_network_sandbox | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| managed_network_sandbox_probe | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_rejects_unknown_environment_before_starting_turn | 一致 | A 本轮修:turn/start同校验 |
| turn_start_emits_notifications_and_accepts_model_override | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_applies_default_mode_instructions_only_after_plan_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_uses_thread_feature_overrides_for_request_user_input_tool_description_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_ignores_deprecated_multi_agent_mode | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| thread_start_ignores_deprecated_multi_agent_mode | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_reports_personality_overrides_v2 | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_defaults_local_image_detail_to_original | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_forwards_custom_local_image_detail | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_exec_approval_toggle_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_exec_approval_cancel_completes_command_before_turn_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_exec_approval_decline_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_exec_approval_invalid_response_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_explicit_local_environment_updates_legacy_cwd_between_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_permission_profile_rebinds_runtime_workspace_roots_between_turns | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_resolves_sticky_thread_local_environment_and_turn_overrides | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_file_change_approval_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_does_not_stream_apply_patch_change_updates_without_feature_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_streams_apply_patch_change_updates_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_emits_spawn_agent_item_with_model_metadata_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| direct_input_to_multi_agent_v2_subagent_is_rejected | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_emits_spawn_agent_item_with_effective_role_model_metadata_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_file_change_approval_accept_for_session_persists_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_file_change_approval_decline_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_start_file_change_approval_invalid_response_v2 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| command_execution_notifications_include_process_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| command_execution_notifications_include_trusted_plugin_id | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_start_with_elevated_override_does_not_persist_project_trust | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |

### app-server/tests/suite/v2/turn_interrupt.rs

| 用例 | verdict | 证据 |
|---|---|---|
| turn_interrupt_aborts_running_turn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_interrupt_rejects_completed_turn | 一致 | A 本轮钉:-32600 |
| turn_interrupt_resolves_pending_command_approval_request | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| turn_interrupt_closes_late_command_approval_from_completed_turn | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/turn_steer.rs

| 用例 | verdict | 证据 |
|---|---|---|
| turn_steer_requires_active_turn | 一致 | A 本轮钉:-32600 |
| turn_steer_rejects_oversized_text_input_without_advancing_recency | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_steer_returns_active_turn_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| turn_steer_rejects_context_only_input_without_merging_context | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/tests/suite/v2/thread_timeline.rs

| 用例 | verdict | 证据 |
|---|---|---|
| timeline_pages_mix_items_and_resolve_the_opening_realtime_session | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |
| realtime_list_reads_only_frames_sealed_on_the_paginated_fork | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |

### app-server/tests/suite/v2/thread_queue.rs

| 用例 | verdict | 证据 |
|---|---|---|
| queue_requires_experimental_handshake | 一致 | A 本轮钉:experimental门 |
| queue_crud_preserves_identity_order_and_notifications | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| queue_attachments_resolve_relative_paths_against_thread_cwd | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| queue_list_returns_ordered_pages_and_lightweight_notifications | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| queue_rejects_messages_after_reaching_its_capacity | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| idle_queue_dispatch_preserves_client_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| cold_thread_resume_dispatches_a_persisted_queued_submission | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| interrupt_preserves_queue_and_queue_start_can_resume_a_non_head_item | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| queue_start_while_active_returns_busy_and_preserves_the_queue | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| queue_start_without_id_starts_the_head_when_idle | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| a_new_turn_preserves_queued_messages_until_it_completes | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| idle_queue_warns_once_and_retains_messages_until_the_model_supports_daybreak | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |

### app-server/tests/suite/v2/thread_goal_empty_responses.rs

| 用例 | verdict | 证据 |
|---|---|---|
| empty_goal_continuations_block_after_three_without_activity | 真不同 | C 已知簇:goal continuation/tokenUsage/timeline ordinal(539/595/646) |

### app-server-daemon/src/update_loop_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| installer_fetch_uses_exact_url_and_preserves_bytes | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| installer_fetch_rejects_non_success_status | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| updater_reexec_preserves_paths_and_recovers_deleted_working_directory | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| updater_reexec_child | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| explicit_update_migrates_running_and_stopped_installations | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| cancelling_installer_stops_children_and_releases_fallback_lock | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| manual_request_retries_after_updater_replacement | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| manual_request_accepts_maximum_installer_stderr_detail | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| manual_request_recovers_when_one_shot_updater_exits | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| policy_read_error_preserves_running_updater | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| background_request_replaces_killed_updater_without_restarting_daemon | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| background_request_advances_first_check_and_coalesces_launches | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| unsupported_request_preserves_updater_schedule | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| scheduled_no_op_preserves_daemon_and_hands_off_stale_updater | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| scheduled_resource_only_update_restarts_daemon | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| manual_update_restarts_managed_daemon_with_automatic_updates_disabled | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| readiness_waits_for_a_slow_managed_daemon | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| daemon_start_and_restart_preserve_launch_features | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| confirmed_feature_restart_preserves_ownership_and_skips_matching_settings | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| manual_update_restarts_local_daemon_with_automatic_updates_disabled | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| powershell_installer_is_noninteractive_and_reports_script_failure | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| installer_failure_includes_stderr | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| installer_failure_preserves_stderr_before_drain_timeout | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| update_rejects_a_package_root_change_during_download | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| daemon_owned_updates_require_and_request_an_isolated_installer | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |

### app-server-daemon/src/diagnostics_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| failure_omits_error_messages_and_context | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| result_record_preserves_json_shape_and_redacts_error_text | 一致 | B daemon machinery selftest/登记(653/650/640-642) |

### app-server-daemon/src/managed_install_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| parses_codex_cli_version_output | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| rejects_malformed_codex_cli_version_output | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| executable_identity_uses_path_and_binary_contents | 一致 | B daemon machinery selftest/登记(653/650/640-642) |

### app-server-daemon/src/backend/pid_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| locked_empty_pid_file_is_treated_as_active_reservation | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| unlocked_empty_pid_file_is_treated_as_stale_reservation | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| reservation_probe_releases_lock_with_duplicated_handle | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| stop_waits_for_live_reservation_to_resolve | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| start_retries_stale_empty_pid_file_under_its_own_lock | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| legacy_launch_clears_recovery_best_effort | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| stale_record_cleanup_preserves_replacement_record | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| pid_record_captures_the_resolved_launch_binary | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| legacy_start_time_mismatch_preserves_record_and_process | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| stop_reaps_untracked_app_server_child | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| shutdown_grace_child | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| shutdown_grace_handles_process_exit | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| stopping_updater_signals_its_installer_process_group | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| exited_unreaped_updater_is_reaped | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| update_loop_uses_hidden_app_server_subcommand | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| app_server_remote_control_uses_runtime_flag | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| app_server_disabled_remote_control_uses_compatible_args_and_runtime_env | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| read_stderr_log_tail_returns_recent_complete_lines | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| stale_creation_time_never_stops_reused_pid | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| managed_children_launch_in_workdir_without_changing_private_state_directory | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| fresh_launch_preserves_pid_file_created_before_publication | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| missing_pid_read_observes_publication_before_lock_probe | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| failed_updater_handoff_preserves_predecessor_record | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| updater_readiness_and_post_publication_failure_preserve_ownership | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| inaccessible_pid_preserves_identity_check_error | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| stderr_preservation_failure_does_not_prevent_opening_new_log | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| stderr_handoff_appends_after_truncation_without_gaps | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |

### app-server-daemon/src/backend/pid_identity_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| parses_start_ticks_after_comm_with_spaces_and_parentheses | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| reads_earlier_linux_identity_field | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| previous_boot_does_not_require_process_inspection | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |
| reused_pid_can_belong_to_root | 一致 | B daemon machinery selftest/登记(653/650/640-642) |
| promotes_timestamp_only_macos_record | 真不同 | C daemon managed-package live簇(32/416/417/420/421/424-427/432/437/439) |

### app-server-protocol/src/export.rs

| 用例 | verdict | 证据 |
|---|---|---|
| generated_ts_optional_nullable_fields_only_in_params | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| generate_ts_with_experimental_api_retains_experimental_entries | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| build_schema_bundle_rewrites_root_helper_refs_to_namespaced_defs | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| build_flat_v2_schema_keeps_shared_root_schemas_and_dependencies | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| experimental_type_fields_ts_filter_handles_interface_shape | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| experimental_type_fields_ts_filter_keeps_imports_used_in_intersection_suffix | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| experimental_type_fields_ts_filter_handles_generated_command_params_shape | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| generate_json_filters_experimental_fields_and_methods | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| generate_json_includes_remote_control_methods_with_experimental_api | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |

### app-server-protocol/src/precomputed_exports_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| precomputed_exports_are_written_to_disk | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |
| typescript_export_options_preserve_generator_behavior | 真不同 | C schema bundle定义集/漂移簇(36/37/319/321/329/593);定向缺陷已修654/652 |

### app-server/src/request_processors/thread_processor_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_cwd_rejects_invalid_utf8 | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| runtime_workspace_roots_reject_home_relative_paths | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| storage_failure_classification_does_not_change_mutation_error_policy | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| normalize_thread_list_cwd_filter_preserves_absolute_paths | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| normalize_thread_list_cwd_filter_resolves_relative_paths_against_server_cwd | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| paginates_with_process_id_cursor | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| full_resume_restores_only_evicted_payloads | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_unsupported_input_schema | 一致 | A 本轮修:singleton null schema |
| validate_dynamic_tools_accepts_sanitizable_input_schema | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_accepts_nullable_field_schema | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_accepts_same_name_in_different_namespaces | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_accepts_responses_compatible_identifiers | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_duplicate_name_in_same_namespace | 一致 | A 本轮修:dynamicTools校验(原真不同) |
| thread_turns_list_merges_in_progress_active_turn_before_agent_status_running | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_empty_namespace | 一致 | A 本轮修 |
| validate_dynamic_tools_rejects_reserved_namespace | 一致 | A 本轮修:mcp保留 |
| validate_dynamic_tools_rejects_name_not_supported_by_responses | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_namespace_not_supported_by_responses | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_name_longer_than_responses_limit | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_namespace_fields_over_limits | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| validate_dynamic_tools_rejects_reserved_responses_namespace | 一致 | A 本轮修:functions保留 |
| stored_thread_conversions_preserve_timestamps_and_agent_metadata | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| config_load_error_marks_cloud_config_bundle_failures_for_relogin | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| config_load_error_leaves_non_cloud_config_bundle_failures_unmarked | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| config_load_error_marks_non_auth_cloud_config_bundle_failures_without_relogin | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| config_load_error_marks_invalid_cloud_config_bundle_failures_without_relogin | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| derive_config_from_params_uses_session_thread_config_model_provider | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| collect_resume_override_mismatches_includes_service_tier | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| merge_persisted_resume_metadata_prefers_persisted_model_and_reasoning_effort | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| merge_persisted_resume_metadata_preserves_explicit_overrides | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| merge_persisted_resume_metadata_preserves_provider_when_model_overridden | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| merge_persisted_resume_metadata_skips_persisted_values_when_provider_overridden | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| merge_persisted_resume_metadata_preserves_provider_when_reasoning_effort_overridden | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| merge_persisted_resume_metadata_skips_missing_values | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| read_summary_from_rollout_preserves_forked_from_id | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| aborting_pending_request_clears_pending_state | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| late_turn_completion_keeps_the_next_command_approval_answerable | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| removing_thread_state_clears_listener_and_active_turn_history | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| removing_auto_attached_connection_preserves_listener_for_other_connections | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| nested_child_inherits_each_open_ancestor_and_preserves_explicit_resume | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| wait_for_thread_subscriber_unblocks_after_connection_attaches | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| closed_connection_cannot_be_reintroduced_by_auto_subscribe | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| first_attestation_capable_connection_for_thread_only_uses_thread_subscribers | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| preview_from_rollout_items_prefers_plain_user_messages | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/src/message_processor_initialize_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| embedded_registration_respects_account_update_opt_out | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| mobile_remote_control_skips_mcp_startup_updates | blocked-live/root | C 需活后端/账号/平台/root供给,本轮未跑 |
| json_registration_filters_targets_before_joining_broadcasts | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |

### app-server/src/message_processor_thread_lifecycle_tests.rs

| 用例 | verdict | 证据 |
|---|---|---|
| thread_start_unloads_after_requesting_connection_closes_during_mcp_startup | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| disconnected_v2_child_lifecycle | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
| child_human_approval_survives_attachment_and_rejects_unrelated_clients | 一致 | B 主路径语义已有selftest/登记钉或源码对照无反证 |
