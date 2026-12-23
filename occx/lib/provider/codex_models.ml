(* OCCX-013 model catalog (minimal).
   Upstream: protocol/src/openai_models.rs (ModelInfo and friends,
   ModelsResponse), models-manager/src/{lib,cache,etag,manager}.rs
   (bundled catalog, models_cache.json, RefreshStrategy),
   codex-api/src/endpoint/models.rs (GET models?client_version=).
   Bundled data: codex_models_data.ml + models.json copied as-is
   from models-manager/models.json (ALIGNMENT 8-8).
   Remote refresh execution is Codex_models_refresh; the
   strategy/cache/etag logic here is transcribed. *)

module J = Codex_json
module U = Codex_encoding_utilities

let model_specialty_cyber = "cyber"
let speed_tier_fast = "fast"
let model_cache_file = "models_cache.json"
let default_model_cache_ttl_seconds = 300

(* ---------- enums (protocol/src/openai_models.rs) ---------- *)

type reasoning_effort =
  | Effort_none
  | Minimal
  | Low
  | Medium
  | High
  | X_high
  | Max
  | Ultra
  | Persistent
  | Custom of string

let reasoning_effort_to_string = function
  | Effort_none -> "none"
  | Minimal -> "minimal"
  | Low -> "low"
  | Medium -> "medium"
  | High -> "high"
  | X_high -> "xhigh"
  | Max -> "max"
  | Ultra -> "ultra"
  | Persistent -> "persistent"
  | Custom s -> s

let reasoning_effort_of_string = function
  | "none" -> Ok Effort_none
  | "minimal" -> Ok Minimal
  | "low" -> Ok Low
  | "medium" -> Ok Medium
  | "high" -> Ok High
  | "xhigh" -> Ok X_high
  | "max" -> Ok Max
  | "ultra" -> Ok Ultra
  | "persistent" -> Ok Persistent
  | "" -> Error "reasoning_effort must not be empty"
  | s -> Ok (Custom s)

type input_modality = Text | Image | Audio

let input_modality_to_string = function
  | Text -> "text"
  | Image -> "image"
  | Audio -> "audio"

let input_modality_of_string = function
  | "text" -> Some Text
  | "image" -> Some Image
  | "audio" -> Some Audio
  | _ -> None

let default_input_modalities = [ Text; Image ]

type model_visibility = List | Hide | Visibility_none

let model_visibility_to_string = function
  | List -> "list"
  | Hide -> "hide"
  | Visibility_none -> "none"

let model_visibility_of_string = function
  | "list" -> Some List
  | "hide" -> Some Hide
  | "none" -> Some Visibility_none
  | _ -> None

(* ConfigShellToolType: unified_exec, aliases default/local/shell_command *)
type shell_tool_type = Unified_exec | Shell_disabled

let shell_tool_type_to_string = function
  | Unified_exec -> "unified_exec"
  | Shell_disabled -> "disabled"

let shell_tool_type_of_string = function
  | "unified_exec" | "default" | "local" | "shell_command" ->
      Some Unified_exec
  | "disabled" -> Some Shell_disabled
  | _ -> None

type apply_patch_tool_type = Freeform

let apply_patch_tool_type_to_string Freeform = "freeform"

let apply_patch_tool_type_of_string = function
  | "freeform" -> Some Freeform
  | _ -> None

type web_search_tool_type = Web_search_text | Web_search_text_and_image

let web_search_tool_type_to_string = function
  | Web_search_text -> "text"
  | Web_search_text_and_image -> "text_and_image"

let web_search_tool_type_of_string = function
  | "text" -> Some Web_search_text
  | "text_and_image" -> Some Web_search_text_and_image
  | _ -> None

type truncation_mode = Bytes | Tokens

let truncation_mode_to_string = function Bytes -> "bytes" | Tokens -> "tokens"

let truncation_mode_of_string = function
  | "bytes" -> Some Bytes
  | "tokens" -> Some Tokens
  | _ -> None

type tool_mode = Direct | Code_mode | Code_mode_only

let tool_mode_to_string = function
  | Direct -> "direct"
  | Code_mode -> "code_mode"
  | Code_mode_only -> "code_mode_only"

