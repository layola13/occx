(* Model-catalog precision corners (T2 protocol round 26;
   transcription only, no differential execution).

   Round-26 function-level census of the owning crates found
   the prompts crate fully named in this track (70/70 pub
   fns) and most openai_models methods present under
   model_-prefixed names in Codex_openai_models
   (model_usable_context_window, guardian_* helpers,
   persistent_turn_budget_effective_refresh, legacy-base
   serialize mirror). The genuinely unnamed remainder is
   transcribed here 1:1:

   - protocol/src/config_types.rs ServiceTier:
     request_value (Fast -> "priority", Flex -> "flex"),
     from_request_value ("fast"|"priority" -> Fast),
     SERVICE_TIER_DEFAULT_REQUEST_VALUE = "default".
   - protocol/src/openai_models.rs ModelPreset::
     supports_fast_mode, filter_by_auth,
     mark_default_by_picker_visibility; ModelInfo::
     supports_service_tier (Flex always supported),
     service_tier_for_request (explicit "default" and
     unsupported tiers drop to None);
     SkillCatalogLayout::is_grouped;
     PersistentCostBudget::effective_refresh_interval_
     seconds (the turn-budget twin already exists);
     deserialize_model_infos_with_legacy_base promotion +
     missing-template error wording; From<ModelInfo> for
     ModelPreset field mapping; test_model fixture shape.
   - Saturating arithmetic precision: usable_context_
     window upstream is saturating_mul then /100; the
     existing model_usable_context_window wraps on overflow.
     The saturating form is given here; auto_compact's
     (window * 9) / 10 is plain upstream arithmetic and is
     kept wrapping, matching the source exactly.

   Reuse (iron rule): every record type is
   Codex_openai_models unchanged, reasoning-effort and
   summary/verbosity types are Codex_config_types, JSON
   shape is Codex_json (ococ lib/json.ml). No dune
   dependency on the ococ library. Constants and error
   wording verbatim (copy-first). *)

module Models = Codex_openai_models
module Config = Codex_config_types
module J = Codex_json

open Models

(* ============================================================
   1. ServiceTier (config_types.rs) *)

type service_tier = Service_tier_fast | Service_tier_flex

let service_tier_default_request_value = "default"

let service_tier_request_value = function
  | Service_tier_fast -> "priority"
  | Service_tier_flex -> "flex"

let service_tier_from_request_value = function
  | "fast" | "priority" -> Some Service_tier_fast
  | "flex" -> Some Service_tier_flex
  | _ -> None

(* SPEED_TIER_FAST (openai_models.rs) is already
   Models.speed_tier_fast = "fast". *)

(* ============================================================
   2. ModelPreset / ModelInfo service-tier queries *)

(* ModelPreset::supports_fast_mode: a "priority" service
   tier or the legacy "fast" additional speed tier. *)
let model_preset_supports_fast_mode (preset : model_preset) =
  List.exists
    (fun (tier : model_service_tier) ->
       tier.id = service_tier_request_value Service_tier_fast)
    preset.service_tiers
  || List.exists (fun tier -> tier = speed_tier_fast) preset.additional_speed_tiers

(* ModelInfo::supports_service_tier: Flex is an API request
   option even when the catalog does not advertise it. *)
let model_info_supports_service_tier (info : model_info) service_tier =
  service_tier = service_tier_request_value Service_tier_flex
  || List.exists
       (fun (tier : model_service_tier) -> tier.id = service_tier)
       info.service_tiers

(* ModelInfo::service_tier_for_request: keep the requested
   tier only when it is not the explicit-default sentinel
   and the model supports it. *)
let model_info_service_tier_for_request (info : model_info) service_tier =
  match service_tier with
  | Some tier
    when tier <> service_tier_default_request_value
         && model_info_supports_service_tier info tier ->
      Some tier
  | _ -> None

(* ModelPreset::filter_by_auth: ChatGPT mode sees every
   model; otherwise only API-supported models. *)
let model_preset_filter_by_auth models chatgpt_mode =
  List.filter (fun preset -> chatgpt_mode || preset.supported_in_api) models

