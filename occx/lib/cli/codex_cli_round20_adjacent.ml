(* Cli round-20 adjacent-crate inventory (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Rounds 1-19 inventoried cli/exec/arg0's own directories
   fully, but the five crates whose flag groups flatten
   into the cli spec were only transcribed at the flag
   surface: utils/cli, websocket-auth, exec-server-cli,
   tcp-tunnel, execpolicy (COVERAGE "Flattened
   flag-definition sources").  This module pins their
   whole file surface 1:1 from upstream 52baeae: every
   file (path, lines, bytes, kind), every #[test] /
   #[tokio::test] case (file, name, kind), every Cargo
   dependency entry (crate, section, name, spec verbatim)
   and every literal env name read/set in their sources
   (names only, no values).  The exec-server-cli insta
   snapshot is registered by path/size; its body follows
   the round-18 snap semantics.  Registration only --
   nothing executed (hard rule).

   Reuse: ococ lib/cli.ml, lib/json.ml, lib/platform.ml
   and sqrequest/ checked -- opencode/Bun semantics, no
   codex adjacent-crate wording, nothing carried verbatim
   per lion criterion; no link to ocaml_opencode_lib
   (copy-style reuse only).  In-library reuse:
   Codex_cli_round19_manifests / _env table shapes.
   New-write share: 100% (inventories are upstream data
   copied 1:1 per the copy rule). *)

type adjacent_file = {
  af_crate : string;
  af_path : string; (* repo-relative under codex-rs/ *)
  af_lines : int;
  af_bytes : int;
  af_kind : string; (* rs | rs-test | snap | manifest | other *)
}

type adjacent_test = {
  at_crate : string;
  at_file : string;
  at_name : string;
  at_kind : string; (* sync | tokio *)
}

type adjacent_dep = {
  ad_crate : string;
  ad_section : string;
  ad_name : string;
  ad_spec : string; (* verbatim Cargo.toml right-hand side *)
}

let adjacent_crates =
  [ "utils/cli"; "websocket-auth"; "exec-server-cli";
    "tcp-tunnel"; "execpolicy" ]

let adjacent_files =
  [
    { af_crate = "utils/cli"; af_path = "utils/cli/BUILD.bazel"; af_lines = 6; af_bytes = 115; af_kind = "manifest" };
    { af_crate = "utils/cli"; af_path = "utils/cli/Cargo.toml"; af_lines = 21; af_bytes = 438; af_kind = "manifest" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/approval_mode_cli_arg.rs"; af_lines = 25; af_bytes = 710; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/cloud_options.rs"; af_lines = 87; af_bytes = 2892; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/config_override.rs"; af_lines = 384; af_bytes = 15099; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/conversation_flag.rs"; af_lines = 57; af_bytes = 2146; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/format_env_display.rs"; af_lines = 72; af_bytes = 1864; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/legacy_fields.rs"; af_lines = 355; af_bytes = 32553; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/lib.rs"; af_lines = 27; af_bytes = 900; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/override_usage.rs"; af_lines = 66; af_bytes = 1903; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/override_usage_tests.rs"; af_lines = 87; af_bytes = 2936; af_kind = "rs-test" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/resume_command.rs"; af_lines = 103; af_bytes = 3600; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/sandbox_mode_cli_arg.rs"; af_lines = 46; af_bytes = 1425; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/server_startup.rs"; af_lines = 191; af_bytes = 7630; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/shared_options.rs"; af_lines = 228; af_bytes = 7746; af_kind = "rs" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/shared_options_tests.rs"; af_lines = 30; af_bytes = 870; af_kind = "rs-test" };
    { af_crate = "utils/cli"; af_path = "utils/cli/src/terminal_text.rs"; af_lines = 79; af_bytes = 3206; af_kind = "rs" };
    { af_crate = "websocket-auth"; af_path = "websocket-auth/BUILD.bazel"; af_lines = 6; af_bytes = 131; af_kind = "manifest" };
    { af_crate = "websocket-auth"; af_path = "websocket-auth/Cargo.toml"; af_lines = 28; af_bytes = 675; af_kind = "manifest" };
    { af_crate = "websocket-auth"; af_path = "websocket-auth/src/auth_tests.rs"; af_lines = 288; af_bytes = 9123; af_kind = "rs-test" };
    { af_crate = "websocket-auth"; af_path = "websocket-auth/src/lib.rs"; af_lines = 481; af_bytes = 16643; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/BUILD.bazel"; af_lines = 17; af_bytes = 630; af_kind = "manifest" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/Cargo.toml"; af_lines = 61; af_bytes = 2026; af_kind = "manifest" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/command.rs"; af_lines = 522; af_bytes = 21343; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/config.rs"; af_lines = 344; af_bytes = 12752; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/config_tests.rs"; af_lines = 198; af_bytes = 7191; af_kind = "rs-test" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_args_tests.rs"; af_lines = 380; af_bytes = 11074; af_kind = "rs-test" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_auth.rs"; af_lines = 82; af_bytes = 2758; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_auth_tests.rs"; af_lines = 658; af_bytes = 26508; af_kind = "rs-test" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_credential.rs"; af_lines = 268; af_bytes = 9071; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_credential_tests.rs"; af_lines = 215; af_bytes = 8109; af_kind = "rs-test" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_telemetry.rs"; af_lines = 193; af_bytes = 5866; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/exec_server_telemetry_tests.rs"; af_lines = 33; af_bytes = 1114; af_kind = "rs-test" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/lib.rs"; af_lines = 38; af_bytes = 1310; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/main.rs"; af_lines = 14; af_bytes = 427; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/src/snapshots/codex_exec_server_cli__command__tests__standalone_help_documents_executor_options.snap"; af_lines = 137; af_bytes = 4308; af_kind = "snap" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/tests/plugin_reconcile.rs"; af_lines = 192; af_bytes = 7748; af_kind = "rs" };
    { af_crate = "exec-server-cli"; af_path = "exec-server-cli/tests/standalone.rs"; af_lines = 261; af_bytes = 10792; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/BUILD.bazel"; af_lines = 6; af_bytes = 123; af_kind = "manifest" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/Cargo.toml"; af_lines = 35; af_bytes = 1316; af_kind = "manifest" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/README.md"; af_lines = 26; af_bytes = 2409; af_kind = "other" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/http2.rs"; af_lines = 128; af_bytes = 4460; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/http2_tests.rs"; af_lines = 282; af_bytes = 12348; af_kind = "rs-test" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/lib.rs"; af_lines = 273; af_bytes = 9060; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/ssh.rs"; af_lines = 182; af_bytes = 6711; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/ssh_tests.rs"; af_lines = 112; af_bytes = 3077; af_kind = "rs-test" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/tcp.rs"; af_lines = 135; af_bytes = 4755; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/transport.rs"; af_lines = 262; af_bytes = 9204; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/transport_tests.rs"; af_lines = 367; af_bytes = 12656; af_kind = "rs-test" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/websocket.rs"; af_lines = 125; af_bytes = 4596; af_kind = "rs" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/src/websocket_tests.rs"; af_lines = 299; af_bytes = 11016; af_kind = "rs-test" };
    { af_crate = "tcp-tunnel"; af_path = "tcp-tunnel/tests/real-ssh.sh"; af_lines = 40; af_bytes = 1521; af_kind = "other" };
    { af_crate = "execpolicy"; af_path = "execpolicy/BUILD.bazel"; af_lines = 6; af_bytes = 123; af_kind = "manifest" };
    { af_crate = "execpolicy"; af_path = "execpolicy/Cargo.toml"; af_lines = 35; af_bytes = 920; af_kind = "manifest" };
    { af_crate = "execpolicy"; af_path = "execpolicy/README.md"; af_lines = 99; af_bytes = 4651; af_kind = "other" };
    { af_crate = "execpolicy"; af_path = "execpolicy/examples/example.codexpolicy"; af_lines = 78; af_bytes = 1342; af_kind = "other" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/amend.rs"; af_lines = 342; af_bytes = 11310; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/error.rs"; af_lines = 47; af_bytes = 1453; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/execpolicycheck.rs"; af_lines = 95; af_bytes = 2894; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/lib.rs"; af_lines = 31; af_bytes = 1185; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/main.rs"; af_lines = 18; af_bytes = 388; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/parser.rs"; af_lines = 461; af_bytes = 14889; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/sandbox_migration.rs"; af_lines = 123; af_bytes = 4125; af_kind = "rs" };
    { af_crate = "execpolicy"; af_path = "execpolicy/src/sandbox_migration_tests.rs"; af_lines = 58; af_bytes = 2157; af_kind = "rs-test" };
    { af_crate = "execpolicy"; af_path = "execpolicy/tests/basic.rs"; af_lines = 1086; af_bytes = 33948; af_kind = "rs" };
  ]

let adjacent_tests =
  [
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "legacy_override_labels_mask_names_and_deduplicate_spellings"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "malformed_overrides_do_not_hide_unknown_fields"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "guardian_positions_follow_the_frozen_field_order"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "parses_basic_scalar"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "parses_bool"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "fails_on_unquoted_string"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "parses_array"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "canonicalizes_use_legacy_landlock_alias"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "prepends_root_overrides"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/config_override.rs"; at_name = "parses_inline_table"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/format_env_display.rs"; at_name = "returns_dash_when_empty"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/format_env_display.rs"; at_name = "formats_sorted_env_pairs"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/format_env_display.rs"; at_name = "formats_env_vars_with_dollar_prefix"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/format_env_display.rs"; at_name = "combines_env_pairs_and_vars"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/override_usage_tests.rs"; at_name = "launch_counts_redact_dynamic_names_and_deduplicate_keys"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/override_usage_tests.rs"; at_name = "aliases_count_as_one_canonical_field"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/override_usage_tests.rs"; at_name = "tui_migration_hint_groups_only_explicit_migrating_keys"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/override_usage_tests.rs"; at_name = "tui_model_hint_recommends_model_flag_for_new_conversations"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "prefers_name_over_id"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "formats_thread_id_when_name_is_missing"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "returns_none_without_a_resume_target"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "quotes_thread_names_when_needed"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "resume_hint_names_picker_item_with_id"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "resume_hint_uses_direct_id_command_without_name"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/resume_command.rs"; at_name = "resume_hint_requires_thread_id"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/sandbox_mode_cli_arg.rs"; at_name = "maps_cli_args_to_protocol_modes"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/shared_options_tests.rs"; at_name = "inherits_worktree_from_root_without_clearing_subcommand_choice"; at_kind = "sync" };
    { at_crate = "utils/cli"; at_file = "utils/cli/src/shared_options_tests.rs"; at_name = "applies_worktree_subcommand_override_without_clearing_root_choice"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "detects_unauthenticated_non_loopback_listener"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "capability_token_args_require_token_file_or_hash"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "capability_token_args_accept_token_hash"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "capability_token_args_reject_multiple_token_sources"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "capability_token_args_reject_malformed_token_hash"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "capability_token_hash_policy_authorizes_matching_bearer_token"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_args_require_mode_when_mode_specific_flags_are_set"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_args_default_clock_skew_and_trim_optional_claims"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_token_verification_rejects_tampering"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_token_verification_accepts_valid_token"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_token_verification_accepts_multiple_audiences"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_token_verification_rejects_alg_none_tokens"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "signed_bearer_token_verification_rejects_missing_exp"; at_kind = "sync" };
    { at_crate = "websocket-auth"; at_file = "websocket-auth/src/auth_tests.rs"; at_name = "validate_signed_bearer_secret_rejects_short_secret"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "executor_reconcile_ignores_trusted_project_settings"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "executor_reconcile_requires_runtime_setup_for_both_assertion_modes"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "executor_reconcile_waits_for_required_managed_configuration"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "exec_server_remote_auth_accepts_api_key_auth"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "exec_server_remote_api_key_auth_accepts_https_openai_domains"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "exec_server_remote_api_key_auth_accepts_http_loopback"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "exec_server_remote_api_key_auth_rejects_http_openai_domain"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "exec_server_remote_api_key_auth_rejects_suffix_spoof"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/config_tests.rs"; at_name = "stdin_chatgpt_account_must_match_the_token_claim"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_defaults_preserve_local_and_noise_modes"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "remote_forwarder_skips_cloud_config"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_parses_direct_aws_options"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_parses_executor_credential_options"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_rejects_missing_or_conflicting_remote_options"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_transport_and_aws_options_require_registration_arguments"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_sigv4_does_not_enable_aws_auth_for_noise"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_direct_forwarding_remains_rejected"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "exec_server_forward_parses_shared_remote_options"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "standalone_help_documents_executor_options"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_args_tests.rs"; at_name = "inbound_noise_requires_registered_noise_transport"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "chatgpt_executor_follows_disk_rotation_without_restart"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "chatgpt_executor_rejects_account_switch_and_recovers_original_identity"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "chatgpt_executor_does_not_reuse_credentials_after_logout"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "executor_rejects_incomplete_or_empty_bearer"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "chatgpt_executor_rejects_rotation_with_incomplete_identity"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "chatgpt_executor_rejects_changed_user_and_workspace_policy"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "chatgpt_executor_rejects_same_owner_agent_identity"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "executor_concurrent_rotation_checks_identity_before_refresh"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "executor_refresh_survives_cancelled_caller"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "signs_requests_without_changing_payload_or_metadata"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "invalid_signing_request_is_a_permanent_auth_error"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_auth_tests.rs"; at_name = "invalid_signing_configuration_is_rejected"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_credential_tests.rs"; at_name = "waits_for_initial_rotation_replaces_token_and_eof_clears_auth"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_credential_tests.rs"; at_name = "malformed_rotations_latch_failure_and_clear_existing_credential"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_credential_tests.rs"; at_name = "eof_before_a_complete_frame_never_authenticates"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_credential_tests.rs"; at_name = "expiry_is_checked_again_on_every_request"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_credential_tests.rs"; at_name = "parser_rejects_unsupported_schema_without_exposing_input"; at_kind = "sync" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/src/exec_server_telemetry_tests.rs"; at_name = "parent_disconnect_still_stops_executor_after_signal_listener_error"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/tests/plugin_reconcile.rs"; at_name = "managed_executor_uses_the_placeholder_without_an_account_id"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/tests/plugin_reconcile.rs"; at_name = "executor_accepts_token_rotation_but_rejects_account_switches"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/tests/plugin_reconcile.rs"; at_name = "registered_executor_hides_reconcile_when_plugins_are_disabled"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/tests/standalone.rs"; at_name = "registration_bearer_rejects_plaintext_remote_registry"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/tests/standalone.rs"; at_name = "registration_uses_its_bearer_before_and_after_desktop_sign_in"; at_kind = "tokio" };
    { at_crate = "exec-server-cli"; at_file = "exec-server-cli/tests/standalone.rs"; at_name = "standalone_initializes_reports_version_and_runs_helpers"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/http2_tests.rs"; at_name = "trusted_h2_requires_settings_and_certificate"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/http2_tests.rs"; at_name = "forwards_interactive_data_and_rejects_before_upload"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/http2_tests.rs"; at_name = "reaches_third_address_while_two_tls_peers_stall"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/http2_tests.rs"; at_name = "proxy_only_egress_keeps_gateway_credentials_inside_tls"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/ssh_tests.rs"; at_name = "routes_oauth_and_legacy_without_ambiguous_authority"; at_kind = "sync" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/ssh_tests.rs"; at_name = "rejects_bad_origin_and_route_before_loading_credentials"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/ssh_tests.rs"; at_name = "rejects_invalid_credentials_and_sanitizes_peer_errors"; at_kind = "sync" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/transport_tests.rs"; at_name = "prefers_admitted_quic_without_opening_tcp"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/transport_tests.rs"; at_name = "blocked_udp_uses_admitted_h2"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/transport_tests.rs"; at_name = "quic_handshake_without_working_http3_does_not_defeat_h2"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/transport_tests.rs"; at_name = "admission_rejection_is_terminal"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/transport_tests.rs"; at_name = "setup_deadline_includes_connect_response"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/transport_tests.rs"; at_name = "real_ssh_delivery_over_http3"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/websocket_tests.rs"; at_name = "blocked_h3_and_h2_fall_back_before_banner_and_preserve_half_close"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/websocket_tests.rs"; at_name = "backend_eof_still_allows_upload"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/websocket_tests.rs"; at_name = "gateway_forbidden_does_not_retry"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/websocket_tests.rs"; at_name = "forced_websocket_verifies_tls_before_reading_credentials"; at_kind = "tokio" };
    { at_crate = "tcp-tunnel"; at_file = "tcp-tunnel/src/websocket_tests.rs"; at_name = "http1_only_upgrade_does_not_follow_redirects"; at_kind = "tokio" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/amend.rs"; at_name = "appends_rule_and_creates_directories"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/amend.rs"; at_name = "appends_rule_without_duplicate_newline"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/amend.rs"; at_name = "inserts_newline_when_missing_before_append"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/amend.rs"; at_name = "appends_network_rule"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/amend.rs"; at_name = "appends_prefix_and_network_rules"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/amend.rs"; at_name = "rejects_wildcard_network_rule_host"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/src/sandbox_migration_tests.rs"; at_name = "removes_banned_allow_rules_once"; at_kind = "tokio" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "append_allow_prefix_rule_dedupes_existing_rule"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "network_rules_compile_into_domain_lists"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "network_rule_rejects_wildcard_hosts"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "basic_match"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "justification_is_attached_to_forbidden_matches"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "justification_can_be_used_with_allow_decision"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "justification_cannot_be_empty"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "add_prefix_rule_extends_policy"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "add_prefix_rule_rejects_empty_prefix"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "parses_multiple_policy_files"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "only_first_token_alias_expands_to_multiple_rules"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "tail_aliases_are_not_cartesian_expanded"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "match_and_not_match_examples_are_enforced"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "strictest_decision_wins_across_matches"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "strictest_decision_across_multiple_commands"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "heuristics_match_is_returned_when_no_policy_matches"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "parses_host_executable_paths"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_rejects_non_absolute_path"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_rejects_name_with_path_separator"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_rejects_path_with_wrong_basename"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_last_definition_wins"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_resolution_uses_basename_rule_when_allowed"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "inherited_absolute_amendments_preserve_managed_basename_restrictions"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "inherited_absolute_amendment_respects_existing_exact_denials"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "prefix_rule_examples_honor_host_executable_resolution"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "canonical_host_executable_resolution_uses_only_relevant_declarations"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_resolution_respects_explicit_empty_allowlist"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_resolution_ignores_path_not_in_allowlist"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_resolution_falls_back_without_mapping"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "host_executable_resolution_does_not_override_exact_match"; at_kind = "sync" };
    { at_crate = "execpolicy"; at_file = "execpolicy/tests/basic.rs"; at_name = "canonical_matching_prefix_matches_each_token"; at_kind = "sync" };
  ]

let adjacent_deps =
  [
    { ad_crate = "utils/cli"; ad_section = "dependencies"; ad_name = "clap"; ad_spec = "{ workspace = true, features = [\"derive\", \"wrap_help\"] }" };
    { ad_crate = "utils/cli"; ad_section = "dependencies"; ad_name = "codex-protocol"; ad_spec = "{ workspace = true }" };
    { ad_crate = "utils/cli"; ad_section = "dependencies"; ad_name = "codex-shell-command"; ad_spec = "{ workspace = true }" };
    { ad_crate = "utils/cli"; ad_section = "dependencies"; ad_name = "serde"; ad_spec = "{ workspace = true }" };
    { ad_crate = "utils/cli"; ad_section = "dependencies"; ad_name = "toml"; ad_spec = "{ workspace = true }" };
    { ad_crate = "utils/cli"; ad_section = "dev-dependencies"; ad_name = "pretty_assertions"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "anyhow"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "clap"; ad_spec = "{ workspace = true, features = [\"derive\"] }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "codex-utils-absolute-path"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "constant_time_eq"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "http"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "jsonwebtoken"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "serde"; ad_spec = "{ workspace = true, features = [\"derive\"] }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "sha2"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dependencies"; ad_name = "time"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dev-dependencies"; ad_name = "base64"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dev-dependencies"; ad_name = "hmac"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dev-dependencies"; ad_name = "pretty_assertions"; ad_spec = "{ workspace = true }" };
    { ad_crate = "websocket-auth"; ad_section = "dev-dependencies"; ad_name = "serde_json"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "anyhow"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "clap"; ad_spec = "{ workspace = true, features = [\"derive\", \"env\"] }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-api"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-app-server"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-arg0"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-aws-auth"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-build-info"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-cloud-config"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-config"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-core"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-exec-server"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-http-client"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-login"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-model-provider"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-protocol"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-sandboxing"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-utils-absolute-path"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-utils-cli"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "codex-websocket-auth"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "http"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "serde"; ad_spec = "{ workspace = true, features = [\"derive\"] }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "serde_json"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "tokio"; ad_spec = "{ workspace = true, features = [\"macros\", \"rt-multi-thread\", \"signal\", \"sync\", \"time\"] }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "toml"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "tracing"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "tracing-subscriber"; ad_spec = "{ workspace = true, features = [\"env-filter\"] }" };
    { ad_crate = "exec-server-cli"; ad_section = "dependencies"; ad_name = "url"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "target.'cfg(all(target_os = \"linux\", target_env = \"musl\", any(target_arch = \"x86_64\", target_arch = \"aarch64\")))'.dependencies"; ad_name = "tikv-jemallocator"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "assert_matches"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "chrono"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "codex-exec-server-test-support"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "codex-utils-cargo-bin"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "codex-utils-process"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "futures"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "insta"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "jsonwebtoken"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "pretty_assertions"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "tempfile"; ad_spec = "{ workspace = true }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "tokio"; ad_spec = "{ workspace = true, features = [\"io-util\", \"process\"] }" };
    { ad_crate = "exec-server-cli"; ad_section = "dev-dependencies"; ad_name = "wiremock"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "anyhow"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "bytes"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "clap"; ad_spec = "{ workspace = true, features = [\"derive\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "futures"; ad_spec = "{ workspace = true, features = [\"std\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "h2"; ad_spec = "\"0.4.19\"" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "h3"; ad_spec = "{ git = \"https://github.com/hyperium/h3\", rev = \"e07e69412876f7e26f026bd75a48b2704d8c8283\" }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "h3-quinn"; ad_spec = "{ git = \"https://github.com/hyperium/h3\", rev = \"e07e69412876f7e26f026bd75a48b2704d8c8283\" }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "http"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "hyper-rustls"; ad_spec = "{ version = \"0.27\", default-features = false, features = [\"http1\", \"ring\", \"tls12\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "hyper-util"; ad_spec = "{ workspace = true, features = [\"client-legacy\", \"client-proxy\", \"client-proxy-system\", \"http1\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "quinn"; ad_spec = "{ version = \"0.11\", default-features = false, features = [\"runtime-tokio\", \"rustls-ring\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "rustls"; ad_spec = "{ workspace = true, features = [\"ring\", \"std\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "rustls-native-certs"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "tokio"; ad_spec = "{ workspace = true, features = [\"io-util\", \"macros\", \"net\", \"rt-multi-thread\", \"sync\", \"time\"] }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "tokio-rustls"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "tokio-tungstenite"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "tower-service"; ad_spec = "\"0.3\"" };
    { ad_crate = "tcp-tunnel"; ad_section = "dependencies"; ad_name = "url"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dev-dependencies"; ad_name = "pretty_assertions"; ad_spec = "{ workspace = true }" };
    { ad_crate = "tcp-tunnel"; ad_section = "dev-dependencies"; ad_name = "rcgen"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "anyhow"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "clap"; ad_spec = "{ workspace = true, features = [\"derive\"] }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "codex-execpolicy-rules"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "codex-utils-absolute-path"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "multimap"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "serde"; ad_spec = "{ workspace = true, features = [\"derive\"] }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "serde_json"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "shlex"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "starlark"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "tempfile"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "thiserror"; ad_spec = "{ workspace = true }" };
    { ad_crate = "execpolicy"; ad_section = "dependencies"; ad_name = "tokio"; ad_spec = "{ workspace = true, features = [\"fs\", \"io-util\", \"macros\", \"rt\"] }" };
    { ad_crate = "execpolicy"; ad_section = "dev-dependencies"; ad_name = "pretty_assertions"; ad_spec = "{ workspace = true }" };
  ]

let adjacent_env_names =
  [
    ("CARGO_PKG_VERSION", 4);
    ("PATH", 1);
    ("PORTALS_TEST_KEY", 1);
    ("PORTALS_TEST_PROXY", 1);
    ("PORTALS_TEST_SSHD_PORT", 1);
    ("USER", 1);
  ]

let adjacent_file_count = List.length adjacent_files
let adjacent_test_count = List.length adjacent_tests
let adjacent_dep_count = List.length adjacent_deps
let adjacent_env_count = List.length adjacent_env_names

let files_in_crate crate =
  List.filter (fun f -> f.af_crate = crate) adjacent_files

let tests_in_crate crate =
  List.filter (fun t -> t.at_crate = crate) adjacent_tests

let deps_in_crate crate =
  List.filter (fun d -> d.ad_crate = crate) adjacent_deps

let lines_in_crate crate =
  List.fold_left (fun acc f -> acc + f.af_lines) 0 (files_in_crate crate)

let adjacent_snapshots =
  List.filter (fun f -> f.af_kind = "snap") adjacent_files

let adjacent_manifests =
  List.filter (fun f -> f.af_kind = "manifest") adjacent_files

let test_names_unique_per_file () =
  let keys =
    List.map (fun t -> t.at_file ^ "#" ^ t.at_name) adjacent_tests
  in
  List.length (List.sort_uniq compare keys) = List.length keys

let render_adjacent_summary () =
  String.concat ""
    (List.map
       (fun crate ->
         Printf.sprintf "%s files=%d lines=%d tests=%d deps=%d\n" crate
           (List.length (files_in_crate crate))
           (lines_in_crate crate)
           (List.length (tests_in_crate crate))
           (List.length (deps_in_crate crate)))
       adjacent_crates)

let adjacent20_goldens_check () =
  [
    ("5 adjacent crates", List.length adjacent_crates = 5);
    ( "every crate has files, tests and deps",
      List.for_all
        (fun crate ->
          files_in_crate crate <> [] && tests_in_crate crate <> []
          && deps_in_crate crate <> [])
        adjacent_crates );
    ("test names unique per file", test_names_unique_per_file ());
    ( "summary renders one line per crate",
      List.length
        (String.split_on_char '\n' (render_adjacent_summary ()))
      = 6 );
    ( "every file path is under its crate",
      List.for_all
        (fun f ->
          let prefix = f.af_crate ^ "/" in
          String.length f.af_path >= String.length prefix
          && String.sub f.af_path 0 (String.length prefix) = prefix)
        adjacent_files );
  ]
