(* Completeness deepening round 68 (2026-12-26):
   model catalog strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shape: protocol/src/openai_models.rs
   ModelInfo / ModelsResponse (deserialize_model_infos_with_
   legacy_base, deserialize_optional_model_selector,
   deserialize_optional_rfc3339_timestamp) and models-manager
   cache.rs ModelsCacheEntry.  Earlier rounds transcribed
   Codex_models shaping and executed the models-manager layer;
   this module executes the serde strictness surface of the
   catalog decoder with negative probes: required vs Option
   vs defaulted fields, enum spellings, i32/i64 integer
   grammar, duplicated known fields, nested preset/tier/nux/
   upgrade/truncation structs, the legacy base_instructions
   promotion and its missing-template error, and the cache
   entry envelope.
   Deviations fixed this round: the decoder was fail-open --
   missing required fields defaulted, wrong-typed values and
   unknown enum spellings were silently dropped or defaulted,
   duplicated known fields kept the last value, selector
   fields kept unknown spellings, a catalog entry with
   neither base_instructions nor instructions_template was
   accepted, the cache envelope accepted a garbage
   fetched_at and wrong-typed etag/identity, and
   usable_context_window wrapped instead of saturating.
   Overlap registered only: shaping from Codex_models;
   nothing replaced.  DEMO web_search/default tool supply
   and the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module M = Codex_models
module J = Codex_json

let registry =
  [
    "minimal required fields decode";
    "defaults applied";
    "shell alias default";
    "shell alias shell_command";
    "shell disabled";
    "custom reasoning effort kept";
    "unknown field preserved in extra";
    "duplicated unknown field ignored";
    "option fields null decode none";
    "tool_mode unknown selector none";
    "multi_agent_version unknown selector none";
    "multi_agent_version v3 kept";
    "retirement_at garbage becomes none";
    "retirement_at non-string becomes none";
    "retirement_at offset normalized utc";
    "empty input modalities kept";
    "priority i32 bounds";
    "priority negative zero";
    "context window i64 max";
    "truncation limit negative kept";
    "missing slug rejected";
    "missing display_name rejected";
    "missing supported_reasoning_levels rejected";
    "missing shell_type rejected";
    "missing visibility rejected";
    "missing supported_in_api rejected";
    "missing priority rejected";
    "missing support_verbosity rejected";
    "missing truncation_policy rejected";
    "missing experimental_supported_tools rejected";
    "slug number rejected";
    "display_name null rejected";
    "levels object rejected";
    "shell_type number rejected";
    "supported_in_api string rejected";
    "priority string rejected";
    "priority fraction rejected";
    "priority exponent rejected";
    "priority i32 overflow rejected";
    "priority i32 underflow rejected";
    "truncation_policy string rejected";
    "experimental tools element number rejected";
    "shell_type unknown rejected";
    "shell_type case rejected";
    "visibility unknown rejected";
    "default summary unknown rejected";
    "web search unknown rejected";
    "skill layout unknown rejected";
    "default verbosity unknown rejected";
    "apply patch unknown rejected";
    "truncation mode unknown rejected";
    "input modality unknown rejected";
    "input modality element number rejected";
    "additional_speed_tiers null rejected";
    "service_tiers null rejected";
    "include_skills null rejected";
    "include_apps string rejected";
    "supports_summary_param null rejected";
    "default_summary null rejected";
    "web_search null rejected";
    "effective percent fraction rejected";
    "effective percent string rejected";
    "input_modalities null rejected";
    "use_responses_lite number rejected";
    "description number rejected";
    "default_reasoning number rejected";
    "default_reasoning empty rejected";
    "defer_skill_tools string rejected";
    "default_verbosity number rejected";
    "apply_patch number rejected";
    "context_window fraction rejected";
    "context_window string rejected";
    "context_window i64 overflow rejected";
    "auto_review_override number rejected";
    "multi_agent_effort empty rejected";
    "multi_agent_tools string rejected";
    "injected keys string rejected";
    "injected keys element rejected";
    "guardian string rejected";
    "access programs number rejected";
    "model_messages string rejected";
    "tool_mode number selector rejected";
    "multi_agent_version bool selector rejected";
    "preset missing effort rejected";
    "preset missing description rejected";
    "preset empty effort rejected";
    "preset non-object rejected";
    "preset duplicate effort rejected";
    "preset unknown field ignored";
    "tier missing id rejected";
    "tier missing description rejected";
    "tier duplicate id rejected";
    "tier non-object rejected";
    "nux missing message rejected";
    "nux message number rejected";
    "nux duplicate message rejected";
    "upgrade missing model rejected";
    "upgrade missing markdown rejected";
    "upgrade duplicate model rejected";
    "truncation missing mode rejected";
    "truncation missing limit rejected";
    "truncation limit fraction rejected";
    "truncation duplicate mode rejected";
    "truncation unknown field ignored";
    "duplicate slug rejected";
    "duplicate priority rejected";
    "duplicate description rejected";
    "entry array rejected";
    "entry string rejected";
    "entry null rejected";
    "response empty models ok";
    "response missing models rejected";
    "response models object rejected";
    "response duplicate models rejected";
    "response unknown top field ignored";
    "response non-object rejected";
    "legacy entry without template or base rejected";
    "legacy base_instructions promoted";
    "canonical template wins over base";
    "legacy base null without template rejected";
    "legacy base number rejected";
    "legacy base duplicate rejected";
    "template null promoted from base";
    "template number rejected";
    "second bad entry rejects response";
    "cache entry valid";
    "cache missing fetched_at rejected";
    "cache fetched_at garbage rejected";
    "cache fetched_at number rejected";
    "cache etag number rejected";
    "cache duplicate etag rejected";
    "cache missing models rejected";
    "cache entry without template rejected";
    "usable window saturating multiply";
    "resolved window falls back to max";
    "auto compact clamps to ninety percent";
    "bundled catalog decodes";
    "bundled roundtrip through to_json";
    "bundled response reparse with legacy base";
    "bundled visible sorted by priority";
  ]

let registry_count = List.length registry

let base_fields =
  [
    ("slug", J.str "probe-model");
    ("display_name", J.str "Probe");
    ("supported_reasoning_levels", J.arr []);
    ("shell_type", J.str "unified_exec");
    ("visibility", J.str "list");
    ("supported_in_api", J.bool true);
    ("priority", J.int 1);
    ("support_verbosity", J.bool false);
    ( "truncation_policy",
      J.obj [ ("mode", J.str "bytes"); ("limit", J.int 10000) ] );
    ("experimental_supported_tools", J.arr []);
  ]

let base = J.obj base_fields

let set_on name value = function
  | J.Obj fields ->
      J.Obj
        ((name, value)
        :: List.filter (fun (k, _) -> k <> name) fields)
  | other -> other

let set name value = set_on name value base

let drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) base_fields)

