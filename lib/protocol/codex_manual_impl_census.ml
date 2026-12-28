(* Completeness round 36 (2026-12-25), protocol line: manual
   impl census + registry agreement.  Method and semantics in
   codex_manual_impl_surface.ml.  Layer: 840 manual impl
   blocks = 375 inherent + 465 trait, 1,913 depth-1 methods,
   59 associated types, 11 associated consts in 8 inherent
   impls, 503 distinct self types, 259 distinct trait texts
   over 42 trait heads, 71 generic impls, 4 where clauses,
   3 macro templates, 0 unsafe / negative impls.  The common
   trait families (From/TryFrom/Display/Debug/Deserialize/
   Default/Serialize/JsonSchema, 373 impls) were bodied in
   earlier rounds; the absent cluster is the other 92 trait
   impls, homed in the surface module and registered below.
   Macro expansions are outside the 840: v2_enum_from_core
   (21 instantiations, inherent+From each),
   client_response_payload_from_impl (one From per client
   response variant) and the ExperimentalApi impl inside
   client_request_definitions expand from the 3 templates.
   ococ overlap registered only; nothing reused. *)

module Surface = Codex_manual_impl_surface

let all_entries =
  Codex_manual_impl_registry_core.entries
  @ Codex_manual_impl_registry_app_server.entries

type crate_census = {
  mc_crate : string;
  mc_impls : int;
  mc_inherent : int;
  mc_trait : int;
  mc_methods : int;
}

let crate_censuses =
  [
    { mc_crate = "protocol"; mc_impls = 357; mc_inherent = 162; mc_trait = 195; mc_methods = 719 };
    { mc_crate = "history"; mc_impls = 53; mc_inherent = 22; mc_trait = 31; mc_methods = 131 };
    { mc_crate = "rollout"; mc_impls = 64; mc_inherent = 41; mc_trait = 23; mc_methods = 189 };
    { mc_crate = "state"; mc_impls = 80; mc_inherent = 59; mc_trait = 21; mc_methods = 332 };
    { mc_crate = "app-server-protocol"; mc_impls = 213; mc_inherent = 53; mc_trait = 160; mc_methods = 341 };
    { mc_crate = "prompts"; mc_impls = 22; mc_inherent = 16; mc_trait = 6; mc_methods = 82 };
    { mc_crate = "utils/absolute-path"; mc_impls = 2; mc_inherent = 2; mc_trait = 0; mc_methods = 17 };
    { mc_crate = "utils/string"; mc_impls = 4; mc_inherent = 1; mc_trait = 3; mc_methods = 6 };
    { mc_crate = "utils/output-truncation"; mc_impls = 2; mc_inherent = 1; mc_trait = 1; mc_methods = 2 };
    { mc_crate = "utils/json-equality"; mc_impls = 1; mc_inherent = 1; mc_trait = 0; mc_methods = 4 };
    { mc_crate = "utils/path-uri"; mc_impls = 21; mc_inherent = 8; mc_trait = 13; mc_methods = 58 };
    { mc_crate = "utils/model-facing-id"; mc_impls = 12; mc_inherent = 7; mc_trait = 5; mc_methods = 24 };
    { mc_crate = "utils/redacted-string"; mc_impls = 9; mc_inherent = 2; mc_trait = 7; mc_methods = 8 };
  ]

type layer_census = {
  ml_impls : int;
  ml_inherent : int;
  ml_trait : int;
  ml_methods : int;
  ml_associated_types : int;
  ml_associated_consts : int;
  ml_distinct_self_types : int;
  ml_distinct_trait_texts : int;
  ml_trait_heads : int;
  ml_generic : int;
  ml_where_clauses : int;
  ml_macro_templates : int;
  ml_common_family : int;
  ml_rare_cluster : int;
}

let layer_census =
  { ml_impls = 840;
    ml_inherent = 375;
    ml_trait = 465;
    ml_methods = 1913;
    ml_associated_types = 59;
    ml_associated_consts = 11;
    ml_distinct_self_types = 503;
    ml_distinct_trait_texts = 259;
    ml_trait_heads = 42;
    ml_generic = 71;
    ml_where_clauses = 4;
    ml_macro_templates = 3;
    ml_common_family = 373;
    ml_rare_cluster = 92 }