let tool_mode_of_string = function
  | "direct" -> Some Direct
  | "code_mode" -> Some Code_mode
  | "code_mode_only" -> Some Code_mode_only
  | _ -> None

(* ReasoningSummary (protocol/src/config_types.rs), also the
   default_reasoning_summary field type. *)
type reasoning_summary = Summary_auto | Concise | Detailed | Summary_none

let reasoning_summary_to_string = function
  | Summary_auto -> "auto"
  | Concise -> "concise"
  | Detailed -> "detailed"
  | Summary_none -> "none"

let reasoning_summary_of_string = function
  | "auto" -> Some Summary_auto
  | "concise" -> Some Concise
  | "detailed" -> Some Detailed
  | "none" -> Some Summary_none
  | _ -> None

(* Verbosity (protocol/src/config_types.rs) *)
type verbosity = Verbosity_low | Verbosity_medium | Verbosity_high

let verbosity_to_string = function
  | Verbosity_low -> "low"
  | Verbosity_medium -> "medium"
  | Verbosity_high -> "high"

let verbosity_of_string = function
  | "low" -> Some Verbosity_low
  | "medium" -> Some Verbosity_medium
  | "high" -> Some Verbosity_high
  | _ -> None

type skill_catalog_layout = Legacy | Descriptions | Descriptions_and_names

let skill_catalog_layout_to_string = function
  | Legacy -> "legacy"
  | Descriptions -> "descriptions"
  | Descriptions_and_names -> "descriptions_and_names"

let skill_catalog_layout_of_string = function
  | "legacy" -> Some Legacy
  | "descriptions" -> Some Descriptions
  | "descriptions_and_names" -> Some Descriptions_and_names
  | _ -> None

(* ---------- nested structs ---------- *)

type reasoning_effort_preset = {
  effort : reasoning_effort;
  description : string;
}

type model_availability_nux = { message : string }

type model_service_tier = { id : string; name : string; description : string }

type model_info_upgrade = {
  model : string;
  migration_markdown : string;
  retirement_at : string option;
}

type truncation_policy = { mode : truncation_mode; limit : int64 }

(* ---------- ModelInfo ----------
   Field list verbatim from protocol/src/openai_models.rs
   ModelInfo, in declaration order. Deeply nested policy/message
   payloads (guardian, available_access_programs, model_messages)
   are kept as raw JSON in this pass; instructions_template is
   extracted because request building needs it. Unknown wire
   fields (e.g. prefer_websockets, minimal_client_version in the
   bundled catalog, which serde ignores upstream) are preserved
   in [extra] so catalog round-trips lose nothing. *)

type model_info = {
  guardian : J.t option;
  slug : string;
  display_name : string;
  description : string option;
  default_reasoning_level : reasoning_effort option;
  supported_reasoning_levels : reasoning_effort_preset list;
  shell_type : shell_tool_type;
  visibility : model_visibility;
  supported_in_api : bool;
  priority : int;
  additional_speed_tiers : string list;
  service_tiers : model_service_tier list;
  default_service_tier : string option;
  available_access_programs : J.t option;
  availability_nux : model_availability_nux option;
  upgrade : model_info_upgrade option;
  model_messages : J.t option;
  skill_catalog_layout : skill_catalog_layout option;
  defer_skill_tools : bool option;
  short_skill_tool_descriptions : bool option;
  include_skills_usage_instructions : bool;
  include_plugin_usage_instructions : bool;
  include_apps_usage_instructions : bool;
  supports_reasoning_summary_parameter : bool;
  default_reasoning_summary : reasoning_summary;
  support_verbosity : bool;
  default_verbosity : verbosity option;
  apply_patch_tool_type : apply_patch_tool_type option;
  web_search_tool_type : web_search_tool_type;
  truncation_policy : truncation_policy;
  supports_image_detail_original : bool;
  context_window : int64 option;
  max_context_window : int64 option;
  auto_compact_token_limit : int64 option;
  comp_hash : string option;
  effective_context_window_percent : int64;
  experimental_supported_tools : string list;
  input_modalities : input_modality list;
  supports_search_tool : bool;
  deferred_message_user_tools : bool;
  defer_environment_context : bool;
  supports_experimental_context : bool;
  use_responses_lite : bool;
  supports_reasoning_effort_updates : bool;
  node_repl_auto_review_required : bool;
  node_repl_disabled : bool;
  auto_review_model_override : string option;
  model_specialty : string option;
  tool_mode : tool_mode option;
  multi_agent_version : string option;
  multi_agent_reasoning_effort : reasoning_effort option;
  multi_agent_tools_in_code_mode : bool option;
  code_mode_all_tools_schema : bool option;
  compress_skill_paths : bool option;
  model_etag : string option;
  pathless_host_skills : bool option;
  injected_additional_context_keys : string list option;
  extra : (string * J.t) list;
}

