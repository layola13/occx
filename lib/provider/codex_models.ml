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

(* Strict serde-shaped decoding (round 68): required fields
   must be present with the right type, Option fields accept
   missing/null but not a wrong type, defaulted fields accept
   missing only, unknown enum spellings error (except the
   tool_mode/multi_agent_version selectors, whose upstream
   deserialize_optional_model_selector maps an unknown string
   to None but still errors on a non-string), duplicated known
   fields error, and unknown fields are ignored (preserved in
   [extra]).  Nested guardian / available_access_programs /
   model_messages payloads stay raw JSON; only their top-level
   object shape is enforced here (registered shallow surface). *)

let ( let* ) = Result.bind

let field_error name message = Error (name ^ ": " ^ message)

let check_no_duplicates ~known fields =
  let rec go seen = function
    | [] -> Ok ()
    | (k, _) :: rest ->
        if List.mem k known && List.mem k seen then
          field_error k "duplicate field"
        else go (k :: seen) rest
  in
  go [] fields

let lookup fields name = List.assoc_opt name fields

let as_obj name = function
  | J.Obj fields -> Ok fields
  | _ -> field_error name "expected object"

let req_string fields name =
  match lookup fields name with
  | Some (J.Str s) -> Ok s
  | Some _ -> field_error name "expected string"
  | None -> field_error name "missing field"

let opt_string fields name =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> field_error name "expected string or null"

let req_bool fields name =
  match lookup fields name with
  | Some (J.Bool b) -> Ok b
  | Some _ -> field_error name "expected boolean"
  | None -> field_error name "missing field"

let default_bool fields name default =
  match lookup fields name with
  | None -> Ok default
  | Some (J.Bool b) -> Ok b
  | Some _ -> field_error name "expected boolean"

let opt_bool fields name =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> field_error name "expected boolean or null"

(* serde_json integer grammar for i32/i64: no fraction or
   exponent part, range-checked. *)
let int64_of_num name = function
  | J.Num text ->
      let digits =
        if String.length text > 0 && text.[0] = '-' then
          String.sub text 1 (String.length text - 1)
        else text
      in
      let all_digits =
        digits <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      in
      if not all_digits then field_error name "expected integer"
      else (
        match Int64.of_string_opt text with
        | Some v -> Ok v
        | None -> field_error name "integer out of range")
  | _ -> field_error name "expected integer"

let req_i32 fields name =
  match lookup fields name with
  | None -> field_error name "missing field"
  | Some v ->
      let* n = int64_of_num name v in
      if n < -2147483648L || n > 2147483647L then
        field_error name "integer out of range"
      else Ok (Int64.to_int n)

let default_i64 fields name default =
  match lookup fields name with
  | None -> Ok default
  | Some v -> int64_of_num name v

let opt_i64 fields name =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some v ->
      let* n = int64_of_num name v in
      Ok (Some n)

let strings_of_value name = function
  | J.Arr xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.Str s :: rest -> go (s :: acc) rest
        | _ :: _ -> field_error name "expected string element"
      in
      go [] xs
  | _ -> field_error name "expected array"

let req_strings fields name =
  match lookup fields name with
  | None -> field_error name "missing field"
  | Some v -> strings_of_value name v

let default_strings fields name =
  match lookup fields name with
  | None -> Ok []
  | Some v -> strings_of_value name v

let opt_strings fields name =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some v ->
      let* xs = strings_of_value name v in
      Ok (Some xs)

let req_enum fields name of_string =
  let* s = req_string fields name in
  match of_string s with
  | Some v -> Ok v
  | None -> field_error name ("unknown variant " ^ s)

let default_enum fields name default of_string =
  match lookup fields name with
  | None -> Ok default
  | Some _ -> req_enum fields name of_string

let opt_enum fields name of_string =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> (
      match of_string s with
      | Some v -> Ok (Some v)
      | None -> field_error name ("unknown variant " ^ s))
  | Some _ -> field_error name "expected string or null"

let opt_effort fields name =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> (
      match reasoning_effort_of_string s with
      | Ok e -> Ok (Some e)
      | Error message -> field_error name message)
  | Some _ -> field_error name "expected string or null"

(* deserialize_optional_model_selector: unknown string -> None,
   non-string non-null still errors. *)
let opt_selector fields name valid =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (if List.mem s valid then Some s else None)
  | Some _ -> field_error name "expected string or null"

let opt_raw_obj fields name =
  match lookup fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Obj _ as v) -> Ok (Some v)
  | Some _ -> field_error name "expected object or null"

