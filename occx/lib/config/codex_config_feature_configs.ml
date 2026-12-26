(* Round 21 T1 config: precision bodies around the
   features registry (Codex_config_features_registry):

   - features/src/feature_configs.rs (777 lines) +
     runtime_auth.rs: pub-fn/struct census of every
     typed [features.*] config table (24 structs with
     field name/type/required, deny_unknown_fields on
     all of them, 9 enums with serde rename rules),
     each struct's FeatureConfig::enabled field
     (root_agent for send-message, experimental_mode
     for context-management, enabled elsewhere, none
     for nested-only tables), FeatureToml untagged
     enabled() resolution, and the two custom
     deserializers transcribed as validation order +
     wording: deserialize_guardian_v2_feature
     (review_threshold finite in [0,1], async
     classifier limit positive, seven token fields in
     100..=100000 in upstream order, recent-entries
     positive, entry <= total per kind) and
     deserialize_guardian_v3_feature (shadow variant
     split sums to 100 with u8 checked_add overflow
     also failing), plus positive_budget_limit_schema
     (exclusiveMinimum 0) and the schemars range/length
     annotations recorded per field in the census
     notes.
   - network-policy-types/src/lib.rs (199 lines):
     EnvironmentNetworkPolicy camelCase serde shape
     (skip_serializing_if false/empty arms, required
     vs defaulted fields), NetworkDomainPermission
     precedence None < Allow < Deny,
     NetworkDomainPermissions effective_entries
     (first-seen order, deny wins) and its map
     serialization, unix-socket permission map,
     NetworkPolicyDecision / NetworkDecisionSource
     as_str tables, CredentialProviderConfig
     (deny_unknown_fields, defaults) +
     CredentialAuthMethod spellings.
   - secrets/src/sanitizer.rs (131 lines):
     redact_secrets (bearer, OpenAI key, AWS access
     key id, secret assignment; replace_all order and
     replacement shapes) and redact_command_history
     (whole-text redaction gate, bearer/AWS pass,
     early-return fast path, URL-userinfo / token
     prefix / assignment-to-end-of-line matcher with
     escape+assignment capture preservation) as hand
     scanners over the transcribed patterns; regex
     crate Unicode \b/\w/\s and (?i) simple case
     folding are本体 over codepoints (round 40:
     rl_is_word / rl_is_space / rl_fold from
     Codex_config_mcp, the regex_lite tables).
   - install-context/src/lib.rs (376 lines):
     CodexPackageLayout::from_exe (bin / resources /
     MacOS bundle arms, WinGet metadata arm on
     Windows), from_package_bin_dir metadata gate,
     install_method_from_exe (standalone under
     codex_home/packages/standalone/releases, macOS
     brew prefixes, other), env override precedence
     in current(), rg_command / bundled_resource /
     code_mode_host_program fallback chains,
     package_manifest version read, executable stamp
     match.  Filesystem facts (canonicalize, is_dir,
     is_file, metadata contents, stamp) are injected;
     path algebra is本体 over unix separators,
     Windows separator spelling is a pending capture.
   - environment-id/src/lib.rs (37 lines) +
     utils/model-facing-id (lib.rs 230, bindings.rs
     92, environment.rs 64): EnvironmentIdPair,
     RegisteredEnvironmentId (transparent string),
     ModelEnvironmentId (env prefix, padded digits,
     case-insensitive parse with exact-width check),
     ModelFacingId display/padding (groups of three),
     generator (BLAKE3 seed derivation, pool walk
     0..=999 then x1000 pools, four-round Feistel
     permutation with cycle-walking, wrapping
     ordinal), snapshot/restore/id_at with
     RestoreError wording, ModelIdMap lookup /
     get_or_assign namespace semantics.  BLAKE3 is
     transcribed for the single-chunk inputs this
     crate hashes (seed material and 17..25-byte
     permutation inputs), XOF output included.

   Nothing here touches the filesystem, env, or
   network (hard instruction to 2026-12-24 07:36
   CST); facts arrive injected.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): sorted-map
   style from Codex_config_merge, header/credential
   redaction shape from Codex_config_headers_helper_keyring,
   path-component algebra from Codex_config_path_and_shell_env.
   ococ has no typed feature-config census, network
   policy types, secret sanitizer, install-context
   classifier, model-facing ID generator or BLAKE3;
   those bodies are new, transcribed from upstream.
   照抄登记: field/type names, validation wordings
   and bounds, serde key spellings, redaction
   patterns and replacement text, directory/file/env
   names, ID prefixes and error wordings; values
   live in code only. *)

module FeaturesRegistry = Codex_config_features_registry
module CloudJson = Codex_config_cloud_bundle_delivery
module SerdeScan = Codex_config_http_transport_decisions

let precision21_coverage =
  [ ("feature_configs census",
     "24 structs, 9 enums, enabled-field map, validation");
    ("guardian custom deserializers",
     "v2 bounds order/wording, v3 split sum");
    ("network-policy-types",
     "serde shape, effective entries, decision tables");
    ("secrets sanitizer",
     "redact_secrets + redact_command_history scanners");
    ("install-context",
     "layout/method classification, fallback chains");
    ("model-facing id",
     "blake3 seed, feistel pools, map assignment") ]

(* ---------- feature_configs census ---------- *)