let known_fields =
  [
    "guardian"; "slug"; "display_name"; "description";
    "default_reasoning_level"; "supported_reasoning_levels"; "shell_type";
    "visibility"; "supported_in_api"; "priority"; "additional_speed_tiers";
    "service_tiers"; "default_service_tier"; "available_access_programs";
    "availability_nux"; "upgrade"; "model_messages";
    "skill_catalog_layout"; "defer_skill_tools";
    "short_skill_tool_descriptions"; "include_skills_usage_instructions";
    "include_plugin_usage_instructions"; "include_apps_usage_instructions";
    "supports_reasoning_summary_parameter"; "default_reasoning_summary";
    "support_verbosity"; "default_verbosity"; "apply_patch_tool_type";
    "web_search_tool_type"; "truncation_policy";
    "supports_image_detail_original"; "context_window";
    "max_context_window"; "auto_compact_token_limit"; "comp_hash";
    "effective_context_window_percent"; "experimental_supported_tools";
    "input_modalities"; "supports_search_tool";
    "deferred_message_user_tools"; "defer_environment_context";
    "supports_experimental_context"; "use_responses_lite";
    "supports_reasoning_effort_updates"; "node_repl_auto_review_required";
    "node_repl_disabled"; "auto_review_model_override"; "model_specialty";
    "tool_mode"; "multi_agent_version"; "multi_agent_reasoning_effort";
    "multi_agent_tools_in_code_mode"; "code_mode_all_tools_schema";
    "compress_skill_paths"; "model_etag"; "pathless_host_skills";
    "injected_additional_context_keys"; "base_instructions";
  ]

let strings_of_json j =
  match j with
  | Some (J.Arr xs) -> List.filter_map J.as_string xs
  | _ -> []