(* Trait-head census over the 465 trait impls. *)
let trait_head_census =
  [
    ("From", 203);
    ("TryFrom", 36);
    ("Display", 34);
    ("Debug", 26);
    ("Deserialize", 25);
    ("Default", 23);
    ("Serialize", 17);
    ("FromStr", 10);
    ("JsonSchema", 9);
    ("Deref", 7);
    ("Error", 6);
    ("HasLegacyEvent", 6);
    ("ExperimentalApi", 5);
    ("PartialEq", 4);
    ("Read", 4);
    ("ContextualUserFragment", 4);
    ("AsRef", 3);
    ("DerefMut", 3);
    ("Eq", 3);
    ("PartialOrd", 3);
    ("Drop", 3);
    ("RolloutConfigView", 3);
    ("Write", 3);
    ("Hash", 2);
    ("Ord", 2);
    ("Borrow", 2);
    ("Visit", 2);
    ("SessionModelIdStore", 2);
    ("SqliteWriteQueryExt", 2);
    ("Mul", 1);
    ("Visitor", 1);
    ("MapAccess", 1);
    ("Iterator", 1);
    ("RolloutFileVisitor", 1);
    ("Seek", 1);
    ("DbTelemetry", 1);
    ("Clone", 1);
    ("Layer", 1);
    ("LogWriter", 1);
    ("SqlitePoolWriteExt", 1);
    ("TypeVisitor", 1);
    ("Formatter", 1);
  ]

(* The 92 absent-cluster impls with their surface home:
   crate, file, line, trait head, self type, home. *)
type rare_impl_home = string * string * int * string * string * string