(* (struct, deny_unknown_fields, [(field, type, required)]) *)
let feature_config_structs21 =
  [
    ("RemoteMessageBoardConfigToml", true, [ ("url", "String", true); ("bearer_token", "Option<RedactedString>", false); ("bearer_token_env_var", "Option<String>", false) ]);
    ("ToolRegistryConfigToml", true, [ ("error_on_tool_collisions", "Option<bool>", false); ("turn_metadata_includes_tool_info", "Option<bool>", false) ]);
    ("SendMessageToUserAsyncConfigToml", true, [ ("root_agent", "Option<bool>", false); ("subagents", "Option<bool>", false); ("direct_only", "Option<bool>", false) ]);
    ("CodeModeConfigToml", true, [ ("enabled", "Option<bool>", false); ("default_exec_yield_time_ms", "Option<u64>", false); ("experimental_show_cell_overhead", "Option<bool>", false); ("tool_input_schema_max_bytes", "Option<NonZeroUsize>", false); ("excluded_tool_namespaces", "Option<Vec<String>>", false); ("direct_only_tool_namespaces", "Option<Vec<String>>", false) ]);
    ("CodeModeHostConfigToml", true, [ ("enabled", "Option<bool>", false); ("disable_in_process_fallback", "Option<bool>", false) ]);
    ("NonPrefixedMcpToolNamesConfigToml", true, [ ("enabled", "Option<bool>", false); ("server_names", "Option<Vec<String>>", false) ]);
    ("GuardianV2TranscriptConfigToml", true, [ ("sources", "Option<Vec<GuardianV2TranscriptSource>>", false); ("include_images", "Option<bool>", false); ("max_message_entry_tokens", "Option<usize>", false); ("max_tool_entry_tokens", "Option<usize>", false); ("max_message_transcript_tokens", "Option<usize>", false); ("max_tool_transcript_tokens", "Option<usize>", false); ("max_recent_non_user_entries", "Option<usize>", false) ]);
    ("GuardianV2ReviewScopeConfigToml", true, [ ("computer_use_only", "Option<bool>", false); ("sandboxed_exec_commands", "Option<bool>", false) ]);
    ("GuardianElasticSectionConfigToml", true, [ ("nested_tool_names", "Vec<String>", false); ("min_total_section_tokens", "usize", true); ("max_section_entry_tokens", "usize", true); ("max_total_section_tokens", "Option<usize>", false) ]);
    ("GuardianV2ConfigToml", true, [ ("async_elastic_budgeting", "Option<bool>", false); ("async_elastic_sections", "Option<BTreeMap<String", false); ("sync_elastic_budgeting", "Option<bool>", false); ("sync_elastic_sections", "Option<BTreeMap<String", false); ("transcript_mode", "Option<codex_protocol::TranscriptFormat>", false); ("async_classifier_mode", "Option<codex_protocol::openai_models::AsyncClassifierMode>", false); ("async_classifier_conversation_token_limit", "Option<usize>", false); ("enabled", "Option<bool>", false); ("free_guardian", "Option<bool>", false); ("thread_context", "Option<bool>", false); ("persist_scores", "Option<bool>", false); ("classifier_instructions", "Option<String>", false); ("review_threshold", "Option<f64>", false); ("max_tool_call_lag", "Option<usize>", false); ("reasoning_effort", "Option<ReasoningEffort>", false); ("max_action_tokens", "Option<usize>", false); ("max_classifier_instruction_tokens", "Option<usize>", false); ("reuse_parent_compaction", "Option<bool>", false); ("max_parent_compaction_tokens", "Option<usize>", false); ("review_scope", "Option<GuardianV2ReviewScopeConfigToml>", false); ("transcript", "Option<GuardianV2TranscriptConfigToml>", false) ]);
    ("GuardianV3ConfigToml", true, [ ("shadow_board_limit_mib", "Option<NonZeroU32>", false); ("message_board_in_memory", "Option<bool>", false); ("enabled", "Option<bool>", false); ("shadow_enabled", "Option<bool>", false); ("housekeeper", "Option<GuardianV3HousekeeperConfigToml>", false); ("reviewer", "Option<GuardianV3ReviewerConfigToml>", false); ("max_instruction_tokens", "Option<usize>", false); ("shadow_variant_split", "Option<GuardianV3ShadowVariantSplit>", false) ]);
    ("GuardianV3ShadowVariantSplit", true, [ ("dedicated_turn", "u8", true); ("persistent", "u8", true) ]);
    ("GuardianV3HousekeeperConfigToml", true, [ ("routing_instructions", "Option<String>", false); ("batch_limit", "Option<GuardianV3HousekeeperBatchLimit>", false); ("batch_timeout_ms", "Option<NonZeroU32>", false) ]);
    ("GuardianV3ReviewerConfigToml", true, [ ("retrieval_instructions", "Option<String>", false) ]);
    ("MultiAgentV2ConfigToml", true, [ ("enabled", "Option<bool>", false); ("max_concurrent_threads_per_session", "Option<usize>", false); ("min_wait_timeout_ms", "Option<i64>", false); ("max_wait_timeout_ms", "Option<i64>", false); ("default_wait_timeout_ms", "Option<i64>", false); ("usage_hint_enabled", "Option<bool>", false); ("usage_hint_text", "Option<String>", false); ("root_agent_usage_hint_text", "Option<String>", false); ("subagent_usage_hint_text", "Option<String>", false); ("subagent_developer_instructions", "Option<String>", false); ("preserve_fork_prefix", "Option<bool>", false); ("multi_agent_mode_hint_text", "Option<String>", false); ("tool_namespace", "Option<String>", false); ("hide_spawn_agent_metadata", "Option<bool>", false); ("expose_spawn_agent_environment_ids", "Option<bool>", false); ("expose_spawn_agent_model_overrides", "Option<bool>", false); ("expose_spawn_agent_service_tier", "Option<bool>", false); ("wait_agent_enabled", "Option<bool>", false); ("interrupt_at_item_boundary", "Option<bool>", false); ("disable_native_tools", "Option<bool>", false); ("disable_direct_message", "Option<bool>", false); ("message_board_in_memory", "Option<bool>", false); ("message_board_remote", "Option<RemoteMessageBoardConfigToml>", false); ("non_code_mode_only", "Option<bool>", false) ]);
    ("ContextManagementConfigToml", true, [ ("experimental_mode", "Option<bool>", false) ]);
    ("TokenBudgetConfigToml", true, [ ("enabled", "Option<bool>", false); ("use_history_notes_extension", "Option<bool>", false); ("context_window_as_tool_output", "Option<bool>", false); ("reminder_threshold_tokens", "Option<i64>", false); ("reminder_message_template", "Option<String>", false); ("guidance_message", "Option<String>", false); ("auto_compact_fallback_prompt", "Option<String>", false); ("auto_compact_fallback_buffer_tokens", "Option<i64>", false) ]);
    ("RolloutBudgetConfigToml", true, [ ("enforce_limit", "Option<bool>", false); ("enabled", "Option<bool>", false); ("limit_tokens", "Option<i64>", false); ("limit_budget", "Option<f64>", false); ("reminder_at_context_start", "Option<bool>", false); ("reminder_at_remaining_tokens", "Option<Vec<i64>>", false); ("sampling_token_weight", "Option<f64>", false); ("prefill_token_weight", "Option<f64>", false) ]);
    ("CurrentTimeReminderConfigToml", true, [ ("enabled", "Option<bool>", false); ("reminder_interval_seconds", "Option<u64>", false); ("clock_source", "Option<CurrentTimeSource>", false); ("delivery_mode", "Option<CurrentTimeReminderDeliveryMode>", false); ("sleep_tool", "Option<bool>", false) ]);
    ("SleepToolConfigToml", true, [ ("enabled", "Option<bool>", false); ("mode", "Option<SleepToolMode>", false) ]);
    ("RemovedAppsMcpPathOverrideConfigToml", true, [ ("enabled", "Option<bool>", false); ("path", "Option<String>", false) ]);
    ("NetworkProxyConfigToml", true, [ ("enabled", "Option<bool>", false); ("proxy_url", "Option<String>", false); ("enable_socks5", "Option<bool>", false); ("transparent_tcp", "Option<bool>", false); ("socks_url", "Option<String>", false); ("enable_socks5_udp", "Option<bool>", false); ("allow_upstream_proxy", "Option<bool>", false); ("dangerously_allow_non_loopback_proxy", "Option<bool>", false); ("dangerously_allow_all_unix_sockets", "Option<bool>", false); ("mode", "Option<NetworkProxyModeToml>", false); ("domains", "Option<BTreeMap<String", false); ("unix_sockets", "Option<BTreeMap<String", false); ("allow_local_binding", "Option<bool>", false); ("credential_broker", "Option<bool>", false); ("credentials", "Option<BTreeMap<String", false) ]);
    ("AsyncCompactionConfigToml", true, [ ("enabled", "Option<bool>", false); ("model_async_compact_threshold_percent", "Option<u8>", false) ]);
    ("RuntimeAgentInstancesConfigToml", true, [ ("enabled", "Option<bool>", false); ("mode", "Option<RuntimeAuthMode>", false) ]);
  ]

(* (enum, serde attrs, [(variant, payload type or "")]) *)
let feature_config_enums21 =
  [
    ("GuardianV2TranscriptSource", "rename_all = \"snake_case\"", [ ("ToolCalls", ""); ("ToolOutputs", ""); ("Reasoning", "") ]);
    ("GuardianV3HousekeeperBatchLimit", "\n    tag = \"mode\",\n    content = \"limit\",\n    rename_all = \"snake_case\",\n    deny_unknown_fields\n", [ ("Tokens", "NonZeroU32"); ("Messages", "NonZeroU32") ]);
    ("CurrentTimeSource", "rename_all = \"snake_case\"", [ ("System", ""); ("External", "") ]);
    ("CurrentTimeReminderDeliveryMode", "rename_all = \"snake_case\"", [ ("AnyInference", ""); ("AfterUserOrToolOutput", "") ]);
    ("SleepToolMode", "rename_all = \"snake_case\"", [ ("ModelDriven", ""); ("AlwaysOn", "") ]);
    ("NetworkProxyModeToml", "rename_all = \"lowercase\"", [ ("Limited", ""); ("Full", "") ]);
    ("NetworkProxyDomainPermissionToml", "rename_all = \"lowercase\"", [ ("Allow", ""); ("Deny", "") ]);
    ("NetworkProxyUnixSocketPermissionToml", "rename_all = \"lowercase\"", [ ("Allow", ""); ("Deny", "") ]);
    ("RuntimeAuthMode", "rename_all = \"snake_case\"", [ ("DualHeader", ""); ("AssertionOnly", "") ]);
  ]

let feature_config21_struct name =
  List.find_opt (fun (n, _, _) -> n = name)
    feature_config_structs21

(* FeatureConfig::enabled field per struct; None for
   nested-only tables with no impl. *)
let feature_config21_enabled_field = function
  | "SendMessageToUserAsyncConfigToml" -> Some "root_agent"
  | "ContextManagementConfigToml" -> Some "experimental_mode"
  | "CodeModeConfigToml" | "CodeModeHostConfigToml"
  | "NonPrefixedMcpToolNamesConfigToml"
  | "GuardianV2ConfigToml" | "GuardianV3ConfigToml"
  | "MultiAgentV2ConfigToml" | "TokenBudgetConfigToml"
  | "RolloutBudgetConfigToml"
  | "CurrentTimeReminderConfigToml" | "SleepToolConfigToml"
  | "NetworkProxyConfigToml" | "AsyncCompactionConfigToml"
  | "RuntimeAgentInstancesConfigToml" -> Some "enabled"
  | _ -> None

(* deny_unknown_fields + required-field check over a
   decoded table's keys, in table order for unknown
   (serde reports the first unknown it meets) and
   declaration order for missing. *)
type config_table_error21 =
  | Unknown_field21 of string * string (* struct, field *)
  | Missing_field21 of string * string

let feature_config21_check_table struct_name keys =
  match feature_config21_struct struct_name with
  | None -> Error (Unknown_field21 (struct_name, ""))
  | Some (_, deny_unknown, fields) ->
      let unknown =
        if deny_unknown then
          List.find_opt
            (fun k -> not (List.exists (fun (f, _, _) -> f = k) fields))
            keys
        else None
      in
      (match unknown with
       | Some k -> Error (Unknown_field21 (struct_name, k))
       | None ->
           (match
              List.find_opt
                (fun (f, _, required) -> required && not (List.mem f keys))
                fields
            with
            | Some (f, _, _) -> Error (Missing_field21 (struct_name, f))
            | None -> Ok ()))

(* FeatureToml<T> untagged: bool arm, or config arm
   reading the struct's enabled field from the table.
   A bool table value always matches the first arm. *)
type feature_toml_value21 =
  | Feature_toml_enabled21 of bool
  | Feature_toml_config21 of (string * bool) list

let feature_toml21_enabled struct_name = function
  | Feature_toml_enabled21 b -> Some b
  | Feature_toml_config21 table ->
      (match feature_config21_enabled_field struct_name with
       | Some field -> List.assoc_opt field table
       | None -> None)

(* serde rename spellings for census enums. *)
let snake21_of_variant name =
  let buf = Buffer.create (String.length name + 4) in
  String.iteri
    (fun i c ->
       if c >= 'A' && c <= 'Z' then begin
         if i > 0 then Buffer.add_char buf '_';
         Buffer.add_char buf (Char.lowercase_ascii c)
       end else Buffer.add_char buf c)
    name;
  Buffer.contents buf

let feature_config21_variant_spelling enum_name variant =
  match
    List.find_opt (fun (n, _, _) -> n = enum_name)
      feature_config_enums21
  with
  | Some (_, attrs, _) ->
      if String.length attrs >= 9
         && (let rec contains i =
               i + 9 <= String.length attrs
               && (String.sub attrs i 9 = "lowercase"
                   || contains (i + 1))
             in
             contains 0)
      then String.lowercase_ascii variant
      else snake21_of_variant variant
  | None -> snake21_of_variant variant