(* ModelPreset::mark_default_by_picker_visibility: clear
   every is_default, then the first picker-visible model
   wins; if none is picker-visible, the first model wins;
   an empty list stays empty. *)
let model_preset_mark_default_by_picker_visibility models =
  let cleared =
    List.map (fun preset -> { preset with is_default = false }) models
  in
  let default_index =
    let rec find i = function
      | [] -> None
      | preset :: rest ->
          if preset.show_in_picker then Some i else find (i + 1) rest
    in
    match find 0 cleared with
    | Some _ as found -> found
    | None -> if cleared = [] then None else Some 0
  in
  List.mapi
    (fun i preset ->
      if Some i = default_index then { preset with is_default = true }
      else preset)
    cleared

(* ============================================================
   3. SkillCatalogLayout / budget refresh precision *)

type skill_catalog_layout =
  | Skill_layout_legacy
  | Skill_layout_descriptions
  | Skill_layout_descriptions_and_names

let skill_catalog_layout_to_string = function
  | Skill_layout_legacy -> "legacy"
  | Skill_layout_descriptions -> "descriptions"
  | Skill_layout_descriptions_and_names -> "descriptions_and_names"

let skill_catalog_layout_of_string = function
  | "legacy" -> Some Skill_layout_legacy
  | "descriptions" -> Some Skill_layout_descriptions
  | "descriptions_and_names" -> Some Skill_layout_descriptions_and_names
  | _ -> None

(* SkillCatalogLayout::is_grouped *)
let skill_catalog_layout_is_grouped layout = layout <> Skill_layout_legacy

(* ModelInfo.skill_catalog_layout is the wire string in this
   track; absent means the Legacy default. *)
let model_info_skill_catalog_is_grouped (info : model_info) =
  match info.skill_catalog_layout with
  | None -> false
  | Some wire -> (
      match skill_catalog_layout_of_string wire with
      | Some layout -> skill_catalog_layout_is_grouped layout
      | None -> false)

(* PersistentCostBudget::effective_refresh_interval_seconds:
   zero or absent keeps the budget fixed (None). *)
let persistent_cost_budget_effective_refresh (budget : persistent_cost_budget) =
  match budget.refresh_interval_seconds with
  | Some seconds when seconds > 0L -> Some seconds
  | _ -> None

(* ============================================================
   4. Context-window arithmetic precision *)

let int64_saturating_mul a b =
  if a = 0L || b = 0L then 0L
  else if a > 0L && b > 0L && a > Int64.div Int64.max_int b then Int64.max_int
  else if a < 0L && b < 0L && a < Int64.div Int64.max_int b then Int64.max_int
  else if a > 0L && b < 0L && b < Int64.div Int64.min_int a then Int64.min_int
  else if a < 0L && b > 0L && a < Int64.div Int64.min_int b then Int64.min_int
  else Int64.mul a b

(* ModelInfo::usable_context_window, saturating form. *)
let model_info_usable_context_window (info : model_info) =
  match model_resolved_context_window info with
  | None -> None
  | Some window ->
      Some
        (Int64.div
           (int64_saturating_mul window info.effective_context_window_percent)
           100L)

(* ============================================================
   5. Legacy base_instructions promotion on deserialize *)

let model_messages_default : model_messages =
  { async_compaction = None;
    persistent_turn_budget = None;
    persistent_cost_budget = None;
    apps = None;
    plugins = None;
    content_filter_guidance = None;
    persistent_instructions = None;
    tools = None;
    instructions_template = None;
    approvals = None;
    collaboration_modes = None;
    auto_review = None;
    permissions = None;
    multi_agent = None;
    token_budget = None;
    guardian_v2 = None;
    confirmation_policies = None;
    intelligent_ui_instructions = None;
    extra = [] }

let model_info_instructions_template (info : model_info) =
  match info.model_messages with
  | Some messages -> messages.instructions_template
  | None -> None