let model_info_of_json j =
  let str_opt k = J.get_string k j in
  let bool_or k default = Option.value (J.get_bool k j) ~default in
  match (J.get_string "slug" j, J.get_string "display_name" j) with
  | None, _ -> Error "model entry missing slug"
  | _, None -> Error "model entry missing display_name"
  | Some slug, Some display_name ->
      let model_messages =
        match J.get "model_messages" j with
        | Some J.Null -> None
        | other -> other
      in
      (* legacy base_instructions promotion
         (deserialize_model_infos_with_legacy_base) *)
      let model_messages =
        match (model_messages, J.get_string "base_instructions" j) with
        | Some (J.Obj fields), Some base
          when not (List.mem_assoc "instructions_template" fields) ->
            Some (J.Obj (fields @ [ ("instructions_template", J.str base) ]))
        | None, Some base ->
            Some (J.obj [ ("instructions_template", J.str base) ])
        | other, _ -> other
      in
      Ok
        {
          guardian =
            (match J.get "guardian" j with
            | Some J.Null -> None
            | other -> other);
          slug;
          display_name;
          description = str_opt "description";
          default_reasoning_level =
            Option.bind (str_opt "default_reasoning_level") (fun s ->
                match reasoning_effort_of_string s with
                | Ok e -> Some e
                | Error _ -> None);
          supported_reasoning_levels =
            (match J.get_list "supported_reasoning_levels" j with
            | Some xs ->
                List.filter_map
                  (fun x ->
                    match
                      ( J.get_string "effort" x,
                        J.get_string "description" x )
                    with
                    | Some e, Some d -> (
                        match reasoning_effort_of_string e with
                        | Ok effort -> Some { effort; description = d }
                        | Error _ -> None)
                    | _ -> None)
                  xs
            | None -> []);
          shell_type =
            Option.value
              (Option.bind (str_opt "shell_type") shell_tool_type_of_string)
              ~default:Unified_exec;
          visibility =
            Option.value
              (Option.bind (str_opt "visibility") model_visibility_of_string)
              ~default:List;
          supported_in_api = bool_or "supported_in_api" false;
          priority = Option.value (J.get_int "priority" j) ~default:0;
          additional_speed_tiers =
            strings_of_json (J.get "additional_speed_tiers" j);
          service_tiers =
            (match J.get_list "service_tiers" j with
            | Some xs ->
                List.filter_map
                  (fun x ->
                    match
                      ( J.get_string "id" x,
                        J.get_string "name" x,
                        J.get_string "description" x )
                    with
                    | Some id, Some name, Some description ->
                        Some { id; name; description }
                    | _ -> None)
                  xs
            | None -> []);
          default_service_tier = str_opt "default_service_tier";
          available_access_programs =
            (match J.get "available_access_programs" j with
            | Some J.Null -> None
            | other -> other);
          availability_nux =
            Option.map
              (fun message -> { message })
              (match J.get "availability_nux" j with
              | Some n -> J.get_string "message" n
              | None -> None);
          upgrade =
            (match J.get "upgrade" j with
            | Some u -> (
                match J.get_string "model" u with
                | Some model ->
                    Some
                      {
                        model;
                        migration_markdown =
                          Option.value
                            (J.get_string "migration_markdown" u)
                            ~default:"";
                        retirement_at = J.get_string "retirement_at" u;
                      }
                | None -> None)
            | None -> None);
          model_messages;
          skill_catalog_layout =
            Option.bind (str_opt "skill_catalog_layout")
              skill_catalog_layout_of_string;
          defer_skill_tools = J.get_bool "defer_skill_tools" j;
          short_skill_tool_descriptions =
            J.get_bool "short_skill_tool_descriptions" j;
          include_skills_usage_instructions =
            bool_or "include_skills_usage_instructions" false;
          include_plugin_usage_instructions =
            bool_or "include_plugin_usage_instructions" false;
          include_apps_usage_instructions =
            bool_or "include_apps_usage_instructions" true;
          supports_reasoning_summary_parameter =
            bool_or "supports_reasoning_summary_parameter" true;
          default_reasoning_summary =
            Option.value
              (Option.bind (str_opt "default_reasoning_summary")
                 reasoning_summary_of_string)
              ~default:Summary_auto;
          support_verbosity = bool_or "support_verbosity" false;
          default_verbosity =
            Option.bind (str_opt "default_verbosity") verbosity_of_string;
          apply_patch_tool_type =
            Option.bind (str_opt "apply_patch_tool_type")
              apply_patch_tool_type_of_string;
          web_search_tool_type =
            Option.value
              (Option.bind (str_opt "web_search_tool_type")
                 web_search_tool_type_of_string)
              ~default:Web_search_text;
          truncation_policy =
            (match J.get "truncation_policy" j with
            | Some t ->
                {
                  mode =
                    Option.value
                      (Option.bind (J.get_string "mode" t)
                         truncation_mode_of_string)
                      ~default:Bytes;
                  limit =
                    Option.value (J.get_int64 "limit" t) ~default:10000L;
                }
            | None -> { mode = Bytes; limit = 10000L });
          supports_image_detail_original =
            bool_or "supports_image_detail_original" false;
          context_window = J.get_int64 "context_window" j;
          max_context_window = J.get_int64 "max_context_window" j;
          auto_compact_token_limit = J.get_int64 "auto_compact_token_limit" j;
          comp_hash = str_opt "comp_hash";
          effective_context_window_percent =
            Option.value
              (J.get_int64 "effective_context_window_percent" j)
              ~default:95L;
          experimental_supported_tools =
            strings_of_json (J.get "experimental_supported_tools" j);
          input_modalities =
            (match J.get_list "input_modalities" j with
            | Some xs ->
                List.filter_map
                  (fun x ->
                    Option.bind (J.as_string x) input_modality_of_string)
                  xs
            | None -> default_input_modalities);
          supports_search_tool = bool_or "supports_search_tool" false;
          deferred_message_user_tools =
            bool_or "deferred_message_user_tools" false;
          defer_environment_context =
            bool_or "defer_environment_context" false;
          supports_experimental_context =
            bool_or "supports_experimental_context" false;
          use_responses_lite = bool_or "use_responses_lite" false;
          supports_reasoning_effort_updates =
            bool_or "supports_reasoning_effort_updates" false;
          node_repl_auto_review_required =
            bool_or "node_repl_auto_review_required" false;
          node_repl_disabled = bool_or "node_repl_disabled" false;
          auto_review_model_override = str_opt "auto_review_model_override";
          model_specialty = str_opt "model_specialty";
          tool_mode =
            Option.bind (str_opt "tool_mode") tool_mode_of_string;
          multi_agent_version = str_opt "multi_agent_version";
          multi_agent_reasoning_effort =
            Option.bind (str_opt "multi_agent_reasoning_effort") (fun s ->
                match reasoning_effort_of_string s with
                | Ok e -> Some e
                | Error _ -> None);
          multi_agent_tools_in_code_mode =
            J.get_bool "multi_agent_tools_in_code_mode" j;
          code_mode_all_tools_schema =
            J.get_bool "code_mode_all_tools_schema" j;
          compress_skill_paths = J.get_bool "compress_skill_paths" j;
          model_etag = str_opt "model_etag";
          pathless_host_skills = J.get_bool "pathless_host_skills" j;
          injected_additional_context_keys =
            (match J.get "injected_additional_context_keys" j with
            | Some (J.Arr _) as v -> Some (strings_of_json v)
            | _ -> None);
          extra =
            (match j with
            | J.Obj fields ->
                List.filter
                  (fun (k, _) -> not (List.mem k known_fields))
                  fields
            | _ -> []);
        }

