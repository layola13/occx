(* Cli round-19 exec integration-test semantics
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Round 18 transcribed cli/tests (43 files, 288 tests).
   The symmetric untranscribed surface in this partition
   is exec/tests: 24 .rs files, 8,697 lines, 136 tests,
   plus one text fixture.  They are not shipped code, but
   they are the upstream definition of the exec live
   bodies' observable behaviour (argv, env, streams, exit
   codes, rollout filesystem state, JSONL event shapes),
   so the differential loop needs them as data + harness
   semantics.  Nothing here is executed this round (hard
   rule); registration and transcription only.

   Harness semantics (exec/Cargo.toml, exec/tests/all.rs,
   exec/tests/suite/mod.rs, exec/BUILD.bazel):
   - autotests = false in exec/Cargo.toml; the single
     [[test]] target is name "all", path tests/all.rs.
     all.rs carries #![allow(clippy::expect_used)] and
     aggregates exactly two modules: suite and
     event_processor_with_json_output.  There is no
     per-file test binary; every suite file is a module
     of the one "all" binary.
   - suite/mod.rs aggregates 21 modules in declaration
     order (see suite_module_order below).  Two modules
     are renamed by #[path]: completion_backfill_tests.rs
     is module completion_backfill and
     cyber_access_program_tests.rs is module
     cyber_access_program; every other file name is its
     module name.  seatbelt is #[cfg(target_os = "macos")]
     only: on Linux x64 its 15 tests register as
     not-executable, matching upstream cfg.
   - Bazel: codex_rust_crate name "exec", crate_name
     "codex_exec", integration_compile_data_extra carries
     tests/fixtures/apply_patch_freeform_final.txt,
     test_shard_counts { "exec-all-test": 8 }, test_tags
     ["no-sandbox"].  The fixture body is pinned verbatim
     below (apply_patch freeform final-message shape).
   - test kinds: 40 #[test] sync, 24 #[tokio::test]
     default flavour, 72 multi_thread with explicit
     worker_threads (1 x1, 2 x66, 4 x5).  Worker count is
     part of the upstream definition (concurrency shape
     the test was written against) and is transcribed
     per test, not normalised away.
   - per-test cfg gates inside files (not module gates):
     apply_patch / output_schema / resume / sandbox /
     server_error_exit carry #[cfg(unix)],
     #[cfg(not(target_os = "windows"))],
     #[cfg(target_os = "linux")] / macos arms; on Linux
     x64 the windows/macos arms are not-executable and
     the linux/unix arms are the replay surface.
   - assertion shapes (suite sources): assert_cmd /
     cargo_bin("codex-exec") process runs with predicates
     on stdout/stderr/status, wiremock mock-model request
     capture (request body JSON assertions: instructions,
     tools, input items), rollout file existence/content
     under a fresh CODEX_HOME tempdir, JSONL event stream
     parsed line-by-line (event_processor_with_json_output
     drives the processor in-process instead of spawning),
     filesystem effects of apply_patch / sandbox writes.
     Exact assertion bodies stay with the upstream test
     sources; this module pins the inventory, kinds,
     gates and per-file surface so replay cannot silently
     skip or rename a case.

   Reuse: ococ has no exec integration-test registry
   (opencode semantics); nothing carried verbatim per
   lion criterion; no link to ocaml_opencode_lib.
   In-library reuse: round-18 live harness vocabulary.
   New-write share: 100% (test names/counts are upstream
   data copied 1:1). *)

