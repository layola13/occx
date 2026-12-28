(* Completeness round 28 (2026-12-25), protocol line: private
   decl / enum variant / field-type / derive-set / cfg layer
   census + absent-private registry.

   Method: upstream codex 52baeae, owned crates protocol /
   history / rollout / state / app-server-protocol / prompts +
   the named utils subcrates (absolute-path, string,
   output-truncation, json-equality, path-uri, model-facing-id,
   redacted-string).  Non-test .rs (not tests/, not *_tests.rs,
   not tests.rs; #[cfg(test)] modules stripped; one cfg(test)
   thread_local, NOW_OVERRIDE, is registered as the test seam it
   is).  Lexical counts, consistent with round 27 (pub totals
   reconcile: 1272 pub + 13 pub(crate) + 16 pub(super) = 1301
   structs; 487 + 5 + 12 = 504 enums; 142 + 15 + 7 = 164 consts;
   1 + 6 = 7 statics; 12 + 1 = 13 traits; 23 type aliases).

   Private layer: 453 private struct/enum/trait/type/const/
   static decls at indent <= 4 (244 const, 83 struct, 73 type,
   35 enum, 17 static, 1 trait) plus 18 fn-local decls.  Of
   those, 135 occurrences (133 unique names; STARTUP_BACKFILL_*
   each have cfg(not(test))/cfg(test) arms) occurred nowhere as
   an identifier in occx/lib/protocol at round start (d7902028):
   67 const, 35 struct, 18 enum, 10 static, 4 type, 1 trait.
   Absent is an upper bound (many were bodied under prefixed
   names: metric names, unavailable_image_data_url, template
   texts, runtime-db specs); round 28 gives every absent name
   an exact-name home in the module recorded per entry.
   pub(crate)/pub(super) decls: 69, absent 0.

   Variant layer: 1,967 enum variants (1,240 unit, 328 tuple,
   399 struct), 0 explicit discriminants, 0 #[repr] in owned
   crates.  197 variant names have no exact snake_case
   identifier in occx (upper bound: most are bodied under
   prefixed constructors, e.g. Auth_agent_identity,
   Known_fin_serv, or as wire strings, e.g. "xhigh"); the
   genuine wire deviation found this round was MultiAgentMode
   "none" not normalizing to {"custom":""} in the app-server
   params codecs, fixed in production.

   Field-type layer: 8,508 lexical field lines (4,456 pub;
   round 27 counted 4,544 pub fields with its own lexical rule),
   1,285 distinct type heads; Option 2,715, String 1,262,
   Vec 414, bool 384, i64 163, ThreadId 139, usize 100.

   Derive layer: 1,826 derive attrs, 12,499 trait names, 144
   distinct derive sets; Clone 1,714, Debug 1,699, PartialEq
   1,584, Deserialize 1,513, Serialize 1,494, JsonSchema 1,437,
   TS 1,394, Eq 935, Copy 316, Default 233, Hash 52,
   ExperimentalApi 44, Display 33, PartialOrd/Ord/Error 12,
   IntoStaticStr/EnumIter 5, FromRow 2, EnumDiscriminants/
   AsRefStr/EnumString 1.  Top set Clone+Debug+Deserialize+
   JsonSchema+PartialEq+Serialize+TS = 524.

   cfg layer: 270 #[cfg] attrs (192 test, 38 target_os, 29
   unix, 24 windows; overlaps counted per key), 77 platform
   cfgs, 28 cfg! macros, 1 cfg_attr
   (#[cfg_attr(test, derive(...))] in precomputed_exports.rs).
   ococ overlap registered only; nothing reused. *)

type private_census = {
  private_census_crate : string;
  private_census_private : int;
  private_census_absent : int;
}

