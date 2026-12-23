(* Model catalog types (OCCX-007 model info).
   Upstream: codex-rs/protocol/src/openai_models.rs.
   ModelInfo: fields the protocol layer itself needs are typed; the
   remaining catalog fields (guardian, model_messages, access programs,
   multi-agent hints, ...) are preserved verbatim in [extra] so catalog
   JSON round-trips. STUB: typed ModelMessages / GuardianModelPolicy /
   ModelAccessPrograms (openai_models.rs + submodules) - models track
   (OCCX-013). *)

module J = Codex_json
module Cfg = Codex_config_types
module Proto = Codex_protocol_types

let model_specialty_cyber = "cyber"
let speed_tier_fast = "fast"

(* InputModality (lowercase); default [text; image] *)
type input_modality = Modality_text | Modality_image | Modality_audio

let input_modality_to_string = function
  | Modality_text -> "text"
  | Modality_image -> "image"
  | Modality_audio -> "audio"

let input_modality_of_string = function
  | "text" -> Some Modality_text
  | "image" -> Some Modality_image
  | "audio" -> Some Modality_audio
  | _ -> None

let default_input_modalities = [ Modality_text; Modality_image ]

type reasoning_effort_preset = {
  effort : Cfg.reasoning_effort;
  description : string;
}

let reasoning_effort_preset_to_json p =
  J.obj
    [
      ("effort", J.some (Cfg.reasoning_effort_to_json p.effort));
      ("description", J.some (J.String p.description));
    ]

let reasoning_effort_preset_of_json j =
  let effort =
    match J.find "effort" j with
    | Some v -> (
        match Cfg.reasoning_effort_of_json v with Ok e -> e | Error _ -> Cfg.Effort_medium)
    | None -> Cfg.Effort_medium
  in
  { effort; description = Option.value (J.opt_string j "description") ~default:"" }

type model_upgrade = {
  id : string;
  migration_config_key : string;
  model_link : string option;
  upgrade_copy : string option;
  migration_markdown : string option;
  retirement_at : string option;
}

let model_upgrade_to_json u =
  J.obj
    [
      ("id", J.some (J.String u.id));
      ("migration_config_key", J.some (J.String u.migration_config_key));
      ( "model_link",
        J.some (Proto.opt_or_null (fun s -> J.String s) u.model_link) );
      ( "upgrade_copy",
        J.some (Proto.opt_or_null (fun s -> J.String s) u.upgrade_copy) );
      ( "migration_markdown",
        J.some (Proto.opt_or_null (fun s -> J.String s) u.migration_markdown) );
      ("retirement_at", J.opt (fun s -> J.String s) u.retirement_at);
    ]

let model_upgrade_of_json j =
  {
    id = Option.value (J.opt_string j "id") ~default:"";
    migration_config_key =
      Option.value (J.opt_string j "migration_config_key") ~default:"";
    model_link = J.opt_string j "model_link";
    upgrade_copy = J.opt_string j "upgrade_copy";
    migration_markdown = J.opt_string j "migration_markdown";
    retirement_at = J.opt_string j "retirement_at";
  }

type model_service_tier = { id : string; name : string; description : string }

let model_service_tier_to_json t =
  J.obj
    [
      ("id", J.some (J.String t.id));
      ("name", J.some (J.String t.name));
      ("description", J.some (J.String t.description));
    ]

let model_service_tier_of_json j =
  {
    id = Option.value (J.opt_string j "id") ~default:"";
    name = Option.value (J.opt_string j "name") ~default:"";
    description = Option.value (J.opt_string j "description") ~default:"";
  }

(* ModelVisibility (lowercase) *)
type model_visibility = Visibility_list | Visibility_hide | Visibility_none

let model_visibility_to_string = function
  | Visibility_list -> "list"
  | Visibility_hide -> "hide"
  | Visibility_none -> "none"

let model_visibility_of_string = function
  | "list" -> Visibility_list
  | "hide" -> Visibility_hide
  | _ -> Visibility_none

(* ConfigShellToolType (snake_case; aliases default/local/shell_command) *)
type config_shell_tool_type = Shell_unified_exec | Shell_disabled

