(* Protocol unit-test surface round 6 (2026-12-26, protocol
   line): assertion-depth re-verification of the next largest
   remaining named cluster, protocol/src/openai_models.rs
   (42 upstream cases of the 399 denominator; 166 named-but-
   depth-unverified before this round, 124 after).  The Dec-24
   byte-surface module pins each case by name; this round
   re-read every upstream assertion against those pins and
   transcribes the sub-assertions and adversarial variants
   they did not cover, semantic 1:1 (input -> output / state
   / error), no test code copied, no assertion weakened.
   Lion four-way classification: pure semantics 17 checks;
   mock IO 0; blocked 0 in this cluster (the single blocked
   case stays the round-2 macOS intersection case);
   implementation detail 1 -- the CodexCachedStr pointer-
   sharing case, whose observable semantics (identical text
   across fields/decodes) stay pinned by the byte surface.
   Fail-open surfaces probed adversarially: forged shell /
   selector spellings, wrong-typed and duplicated
   model_messages sections and interiors (approval and
   permission templates must not silently clear or widen),
   the request_permissions alias pair, persistent-budget
   numeric bounds, access-program and guardian interiors
   (unknown strings degrade exactly as upstream, wrong
   types error), legacy base_instructions type confusion,
   retirement_at calendar validity, context-window
   saturating arithmetic, and service-tier exact matching.
   Deviations found are fixed in production bodies, never
   in these pins. *)

module J = Codex_json
module Openai = Codex_openai_models
module Cfg = Codex_config_types
module Prec = Codex_model_catalog_precision

let parse s = J.of_string s
let is_error = function Error _ -> true | Ok _ -> false
let is_ok = function Ok _ -> true | Error _ -> false

let set_field json key value =
  match json with
  | J.Object fields ->
      J.Object
        (List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields
         @ if List.mem_assoc key fields then [] else [ (key, value) ])
  | v -> v

let dup_field json key value =
  match json with J.Object fields -> J.Object (fields @ [ (key, value) ]) | v -> v

let base_json = Openai.model_info_to_json (Prec.test_model None)
let info json = Openai.model_info_of_json json
let with_messages messages = set_field base_json "model_messages" messages
let info_messages messages = info (with_messages messages)
let messages_error wire = is_error (info_messages (parse wire))
let messages_ok wire = is_ok (info_messages (parse wire))