let add_on name value = function
  | J.Obj fields -> J.Obj (fields @ [ (name, value) ])
  | other -> other

let add name value = add_on name value base

let upgrade_with retirement =
  J.obj
    [
      ("model", J.str "next");
      ("migration_markdown", J.str "move");
      ("retirement_at", retirement);
    ]

let with_template text =
  set "model_messages"
    (J.obj [ ("instructions_template", J.str text) ])

let resp entries = J.obj [ ("models", J.arr entries) ]

let cache_fields =
  [
    ("fetched_at", J.str "2026-12-26T00:00:00Z");
    ("models", J.arr [ with_template "text" ]);
  ]

let cache_base = J.obj cache_fields

let cache_set name value = set_on name value cache_base

let cache_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) cache_fields)

let cache_add name value = add_on name value cache_base

let is_ok j = Result.is_ok (M.model_info_of_json j)
let is_err j = Result.is_error (M.model_info_of_json j)

let ok_val pred j =
  match M.model_info_of_json j with Ok m -> pred m | Error _ -> false

let resp_ok j = Result.is_ok (M.models_response_of_json j)
let resp_err j = Result.is_error (M.models_response_of_json j)

let resp_val pred j =
  match M.models_response_of_json j with
  | Ok ms -> pred ms
  | Error _ -> false

let cache_ok j = Result.is_ok (M.cache_entry_of_json j)
let cache_err j = Result.is_error (M.cache_entry_of_json j)

