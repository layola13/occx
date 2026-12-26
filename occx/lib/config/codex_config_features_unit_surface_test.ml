(* Upstream unit-test assertion-semantics pins for the
   features crate (features/src/tests.rs, 53 fns), a
   config-adjacent crate not in the 640-case registry
   scope (config + cloud-config + model-provider-info).
   Each upstream fn is registered once below; the check
   pins the same input -> output/state/error semantics
   through production paths only: ConfigToml decode of
   the [features] table (Codex_config_toml_types), the
   FeaturesToml value -> entries extraction and the
   Features resolution state (Codex_config_features_
   registry).  Negative probes ride inside the checks
   (suppressed warning, ill-typed positional forms,
   out-of-range limits) so they stay resident. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module F = Codex_config.Codex_config_features_registry

let results : (string, bool) Hashtbl.t = Hashtbl.create 64

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let facts = F.build_facts21_default
let defaults () = F.features21_with_defaults facts
let enabled st id = F.features21_enabled st id

(* A FeaturesToml source is the contents of the
   [features] table upstream; embed it in a config
   document so the production ConfigToml decode is the
   gate, section headers becoming [features.<section>]. *)
let features_doc src =
  let lines = String.split_on_char '\n' src in
  let rewrite line =
    let trimmed = String.trim line in
    if String.length trimmed > 0 && trimmed.[0] = '[' then
      "[features." ^ String.sub trimmed 1 (String.length trimmed - 1)
    else line
  in
  let first =
    List.find_opt (fun line -> String.trim line <> "") lines
  in
  let header =
    match first with
    | Some line when String.trim line <> "" && (String.trim line).[0] = '['
      -> ""
    | _ -> "[features]\n"
  in
  header ^ String.concat "\n" (List.map rewrite lines) ^ "\n"

let parse_doc src =
  match T.parse (features_doc src) with
  | Ok value -> value
  | Error e -> failwith e.message

let decode_features_src src =
  match T.parse (features_doc src) with
  | Error e -> Error e.message
  | Ok value -> (
      match Ty.decode value with
      | Ok cfg -> Ok cfg
      | Error e -> Error (String.concat "." e.Ty.path ^ ": " ^ e.Ty.message))

let features_ok src = Result.is_ok (decode_features_src src)
let features_err src = Result.is_error (decode_features_src src)

let features_toml src =
  match decode_features_src src with
  | Ok cfg -> F.features_toml21_of_value (T.Table cfg.Ty.features)
  | Error e -> failwith e

let entries_of src =
  F.features_toml21_entries (features_toml src)

let state_of src = F.features21_apply_toml (defaults ()) (features_toml src)

let from_sources base profile overrides =
  let source src =
    { F.feature_config_source21_empty with
      F.fcs21_features = Some (features_toml src) }
  in
  F.features21_from_sources facts (source base) (source profile) overrides

let no_overrides = { F.fo21_web_search_request = None }

let from_map entries =
  let toml =
    { F.features_toml21_empty with F.ft21_entries = entries }
  in
  F.features21_from_sources facts
    { F.feature_config_source21_empty with F.fcs21_features = Some toml }
    F.feature_config_source21_empty no_overrides

let same_as_defaults st = st = defaults ()

let legacy_aliases st =
  List.map (fun u -> u.F.lu21_alias) st.F.f21_legacy_usages

let raw_path path src = T.get_path path (parse_doc src)

let () =
  check "guardian_transcript_mode_rejects_invalid_values"
    (features_err "[guardianv2]\ntranscript_mode = 'xml'"
     && features_err "[guardianv2]\ntranscript_mode = true"
     (* negative-probe complement: both spellings decode *)
     && features_ok "[guardianv2]\ntranscript_mode = 'line'"
     && features_ok "[guardianv2]\ntranscript_mode = 'json'");

  check "sleep_tool_config_rejects_unknown_mode"
    (features_err "[sleep_tool]\nmode = 'off'"
     && features_ok "[sleep_tool]\nmode = 'model_driven'"
     && features_ok "[sleep_tool]\nmode = 'always_on'");

  check "runtime_auth_config_accepts_modes_without_implicitly_enabling_the_feature"
    (List.for_all
       (fun mode ->
         let st =
           state_of
             (Printf.sprintf "[runtime_agent_instances]\nmode = '%s'" mode)
         in
         (not (enabled st "RuntimeAgentInstances"))
         && F.runtime_auth_mode21_of_string mode <> None
         &&
         let st =
           F.features21_apply_toml st
             (features_toml
                (Printf.sprintf
                   "[runtime_agent_instances]\nenabled = true\nmode = '%s'"
                   mode))
         in
         enabled st "RuntimeAgentInstances")
       [ "dual_header"; "assertion_only" ]
     && features_err "[runtime_agent_instances]\nmode = 'credential_only'");

  check "under_development_features_are_disabled_by_default"
    (List.for_all
       (fun spec ->
         spec.F.fs21_stage <> F.Under_development21
         || spec.F.fs21_id = "InstantInterrupt"
         || not (F.default21_resolve facts spec.F.fs21_default))
       F.features21_registry);

  check "tool_registry_config_is_not_a_feature_toggle"
    (let src =
       "[tool_registry]\nerror_on_tool_collisions = true\n\
        turn_metadata_includes_tool_info = true\n"
     in
     features_ok src
     && raw_path [ "features"; "tool_registry"; "error_on_tool_collisions" ]
          src
        = Some (T.Boolean true)
     && raw_path
          [ "features"; "tool_registry"; "turn_metadata_includes_tool_info" ]
          src
        = Some (T.Boolean true)
     && entries_of src = []
     && F.is_known21_feature_key "tool_registry"
     && F.feature21_for_key "tool_registry" = None
     (* positional seq form decodes, over-long does not *)
     && features_ok "tool_registry = [true, true]"
     && features_err "tool_registry = [true, true, true]");

  check "executor_capability_discovery_is_an_opt_in_map_feature"
    (let st = defaults () in
     (not (enabled st "ExecutorCapabilityDiscovery"))
     &&
     let st =
       F.features21_apply_map st [ ("executor_capability_discovery", true) ]
     in
     enabled st "ExecutorCapabilityDiscovery");

  check "executor_plugin_reconciliation_is_an_independent_opt_in"
    (let st = defaults () in
     (not (enabled st "ExecutorPluginReconciliation"))
     &&
     let st = state_of "executor_plugin_reconciliation = true" in
     enabled st "ExecutorPluginReconciliation"
     && not (enabled st "ExecutorCapabilityDiscoveryV2"));

  check "cwd_relative_turn_diffs_is_an_opt_in_map_feature"
    (let st = defaults () in
     (not (enabled st "CwdRelativeTurnDiffs"))
     &&
     let st =
       F.features21_apply_map st [ ("cwd_relative_turn_diffs", true) ]
     in
     enabled st "CwdRelativeTurnDiffs"
     &&
     let st =
       F.features21_apply_map st [ ("cwd_relative_turn_diffs", false) ]
     in
     not (enabled st "CwdRelativeTurnDiffs"));

  check "codex_apps_mcp_protocol_can_be_enabled_independently_of_generic_mcp"
    (let st =
       from_map
         [ (F.feature21_key "CodexAppsMcp20260728", true);
           (F.feature21_key "Mcp20260728", false) ]
     in
     (enabled st "CodexAppsMcp20260728", enabled st "Mcp20260728")
     = (true, false));

  check "default_enabled_features_have_shipped"
    (List.for_all
       (fun spec ->
         (not (F.default21_resolve facts spec.F.fs21_default))
         || spec.F.fs21_id = "InstantInterrupt"
         ||
         match spec.F.fs21_stage with
         | F.Stable21 | F.Deprecated21 | F.Removed21 -> true
         | F.Under_development21 | F.Experimental21 _ -> false)
       F.features21_registry);

  check "removed_apps_mcp_path_override_shapes_are_ignored"
    (entries_of "apps_mcp_path_override = true" = []
     && entries_of
          "[apps_mcp_path_override]\nenabled = true\npath = \"/custom/mcp\"\n"
        = []
     (* negative probe: ill-typed shapes still fail decode *)
     && features_err "apps_mcp_path_override = 'yes'"
     && features_err "[apps_mcp_path_override]\npath = true");

  check "code_mode_only_requires_code_mode"
    (let st =
       F.features21_normalize_dependencies
         (F.features21_enable (defaults ()) "CodeModeOnly")
     in
     enabled st "CodeModeOnly" && enabled st "CodeMode");

  check "code_mode_host_feature_config_preserves_boolean_toggle"
    ((features_toml "code_mode_host = false").F.ft21_code_mode_host
     = Some false
     && entries_of "code_mode_host = false"
        = [ ("code_mode_host", false) ]);

  check "guardian_v2_feature_config_preserves_boolean_toggle"
    ((features_toml "guardianv2 = true").F.ft21_guardianv2 = Some true
     && entries_of "guardianv2 = true" = [ ("guardianv2", true) ]);

  check "guardian_v3_feature_config_resolves_base_and_profile_toggles"
    (List.for_all
       (fun (base, profile, expected) ->
         enabled (from_sources base profile no_overrides) "GuardianV3"
         = expected)
       [ ("guardianv3 = true", "", true);
         ("guardianv3 = false", "", false);
         ("guardianv3 = [512, true, true, false, {}, {}, 1]", "", true);
         ("[guardianv3]", "", false);
         ("[guardianv3]\nenabled = true", "", true);
         ("[guardianv3]\nenabled = false", "", false);
         ( "[guardianv3]\nenabled = true",
           "[guardianv3]\nenabled = false", false );
         ( "[guardianv3]\nenabled = false",
           "[guardianv3]\nenabled = true", true );
         ("[guardianv3]\nenabled = true", "[guardianv3]", true) ]
     (* negative probes: positional form is positional --
        ill-typed / over-long seqs do not decode *)
     && features_err "guardianv3 = [512, true, 'yes']"
     && features_err
          "guardianv3 = [512, true, true, false, {}, {}, 1, {}, true]"
     (* guardian custom bounds run on the positional
        form too: a split summing to 99 is rejected *)
     && features_err
          "guardianv3 = [512, true, true, false, {}, {}, 1, \
           { dedicated_turn = 90, persistent = 9 }]");

  check "guardian_v3_shadow_does_not_enable_live_review"
    (entries_of "[guardianv3]\nshadow_enabled = true"
     = [ ("guardianv3.shadow_enabled", true) ]);

  check "guardian_v3_prompt_settings_do_not_implicitly_enable_the_feature"
    (let src =
       "[guardianv3]\nmessage_board_in_memory = true\n\
        shadow_board_limit_mib = 32\n\
        shadow_variant_split = { dedicated_turn = 90, persistent = 10 }\n\
        [guardianv3.housekeeper]\n\
        routing_instructions = \"Group related deployment evidence.\"\n\
        batch_limit = { mode = \"tokens\", limit = 50000 }\n\
        batch_timeout_ms = 15000\n\
        [guardianv3.reviewer]\n\
        retrieval_instructions = \"Search before assessing deployments.\"\n"
     in
     features_ok src
     && entries_of src = []
     && (features_toml src).F.ft21_guardianv3 = None
     && raw_path [ "features"; "guardianv3"; "shadow_board_limit_mib" ] src
        = Some (T.Integer 32L)
     && raw_path
          [ "features"; "guardianv3"; "shadow_variant_split"; "dedicated_turn" ]
          src
        = Some (T.Integer 90L)
     && raw_path
          [ "features"; "guardianv3"; "housekeeper"; "batch_limit"; "limit" ]
          src
        = Some (T.Integer 50000L)
     && raw_path
          [ "features"; "guardianv3"; "reviewer"; "retrieval_instructions" ]
          src
        = Some (T.String "Search before assessing deployments."));

  check "guardian_v3_shadow_split_requires_two_percentages_totaling_100"
    (List.for_all
       (fun split ->
         features_err
           (Printf.sprintf "[guardianv3]\nshadow_variant_split = { %s }"
              split))
       [ "persistent = 100";
         "dedicated_turn = 90, persistent = 9";
         "dedicated_turn = 1, persistent = 100";
         "dedicated_turn = 255, persistent = 101" ]
     && features_ok
          "[guardianv3]\nshadow_variant_split = \
           { dedicated_turn = 100, persistent = 0 }");

  check "guardian_v3_rejects_zero_limits"
    (features_err
       "[guardianv3.housekeeper]\nbatch_limit = { mode = 'tokens', limit = 0 }"
     && features_err "[guardianv3]\nshadow_board_limit_mib = 0"
     && features_err "[guardianv3.housekeeper]\nbatch_timeout_ms = 0");

  check "guardian_thread_context_is_ignored_with_a_migration_notice"
    (let enabled_context = "[guardianv2]\nthread_context = true" in
     let disabled_context = "[guardianv2]\nthread_context = false" in
     List.for_all
       (fun (base, profile, deprecated) ->
         legacy_aliases (from_sources base profile no_overrides)
         = if deprecated then [ "features.guardianv2.thread_context" ]
           else [])
       [ ("", "", false);
         ("guardianv2 = false", "", false);
         (disabled_context, "", true);
         (enabled_context, "", true);
         (enabled_context, disabled_context, true);
         (disabled_context, enabled_context, true);
         ("[guardianv2]\nenabled = false\nthread_context = true", "", true) ]);

  check "guardian_v2_feature_config_deserializes_classifier_and_transcript_settings"
    (let src =
       "[guardianv2]\nenabled = true\nfree_guardian = true\n\
        persist_scores = true\n\
        classifier_instructions = \"Review this action\"\n\
        review_threshold = 0.65\nmax_tool_call_lag = 2\n\
        async_classifier_conversation_token_limit = 120000\n\
        reasoning_effort = \"minimal\"\nmax_action_tokens = 512\n\
        max_classifier_instruction_tokens = 256\n\
        reuse_parent_compaction = false\nmax_parent_compaction_tokens = 384\n\
        [guardianv2.review_scope]\ncomputer_use_only = true\n\
        sandboxed_exec_commands = true\n\
        [guardianv2.transcript]\nsources = [\"tool_outputs\", \"reasoning\"]\n\
        include_images = true\nmax_message_entry_tokens = 128\n\
        max_tool_entry_tokens = 128\nmax_message_transcript_tokens = 512\n\
        max_tool_transcript_tokens = 256\nmax_recent_non_user_entries = 12\n"
     in
     features_ok src
     && (features_toml src).F.ft21_guardianv2 = Some true
     && entries_of src = [ ("guardianv2", true) ]
     && raw_path [ "features"; "guardianv2"; "review_threshold" ] src
        = Some (T.Float 0.65)
     && raw_path [ "features"; "guardianv2"; "reasoning_effort" ] src
        = Some (T.String "minimal")
     && raw_path [ "features"; "guardianv2"; "transcript"; "sources" ] src
        = Some (T.Array [ T.String "tool_outputs"; T.String "reasoning" ])
     && raw_path
          [ "features"; "guardianv2"; "review_scope"; "computer_use_only" ]
          src
        = Some (T.Boolean true));

  check "guardian_v2_feature_config_rejects_invalid_settings"
    (List.for_all
       (fun setting ->
         List.for_all
           (fun value ->
             features_err
               (Printf.sprintf "[guardianv2]\n%s = %d" setting value))
           [ 99; 100_001 ])
       [ "max_action_tokens";
         "max_classifier_instruction_tokens";
         "max_parent_compaction_tokens";
         "transcript.max_message_entry_tokens";
         "transcript.max_tool_entry_tokens";
         "transcript.max_message_transcript_tokens";
         "transcript.max_tool_transcript_tokens" ]
     && List.for_all
          (fun settings ->
            features_err ("[guardianv2]\n" ^ settings))
          [ "review_threshold = -0.1";
            "review_threshold = 1.1";
            "review_threshold = nan";
            "async_classifier_conversation_token_limit = 0";
            "transcript.max_recent_non_user_entries = 0";
            "transcript.max_message_entry_tokens = 200\n\
             transcript.max_message_transcript_tokens = 100";
            "transcript.max_tool_entry_tokens = 200\n\
             transcript.max_tool_transcript_tokens = 100" ]);

  check "guardian_v2_feature_config_accepts_boundary_values"
    (List.for_all
       (fun (threshold, tokens) ->
         features_ok
           (Printf.sprintf
              "[guardianv2]\nreview_threshold = %.1f\n\
               max_action_tokens = %d\n\
               max_classifier_instruction_tokens = %d\n\
               max_parent_compaction_tokens = %d\n\
               [guardianv2.transcript]\n\
               max_message_entry_tokens = %d\n\
               max_tool_entry_tokens = %d\n\
               max_message_transcript_tokens = %d\n\
               max_tool_transcript_tokens = %d\n\
               max_recent_non_user_entries = 1"
              threshold tokens tokens tokens tokens tokens tokens tokens))
       [ (0.0, 100); (1.0, 100_000) ]
     && List.for_all
          (fun setting ->
            features_ok
              (Printf.sprintf "[guardianv2.transcript]\n%s = 100" setting))
          [ "max_message_transcript_tokens"; "max_tool_transcript_tokens" ]);

  check "code_mode_host_feature_config_deserializes_fallback_setting"
    (let src =
       "[code_mode_host]\nenabled = true\ndisable_in_process_fallback = true\n"
     in
     features_ok src
     && (features_toml src).F.ft21_code_mode_host = Some true
     && entries_of src = [ ("code_mode_host", true) ]
     && raw_path
          [ "features"; "code_mode_host"; "disable_in_process_fallback" ] src
        = Some (T.Boolean true));

  check "from_sources_ignores_removed_terminal_resize_reflow_feature_key"
    (let st = from_map [ ("terminal_resize_reflow", false) ] in
     same_as_defaults st && enabled st "TerminalResizeReflow");

  check "image_generation_extension_alias_is_supported"
    (Option.map fst (F.feature21_for_key "imagegenext")
     = Some "ImageGeneration");

  check "image_generation_toggle_controls_extension_backed_generation"
    (let st =
       F.features21_apply_map (defaults ()) [ ("image_generation", false) ]
     in
     (not (enabled st "ImageGeneration"))
     &&
     let st = F.features21_disable st "ImageGeneration" in
     let st = F.features21_apply_map st [ ("image_generation", true) ] in
     enabled st "ImageGeneration");

  check "canonical_image_generation_toggle_wins_over_extension_alias"
    (List.for_all
       (fun (canonical, alias) ->
         let st =
           F.features21_apply_map (defaults ())
             [ ("image_generation", canonical); ("imagegenext", alias) ]
         in
         enabled st "ImageGeneration" = canonical)
       [ (false, true); (true, false) ]);

  check "use_legacy_landlock_config_records_deprecation_notice"
    (let st =
       F.features21_apply_map (defaults ()) [ ("use_legacy_landlock", true) ]
     in
     match st.F.f21_legacy_usages with
     | [ usage ] ->
         usage.F.lu21_alias = "features.use_legacy_landlock"
         && usage.F.lu21_feature = "UseLegacyLandlock"
         && usage.F.lu21_summary
            = "`[features].use_legacy_landlock` is deprecated and will be \
               removed soon."
         && usage.F.lu21_details
            = Some
                "Remove this setting to stop opting into the legacy Linux \
                 sandbox behavior."
     | _ -> false);

  check "remote_control_config_is_ignored"
    (let st =
       F.features21_apply_map (defaults ()) [ ("remote_control", true) ]
     in
     not (enabled st "RemoteControl"));

  check "telepathy_is_legacy_alias_for_chronicle"
    (Option.map fst (F.feature21_for_key "chronicle") = Some "Chronicle"
     && Option.map fst (F.feature21_for_key "telepathy") = Some "Chronicle");

  check "collab_is_legacy_alias_for_multi_agent"
    (Option.map fst (F.feature21_for_key "multi_agent") = Some "Collab"
     && Option.map fst (F.feature21_for_key "collab") = Some "Collab");

  check "codex_hooks_is_legacy_alias_for_hooks"
    (Option.map fst (F.feature21_for_key "hooks") = Some "CodexHooks"
     && Option.map fst (F.feature21_for_key "codex_hooks")
        = Some "CodexHooks");

  check "apps_require_feature_flag_and_chatgpt_auth"
    (let st = defaults () in
     (not (F.features21_apps_enabled_for_auth st false))
     &&
     let st = F.features21_enable st "Apps" in
     (not (F.features21_apps_enabled_for_auth st false))
     && F.features21_apps_enabled_for_auth st true);

  check "from_sources_applies_base_profile_and_overrides"
    (let st =
       from_sources "plugins = true" "code_mode_only = true"
         { F.fo21_web_search_request = Some false }
     in
     enabled st "Plugins"
     && enabled st "CodeModeOnly"
     && enabled st "CodeMode"
     && (not (enabled st "ApplyPatchFreeform"))
     && not (enabled st "WebSearchRequest"));

  check "code_mode_host_grpc_is_recognized_and_ignored"
    (F.is_known21_feature_key "code_mode_host_grpc"
     && List.for_all
          (fun value ->
            let st =
              state_of (Printf.sprintf "code_mode_host_grpc = %b" value)
            in
            F.features21_enabled_features st
            = F.features21_enabled_features (defaults ())
            && List.map
                 (fun u -> u.F.lu21_feature)
                 st.F.f21_legacy_usages
               = [ "CodeModeHostGrpc" ])
          [ false; true ]);

  check "from_sources_ignores_removed_image_detail_original_feature_key"
    (same_as_defaults (from_map [ ("image_detail_original", true) ]));

  check "from_sources_ignores_removed_resize_all_images_feature_key"
    (same_as_defaults (from_map [ ("resize_all_images", false) ]));

  check "from_sources_ignores_removed_item_ids_feature_key"
    (let st = from_map [ ("item_ids", false) ] in
     same_as_defaults st && enabled st "ItemIds");

  check "from_sources_ignores_removed_undo_feature_key"
    (same_as_defaults (from_map [ ("undo", true) ]));

  check "from_sources_ignores_removed_js_repl_feature_keys"
    (same_as_defaults
       (from_map [ ("js_repl", true); ("js_repl_tools_only", true) ]));

  check "from_sources_ignores_removed_apply_patch_freeform_feature_key"
    (same_as_defaults (from_map [ ("apply_patch_freeform", true) ]));

  check "from_sources_accepts_and_ignores_removed_boolean_feature_values"
    (List.for_all
       (fun value ->
         let src =
           Printf.sprintf
             "analytics_plan_history = %b\npersonality = %b\n\
              skill_search = %b"
             value value value
         in
         same_as_defaults (from_sources src "" no_overrides)
         && same_as_defaults (from_sources "" src no_overrides))
       [ false; true ]);

  check "from_sources_ignores_removed_plugin_hooks_feature_key"
    (same_as_defaults (from_map [ ("plugin_hooks", true) ]));

  check "from_sources_ignores_removed_tool_search_always_defer_mcp_tools_feature_key"
    (same_as_defaults
       (from_map [ ("tool_search_always_defer_mcp_tools", false) ]));

  check "multi_agent_v2_feature_config_deserializes_boolean_toggle"
    (entries_of "multi_agent_v2 = true" = [ ("multi_agent_v2", true) ]
     && (features_toml "multi_agent_v2 = true").F.ft21_multi_agent_v2
        = Some true);

  check "multi_agent_v2_feature_config_deserializes_table"
    (let src =
       "[multi_agent_v2]\nenabled = true\n\
        max_concurrent_threads_per_session = 4\nmin_wait_timeout_ms = 2500\n\
        max_wait_timeout_ms = 120000\ndefault_wait_timeout_ms = 30000\n\
        usage_hint_enabled = false\n\
        usage_hint_text = \"Custom delegation guidance.\"\n\
        root_agent_usage_hint_text = \"Root guidance.\"\n\
        subagent_usage_hint_text = \"Subagent guidance.\"\n\
        subagent_developer_instructions = \"Delegate carefully.\"\n\
        preserve_fork_prefix = true\n\
        multi_agent_mode_hint_text = \"Custom mode guidance.\"\n\
        tool_namespace = \"agents\"\nhide_spawn_agent_metadata = true\n\
        expose_spawn_agent_environment_ids = true\n\
        expose_spawn_agent_model_overrides = true\n\
        expose_spawn_agent_service_tier = true\nwait_agent_enabled = false\n\
        disable_native_tools = true\ndisable_direct_message = true\n\
        message_board_in_memory = true\nnon_code_mode_only = true\n"
     in
     features_ok src
     && entries_of src = [ ("multi_agent_v2", true) ]
     && (features_toml src).F.ft21_multi_agent_v2 = Some true
     && raw_path
          [ "features"; "multi_agent_v2";
            "max_concurrent_threads_per_session" ]
          src
        = Some (T.Integer 4L)
     && raw_path [ "features"; "multi_agent_v2"; "tool_namespace" ] src
        = Some (T.String "agents")
     && raw_path [ "features"; "multi_agent_v2"; "wait_agent_enabled" ] src
        = Some (T.Boolean false)
     (* negative probe: unknown field fails the untagged arm *)
     && features_err "[multi_agent_v2]\nbogus_field = true");

  check "non_prefixed_mcp_tool_names_feature_config_deserializes_boolean_toggle"
    (entries_of "non_prefixed_mcp_tool_names = true"
     = [ ("non_prefixed_mcp_tool_names", true) ]
     && (features_toml "non_prefixed_mcp_tool_names = true")
          .F.ft21_non_prefixed_mcp_tool_names
        = Some true);

  check "non_prefixed_mcp_tool_names_feature_config_deserializes_table"
    (let src =
       "[non_prefixed_mcp_tool_names]\nenabled = true\n\
        server_names = [\"history\", \"notes\"]\n"
     in
     features_ok src
     && entries_of src = [ ("non_prefixed_mcp_tool_names", true) ]
     && (features_toml src).F.ft21_non_prefixed_mcp_tool_names = Some true
     && raw_path
          [ "features"; "non_prefixed_mcp_tool_names"; "server_names" ] src
        = Some (T.Array [ T.String "history"; T.String "notes" ]));

  check "unstable_warning_event_only_mentions_enabled_under_development_features"
    (let configured =
       [ ("apply_patch_streaming_events", T.Boolean true);
         ("fast_mode", T.Boolean true);
         ("unknown", T.Boolean true) ]
     in
     let st =
       F.features21_enable (defaults ()) "ApplyPatchStreamingEvents"
     in
     (match
        F.features21_unstable_warning_message (Some configured) false st
          "/tmp/config.toml"
      with
     | Some message ->
         let contains needle =
           let rec go i =
             i + String.length needle <= String.length message
             && (String.sub message i (String.length needle) = needle
                 || go (i + 1))
           in
           go 0
         in
         contains "apply_patch_streaming_events"
         && (not (contains "fast_mode"))
         && contains "/tmp/config.toml"
     | None -> false)
     (* negative probes: suppression and no configured
        table both silence the warning *)
     && F.features21_unstable_warning_message (Some configured) true st
          "/tmp/config.toml"
        = None
     && F.features21_unstable_warning_message None false st
          "/tmp/config.toml"
        = None);

  check "unstable_warning_event_ignores_enabled_structured_stable_feature"
    (let configured =
       match
         T.parse
           "multi_agent_v2 = { enabled = true, tool_namespace = \"agents\" }\n\
            code_mode = true\n"
       with
       | Ok (T.Table entries) -> entries
       | _ -> failwith "configured features table"
     in
     let st =
       F.features21_enable
         (F.features21_enable (defaults ()) "MultiAgentV2")
         "CodeMode"
     in
     F.features21_unstable_warning_message (Some configured) false st
       "/tmp/config.toml"
     = Some
         "Under-development features enabled: code_mode. \
          Under-development features are incomplete and may behave \
          unpredictably. To suppress this warning, set \
          `suppress_unstable_features_warning = true` in /tmp/config.toml.");

  check "retired_worktree_and_voice_config_overrides_are_ignored"
    (List.for_all
       (fun value ->
         same_as_defaults
           (from_map
              [ ("worktrees", value); ("realtime_conversation", value) ]))
       [ false; true ]);

  check "model_change_suppression_config_preserves_omission_and_explicit_values"
    (List.for_all
       (fun (src, expected) ->
         enabled (state_of src) "SuppressModelChangeAnnouncements"
         = expected)
       [ ("", false);
         ("suppress_model_change_announcements = false", false);
         ("suppress_model_change_announcements = true", true) ])

let registry =
  [ "guardian_transcript_mode_rejects_invalid_values";
    "sleep_tool_config_rejects_unknown_mode";
    "runtime_auth_config_accepts_modes_without_implicitly_enabling_the_feature";
    "under_development_features_are_disabled_by_default";
    "tool_registry_config_is_not_a_feature_toggle";
    "executor_capability_discovery_is_an_opt_in_map_feature";
    "executor_plugin_reconciliation_is_an_independent_opt_in";
    "cwd_relative_turn_diffs_is_an_opt_in_map_feature";
    "codex_apps_mcp_protocol_can_be_enabled_independently_of_generic_mcp";
    "default_enabled_features_have_shipped";
    "removed_apps_mcp_path_override_shapes_are_ignored";
    "code_mode_only_requires_code_mode";
    "code_mode_host_feature_config_preserves_boolean_toggle";
    "guardian_v2_feature_config_preserves_boolean_toggle";
    "guardian_v3_feature_config_resolves_base_and_profile_toggles";
    "guardian_v3_shadow_does_not_enable_live_review";
    "guardian_v3_prompt_settings_do_not_implicitly_enable_the_feature";
    "guardian_v3_shadow_split_requires_two_percentages_totaling_100";
    "guardian_v3_rejects_zero_limits";
    "guardian_thread_context_is_ignored_with_a_migration_notice";
    "guardian_v2_feature_config_deserializes_classifier_and_transcript_settings";
    "guardian_v2_feature_config_rejects_invalid_settings";
    "guardian_v2_feature_config_accepts_boundary_values";
    "code_mode_host_feature_config_deserializes_fallback_setting";
    "from_sources_ignores_removed_terminal_resize_reflow_feature_key";
    "image_generation_extension_alias_is_supported";
    "image_generation_toggle_controls_extension_backed_generation";
    "canonical_image_generation_toggle_wins_over_extension_alias";
    "use_legacy_landlock_config_records_deprecation_notice";
    "remote_control_config_is_ignored";
    "telepathy_is_legacy_alias_for_chronicle";
    "collab_is_legacy_alias_for_multi_agent";
    "codex_hooks_is_legacy_alias_for_hooks";
    "apps_require_feature_flag_and_chatgpt_auth";
    "from_sources_applies_base_profile_and_overrides";
    "code_mode_host_grpc_is_recognized_and_ignored";
    "from_sources_ignores_removed_image_detail_original_feature_key";
    "from_sources_ignores_removed_resize_all_images_feature_key";
    "from_sources_ignores_removed_item_ids_feature_key";
    "from_sources_ignores_removed_undo_feature_key";
    "from_sources_ignores_removed_js_repl_feature_keys";
    "from_sources_ignores_removed_apply_patch_freeform_feature_key";
    "from_sources_accepts_and_ignores_removed_boolean_feature_values";
    "from_sources_ignores_removed_plugin_hooks_feature_key";
    "from_sources_ignores_removed_tool_search_always_defer_mcp_tools_feature_key";
    "multi_agent_v2_feature_config_deserializes_boolean_toggle";
    "multi_agent_v2_feature_config_deserializes_table";
    "non_prefixed_mcp_tool_names_feature_config_deserializes_boolean_toggle";
    "non_prefixed_mcp_tool_names_feature_config_deserializes_table";
    "unstable_warning_event_only_mentions_enabled_under_development_features";
    "unstable_warning_event_ignores_enabled_structured_stable_feature";
    "retired_worktree_and_voice_config_overrides_are_ignored";
    "model_change_suppression_config_preserves_omission_and_explicit_values" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d features unit cases registered; %d checks executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