let opt_field name value fields =
  match value with Some v -> fields @ [ (name, v) ] | None -> fields

let model_info_to_json m =
  let fields = [] in
  let fields = opt_field "guardian" m.guardian fields in
  let fields =
    fields
    @ [
        ("slug", J.str m.slug);
        ("display_name", J.str m.display_name);
        ( "description",
          match m.description with Some d -> J.str d | None -> J.null );
      ]
  in
  let fields =
    opt_field "default_reasoning_level"
      (Option.map
         (fun e -> J.str (reasoning_effort_to_string e))
         m.default_reasoning_level)
      fields
  in
  let fields =
    fields
    @ [
        ( "supported_reasoning_levels",
          J.arr
            (List.map
               (fun p ->
                 J.obj
                   [
                     ("effort", J.str (reasoning_effort_to_string p.effort));
                     ("description", J.str p.description);
                   ])
               m.supported_reasoning_levels) );
        ("shell_type", J.str (shell_tool_type_to_string m.shell_type));
        ("visibility", J.str (model_visibility_to_string m.visibility));
        ("supported_in_api", J.bool m.supported_in_api);
        ("priority", J.int m.priority);
        ( "additional_speed_tiers",
          J.arr (List.map J.str m.additional_speed_tiers) );
        ( "service_tiers",
          J.arr
            (List.map
               (fun t ->
                 J.obj
                   [
                     ("id", J.str t.id);
                     ("name", J.str t.name);
                     ("description", J.str t.description);
                   ])
               m.service_tiers) );
      ]
  in
  let fields =
    opt_field "default_service_tier"
      (Option.map J.str m.default_service_tier) fields
  in
  let fields =
    opt_field "available_access_programs" m.available_access_programs fields
  in
  let fields =
    fields
    @ [
        ( "availability_nux",
          match m.availability_nux with
          | Some n -> J.obj [ ("message", J.str n.message) ]
          | None -> J.null );
        ( "upgrade",
          match m.upgrade with
          | Some u ->
              let inner =
                [
                  ("model", J.str u.model);
                  ("migration_markdown", J.str u.migration_markdown);
                ]
              in
              let inner =
                opt_field "retirement_at"
                  (Option.map J.str u.retirement_at)
                  inner
              in
              J.obj inner
          | None -> J.null );
      ]
  in
  let fields = opt_field "model_messages" m.model_messages fields in
  let fields =
    opt_field "skill_catalog_layout"
      (Option.map
         (fun l -> J.str (skill_catalog_layout_to_string l))
         m.skill_catalog_layout)
      fields
  in
  let fields =
    opt_field "defer_skill_tools" (Option.map J.bool m.defer_skill_tools)
      fields
  in
  let fields =
    opt_field "short_skill_tool_descriptions"
      (Option.map J.bool m.short_skill_tool_descriptions)
      fields
  in
  let fields =
    fields
    @ [
        ( "include_skills_usage_instructions",
          J.bool m.include_skills_usage_instructions );
        ( "include_plugin_usage_instructions",
          J.bool m.include_plugin_usage_instructions );
        ( "include_apps_usage_instructions",
          J.bool m.include_apps_usage_instructions );
      ]
  in
  (* supports_reasoning_summary_parameter: skip_serializing_if = is_true *)
  let fields =
    if m.supports_reasoning_summary_parameter then fields
    else fields @ [ ("supports_reasoning_summary_parameter", J.bool false) ]
  in
  let fields =
    fields
    @ [
        ( "default_reasoning_summary",
          J.str (reasoning_summary_to_string m.default_reasoning_summary) );
        ("support_verbosity", J.bool m.support_verbosity);
        ( "default_verbosity",
          match m.default_verbosity with
          | Some v -> J.str (verbosity_to_string v)
          | None -> J.null );
        ( "apply_patch_tool_type",
          match m.apply_patch_tool_type with
          | Some t -> J.str (apply_patch_tool_type_to_string t)
          | None -> J.null );
        ( "web_search_tool_type",
          J.str (web_search_tool_type_to_string m.web_search_tool_type) );
        ( "truncation_policy",
          J.obj
            [
              ("mode", J.str (truncation_mode_to_string m.truncation_policy.mode));
              ("limit", J.int64 m.truncation_policy.limit);
            ] );
        ( "supports_image_detail_original",
          J.bool m.supports_image_detail_original );
      ]
  in
  let fields =
    opt_field "context_window" (Option.map J.int64 m.context_window) fields
  in
  let fields =
    opt_field "max_context_window"
      (Option.map J.int64 m.max_context_window) fields
  in
  let fields =
    opt_field "auto_compact_token_limit"
      (Option.map J.int64 m.auto_compact_token_limit) fields
  in
  let fields = opt_field "comp_hash" (Option.map J.str m.comp_hash) fields in
  let fields =
    fields
    @ [
        ( "effective_context_window_percent",
          J.int64 m.effective_context_window_percent );
        ( "experimental_supported_tools",
          J.arr (List.map J.str m.experimental_supported_tools) );
        ( "input_modalities",
          J.arr
            (List.map
               (fun i -> J.str (input_modality_to_string i))
               m.input_modalities) );
        ("supports_search_tool", J.bool m.supports_search_tool);
      ]
  in
  let fields =
    if m.deferred_message_user_tools then
      fields @ [ ("deferred_message_user_tools", J.bool true) ]
    else fields
  in
  let fields =
    if m.defer_environment_context then
      fields @ [ ("defer_environment_context", J.bool true) ]
    else fields
  in
  let fields =
    fields
    @ [
        ( "supports_experimental_context",
          J.bool m.supports_experimental_context );
        ("use_responses_lite", J.bool m.use_responses_lite);
        ( "supports_reasoning_effort_updates",
          J.bool m.supports_reasoning_effort_updates );
        ( "node_repl_auto_review_required",
          J.bool m.node_repl_auto_review_required );
        ("node_repl_disabled", J.bool m.node_repl_disabled);
      ]
  in
  let fields =
    opt_field "auto_review_model_override"
      (Option.map J.str m.auto_review_model_override) fields
  in
  let fields =
    opt_field "model_specialty" (Option.map J.str m.model_specialty) fields
  in
  let fields =
    opt_field "tool_mode"
      (Option.map (fun t -> J.str (tool_mode_to_string t)) m.tool_mode)
      fields
  in
  let fields =
    opt_field "multi_agent_version"
      (Option.map J.str m.multi_agent_version) fields
  in
  let fields =
    opt_field "multi_agent_reasoning_effort"
      (Option.map
         (fun e -> J.str (reasoning_effort_to_string e))
         m.multi_agent_reasoning_effort)
      fields
  in
  let fields =
    opt_field "multi_agent_tools_in_code_mode"
      (Option.map J.bool m.multi_agent_tools_in_code_mode) fields
  in
  let fields =
    opt_field "code_mode_all_tools_schema"
      (Option.map J.bool m.code_mode_all_tools_schema) fields
  in
  let fields =
    opt_field "compress_skill_paths"
      (Option.map J.bool m.compress_skill_paths) fields
  in
  let fields =
    opt_field "model_etag" (Option.map J.str m.model_etag) fields
  in
  let fields =
    opt_field "pathless_host_skills"
      (Option.map J.bool m.pathless_host_skills) fields
  in
  let fields =
    opt_field "injected_additional_context_keys"
      (Option.map
         (fun ks -> J.arr (List.map J.str ks))
         m.injected_additional_context_keys)
      fields
  in
  J.obj (fields @ m.extra)