let private_censuses =
  [
    { private_census_crate = "protocol"; private_census_private = 104; private_census_absent = 28 };
    { private_census_crate = "history"; private_census_private = 17; private_census_absent = 3 };
    { private_census_crate = "rollout"; private_census_private = 104; private_census_absent = 43 };
    { private_census_crate = "state"; private_census_private = 76; private_census_absent = 27 };
    { private_census_crate = "app-server-protocol"; private_census_private = 47; private_census_absent = 8 };
    { private_census_crate = "prompts"; private_census_private = 71; private_census_absent = 20 };
    { private_census_crate = "utils/absolute-path"; private_census_private = 8; private_census_absent = 2 };
    { private_census_crate = "utils/string"; private_census_private = 6; private_census_absent = 3 };
    { private_census_crate = "utils/output-truncation"; private_census_private = 2; private_census_absent = 1 };
    { private_census_crate = "utils/json-equality"; private_census_private = 4; private_census_absent = 0 };
    { private_census_crate = "utils/path-uri"; private_census_private = 7; private_census_absent = 0 };
    { private_census_crate = "utils/model-facing-id"; private_census_private = 6; private_census_absent = 0 };
    { private_census_crate = "utils/redacted-string"; private_census_private = 1; private_census_absent = 0 };
  ]

type layer_census = {
  layer_private_decls : int;
  layer_private_local_decls : int;
  layer_pub_crate_super_decls : int;
  layer_pub_crate_super_absent : int;
  layer_enum_variants : int;
  layer_variant_unit : int;
  layer_variant_tuple : int;
  layer_variant_struct : int;
  layer_explicit_discriminants : int;
  layer_repr_attrs : int;
  layer_absent_variant_names : int;
  layer_field_lines : int;
  layer_field_pub_lines : int;
  layer_field_type_heads : int;
  layer_derive_attrs : int;
  layer_derive_trait_names : int;
  layer_derive_distinct_sets : int;
  layer_cfg_attrs : int;
  layer_cfg_test : int;
  layer_cfg_target_os : int;
  layer_cfg_unix : int;
  layer_cfg_windows : int;
  layer_cfg_platform : int;
  layer_cfg_macro : int;
  layer_cfg_attr : int;
}

let layer_census =
  {
    layer_private_decls = 453;
    layer_private_local_decls = 18;
    layer_pub_crate_super_decls = 69;
    layer_pub_crate_super_absent = 0;
    layer_enum_variants = 1_967;
    layer_variant_unit = 1_240;
    layer_variant_tuple = 328;
    layer_variant_struct = 399;
    layer_explicit_discriminants = 0;
    layer_repr_attrs = 0;
    layer_absent_variant_names = 197;
    layer_field_lines = 8_508;
    layer_field_pub_lines = 4_456;
    layer_field_type_heads = 1_285;
    layer_derive_attrs = 1_826;
    layer_derive_trait_names = 12_499;
    layer_derive_distinct_sets = 144;
    layer_cfg_attrs = 270;
    layer_cfg_test = 192;
    layer_cfg_target_os = 38;
    layer_cfg_unix = 29;
    layer_cfg_windows = 24;
    layer_cfg_platform = 77;
    layer_cfg_macro = 28;
    layer_cfg_attr = 1;
  }

let derive_trait_counts =
  [
    ("Clone", 1_714);
    ("Debug", 1_699);
    ("PartialEq", 1_584);
    ("Deserialize", 1_513);
    ("Serialize", 1_494);
    ("JsonSchema", 1_437);
    ("TS", 1_394);
    ("Eq", 935);
    ("Copy", 316);
    ("Default", 233);
    ("Hash", 52);
    ("ExperimentalApi", 44);
    ("Display", 33);
    ("PartialOrd", 12);
    ("Ord", 12);
    ("Error", 12);
    ("IntoStaticStr", 5);
    ("EnumIter", 5);
    ("FromRow", 2);
    ("EnumDiscriminants", 1);
    ("AsRefStr", 1);
    ("EnumString", 1);
  ]

type absent_private = {
  private_crate : string;
  private_file : string;
  private_kind : string;
  private_name : string;
  private_module : string;
  private_occx_name : string;
}