let config_shell_tool_type_to_string = function
  | Shell_unified_exec -> "unified_exec"
  | Shell_disabled -> "disabled"

let config_shell_tool_type_of_string = function
  | "disabled" -> Shell_disabled
  | _ -> Shell_unified_exec

(* ApplyPatchToolType: only freeform *)
type apply_patch_tool_type = Apply_patch_freeform

(* WebSearchToolType (snake_case, default text) *)
type web_search_tool_type = Web_search_text | Web_search_text_and_image

let web_search_tool_type_to_string = function
  | Web_search_text -> "text"
  | Web_search_text_and_image -> "text_and_image"

(* TruncationPolicyConfig { mode: bytes|tokens, limit } *)
type truncation_mode = Truncation_bytes | Truncation_tokens

type truncation_policy_config = { mode : truncation_mode; limit : int64 }

let truncation_policy_bytes limit = { mode = Truncation_bytes; limit }
let truncation_policy_tokens limit = { mode = Truncation_tokens; limit }

let truncation_policy_config_to_json t =
  J.obj
    [
      ( "mode",
        J.some
          (J.String (match t.mode with Truncation_bytes -> "bytes" | Truncation_tokens -> "tokens")) );
      ("limit", J.some (J.int64 t.limit));
    ]

let truncation_policy_config_of_json j =
  {
    mode =
      (match J.opt_string j "mode" with
       | Some "tokens" -> Truncation_tokens
       | _ -> Truncation_bytes);
    limit = J.int64_or j "limit" 0L;
  }

let default_effective_context_window_percent = 95L

type model_info = {
  slug : string;
  display_name : string;
  description : string option;
  default_reasoning_level : Cfg.reasoning_effort option;
  supported_reasoning_levels : reasoning_effort_preset list;
  shell_type : config_shell_tool_type;
  visibility : model_visibility;
  supported_in_api : bool;
  priority : int64;
  additional_speed_tiers : string list;
  service_tiers : model_service_tier list;
  default_service_tier : string option;
  availability_nux : string option; (* {message} flattened *)
  upgrade : J.t option; (* ModelInfoUpgrade raw *)
  include_skills_usage_instructions : bool;
  include_plugin_usage_instructions : bool;
  include_apps_usage_instructions : bool; (* default true *)
  supports_reasoning_summary_parameter : bool; (* default true, skip if true *)
  default_reasoning_summary : Cfg.reasoning_summary;
  support_verbosity : bool;
  default_verbosity : Cfg.verbosity option;
  apply_patch_tool_type : apply_patch_tool_type option;
  web_search_tool_type : web_search_tool_type;
  truncation_policy : truncation_policy_config;
  supports_image_detail_original : bool;
  context_window : int64 option;
  max_context_window : int64 option;
  auto_compact_token_limit : int64 option;
  comp_hash : string option;
  effective_context_window_percent : int64; (* default 95 *)
  experimental_supported_tools : string list;
  input_modalities : input_modality list;
  supports_search_tool : bool;
  extra : (string * J.t) list;
}

let model_info_known_fields =
  [
    "slug";
    "display_name";
    "description";
    "default_reasoning_level";
    "supported_reasoning_levels";
    "shell_type";
    "visibility";
    "supported_in_api";
    "priority";
    "additional_speed_tiers";
    "service_tiers";
    "default_service_tier";
    "availability_nux";
    "upgrade";
    "include_skills_usage_instructions";
    "include_plugin_usage_instructions";
    "include_apps_usage_instructions";
    "supports_reasoning_summary_parameter";
    "default_reasoning_summary";
    "support_verbosity";
    "default_verbosity";
    "apply_patch_tool_type";
    "web_search_tool_type";
    "truncation_policy";
    "supports_image_detail_original";
    "context_window";
    "max_context_window";
    "auto_compact_token_limit";
    "comp_hash";
    "effective_context_window_percent";
    "experimental_supported_tools";
    "input_modalities";
    "supports_search_tool";
  ]