let decode_presets fields =
  match lookup fields "supported_reasoning_levels" with
  | None -> field_error "supported_reasoning_levels" "missing field"
  | Some (J.Arr xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest ->
            let* inner = as_obj "supported_reasoning_levels" x in
            let* () =
              check_no_duplicates ~known:[ "effort"; "description" ] inner
            in
            let* effort_s = req_string inner "effort" in
            let* effort =
              match reasoning_effort_of_string effort_s with
              | Ok e -> Ok e
              | Error message -> field_error "effort" message
            in
            let* description = req_string inner "description" in
            go ({ effort; description } :: acc) rest
      in
      go [] xs
  | Some _ -> field_error "supported_reasoning_levels" "expected array"

let decode_service_tiers fields =
  match lookup fields "service_tiers" with
  | None -> Ok []
  | Some (J.Arr xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest ->
            let* inner = as_obj "service_tiers" x in
            let* () =
              check_no_duplicates ~known:[ "id"; "name"; "description" ]
                inner
            in
            let* id = req_string inner "id" in
            let* name = req_string inner "name" in
            let* description = req_string inner "description" in
            go ({ id; name; description } :: acc) rest
      in
      go [] xs
  | Some _ -> field_error "service_tiers" "expected array"

let decode_availability_nux fields =
  match lookup fields "availability_nux" with
  | None | Some J.Null -> Ok None
  | Some v ->
      let* inner = as_obj "availability_nux" v in
      let* () = check_no_duplicates ~known:[ "message" ] inner in
      let* message = req_string inner "message" in
      Ok (Some { message })

(* deserialize_optional_rfc3339_timestamp: any value that is
   not a parseable RFC 3339 string becomes None; a parseable
   offset form is normalized to UTC. *)
let normalize_retirement_at = function
  | Some (J.Str s) -> (
      match U.epoch_of_rfc3339 s with
      | None -> None
      | Some epoch ->
          if String.contains s '.' then Some s
          else Some (U.rfc3339_of_epoch epoch))
  | _ -> None

let decode_upgrade fields =
  match lookup fields "upgrade" with
  | None | Some J.Null -> Ok None
  | Some v ->
      let* inner = as_obj "upgrade" v in
      let* () =
        check_no_duplicates
          ~known:[ "model"; "migration_markdown"; "retirement_at" ] inner
      in
      let* model = req_string inner "model" in
      let* migration_markdown = req_string inner "migration_markdown" in
      Ok
        (Some
           {
             model;
             migration_markdown;
             retirement_at = normalize_retirement_at (lookup inner "retirement_at");
           })

let decode_truncation_policy fields =
  match lookup fields "truncation_policy" with
  | None -> field_error "truncation_policy" "missing field"
  | Some v ->
      let* inner = as_obj "truncation_policy" v in
      let* () = check_no_duplicates ~known:[ "mode"; "limit" ] inner in
      let* mode = req_enum inner "mode" truncation_mode_of_string in
      let* limit =
        match lookup inner "limit" with
        | None -> field_error "limit" "missing field"
        | Some value -> int64_of_num "limit" value
      in
      Ok { mode; limit }

let decode_input_modalities fields =
  match lookup fields "input_modalities" with
  | None -> Ok default_input_modalities
  | Some (J.Arr xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.Str s :: rest -> (
            match input_modality_of_string s with
            | Some m -> go (m :: acc) rest
            | None ->
                field_error "input_modalities" ("unknown variant " ^ s))
        | _ :: _ -> field_error "input_modalities" "expected string element"
      in
      go [] xs
  | Some _ -> field_error "input_modalities" "expected array"

let model_info_of_json j =
  let* fields = as_obj "model" j in
  let* () = check_no_duplicates ~known:known_fields fields in
  let* guardian = opt_raw_obj fields "guardian" in
  let* slug = req_string fields "slug" in
  let* display_name = req_string fields "display_name" in
  let* description = opt_string fields "description" in
  let* default_reasoning_level = opt_effort fields "default_reasoning_level" in
  let* supported_reasoning_levels = decode_presets fields in
  let* shell_type = req_enum fields "shell_type" shell_tool_type_of_string in
  let* visibility = req_enum fields "visibility" model_visibility_of_string in
  let* supported_in_api = req_bool fields "supported_in_api" in
  let* priority = req_i32 fields "priority" in
  let* additional_speed_tiers = default_strings fields "additional_speed_tiers" in
  let* service_tiers = decode_service_tiers fields in
  let* default_service_tier = opt_string fields "default_service_tier" in
  let* available_access_programs =
    opt_raw_obj fields "available_access_programs"
  in
  let* availability_nux = decode_availability_nux fields in
  let* upgrade = decode_upgrade fields in
  let* model_messages = opt_raw_obj fields "model_messages" in
  let* skill_catalog_layout =
    opt_enum fields "skill_catalog_layout" skill_catalog_layout_of_string
  in
  let* defer_skill_tools = opt_bool fields "defer_skill_tools" in
  let* short_skill_tool_descriptions =
    opt_bool fields "short_skill_tool_descriptions"
  in
  let* include_skills_usage_instructions =
    default_bool fields "include_skills_usage_instructions" false
  in
  let* include_plugin_usage_instructions =
    default_bool fields "include_plugin_usage_instructions" false
  in
  let* include_apps_usage_instructions =
    default_bool fields "include_apps_usage_instructions" true
  in
  let* supports_reasoning_summary_parameter =
    default_bool fields "supports_reasoning_summary_parameter" true
  in
  let* default_reasoning_summary =
    default_enum fields "default_reasoning_summary" Summary_auto
      reasoning_summary_of_string
  in
  let* support_verbosity = req_bool fields "support_verbosity" in
  let* default_verbosity =
    opt_enum fields "default_verbosity" verbosity_of_string
  in
  let* apply_patch_tool_type =
    opt_enum fields "apply_patch_tool_type" apply_patch_tool_type_of_string
  in
  let* web_search_tool_type =
    default_enum fields "web_search_tool_type" Web_search_text
      web_search_tool_type_of_string
  in
  let* truncation_policy = decode_truncation_policy fields in
  let* supports_image_detail_original =
    default_bool fields "supports_image_detail_original" false
  in
  let* context_window = opt_i64 fields "context_window" in
  let* max_context_window = opt_i64 fields "max_context_window" in
  let* auto_compact_token_limit = opt_i64 fields "auto_compact_token_limit" in
  let* comp_hash = opt_string fields "comp_hash" in
  let* effective_context_window_percent =
    default_i64 fields "effective_context_window_percent" 95L
  in
  let* experimental_supported_tools =
    req_strings fields "experimental_supported_tools"
  in
  let* input_modalities = decode_input_modalities fields in
  let* supports_search_tool = default_bool fields "supports_search_tool" false in
  let* deferred_message_user_tools =
    default_bool fields "deferred_message_user_tools" false
  in
  let* defer_environment_context =
    default_bool fields "defer_environment_context" false
  in
  let* supports_experimental_context =
    default_bool fields "supports_experimental_context" false
  in
  let* use_responses_lite = default_bool fields "use_responses_lite" false in
  let* supports_reasoning_effort_updates =
    default_bool fields "supports_reasoning_effort_updates" false
  in
  let* node_repl_auto_review_required =
    default_bool fields "node_repl_auto_review_required" false
  in
  let* node_repl_disabled = default_bool fields "node_repl_disabled" false in
  let* auto_review_model_override =
    opt_string fields "auto_review_model_override"
  in
  let* model_specialty = opt_string fields "model_specialty" in
  let* tool_mode_s =
    opt_selector fields "tool_mode"
      [ "direct"; "code_mode"; "code_mode_only" ]
  in
  let tool_mode = Option.bind tool_mode_s tool_mode_of_string in
  let* multi_agent_version =
    opt_selector fields "multi_agent_version"
      [ "disabled"; "v1"; "v2"; "v3" ]
  in
  let* multi_agent_reasoning_effort =
    opt_effort fields "multi_agent_reasoning_effort"
  in
  let* multi_agent_tools_in_code_mode =
    opt_bool fields "multi_agent_tools_in_code_mode"
  in
  let* code_mode_all_tools_schema =
    opt_bool fields "code_mode_all_tools_schema"
  in
  let* compress_skill_paths = opt_bool fields "compress_skill_paths" in
  let* model_etag = opt_string fields "model_etag" in
  let* pathless_host_skills = opt_bool fields "pathless_host_skills" in
  let* injected_additional_context_keys =
    opt_strings fields "injected_additional_context_keys"
  in
  Ok
    {
      guardian;
      slug;
      display_name;
      description;
      default_reasoning_level;
      supported_reasoning_levels;
      shell_type;
      visibility;
      supported_in_api;
      priority;
      additional_speed_tiers;
      service_tiers;
      default_service_tier;
      available_access_programs;
      availability_nux;
      upgrade;
      model_messages;
      skill_catalog_layout;
      defer_skill_tools;
      short_skill_tool_descriptions;
      include_skills_usage_instructions;
      include_plugin_usage_instructions;
      include_apps_usage_instructions;
      supports_reasoning_summary_parameter;
      default_reasoning_summary;
      support_verbosity;
      default_verbosity;
      apply_patch_tool_type;
      web_search_tool_type;
      truncation_policy;
      supports_image_detail_original;
      context_window;
      max_context_window;
      auto_compact_token_limit;
      comp_hash;
      effective_context_window_percent;
      experimental_supported_tools;
      input_modalities;
      supports_search_tool;
      deferred_message_user_tools;
      defer_environment_context;
      supports_experimental_context;
      use_responses_lite;
      supports_reasoning_effort_updates;
      node_repl_auto_review_required;
      node_repl_disabled;
      auto_review_model_override;
      model_specialty;
      tool_mode;
      multi_agent_version;
      multi_agent_reasoning_effort;
      multi_agent_tools_in_code_mode;
      code_mode_all_tools_schema;
      compress_skill_paths;
      model_etag;
      pathless_host_skills;
      injected_additional_context_keys;
      extra =
        List.filter (fun (k, _) -> not (List.mem k known_fields)) fields;
    }

(* deserialize_model_infos_with_legacy_base entry: the legacy
   top-level base_instructions (Option<String>, duplicated or
   wrong-typed errors) is promoted into
   model_messages.instructions_template when absent, and an
   entry with neither is an error. *)
let model_info_of_legacy_json j =
  let* fields = as_obj "model" j in
  let* () =
    check_no_duplicates ~known:("base_instructions" :: known_fields) fields
  in
  let* base_instructions = opt_string fields "base_instructions" in
  let* model = model_info_of_json j in
  let* template =
    match model.model_messages with
    | Some messages -> (
        match J.get "instructions_template" messages with
        | None | Some J.Null -> Ok None
        | Some (J.Str text) -> Ok (Some text)
        | Some _ ->
            field_error "instructions_template" "expected string or null")
    | None -> Ok None
  in
  match (template, base_instructions) with
  | Some _, _ -> Ok model
  | None, Some base ->
      let messages =
        match model.model_messages with
        | Some (J.Obj inner) ->
            J.Obj
              (List.filter
                 (fun (k, _) -> k <> "instructions_template")
                 inner
              @ [ ("instructions_template", J.str base) ])
        | _ -> J.obj [ ("instructions_template", J.str base) ]
      in
      Ok { model with model_messages = Some messages }
  | None, None ->
      Error
        (Printf.sprintf
           "model `%s` is missing both `base_instructions` and \
            `model_messages.instructions_template`"
           model.slug)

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
  (* upstream: saturating_mul before the division *)
  let saturating_mul a b =
    if a = 0L || b = 0L then 0L
    else if a = Int64.min_int && b = -1L then Int64.max_int
    else if b = Int64.min_int && a = -1L then Int64.max_int
    else
      let product = Int64.mul a b in
      if Int64.div product a <> b then
        if (a < 0L) <> (b < 0L) then Int64.min_int else Int64.max_int
      else product
  in
  Option.map
    (fun w ->
      Int64.div
        (saturating_mul w m.effective_context_window_percent)
        100L)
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
  let* fields = as_obj "models response" j in
  let* () = check_no_duplicates ~known:[ "models" ] fields in
  match lookup fields "models" with
  | None -> field_error "models" "missing field"
  | Some (J.Arr xs) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match model_info_of_legacy_json x with
            | Ok m -> go (m :: acc) rest
            | Error e -> Error e)
      in
      go [] xs
  | Some _ -> field_error "models" "expected array"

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
  let* fields = as_obj "models cache entry" j in
  let* () =
    check_no_duplicates
      ~known:
        [ "fetched_at"; "etag"; "client_version"; "identity"; "models" ]
      fields
  in
  let* fetched_at =
    match lookup fields "fetched_at" with
    | Some (J.Str text) -> (
        match U.epoch_of_rfc3339 text with
        | Some epoch -> Ok epoch
        | None -> field_error "fetched_at" "expected RFC 3339 timestamp")
    | Some _ -> field_error "fetched_at" "expected string"
    | None -> field_error "fetched_at" "missing field"
  in
  let* etag = opt_string fields "etag" in
  let* client_version = opt_string fields "client_version" in
  let* identity = opt_string fields "identity" in
  let* models = models_response_of_json j in
  Ok { fetched_at; etag; client_version; identity; models }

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