let rare_impl_homes : rare_impl_home list =
  [
    ("protocol", "src/agent_path.rs", 97, "FromStr", "AgentPath", "agent_path_from_str");
    ("protocol", "src/agent_path.rs", 105, "AsRef", "AgentPath", "access_target_of_self");
    ("protocol", "src/agent_path.rs", 111, "Deref", "AgentPath", "access_target_of_self");
    ("protocol", "src/config_types.rs", 153, "Error", "ProfileV2NameParseError", "error_source_decision_of_self");
    ("protocol", "src/config_types.rs", 155, "FromStr", "ProfileV2Name", "profile_v2_name_from_str");
    ("protocol", "src/config_types.rs", 173, "Deref", "ProfileV2Name", "access_target_of_self");
    ("protocol", "src/error.rs", 364, "Error", "CodexErr", "error_source_decision_of_self");
    ("protocol", "src/error.rs", 870, "Error", "UnexpectedResponseError", "error_source_decision_of_self");
    ("protocol", "src/legacy_events.rs", 612, "HasLegacyEvent", "ItemStartedEvent", "item_started_legacy_dispatch");
    ("protocol", "src/legacy_events.rs", 641, "HasLegacyEvent", "ItemCompletedEvent", "item_completed_legacy_dispatch");
    ("protocol", "src/legacy_events.rs", 678, "HasLegacyEvent", "AgentMessageContentDeltaEvent", "delta_legacy_dispatch");
    ("protocol", "src/legacy_events.rs", 684, "HasLegacyEvent", "ReasoningContentDeltaEvent", "delta_legacy_dispatch");
    ("protocol", "src/legacy_events.rs", 690, "HasLegacyEvent", "ReasoningRawContentDeltaEvent", "delta_legacy_dispatch");
    ("protocol", "src/legacy_events.rs", 696, "HasLegacyEvent", "EventMsg", "event_msg_legacy_forwards");
    ("protocol", "src/openai_models.rs", 160, "FromStr", "ReasoningEffort", "reasoning_effort_from_str");
    ("protocol", "src/openai_models.rs", 601, "Deref", "CatalogModel", "access_target_of_self");
    ("protocol", "src/openai_models.rs", 609, "DerefMut", "CatalogModel", "access_target_of_self");
    ("protocol", "src/permission_profile_snapshot.rs", 17, "PartialEq", "ProfileWorkspaceRoot", "profile_workspace_root_eq");
    ("protocol", "src/protocol.rs", 958, "FromStr", "ThreadHistoryMode", "thread_history_mode_from_str");
    ("protocol", "src/protocol.rs", 1362, "FromStr", "SandboxPolicy", "sandbox_policy_from_str_decision");
    ("protocol", "src/protocol.rs", 1370, "FromStr", "FileSystemSandboxPolicy", "file_system_sandbox_policy_from_str_decision");
    ("protocol", "src/protocol.rs", 1380, "FromStr", "NetworkSandboxPolicy", "network_sandbox_policy_from_str_decision");
    ("protocol", "src/protocol.rs", 2799, "FromStr", "RateLimitReachedType", "rate_limit_reached_type_from_str");
    ("protocol", "src/protocol.rs", 3405, "FromStr", "ThreadSource", "thread_source_from_str");
    ("protocol", "src/protocol.rs", 4001, "Mul", "TruncationPolicy", "truncation_policy_mul");
    ("protocol", "src/response_item_id.rs", 151, "PartialEq", "ResponseItemId", "response_item_id_eq");
    ("protocol", "src/response_item_id.rs", 156, "Eq", "ResponseItemId", "obligations_met");
    ("protocol", "src/response_item_id.rs", 157, "Hash", "ResponseItemId", "response_item_id_hash_key");
    ("protocol", "src/response_item_id.rs", 162, "Ord", "ResponseItemId", "response_item_id_cmp");
    ("protocol", "src/response_item_id.rs", 167, "PartialOrd", "ResponseItemId", "response_item_id_partial_cmp");
    ("protocol", "src/response_item_id.rs", 173, "Deref", "ResponseItemId", "access_target_of_self");
    ("protocol", "src/response_item_id.rs", 181, "AsRef", "ResponseItemId", "access_target_of_self");
    ("protocol", "src/sanitized_git_url.rs", 130, "AsRef", "SanitizedGitUrl", "access_target_of_self");
    ("protocol", "src/sanitized_git_url.rs", 136, "Deref", "SanitizedGitUrl", "access_target_of_self");
    ("protocol", "src/tool_name.rs", 64, "Ord", "ToolName", "tool_name_cmp");
    ("protocol", "src/tool_name.rs", 78, "PartialOrd", "ToolName", "tool_name_partial_cmp");
    ("history", "src/lib.rs", 442, "Deref", "ResponseItemEnvelope", "access_target_of_self");
    ("history", "src/lib.rs", 450, "DerefMut", "ResponseItemEnvelope", "access_target_of_self");
    ("history", "src/lib.rs", 456, "Borrow", "ResponseItemEnvelope", "access_target_of_self");
    ("history", "src/rollout_payload.rs", 132, "Visitor", "RolloutEventVisitor", "rollout_event_rejected_audio");
    ("history", "src/rollout_payload.rs", 169, "MapAccess", "RolloutEventMap<A>", "rollout_event_map_next_key");
    ("rollout", "src/compression.rs", 1390, "Read", "LimitedRead<R>", "limited_read_decision");
    ("rollout", "src/compression/blocking_reader.rs", 111, "Iterator", "MeasuredLines<'_>", "measured_lines_decision");
    ("rollout", "src/compression/read_diagnostics.rs", 54, "Read", "DiagnosticDecoder", "diagnostic_decoder_report");
    ("rollout", "src/compression/read_diagnostics.rs", 112, "Read", "Source", "source_header_capture");
    ("rollout", "src/compression/read_metrics.rs", 93, "Drop", "ReadMetrics", "read_metrics_drop_outcome");
    ("rollout", "src/config.rs", 37, "RolloutConfigView", "RolloutConfig", "rollout_config_view_forward");
    ("rollout", "src/config.rs", 59, "RolloutConfigView", "&T", "rollout_config_view_forward");
    ("rollout", "src/config.rs", 81, "RolloutConfigView", "Arc<T>", "rollout_config_view_forward");
    ("rollout", "src/list.rs", 273, "RolloutFileVisitor", "FilesByCreatedAtVisitor<'_>", "rollout_file_visit_decision");
    ("rollout", "src/list.rs", 1197, "Error", "MetadataReadError", "error_source_decision_of_self");
    ("rollout", "src/maintenance.rs", 27, "Drop", "RolloutMaintenanceGuard", "writer_lock_remove_tolerated");
    ("rollout", "src/persistence_metrics.rs", 246, "Write", "CountingWriter", "counting_writer_add");
    ("rollout", "src/seekable_reader.rs", 127, "Read", "CancellableReader<R, F>", "cancellable_read_limit");
    ("rollout", "src/seekable_reader.rs", 137, "Seek", "CancellableReader<R, F>", "cancellable_decision");
    ("rollout", "src/sqlite_metrics.rs", 37, "DbTelemetry", "OtelDbTelemetry", "db_telemetry_histogram_uses_boundaries");
    ("rollout", "src/writer_lock.rs", 225, "Drop", "WriterLockGuard", "writer_lock_drop_decision");
    ("state", "src/log_db.rs", 156, "Clone", "LogDbLayer", "log_db_layer_clone_shares");
    ("state", "src/log_db.rs", 230, "Layer", "LogDbLayer", "log_db_event_drop_reason");
    ("state", "src/log_db.rs", 361, "LogWriter", "LogDbLayer", "log_db_event_drop_reason");
    ("state", "src/log_db.rs", 395, "Visit", "SpanFieldVisitor", "visit_record_f64");
    ("state", "src/log_db.rs", 593, "Visit", "MessageVisitor", "visit_record_f64");
    ("state", "src/runtime/model_ids.rs", 87, "SessionModelIdStore", "StateRuntime", "model_id_store_initial_state_on_ordinal_zero");
    ("state", "src/runtime/model_ids.rs", 228, "SessionModelIdStore", "MemoryModelIdStore", "model_id_store_initial_state_on_ordinal_zero");
    ("state", "src/runtime/recovery.rs", 88, "Error", "RuntimeDbInitError", "error_source_decision_of_self");
    ("state", "src/sqlite.rs", 205, "PartialEq", "SqliteConfig", "sqlite_config_eq");
    ("state", "src/sqlite.rs", 214, "Eq", "SqliteConfig", "obligations_met");
    ("state", "src/sqlite/busy_retry.rs", 32, "SqlitePoolWriteExt", "SqlitePool", "sqlite_begin_immediate_retries");
    ("state", "src/sqlite/busy_retry.rs", 113, "SqliteWriteQueryExt", "Query<'q, Sqlite, SqliteArguments>", "sqlite_write_decode_of_self");
    ("state", "src/sqlite/busy_retry.rs", 121, "SqliteWriteQueryExt", "QueryAs<'q, Sqlite, O, SqliteArguments>", "sqlite_write_decode_of_self");
    ("app-server-protocol", "src/experimental_api.rs", 34, "ExperimentalApi", "Option<T>", "experimental_reason_first");
    ("app-server-protocol", "src/experimental_api.rs", 40, "ExperimentalApi", "Vec<T>", "experimental_reason_first");
    ("app-server-protocol", "src/experimental_api.rs", 46, "ExperimentalApi", "HashMap<K, V, S>", "experimental_reason_first");
    ("app-server-protocol", "src/experimental_api.rs", 52, "ExperimentalApi", "BTreeMap<K, V>", "experimental_reason_first");
    ("app-server-protocol", "src/protocol/common.rs", 405, "ExperimentalApi", "ClientRequest", "experimental_reason_first");
    ("app-server-protocol", "src/protocol/v2/config.rs", 140, "PartialOrd", "ConfigLayerSource", "config_layer_partial_cmp");
    ("app-server-protocol", "src/protocol/v2/item.rs", 352, "Borrow", "ThreadItem", "access_target_of_self");
    ("app-server-protocol", "src/protocol/v2/model_provider_error.rs", 66, "Error", "ModelProviderError", "error_source_decision_of_self");
    ("app-server-protocol", "src/schema_fixtures.rs", 434, "TypeVisitor", "TypeScriptFixtureCollector<'_>", "type_visitor_visit");
    ("prompts", "src/guardian_instructions.rs", 43, "ContextualUserFragment", "GuardianPolicyInstructions<'_>", "fragment_descriptor");
    ("prompts", "src/guardian_instructions.rs", 114, "ContextualUserFragment", "GuardianClassifierInstructions<'_>", "fragment_descriptor");
    ("prompts", "src/multi_agent_instructions.rs", 49, "ContextualUserFragment", "MultiAgentRoleInstructions", "fragment_descriptor");
    ("prompts", "src/permissions_instructions.rs", 337, "ContextualUserFragment", "PermissionsInstructions", "fragment_descriptor");
    ("utils/string", "src/json.rs", 10, "Write", "JsonByteCounter", "counting_writer_add");
    ("utils/string", "src/json.rs", 30, "Formatter", "AsciiJsonFormatter", "ascii_json_escape_fragment");
    ("utils/string", "src/json.rs", 87, "Write", "BoundedBuffer", "bounded_buffer_write");
    ("utils/path-uri", "src/lib.rs", 80, "PartialEq", "PathUri", "path_uri_eq");
    ("utils/path-uri", "src/lib.rs", 95, "Eq", "PathUri", "obligations_met");
    ("utils/path-uri", "src/lib.rs", 97, "Hash", "PathUri", "path_uri_hash_key");
    ("utils/model-facing-id", "src/environment.rs", 46, "FromStr", "ModelEnvironmentId", "model_environment_id_from_str");
    ("utils/redacted-string", "src/lib.rs", 20, "Deref", "RedactedString", "access_target_of_self");
    ("utils/redacted-string", "src/lib.rs", 28, "DerefMut", "RedactedString", "access_target_of_self");
  ]