let model_info_to_json m =
  J.obj
    ([
       ("slug", J.some (J.String m.slug));
       ("display_name", J.some (J.String m.display_name));
       ( "description",
         J.some (Proto.opt_or_null (fun s -> J.String s) m.description) );
       ("default_reasoning_level", J.opt Cfg.reasoning_effort_to_json m.default_reasoning_level);
       ( "supported_reasoning_levels",
         J.some (J.Array (List.map reasoning_effort_preset_to_json m.supported_reasoning_levels)) );
       ("shell_type", J.some (J.String (config_shell_tool_type_to_string m.shell_type)));
       ("visibility", J.some (J.String (model_visibility_to_string m.visibility)));
       ("supported_in_api", J.some (J.Bool m.supported_in_api));
       ("priority", J.some (J.int64 m.priority));
       ( "additional_speed_tiers",
         J.some (J.Array (List.map (fun s -> J.String s) m.additional_speed_tiers)) );
       ("service_tiers", J.some (J.Array (List.map model_service_tier_to_json m.service_tiers)));
       ("default_service_tier", J.opt (fun s -> J.String s) m.default_service_tier);
       ( "availability_nux",
         J.some
           (Proto.opt_or_null
              (fun msg -> J.obj [ ("message", J.some (J.String msg)) ])
              m.availability_nux) );
       ("upgrade", J.some (Proto.opt_or_null (fun v -> v) m.upgrade));
       ( "include_skills_usage_instructions",
         J.some (J.Bool m.include_skills_usage_instructions) );
       ( "include_plugin_usage_instructions",
         J.some (J.Bool m.include_plugin_usage_instructions) );
       ( "include_apps_usage_instructions",
         J.some (J.Bool m.include_apps_usage_instructions) );
       ( "supports_reasoning_summary_parameter",
         if m.supports_reasoning_summary_parameter then None else J.some (J.Bool false) );
       ( "default_reasoning_summary",
         J.some (J.String (Cfg.reasoning_summary_to_string m.default_reasoning_summary)) );
       ("support_verbosity", J.some (J.Bool m.support_verbosity));
       ( "default_verbosity",
         J.some
           (Proto.opt_or_null
              (fun v -> J.String (Cfg.verbosity_to_string v))
              m.default_verbosity) );
       ( "apply_patch_tool_type",
         J.some
           (Proto.opt_or_null
              (fun Apply_patch_freeform -> J.String "freeform")
              m.apply_patch_tool_type) );
       ( "web_search_tool_type",
         J.some (J.String (web_search_tool_type_to_string m.web_search_tool_type)) );
       ("truncation_policy", J.some (truncation_policy_config_to_json m.truncation_policy));
       ( "supports_image_detail_original",
         J.some (J.Bool m.supports_image_detail_original) );
       ("context_window", J.opt (fun i -> J.int64 i) m.context_window);
       ("max_context_window", J.opt (fun i -> J.int64 i) m.max_context_window);
       ("auto_compact_token_limit", J.opt (fun i -> J.int64 i) m.auto_compact_token_limit);
       ("comp_hash", J.opt (fun s -> J.String s) m.comp_hash);
       ( "effective_context_window_percent",
         J.some (J.int64 m.effective_context_window_percent) );
       ( "experimental_supported_tools",
         J.some (J.Array (List.map (fun s -> J.String s) m.experimental_supported_tools)) );
       ( "input_modalities",
         J.some
           (J.Array
              (List.map (fun m -> J.String (input_modality_to_string m)) m.input_modalities)) );
       ("supports_search_tool", J.some (J.Bool m.supports_search_tool));
     ]
     @ List.map (fun (k, v) -> (k, J.some v)) m.extra)