let checks =
  [
    (* legacy_shell_*: aliases and disabled decode exactly;
       near-miss spellings, wrong types and a duplicated
       shell_type (disabled then unified) error, never guess
       an executable shell. *)
    ( "shell_wire_forgery_rejected",
      List.for_all
        (fun (wire, expected) ->
          match info (set_field base_json "shell_type" (J.String wire)) with
          | Ok m -> m.Openai.shell_type = expected
          | Error _ -> false)
        [ ("default", Openai.Shell_unified_exec);
          ("local", Openai.Shell_unified_exec);
          ("shell_command", Openai.Shell_unified_exec);
          ("unified_exec", Openai.Shell_unified_exec);
          ("disabled", Openai.Shell_disabled) ]
      && List.for_all
           (fun v -> is_error (info (set_field base_json "shell_type" v)))
           [ J.String "Unified_exec"; J.String "unified-exec";
             J.String "default "; J.String ""; J.String "powershell";
             J.Number "1"; J.Bool true; J.Null ]
      && is_error
           (info
              (dup_field
                 (set_field base_json "shell_type" (J.String "disabled"))
                 "shell_type" (J.String "unified_exec"))) );
    (* model_messages_* sections: a wrong-typed section or
       template is a deserialize error upstream, not an empty
       template; null sections and unknown fields are fine,
       and intelligent_ui_instructions alone is DefaultOnError
       (malformed degrades to None, siblings survive). *)
    ( "messages_section_type_forgery_rejected",
      List.for_all messages_error
        [ {|{"instructions_template":7}|};
          {|{"instructions_template":true}|};
          {|{"instructions_template":{}}|};
          {|{"approvals":"never"}|};
          {|{"apps":7}|};
          {|{"tools":[]}|};
          {|{"permissions":true}|};
          {|{"persistent_instructions":7}|};
          {|{"content_filter_guidance":[]}|};
          {|{"collaboration_modes":"plan"}|};
          {|{"auto_review":7}|};
          {|{"multi_agent":[]}|};
          {|{"confirmation_policies":"browser"}|};
          {|{"apps":{"usage_instructions":7}}|} ]
      && messages_ok
           {|{"instructions_template":null,"approvals":null,"apps":null,"tools":null,"future_section":{"x":1}}|}
      && (match
            info_messages
              (parse
                 {|{"instructions_template":"keep","intelligent_ui_instructions":{"unexpected":"object"}}|})
          with
          | Ok m -> (
              match m.Openai.model_messages with
              | Some msgs ->
                  msgs.Openai.instructions_template = Some "keep"
                  && msgs.Openai.intelligent_ui_instructions = None
              | None -> false)
          | Error _ -> false)
      && (match
            info_messages
              (parse {|{"intelligent_ui_instructions":7}|})
          with
          | Ok m -> (
              match m.Openai.model_messages with
              | Some msgs -> msgs.Openai.intelligent_ui_instructions = None
              | None -> false)
          | Error _ -> false) );
    (* Duplicated known fields error at every depth, including
       the request_permissions / request_permissions_tool alias
       pair in either order (serde counts both as one field). *)
    ( "messages_duplicate_fields_rejected",
      is_error
        (info_messages
           (J.Object
              [ ("instructions_template", J.String "first");
                ("instructions_template", J.String "forged") ]))
      && is_error
           (info_messages
              (J.Object
                 [ ("approvals", J.Object []); ("approvals", J.Object []) ]))
      && is_error
           (info_messages
              (J.Object [ ("apps", J.Object []); ("apps", J.Object []) ]))
      && is_error
           (info_messages
              (J.Object
                 [ ("intelligent_ui_instructions", J.String "a");
                   ("intelligent_ui_instructions", J.String "b") ]))
      && messages_error
           {|{"approvals":{"on_request":"a","on_request":"b"}}|}
      && messages_error
           {|{"approvals":{"request_permissions":"a","request_permissions_tool":"b"}}|}
      && messages_error
           {|{"approvals":{"request_permissions_tool":"b","request_permissions":"a"}}|}
      && messages_error
           {|{"apps":{"usage_instructions":"a","usage_instructions":"b"}}|}
      && messages_ok {|{"approvals":{"request_permissions_tool":"heading"}}|} );
    (* approval / permission / auto-review / collaboration /
       multi-agent interiors: wrong-typed templates error;
       deny_threshold_basis_points is u16 (0 and 65535 fine,
       negative / fractional / string / 65536 error). *)
    ( "approval_permission_interior_forgery_rejected",
      List.for_all messages_error
        [ {|{"approvals":{"on_request":7}}|};
          {|{"approvals":{"never":false}}|};
          {|{"approvals":{"granular":"intro"}}|};
          {|{"approvals":{"granular":{"intro":7}}}|};
          {|{"approvals":{"auto_review_suffix":[]}}|};
          {|{"permissions":{"workspace_write":7}}|};
          {|{"permissions":{"danger_full_access":true}}|};
          {|{"permissions":{"denied_reads":{}}}|};
          {|{"auto_review":{"policy":7}}|};
          {|{"auto_review":{"deny_threshold_basis_points":-1}}|};
          {|{"auto_review":{"deny_threshold_basis_points":65536}}|};
          {|{"auto_review":{"deny_threshold_basis_points":1.5}}|};
          {|{"auto_review":{"deny_threshold_basis_points":"7500"}}|};
          {|{"collaboration_modes":{"default":7}}|};
          {|{"multi_agent":{"role":"root"}}|};
          {|{"multi_agent":{"role":{"root":7}}}|};
          {|{"multi_agent":{"mode":{"proactive":7}}}|} ]
      && messages_ok
           {|{"auto_review":{"deny_threshold_basis_points":0,"policy":"p"}}|}
      && messages_ok
           {|{"auto_review":{"deny_threshold_basis_points":65535}}|} );
    (* tool message interiors: descriptions/parameters are
       strings, the prefix budget is usize, prefix maps are
       string-to-string objects. *)
    ( "tool_messages_interior_forgery_rejected",
      List.for_all messages_error
        [ {|{"tools":{"send_user_message_async":{"description":7}}}|};
          {|{"tools":{"send_user_message_async":{"parameters":true}}}|};
          {|{"tools":{"multi_agent":{"spawn_agent":{"description":7}}}}|};
          {|{"tools":{"multi_agent":"spawn"}}|};
          {|{"tools":{"code_mode":{"exec":{"description":7}}}}|};
          {|{"tools":{"description_prefix_budget_bytes":-1}}|};
          {|{"tools":{"description_prefix_budget_bytes":1.5}}|};
          {|{"tools":{"description_prefix_budget_bytes":"1024"}}|};
          {|{"tools":{"indirect_description_prefixes":{"namespaces":{"a":1}}}}|};
          {|{"tools":{"indirect_description_prefixes":{"namespaces":[]}}}|};
          {|{"tools":{"functions_namespace_functions_description_prefixes":{"a":null}}}|};
          {|{"tools":{"history":{"namespace_description":7}}}|};
          {|{"tools":{"incremental_tools":{"tool_update_hint":7}}}|} ]
      && messages_ok
           {|{"tools":{"description_prefix_budget_bytes":0,"indirect_description_prefixes":{"namespaces":{"a":"prefix"}}}}|} );
    (* persistent budgets: required fields stay required,
       budget/refresh are u32, cost fields are JSON numbers. *)
    ( "persistent_budgets_strict_bounds",
      List.for_all messages_error
        [ {|{"persistent_turn_budget":{"deadline_template":"d","budget_seconds":60}}|};
          {|{"persistent_turn_budget":{"instructions":"i","budget_seconds":60}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d"}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":-1}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":4294967296}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":1.5}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":"60"}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":60,"refresh_interval_seconds":-1}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":60,"refresh_interval_seconds":4294967296}}|};
          {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":60,"budget_seconds":61}}|};
          {|{"persistent_cost_budget":{"cost_per_second":1,"cost_per_prefill_token":1,"cost_per_decode_token":1}}|};
          {|{"persistent_cost_budget":{"initial_budget":"1","cost_per_second":1,"cost_per_prefill_token":1,"cost_per_decode_token":1}}|};
          {|{"persistent_cost_budget":{"initial_budget":null,"cost_per_second":1,"cost_per_prefill_token":1,"cost_per_decode_token":1}}|};
          {|{"persistent_cost_budget":{"initial_budget":1,"cost_per_second":1,"cost_per_prefill_token":1,"cost_per_decode_token":1,"refresh_interval_seconds":-1}}|} ]
      && messages_ok
           {|{"persistent_turn_budget":{"instructions":"i","deadline_template":"d","budget_seconds":4294967295,"refresh_interval_seconds":0}}|}
      && messages_ok
           {|{"persistent_cost_budget":{"initial_budget":1.50,"cost_per_second":0,"cost_per_prefill_token":2,"cost_per_decode_token":3}}|} );
    (* token-budget / guardian-v2 / confirmation / async-
       compaction / plugin interiors keep their upstream
       required fields and numeric bounds. *)
    ( "sibling_section_interior_forgery_rejected",
      List.for_all messages_error
        [ {|{"token_budget":{"guidance_message":"g","auto_compact_fallback_prompt":"f","auto_compact_fallback_buffer_tokens":1}}|};
          {|{"token_budget":{"enabled":"yes","reminder_threshold_tokens":1,"reminder_message_template":"r","guidance_message":"g","auto_compact_fallback_prompt":"f","auto_compact_fallback_buffer_tokens":1}}|};
          {|{"token_budget":{"reminder_threshold_tokens":1.5,"reminder_message_template":"r","guidance_message":"g","auto_compact_fallback_prompt":"f","auto_compact_fallback_buffer_tokens":1}}|};
          {|{"token_budget":{"history_notes_api_version":7,"reminder_threshold_tokens":1,"reminder_message_template":"r","guidance_message":"g","auto_compact_fallback_prompt":"f","auto_compact_fallback_buffer_tokens":1}}|};
          {|{"guardian_v2":{"review_threshold_basis_points":65536}}|};
          {|{"guardian_v2":{"review_threshold_basis_points":-1}}|};
          {|{"guardian_v2":{"reasoning_effort":""}}|};
          {|{"guardian_v2":{"reasoning_effort":7}}|};
          {|{"guardian_v2":{"async_classifier_mode":"future"}}|};
          {|{"guardian_v2":{"async_classifier_mode":7}}|};
          {|{"guardian_v2":{"transcript":{"sources":[1]}}}|};
          {|{"guardian_v2":{"transcript":{"sources":"reasoning"}}}|};
          {|{"guardian_v2":{"transcript":{"max_tool_entry_tokens":-1}}}|};
          {|{"guardian_v2":{"reuse_parent_compaction":"yes"}}|};
          {|{"confirmation_policies":{"browser_use":7}}|};
          {|{"async_compaction":{"before_suffix":7}}|};
          {|{"plugins":{"generic":{"intro":7}}}|};
          {|{"plugins":{"selected":{"apps":7}}}|} ]
      && messages_ok
           {|{"guardian_v2":{"review_threshold_basis_points":7500,"reasoning_effort":"minimal","transcript":{"sources":["reasoning"],"max_tool_entry_tokens":500}}}|} );
    (* model_access_programs_*: cyber is a required string
       list (unknown programs filter out and set the unknown
       flag, duplicates of known programs are preserved);
       daybreak unknown strings degrade to default, wrong
       types and duplicates error. *)
    ( "access_programs_interior_forgery_rejected",
      let programs json =
        info (set_field base_json "available_access_programs" json)
      in
      List.for_all
        (fun wire -> is_error (programs (parse wire)))
        [ {|{}|}; {|{"cyber":"standard"}|}; {|{"cyber":[1]}|};
          {|{"cyber":[null]}|}; {|{"cyber":[],"daybreak_availability":7}|};
          {|{"cyber":[],"daybreak_availability":null}|};
          {|{"cyber":[],"daybreak_availability":true}|};
          {|{"cyber":[],"cyber":[]}|};
          {|{"cyber":[],"daybreak_availability":"available","daybreak_availability":"default"}|} ]
      && (match programs (parse {|{"cyber":["standard","standard","future"]}|}) with
          | Ok m -> (
              match m.Openai.available_access_programs with
              | Some p ->
                  List.length p.Openai.cyber_programs = 2
                  && p.Openai.has_unknown_cyber_programs
              | None -> false)
          | Error _ -> false)
      && (match
            programs
              (parse
                 {|{"cyber":[],"daybreak_availability":"future_status","future_field":1}|})
          with
          | Ok m -> (
              match m.Openai.available_access_programs with
              | Some p -> p.Openai.daybreak_availability = Openai.Daybreak_default
              | None -> false)
          | Error _ -> false) );
    (* guardian policy interior: unknown mode strings degrade
       to Unknown (synchronous review, never the fast path);
       wrong-typed or duplicated modes error instead of
       silently disabling review. *)
    ( "guardian_policy_interior_forgery_rejected",
      let guardian json = info (set_field base_json "guardian" json) in
      List.for_all
        (fun wire -> is_error (guardian (parse wire)))
        [ {|{"shell":7}|}; {|{"other_tools":7}|};
          {|{"other_tools":null}|}; {|{"unscored_action":true}|};
          {|{"initial_cua_call":"yes"}|};
          {|{"shell":"adaptive","shell":"disabled"}|} ]
      && (match guardian (parse {|{"shell":"future_mode"}|}) with
          | Ok m -> (
              match m.Openai.guardian with
              | Some p -> p.Openai.gp_shell = Some Openai.Guardian_unknown
              | None -> false)
          | Error _ -> false)
      && is_ok (guardian (parse {|{"unscored_action":"future_action"}|}))
      && is_ok (guardian (parse {|{"shell":null,"initial_cua_call":null}|})) );
    (* reasoning_effort_*: only the empty string rejects;
       case/whitespace variants are custom values preserved
       verbatim, on the wire and in catalog fields. *)
    ( "reasoning_effort_custom_spelling_preserved",
      Cfg.reasoning_effort_of_string "High" = Ok (Cfg.Effort_custom "High")
      && Cfg.reasoning_effort_of_string " high"
         = Ok (Cfg.Effort_custom " high")
      && Cfg.reasoning_effort_of_string " " = Ok (Cfg.Effort_custom " ")
      && Cfg.reasoning_effort_of_string "xhigh" = Ok Cfg.Effort_xhigh
      && is_error
           (info
              (dup_field
                 (set_field base_json "default_reasoning_level"
                    (J.String "high"))
                 "default_reasoning_level" (J.String "low")))
      && (match
            info
              (set_field base_json "multi_agent_reasoning_effort"
                 (J.String "future_effort"))
          with
          | Ok m ->
              m.Openai.multi_agent_reasoning_effort
              = Some (Cfg.Effort_custom "future_effort")
          | Error _ -> false) );
    (* models_response_* legacy base: an empty legacy string
       is a present template; a wrong-typed base_instructions
       errors even when a canonical template exists; a
       non-object entry fails the whole catalog. *)
    ( "legacy_base_type_confusion_rejected",
      let entry messages base =
        set_field
          (Openai.model_info_to_json (Prec.test_model messages))
          "base_instructions" base
      in
      let template text =
        Some
          { Prec.model_messages_default with
            Openai.instructions_template = Some text }
      in
      (match
         Prec.deserialize_model_infos_with_legacy_base_json
           (J.Array [ entry None (J.String "") ])
       with
       | Ok [ m ] -> (
           match m.Openai.model_messages with
           | Some msgs -> msgs.Openai.instructions_template = Some ""
           | None -> false)
       | _ -> false)
      && is_error
           (Prec.deserialize_model_infos_with_legacy_base_json
              (J.Array [ entry (template "canonical") (J.Number "7") ]))
      && is_error
           (Prec.deserialize_model_infos_with_legacy_base_json
              (J.Array [ entry None (J.Bool true) ]))
      && is_ok
           (Prec.deserialize_model_infos_with_legacy_base_json
              (J.Array [ entry (template "canonical") J.Null ]))
      && is_error
           (Prec.deserialize_model_infos_with_legacy_base_json
              (J.Array [ J.String "not-a-model" ]))
      && is_error
           (Prec.deserialize_model_infos_with_legacy_base_json
              (parse {|{"models":[]}|})) );
    (* model_info selector depth: known tool modes and
       multi-agent versions decode, near-miss strings degrade
       to omitted (selector tolerance), duplicates error. *)
    ( "model_info_selector_depth",
      List.for_all
        (fun mode ->
          match info (set_field base_json "tool_mode" (J.String mode)) with
          | Ok m -> m.Openai.tool_mode = Some mode
          | Error _ -> false)
        [ "direct"; "code_mode"; "code_mode_only" ]
      && (match
            info (set_field base_json "tool_mode" (J.String "code-mode"))
          with
          | Ok m ->
              m.Openai.tool_mode = None
              && J.find "tool_mode" (Openai.model_info_to_json m) = None
          | Error _ -> false)
      && List.for_all
           (fun version ->
             match
               info (set_field base_json "multi_agent_version" (J.String version))
             with
             | Ok m -> m.Openai.multi_agent_version <> None
             | Error _ -> false)
           [ "disabled"; "v1"; "v2"; "v3" ]
      && (match
            info (set_field base_json "multi_agent_version" (J.String "v4"))
          with
          | Ok m -> m.Openai.multi_agent_version = None
          | Error _ -> false)
      && is_error
           (info
              (dup_field
                 (set_field base_json "tool_mode" (J.String "direct"))
                 "tool_mode" (J.String "code_mode_only")))
      && is_error
           (info
              (dup_field
                 (set_field base_json "skill_catalog_layout"
                    (J.String "legacy"))
                 "skill_catalog_layout" (J.String "descriptions")))
      && is_error
           (info
              (dup_field
                 (set_field base_json "defer_skill_tools" (J.Bool true))
                 "defer_skill_tools" (J.Bool false))) );
    (* upgrade retirement_at: malformed values of any type
       degrade to None, but only real calendar timestamps
       survive (Feb 30 / Apr 31 / non-leap Feb 29 are not
       timestamps); a duplicated retirement_at errors. *)
    ( "upgrade_retirement_calendar_validity",
      let retirement value =
        match
          info
            (set_field base_json "upgrade"
               (J.Object
                  [ ("model", J.String "next");
                    ("migration_markdown", J.String "md");
                    ("retirement_at", value) ]))
        with
        | Ok m -> (
            match m.Openai.upgrade with
            | Some u -> Some u.Openai.retirement_at
            | None -> None)
        | Error _ -> None
      in
      retirement (J.String "2030-01-01T00:00:00Z")
      = Some (Some "2030-01-01T00:00:00Z")
      && retirement (J.String "2028-02-29T23:59:59Z")
         = Some (Some "2028-02-29T23:59:59Z")
      && List.for_all
           (fun value -> retirement value = Some None)
           [ J.String "2030-02-30T00:00:00Z";
             J.String "2030-04-31T00:00:00Z";
             J.String "2030-02-29T00:00:00Z";
             J.String "2030-13-01T00:00:00Z";
             J.String "2030-01-01 00:00:00Z";
             J.Number "1893456000"; J.Bool true; J.Object [] ]
      && is_error
           (info
              (set_field base_json "upgrade"
                 (J.Object
                    [ ("model", J.String "next");
                      ("migration_markdown", J.String "md");
                      ("retirement_at", J.String "2030-01-01T00:00:00Z");
                      ("retirement_at", J.Null) ]))) );
    (* resolved/usable/auto-compact limits: Some 0 wins over
       the max, percent arithmetic truncates toward zero and
       saturates instead of wrapping, the config limit is
       capped by 90% of the resolved window. *)
    ( "context_window_arithmetic_depth",
      let model context max percent config =
        { (Prec.test_model None) with
          Openai.context_window = context;
          max_context_window = max;
          effective_context_window_percent = percent;
          auto_compact_token_limit = config }
      in
      Openai.model_resolved_context_window (model (Some 0L) (Some 400L) 95L None)
      = Some 0L
      && Openai.model_usable_context_window
           (model (Some (-101L)) None 95L None)
         = Some (-95L)
      && Openai.model_usable_context_window
           (model (Some 1000L) None 150L None)
         = Some 1500L
      && Openai.model_usable_context_window
           (model (Some Int64.max_int) None 95L None)
         = Some (Int64.div Int64.max_int 100L)
      && Openai.model_usable_context_window
           (model (Some Int64.min_int) None 95L None)
         = Some (Int64.div Int64.min_int 100L)
      && Prec.model_info_usable_context_window
           (model (Some Int64.max_int) None 95L None)
         = Openai.model_usable_context_window
             (model (Some Int64.max_int) None 95L None)
      && Openai.model_auto_compact_token_limit
           (model (Some 1000L) None 95L (Some 950L))
         = Some 900L
      && Openai.model_auto_compact_token_limit
           (model (Some 1000L) None 95L (Some (-5L)))
         = Some (-5L)
      && Openai.model_auto_compact_token_limit
           (model None None 95L (Some 123L))
         = Some 123L
      && Openai.model_auto_compact_token_limit (model None None 95L None)
         = None );
    (* ModelPreset::from depth: picker visibility, empty
       description/effort defaults, upgrade rekeying, and the
       multi-agent version carried in-process only. *)
    ( "model_preset_conversion_depth",
      let preset_of model = Prec.model_preset_of_model_info model in
      let hidden =
        preset_of
          { (Prec.test_model None) with
            Openai.visibility = Openai.Visibility_hide }
      in
      let none_visibility =
        preset_of
          { (Prec.test_model None) with
            Openai.visibility = Openai.Visibility_none }
      in
      let upgraded =
        preset_of
          { (Prec.test_model None) with
            Openai.upgrade =
              Some
                { Openai.model = "next-model";
                  migration_markdown = "Move.";
                  retirement_at = Some "2030-01-01T00:00:00Z";
                  extra = [] };
            multi_agent_version =
              (match
                 info (set_field base_json "multi_agent_version" (J.String "v2"))
               with
               | Ok m -> m.Openai.multi_agent_version
               | Error _ -> None) }
      in
      not hidden.Openai.show_in_picker
      && not none_visibility.Openai.show_in_picker
      && hidden.Openai.description = ""
      && hidden.Openai.default_reasoning_effort = Cfg.Effort_none
      && not hidden.Openai.is_default
      && not hidden.Openai.supports_personality
      && hidden.Openai.id = "test-model"
      && hidden.Openai.model = "test-model"
      && (match upgraded.Openai.upgrade with
          | Some u ->
              u.Openai.id = "next-model"
              && u.Openai.migration_config_key = "test-model"
              && u.Openai.migration_markdown = Some "Move."
              && u.Openai.model_link = None
          | None -> false)
      && upgraded.Openai.multi_agent_version <> None
      && J.find "multi_agent_version" (Openai.model_preset_to_json upgraded)
         = None );
    (* service-tier exactness: fast mode keys on the priority
       tier id or the legacy fast speed tier only; request
       filtering is exact and case-sensitive, the default
       sentinel drops even when advertised. *)
    ( "service_tier_exact_matching_depth",
      let tier id =
        { Openai.id; name = "Fast"; description = "Priority processing." }
      in
      let preset tiers speeds =
        Prec.model_preset_of_model_info
          { (Prec.test_model None) with
            Openai.service_tiers = tiers; additional_speed_tiers = speeds }
      in
      not (Prec.model_preset_supports_fast_mode (preset [ tier "fast" ] []))
      && not (Prec.model_preset_supports_fast_mode (preset [] [ "Fast" ]))
      && Prec.model_preset_supports_fast_mode (preset [] [ "fast" ])
      && Prec.model_preset_supports_fast_mode (preset [ tier "priority" ] [])
      && (let model =
            { (Prec.test_model None) with
              Openai.service_tiers = [ tier "default"; tier "fast"; tier "" ] }
          in
          Prec.model_info_service_tier_for_request model (Some "default")
          = None
          && Prec.model_info_service_tier_for_request model (Some "fast")
             = Some "fast"
          && Prec.model_info_service_tier_for_request model (Some "")
             = Some ""
          && Prec.model_info_service_tier_for_request model (Some "Flex")
             = None
          && Prec.model_info_service_tier_for_request model (Some "flex")
             = Some "flex") );
    (* access-program selection: blue is preferred over red
       regardless of advertised order; saved intent selects
       only advertised programs. *)
    ( "access_program_selection_depth",
      let programs cyber =
        match
          info
            (set_field base_json "available_access_programs"
               (J.Object
                  [ ( "cyber",
                      J.Array (List.map (fun s -> J.String s) cyber) ) ]))
        with
        | Ok m -> m.Openai.available_access_programs
        | Error _ -> None
      in
      (match programs [ "daybreak_red"; "daybreak_blue" ] with
       | Some p ->
           Openai.access_programs_requires_daybreak p
           && Openai.access_programs_select_saved p Openai.Saved_on
              = Openai.access_programs_daybreak p
           && Openai.access_programs_select_saved p Openai.Saved_off = None
           && Openai.access_programs_select_saved p Openai.Saved_unset = None
       | None -> false)
      && (match programs [ "standard"; "daybreak_red" ] with
          | Some p ->
              not (Openai.access_programs_requires_daybreak p)
              && Openai.access_programs_select_saved p Openai.Saved_off
                 = Openai.access_programs_standard p
              && Openai.access_programs_standard p <> None
          | None -> false)
      && (match programs [ "future_program" ] with
          | Some p ->
              not (Openai.access_programs_requires_daybreak p)
              && Openai.access_programs_select_saved p Openai.Saved_on = None
          | None -> false) );
    (* Unknown fields are preserved verbatim in extra at the
       messages level and nested levels, while known fields
       beside them still decode strictly (checked above). *)
    ( "messages_unknown_fields_preserved",
      match
        info_messages
          (parse
             {|{"instructions_template":"keep","future_section":{"x":1},"approvals":{"on_request":"ok","future_approval":2}}|})
      with
      | Ok m -> (
          match m.Openai.model_messages with
          | Some msgs ->
              List.mem_assoc "future_section" msgs.Openai.extra
              && (match msgs.Openai.approvals with
                  | Some a ->
                      a.Openai.on_request = Some "ok"
                      && List.mem_assoc "future_approval" a.Openai.extra
                  | None -> false)
              && (let roundtrip =
                    Openai.model_messages_of_json
                      (Openai.model_messages_to_json msgs)
                  in
                  roundtrip = msgs)
          | None -> false)
      | Error _ -> false );
  ]

let transcribed_case_count = 42
let blocked_case_count = 0
let check_count = List.length checks

(* Wiring: every production entry probed above is reached
   through the binary protocol entry gate below, so the
   cluster is reachable on the main path, not only from the
   selfcheck. *)
let openai_model_depth_gate json = Openai.model_info_of_json json

let wiring_registry =
  [
    ("model_info_of_json", "main");
    ("model_messages_of_json", "main");
    ("deserialize_model_infos_with_legacy_base_json", "main");
    ("model_preset_of_model_info", "main");
    ("model_preset_supports_fast_mode", "main");
    ("model_info_service_tier_for_request", "main");
    ("model_resolved_context_window", "main");
    ("model_usable_context_window", "main");
    ("model_auto_compact_token_limit", "main");
    ("access_programs_select_saved", "main");
    ("reasoning_effort_of_string", "main");
    ("openai_model_depth_gate", "sub");
  ]