(* schemars annotations that constrain values beyond
   the type (recorded, schema emission itself is in
   Codex_config_schema). *)
let feature_config21_schema_notes =
  [ ("MultiAgentV2ConfigToml.tool_namespace",
     "length 1..=64, pattern ^[a-zA-Z0-9_-]+$");
    ("TokenBudgetConfigToml.reminder_threshold_tokens",
     "range min 1");
    ("TokenBudgetConfigToml.reminder_message_template",
     "length 1..=2000");
    ("TokenBudgetConfigToml.guidance_message", "length max 2000");
    ("TokenBudgetConfigToml.auto_compact_fallback_prompt",
     "length max 2000");
    ("TokenBudgetConfigToml.auto_compact_fallback_buffer_tokens",
     "range min 1");
    ("RolloutBudgetConfigToml.limit_tokens", "range min 1");
    ("RolloutBudgetConfigToml.limit_budget",
     "exclusiveMinimum 0 (positive_budget_limit_schema)");
    ("RolloutBudgetConfigToml.sampling_token_weight",
     "range min 0.0");
    ("RolloutBudgetConfigToml.prefill_token_weight",
     "range min 0.0");
    ("GuardianV3ShadowVariantSplit.dedicated_turn",
     "range 0..=100");
    ("GuardianV3ShadowVariantSplit.persistent", "range 0..=100");
    ("AsyncCompactionConfigToml.model_async_compact_threshold_percent",
     "range 1..=100") ]

(* ---------- guardian custom deserializers ---------- *)

type guardian_v2_check21 = {
  gv2_review_threshold : float option;
  gv2_async_classifier_conversation_token_limit : int option;
  gv2_max_action_tokens : int option;
  gv2_max_classifier_instruction_tokens : int option;
  gv2_max_parent_compaction_tokens : int option;
  gv2_max_message_entry_tokens : int option;
  gv2_max_tool_entry_tokens : int option;
  gv2_max_message_transcript_tokens : int option;
  gv2_max_tool_transcript_tokens : int option;
  gv2_max_recent_non_user_entries : int option;
}

let guardian_v2_check21_empty =
  { gv2_review_threshold = None;
    gv2_async_classifier_conversation_token_limit = None;
    gv2_max_action_tokens = None;
    gv2_max_classifier_instruction_tokens = None;
    gv2_max_parent_compaction_tokens = None;
    gv2_max_message_entry_tokens = None;
    gv2_max_tool_entry_tokens = None;
    gv2_max_message_transcript_tokens = None;
    gv2_max_tool_transcript_tokens = None;
    gv2_max_recent_non_user_entries = None }

(* deserialize_guardian_v2_feature validation, in
   upstream order; bool/config arms without a table
   pass before this is called. *)
let guardian_v2_21_validate c =
  let min_tokens = 100 and max_tokens = 100_000 in
  match c.gv2_review_threshold with
  | Some t
    when (match classify_float t with
          | FP_nan | FP_infinite -> true
          | _ -> false)
         || t < 0.0 || t > 1.0 ->
      Error "Guardian v2 review_threshold must be between \
             0.0 and 1.0"
  | _ ->
      if c.gv2_async_classifier_conversation_token_limit = Some 0
      then
        Error
          "Guardian v2 \
           async_classifier_conversation_token_limit must \
           be positive"
      else
        let fields =
          [ ("max_action_tokens", c.gv2_max_action_tokens);
            ("max_classifier_instruction_tokens",
             c.gv2_max_classifier_instruction_tokens);
            ("max_parent_compaction_tokens",
             c.gv2_max_parent_compaction_tokens);
            ("transcript max_message_entry_tokens",
             c.gv2_max_message_entry_tokens);
            ("transcript max_tool_entry_tokens",
             c.gv2_max_tool_entry_tokens);
            ("transcript max_message_transcript_tokens",
             c.gv2_max_message_transcript_tokens);
            ("transcript max_tool_transcript_tokens",
             c.gv2_max_tool_transcript_tokens) ]
        in
        (match
           List.find_opt
             (fun (_, v) ->
                match v with
                | Some tokens ->
                    tokens < min_tokens || tokens > max_tokens
                | None -> false)
             fields
         with
         | Some (field, _) ->
             Error
               (Printf.sprintf
                  "Guardian v2 %s must be between %d and %d \
                   tokens" field min_tokens max_tokens)
         | None ->
             if c.gv2_max_recent_non_user_entries = Some 0 then
               Error
                 "Guardian v2 transcript \
                  max_recent_non_user_entries must be \
                  positive"
             else
               let pairs =
                 [ ("message", c.gv2_max_message_entry_tokens,
                    c.gv2_max_message_transcript_tokens);
                   ("tool", c.gv2_max_tool_entry_tokens,
                    c.gv2_max_tool_transcript_tokens) ]
               in
               (match
                  List.find_opt
                    (fun (_, entry, total) ->
                       match entry, total with
                       | Some e, Some t -> e > t
                       | _ -> false)
                    pairs
                with
                | Some (kind, _, _) ->
                    Error
                      (Printf.sprintf
                         "Guardian v2 transcript \
                          max_%s_entry_tokens must not exceed \
                          max_%s_transcript_tokens" kind kind)
                | None -> Ok ()))

(* deserialize_guardian_v3_feature: u8 checked_add, so
   a sum over 255 fails the same way as a wrong sum. *)
let guardian_v3_21_validate_split dedicated persistent =
  let sum = dedicated + persistent in
  if dedicated < 0 || dedicated > 255 || persistent < 0
     || persistent > 255 || sum > 255 || sum <> 100
  then
    Error
      "features.guardianv3.shadow_variant_split \
       percentages must sum to 100"
  else Ok ()

(* ---------- network-policy-types ---------- *)

type network_domain_permission21 =
  | Domain_none21 | Domain_allow21 | Domain_deny21

let network_domain_permission21_rank = function
  | Domain_none21 -> 0 | Domain_allow21 -> 1 | Domain_deny21 -> 2

let network_domain_permission21_to_string = function
  | Domain_none21 -> "none"
  | Domain_allow21 -> "allow"
  | Domain_deny21 -> "deny"

let network_domain_permission21_of_string = function
  | "none" -> Some Domain_none21
  | "allow" -> Some Domain_allow21
  | "deny" -> Some Domain_deny21
  | _ -> None

type network_domain_entry21 = {
  nd21_pattern : string;
  nd21_permission : network_domain_permission21;
}

(* effective_entries: first-seen order, strongest
   permission wins per pattern. *)
let network_domain21_effective entries =
  let order, best =
    List.fold_left
      (fun (order, best) e ->
         let order =
           if List.mem_assoc e.nd21_pattern best then order
           else order @ [ e.nd21_pattern ]
         in
         let best =
           match List.assoc_opt e.nd21_pattern best with
           | Some cur
             when network_domain_permission21_rank cur
                  >= network_domain_permission21_rank
                       e.nd21_permission ->
               best
           | _ ->
               (e.nd21_pattern, e.nd21_permission)
               :: List.remove_assoc e.nd21_pattern best
         in
         (order, best))
      ([], []) entries
  in
  List.filter_map
    (fun pattern ->
       match List.assoc_opt pattern best with
       | Some permission ->
           Some { nd21_pattern = pattern;
                  nd21_permission = permission }
       | None -> None)
    order

(* Serialize: effective entries collected into a
   BTreeMap, so wire order is pattern-sorted and
   duplicates are already resolved. *)
let network_domain21_serialize entries =
  network_domain21_effective entries
  |> List.map (fun e ->
         (e.nd21_pattern,
          network_domain_permission21_to_string e.nd21_permission))
  |> List.sort (fun (a, _) (b, _) -> compare a b)

(* Deserialize: BTreeMap decode, so entries arrive
   pattern-sorted with duplicates collapsed last-wins
   by the map itself. *)
let network_domain21_deserialize pairs =
  FeaturesRegistry.btree21_of_entries
    (List.filter_map
       (fun (pattern, permission) ->
          match network_domain_permission21_of_string permission with
          | Some p -> Some (pattern, p)
          | None -> None)
       pairs)
  |> List.map (fun (pattern, permission) ->
         { nd21_pattern = pattern; nd21_permission = permission })

type network_unix_permission21 = Unix_allow21 | Unix_deny21

let network_unix_permission21_to_string = function
  | Unix_allow21 -> "allow" | Unix_deny21 -> "deny"

let network_unix_permission21_of_string = function
  | "allow" -> Some Unix_allow21
  | "deny" -> Some Unix_deny21
  | _ -> None

type environment_network_policy21 = {
  enp21_requires_proxy : bool;
  enp21_transparent_tcp : bool;
  enp21_domains : network_domain_entry21 list option;
  enp21_review_domains : string list;
  enp21_unix_sockets : (string * network_unix_permission21) list option;
  enp21_allow_upstream_proxy : bool;
  enp21_dangerously_allow_all_unix_sockets : bool;
  enp21_allow_local_binding : bool option;
  enp21_managed_allowed_domains_only : bool;
}

(* camelCase wire shape as an ordered assoc of
   rendered values; skip_serializing_if arms drop
   false requiresProxy/transparentTcp and empty
   reviewDomains, Option fields serialize as null. *)
type wire21 =
  | Wire_bool21 of bool
  | Wire_null21
  | Wire_strings21 of string list
  | Wire_map21 of (string * string) list

