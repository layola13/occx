(* Protocol round 66: adversarial negative probes over the
   model catalog wire (protocol/src/openai_models.rs ModelInfo /
   ModelPreset). Primary occurrence census is complete; rounds
   48-65 closed the event, rollout, response-item, session/turn
   and user-input wires. This round covers the backend-supplied
   catalog record a forged / corrupted /models payload could use
   to smuggle a different model than the one displayed: slug and
   visibility identity, shell / patch / web-search tool capability,
   context-window and truncation limits, reasoning levels, input
   modalities, upgrade / availability pointers, and the picker
   preset projection. Each probe is a wire that necessarily
   violates an upstream serde constraint and asserts interception
   on the main path (Openai.model_info_of_json /
   model_preset_of_json, reached from the catalog / model-list
   entries) or the gate sub-path, never a fail-open default:
   duplicate known fields must not let the first spelling win,
   required fields must not be fabricated, unknown enum variants
   must not degrade to a capability-bearing default, malformed
   list elements must not be filtered, and an i32 priority must
   not wrap / clear. Controls pin upstream defaults and
   degradations: serde-default and Option fields absent or null,
   shell-type aliases, custom reasoning efforts, unknown
   tool_mode / multi_agent_version selectors degrading to None
   (deserialize_optional_model_selector), an unparseable upgrade
   retirement_at degrading to None, guardian future modes,
   unknown extra / duplicate unknown fields ignored, empty
   strings and negative i64 windows accepted (no upstream
   ordering / sign constraint). ococ overlap registered only;
   nothing reused. *)

module J = Codex_json
module Openai = Codex_openai_models
module Catalog = Codex_model_catalog_precision

(* ---- wiring registry: registration point, caller class ---- *)

type wiring_class =
  | Reached_inside_protocol (* catalog / model-list entries *)
  | Gate_connected_round66

let wiring_registry =
  [
    ("model_info_of_json", Reached_inside_protocol);
    ("model_preset_of_json", Reached_inside_protocol);
    ("reasoning_effort_preset_of_json", Reached_inside_protocol);
    ("model_service_tier_of_json", Reached_inside_protocol);
    ("truncation_policy_config_of_json", Reached_inside_protocol);
    ("model_catalog_gate", Gate_connected_round66);
  ]

(* Gate sub-path: a catalog entry off the wire is only honoured
   when it parses strictly. *)
let model_catalog_gate json = Openai.model_info_of_json json

(* ---- fixtures: fully valid wires, mutated one field ---- *)

let obj fields = J.Object fields
let str s = J.String s
let num i = J.Number (string_of_int i)

let is_error result =
  match result with Error _ -> true | Ok _ -> false | exception _ -> false

let is_ok result =
  match result with Ok _ -> true | Error _ -> false | exception _ -> false

let set_field fields key value =
  List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields

let without fields key = List.filter (fun (k, _) -> k <> key) fields
let dup fields key value = fields @ [ (key, value) ]

let preset_level_fields = [ ("effort", str "medium"); ("description", str "m") ]

let info_fields =
  [
    ("slug", str "test-model");
    ("display_name", str "Test Model");
    ("description", J.Null);
    ("supported_reasoning_levels", J.Array [ obj preset_level_fields ]);
    ("shell_type", str "unified_exec");
    ("visibility", str "list");
    ("supported_in_api", J.Bool true);
    ("priority", num 1);
    ("availability_nux", J.Null);
    ("upgrade", J.Null);
    ("support_verbosity", J.Bool false);
    ("default_verbosity", J.Null);
    ("apply_patch_tool_type", J.Null);
    ( "truncation_policy",
      obj [ ("mode", str "bytes"); ("limit", num 10000) ] );
    ("experimental_supported_tools", J.Array []);
  ]

let preset_fields =
  [
    ("id", str "test-model");
    ("model", str "test-model");
    ("display_name", str "Test Model");
    ("description", str "d");
    ("default_reasoning_effort", str "medium");
    ("supported_reasoning_efforts", J.Array [ obj preset_level_fields ]);
    ("is_default", J.Bool false);
    ("upgrade", J.Null);
    ("show_in_picker", J.Bool true);
    ("availability_nux", J.Null);
    ("supported_in_api", J.Bool true);
  ]

let info fields = Openai.model_info_of_json (obj fields)
let preset fields = Openai.model_preset_of_json (obj fields)