(* deserialize_model_infos_with_legacy_base, record form:
   promote legacy base_instructions into
   model_messages.instructions_template only when no
   canonical template is present; a model with neither is
   a hard deserialize error with upstream wording. *)
let model_info_promote_legacy_base base_instructions (info : model_info) =
  let info =
    match base_instructions, model_info_instructions_template info with
    | Some base, None ->
        let messages =
          match info.model_messages with
          | Some messages -> messages
          | None -> model_messages_default
        in
        { info with
          model_messages =
            Some { messages with instructions_template = Some base } }
    | _ -> info
  in
  match model_info_instructions_template info with
  | Some _ -> Ok info
  | None ->
      Error
        (Printf.sprintf
           "model `%s` is missing both `base_instructions` and \
            `model_messages.instructions_template`"
           info.slug)

let deserialize_model_infos_with_legacy_base entries =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (base_instructions, info) :: rest -> (
        match model_info_promote_legacy_base base_instructions info with
        | Ok promoted -> go (promoted :: acc) rest
        | Error _ as err -> err)
  in
  go [] entries

(* JSON form: each entry is a ModelInfo object plus the
   deprecated top-level base_instructions field. *)
let deserialize_model_infos_with_legacy_base_json json =
  match json with
  | J.Array entries ->
      (* Vec<ModelInfoWithLegacyBaseInstructions> upstream: one
         malformed entry fails the whole catalog, never dropped
         (round 66). *)
      let rec go acc = function
        | [] -> deserialize_model_infos_with_legacy_base (List.rev acc)
        | entry :: rest -> (
            (* base_instructions is Option<CodexCachedStr>
               upstream: a wrong-typed value errors even when
               a canonical template is present. *)
            match J.find "base_instructions" entry with
            | Some (J.String _ | J.Null) | None -> (
                match model_info_of_json entry with
                | Ok info ->
                    go
                      ((J.opt_string entry "base_instructions", info) :: acc)
                      rest
                | Error _ as err -> err)
            | Some _ ->
                Error "model_info.base_instructions: expected string")
      in
      go [] entries
  | _ -> Error "model infos must be a JSON array"

(* ============================================================
   6. From<ModelInfo> for ModelPreset *)

(* Field mapping verbatim: id/model are the slug,
   description defaults empty, default reasoning falls back
   to ReasoningEffort::None, supports_personality is false,
   is_default false (highest-priority selection happens
   later), upgrade rekeys migration_config_key to the slug,
   show_in_picker is visibility == List. *)
let model_preset_of_model_info (info : model_info) : model_preset =
  { id = info.slug;
    model = info.slug;
    display_name = info.display_name;
    description = Option.value info.description ~default:"";
    model_specialty = info.model_specialty;
    default_reasoning_effort =
      Option.value info.default_reasoning_level ~default:Config.Effort_none;
    supported_reasoning_efforts = info.supported_reasoning_levels;
    supports_personality = false;
    additional_speed_tiers = info.additional_speed_tiers;
    service_tiers = info.service_tiers;
    default_service_tier = info.default_service_tier;
    available_access_programs = info.available_access_programs;
    is_default = false;
    upgrade =
      Option.map
        (fun (upgrade : model_info_upgrade) ->
          { Models.id = upgrade.model;
            migration_config_key = info.slug;
            model_link = None;
            upgrade_copy = None;
            migration_markdown = Some upgrade.migration_markdown;
            retirement_at = upgrade.retirement_at })
        info.upgrade;
    show_in_picker = info.visibility = Visibility_list;
    multi_agent_version = info.multi_agent_version;
    availability_nux = info.availability_nux;
    supported_in_api = info.supported_in_api;
    input_modalities = info.input_modalities;
    extra = [] }

(* ============================================================
   7. test_model fixture (openai_models.rs, pub(super)) *)