let environment_network_policy21_serialize p =
  let fields = [] in
  let fields =
    if p.enp21_requires_proxy
    then fields @ [ ("requiresProxy", Wire_bool21 true) ]
    else fields
  in
  let fields =
    if p.enp21_transparent_tcp
    then fields @ [ ("transparentTcp", Wire_bool21 true) ]
    else fields
  in
  let fields =
    fields
    @ [ ("domains",
         match p.enp21_domains with
         | None -> Wire_null21
         | Some entries -> Wire_map21 (network_domain21_serialize entries)) ]
  in
  let fields =
    if p.enp21_review_domains <> []
    then fields @ [ ("reviewDomains", Wire_strings21 p.enp21_review_domains) ]
    else fields
  in
  let fields =
    fields
    @ [ ("unixSockets",
         match p.enp21_unix_sockets with
         | None -> Wire_null21
         | Some entries ->
             Wire_map21
               (List.sort (fun (a, _) (b, _) -> compare a b)
                  (List.map
                     (fun (k, v) ->
                        (k, network_unix_permission21_to_string v))
                     entries)));
        ("allowUpstreamProxy", Wire_bool21 p.enp21_allow_upstream_proxy);
        ("dangerouslyAllowAllUnixSockets",
         Wire_bool21 p.enp21_dangerously_allow_all_unix_sockets);
        ("allowLocalBinding",
         match p.enp21_allow_local_binding with
         | None -> Wire_null21
         | Some b -> Wire_bool21 b);
        ("managedAllowedDomainsOnly",
         Wire_bool21 p.enp21_managed_allowed_domains_only) ]
  in
  fields

(* Required wire keys (no serde default): the three
   plain bools.  Option fields may be absent. *)
let environment_network_policy21_required_keys =
  [ "allowUpstreamProxy"; "dangerouslyAllowAllUnixSockets";
    "managedAllowedDomainsOnly" ]

type network_policy_decision21 = Decision_deny21 | Decision_ask21

let network_policy_decision21_as_str = function
  | Decision_deny21 -> "deny" | Decision_ask21 -> "ask"

type network_decision_source21 =
  | Source_baseline_policy21 | Source_mode_guard21
  | Source_proxy_state21 | Source_decider21

let network_decision_source21_as_str = function
  | Source_baseline_policy21 -> "baseline_policy"
  | Source_mode_guard21 -> "mode_guard"
  | Source_proxy_state21 -> "proxy_state"
  | Source_decider21 -> "decider"

type credential_auth_method21 =
  | Cred_bearer21 | Cred_token21 | Cred_basic21 | Cred_header21

let credential_auth_method21_to_string = function
  | Cred_bearer21 -> "bearer" | Cred_token21 -> "token"
  | Cred_basic21 -> "basic" | Cred_header21 -> "header"

type credential_provider_config21 = {
  cpc21_env : string list;
  cpc21_patterns : string list;
  cpc21_url_prefixes : string list;
  cpc21_url_prefix_from_env : string option;
  cpc21_auth : credential_auth_method21 list;
  cpc21_header : string option;
  cpc21_prefix : string option;
}

let credential_provider_config21_default =
  { cpc21_env = []; cpc21_patterns = []; cpc21_url_prefixes = [];
    cpc21_url_prefix_from_env = None; cpc21_auth = [];
    cpc21_header = None; cpc21_prefix = None }

let credential_provider_config21_fields =
  [ "env"; "patterns"; "url_prefixes"; "url_prefix_from_env";
    "auth"; "header"; "prefix" ]

(* ---------- secrets sanitizer ---------- *)

(* Byte-level whitespace, kept only for the JSON-ish
   package-manifest scan below; the sanitizer scanners
   work over codepoints (round 40). *)
let is_space21 c =
  c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012'

(* Strict UTF-8 decode at byte [i]: (codepoint, width),
   or (-1, 1) for an invalid byte / truncated or
   overlong / surrogate sequence.  Upstream input is a
   Rust String, hence always valid UTF-8; invalid bytes
   here are simply neither word nor space, and no
   keyword letter can start inside a multi-byte
   sequence, so the byte-wise replace_all scan below
   only ever claims matches at char boundaries. *)
let decode_cp21 s i =
  let n = String.length s in
  if i < 0 || i >= n then (-1, 1)
  else
    let b j = Char.code s.[j] in
    let cont j lo hi = j < n && b j >= lo && b j <= hi in
    let b0 = b i in
    if b0 < 0x80 then (b0, 1)
    else if b0 >= 0xc2 && b0 <= 0xdf && cont (i + 1) 0x80 0xbf then
      (((b0 land 0x1f) lsl 6) lor (b (i + 1) land 0x3f), 2)
    else if
      b0 >= 0xe0 && b0 <= 0xef
      && cont (i + 1)
           (if b0 = 0xe0 then 0xa0 else 0x80)
           (if b0 = 0xed then 0x9f else 0xbf)
      && cont (i + 2) 0x80 0xbf
    then
      ( ((b0 land 0x0f) lsl 12)
        lor ((b (i + 1) land 0x3f) lsl 6)
        lor (b (i + 2) land 0x3f),
        3 )
    else if
      b0 >= 0xf0 && b0 <= 0xf4
      && cont (i + 1)
           (if b0 = 0xf0 then 0x90 else 0x80)
           (if b0 = 0xf4 then 0x8f else 0xbf)
      && cont (i + 2) 0x80 0xbf && cont (i + 3) 0x80 0xbf
    then
      ( ((b0 land 0x07) lsl 18)
        lor ((b (i + 1) land 0x3f) lsl 12)
        lor ((b (i + 2) land 0x3f) lsl 6)
        lor (b (i + 3) land 0x3f),
        4 )
    else (-1, 1)

(* Codepoint ending exactly at byte [i], if any. *)
let cp_before21 s i =
  let rec try_start j =
    if j < 0 || j < i - 4 then None
    else
      let cp, width = decode_cp21 s j in
      if cp >= 0 && j + width = i then Some cp else try_start (j - 1)
  in
  if i <= 0 then None else try_start (i - 1)

(* regex crate Unicode classes: \w is Alphabetic + M +
   Nd + Pc + Join_Control, \s is White_Space (incl.
   VT, NEL, NBSP, U+2028/2029, U+3000). *)
let is_word_cp21 cp = cp >= 0 && Codex_config_mcp.rl_is_word cp
let is_space_cp21 cp = cp >= 0 && Codex_config_mcp.rl_is_space cp

let boundary21 s i =
  let before =
    match cp_before21 s i with
    | Some cp -> is_word_cp21 cp
    | None -> false
  in
  let after =
    i < String.length s && is_word_cp21 (fst (decode_cp21 s i))
  in
  before <> after

(* (?i) keyword match under Unicode simple case
   folding: a Kelvin sign matches k, a long s matches
   s, and the returned end is a byte offset, so a
   multi-byte fold letter advances past itself, not
   past one ASCII byte.  [word] is lowercase ASCII
   (plus [_-], which fold to themselves). *)
let starts_ci21_end s i word =
  let n = String.length word in
  let rec go j k =
    if k >= n then Some j
    else if j >= String.length s then None
    else
      let cp, width = decode_cp21 s j in
      if cp >= 0 && Codex_config_mcp.rl_fold cp = Char.code word.[k]
      then go (j + width) (k + 1)
      else None
  in
  go i 0

(* Scan codepoints satisfying [pred]; returns the byte
   offset just past the run. *)
let scan_while_cp21 s i pred =
  let n = String.length s in
  let rec go j =
    if j >= n then j
    else
      let cp, width = decode_cp21 s j in
      if cp >= 0 && pred cp then go (j + width) else j
  in
  go i

let scan_space_cp21 s i = scan_while_cp21 s i is_space_cp21

let starts21 s i word =
  let n = String.length word in
  i + n <= String.length s && String.sub s i n = word

(* replace_all with a leftmost matcher: at each
   position the matcher may claim [i, end) and emit a
   replacement; scanning resumes after the match. *)
let replace_all21 s matcher =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec loop i =
    if i >= n then ()
    else
      match matcher s i with
      | Some (end_, replacement) ->
          Buffer.add_string buf replacement;
          loop end_
      | None ->
          Buffer.add_char buf s.[i];
          loop (i + 1)
  in
  loop 0;
  Buffer.contents buf

let scan_while21 s i pred =
  let n = String.length s in
  let rec go j = if j < n && pred s.[j] then go (j + 1) else j in
  go i

(* (?i:\bBearer)[ \t]+[A-Za-z0-9._~+/-]{16,}=* *)
let bearer21_matcher s i =
  match
    if boundary21 s i then starts_ci21_end s i "bearer" else None
  with
  | Some j -> begin
    let k = scan_while21 s j (fun c -> c = ' ' || c = '\t') in
    if k = j then None
    else
      let token_char c =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '.' || c = '_' || c = '~' || c = '+' || c = '/'
        || c = '-'
      in
      let e = scan_while21 s k token_char in
      if e - k < 16 then None
      else
        let e = scan_while21 s e (fun c -> c = '=') in
        Some (e, "Bearer [REDACTED_SECRET]")
    end
  | None -> None