let model_info_of_json j =
  Ok
    {
      slug = Option.value (J.opt_string j "slug") ~default:"";
      display_name = Option.value (J.opt_string j "display_name") ~default:"";
      description = J.opt_string j "description";
      default_reasoning_level =
        (match J.find "default_reasoning_level" j with
         | Some v -> (
             match Cfg.reasoning_effort_of_json v with Ok e -> Some e | Error _ -> None)
         | None -> None);
      supported_reasoning_levels =
        List.map reasoning_effort_preset_of_json (J.array_or j "supported_reasoning_levels");
      shell_type =
        config_shell_tool_type_of_string
          (Option.value (J.opt_string j "shell_type") ~default:"unified_exec");
      visibility =
        model_visibility_of_string
          (Option.value (J.opt_string j "visibility") ~default:"list");
      supported_in_api = J.bool_or j "supported_in_api" false;
      priority = J.int64_or j "priority" 0L;
      additional_speed_tiers = J.string_list j "additional_speed_tiers";
      service_tiers = List.map model_service_tier_of_json (J.array_or j "service_tiers");
      default_service_tier = J.opt_string j "default_service_tier";
      availability_nux =
        (match J.find "availability_nux" j with
         | Some nux -> J.opt_string nux "message"
         | None -> None);
      upgrade =
        (match J.find "upgrade" j with Some J.Null | None -> None | some -> some);
      include_skills_usage_instructions =
        J.bool_or j "include_skills_usage_instructions" false;
      include_plugin_usage_instructions =
        J.bool_or j "include_plugin_usage_instructions" false;
      include_apps_usage_instructions =
        J.bool_or j "include_apps_usage_instructions" true;
      supports_reasoning_summary_parameter =
        J.bool_or j "supports_reasoning_summary_parameter" true;
      default_reasoning_summary =
        (match J.opt_string j "default_reasoning_summary" with
         | Some s -> (
             match Cfg.reasoning_summary_of_string s with
             | Ok v -> v
             | Error _ -> Cfg.Summary_auto)
         | None -> Cfg.Summary_auto);
      support_verbosity = J.bool_or j "support_verbosity" false;
      default_verbosity =
        (match J.opt_string j "default_verbosity" with
         | Some s -> (
             match Cfg.verbosity_of_string s with Ok v -> Some v | Error _ -> None)
         | None -> None);
      apply_patch_tool_type =
        (match J.opt_string j "apply_patch_tool_type" with
         | Some "freeform" -> Some Apply_patch_freeform
         | _ -> None);
      web_search_tool_type =
        (match J.opt_string j "web_search_tool_type" with
         | Some "text_and_image" -> Web_search_text_and_image
         | _ -> Web_search_text);
      truncation_policy =
        truncation_policy_config_of_json
          (Option.value (J.find "truncation_policy" j) ~default:(J.Object []));
      supports_image_detail_original =
        J.bool_or j "supports_image_detail_original" false;
      context_window = J.opt_int64 j "context_window";
      max_context_window = J.opt_int64 j "max_context_window";
      auto_compact_token_limit = J.opt_int64 j "auto_compact_token_limit";
      comp_hash = J.opt_string j "comp_hash";
      effective_context_window_percent =
        J.int64_or j "effective_context_window_percent"
          default_effective_context_window_percent;
      experimental_supported_tools = J.string_list j "experimental_supported_tools";
      input_modalities =
        (match J.opt_array j "input_modalities" with
         | None -> default_input_modalities
         | Some xs ->
             List.filter_map
               (fun x ->
                 match J.as_string x with
                 | Some s -> input_modality_of_string s
                 | None -> None)
               xs);
      supports_search_tool = J.bool_or j "supports_search_tool" false;
      extra = Proto.extra_fields j model_info_known_fields;
    }

(* upstream ModelInfo::resolved_context_window / usable / auto_compact *)
let model_resolved_context_window m =
  match m.context_window with Some _ as v -> v | None -> m.max_context_window

let model_usable_context_window m =
  match model_resolved_context_window m with
  | None -> None
  | Some w ->
      Some (Int64.div (Int64.mul w m.effective_context_window_percent) 100L)

let model_auto_compact_token_limit m =
  let context_limit =
    match model_resolved_context_window m with
    | None -> None
    | Some w -> Some (Int64.div (Int64.mul w 9L) 10L)
  in
  match context_limit with
  | Some cl -> (
      match m.auto_compact_token_limit with
      | Some limit -> Some (min limit cl)
      | None -> Some cl)
  | None -> m.auto_compact_token_limit

(* ModelPreset (openai_models.rs) *)
type model_preset = {
  id : string;
  model : string;
  display_name : string;
  description : string;
  model_specialty : string option;
  default_reasoning_effort : Cfg.reasoning_effort;
  supported_reasoning_efforts : reasoning_effort_preset list;
  supports_personality : bool;
  additional_speed_tiers : string list;
  service_tiers : model_service_tier list;
  default_service_tier : string option;
  is_default : bool;
  upgrade : model_upgrade option;
  show_in_picker : bool;
  availability_nux : string option;
  supported_in_api : bool;
  input_modalities : input_modality list;
  extra : (string * J.t) list;
}