let absent_privates =
  [
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/agent_path.rs"; private_kind = "const"; private_name = "ROOT_SEGMENT"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "root_segment" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/codex_error_info.rs"; private_kind = "enum"; private_name = "CodexErrorInfoWire"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "codex_error_info_wire" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/config_types.rs"; private_kind = "enum"; private_name = "MultiAgentModeWire"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "multi_agent_mode_wire" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/config_types.rs"; private_kind = "const"; private_name = "DEFAULT_PROVIDER_AUTH_TIMEOUT_MS"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "default_provider_auth_timeout_ms" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/config_types.rs"; private_kind = "const"; private_name = "DEFAULT_PROVIDER_AUTH_REFRESH_INTERVAL_MS"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "default_provider_auth_refresh_interval_ms" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/dynamic_tools.rs"; private_kind = "struct"; private_name = "LegacyDynamicToolSpec"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "legacy_dynamic_tool_spec" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/error.rs"; private_kind = "static"; private_name = "NOW_OVERRIDE"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "now_override" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/items.rs"; private_kind = "struct"; private_name = "HookPromptXml"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "hook_prompt_xml" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/mcp.rs"; private_kind = "struct"; private_name = "ToolSerde"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "tool_serde" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/mcp.rs"; private_kind = "struct"; private_name = "ResourceSerde"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "resource_serde" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/mcp.rs"; private_kind = "struct"; private_name = "ResourceTemplateSerde"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "resource_template_serde" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/mcp_policy.rs"; private_kind = "struct"; private_name = "RawMcpServerRequirement"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "raw_mcp_server_requirement" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models.rs"; private_kind = "enum"; private_name = "FileSystemPermissionsDe"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "file_system_permissions_de" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models.rs"; private_kind = "enum"; private_name = "SerializedManagedFileSystemPermissions"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "serialized_managed_file_system_permissions" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models.rs"; private_kind = "enum"; private_name = "TaggedPermissionProfile"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "tagged_permission_profile" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models.rs"; private_kind = "enum"; private_name = "PermissionProfileDe"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "permission_profile_de" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models.rs"; private_kind = "const"; private_name = "TRUNCATED_MARKER"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "truncated_marker" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/openai_models.rs"; private_kind = "struct"; private_name = "ModelInfoWithLegacyBaseInstructionsRef"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "model_info_with_legacy_base_instructions_ref" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/openai_models.rs"; private_kind = "struct"; private_name = "ModelInfoWithLegacyBaseInstructions"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "model_info_with_legacy_base_instructions" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/permission_profile_intersection.rs"; private_kind = "const"; private_name = "METADATA_LINKS"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "metadata_links" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/permissions.rs"; private_kind = "struct"; private_name = "ResolvedFileSystemEntry"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "resolved_file_system_entry" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/permissions.rs"; private_kind = "struct"; private_name = "PreparedFileSystemEntry"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "prepared_file_system_entry" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/protocol.rs"; private_kind = "struct"; private_name = "StoredTargetedModeration"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "stored_targeted_moderation" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; private_kind = "const"; private_name = "INTERNAL_CHAT_MESSAGE_METADATA_PASSTHROUGH_FIELD_BYTES"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "internal_chat_message_metadata_passthrough_field_bytes" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models/executed_tool_calls.rs"; private_kind = "type"; private_name = "ResultMetadataEntry"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "result_metadata_entry" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/models/mcp_content.rs"; private_kind = "struct"; private_name = "McpMedia"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "mcp_media" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/permissions/path_access.rs"; private_kind = "struct"; private_name = "ResolvedPaths"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "resolved_paths" };
    { private_crate = "protocol"; private_file = "codex-rs/protocol/src/permissions/target.rs"; private_kind = "const"; private_name = "INVALID_PATH"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "invalid_path" };
    { private_crate = "history"; private_file = "codex-rs/history/src/rollout_payload.rs"; private_kind = "const"; private_name = "CODE_MODE_DELIVERY_INCOMPLETE"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "code_mode_delivery_incomplete" };
    { private_crate = "history"; private_file = "codex-rs/history/src/rollout_payload.rs"; private_kind = "struct"; private_name = "RolloutEventVisitor"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "rollout_event_visitor" };
    { private_crate = "history"; private_file = "codex-rs/history/src/rollout_payload.rs"; private_kind = "struct"; private_name = "RolloutEventMap"; private_module = "codex_private_decl_protocol_history_surface"; private_occx_name = "rollout_event_map" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "OPEN_ROLLOUT_LINE_READER_RETRY_DELAY"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "open_rollout_line_reader_retry_delay_ms" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "enum"; private_name = "RolloutLineReaderInner"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollout_line_reader_inner" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "type"; private_name = "BlockingLineReader"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "blocking_line_reader" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "MIN_ROLLOUT_AGE"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "min_rollout_age_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "RUN_MARKER_STALE_AFTER"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "run_marker_stale_after_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "WORKER_MAX_RUNTIME"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "worker_max_runtime_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "struct"; private_name = "CompressionPass"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "compression_pass" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "type"; private_name = "CompressionJobResult"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "compression_job_result" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "struct"; private_name = "CompressionMeasurement"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "compression_measurement" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "enum"; private_name = "ColdFileState"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "cold_file_state" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "FILE_COMPRESSED_BYTES_HISTOGRAM"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "file_compressed_bytes_histogram" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "FILE_DURATION_HISTOGRAM"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "file_duration_histogram" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "FILE_SOURCE_BYTES_HISTOGRAM"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "file_source_bytes_histogram" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "FILE_COMPRESSION_RATIO_HISTOGRAM"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "file_compression_ratio_histogram" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression.rs"; private_kind = "const"; private_name = "RATIO_BASIS_POINTS"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "ratio_basis_points" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/image_envelope.rs"; private_kind = "const"; private_name = "UNAVAILABLE_DATA_URL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "unavailable_data_url" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/list.rs"; private_kind = "static"; private_name = "EVENT_MSG_MARKERS"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "event_msg_markers" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/list.rs"; private_kind = "trait"; private_name = "RolloutFileVisitor"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "Rollout_file_visitor" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/maintenance.rs"; private_kind = "const"; private_name = "ROLLOUT_MAINTENANCE_LOCK"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollout_maintenance_lock" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/metadata.rs"; private_kind = "struct"; private_name = "BackfillRolloutPath"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "backfill_rollout_path" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/metadata.rs"; private_kind = "const"; private_name = "FILENAME_TS_FORMAT"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "filename_ts_format" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "ITEM_BYTES_METRIC"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "item_bytes_metric" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "BYTES_REMOVED_METRIC"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "bytes_removed_metric" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "APPEND_METRIC"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "append_metric" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "TURN_BYTES_METRIC"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "turn_bytes_metric" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "MEASUREMENT_ERROR_METRIC"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "measurement_error_metric" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "SAMPLE_DENOMINATOR"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "sample_denominator" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "const"; private_name = "SAMPLE_RATE_LABEL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "sample_rate_label" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "struct"; private_name = "TurnSizeTotals"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "turn_size_totals" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "struct"; private_name = "CompletedTurnMeasurement"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "completed_turn_measurement" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "struct"; private_name = "TurnMeasurementUpdate"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "turn_measurement_update" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/persistence_metrics.rs"; private_kind = "struct"; private_name = "CountingWriter"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "counting_writer" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/recorder.rs"; private_kind = "enum"; private_name = "RolloutCmd"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollout_cmd" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/recorder.rs"; private_kind = "struct"; private_name = "RolloutWriterTask"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollout_writer_task" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/recorder.rs"; private_kind = "enum"; private_name = "ThreadListArchiveFilter"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "thread_list_archive_filter" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/recorder.rs"; private_kind = "enum"; private_name = "ThreadListRepairMode"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "thread_list_repair_mode" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/recorder.rs"; private_kind = "struct"; private_name = "RolloutLineRef"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollout_line_ref" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/sqlite_metrics.rs"; private_kind = "struct"; private_name = "OtelDbTelemetry"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "otel_db_telemetry" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/state_db.rs"; private_kind = "const"; private_name = "STARTUP_BACKFILL_POLL_INTERVAL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "startup_backfill_poll_interval_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/state_db.rs"; private_kind = "const"; private_name = "STARTUP_BACKFILL_POLL_INTERVAL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "startup_backfill_poll_interval_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/state_db.rs"; private_kind = "const"; private_name = "STARTUP_BACKFILL_WAIT_TIMEOUT"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "startup_backfill_wait_timeout_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/state_db.rs"; private_kind = "const"; private_name = "STARTUP_BACKFILL_WAIT_TIMEOUT"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "startup_backfill_wait_timeout_secs" };
    { private_crate = "rollout"; private_file = "codex-rs/rollout/src/compression/blocking_reader.rs"; private_kind = "struct"; private_name = "MeasuredLines"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "measured_lines" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "const"; private_name = "LOG_QUEUE_CAPACITY"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "log_queue_capacity" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "const"; private_name = "LOG_BATCH_SIZE"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "log_batch_size" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "const"; private_name = "LOG_FLUSH_INTERVAL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "log_flush_interval_secs" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "enum"; private_name = "LogDbCommand"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "log_db_command" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "struct"; private_name = "SpanLogContext"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "span_log_context" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "struct"; private_name = "SpanFieldVisitor"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "span_field_visitor" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "static"; private_name = "PROCESS_LOG_UUID"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "process_log_uuid_cell" };
    { private_crate = "state"; private_file = "codex-rs/state/src/log_db.rs"; private_kind = "struct"; private_name = "MessageVisitor"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "message_visitor" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite.rs"; private_kind = "const"; private_name = "DEFAULT_BUSY_TIMEOUT"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "default_busy_timeout_secs" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite.rs"; private_kind = "const"; private_name = "GOALS_DB"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "goals_db" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite.rs"; private_kind = "const"; private_name = "QUEUE_DB"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "queue_db" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/logs.rs"; private_kind = "struct"; private_name = "FeedbackLogRow"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "feedback_log_row" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "const"; private_name = "IDLE_INTERVAL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "idle_interval_secs" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "const"; private_name = "ACTIVE_INTERVAL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "active_interval_ms" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "const"; private_name = "CONTENTION_INTERVAL"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "contention_interval_ms" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "const"; private_name = "PASS_DURATION"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "pass_duration_ms" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "const"; private_name = "RESERVE_BYTES"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "reserve_bytes" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "const"; private_name = "PASS_PAGES"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "pass_pages" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "enum"; private_name = "PassOutcome"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "pass_outcome" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/reclamation.rs"; private_kind = "struct"; private_name = "ReclamationOptions"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "reclamation_options" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/recovery.rs"; private_kind = "const"; private_name = "BACKUP_DIR_NAME"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "backup_dir_name" };
    { private_crate = "state"; private_file = "codex-rs/state/src/runtime/recovery.rs"; private_kind = "static"; private_name = "RECOVERY_BACKUPS"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "recovery_backups_cell" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite/connection.rs"; private_kind = "const"; private_name = "ROLLBACK_JOURNAL_BUSY_TIMEOUT"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollback_journal_busy_timeout_secs" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite/connection.rs"; private_kind = "const"; private_name = "ROLLBACK_JOURNAL_ACQUIRE_TIMEOUT"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "rollback_journal_acquire_timeout_secs" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite/private.rs"; private_kind = "const"; private_name = "ACL_TYPE_EXTENDED"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "acl_type_extended" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite/private.rs"; private_kind = "const"; private_name = "ACL_EXTENDED_DENY"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "acl_extended_deny" };
    { private_crate = "state"; private_file = "codex-rs/state/src/sqlite/rollout_images.rs"; private_kind = "const"; private_name = "IMAGE_DIRECTORY"; private_module = "codex_private_decl_rollout_state_surface"; private_occx_name = "image_directory" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/export.rs"; private_kind = "type"; private_name = "JsonSchemaEmitter"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "json_schema_emitter" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/export.rs"; private_kind = "const"; private_name = "INTERFACE_MARKER"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "interface_marker" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/schema_fixtures.rs"; private_kind = "struct"; private_name = "TypeScriptFixtureCollector"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "typescript_fixture_collector" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/protocol/common.rs"; private_kind = "enum"; private_name = "GetAccountTokenUsageParamsTypeScript"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "get_account_token_usage_params_typescript" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/protocol/common.rs"; private_kind = "enum"; private_name = "GetAccountRateLimitsParamsTypeScript"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "get_account_rate_limits_params_typescript" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/protocol/common.rs"; private_kind = "enum"; private_name = "GatewayOAuthReadParamsTypeScript"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "gateway_oauth_read_params_typescript" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/protocol/common.rs"; private_kind = "enum"; private_name = "GatewayOAuthLoginParamsTypeScript"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "gateway_oauth_login_params_typescript" };
    { private_crate = "app-server-protocol"; private_file = "codex-rs/app-server-protocol/src/protocol/v2/permissions.rs"; private_kind = "enum"; private_name = "SandboxPolicyDeserialize"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "sandbox_policy_deserialize" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/multi_agent_instructions.rs"; private_kind = "const"; private_name = "DEFAULT_MULTI_AGENT_V2_MODEL_OVERRIDE_USAGE_HINT_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "default_multi_agent_v2_model_override_usage_hint_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/multi_agent_instructions.rs"; private_kind = "const"; private_name = "DEFAULT_MULTI_AGENT_V2_WAIT_AGENT_USAGE_HINT_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "default_multi_agent_v2_wait_agent_usage_hint_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/multi_agent_instructions.rs"; private_kind = "const"; private_name = "DEFAULT_MULTI_AGENT_V2_SHARED_USAGE_HINT_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "default_multi_agent_v2_shared_usage_hint_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/permissions_instructions.rs"; private_kind = "const"; private_name = "REQUEST_PERMISSION_RULE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "request_permission_rule" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/permissions_instructions.rs"; private_kind = "const"; private_name = "FULL_ACCESS_APPROVAL_POLICY_NEVER"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "full_access_approval_policy_never" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/review_exit.rs"; private_kind = "const"; private_name = "REVIEW_EXIT_SUCCESS_TEMPLATE_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "review_exit_success_template_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/review_exit.rs"; private_kind = "const"; private_name = "REVIEW_EXIT_INTERRUPTED_TEMPLATE_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "review_exit_interrupted_template_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/review_request.rs"; private_kind = "static"; private_name = "BASE_BRANCH_PROMPT_BACKUP_TEMPLATE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "base_branch_prompt_backup_template" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/review_request.rs"; private_kind = "static"; private_name = "BASE_BRANCH_PROMPT_TEMPLATE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "base_branch_prompt_template" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/review_request.rs"; private_kind = "static"; private_name = "COMMIT_PROMPT_WITH_TITLE_TEMPLATE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "commit_prompt_with_title_template" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/review_request.rs"; private_kind = "static"; private_name = "COMMIT_PROMPT_TEMPLATE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "commit_prompt_template" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/apps.rs"; private_kind = "const"; private_name = "MAX_USAGE_INSTRUCTIONS_BYTES"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "max_usage_instructions_bytes" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/multi_agent.rs"; private_kind = "const"; private_name = "DEFAULT_MULTI_AGENT_V2_ROOT_AGENT_USAGE_HINT_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "default_multi_agent_v2_root_agent_usage_hint_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/multi_agent.rs"; private_kind = "const"; private_name = "DEFAULT_MULTI_AGENT_V2_SUBAGENT_USAGE_HINT_TEXT"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "default_multi_agent_v2_subagent_usage_hint_text" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/plugins.rs"; private_kind = "const"; private_name = "MAX_WORDING_BYTES"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "max_wording_bytes" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/plugins.rs"; private_kind = "const"; private_name = "MAX_USAGE_BYTES"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "max_usage_bytes" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/plugins.rs"; private_kind = "const"; private_name = "GENERIC_INTRO"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "generic_intro" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/plugins.rs"; private_kind = "const"; private_name = "GENERIC_USAGE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "generic_usage" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/plugins.rs"; private_kind = "const"; private_name = "SELECTED_INTRO"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "selected_intro" };
    { private_crate = "prompts"; private_file = "codex-rs/prompts/src/model_messages/plugins.rs"; private_kind = "const"; private_name = "RECOMMENDATIONS_INTRO"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "recommendations_intro" };
    { private_crate = "utils/absolute-path"; private_file = "codex-rs/utils/absolute-path/src/lib.rs"; private_kind = "static"; private_name = "ABSOLUTE_PATH_BASE"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "absolute_path_base" };
    { private_crate = "utils/absolute-path"; private_file = "codex-rs/utils/absolute-path/src/lib.rs"; private_kind = "static"; private_name = "ABSOLUTE_PATH_HOME"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "absolute_path_home" };
    { private_crate = "utils/string"; private_file = "codex-rs/utils/string/src/json.rs"; private_kind = "struct"; private_name = "JsonByteCounter"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "json_byte_counter" };
    { private_crate = "utils/string"; private_file = "codex-rs/utils/string/src/json.rs"; private_kind = "struct"; private_name = "AsciiJsonFormatter"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "ascii_json_formatter" };
    { private_crate = "utils/string"; private_file = "codex-rs/utils/string/src/json.rs"; private_kind = "struct"; private_name = "BoundedBuffer"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "bounded_buffer" };
    { private_crate = "utils/output-truncation"; private_file = "codex-rs/utils/output-truncation/src/lib.rs"; private_kind = "const"; private_name = "MAX_DETAIL_BYTES"; private_module = "codex_private_decl_app_prompts_utils_surface"; private_occx_name = "max_detail_bytes" };
  ]

let absent_private_count = List.length absent_privates

let absent_private_count_by_kind kind =
  List.length
    (List.filter (fun a -> a.private_kind = kind) absent_privates)

let absent_private_count_by_module module_name =
  List.length
    (List.filter
       (fun a -> a.private_module = module_name)
       absent_privates)

let checks =
  [
    ( "private_variant_derive_cfg_census_totals",
      List.fold_left
        (fun acc c -> acc + c.private_census_private)
        0 private_censuses
      = layer_census.layer_private_decls
      && List.fold_left
           (fun acc c -> acc + c.private_census_absent)
           0 private_censuses
         = absent_private_count
      && layer_census.layer_variant_unit
         + layer_census.layer_variant_tuple
         + layer_census.layer_variant_struct
         = layer_census.layer_enum_variants
      && layer_census.layer_explicit_discriminants = 0
      && layer_census.layer_repr_attrs = 0
      && layer_census.layer_pub_crate_super_absent = 0
      && List.fold_left (fun acc (_, n) -> acc + n) 0
           derive_trait_counts
         = layer_census.layer_derive_trait_names );
    ( "absent_private_registry_complete",
      absent_private_count = 135
      && absent_private_count_by_kind "const" = 67
      && absent_private_count_by_kind "struct" = 35
      && absent_private_count_by_kind "enum" = 18
      && absent_private_count_by_kind "static" = 10
      && absent_private_count_by_kind "type" = 4
      && absent_private_count_by_kind "trait" = 1
      && absent_private_count_by_module
           "codex_private_decl_protocol_history_surface"
         = 31
      && absent_private_count_by_module
           "codex_private_decl_rollout_state_surface"
         = 70
      && absent_private_count_by_module
           "codex_private_decl_app_prompts_utils_surface"
         = 34 );
    ( "round28_module_pin_counts",
      Codex_private_decl_protocol_history_surface.check_count = 15
      && Codex_private_decl_rollout_state_surface.check_count = 12
      && Codex_private_decl_app_prompts_utils_surface.check_count
         = 10 );
  ]

let check_count = List.length checks