(* ModelInfo helpers (openai_models.rs impl) *)
let resolved_context_window m =
  match m.context_window with Some _ as w -> w | None -> m.max_context_window

let usable_context_window m =
  Option.map
    (fun w -> Int64.div (Int64.mul w m.effective_context_window_percent) 100L)
    (resolved_context_window m)

let auto_compact_token_limit m =
  let context_limit =
    Option.map
      (fun w -> Int64.div (Int64.mul w 9L) 10L)
      (resolved_context_window m)
  in
  match context_limit with
  | Some cl -> (
      match m.auto_compact_token_limit with
      | Some limit -> Some (min limit cl)
      | None -> Some cl)
  | None -> m.auto_compact_token_limit

let instructions_template m =
  match m.model_messages with
  | Some messages -> J.get_string "instructions_template" messages
  | None -> None

(* ---------- ModelsResponse / bundled catalog ---------- *)

let models_response_of_json j =
  match J.get_list "models" j with
  | None -> Error "models response missing models array"
  | Some xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match model_info_of_json x with
            | Ok m -> go (m :: acc) rest
            | Error e -> Error e)
      in
      go [] xs

let models_response_to_json models =
  (* serialize_model_infos_with_legacy_base: each entry also carries
     base_instructions mirroring instructions_template ("" + warning
     upstream when absent). *)
  J.obj
    [
      ( "models",
        J.arr
          (List.map
             (fun m ->
               match model_info_to_json m with
               | J.Obj fields ->
                   J.obj
                     (fields
                     @ [
                         ( "base_instructions",
                           J.str
                             (Option.value (instructions_template m)
                                ~default:"") );
                       ])
               | other -> other)
             models) );
    ]