let checks =
  [
    ( "dup_identity_not_first_spelling",
      is_error (info (dup info_fields "slug" (str "forged-model")))
      && is_error (info (dup info_fields "display_name" (str "Forged")))
      && is_ok (info info_fields) );
    ( "dup_capability_not_first_spelling",
      is_error (info (dup info_fields "shell_type" (str "disabled")))
      && is_error (info (dup info_fields "visibility" (str "hide")))
      && is_error (info (dup info_fields "priority" (num 0)))
      && is_error (info (dup info_fields "supported_in_api" (J.Bool false))) );
    ( "dup_limits_not_first_spelling",
      is_error
        (info
           (dup info_fields "truncation_policy"
              (obj [ ("mode", str "tokens"); ("limit", num 1) ])))
      && is_error
           (info
              (dup
                 (info_fields @ [ ("context_window", num 1000) ])
                 "context_window" (num 999999999))) );
    ( "required_identity_not_fabricated",
      is_error (info (without info_fields "slug"))
      && is_error (info (without info_fields "display_name"))
      && is_error (info (set_field info_fields "slug" J.Null))
      && is_error (info (set_field info_fields "display_name" (num 1))) );
    ( "required_capability_not_fabricated",
      is_error (info (without info_fields "supported_reasoning_levels"))
      && is_error (info (without info_fields "shell_type"))
      && is_error (info (without info_fields "visibility"))
      && is_error (info (without info_fields "supported_in_api"))
      && is_error (info (without info_fields "priority"))
      && is_error (info (without info_fields "support_verbosity")) );
    ( "required_limits_not_fabricated",
      is_error (info (without info_fields "truncation_policy"))
      && is_error (info (without info_fields "experimental_supported_tools"))
      && is_error (info (set_field info_fields "truncation_policy" J.Null)) );
    ( "option_string_wrong_type_not_cleared",
      is_error (info (set_field info_fields "description" (num 1)))
      && is_error
           (info (info_fields @ [ ("comp_hash", J.Bool true) ]))
      && is_error
           (info (info_fields @ [ ("default_service_tier", num 1) ]))
      && is_error
           (info (info_fields @ [ ("auto_review_model_override", num 1) ])) );
    ( "reasoning_levels_malformed_not_filtered",
      is_error
        (info (set_field info_fields "supported_reasoning_levels" (str "high")))
      && is_error
           (info
              (set_field info_fields "supported_reasoning_levels"
                 (J.Array [ obj preset_level_fields; num 1 ])))
      && is_error
           (info
              (set_field info_fields "supported_reasoning_levels"
                 (J.Array [ obj (without preset_level_fields "effort") ])))
      && is_error
           (info
              (set_field info_fields "supported_reasoning_levels"
                 (J.Array [ obj (without preset_level_fields "description") ])))
      && is_error
           (info
              (set_field info_fields "supported_reasoning_levels"
                 (J.Array
                    [ obj (dup preset_level_fields "effort" (str "high")) ])))
      && is_error
           (info
              (set_field info_fields "supported_reasoning_levels"
                 (J.Array
                    [ obj (set_field preset_level_fields "effort" (str "")) ]))) );
    ( "shell_and_visibility_enum_strict",
      is_error (info (set_field info_fields "shell_type" (str "powershell")))
      && is_error (info (set_field info_fields "shell_type" (num 1)))
      && is_error (info (set_field info_fields "visibility" (str "hidden")))
      && is_error (info (set_field info_fields "visibility" (str "LIST")))
      && is_error (info (set_field info_fields "visibility" J.Null)) );
    ( "required_bool_type_confusion",
      is_error (info (set_field info_fields "supported_in_api" (str "true")))
      && is_error (info (set_field info_fields "support_verbosity" (num 1)))
      && is_error
           (info (info_fields @ [ ("supports_search_tool", str "yes") ]))
      && is_error
           (info (info_fields @ [ ("defer_skill_tools", str "yes") ]))
      && is_error
           (info (info_fields @ [ ("node_repl_disabled", J.Null) ])) );
    ( "priority_i32_bounds",
      is_error (info (set_field info_fields "priority" (J.Number "2147483648")))
      && is_error
           (info (set_field info_fields "priority" (J.Number "-2147483649")))
      && is_error (info (set_field info_fields "priority" (J.Number "1.5")))
      && is_error (info (set_field info_fields "priority" (str "1")))
      && is_ok (info (set_field info_fields "priority" (J.Number "2147483647")))
      && is_ok
           (info (set_field info_fields "priority" (J.Number "-2147483648"))) );
    ( "string_lists_malformed_not_filtered",
      is_error
        (info (info_fields @ [ ("additional_speed_tiers", str "fast") ]))
      && is_error
           (info
              (info_fields
              @ [ ("additional_speed_tiers", J.Array [ str "fast"; num 1 ]) ]))
      && is_error
           (info
              (set_field info_fields "experimental_supported_tools"
                 (J.Array [ str "tool"; J.Null ])))
      && is_error
           (info
              (info_fields
              @ [ ("injected_additional_context_keys", J.Array [ num 1 ]) ])) );
    ( "service_tiers_interior_strict",
      let tier fields =
        info (info_fields @ [ ("service_tiers", J.Array [ obj fields ]) ])
      in
      let valid =
        [ ("id", str "priority"); ("name", str "Priority");
          ("description", str "d") ]
      in
      is_ok (tier valid)
      && is_error (tier (without valid "id"))
      && is_error (tier (without valid "name"))
      && is_error (tier (set_field valid "description" J.Null))
      && is_error (tier (dup valid "id" (str "forged")))
      && is_error (info (info_fields @ [ ("service_tiers", obj valid) ])) );
    ( "availability_nux_interior_strict",
      is_error (info (set_field info_fields "availability_nux" (str "hi")))
      && is_error (info (set_field info_fields "availability_nux" (obj [])))
      && is_error
           (info
              (set_field info_fields "availability_nux"
                 (obj [ ("message", num 1) ])))
      && is_error
           (info
              (set_field info_fields "availability_nux"
                 (obj [ ("message", str "a"); ("message", str "b") ])))
      && is_ok
           (info
              (set_field info_fields "availability_nux"
                 (obj [ ("message", str "hi") ]))) );
    ( "upgrade_interior_strict",
      let valid =
        [ ("model", str "next-model"); ("migration_markdown", str "md") ]
      in
      is_error (info (set_field info_fields "upgrade" (str "next-model")))
      && is_error (info (set_field info_fields "upgrade" (obj (without valid "model"))))
      && is_error
           (info
              (set_field info_fields "upgrade"
                 (obj (without valid "migration_markdown"))))
      && is_error
           (info
              (set_field info_fields "upgrade"
                 (obj (dup valid "model" (str "forged")))))
      && is_ok (info (set_field info_fields "upgrade" (obj valid))) );
    ( "effort_fields_type_confusion",
      is_error (info (info_fields @ [ ("default_reasoning_level", num 1) ]))
      && is_error (info (info_fields @ [ ("default_reasoning_level", str "") ]))
      && is_error
           (info (info_fields @ [ ("multi_agent_reasoning_effort", J.Bool true) ]))
      && is_ok
           (info (info_fields @ [ ("default_reasoning_level", str "future") ])) );
    ( "summary_verbosity_layout_enum_strict",
      is_error
        (info (info_fields @ [ ("default_reasoning_summary", str "verbose") ]))
      && is_error (info (info_fields @ [ ("default_reasoning_summary", num 1) ]))
      && is_error (info (set_field info_fields "default_verbosity" (str "max")))
      && is_error (info (set_field info_fields "default_verbosity" (num 1)))
      && is_error
           (info (info_fields @ [ ("skill_catalog_layout", str "grouped") ]))
      && is_ok
           (info (info_fields @ [ ("skill_catalog_layout", str "descriptions") ])) );
    ( "tool_type_enum_strict",
      is_error
        (info (set_field info_fields "apply_patch_tool_type" (str "diff")))
      && is_error (info (set_field info_fields "apply_patch_tool_type" (num 1)))
      && is_error (info (info_fields @ [ ("web_search_tool_type", str "image") ]))
      && is_error (info (info_fields @ [ ("web_search_tool_type", J.Null) ]))
      && is_ok
           (info
              (set_field info_fields "apply_patch_tool_type" (str "freeform"))) );
    ( "truncation_interior_strict",
      let trunc fields =
        info (set_field info_fields "truncation_policy" (obj fields))
      in
      is_error (trunc [ ("limit", num 1) ])
      && is_error (trunc [ ("mode", str "bytes") ])
      && is_error (trunc [ ("mode", str "chars"); ("limit", num 1) ])
      && is_error (trunc [ ("mode", str "bytes"); ("limit", J.Number "1.5") ])
      && is_error (trunc [ ("mode", str "bytes"); ("limit", str "1") ])
      && is_error
           (trunc
              [ ("mode", str "bytes"); ("limit", num 1); ("limit", num 2) ])
      && is_ok (trunc [ ("mode", str "tokens"); ("limit", num (-1)) ]) );
    ( "window_numbers_not_cleared",
      is_error (info (info_fields @ [ ("context_window", str "272000") ]))
      && is_error (info (info_fields @ [ ("max_context_window", J.Number "1.5") ]))
      && is_error (info (info_fields @ [ ("auto_compact_token_limit", J.Bool true) ]))
      && is_error
           (info (info_fields @ [ ("effective_context_window_percent", str "95") ]))
      && is_error
           (info
              (info_fields
              @ [ ("context_window", J.Number "9223372036854775808") ]))
      && is_ok (info (info_fields @ [ ("context_window", num (-1)) ])) );
    ( "input_modalities_strict_not_filtered",
      is_error (info (info_fields @ [ ("input_modalities", str "text") ]))
      && is_error
           (info
              (info_fields
              @ [ ("input_modalities", J.Array [ str "text"; str "video" ]) ]))
      && is_error
           (info (info_fields @ [ ("input_modalities", J.Array [ num 1 ]) ]))
      && is_ok
           (info
              (info_fields
              @ [ ("input_modalities", J.Array [ str "audio" ]) ])) );
    ( "selector_and_object_fields_type_confusion",
      is_error (info (info_fields @ [ ("tool_mode", num 1) ]))
      && is_error (info (info_fields @ [ ("multi_agent_version", J.Bool true) ]))
      && is_error (info (info_fields @ [ ("guardian", str "adaptive") ]))
      && is_error (info (info_fields @ [ ("model_messages", str "hi") ]))
      && is_error
           (info (info_fields @ [ ("available_access_programs", J.Array []) ])) );
    ( "preset_required_and_dup",
      is_ok (preset preset_fields)
      && is_error (preset (without preset_fields "id"))
      && is_error (preset (without preset_fields "model"))
      && is_error (preset (without preset_fields "description"))
      && is_error (preset (without preset_fields "default_reasoning_effort"))
      && is_error (preset (without preset_fields "supported_reasoning_efforts"))
      && is_error (preset (without preset_fields "is_default"))
      && is_error (preset (without preset_fields "show_in_picker"))
      && is_error (preset (without preset_fields "supported_in_api"))
      && is_error (preset (dup preset_fields "model" (str "forged-model")))
      && is_error (preset (set_field preset_fields "is_default" (str "true")))
      && is_error
           (preset (set_field preset_fields "default_reasoning_effort" (str "")))
      && is_error
           (preset
              (preset_fields @ [ ("input_modalities", J.Array [ str "video" ]) ])) );
    ( "preset_upgrade_interior_strict",
      let valid =
        [ ("id", str "next-model"); ("migration_config_key", str "next") ]
      in
      is_error (preset (set_field preset_fields "upgrade" (obj (without valid "id"))))
      && is_error
           (preset
              (set_field preset_fields "upgrade"
                 (obj (without valid "migration_config_key"))))
      && is_error
           (preset
              (set_field preset_fields "upgrade"
                 (obj (valid @ [ ("model_link", num 1) ]))))
      && is_error
           (preset
              (set_field preset_fields "upgrade"
                 (obj (dup valid "id" (str "forged")))))
      && is_ok (preset (set_field preset_fields "upgrade" (obj valid))) );
    ( "controls_defaults_and_degradations",
      (* Option / serde-default fields absent, shell aliases,
         unknown selectors and retirement_at degrade to None,
         guardian future modes tolerated *)
      is_ok
        (info
           (without
              (without (without info_fields "description") "availability_nux")
              "upgrade"))
      && is_ok (info (set_field info_fields "shell_type" (str "default")))
      && is_ok (info (set_field info_fields "shell_type" (str "shell_command")))
      &&
      (match
         info
           (set_field
              (info_fields
              @ [
                  ("tool_mode", str "future_tool_mode");
                  ("multi_agent_version", str "future_version");
                  ("guardian", obj [ ("shell", str "future_mode") ]);
                ])
              "upgrade"
              (obj
                 [
                   ("model", str "next");
                   ("migration_markdown", str "md");
                   ("retirement_at", str "not-a-timestamp");
                 ]))
       with
       | Ok m ->
           m.Openai.tool_mode = None && m.Openai.multi_agent_version = None
       | Error _ -> false)
      && is_ok (info (set_field info_fields "slug" (str ""))) );
    ( "controls_unknown_fields_and_gate",
      is_ok
        (info
           (info_fields
           @ [ ("future_field", num 1); ("future_field", num 2) ]))
      && is_error (Openai.model_info_of_json (J.Array []))
      && is_error (Openai.model_info_of_json J.Null)
      && is_error (Openai.model_preset_of_json (str "preset"))
      && is_error
           (model_catalog_gate (obj (dup info_fields "slug" (str "forged"))))
      && is_error
           (Catalog.deserialize_model_infos_with_legacy_base_json
              (J.Array
                 [
                   obj
                     (info_fields
                     @ [
                         ( "model_messages",
                           obj
                             [ ("instructions_template", str "hi") ] );
                       ]);
                   obj (dup info_fields "slug" (str "forged"));
                 ]))
      && is_ok (model_catalog_gate (obj info_fields))
      && List.length wiring_registry = 6 );
  ]

let check_count = List.length checks