let test_model model_messages : model_info =
  { slug = "test-model";
    display_name = "Test Model";
    description = None;
    default_reasoning_level = None;
    supported_reasoning_levels = [];
    shell_type = Shell_unified_exec;
    visibility = Visibility_list;
    supported_in_api = true;
    priority = 1L;
    additional_speed_tiers = [];
    service_tiers = [];
    default_service_tier = None;
    availability_nux = None;
    upgrade = None;
    include_skills_usage_instructions = false;
    include_plugin_usage_instructions = false;
    include_apps_usage_instructions = false;
    supports_reasoning_summary_parameter = true;
    default_reasoning_summary = Config.Summary_auto;
    support_verbosity = false;
    default_verbosity = None;
    apply_patch_tool_type = None;
    web_search_tool_type = Web_search_text;
    truncation_policy = truncation_policy_bytes 10_000L;
    supports_image_detail_original = false;
    context_window = None;
    max_context_window = None;
    auto_compact_token_limit = None;
    comp_hash = None;
    effective_context_window_percent = default_effective_context_window_percent;
    experimental_supported_tools = [];
    input_modalities = default_input_modalities;
    supports_search_tool = false;
    guardian = None;
    available_access_programs = None;
    model_messages;
    skill_catalog_layout = None;
    defer_skill_tools = None;
    short_skill_tool_descriptions = None;
    deferred_message_user_tools = false;
    defer_environment_context = false;
    supports_experimental_context = false;
    use_responses_lite = false;
    supports_reasoning_effort_updates = false;
    node_repl_auto_review_required = false;
    node_repl_disabled = false;
    auto_review_model_override = None;
    model_specialty = None;
    tool_mode = None;
    multi_agent_version = None;
    multi_agent_reasoning_effort = None;
    multi_agent_tools_in_code_mode = None;
    code_mode_all_tools_schema = None;
    compress_skill_paths = None;
    model_etag = None;
    pathless_host_skills = None;
    injected_additional_context_keys = None;
    extra = [] }

(* ============================================================
   8. Catalog selection + effort resolution (round 5)
   openai_models/catalog_selection.rs and
   openai_models/reasoning_effort.rs, typed over ModelPreset /
   ModelInfo. *)

(* find_model: exact model name; hidden models remain
   selectable, but only picker-visible names are suggested on
   failure, in catalog order, capped at max_suggestions. *)
let find_model models requested max_suggestions =
  match List.find_opt (fun preset -> preset.model = requested) models with
  | Some preset -> Ok preset
  | None ->
      let rec take n = function
        | [] -> []
        | _ when n <= 0 -> []
        | x :: rest -> x :: take (n - 1) rest
      in
      Error
        (models
         |> List.filter (fun preset -> preset.show_in_picker)
         |> take max_suggestions
         |> List.map (fun preset -> preset.model))

(* ensure_reasoning_effort_supported: exact advertised effort
   only; the error lists every supported effort in order. *)
let ensure_reasoning_effort_supported model supported requested =
  if List.mem requested supported then Ok ()
  else
    Error
      (Printf.sprintf
         "Reasoning effort `%s` is not supported for model `%s`. \
          Supported reasoning efforts: %s"
         (Config.reasoning_effort_to_string requested)
         model
         (String.concat ", "
            (List.map Config.reasoning_effort_to_string supported)))

(* ModelInfo::resolve_reasoning_effort: Ultra resolves through
   the multi-agent override when it is advertised and not Ultra
   itself, else Max when advertised, else the last advertised
   non-Ultra level, else Medium. Persistent is sent as the
   custom "disabled" effort; every other effort is native. *)
let model_info_resolve_reasoning_effort (info : model_info) effort =
  match effort with
  | Config.Effort_ultra ->
      let levels =
        List.map (fun preset -> preset.effort) info.supported_reasoning_levels
      in
      let chosen =
        match info.multi_agent_reasoning_effort with
        | Some override
          when override <> Config.Effort_ultra && List.mem override levels ->
            Some override
        | _ -> (
            if List.mem Config.Effort_max levels then Some Config.Effort_max
            else
              List.find_opt
                (fun level -> level <> Config.Effort_ultra)
                (List.rev levels))
      in
      (match chosen with Some level -> level | None -> Config.Effort_medium)
  | Config.Effort_persistent -> Config.Effort_custom "disabled"
  | effort -> effort