let bundled_models () =
  match J.of_string Codex_models_data.bundled_models_json with
  | Error e -> Error e
  | Ok j -> models_response_of_json j

let find_model models slug = List.find_opt (fun m -> m.slug = slug) models

let visible_models models =
  models
  |> List.filter (fun m -> m.visibility = List)
  |> List.sort (fun a b -> compare a.priority b.priority)

(* client_version_to_whole (models-manager/src/lib.rs):
   "1.2.3-alpha.4" -> "1.2.3" *)
let client_version_to_whole version =
  let parts = String.split_on_char '.' version in
  let take n xs =
    let rec go i = function
      | [] -> []
      | x :: rest -> if i >= n then [] else x :: go (i + 1) rest
    in
    go 0 xs
  in
  let numeric s =
    let buf = Buffer.create 4 in
    let rec go i =
      if i < String.length s && s.[i] >= '0' && s.[i] <= '9' then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    if Buffer.length buf = 0 then "0" else Buffer.contents buf
  in
  match take 3 (List.map numeric parts) with
  | [ a; b; c ] -> Printf.sprintf "%s.%s.%s" a b c
  | xs -> String.concat "." xs

(* ---------- refresh strategy / cache ----------
   models-manager/src/manager.rs RefreshStrategy,
   models-manager/src/cache.rs ModelsCacheEntry,
   models-manager/src/etag.rs EtagHint. *)

