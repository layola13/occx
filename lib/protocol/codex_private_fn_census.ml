(* Completeness round 29 (2026-12-25), protocol line: private-fn
   layer census + absent-private-fn registry.

   Method: upstream codex 52baeae, owned crates protocol /
   history / rollout / state / app-server-protocol / prompts +
   the named utils subcrates.  Non-test .rs (not tests/, not
   *_tests.rs, not tests.rs; #[cfg(test)] modules stripped).
   A private fn is a fn declaration with no pub visibility:
   free fns (indent 0), inherent and trait impl methods
   (indent 4; trait methods carry no pub in Rust), fn-local
   impl methods (indent 8/12), and macOS extern "C"
   declarations.  Lexical census: 1,390 private fns (504 free,
   864 at impl indent, 16 at indent 8, 6 at indent 12);
   1,587 pub fns, absent 0.  Of the private fns, 275
   occurrences (228 unique names) occurred nowhere as an
   identifier in occx/lib/protocol at round start (de4f3ea3):
   protocol 65, history 15, rollout 68, state 58,
   app-server-protocol 44, prompts 9, utils 16.  By kind:
   138 free, 62 inherent methods, 62 trait methods, 2 fn-local
   (CompressionStats scanned/measured), 11 macOS acl externs.
   Absent is an upper bound (most were bodied under prefixed
   names: stats_scanned_file, accumulator_push_item_change,
   truncate_output_items, sink guards); round 29 gives every
   absent occurrence an exact-name home in the module recorded
   per entry, owner submodules where a name repeats.
   Production deviation found and fixed: log sink guard
   (bare sqlx targets, codex_otel prefix, h2 ping-pong exact
   target) in Codex_state_log_reclamation_runtime.
   ococ overlap registered only; nothing reused. *)

type private_fn_census = {
  census_crate : string;
  census_private_fns : int;
  census_absent : int;
}

let private_fn_censuses = [
    { census_crate = "protocol"; census_private_fns = 353; census_absent = 65 };
    { census_crate = "history"; census_private_fns = 61; census_absent = 15 };
    { census_crate = "rollout"; census_private_fns = 232; census_absent = 68 };
    { census_crate = "state"; census_private_fns = 191; census_absent = 58 };
    { census_crate = "app-server-protocol"; census_private_fns = 391; census_absent = 44 };
    { census_crate = "prompts"; census_private_fns = 40; census_absent = 9 };
    { census_crate = "utils/absolute-path"; census_private_fns = 21; census_absent = 3 };
    { census_crate = "utils/string"; census_private_fns = 9; census_absent = 1 };
    { census_crate = "utils/output-truncation"; census_private_fns = 9; census_absent = 1 };
    { census_crate = "utils/json-equality"; census_private_fns = 8; census_absent = 2 };
    { census_crate = "utils/path-uri"; census_private_fns = 59; census_absent = 5 };
    { census_crate = "utils/model-facing-id"; census_private_fns = 9; census_absent = 2 };
    { census_crate = "utils/redacted-string"; census_private_fns = 7; census_absent = 2 };
  ]

type layer_census = {
  layer_private_fns : int;
  layer_free : int;
  layer_impl_indent : int;
  layer_indent8 : int;
  layer_indent12 : int;
  layer_pub_fns : int;
  layer_pub_absent : int;
  layer_absent_occurrences : int;
  layer_absent_unique : int;
  layer_absent_free : int;
  layer_absent_inherent : int;
  layer_absent_trait : int;
  layer_absent_fn_local : int;
  layer_absent_extern : int;
}

let layer_census =
  { layer_private_fns = 1_390; layer_free = 504;
    layer_impl_indent = 864; layer_indent8 = 16;
    layer_indent12 = 6; layer_pub_fns = 1_587;
    layer_pub_absent = 0; layer_absent_occurrences = 275;
    layer_absent_unique = 228; layer_absent_free = 138;
    layer_absent_inherent = 62; layer_absent_trait = 62;
    layer_absent_fn_local = 2; layer_absent_extern = 11 }

type absent_private_fn = {
  fn_crate : string;
  fn_file : string;
  fn_indent : int;
  fn_name : string;
  fn_module : string;
}

let absent_private_fns = [
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/agent_path.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/agent_path.rs"; fn_indent = 4; fn_name = "as_ref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/agent_path.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/agent_path.rs"; fn_indent = 0; fn_name = "validate_absolute_path"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/agent_path.rs"; fn_indent = 0; fn_name = "validate_relative_reference"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/config_types.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/config_types.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/config_types.rs"; fn_indent = 0; fn_name = "string_enum_schema_with_description"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/config_types.rs"; fn_indent = 0; fn_name = "default_provider_auth_cwd"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/config_types.rs"; fn_indent = 0; fn_name = "is_default_provider_auth_cwd"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/config_types.rs"; fn_indent = 4; fn_name = "settings_ref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/error.rs"; fn_indent = 4; fn_name = "display_body"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/exec_output.rs"; fn_indent = 0; fn_name = "decode_bytes"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/exec_output.rs"; fn_indent = 0; fn_name = "is_windows_1252_punct"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/hooks.rs"; fn_indent = 0; fn_name = "deserialize_mcp_tool_input"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/legacy_events.rs"; fn_indent = 4; fn_name = "receiver_agent_identity"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models.rs"; fn_indent = 4; fn_name = "from_paths"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models.rs"; fn_indent = 4; fn_name = "from_sandbox_policy"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models.rs"; fn_indent = 4; fn_name = "materialize_project_roots_with"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models.rs"; fn_indent = 4; fn_name = "internal_chat_message_metadata_passthrough_mut"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/num_format.rs"; fn_indent = 0; fn_name = "make_local_formatter"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/num_format.rs"; fn_indent = 0; fn_name = "make_en_us_formatter"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 0; fn_name = "deserialize_optional_model_selector"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 0; fn_name = "default_true"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 0; fn_name = "is_true"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 4; fn_name = "deref_mut"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/openai_models.rs"; fn_indent = 0; fn_name = "deserialize_optional_rfc3339_timestamp"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permission_profile_intersection.rs"; fn_indent = 0; fn_name = "bind_slash_tmp"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permission_profile_intersection.rs"; fn_indent = 0; fn_name = "is_metadata_name"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permission_profile_intersection.rs"; fn_indent = 0; fn_name = "normalize_policy"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permission_profile_intersection.rs"; fn_indent = 0; fn_name = "slash_tmp_root"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 4; fn_name = "get_writable_roots_with_cwd_impl"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 4; fn_name = "unreadable_roots"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 0; fn_name = "resolve_file_system_path"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 0; fn_name = "with_local_policy_context"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 0; fn_name = "local_temporary_directories"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 0; fn_name = "has_explicit_resolved_path_entry"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions.rs"; fn_indent = 0; fn_name = "protected_metadata_names_for_writable_root"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "path_contains_protected_metadata_name"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 0; fn_name = "default_item_completed_at_ms"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/protocol.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/response_item_id.rs"; fn_indent = 4; fn_name = "partial_cmp"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/response_item_id.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/response_item_id.rs"; fn_indent = 4; fn_name = "as_ref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/review_format.rs"; fn_indent = 0; fn_name = "format_location"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/sanitized_git_url.rs"; fn_indent = 4; fn_name = "as_ref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/sanitized_git_url.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/shell_environment.rs"; fn_indent = 4; fn_name = "make_vars"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/shell_environment.rs"; fn_indent = 4; fn_name = "make_vars"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/tool_name.rs"; fn_indent = 4; fn_name = "partial_cmp"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/items/display.rs"; fn_indent = 4; fn_name = "is_referenceable"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; fn_indent = 4; fn_name = "set_result_id"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; fn_indent = 4; fn_name = "clear_value"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; fn_indent = 4; fn_name = "retain_resource_access"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; fn_indent = 4; fn_name = "omit_if_smaller"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; fn_indent = 4; fn_name = "ensure_tool_call_metadata"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; fn_indent = 4; fn_name = "bound_executed_tool_calls_with_budget"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "protocol"; fn_file = "codex-rs/protocol/src/permissions/local_aliases.rs"; fn_indent = 4; fn_name = "with_path"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/lib.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/lib.rs"; fn_indent = 4; fn_name = "deref_mut"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/lib.rs"; fn_indent = 4; fn_name = "schema_id"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/lib.rs"; fn_indent = 4; fn_name = "schema_id"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/lib.rs"; fn_indent = 0; fn_name = "session_cwd_from_items"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/model_id_ordinals.rs"; fn_indent = 0; fn_name = "envelope_ordinal"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/retained_context.rs"; fn_indent = 4; fn_name = "fits_record_budget"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/retained_context.rs"; fn_indent = 4; fn_name = "bound_user_family"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/retained_context.rs"; fn_indent = 4; fn_name = "bound_sender_deliveries"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/retained_context.rs"; fn_indent = 4; fn_name = "record_order"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/rollout_payload.rs"; fn_indent = 4; fn_name = "expecting"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/rollout_payload.rs"; fn_indent = 4; fn_name = "visit_map"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/rollout_payload.rs"; fn_indent = 4; fn_name = "next_key_seed"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/rollout_payload.rs"; fn_indent = 4; fn_name = "next_value_seed"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "history"; fn_file = "codex-rs/history/src/rollout_payload.rs"; fn_indent = 4; fn_name = "size_hint"; fn_module = "codex_private_fn_protocol_history_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 8; fn_name = "scanned_file"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 8; fn_name = "measured_file"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 4; fn_name = "drain_compression_jobs"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 4; fn_name = "collect_next_compression_job"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 4; fn_name = "is_cold"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 4; fn_name = "same_file_state"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression.rs"; fn_indent = 4; fn_name = "saturating_i64"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/image_envelope.rs"; fn_indent = 0; fn_name = "mark_slots"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/image_fields.rs"; fn_indent = 4; fn_name = "replace_in_user_event"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list.rs"; fn_indent = 0; fn_name = "traverse_directories_for_paths"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list.rs"; fn_indent = 0; fn_name = "traverse_flat_paths"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list.rs"; fn_indent = 0; fn_name = "traverse_directories_for_paths_created"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list.rs"; fn_indent = 0; fn_name = "traverse_directories_for_paths_updated"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list.rs"; fn_indent = 0; fn_name = "traverse_flat_paths_created"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list.rs"; fn_indent = 0; fn_name = "traverse_flat_paths_updated"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list_files.rs"; fn_indent = 0; fn_name = "run_scan"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list_files.rs"; fn_indent = 4; fn_name = "check_cancelled"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list_files.rs"; fn_indent = 0; fn_name = "collect_dirs_desc_sync"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list_files.rs"; fn_indent = 0; fn_name = "collect_files"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list_files.rs"; fn_indent = 0; fn_name = "collect_flat_rollout_files_sync"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/list_files.rs"; fn_indent = 0; fn_name = "collect_rollout_day_files_sync"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/persistence_metrics.rs"; fn_indent = 0; fn_name = "add_to_totals"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/persistence_metrics.rs"; fn_indent = 0; fn_name = "finish_turn"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/persistence_metrics.rs"; fn_indent = 0; fn_name = "response_item_type"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/persistence_metrics.rs"; fn_indent = 0; fn_name = "record_item_bytes"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/persistence_metrics.rs"; fn_indent = 4; fn_name = "enabled_metrics"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/persistence_metrics.rs"; fn_indent = 0; fn_name = "saturating_i64"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "set_handle"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "mark_failed"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "clone_io_error"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "wait_for_exit"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "retain_entries_not_marked"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "is_legacy_ghost_snapshot_response_item"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "fill_missing_thread_item_metadata_from_state_db"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "list_threads_from_files_desc"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "list_threads_from_files_desc_unfiltered"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "list_threads_from_files_asc"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "filter_thread_items_by_search_term"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "add_items"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "write_pending_with_recovery"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "is_deferred"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "enter_recovery_mode"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "ensure_writer_open"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "write_session_meta_if_needed"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 4; fn_name = "write_pending_once"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "rollout_writer"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "write_session_meta"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/recorder.rs"; fn_indent = 0; fn_name = "cwd_matches"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "path_from_rg_bytes"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "path_from_rg_bytes"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "rollout_contains"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "conversation_text_from_item"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "content_item_text"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "char_start_before"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/search.rs"; fn_indent = 0; fn_name = "char_end_after"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/seekable_reader.rs"; fn_indent = 4; fn_name = "check_cancelled"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/session_index.rs"; fn_indent = 0; fn_name = "scan_index_from_end_for_each"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/state_db.rs"; fn_indent = 0; fn_name = "try_init_with_roots"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/state_db.rs"; fn_indent = 0; fn_name = "try_init_with_roots_and_backfill_lease"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/state_db.rs"; fn_indent = 0; fn_name = "try_init_with_roots_inner"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/state_db.rs"; fn_indent = 0; fn_name = "emit_startup_warning"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_get_fd"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_get_entry"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_get_tag_type"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_get_permset_mask_np"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_init"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_set_fd"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "rollout"; fn_file = "codex-rs/rollout/src/compression/access_metadata.rs"; fn_indent = 4; fn_name = "acl_free"; fn_module = "codex_private_fn_rollout_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/extract.rs"; fn_indent = 0; fn_name = "apply_session_meta_from_item"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/extract.rs"; fn_indent = 0; fn_name = "apply_turn_context"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/extract.rs"; fn_indent = 0; fn_name = "apply_response_item"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "on_new_span"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "on_record"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "on_event"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_field"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_i64"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_u64"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_bool"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_f64"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_str"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_error"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_debug"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 0; fn_name = "format_feedback_log_body"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 0; fn_name = "format_fields"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 0; fn_name = "append_fields"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 0; fn_name = "current_process_log_uuid"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 0; fn_name = "run_inserter"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_field"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_i64"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_u64"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_bool"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_f64"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_str"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_error"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/log_db.rs"; fn_indent = 4; fn_name = "record_debug"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/nfs_migration.rs"; fn_indent = 0; fn_name = "copy_buffered"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime.rs"; fn_indent = 0; fn_name = "close_sqlite_pools"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime.rs"; fn_indent = 0; fn_name = "history_recovery_lock"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime.rs"; fn_indent = 0; fn_name = "open_history_under_lock"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/sqlite.rs"; fn_indent = 4; fn_name = "open_pool_inner"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/goals.rs"; fn_indent = 0; fn_name = "thread_goal_from_row"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/logs_maintenance.rs"; fn_indent = 0; fn_name = "prune_by_age_and_size"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/memories.rs"; fn_indent = 4; fn_name = "stage1_output_from_row_if_thread_enabled"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/memories.rs"; fn_indent = 0; fn_name = "mark_global_phase2_job_succeeded_row"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/memories.rs"; fn_indent = 0; fn_name = "stage1_output_from_row_and_thread"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/memories.rs"; fn_indent = 0; fn_name = "datetime_from_epoch_seconds"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/memories.rs"; fn_indent = 0; fn_name = "enqueue_global_consolidation_with_executor"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/projects.rs"; fn_indent = 0; fn_name = "project_from_row_in_tx"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/projects.rs"; fn_indent = 0; fn_name = "replace_roots"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/projects.rs"; fn_indent = 0; fn_name = "push_project_order"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/reclamation.rs"; fn_indent = 0; fn_name = "outcome_after_error"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/recovery.rs"; fn_indent = 0; fn_name = "sqlite_error_source_is_corruption"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/recovery.rs"; fn_indent = 0; fn_name = "backup_runtime_db_files"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/recovery.rs"; fn_indent = 0; fn_name = "backup_sqlite_paths"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/recovery.rs"; fn_indent = 0; fn_name = "backup_blocking_sqlite_home"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/recovery.rs"; fn_indent = 0; fn_name = "sqlite_paths"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/thread_attachments.rs"; fn_indent = 0; fn_name = "attachment_from_row"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/thread_section_order.rs"; fn_indent = 0; fn_name = "renumber_section_positions"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/threads.rs"; fn_indent = 4; fn_name = "list_thread_spawn_children_matching"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/threads.rs"; fn_indent = 4; fn_name = "list_thread_spawn_descendants_matching"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/threads.rs"; fn_indent = 4; fn_name = "insert_thread_spawn_edge_if_absent"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/runtime/threads.rs"; fn_indent = 4; fn_name = "insert_thread_spawn_edge_from_source_if_absent"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/sqlite/private.rs"; fn_indent = 8; fn_name = "acl_get_link_np"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/sqlite/private.rs"; fn_indent = 8; fn_name = "acl_get_entry"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/sqlite/private.rs"; fn_indent = 8; fn_name = "acl_get_tag_type"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "state"; fn_file = "codex-rs/state/src/sqlite/private.rs"; fn_indent = 8; fn_name = "acl_free"; fn_module = "codex_private_fn_state_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "filter_experimental_ts"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "filter_request_ts"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "filter_experimental_type_fields_ts"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "filter_experimental_fields_in_ts_file"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "filter_experimental_fields_in_definitions"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "filter_experimental_json_files"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "remove_generated_type_files"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "remove_experimental_method_type_definitions"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "remove_experimental_method_type_definitions_map"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "json_files_in_recursive"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "read_json_value"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 4; fn_name = "in_ignored_syntax"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 4; fn_name = "is_top_level"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "collect_non_v2_refs_inner"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "strip_v1_client_request_variants_from_json_schema"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "strip_v1_server_notification_variants_from_json_schema"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "collect_local_definition_refs_excluding_maps"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "ensure_dir"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "ts_files_in"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "ts_files_in_recursive"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "generate_index_ts"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/export.rs"; fn_indent = 0; fn_name = "generated_index_ts_with_header"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/schema_fixtures.rs"; fn_indent = 0; fn_name = "write_experimental_precomputed_exports"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/schema_fixtures.rs"; fn_indent = 0; fn_name = "collect_typescript_fixture_file"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/schema_fixtures.rs"; fn_indent = 0; fn_name = "normalize_relative_fixture_path"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/schema_fixtures.rs"; fn_indent = 0; fn_name = "visit_typescript_fixture_dependencies"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "legacy_start"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "legacy_completion"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "from_pending_turn"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "push_item_change"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "push_turn_change"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "push_removed_turn_id"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "with_status"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/thread_history.rs"; fn_indent = 4; fn_name = "with_started_at"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/apps.rs"; fn_indent = 0; fn_name = "non_empty_category"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/config.rs"; fn_indent = 4; fn_name = "partial_cmp"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/fs.rs"; fn_indent = 0; fn_name = "serialize_file_data"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/hook.rs"; fn_indent = 0; fn_name = "default_hook_source"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/item.rs"; fn_indent = 0; fn_name = "dynamic_tool_error_success_schema"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/mcp.rs"; fn_indent = 0; fn_name = "serialize_mcp_elicitation_number_schema"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/model_provider.rs"; fn_indent = 0; fn_name = "deserialize_patch_name"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/shared.rs"; fn_indent = 0; fn_name = "serialize_other_codex_error_info"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/shared.rs"; fn_indent = 0; fn_name = "deserialize_other_codex_error_info"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "app-server-protocol"; fn_file = "codex-rs/app-server-protocol/src/protocol/v2/shared.rs"; fn_indent = 0; fn_name = "string_enum_schema_with_description"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/guardian_instructions.rs"; fn_indent = 4; fn_name = "content_kind"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/guardian_instructions.rs"; fn_indent = 4; fn_name = "type_markers"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/guardian_instructions.rs"; fn_indent = 4; fn_name = "content_kind"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/guardian_instructions.rs"; fn_indent = 4; fn_name = "type_markers"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/multi_agent_instructions.rs"; fn_indent = 4; fn_name = "content_kind"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/multi_agent_instructions.rs"; fn_indent = 4; fn_name = "type_markers"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/permissions_instructions.rs"; fn_indent = 4; fn_name = "content_kind"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/permissions_instructions.rs"; fn_indent = 4; fn_name = "type_markers"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "prompts"; fn_file = "codex-rs/prompts/src/review_request.rs"; fn_indent = 0; fn_name = "render_review_prompt"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/absolute-path"; fn_file = "codex-rs/utils/absolute-path/src/lib.rs"; fn_indent = 0; fn_name = "is_windows_drive_absolute_path"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/absolute-path"; fn_file = "codex-rs/utils/absolute-path/src/lib.rs"; fn_indent = 4; fn_name = "as_ref"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/absolute-path"; fn_file = "codex-rs/utils/absolute-path/src/lib.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/string"; fn_file = "codex-rs/utils/string/src/lib.rs"; fn_indent = 0; fn_name = "parse_markdown_hash_location_point"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/output-truncation"; fn_file = "codex-rs/utils/output-truncation/src/lib.rs"; fn_indent = 0; fn_name = "truncate_output_iter"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/json-equality"; fn_file = "codex-rs/utils/json-equality/src/lib.rs"; fn_indent = 4; fn_name = "take_key"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/json-equality"; fn_file = "codex-rs/utils/json-equality/src/lib.rs"; fn_indent = 4; fn_name = "take_value"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/path-uri"; fn_file = "codex-rs/utils/path-uri/src/api_path_string.rs"; fn_indent = 0; fn_name = "render_opaque_fallback"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/path-uri"; fn_file = "codex-rs/utils/path-uri/src/api_path_string.rs"; fn_indent = 0; fn_name = "is_windows_separator"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/path-uri"; fn_file = "codex-rs/utils/path-uri/src/api_path_string.rs"; fn_indent = 0; fn_name = "incompatible_convention"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/path-uri"; fn_file = "codex-rs/utils/path-uri/src/lib.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/path-uri"; fn_file = "codex-rs/utils/path-uri/src/lib.rs"; fn_indent = 0; fn_name = "validate_common_known_uri"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/model-facing-id"; fn_file = "codex-rs/utils/model-facing-id/src/environment.rs"; fn_indent = 4; fn_name = "from_str"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/model-facing-id"; fn_file = "codex-rs/utils/model-facing-id/src/lib.rs"; fn_indent = 0; fn_name = "decimal_width"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/redacted-string"; fn_file = "codex-rs/utils/redacted-string/src/lib.rs"; fn_indent = 4; fn_name = "deref"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
    { fn_crate = "utils/redacted-string"; fn_file = "codex-rs/utils/redacted-string/src/lib.rs"; fn_indent = 4; fn_name = "deref_mut"; fn_module = "codex_private_fn_app_prompts_utils_surface" };
  ]

let absent_private_fn_count = List.length absent_private_fns

let absent_count_by_crate crate =
  List.length (List.filter (fun a -> a.fn_crate = crate) absent_private_fns)

let absent_count_by_module module_name =
  List.length
    (List.filter (fun a -> a.fn_module = module_name) absent_private_fns)

let checks =
  [ ( "private_fn_census_totals",
      List.fold_left (fun acc c -> acc + c.census_private_fns) 0
        private_fn_censuses
      = layer_census.layer_private_fns
      && List.fold_left (fun acc c -> acc + c.census_absent) 0
           private_fn_censuses
         = absent_private_fn_count
      && layer_census.layer_free + layer_census.layer_impl_indent
         + layer_census.layer_indent8 + layer_census.layer_indent12
         = layer_census.layer_private_fns
      && layer_census.layer_absent_free
         + layer_census.layer_absent_inherent
         + layer_census.layer_absent_trait
         + layer_census.layer_absent_fn_local
         + layer_census.layer_absent_extern
         = layer_census.layer_absent_occurrences
      && layer_census.layer_pub_absent = 0 );
    ( "absent_private_fn_registry_complete",
      absent_private_fn_count = 275
      && absent_count_by_crate "protocol" = 65
      && absent_count_by_crate "history" = 15
      && absent_count_by_crate "rollout" = 68
      && absent_count_by_crate "state" = 58
      && absent_count_by_crate "app-server-protocol" = 44
      && absent_count_by_crate "prompts" = 9
      && absent_count_by_module
           "codex_private_fn_protocol_history_surface"
         = 80
      && absent_count_by_module "codex_private_fn_rollout_surface"
         = 68
      && absent_count_by_module "codex_private_fn_state_surface" = 58
      && absent_count_by_module
           "codex_private_fn_app_prompts_utils_surface"
         = 69 );
    ( "round29_module_pin_counts",
      Codex_private_fn_protocol_history_surface.check_count > 0
      && Codex_private_fn_rollout_surface.check_count > 0
      && Codex_private_fn_state_surface.check_count > 0
      && Codex_private_fn_app_prompts_utils_surface.check_count > 0 );
  ]

let check_count = List.length checks