type exec_test_kind =
  | Sync (* #[test] *)
  | Async_default (* #[tokio::test] *)
  | Async_w1 (* multi_thread, worker_threads = 1 *)
  | Async_w2 (* multi_thread, worker_threads = 2 *)
  | Async_w4 (* multi_thread, worker_threads = 4 *)

let exec_test_kind_name = function
  | Sync -> "#[test]"
  | Async_default -> "#[tokio::test]"
  | Async_w1 -> "#[tokio::test(flavor = \"multi_thread\", worker_threads = 1)]"
  | Async_w2 -> "#[tokio::test(flavor = \"multi_thread\", worker_threads = 2)]"
  | Async_w4 -> "#[tokio::test(flavor = \"multi_thread\", worker_threads = 4)]"

type exec_test_file = {
  etf_path : string; (* relative to codex-rs/ *)
  etf_lines : int;
  etf_tests : int;
  etf_module : string; (* module path inside the "all" binary *)
  etf_cfg : string; (* module-level cfg gate, "" = always *)
  etf_surface : string; (* observable surface the file pins *)
}

let etf path lines tests module_ cfg surface =
  {
    etf_path = path;
    etf_lines = lines;
    etf_tests = tests;
    etf_module = module_;
    etf_cfg = cfg;
    etf_surface = surface;
  }

(* suite/mod.rs declaration order, verbatim. *)
let suite_module_order =
  [
    "add_dir";
    "agents_md";
    "apply_patch";
    "approval_policy";
    "auth_env";
    "completion_backfill";
    "cyber_access_program";
    "daybreak";
    "ephemeral";
    "hooks";
    "mcp_required_exit";
    "memories";
    "originator";
    "output_last_message";
    "output_schema";
    "prompt_stdin";
    "resume";
    "sandbox";
    "seatbelt";
    "server_error_exit";
    "worktree";
  ]

(* tests/fixtures/apply_patch_freeform_final.txt, verbatim
   (including the trailing newline). *)
let apply_patch_freeform_final_fixture =
  "class BaseClass:\n  def method():\n\n    return True\n"

let exec_test_files =
  [
    etf "exec/tests/all.rs" 7 0 "all (crate root)" "" "single test binary aggregation: suite + event_processor_with_json_output";
    etf "exec/tests/event_processor_with_json_output.rs" 2056 32 "event_processor_with_json_output" "" "JSONL event translation in-process: thread/turn/item events, synthetic ids, final-message reconciliation, plan/todo, token usage, error items";
    etf "exec/tests/suite/add_dir.rs" 72 2 "suite::add_dir" "" "--add-dir single and repeated flag acceptance";
    etf "exec/tests/suite/agents_md.rs" 74 2 "suite::agents_md" "" "workspace AGENTS.md inclusion in request, AGENTS.override.md precedence";
    etf "exec/tests/suite/apply_patch.rs" 519 6 "suite::apply_patch" "per-test unix / not-windows" "apply_patch tool + freeform variant, standalone exec CLI, human turn-diff printed once, nested alias under restricted reads, shutdown flush";
    etf "exec/tests/suite/approval_policy.rs" 120 6 "suite::approval_policy" "" "approval policy resolution: resume-last fresh policy, granular warning, auto-review on-request/never, approve-for-me flag, review delegate approvals off";
    etf "exec/tests/suite/auth_env.rs" 220 4 "suite::auth_env" "" "login requirement vs promptless fork, CODEX_API_KEY env auth, stored workspace network policy retention, redirected OAuth/cloud policy rejection";
    etf "exec/tests/suite/completion_backfill_tests.rs" 329 4 "suite::completion_backfill" "" "turn-completion backfill: unrelated turn ignored, failed review/fork recovery, active-goal following";
    etf "exec/tests/suite/cyber_access_program_tests.rs" 102 2 "suite::cyber_access_program" "" "cyber access program per-turn selection and supported-turn requirement";
    etf "exec/tests/suite/daybreak.rs" 464 7 "suite::daybreak" "" "daybreak resolution: api-key, off override, non-OpenAI rejection, custom provider capability, command auth, resume/fork persistence, explicit program override";
    etf "exec/tests/suite/ephemeral.rs" 67 2 "suite::ephemeral" "" "rollout persistence by default vs --ephemeral non-persistence";
    etf "exec/tests/suite/hooks.rs" 54 1 "suite::hooks" "" "hook trust bypass runs session start/end hooks";
    etf "exec/tests/suite/mcp_required_exit.rs" 275 5 "suite::mcp_required_exit" "" "MCP failure reporting once without endpoint credentials, initialize status, grace pending, RUST_LOG diagnostics, required-server non-zero exit";
    etf "exec/tests/suite/memories.rs" 55 1 "suite::memories" "" "memory preference overrides profile for one prompt";
    etf "exec/tests/suite/mod.rs" 25 0 "suite" "" "suite module aggregation, path renames, seatbelt macos gate";
    etf "exec/tests/suite/originator.rs" 54 2 "suite::originator" "" "codex_exec originator sent, originator override supported";
    etf "exec/tests/suite/output_last_message.rs" 166 3 "suite::output_last_message" "per-test linux" "--output-last-message: one answer to redirected stdout, sandbox symlink redirect resistance, SIGTERM on blocked pipe";
    etf "exec/tests/suite/output_schema.rs" 99 2 "suite::output_schema" "per-test not-windows" "review rejects --output-schema, schema included in request";
    etf "exec/tests/suite/prompt_stdin.rs" 171 6 "suite::prompt_stdin" "" "piped stdin appended to prompt arg, empty stdin ignored/rejected, dash prompt reads stdin";
    etf "exec/tests/suite/resume.rs" 1511 20 "suite::resume" "per-test unix/linux" "resume/fork: legacy history fallback, state-db candidate trust/skip/repair, cwd filter + --all, global flags after subcommand, oss provider default, read-only first shell call";
    etf "exec/tests/suite/sandbox.rs" 546 5 "suite::sandbox" "per-test linux/macos arms" "sandbox filesystem/network enforcement per platform arm";
    etf "exec/tests/suite/seatbelt.rs" 974 15 "suite::seatbelt" "target_os = \"macos\"" "macOS seatbelt protected paths, deny globs, symlink aliases, rename exchange (not executable on Linux)";
    etf "exec/tests/suite/server_error_exit.rs" 232 5 "suite::server_error_exit" "per-test unix" "SIGTERM with blocked stdout/stderr, nonblocking output once, server error non-zero exit, gateway spend-limit sanitisation human-only";
    etf "exec/tests/suite/worktree.rs" 505 4 "suite::worktree" "" "worktree start/fork host pool + legacy resume, unbound checkout reporting, remote/ignored-config rejection before allocation";
  ]

type exec_test_case = {
  etc_file : string;
  etc_name : string;
  etc_kind : exec_test_kind;
}

let etc file name kind = { etc_file = file; etc_name = name; etc_kind = kind }

(* Full (file, test-name, kind) inventory, upstream order
   per file, files in sorted path order. *)
let exec_test_cases =
  [
    etc "exec/tests/event_processor_with_json_output.rs" "json_reports_tool_attempts_without_thread_items" Async_w2;
    etc "exec/tests/event_processor_with_json_output.rs" "map_todo_items_preserves_text_and_completion_state" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "session_configured_produces_thread_started_event" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_started_emits_turn_started_event" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "command_execution_started_and_completed_translate_to_thread_events" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "empty_reasoning_items_are_ignored" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "unsupported_items_do_not_consume_synthetic_ids" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "reasoning_items_emit_summary_not_raw_content" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "web_search_completion_preserves_query_and_action" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "web_search_page_actions_and_results_survive_json_output" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "web_search_start_and_completion_reuse_item_id" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_begin_and_end_emit_item_events" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_failure_sets_failed_status" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "mcp_tool_call_defaults_arguments_and_preserves_structured_content" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "collab_spawn_begin_and_end_emit_item_events" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "file_change_completion_maps_change_kinds" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "file_change_declined_maps_to_failed_status" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "agent_message_item_preserves_phase_and_updates_final_message" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "agent_message_item_started_is_ignored" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "reasoning_item_completed_uses_synthetic_id" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "warning_event_produces_error_item" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "plan_update_emits_started_then_updated_then_completed" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "plan_update_after_completion_starts_new_todo_list_with_new_id" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "token_usage_update_is_emitted_on_turn_completion" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_completion_recovers_final_message_from_turn_items" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_completion_reconciles_started_items_from_turn_items" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_completion_overwrites_stale_final_message_from_turn_items" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_completion_preserves_streamed_final_message_without_repeating_it" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "failed_turn_clears_stale_final_message" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_completion_falls_back_to_final_plan_text" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "turn_failure_prefers_structured_error_message" Sync;
    etc "exec/tests/event_processor_with_json_output.rs" "model_reroute_surfaces_as_error_item" Sync;
    etc "exec/tests/suite/add_dir.rs" "accepts_add_dir_flag" Async_w1;
    etc "exec/tests/suite/add_dir.rs" "accepts_multiple_add_dir_flags" Async_w2;
    etc "exec/tests/suite/agents_md.rs" "exec_includes_workspace_agents_md_in_request" Async_w2;
    etc "exec/tests/suite/agents_md.rs" "exec_prefers_workspace_agents_override_md" Async_w2;
    etc "exec/tests/suite/apply_patch.rs" "test_standalone_exec_cli_can_use_apply_patch" Sync;
    etc "exec/tests/suite/apply_patch.rs" "test_apply_patch_tool" Async_w4;
    etc "exec/tests/suite/apply_patch.rs" "human_output_prints_unchanged_turn_diff_once" Async_w4;
    etc "exec/tests/suite/apply_patch.rs" "nested_apply_patch_alias_works_with_restricted_reads" Async_w4;
    etc "exec/tests/suite/apply_patch.rs" "test_apply_patch_freeform_tool" Async_w4;
    etc "exec/tests/suite/apply_patch.rs" "shutdown_flushes_completed_turn_and_file_diff" Async_w4;
    etc "exec/tests/suite/approval_policy.rs" "exec_resume_last_without_a_thread_uses_fresh_exec_policy" Async_w2;
    etc "exec/tests/suite/approval_policy.rs" "exec_warns_about_human_approval_for_granular_policy" Async_w2;
    etc "exec/tests/suite/approval_policy.rs" "exec_preserves_on_request_for_auto_review_config" Async_w2;
    etc "exec/tests/suite/approval_policy.rs" "exec_approve_for_me_flag_sets_approval_mode_and_sandbox" Async_w2;
    etc "exec/tests/suite/approval_policy.rs" "exec_bypass_preserves_never_for_auto_review_config" Async_w2;
    etc "exec/tests/suite/approval_policy.rs" "exec_review_keeps_parent_approval_policy_and_disables_delegate_approvals" Async_w2;
    etc "exec/tests/suite/auth_env.rs" "exec_requires_a_login_for_inference_but_not_for_a_promptless_fork" Sync;
    etc "exec/tests/suite/auth_env.rs" "exec_uses_codex_api_key_env_var" Async_w2;
    etc "exec/tests/suite/auth_env.rs" "exec_api_key_cannot_discard_stored_workspace_network_policy" Async_w2;
    etc "exec/tests/suite/auth_env.rs" "exec_bootstrap_rejects_redirected_oauth_and_cloud_policy" Async_w2;
    etc "exec/tests/suite/completion_backfill_tests.rs" "ignores_unrelated_turn_completion_before_backfilling_primary_turn" Async_w2;
    etc "exec/tests/suite/completion_backfill_tests.rs" "failed_review_target_ends_turn_with_git_error" Sync;
    etc "exec/tests/suite/completion_backfill_tests.rs" "failed_fork_recovers_only_its_own_turn" Async_w2;
    etc "exec/tests/suite/completion_backfill_tests.rs" "follows_active_goal_until_final_answer" Async_w2;
    etc "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_is_selected_per_turn" Async_w2;
    etc "exec/tests/suite/cyber_access_program_tests.rs" "cyber_access_program_requires_a_supported_turn" Sync;
    etc "exec/tests/suite/daybreak.rs" "exec_resolves_daybreak_for_api_keys_and_allows_an_off_override" Async_w2;
    etc "exec/tests/suite/daybreak.rs" "exec_rejects_daybreak_for_non_openai_provider" Async_w2;
    etc "exec/tests/suite/daybreak.rs" "exec_custom_provider_daybreak_uses_capability" Async_w2;
    etc "exec/tests/suite/daybreak.rs" "exec_command_auth_selects_daybreak_without_openai_sign_in" Async_w2;
    etc "exec/tests/suite/daybreak.rs" "exec_resumes_and_forks_the_saved_daybreak_choice" Async_w2;
    etc "exec/tests/suite/daybreak.rs" "exec_explicit_cyber_program_overrides_daybreak_for_one_turn" Async_w2;
    etc "exec/tests/suite/daybreak.rs" "exec_resume_override_does_not_change_a_standard_thread" Async_w2;
    etc "exec/tests/suite/ephemeral.rs" "persists_rollout_file_by_default" Async_w2;
    etc "exec/tests/suite/ephemeral.rs" "does_not_persist_rollout_file_in_ephemeral_mode" Async_w2;
    etc "exec/tests/suite/hooks.rs" "exec_hook_trust_bypass_runs_session_start_and_end_hooks" Async_w2;
    etc "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_failure_is_reported_once_without_endpoint_credentials" Async_w2;
    etc "exec/tests/suite/mcp_required_exit.rs" "failed_discovery_reports_the_initialize_status_once" Async_w2;
    etc "exec/tests/suite/mcp_required_exit.rs" "optional_http_mcp_pending_at_grace_is_reported" Async_w2;
    etc "exec/tests/suite/mcp_required_exit.rs" "explicit_rust_log_preserves_http_mcp_worker_diagnostics" Async_w2;
    etc "exec/tests/suite/mcp_required_exit.rs" "exits_non_zero_when_required_mcp_server_fails_to_initialize" Async_w2;
    etc "exec/tests/suite/memories.rs" "memory_preference_overrides_the_profile_for_one_prompt" Async_w2;
    etc "exec/tests/suite/originator.rs" "send_codex_exec_originator" Async_w2;
    etc "exec/tests/suite/originator.rs" "supports_originator_override" Async_w2;
    etc "exec/tests/suite/output_last_message.rs" "human_output_to_redirected_stdout_prints_one_answer" Async_w2;
    etc "exec/tests/suite/output_last_message.rs" "sandbox_link_cannot_redirect_this_or_the_next_invocation" Async_w2;
    etc "exec/tests/suite/output_last_message.rs" "sigterm_interrupts_a_blocked_last_message_pipe" Async_default;
    etc "exec/tests/suite/output_schema.rs" "exec_review_rejects_output_schema" Sync;
    etc "exec/tests/suite/output_schema.rs" "exec_includes_output_schema_in_request" Async_w2;
    etc "exec/tests/suite/prompt_stdin.rs" "exec_appends_piped_stdin_to_prompt_argument" Async_w2;
    etc "exec/tests/suite/prompt_stdin.rs" "exec_ignores_empty_piped_stdin_when_prompt_argument_is_present" Async_w2;
    etc "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_reads_stdin_as_the_prompt" Async_w2;
    etc "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_reads_piped_stdin_as_the_prompt" Async_w2;
    etc "exec/tests/suite/prompt_stdin.rs" "exec_without_prompt_argument_rejects_empty_piped_stdin" Sync;
    etc "exec/tests/suite/prompt_stdin.rs" "exec_dash_prompt_rejects_empty_piped_stdin" Sync;
    etc "exec/tests/suite/resume.rs" "exec_falls_back_to_legacy_history_when_thread_store_cannot_paginate" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_last_appends_to_existing_file" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_last_repairs_rollout_missing_from_state_db" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_last_trusts_usable_state_db_candidate" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_last_skips_mismatched_state_db_candidate" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_last_accepts_prompt_after_flag_in_json_mode" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_last_respects_cwd_filter_and_all_flag" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_accepts_global_flags_after_subcommand" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_includes_output_schema_in_request" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_and_fork_append_piped_stdin_to_prompt" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_by_id_appends_to_existing_file" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_oss_uses_the_provider_default_unless_a_model_is_requested" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_enforces_read_only_on_first_shell_call" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_adds_only_requested_roots_to_saved_workspace" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_restores_unnamed_read_only_from_legacy_history" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_preserves_explicit_legacy_workspace_settings" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_preserves_cli_configuration_overrides" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_resume_accepts_images_after_subcommand" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_fork_rejects_turn_options_without_a_prompt" Async_w2;
    etc "exec/tests/suite/resume.rs" "exec_fork_creates_distinct_threads_with_and_without_a_prompt" Async_w2;
    etc "exec/tests/suite/sandbox.rs" "python_multiprocessing_lock_works_under_sandbox" Async_default;
    etc "exec/tests/suite/sandbox.rs" "python_getpwuid_works_under_sandbox" Async_default;
    etc "exec/tests/suite/sandbox.rs" "sandbox_distinguishes_command_and_policy_cwds" Async_default;
    etc "exec/tests/suite/sandbox.rs" "sandbox_blocks_first_time_dot_codex_creation" Async_default;
    etc "exec/tests/suite/sandbox.rs" "allow_unix_socketpair_recvfrom" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "codex_home_symlink_opt_out_uses_loaded_user_config" Async_w2;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_enforces_brace_alternation_and_escaped_deny_globs" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_ancestors_of_explicit_protected_files" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_dynamic_glob_ancestors" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_renaming_protected_workspace_into_another_writable_root" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_ancestor_protection_does_not_block_unlinking_regular_files" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_deny_globs_block_writes_to_existing_and_new_files" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_standard_profiles_preserve_expected_filesystem_access" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_reads_and_writes_through_symlink_aliases" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_globstar_protects_files_and_ancestors_at_every_depth" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_brace_alternatives_with_slashes_protect_each_branch" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_protects_directory_trees_created_after_policy_application" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_atomic_rename_exchange_and_destination_replacement" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_protected_ancestor_moves_across_writable_roots" Async_default;
    etc "exec/tests/suite/seatbelt.rs" "seatbelt_blocks_creating_files_matched_by_denied_globs" Async_default;
    etc "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_json_stdout" Async_default;
    etc "exec/tests/suite/server_error_exit.rs" "sigterm_stops_the_command_and_child_with_blocked_human_stderr" Async_default;
    etc "exec/tests/suite/server_error_exit.rs" "nonblocking_output_delivers_the_whole_message_once" Async_default;
    etc "exec/tests/suite/server_error_exit.rs" "exits_non_zero_when_server_reports_error" Async_w2;
    etc "exec/tests/suite/server_error_exit.rs" "gateway_spend_limit_sanitizes_only_human_output" Async_w2;
    etc "exec/tests/suite/worktree.rs" "worktree_start_and_fork_use_host_pool_and_preserve_legacy_resume" Async_w2;
    etc "exec/tests/suite/worktree.rs" "rejected_thread_start_reports_the_unbound_checkout" Async_default;
    etc "exec/tests/suite/worktree.rs" "worktree_rejects_remote_defaults_before_allocation" Sync;
    etc "exec/tests/suite/worktree.rs" "worktree_rejects_ignored_config_before_allocation" Sync;
  ]

let exec_test_file_count = List.length exec_test_files
let exec_test_case_count = List.length exec_test_cases

let exec_test_total_lines =
  List.fold_left (fun acc f -> acc + f.etf_lines) 0 exec_test_files

let exec_test_total_declared =
  List.fold_left (fun acc f -> acc + f.etf_tests) 0 exec_test_files

let exec_tests_in_file path =
  List.filter (fun c -> c.etc_file = path) exec_test_cases

let exec_test_kind_count kind =
  List.length (List.filter (fun c -> c.etc_kind = kind) exec_test_cases)

(* Linux x64 replay surface: every module except the
   macos-only seatbelt module.  Per-test cfg arms inside
   files further restrict individual cases upstream;
   those arms are registered in etf_cfg, not resolved
   here (no execution this round). *)
let exec_test_linux_replay_cases =
  List.filter
    (fun c -> c.etc_file <> "exec/tests/suite/seatbelt.rs")
    exec_test_cases

let exec_test_replay_plan =
  [
    "build the single exec \"all\" test binary (autotests = false)";
    "run suite modules in suite/mod.rs declaration order";
    "skip seatbelt on Linux x64 (cfg target_os = macos)";
    "compare status, stdout/stderr separation and CODEX_HOME state per test";
    "compare wiremock request bodies where the test mounts a mock model";
    "compare JSONL event lines for event_processor_with_json_output";
    "shard as Bazel exec-all-test x8 with no-sandbox tag when replaying under Bazel";
  ]

let exec19_goldens_check () =
  [
    ("24 exec test files", exec_test_file_count = 24);
    ("8697 exec test lines", exec_test_total_lines = 8697);
    ("136 exec tests inventoried", exec_test_case_count = 136);
    ( "declared per-file counts sum to inventory",
      exec_test_total_declared = exec_test_case_count );
    ("40 sync tests", exec_test_kind_count Sync = 40);
    ("24 default tokio tests", exec_test_kind_count Async_default = 24);
    ("1 worker_threads=1 test", exec_test_kind_count Async_w1 = 1);
    ("66 worker_threads=2 tests", exec_test_kind_count Async_w2 = 66);
    ("5 worker_threads=4 tests", exec_test_kind_count Async_w4 = 5);
    ("21 suite modules in order", List.length suite_module_order = 21);
    ( "test names unique",
      let names = List.map (fun c -> c.etc_name) exec_test_cases in
      List.length (List.sort_uniq compare names) = List.length names );
    ( "every case file is a declared file",
      List.for_all
        (fun c ->
          List.exists (fun f -> f.etf_path = c.etc_file) exec_test_files)
        exec_test_cases );
    ( "per-file inventory matches declared count",
      List.for_all
        (fun f ->
          List.length (exec_tests_in_file f.etf_path) = f.etf_tests)
        exec_test_files );
    ( "linux replay excludes only seatbelt 15",
      List.length exec_test_linux_replay_cases = 136 - 15 );
    ( "fixture pinned verbatim",
      apply_patch_freeform_final_fixture
      = "class BaseClass:\n  def method():\n\n    return True\n" );
  ]