type refresh_strategy = In_memory | Online | Offline | Online_if_uncached

let refresh_strategy_to_string = function
  | In_memory -> "in_memory"
  | Online -> "online"
  | Offline -> "offline"
  | Online_if_uncached -> "online_if_uncached"

type etag_hint = Catalog_etag of string | Model_etag of { slug : string; etag : string }

type models_cache_entry = {
  fetched_at : float; (* epoch seconds *)
  etag : string option;
  client_version : string option;
  identity : string option;
  models : model_info list;
}

let cache_entry_is_fresh ~now ~ttl_seconds entry =
  if ttl_seconds = 0 then false
  else now -. entry.fetched_at <= float_of_int ttl_seconds

let cache_entry_to_json entry =
  let fields =
    [ ("fetched_at", J.str (U.rfc3339_of_epoch entry.fetched_at)) ]
  in
  let fields = opt_field "etag" (Option.map J.str entry.etag) fields in
  let fields =
    opt_field "client_version" (Option.map J.str entry.client_version) fields
  in
  let fields =
    opt_field "identity" (Option.map J.str entry.identity) fields
  in
  J.obj
    (fields
    @ [
        ( "models",
          match models_response_to_json entry.models with
          | J.Obj f -> Option.value (List.assoc_opt "models" f) ~default:(J.arr [])
          | _ -> J.arr [] );
      ])

let cache_entry_of_json j =
  match
    Option.bind (J.get_string "fetched_at" j) U.epoch_of_rfc3339
  with
  | None -> Error "models cache entry missing fetched_at"
  | Some fetched_at -> (
      match models_response_of_json j with
      | Error e -> Error e
      | Ok models ->
          Ok
            {
              fetched_at;
              etag = J.get_string "etag" j;
              client_version = J.get_string "client_version" j;
              identity = J.get_string "identity" j;
              models;
            })

let cache_path codex_home = Filename.concat codex_home model_cache_file

(* GET {base}/models?client_version={whole}
   (codex-api/src/endpoint/models.rs ModelsClient::path/request_url) *)
let models_request_url ~base_url ~client_version =
  let base = U.trim_end_matches '/' base_url in
  Printf.sprintf "%s/models?client_version=%s" base
    (client_version_to_whole client_version)

(* Remote refresh execution (fetch, etag hint handling, cache
   store) is Codex_models_refresh; the fetch decision is
   transcribed here (manager.rs load_catalog). *)
let should_fetch ~strategy ~cache_fresh =
  match strategy with
  | In_memory | Offline -> false
  | Online -> true
  | Online_if_uncached -> not cache_fresh

(* ---------- model metadata warning (turn_context.rs) ----------
   maybe_emit_model_warnings_for_turn: a synthetic-origin
   (fallback) model emits a Warning event before the turn;
   exec --json renders it as an item.completed error item
   (oracle capture item_0). Provider supply for the root
   renderer: message, event JSON, and the catalog-membership
   predicate that decides synthetic origin for a slug. *)

let model_metadata_warning_message slug =
  Printf.sprintf
    "Model metadata for `%s` not found. Defaulting to fallback \
     metadata; this can degrade performance and cause issues."
    slug

let model_metadata_warning_event_json ~item_id slug =
  J.obj
    [
      ("type", J.str "item.completed");
      ( "item",
        J.obj
          [
            ("id", J.str item_id);
            ("type", J.str "error");
            ("message", J.str (model_metadata_warning_message slug));
          ] );
    ]

(* Synthetic origin = slug absent from the resolved catalog
   (bundled models.json merged with any remote refresh the
   caller supplies as [catalog_slugs]). *)
let model_origin_is_synthetic ~catalog_slugs slug =
  not (List.mem slug catalog_slugs)

let bundled_catalog_slugs () =
  match bundled_models () with
  | Ok models -> List.map (fun model -> model.slug) models
  | Error _ -> []