let production_agrees () =
  (is_ok base)
  && (ok_val (fun m -> m.M.visibility = M.List && m.M.effective_context_window_percent = 95L && m.M.include_apps_usage_instructions && m.M.supports_reasoning_summary_parameter && m.M.default_reasoning_summary = M.Summary_auto && m.M.web_search_tool_type = M.Web_search_text && m.M.input_modalities = [ M.Text; M.Image ]) base)
  && (ok_val (fun m -> m.M.shell_type = M.Unified_exec) (set "shell_type" (J.str "default")))
  && (ok_val (fun m -> m.M.shell_type = M.Unified_exec) (set "shell_type" (J.str "shell_command")))
  && (ok_val (fun m -> m.M.shell_type = M.Shell_disabled) (set "shell_type" (J.str "disabled")))
  && (ok_val (fun m -> m.M.default_reasoning_level = Some (M.Custom "turbo")) (set "default_reasoning_level" (J.str "turbo")))
  && (ok_val (fun m -> m.M.extra = [ ("future_field", J.int 7) ]) (add "future_field" (J.int 7)))
  && (is_ok (add "future_field" (J.int 1) |> fun j -> match j with J.Obj f -> J.Obj (f @ [ ("future_field", J.int 2) ]) | _ -> j))
  && (ok_val (fun m -> m.M.description = None && m.M.context_window = None && m.M.tool_mode = None) (set "description" J.null |> set_on "context_window" J.null |> set_on "tool_mode" J.null))
  && (ok_val (fun m -> m.M.tool_mode = None) (set "tool_mode" (J.str "future_mode")))
  && (ok_val (fun m -> m.M.multi_agent_version = None) (set "multi_agent_version" (J.str "v9")))
  && (ok_val (fun m -> m.M.multi_agent_version = Some "v3") (set "multi_agent_version" (J.str "v3")))
  && (ok_val (fun m -> match m.M.upgrade with Some u -> u.M.retirement_at = None | None -> false) (set "upgrade" (upgrade_with (J.str "soon"))))
  && (ok_val (fun m -> match m.M.upgrade with Some u -> u.M.retirement_at = None | None -> false) (set "upgrade" (upgrade_with (J.int 5))))
  && (ok_val (fun m -> match m.M.upgrade with Some u -> u.M.retirement_at = Some "2027-01-01T00:00:00Z" | None -> false) (set "upgrade" (upgrade_with (J.str "2027-01-01T02:00:00+02:00"))))
  && (ok_val (fun m -> m.M.input_modalities = []) (set "input_modalities" (J.arr [])))
  && (is_ok (set "priority" (J.Num "2147483647")) && is_ok (set "priority" (J.Num "-2147483648")))
  && (ok_val (fun m -> m.M.priority = 0) (set "priority" (J.Num "-0")))
  && (is_ok (set "context_window" (J.Num "9223372036854775807")))
  && (is_ok (set "truncation_policy" (J.obj [ ("mode", J.str "tokens"); ("limit", J.int (-5)) ])))
  && (is_err (drop "slug"))
  && (is_err (drop "display_name"))
  && (is_err (drop "supported_reasoning_levels"))
  && (is_err (drop "shell_type"))
  && (is_err (drop "visibility"))
  && (is_err (drop "supported_in_api"))
  && (is_err (drop "priority"))
  && (is_err (drop "support_verbosity"))
  && (is_err (drop "truncation_policy"))
  && (is_err (drop "experimental_supported_tools"))
  && (is_err (set "slug" (J.int 1)))
  && (is_err (set "display_name" (J.null)))
  && (is_err (set "supported_reasoning_levels" (J.obj [])))
  && (is_err (set "shell_type" (J.int 1)))
  && (is_err (set "supported_in_api" (J.str "yes")))
  && (is_err (set "priority" (J.str "1")))
  && (is_err (set "priority" (J.Num "1.0")))
  && (is_err (set "priority" (J.Num "1e2")))
  && (is_err (set "priority" (J.Num "2147483648")))
  && (is_err (set "priority" (J.Num "-2147483649")))
  && (is_err (set "truncation_policy" (J.str "bytes")))
  && (is_err (set "experimental_supported_tools" (J.arr [ J.int 1 ])))
  && (is_err (set "shell_type" (J.str "zsh")))
  && (is_err (set "shell_type" (J.str "Unified_Exec")))
  && (is_err (set "visibility" (J.str "shown")))
  && (is_err (set "default_reasoning_summary" (J.str "brief")))
  && (is_err (set "web_search_tool_type" (J.str "video")))
  && (is_err (set "skill_catalog_layout" (J.str "tree")))
  && (is_err (set "default_verbosity" (J.str "terse")))
  && (is_err (set "apply_patch_tool_type" (J.str "diff")))
  && (is_err (set "truncation_policy" (J.obj [ ("mode", J.str "chars"); ("limit", J.int 1) ])))
  && (is_err (set "input_modalities" (J.arr [ J.str "video" ])))
  && (is_err (set "input_modalities" (J.arr [ J.int 1 ])))
  && (is_err (set "additional_speed_tiers" (J.null)))
  && (is_err (set "service_tiers" (J.null)))
  && (is_err (set "include_skills_usage_instructions" (J.null)))
  && (is_err (set "include_apps_usage_instructions" (J.str "yes")))
  && (is_err (set "supports_reasoning_summary_parameter" (J.null)))
  && (is_err (set "default_reasoning_summary" (J.null)))
  && (is_err (set "web_search_tool_type" (J.null)))
  && (is_err (set "effective_context_window_percent" (J.Num "95.0")))
  && (is_err (set "effective_context_window_percent" (J.str "95")))
  && (is_err (set "input_modalities" (J.null)))
  && (is_err (set "use_responses_lite" (J.int 0)))
  && (is_err (set "description" (J.int 1)))
  && (is_err (set "default_reasoning_level" (J.int 1)))
  && (is_err (set "default_reasoning_level" (J.str "")))
  && (is_err (set "defer_skill_tools" (J.str "yes")))
  && (is_err (set "default_verbosity" (J.int 1)))
  && (is_err (set "apply_patch_tool_type" (J.int 1)))
  && (is_err (set "context_window" (J.Num "1.5")))
  && (is_err (set "context_window" (J.str "100")))
  && (is_err (set "context_window" (J.Num "9223372036854775808")))
  && (is_err (set "auto_review_model_override" (J.int 1)))
  && (is_err (set "multi_agent_reasoning_effort" (J.str "")))
  && (is_err (set "multi_agent_tools_in_code_mode" (J.str "yes")))
  && (is_err (set "injected_additional_context_keys" (J.str "k")))
  && (is_err (set "injected_additional_context_keys" (J.arr [ J.int 1 ])))
  && (is_err (set "guardian" (J.str "strict")))
  && (is_err (set "available_access_programs" (J.int 1)))
  && (is_err (set "model_messages" (J.str "hi")))
  && (is_err (set "tool_mode" (J.int 1)))
  && (is_err (set "multi_agent_version" (J.bool true)))
  && (is_err (set "supported_reasoning_levels" (J.arr [ J.obj [ ("description", J.str "d") ] ])))
  && (is_err (set "supported_reasoning_levels" (J.arr [ J.obj [ ("effort", J.str "low") ] ])))
  && (is_err (set "supported_reasoning_levels" (J.arr [ J.obj [ ("effort", J.str ""); ("description", J.str "d") ] ])))
  && (is_err (set "supported_reasoning_levels" (J.arr [ J.str "low" ])))
  && (is_err (set "supported_reasoning_levels" (J.arr [ J.obj [ ("effort", J.str "low"); ("effort", J.str "high"); ("description", J.str "d") ] ])))
  && (is_ok (set "supported_reasoning_levels" (J.arr [ J.obj [ ("effort", J.str "low"); ("description", J.str "d"); ("future", J.int 1) ] ])))
  && (is_err (set "service_tiers" (J.arr [ J.obj [ ("name", J.str "n"); ("description", J.str "d") ] ])))
  && (is_err (set "service_tiers" (J.arr [ J.obj [ ("id", J.str "i"); ("name", J.str "n") ] ])))
  && (is_err (set "service_tiers" (J.arr [ J.obj [ ("id", J.str "i"); ("id", J.str "j"); ("name", J.str "n"); ("description", J.str "d") ] ])))
  && (is_err (set "service_tiers" (J.arr [ J.str "fast" ])))
  && (is_err (set "availability_nux" (J.obj [])))
  && (is_err (set "availability_nux" (J.obj [ ("message", J.int 1) ])))
  && (is_err (set "availability_nux" (J.obj [ ("message", J.str "a"); ("message", J.str "b") ])))
  && (is_err (set "upgrade" (J.obj [ ("migration_markdown", J.str "m") ])))
  && (is_err (set "upgrade" (J.obj [ ("model", J.str "x") ])))
  && (is_err (set "upgrade" (J.obj [ ("model", J.str "x"); ("model", J.str "y"); ("migration_markdown", J.str "m") ])))
  && (is_err (set "truncation_policy" (J.obj [ ("limit", J.int 1) ])))
  && (is_err (set "truncation_policy" (J.obj [ ("mode", J.str "bytes") ])))
  && (is_err (set "truncation_policy" (J.obj [ ("mode", J.str "bytes"); ("limit", J.Num "1.0") ])))
  && (is_err (set "truncation_policy" (J.obj [ ("mode", J.str "bytes"); ("mode", J.str "tokens"); ("limit", J.int 1) ])))
  && (is_ok (set "truncation_policy" (J.obj [ ("mode", J.str "bytes"); ("limit", J.int 1); ("future", J.bool true) ])))
  && (is_err (add "slug" (J.str "other")))
  && (is_err (add "priority" (J.int 9)))
  && (is_err (add "description" J.null |> add_on "description" (J.str "x")))
  && (is_err (J.arr []))
  && (is_err (J.str "model"))
  && (is_err J.null)
  && (resp_ok (J.obj [ ("models", J.arr []) ]))
  && (resp_err (J.obj []))
  && (resp_err (J.obj [ ("models", J.obj []) ]))
  && (resp_err (J.obj [ ("models", J.arr []); ("models", J.arr []) ]))
  && (resp_ok (J.obj [ ("models", J.arr []); ("future", J.int 1) ]))
  && (resp_err (J.arr []))
  && (resp_err (resp [ base ]))
  && (resp_val (fun ms -> match ms with [ m ] -> M.instructions_template m = Some "legacy text" | _ -> false) (resp [ add "base_instructions" (J.str "legacy text") ]))
  && (resp_val (fun ms -> match ms with [ m ] -> M.instructions_template m = Some "canonical" | _ -> false) (resp [ with_template "canonical" |> add_on "base_instructions" (J.str "legacy") ]))
  && (resp_err (resp [ add "base_instructions" J.null ]))
  && (resp_err (resp [ add "base_instructions" (J.int 1) ]))
  && (resp_err (resp [ add "base_instructions" (J.str "a") |> add_on "base_instructions" (J.str "b") ]))
  && (resp_val (fun ms -> match ms with [ m ] -> M.instructions_template m = Some "legacy" | _ -> false) (resp [ set "model_messages" (J.obj [ ("instructions_template", J.null) ]) |> add_on "base_instructions" (J.str "legacy") ]))
  && (resp_err (resp [ set "model_messages" (J.obj [ ("instructions_template", J.int 1) ]) ]))
  && (resp_err (resp [ with_template "ok"; drop "slug" ]))
  && (cache_ok cache_base)
  && (cache_err (cache_drop "fetched_at"))
  && (cache_err (cache_set "fetched_at" (J.str "yesterday")))
  && (cache_err (cache_set "fetched_at" (J.int 1)))
  && (cache_err (cache_set "etag" (J.int 1)))
  && (cache_err (cache_add "etag" (J.str "x") |> add_on "etag" (J.str "y")))
  && (cache_err (cache_drop "models"))
  && (cache_err (cache_set "models" (J.arr [ base ])))
  && (ok_val (fun m -> M.usable_context_window m = Some (Int64.div Int64.max_int 100L)) (set "context_window" (J.Num "9223372036854775807") |> set_on "effective_context_window_percent" (J.int 200)))
  && (ok_val (fun m -> M.resolved_context_window m = Some 500L) (set "max_context_window" (J.int 500)))
  && (ok_val (fun m -> M.auto_compact_token_limit m = Some 900L) (set "context_window" (J.int 1000) |> set_on "auto_compact_token_limit" (J.int 5000)))
  && (match M.bundled_models () with Ok (_ :: _) -> true | _ -> false)
  && (match M.bundled_models () with Ok ms -> List.for_all (fun m -> match M.model_info_of_json (M.model_info_to_json m) with Ok m2 -> m2.M.slug = m.M.slug | Error _ -> false) ms | Error _ -> false)
  && (match M.bundled_models () with Ok ms -> (match M.models_response_of_json (M.models_response_to_json ms) with Ok ms2 -> List.length ms2 = List.length ms | Error _ -> false) | Error _ -> false)
  && (match M.bundled_models () with Ok ms -> (match M.visible_models ms with first :: _ -> first.M.priority = 1 | [] -> false) | Error _ -> false)