let model_preset_to_json p =
  J.obj
    ([
       ("id", J.some (J.String p.id));
       ("model", J.some (J.String p.model));
       ("display_name", J.some (J.String p.display_name));
       ("description", J.some (J.String p.description));
       ("model_specialty", J.opt (fun s -> J.String s) p.model_specialty);
       ("default_reasoning_effort", J.some (Cfg.reasoning_effort_to_json p.default_reasoning_effort));
       ( "supported_reasoning_efforts",
         J.some (J.Array (List.map reasoning_effort_preset_to_json p.supported_reasoning_efforts)) );
       ("supports_personality", J.some (J.Bool p.supports_personality));
       ( "additional_speed_tiers",
         J.some (J.Array (List.map (fun s -> J.String s) p.additional_speed_tiers)) );
       ("service_tiers", J.some (J.Array (List.map model_service_tier_to_json p.service_tiers)));
       ("default_service_tier", J.opt (fun s -> J.String s) p.default_service_tier);
       ("is_default", J.some (J.Bool p.is_default));
       ("upgrade", J.some (Proto.opt_or_null model_upgrade_to_json p.upgrade));
       ("show_in_picker", J.some (J.Bool p.show_in_picker));
       ( "availability_nux",
         J.some
           (Proto.opt_or_null
              (fun msg -> J.obj [ ("message", J.some (J.String msg)) ])
              p.availability_nux) );
       ("supported_in_api", J.some (J.Bool p.supported_in_api));
       ( "input_modalities",
         J.some
           (J.Array
              (List.map (fun m -> J.String (input_modality_to_string m)) p.input_modalities)) );
     ]
     @ List.map (fun (k, v) -> (k, J.some v)) p.extra)

let model_preset_of_json j =
  Ok
    {
      id = Option.value (J.opt_string j "id") ~default:"";
      model = Option.value (J.opt_string j "model") ~default:"";
      display_name = Option.value (J.opt_string j "display_name") ~default:"";
      description = Option.value (J.opt_string j "description") ~default:"";
      model_specialty = J.opt_string j "model_specialty";
      default_reasoning_effort =
        (match J.find "default_reasoning_effort" j with
         | Some v -> (
             match Cfg.reasoning_effort_of_json v with Ok e -> e | Error _ -> Cfg.Effort_medium)
         | None -> Cfg.Effort_medium);
      supported_reasoning_efforts =
        List.map reasoning_effort_preset_of_json (J.array_or j "supported_reasoning_efforts");
      supports_personality = J.bool_or j "supports_personality" false;
      additional_speed_tiers = J.string_list j "additional_speed_tiers";
      service_tiers = List.map model_service_tier_of_json (J.array_or j "service_tiers");
      default_service_tier = J.opt_string j "default_service_tier";
      is_default = J.bool_or j "is_default" false;
      upgrade =
        (match J.find "upgrade" j with
         | Some (J.Object _ as u) -> Some (model_upgrade_of_json u)
         | _ -> None);
      show_in_picker = J.bool_or j "show_in_picker" false;
      availability_nux =
        (match J.find "availability_nux" j with
         | Some nux -> J.opt_string nux "message"
         | None -> None);
      supported_in_api = J.bool_or j "supported_in_api" false;
      input_modalities =
        (match J.opt_array j "input_modalities" with
         | None -> default_input_modalities
         | Some xs ->
             List.filter_map
               (fun x ->
                 match J.as_string x with Some s -> input_modality_of_string s | None -> None)
               xs);
      extra =
        Proto.extra_fields j
          [
            "id";
            "model";
            "display_name";
            "description";
            "model_specialty";
            "default_reasoning_effort";
            "supported_reasoning_efforts";
            "supports_personality";
            "additional_speed_tiers";
            "service_tiers";
            "default_service_tier";
            "is_default";
            "upgrade";
            "show_in_picker";
            "availability_nux";
            "supported_in_api";
            "input_modalities";
          ];
    }