let count_where pred entries =
  List.fold_left (fun acc e -> if pred e then acc + 1 else acc) 0 entries

let checks =
  [ ( "registry total",
      List.length all_entries = layer_census.ml_impls
      && List.length Codex_manual_impl_registry_core.entries = 627
      && List.length Codex_manual_impl_registry_app_server.entries
         = 213 );
    ( "kind split",
      count_where (fun (_, _, _, _, k, _, _, _) -> k = "inherent")
        all_entries
      = layer_census.ml_inherent
      && count_where (fun (_, _, _, _, k, _, _, _) -> k = "trait")
           all_entries
         = layer_census.ml_trait );
    ( "method total",
      List.fold_left
        (fun acc (_, _, _, _, _, _, _, ms) -> acc + List.length ms)
        0 all_entries
      = layer_census.ml_methods );
    ( "per-crate census",
      List.for_all
        (fun c ->
          let sub =
            List.filter (fun (cr, _, _, _, _, _, _, _) -> cr = c.mc_crate)
              all_entries
          in
          List.length sub = c.mc_impls
          && count_where (fun (_, _, _, _, k, _, _, _) -> k = "inherent")
               sub
             = c.mc_inherent
          && List.fold_left
               (fun acc (_, _, _, _, _, _, _, ms) ->
                 acc + List.length ms)
               0 sub
             = c.mc_methods)
        crate_censuses );
    ( "trait head census",
      List.fold_left (fun acc (_, n) -> acc + n) 0 trait_head_census
      = layer_census.ml_trait
      && List.length trait_head_census = layer_census.ml_trait_heads
      && List.for_all
           (fun (head, n) ->
             count_where
               (fun (_, _, _, _, _, h, _, _) -> h = head)
               all_entries
             = n)
           trait_head_census );
    ( "header parser agreement",
      List.for_all
        (fun (_, _, _, header, kind, head, self, _) ->
          let h = Surface.parse_impl_header header in
          h.Surface.ih_trait_head = head && h.Surface.ih_self = self
          && (match h.Surface.ih_kind with
              | Surface.Inherent -> kind = "inherent"
              | Surface.Trait -> kind = "trait"))
        all_entries );
    ( "trait obligations discharged",
      List.for_all
        (fun (_, _, _, _, kind, head, _, methods) ->
          kind = "inherent" || Surface.obligations_met head methods)
        all_entries );
    ( "rare cluster registry",
      List.length rare_impl_homes = layer_census.ml_rare_cluster
      && count_where
           (fun (_, _, _, _, kind, head, _, _) ->
             kind = "trait" && Surface.is_rare_trait_head head)
           all_entries
         = layer_census.ml_rare_cluster
      && List.for_all
           (fun (cr, file, line, head, self, home) ->
             home <> ""
             && List.exists
                  (fun (cr', file', line', _, _, head', self', _) ->
                    cr' = cr && file' = file && line' = line
                    && head' = head && self' = self)
                  all_entries)
           rare_impl_homes );
    ( "common family total",
      count_where
        (fun (_, _, _, _, kind, head, _, _) ->
          kind = "trait" && not (Surface.is_rare_trait_head head))
        all_entries
      = layer_census.ml_common_family ) ]

let check_count = List.length checks