(* sk-[A-Za-z0-9]{20,} *)
let openai_key21_matcher s i =
  if starts21 s i "sk-" then begin
    let e =
      scan_while21 s (i + 3)
        (fun c ->
           (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9'))
    in
    if e - (i + 3) >= 20 then Some (e, "[REDACTED_SECRET]")
    else None
  end else None

(* \bAKIA[0-9A-Z]{16}\b *)
let aws_key21_matcher s i =
  if boundary21 s i && starts21 s i "AKIA" then begin
    let e = i + 20 in
    let ok =
      e <= String.length s
      && (let rec all j =
            j >= e
            || ((s.[j] >= '0' && s.[j] <= '9')
                || (s.[j] >= 'A' && s.[j] <= 'Z'))
               && all (j + 1)
          in
          all (i + 4))
      && boundary21 s e
    in
    if ok then Some (e, "[REDACTED_SECRET]") else None
  end else None

(* assignment: keyword, separator, optional quote, value *)
let assignment21_matcher s i =
  if not (boundary21 s i) then None
  else
    let keyword_end =
      let try_word w = starts_ci21_end s i w in
      match try_word "api" with
      | Some j ->
          let j =
            if j < String.length s && (s.[j] = '_' || s.[j] = '-')
            then j + 1 else j
          in
          (match starts_ci21_end s j "key" with
           | Some _ as r -> r
           | None ->
               (match try_word "token" with
                | Some _ as r -> r
                | None ->
                    (match try_word "secret" with
                     | Some _ as r -> r
                     | None -> try_word "password")))
      | None ->
          (match try_word "token" with
           | Some _ as r -> r
           | None ->
               (match try_word "secret" with
                | Some _ as r -> r
                | None -> try_word "password"))
    in
    match keyword_end with
    | None -> None
    | Some kend ->
        if not (boundary21 s kend) then None
        else
          let j = scan_space_cp21 s kend in
          if j >= String.length s || (s.[j] <> ':' && s.[j] <> '=')
          then None
          else
            let j = scan_space_cp21 s (j + 1) in
            let quote_end =
              if j < String.length s && (s.[j] = '"' || s.[j] = '\'')
              then j + 1 else j
            in
            (* the value repetition counts chars, not bytes *)
            let rec scan_value j count =
              if j >= String.length s then (j, count)
              else
                let cp, width = decode_cp21 s j in
                if
                  cp < 0 || is_space_cp21 cp || cp = 0x22 || cp = 0x27
                then (j, count)
                else scan_value (j + width) (count + 1)
            in
            let e, value_chars = scan_value quote_end 0 in
            if value_chars < 8 then None
            else
              Some
                (e, String.sub s i (quote_end - i)
                    ^ "[REDACTED_SECRET]")

let redact_secrets21 input =
  input
  |> (fun s -> replace_all21 s bearer21_matcher)
  |> (fun s -> replace_all21 s openai_key21_matcher)
  |> (fun s -> replace_all21 s aws_key21_matcher)
  |> (fun s -> replace_all21 s assignment21_matcher)

(* redact_command_history whole-text gate; upstream
   split_whitespace splits on char::is_whitespace,
   i.e. the White_Space property *)
let split_ws21 s =
  let n = String.length s in
  let rec loop i acc =
    let i = scan_space_cp21 s i in
    if i >= n then List.rev acc
    else
      let j =
        scan_while_cp21 s i (fun cp -> not (is_space_cp21 cp))
      in
      loop j (String.sub s i (j - i) :: acc)
  in
  loop 0 []

let trim_quotes21 s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = '\'' || s.[i] = '"') then lo (i + 1) else i
  in
  let rec hi j =
    if j > 0 && (s.[j - 1] = '\'' || s.[j - 1] = '"')
    then hi (j - 1) else j
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let contains21 s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0

let command_history21_gate text =
  let lower = String.lowercase_ascii text in
  let args = split_ws21 lower in
  contains21 lower "authorization:"
  || contains21 lower "cookie:"
  || contains21 lower "sshpass"
  || contains21 lower "--password"
  || List.exists
       (fun arg ->
          let t = trim_quotes21 arg in
          t = "--token" || t = "--api-key")
       args
  || contains21 lower "--user="
  || (contains21 lower "curl"
      && List.exists
           (fun arg ->
              arg = "--user" || arg = "--cookie"
              || starts21 arg 0 "--cookie="
              || starts21 arg 0 "-u" || starts21 arg 0 "-b")
           args)

(* command matcher alternation 1: URL userinfo *)
let url_userinfo21_matcher s i =
  (* [\w+.-]+://[^\s/?#]*@\S* over codepoints *)
  let scheme_char cp =
    is_word_cp21 cp || cp = 0x2b || cp = 0x2e || cp = 0x2d
  in
  let j = scan_while_cp21 s i scheme_char in
  if j = i || not (starts21 s j "://") then None
  else
    let seg_start = j + 3 in
    let seg_end =
      scan_while_cp21 s seg_start
        (fun cp ->
           not (is_space_cp21 cp) && cp <> 0x2f && cp <> 0x3f
           && cp <> 0x23)
    in
    let rec last_at k acc =
      if k >= seg_end then acc
      else last_at (k + 1) (if s.[k] = '@' then Some k else acc)
    in
    match last_at seg_start None with
    | None -> None
    | Some _ ->
        let e =
          scan_while_cp21 s seg_end (fun cp -> not (is_space_cp21 cp))
        in
        Some (e, "[REDACTED_SECRET]")

(* alternation 2: token prefixes with escape/boundary *)
let token_prefix21_at s i =
  let prefixes = [ "sk-"; "github_pat_" ] in
  let gh =
    starts21 s i "gh" && i + 3 < String.length s
    && (match s.[i + 2] with
        | 'p' | 'o' | 'u' | 's' | 'r' -> s.[i + 3] = '_'
        | _ -> false)
  in
  let start =
    if List.exists (fun p -> starts21 s i p) prefixes then
      Some (i + String.length
              (List.find (fun p -> starts21 s i p) prefixes))
    else if gh then Some (i + 4)
    else None
  in
  match start with
  | None -> None
  | Some j ->
      let e =
        scan_while21 s j
          (fun c ->
             (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
             || (c >= '0' && c <= '9') || c = '_' || c = '-')
      in
      if e - j >= 20 then Some e else None

let token_prefix21_matcher s i =
  if s.[i] = '\\' && i + 1 < String.length s
     && (match s.[i + 1] with 'n' | 'r' | 't' -> true | _ -> false)
  then
    match token_prefix21_at s (i + 2) with
    | Some e -> Some (e, String.sub s i 2 ^ "[REDACTED_SECRET]")
    | None -> None
  else if boundary21 s i then
    match token_prefix21_at s i with
    | Some e -> Some (e, "[REDACTED_SECRET]")
    | None -> None
  else None

(* alternation 3: assignment to end of line *)
let command_assignment21_matcher s i =
  if not (boundary21 s i) then None
  else
    let n = String.length s in
    (* keyword alternatives in upstream order at pos j *)
    let keyword_at j =
      let word w = starts_ci21_end s j w in
      let api_key =
        match word "api" with
        | Some k ->
            let k =
              if k < n && (s.[k] = '_' || s.[k] = '-') then k + 1
              else k
            in
            starts_ci21_end s k "key"
        | None -> None
      in
      let secret_access =
        match word "secret" with
        | Some k ->
            let k =
              if k < n && (s.[k] = '_' || s.[k] = '-') then k + 1
              else k
            in
            (match starts_ci21_end s k "access" with
             | Some k2 ->
                 let k2 =
                   if k2 < n && (s.[k2] = '_' || s.[k2] = '-')
                   then k2 + 1 else k2
                 in
                 starts_ci21_end s k2 "key"
             | None -> None)
        | None -> None
      in
      let auth_token =
        let j' = if j < n && s.[j] = '_' then j + 1 else j in
        (match starts_ci21_end s j' "auth" with
         | Some k -> (
             match starts_ci21_end s k "token" with
             | Some _ as r -> r
             | None -> word "token")
         | None -> word "token")
      in
      let candidates =
        [ api_key; secret_access; auth_token;
          word "_auth";
          word "secret";
          (match word "pgpassword" with
           | Some _ as r -> r
           | None -> word "password") ]
      in
      List.find_map (fun x -> x) candidates
    in
    (* segment positions: i, then after each
       [a-z0-9]+[_-] segment; (?i) makes [a-z] also
       match the Kelvin sign and long s, whose simple
       folds land in a-z *)
    let rec segment_positions j acc =
      let k =
        scan_while_cp21 s j
          (fun cp ->
             (cp >= 0x30 && cp <= 0x39)
             ||
             let folded = Codex_config_mcp.rl_fold cp in
             folded >= 0x61 && folded <= 0x7a)
      in
      if k > j && k < n && (s.[k] = '_' || s.[k] = '-')
      then segment_positions (k + 1) ((k + 1) :: acc)
      else acc
    in
    let positions = segment_positions i [ i ] in
    (* greedy: most segments first *)
    let rec try_positions = function
      | [] -> None
      | j :: rest ->
          (match keyword_at j with
           | Some kend when boundary21 s kend ->
               let k =
                 if kend < n && (s.[kend] = '"' || s.[kend] = '\'')
                 then kend + 1 else kend
               in
               let k =
                 scan_while21 s k (fun c -> c = ' ' || c = '\t')
               in
               if k < n && (s.[k] = ':' || s.[k] = '=') then
                 let k = scan_space_cp21 s (k + 1) in
                 let e =
                   scan_while21 s k (fun c -> c <> '\r' && c <> '\n')
                 in
                 Some
                   (e, String.sub s i (k - i) ^ "[REDACTED_SECRET]")
               else try_positions rest
           | _ -> try_positions rest)
    in
    try_positions positions

let command_secret21_matcher s i =
  match url_userinfo21_matcher s i with
  | Some _ as r -> r
  | None ->
      (match token_prefix21_matcher s i with
       | Some _ as r -> r
       | None -> command_assignment21_matcher s i)

let redact_command_history21 text =
  if command_history21_gate text then "[REDACTED_SECRET]"
  else
    let redacted = replace_all21 text bearer21_matcher in
    let redacted = replace_all21 redacted aws_key21_matcher in
    if not (contains21 redacted "=" || contains21 redacted ":"
            || contains21 redacted "_")
       && not (contains21 redacted "sk-")
    then redacted
    else replace_all21 redacted command_secret21_matcher

(* ---------- install-context ---------- *)

let install21_bin_dirname = "bin"
let install21_package_metadata_filename = "codex-package.json"
let install21_path_dirname = "codex-path"
let install21_releases_dirname = "releases"
let install21_resources_dirname = "codex-resources"
let install21_standalone_packages_dirname = "standalone"

let install21_code_mode_host_name is_windows =
  if is_windows then "codex-code-mode-host.exe"
  else "codex-code-mode-host"

let install21_default_rg_command is_windows =
  if is_windows then "rg.exe" else "rg"

(* unix-separator path algebra *)
let path21_parent p =
  match String.rindex_opt p '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub p 0 i)

let path21_file_name p =
  match String.rindex_opt p '/' with
  | None -> Some p
  | Some i ->
      let name = String.sub p (i + 1) (String.length p - i - 1) in
      if name = "" then None else Some name

let path21_join dir name =
  if dir = "/" then "/" ^ name else dir ^ "/" ^ name

let path21_starts_with p prefix =
  p = prefix
  || (String.length p > String.length prefix
      && String.sub p 0 (String.length prefix) = prefix
      && (prefix = "/" || p.[String.length prefix] = '/'))

type install_facts21 = {
  if21_is_macos : bool;
  if21_is_windows : bool;
  if21_canonicalize : string -> string option;
  if21_is_dir : string -> bool;
  if21_is_file : string -> bool;
  if21_read_file : string -> string option;
  if21_stamp : string -> (int64 * float) option;
}

type package_layout21 = {
  pl21_package_dir : string;
  pl21_bin_dir : string;
  pl21_resources_dir : string option;
  pl21_path_dir : string option;
}

type standalone_platform21 = Standalone_unix21 | Standalone_windows21

type install_method21 =
  | Method_standalone21 of
      { m21_release_dir : string;
        m21_resources_dir : string option;
        m21_platform : standalone_platform21 }
  | Method_npm21 | Method_bun21 | Method_pnpm21
  | Method_vite_plus21 | Method_brew21 | Method_other21

type install_context21 = {
  ic21_method : install_method21;
  ic21_package_layout : package_layout21 option;
  ic21_executable_stamp : (int64 * float) option;
}

let layout21_from_package_bin_dir facts bin_dir =
  if not (facts.if21_is_dir bin_dir) then None
  else
    match path21_parent bin_dir with
    | None -> None
    | Some package_dir ->
        if not
             (facts.if21_is_file
                (path21_join package_dir
                   install21_package_metadata_filename))
        then None
        else
          let existing name =
            let p = path21_join package_dir name in
            if facts.if21_is_dir p then Some p else None
          in
          Some
            { pl21_package_dir = package_dir;
              pl21_bin_dir = bin_dir;
              pl21_resources_dir = existing install21_resources_dirname;
              pl21_path_dir = existing install21_path_dirname }

(* WinGet metadata arm: layoutVersion == 1 and
   entrypoint names this exact executable.  The JSON
   facts arrive pre-extracted. *)
type winget_metadata21 = {
  wm21_layout_version : int option;
  wm21_entrypoint : string option;
}

(* WinGet metadata extraction from the metadata file bytes:
   serde_json::Value semantics -- duplicate keys last-wins,
   layoutVersion must be exactly the number 1 (1.0 is a
   different Value), entrypoint a string.  Any malformed
   JSON is no metadata. *)
let winget_metadata21_of_contents contents =
  match
    SerdeScan.serde_json_scan_v2 ~mode:SerdeScan.From_slice contents
  with
  | Error _ -> None
  | Ok () -> (
      match CloudJson.json_parse contents with
      | Error _ -> None
      | Ok (CloudJson.Json_object entries) ->
          let last key =
            List.fold_left
              (fun acc (k, v) -> if k = key then Some v else acc)
              None entries
          in
          Some
            { wm21_layout_version =
                (match last "layoutVersion" with
                 | Some (CloudJson.Json_number "1") -> Some 1
                 | _ -> None);
              wm21_entrypoint =
                (match last "entrypoint" with
                 | Some (CloudJson.Json_string name) -> Some name
                 | _ -> None) }
      | Ok _ -> None)

let layout21_from_exe facts winget exe_path =
  match facts.if21_canonicalize exe_path with
  | None -> None
  | Some canonical_exe ->
      (match path21_parent canonical_exe with
       | None -> None
       | Some exe_dir ->
           let winget =
             match winget with
             | Some _ as given -> given
             | None ->
                 if facts.if21_is_windows then
                   match
                     facts.if21_read_file
                       (path21_join exe_dir
                          install21_package_metadata_filename)
                   with
                   | Some contents ->
                       winget_metadata21_of_contents contents
                   | None -> None
                 else None
           in
           let winget_layout =
             if facts.if21_is_windows then
               match winget with
               | Some wm
                 when wm.wm21_layout_version = Some 1
                      && wm.wm21_entrypoint
                         = path21_file_name canonical_exe ->
                   let existing name =
                     let p = path21_join exe_dir name in
                     if facts.if21_is_dir p then Some p else None
                   in
                   Some
                     { pl21_package_dir = exe_dir;
                       pl21_bin_dir = exe_dir;
                       pl21_resources_dir =
                         existing install21_resources_dirname;
                       pl21_path_dir =
                         existing install21_path_dirname }
               | _ -> None
             else None
           in
           (match winget_layout with
            | Some _ as layout -> layout
            | None ->
                (match path21_file_name exe_dir with
                 | Some name when name = install21_bin_dirname ->
                     layout21_from_package_bin_dir facts exe_dir
                 | Some name when name = install21_resources_dirname ->
                     (match path21_parent exe_dir with
                      | Some package_dir ->
                          layout21_from_package_bin_dir facts
                            (path21_join package_dir
                               install21_bin_dirname)
                      | None -> None)
                 | Some "MacOS" ->
                     (match path21_parent exe_dir with
                      | Some contents ->
                          (match path21_parent contents with
                           | Some bundle
                             when path21_file_name contents
                                  = Some "Contents"
                                  && path21_file_name bundle
                                     = Some "CodexCLI.app" ->
                               (match path21_parent bundle with
                                | Some outer ->
                                    layout21_from_package_bin_dir
                                      facts
                                      (path21_join outer
                                         install21_bin_dirname)
                                | None -> None)
                           | _ -> None)
                      | None -> None)
                 | _ -> None)))

let standalone21_method facts exe_path codex_home layout =
  match codex_home with
  | None -> None
  | Some home ->
      (match facts.if21_canonicalize home with
       | None -> None
       | Some canonical_home ->
           let release_dir =
             match layout with
             | Some l -> Some l.pl21_package_dir
             | None ->
                 (match facts.if21_canonicalize exe_path with
                  | Some canonical -> path21_parent canonical
                  | None -> None)
           in
           (match release_dir with
            | None -> None
            | Some release_dir ->
                let releases_root =
                  path21_join
                    (path21_join
                       (path21_join canonical_home "packages")
                       install21_standalone_packages_dirname)
                    install21_releases_dirname
                in
                if not (path21_starts_with release_dir releases_root)
                then None
                else
                  let resources =
                    path21_join release_dir
                      install21_resources_dirname
                  in
                  Some
                    (Method_standalone21
                       { m21_release_dir = release_dir;
                         m21_resources_dir =
                           (if facts.if21_is_dir resources
                            then Some resources else None);
                         m21_platform =
                           (if facts.if21_is_windows
                            then Standalone_windows21
                            else Standalone_unix21) })))

let install21_method_from_exe facts exe_path codex_home layout =
  match standalone21_method facts exe_path codex_home layout with
  | Some method_ -> method_
  | None ->
      if facts.if21_is_macos
         && (path21_starts_with exe_path "/opt/homebrew"
             || path21_starts_with exe_path "/usr/local")
      then Method_brew21
      else Method_other21

(* current(): env override precedence, presence only
   (var_os is_some, empty counts). *)
let install21_env_override present =
  if present "CODEX_MANAGED_BY_VITE_PLUS" then Some Method_vite_plus21
  else if present "CODEX_MANAGED_BY_PNPM" then Some Method_pnpm21
  else if present "CODEX_MANAGED_BY_NPM" then Some Method_npm21
  else if present "CODEX_MANAGED_BY_BUN" then Some Method_bun21
  else None

let install21_from_exe facts winget current_exe method_override
    codex_home =
  let layout =
    match current_exe with
    | Some exe -> layout21_from_exe facts winget exe
    | None -> None
  in
  let method_ =
    match method_override with
    | Some m -> m
    | None ->
        (match current_exe with
         | Some exe ->
             install21_method_from_exe facts exe codex_home layout
         | None -> Method_other21)
  in
  { ic21_method = method_;
    ic21_package_layout = layout;
    ic21_executable_stamp =
      (match current_exe with
       | Some exe -> facts.if21_stamp exe
       | None -> None) }

let install21_matches_stamp facts ctx path =
  match ctx.ic21_executable_stamp, facts.if21_stamp path with
  | Some a, Some b -> Some (a = b)
  | _ -> None

let install21_bundled_resource facts ctx file_name =
  let from_dir = function
    | Some dir ->
        let resource = path21_join dir file_name in
        if facts.if21_is_file resource then Some resource else None
    | None -> None
  in
  match ctx.ic21_package_layout with
  | Some layout ->
      (match from_dir layout.pl21_resources_dir with
       | Some _ as r -> r
       | None ->
           (match ctx.ic21_method with
            | Method_standalone21 { m21_resources_dir; _ } ->
                from_dir m21_resources_dir
            | _ -> None))
  | None ->
      (match ctx.ic21_method with
       | Method_standalone21 { m21_resources_dir; _ } ->
           from_dir m21_resources_dir
       | _ -> None)

let install21_rg_command facts ctx =
  let rg = install21_default_rg_command facts.if21_is_windows in
  let from_dir = function
    | Some dir ->
        let bundled = path21_join dir rg in
        if facts.if21_is_file bundled then Some bundled else None
    | None -> None
  in
  match
    (match ctx.ic21_package_layout with
     | Some layout -> from_dir layout.pl21_path_dir
     | None -> None)
  with
  | Some bundled -> bundled
  | None ->
      (match ctx.ic21_method with
       | Method_standalone21 { m21_resources_dir; _ } ->
           (match from_dir m21_resources_dir with
            | Some bundled -> bundled
            | None -> rg)
       | _ -> rg)

let install21_code_mode_host_program facts ctx current_exe =
  let name = install21_code_mode_host_name facts.if21_is_windows in
  match install21_bundled_resource facts ctx name with
  | Some resource -> resource
  | None ->
      let executable_dir =
        match ctx.ic21_package_layout with
        | Some layout -> Some layout.pl21_bin_dir
        | None ->
            (match ctx.ic21_method with
             | Method_standalone21 { m21_release_dir; _ } ->
                 Some m21_release_dir
             | _ ->
                 (match current_exe with
                  | Some exe ->
                      (match path21_parent exe with
                       | Some parent -> facts.if21_canonicalize parent
                       | None -> None)
                  | None -> None))
      in
      (match executable_dir with
       | Some dir ->
           let executable = path21_join dir name in
           if facts.if21_is_file executable then executable
           else
             (match current_exe with
              | Some exe ->
                  (match path21_parent exe with
                   | Some parent -> path21_join parent name
                   | None -> name)
              | None -> name)
       | None ->
           (match current_exe with
            | Some exe ->
                (match path21_parent exe with
                 | Some parent -> path21_join parent name
                 | None -> name)
            | None -> name))

(* package_manifest: read + serde_json parse of
   {version: semver}; any failure is None.  Version
   validation is the semver core shape (three numeric
   components, optional prerelease/build). *)
let semver21_valid v =
  let is_digit c = c >= '0' && c <= '9' in
  let is_ident_char c =
    is_digit c || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || c = '-'
  in
  let numeric_no_leading_zero part =
    part <> "" && String.for_all is_digit part
    && (part = "0" || part.[0] <> '0')
  in
  (* split build metadata at the first '+' *)
  let core_pre, build =
    match String.index_opt v '+' with
    | Some i ->
        ( String.sub v 0 i,
          Some (String.sub v (i + 1) (String.length v - i - 1)) )
    | None -> (v, None)
  in
  (* split prerelease at the first '-' of the remainder *)
  let core, prerelease =
    match String.index_opt core_pre '-' with
    | Some i ->
        ( String.sub core_pre 0 i,
          Some
            (String.sub core_pre (i + 1)
               (String.length core_pre - i - 1)) )
    | None -> (core_pre, None)
  in
  let core_ok =
    match String.split_on_char '.' core with
    | [ a; b; c ] ->
        List.for_all numeric_no_leading_zero [ a; b; c ]
    | _ -> false
  in
  let prerelease_ok =
    match prerelease with
    | None -> true
    | Some text ->
        text <> ""
        && List.for_all
             (fun part ->
               part <> "" && String.for_all is_ident_char part
               && (not (String.for_all is_digit part)
                   || numeric_no_leading_zero part))
             (String.split_on_char '.' text)
  in
  let build_ok =
    match build with
    | None -> true
    | Some text ->
        text <> ""
        && List.for_all
             (fun part ->
               part <> "" && String.for_all is_ident_char part)
             (String.split_on_char '.' text)
  in
  core_ok && prerelease_ok && build_ok

(* package_manifest: read_to_string + serde derive decode
   of {version: semver}; any failure is None.  Duplicate
   version fields are a derive error, duplicate unknown
   fields are ignored, unknown fields are skipped after
   strict JSON validation of the whole document. *)
let install21_package_manifest facts ctx =
  match ctx.ic21_package_layout with
  | None -> None
  | Some layout -> (
      match
        facts.if21_read_file
          (path21_join layout.pl21_package_dir
             install21_package_metadata_filename)
      with
      | None -> None
      | Some contents -> (
          if not (SerdeScan.utf8_valid contents) then None
          else
            match
              SerdeScan.serde_json_scan_v2 ~mode:SerdeScan.From_str
                contents
            with
            | Error _ -> None
            | Ok () -> (
                match CloudJson.json_parse contents with
                | Ok (CloudJson.Json_object entries) -> (
                    let versions =
                      List.filter_map
                        (fun (k, v) ->
                          if k = "version" then Some v else None)
                        entries
                    in
                    match versions with
                    | [ CloudJson.Json_string version ]
                      when semver21_valid version ->
                        Some version
                    | _ -> None)
                | _ -> None)))

(* ---------- BLAKE3 (single chunk) ---------- *)

let blake3_iv21 =
  [| 0x6A09E667l; 0xBB67AE85l; 0x3C6EF372l; 0xA54FF53Al;
     0x510E527Fl; 0x9B05688Cl; 0x1F83D9ABl; 0x5BE0CD19l |]

let blake3_msg_perm21 = [| 2; 6; 3; 10; 7; 0; 4; 13; 1; 11; 12; 5; 9; 14; 15; 8 |]

let blake3_flag_chunk_start21 = 1l
let blake3_flag_chunk_end21 = 2l
let blake3_flag_root21 = 8l

let rotr21 x n =
  Int32.logor (Int32.shift_right_logical x n)
    (Int32.shift_left x (32 - n))

let blake3_g21 state a b c d mx my =
  state.(a) <- Int32.add (Int32.add state.(a) state.(b)) mx;
  state.(d) <- rotr21 (Int32.logxor state.(d) state.(a)) 16;
  state.(c) <- Int32.add state.(c) state.(d);
  state.(b) <- rotr21 (Int32.logxor state.(b) state.(c)) 12;
  state.(a) <- Int32.add (Int32.add state.(a) state.(b)) my;
  state.(d) <- rotr21 (Int32.logxor state.(d) state.(a)) 8;
  state.(c) <- Int32.add state.(c) state.(d);
  state.(b) <- rotr21 (Int32.logxor state.(b) state.(c)) 7

let blake3_compress21 cv block counter block_len flags =
  let state =
    Array.init 16 (fun i ->
        if i < 8 then cv.(i)
        else if i < 12 then blake3_iv21.(i - 8)
        else if i = 12 then Int32.of_int (counter land 0xffffffff)
        else if i = 13 then Int32.of_int (counter lsr 32)
        else if i = 14 then Int32.of_int block_len
        else flags)
  in
  let msg = Array.copy block in
  for round = 0 to 6 do
    blake3_g21 state 0 4 8 12 msg.(0) msg.(1);
    blake3_g21 state 1 5 9 13 msg.(2) msg.(3);
    blake3_g21 state 2 6 10 14 msg.(4) msg.(5);
    blake3_g21 state 3 7 11 15 msg.(6) msg.(7);
    blake3_g21 state 0 5 10 15 msg.(8) msg.(9);
    blake3_g21 state 1 6 11 12 msg.(10) msg.(11);
    blake3_g21 state 2 7 8 13 msg.(12) msg.(13);
    blake3_g21 state 3 4 9 14 msg.(14) msg.(15);
    if round < 6 then begin
      let permuted = Array.make 16 0l in
      Array.iteri
        (fun i src -> permuted.(i) <- msg.(src)) blake3_msg_perm21;
      Array.blit permuted 0 msg 0 16
    end
  done;
  Array.init 16 (fun i ->
      if i < 8 then Int32.logxor state.(i) state.(i + 8)
      else Int32.logxor state.(i) cv.(i - 8))

let words21_of_block s offset len =
  Array.init 16 (fun i ->
      let byte j =
        let pos = offset + (i * 4) + j in
        if pos < offset + len then Char.code s.[pos] else 0
      in
      Int32.logor (Int32.of_int (byte 0))
        (Int32.logor (Int32.shift_left (Int32.of_int (byte 1)) 8)
           (Int32.logor (Int32.shift_left (Int32.of_int (byte 2)) 16)
              (Int32.shift_left (Int32.of_int (byte 3)) 24))))

(* Hash of at most one 1024-byte chunk, root XOF
   output of [out_len] bytes (the model-facing-id
   crate only ever hashes short inputs). *)
let blake3_21_xof input out_len =
  let len = String.length input in
  if len > 1024 then invalid_arg "blake3_21_xof: multi-chunk";
  let blocks = max 1 ((len + 63) / 64) in
  let cv = ref (Array.copy blake3_iv21) in
  let out = Buffer.create out_len in
  let rec chunk block_index =
    let offset = block_index * 64 in
    let block_len = min 64 (len - offset) in
    let block_len = if len = 0 then 0 else block_len in
    let is_last = block_index = blocks - 1 in
    let flags =
      Int32.logor
        (if block_index = 0 then blake3_flag_chunk_start21 else 0l)
        (if is_last then
           Int32.logor blake3_flag_chunk_end21 blake3_flag_root21
         else 0l)
    in
    if not is_last then begin
      let words = blake3_compress21 !cv
          (words21_of_block input offset block_len) 0 block_len flags in
      cv := Array.sub words 0 8;
      chunk (block_index + 1)
    end else begin
      (* root output blocks: counter increments per
         64-byte XOF block *)
      let rec emit counter remaining =
        if remaining > 0 then begin
          let words =
            blake3_compress21 !cv
              (words21_of_block input offset block_len)
              counter block_len flags
          in
          let take = min 64 remaining in
          for i = 0 to take - 1 do
            let word = words.(i / 4) in
            let byte =
              Int32.to_int
                (Int32.logand
                   (Int32.shift_right_logical word ((i mod 4) * 8))
                   0xffl)
            in
            Buffer.add_char out (Char.chr byte)
          done;
          emit (counter + 1) (remaining - take)
        end
      in
      emit 0 out_len
    end
  in
  chunk 0;
  Buffer.contents out

let blake3_21_hash input = blake3_21_xof input 32

(* ---------- model-facing id ---------- *)

let model_id21_version = 1
let model_id21_group_size = 1000L

(* u64 decimal rendering: values at/above 2^63 (the final
   pool) must not render through the signed spelling. *)
let unsigned_decimal21 value =
  if value = 0L then "0"
  else
    let buf = Buffer.create 20 in
    let rec go v =
      if v <> 0L then begin
        go (Int64.unsigned_div v 10L);
        Buffer.add_char buf
          (Char.chr
             (Char.code '0'
              + Int64.to_int (Int64.unsigned_rem v 10L)))
      end
    in
    go value;
    Buffer.contents buf

let padded_digits21 value =
  let digits = unsigned_decimal21 value in
  let width =
    ((String.length digits + 2) / 3) * 3
  in
  String.make (width - String.length digits) '0' ^ digits

type model_facing_id21 = {
  mf21_salt : string;
  mf21_ordinal : int64;
  mf21_value : int64;
}

let model_facing_id21_display id =
  id.mf21_salt ^ padded_digits21 id.mf21_value

type generator_state21 = {
  gs21_version : int;
  gs21_seed : int64;
  gs21_salt : string;
  gs21_next_ordinal : int64;
}

type restore_error21 =
  | Unsupported_version21 of int
  | Invalid_salt21

let restore_error21_display = function
  | Unsupported_version21 v ->
      Printf.sprintf
        "unsupported model-facing ID generator version %d" v
  | Invalid_salt21 -> "a model ID salt must be nonempty"

let generator21_new seed salt =
  if salt = "" then
    invalid_arg "a model ID salt must be nonempty";
  let material =
    let buf = Buffer.create (8 + String.length salt) in
    for i = 0 to 7 do
      Buffer.add_char buf
        (Char.chr
           (Int64.to_int
              (Int64.logand
                 (Int64.shift_right_logical seed (i * 8)) 0xffL)))
    done;
    Buffer.add_string buf salt;
    Buffer.contents buf
  in
  let derived_bytes = blake3_21_xof material 8 in
  let derived =
    let acc = ref 0L in
    for i = 7 downto 0 do
      acc :=
        Int64.logor (Int64.shift_left !acc 8)
          (Int64.of_int (Char.code derived_bytes.[i]))
    done;
    !acc
  in
  { gs21_version = model_id21_version; gs21_seed = derived;
    gs21_salt = salt; gs21_next_ordinal = 0L }

let generator21_starting_at seed salt next_ordinal =
  { (generator21_new seed salt) with
    gs21_next_ordinal = next_ordinal }

let generator21_restore state =
  if state.gs21_version <> model_id21_version then
    Error (Unsupported_version21 state.gs21_version)
  else if state.gs21_salt = "" then Error Invalid_salt21
  else Ok state

(* Feistel permutation over the pool, cycle-walking *)
let permute21 seed pool_start pool_end ordinal =
  (* u64 arithmetic throughout: the final pool ends at
     u64::MAX and its size exceeds i64::MAX. *)
  let size = Int64.sub (Int64.succ pool_end) pool_start in
  let bits =
    if size = 1L then 0
    else
      let rec leading_zeros v n =
        if Int64.logand v Int64.min_int <> 0L then n
        else leading_zeros (Int64.shift_left v 1) (n + 1)
      in
      64 - leading_zeros (Int64.pred size) 0
  in
  let half_bits = (bits + 1) / 2 in
  let half_mask =
    if half_bits >= 64 then -1L
    else Int64.sub (Int64.shift_left 1L half_bits) 1L
  in
  let input_len = 17 + ((half_bits + 7) / 8) in
  let input = Bytes.make 25 '\000' in
  let put_le offset value count =
    for i = 0 to count - 1 do
      Bytes.set input (offset + i)
        (Char.chr
           (Int64.to_int
              (Int64.logand
                 (Int64.shift_right_logical value (i * 8)) 0xffL)))
    done
  in
  put_le 0 seed 8;
  put_le 8 (Int64.unsigned_div pool_start model_id21_group_size) 8;
  let rec walk slot =
    let left = ref (Int64.shift_right_logical slot half_bits) in
    let right = ref (Int64.logand slot half_mask) in
    for round = 0 to 3 do
      Bytes.set input 16 (Char.chr round);
      put_le 17 !right 8;
      let hash =
        blake3_21_hash (Bytes.sub_string input 0 input_len)
      in
      let f =
        let acc = ref 0L in
        for i = 7 downto 0 do
          acc :=
            Int64.logor (Int64.shift_left !acc 8)
              (Int64.of_int (Char.code hash.[i]))
        done;
        Int64.logand !acc half_mask
      in
      let new_left = !right in
      let new_right = Int64.logxor !left f in
      left := new_left;
      right := new_right
    done;
    let slot =
      Int64.logor (Int64.shift_left !left half_bits) !right
    in
    if Int64.unsigned_compare slot size < 0 then
      Int64.add pool_start slot
    else walk slot
  in
  walk (Int64.sub ordinal pool_start)

(* fetch_next: pool walk, wrapping ordinal *)
let generator21_fetch_next state =
  let ordinal = state.gs21_next_ordinal in
  (* Pools are 0..=999, 1000..=999999, 1000000..=...: each
     pool start is the previous start times the group size,
     and the final pool ends at u64::MAX (checked multiply
     overflow).  Ordinals are u64, so comparisons are
     unsigned and u64::MAX belongs to the final pool. *)
  let rec pool start =
    let end_ =
      if start = 0L then 999L
      else if
        Int64.unsigned_compare start
          (Int64.unsigned_div (-1L) model_id21_group_size)
        > 0
      then -1L
      else Int64.pred (Int64.mul start model_id21_group_size)
    in
    if Int64.unsigned_compare ordinal end_ <= 0 then (start, end_)
    else pool (Int64.succ end_)
  in
  let pool_start, pool_end = pool 0L in
  let value = permute21 state.gs21_seed pool_start pool_end ordinal in
  let id =
    { mf21_salt = state.gs21_salt; mf21_ordinal = ordinal;
      mf21_value = value }
  in
  (id, { state with gs21_next_ordinal = Int64.succ ordinal })

let generator21_id_at state ordinal =
  match generator21_restore { state with gs21_next_ordinal = ordinal } with
  | Error e -> Error e
  | Ok restored -> Ok (fst (generator21_fetch_next restored))

(* environment-id pair *)
let model_environment_id21_prefix = "env"

let model_environment_id21_display value =
  model_environment_id21_prefix ^ padded_digits21 value

let model_environment_id21_parse value =
  let invalid =
    "expected a model environment name such as env731"
  in
  if String.length value < 3 then Error invalid
  else
    let digits = String.sub value 3 (String.length value - 3) in
    match Int64.of_string_opt digits with
    | None -> Error invalid
    | Some id ->
        if String.lowercase_ascii value
           = String.lowercase_ascii
               (model_environment_id21_display id)
        then Ok id
        else Error invalid

type environment_id_pair21 = {
  eip21_registered : string;
  eip21_model : int64;
}

let environment_id_pair21_from_parts registered model =
  { eip21_registered = registered; eip21_model = model }

(* ModelIdMap: namespace = salt, keys in allocation
   order; key encoding is the caller's sorted JSON. *)
type model_id_map21 = {
  mim21_initial : generator_state21;
  mim21_keys : string list;
}

let model_id_map21_new seed kind =
  { mim21_initial = generator21_new seed kind; mim21_keys = [] }

let model_id_map21_lookup map key =
  let rec position i = function
    | [] -> None
    | k :: rest -> if k = key then Some i else position (i + 1) rest
  in
  match position 0 map.mim21_keys with
  | None -> Ok None
  | Some ordinal ->
      (match generator21_id_at map.mim21_initial (Int64.of_int ordinal) with
       | Ok id -> Ok (Some id)
       | Error e -> Error e)

let model_id21_lookup maps kind key =
  match
    List.find_opt (fun m -> m.mim21_initial.gs21_salt = kind) maps
  with
  | None -> Ok None
  | Some map -> model_id_map21_lookup map key

let model_id21_get_or_assign maps kind key seed =
  let maps, index =
    let rec find i = function
      | [] -> None
      | m :: rest ->
          if m.mim21_initial.gs21_salt = kind then Some i
          else find (i + 1) rest
    in
    match find 0 maps with
    | Some i -> (maps, i)
    | None ->
        (maps @ [ model_id_map21_new (seed ()) kind ],
         List.length maps)
  in
  let map = List.nth maps index in
  match model_id_map21_lookup map key with
  | Error e -> Error e
  | Ok (Some id) -> Ok (maps, id)
  | Ok None ->
      (match
         generator21_id_at map.mim21_initial
           (Int64.of_int (List.length map.mim21_keys))
       with
       | Error e -> Error e
       | Ok id ->
           let map' =
             { map with mim21_keys = map.mim21_keys @ [ key ] }
           in
           let maps' =
             List.mapi (fun i m -> if i = index then map' else m) maps
           in
           Ok (maps', id))

let precision21_remaining_long_tail =
  [ "install-context Windows path separators + \
     canonicalize spelling (platform capture pending)";
    "semver prerelease/build validation detail in \
     package_manifest (core shape here)";
    "BLAKE3 multi-chunk inputs (not reachable from \
     model-facing-id; single-chunk本体 here)";
    "feature_configs TOML value decode per field type \
     (census + table checks here, decode in types)" ]
