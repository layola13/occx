(* Model catalog types (OCCX-007 model info).
   Upstream: codex-rs/protocol/src/openai_models.rs.
   Depth: ModelMessages tree, GuardianModelPolicy, ModelAccessPrograms
   and remaining ModelInfo catalog fields typed below
   (openai_models.rs + submodules); unknown fields in [extra]. *)

module J = Codex_json
module Cfg = Codex_config_types
module Proto = Codex_protocol_types

(* Fields without skip_serializing_if serialize None as null;
   [null_or] is that arm, J.opt is the skip arm. *)
let null_or f = function None -> J.Null | Some v -> f v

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

(* ---- Depth: ModelMessages tree + Guardian/AccessPrograms typed
   (openai_models.rs, openai_models/{guardian,guardian_v2,access_programs,
   plugins,memento_v2,incremental_tools}.rs). CodexCachedStr = string;
   serde_json::Number kept as source text. Unknown fields in [extra]. *)
(* AsyncCompactionMessages (openai_models.rs) *)
type async_compaction_messages = {
  before_suffix : string option;
  after_suffix : string option;
  extra : (string * J.t) list;
}
let async_compaction_messages_to_json (e : async_compaction_messages) =
  J.obj
    ([
       ("before_suffix", J.opt (fun v -> J.String v) e.before_suffix);
       ("after_suffix", J.opt (fun v -> J.String v) e.after_suffix);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let async_compaction_messages_of_json j : async_compaction_messages =
  {
    before_suffix = (match J.find "before_suffix" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    after_suffix = (match J.find "after_suffix" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "before_suffix"; "after_suffix" ];
  }

(* PersistentTurnBudget (openai_models.rs) *)
type persistent_turn_budget = {
  instructions : string;
  deadline_template : string;
  budget_seconds : int64;
  refresh_interval_seconds : int64 option;
  extra : (string * J.t) list;
}
let persistent_turn_budget_to_json (e : persistent_turn_budget) =
  J.obj
    ([
       ("instructions", J.some (J.String e.instructions));
       ("deadline_template", J.some (J.String e.deadline_template));
       ("budget_seconds", J.some (J.int64 e.budget_seconds));
       ("refresh_interval_seconds", J.opt (fun v -> J.int64 v) e.refresh_interval_seconds);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let persistent_turn_budget_of_json j : persistent_turn_budget =
  {
    instructions = (match (Option.value (J.find "instructions" j) ~default:J.Null) with J.String s -> s | _ -> "");
    deadline_template = (match (Option.value (J.find "deadline_template" j) ~default:J.Null) with J.String s -> s | _ -> "");
    budget_seconds = (match J.as_int64 (Option.value (J.find "budget_seconds" j) ~default:J.Null) with Some i -> i | None -> 0L);
    refresh_interval_seconds = (match J.find "refresh_interval_seconds" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    extra = Proto.extra_fields j [ "instructions"; "deadline_template"; "budget_seconds"; "refresh_interval_seconds" ];
  }

(* PersistentCostBudget (openai_models.rs): the four cost fields are
   serde_json::Number upstream -- typed Codex_json.json_number here so
   the source spelling ("1.50e2") round-trips byte-identical (round 4;
   was bare string). refresh_interval_seconds is Option<u32>. *)
type persistent_cost_budget = {
  initial_budget : J.json_number;
  cost_per_second : J.json_number;
  cost_per_prefill_token : J.json_number;
  cost_per_decode_token : J.json_number;
  refresh_interval_seconds : int64 option;
  extra : (string * J.t) list;
}

let persistent_cost_budget_to_json (e : persistent_cost_budget) =
  J.obj
    ([
       ("initial_budget", J.some (J.json_number_to_json e.initial_budget));
       ("cost_per_second", J.some (J.json_number_to_json e.cost_per_second));
       ( "cost_per_prefill_token",
         J.some (J.json_number_to_json e.cost_per_prefill_token) );
       ( "cost_per_decode_token",
         J.some (J.json_number_to_json e.cost_per_decode_token) );
       ( "refresh_interval_seconds",
         J.opt (fun v -> J.int64 v) e.refresh_interval_seconds );
     ]
    @ List.map (fun (k, v) -> (k, J.some v)) e.extra)

let persistent_cost_budget_of_json j : persistent_cost_budget =
  let number_field key =
    match J.find key j with
    | Some v -> (
        match J.json_number_of_json v with
        | Ok n -> n
        | Error _ -> J.json_number_zero)
    | None -> J.json_number_zero
  in
  {
    initial_budget = number_field "initial_budget";
    cost_per_second = number_field "cost_per_second";
    cost_per_prefill_token = number_field "cost_per_prefill_token";
    cost_per_decode_token = number_field "cost_per_decode_token";
    refresh_interval_seconds =
      (match J.find "refresh_interval_seconds" j with
       | None | Some J.Null -> None
       | Some v -> Some (Option.value (J.as_int64 v) ~default:0L));
    extra =
      Proto.extra_fields j
        [
          "initial_budget";
          "cost_per_second";
          "cost_per_prefill_token";
          "cost_per_decode_token";
          "refresh_interval_seconds";
        ];
  }

(* AppsMessages (openai_models.rs) *)
type apps_messages = {
  usage_instructions : string option;
  extra : (string * J.t) list;
}
let apps_messages_to_json (e : apps_messages) =
  J.obj
    ([
       ("usage_instructions", J.opt (fun v -> J.String v) e.usage_instructions);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let apps_messages_of_json j : apps_messages =
  {
    usage_instructions = (match J.find "usage_instructions" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "usage_instructions" ];
  }

(* GenericPluginMessages (plugins.rs) *)
type generic_plugin_messages = {
  intro : string option;
  usage_instructions : string option;
  extra : (string * J.t) list;
}
let generic_plugin_messages_to_json (e : generic_plugin_messages) =
  J.obj
    ([
       ("intro", J.opt (fun v -> J.String v) e.intro);
       ("usage_instructions", J.opt (fun v -> J.String v) e.usage_instructions);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let generic_plugin_messages_of_json j : generic_plugin_messages =
  {
    intro = (match J.find "intro" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    usage_instructions = (match J.find "usage_instructions" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "intro"; "usage_instructions" ];
  }

(* SelectedPluginMessages (plugins.rs) *)
type selected_plugin_messages = {
  intro : string option;
  search_tools : string option;
  skill_namespace : string option;
  apps : string option;
  mcp_servers : string option;
  closing : string option;
  omitted : string option;
  extra : (string * J.t) list;
}
let selected_plugin_messages_to_json (e : selected_plugin_messages) =
  J.obj
    ([
       ("intro", J.opt (fun v -> J.String v) e.intro);
       ("search_tools", J.opt (fun v -> J.String v) e.search_tools);
       ("skill_namespace", J.opt (fun v -> J.String v) e.skill_namespace);
       ("apps", J.opt (fun v -> J.String v) e.apps);
       ("mcp_servers", J.opt (fun v -> J.String v) e.mcp_servers);
       ("closing", J.opt (fun v -> J.String v) e.closing);
       ("omitted", J.opt (fun v -> J.String v) e.omitted);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let selected_plugin_messages_of_json j : selected_plugin_messages =
  {
    intro = (match J.find "intro" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    search_tools = (match J.find "search_tools" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    skill_namespace = (match J.find "skill_namespace" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    apps = (match J.find "apps" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    mcp_servers = (match J.find "mcp_servers" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    closing = (match J.find "closing" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    omitted = (match J.find "omitted" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "intro"; "search_tools"; "skill_namespace"; "apps"; "mcp_servers"; "closing"; "omitted" ];
  }

(* PluginRecommendationMessages (plugins.rs) *)
type plugin_recommendation_messages = {
  intro : string option;
  extra : (string * J.t) list;
}
let plugin_recommendation_messages_to_json (e : plugin_recommendation_messages) =
  J.obj
    ([
       ("intro", J.opt (fun v -> J.String v) e.intro);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let plugin_recommendation_messages_of_json j : plugin_recommendation_messages =
  {
    intro = (match J.find "intro" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "intro" ];
  }

(* PluginMessages (plugins.rs) *)
type plugin_messages = {
  generic : generic_plugin_messages option;
  selected : selected_plugin_messages option;
  recommendations : plugin_recommendation_messages option;
  extra : (string * J.t) list;
}
let plugin_messages_to_json (e : plugin_messages) =
  J.obj
    ([
       ("generic", J.opt (fun v -> generic_plugin_messages_to_json v) e.generic);
       ("selected", J.opt (fun v -> selected_plugin_messages_to_json v) e.selected);
       ("recommendations", J.opt (fun v -> plugin_recommendation_messages_to_json v) e.recommendations);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let plugin_messages_of_json j : plugin_messages =
  {
    generic = (match J.find "generic" j with None | Some J.Null -> None | Some v -> Some (generic_plugin_messages_of_json v));
    selected = (match J.find "selected" j with None | Some J.Null -> None | Some v -> Some (selected_plugin_messages_of_json v));
    recommendations = (match J.find "recommendations" j with None | Some J.Null -> None | Some v -> Some (plugin_recommendation_messages_of_json v));
    extra = Proto.extra_fields j [ "generic"; "selected"; "recommendations" ];
  }

(* ToolMessage (openai_models.rs) *)
type tool_message = {
  description : string option;
  parameters : string option;
  extra : (string * J.t) list;
}
let tool_message_to_json (e : tool_message) =
  J.obj
    ([
       ("description", J.opt (fun v -> J.String v) e.description);
       ("parameters", J.opt (fun v -> J.String v) e.parameters);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let tool_message_of_json j : tool_message =
  {
    description = (match J.find "description" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    parameters = (match J.find "parameters" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "description"; "parameters" ];
  }

(* HistoryToolMessages (memento_v2.rs) *)
type history_tool_messages = {
  namespace_description : string option;
  list_windows : tool_message option;
  list_items : tool_message option;
  read_item : tool_message option;
  search_contents : tool_message option;
  extra : (string * J.t) list;
}
let history_tool_messages_to_json (e : history_tool_messages) =
  J.obj
    ([
       ("namespace_description", J.opt (fun v -> J.String v) e.namespace_description);
       ("list_windows", J.opt (fun v -> tool_message_to_json v) e.list_windows);
       ("list_items", J.opt (fun v -> tool_message_to_json v) e.list_items);
       ("read_item", J.opt (fun v -> tool_message_to_json v) e.read_item);
       ("search_contents", J.opt (fun v -> tool_message_to_json v) e.search_contents);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let history_tool_messages_of_json j : history_tool_messages =
  {
    namespace_description = (match J.find "namespace_description" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    list_windows = (match J.find "list_windows" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    list_items = (match J.find "list_items" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    read_item = (match J.find "read_item" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    search_contents = (match J.find "search_contents" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    extra = Proto.extra_fields j [ "namespace_description"; "list_windows"; "list_items"; "read_item"; "search_contents" ];
  }

(* NotesToolMessages (memento_v2.rs) *)
type notes_tool_messages = {
  namespace_description : string option;
  list_files_by_prefix : tool_message option;
  read_file : tool_message option;
  search_contents : tool_message option;
  append_to_file : tool_message option;
  write_file : tool_message option;
  extra : (string * J.t) list;
}
let notes_tool_messages_to_json (e : notes_tool_messages) =
  J.obj
    ([
       ("namespace_description", J.opt (fun v -> J.String v) e.namespace_description);
       ("list_files_by_prefix", J.opt (fun v -> tool_message_to_json v) e.list_files_by_prefix);
       ("read_file", J.opt (fun v -> tool_message_to_json v) e.read_file);
       ("search_contents", J.opt (fun v -> tool_message_to_json v) e.search_contents);
       ("append_to_file", J.opt (fun v -> tool_message_to_json v) e.append_to_file);
       ("write_file", J.opt (fun v -> tool_message_to_json v) e.write_file);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let notes_tool_messages_of_json j : notes_tool_messages =
  {
    namespace_description = (match J.find "namespace_description" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    list_files_by_prefix = (match J.find "list_files_by_prefix" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    read_file = (match J.find "read_file" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    search_contents = (match J.find "search_contents" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    append_to_file = (match J.find "append_to_file" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    write_file = (match J.find "write_file" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    extra = Proto.extra_fields j [ "namespace_description"; "list_files_by_prefix"; "read_file"; "search_contents"; "append_to_file"; "write_file" ];
  }

(* ContextManagementToolMessages (memento_v2.rs) *)
type context_management_tool_messages = {
  new_context : tool_message option;
  get_context_remaining : tool_message option;
  extra : (string * J.t) list;
}
let context_management_tool_messages_to_json (e : context_management_tool_messages) =
  J.obj
    ([
       ("new_context", J.opt (fun v -> tool_message_to_json v) e.new_context);
       ("get_context_remaining", J.opt (fun v -> tool_message_to_json v) e.get_context_remaining);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let context_management_tool_messages_of_json j : context_management_tool_messages =
  {
    new_context = (match J.find "new_context" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    get_context_remaining = (match J.find "get_context_remaining" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    extra = Proto.extra_fields j [ "new_context"; "get_context_remaining" ];
  }

(* IncrementalToolMessages (incremental_tools.rs) *)
type incremental_tool_messages = {
  tool_update_hint : string option;
  removed_tools_header : string option;
  removed_namespaces_header : string option;
  added_direct_tool_namespaces_header : string option;
  removed_direct_tool_namespaces_header : string option;
  deferred_tools_exec_header : string option;
  deferred_tools_search_header : string option;
  namespace_instructions_prefix : string option;
  namespace_instructions_cleared : string option;
  exec_tools_update_hint : string option;
  exec_tools_removed_definitions_header : string option;
  extra : (string * J.t) list;
}
let incremental_tool_messages_to_json (e : incremental_tool_messages) =
  J.obj
    ([
       ("tool_update_hint", J.opt (fun v -> J.String v) e.tool_update_hint);
       ("removed_tools_header", J.opt (fun v -> J.String v) e.removed_tools_header);
       ("removed_namespaces_header", J.opt (fun v -> J.String v) e.removed_namespaces_header);
       ("added_direct_tool_namespaces_header", J.opt (fun v -> J.String v) e.added_direct_tool_namespaces_header);
       ("removed_direct_tool_namespaces_header", J.opt (fun v -> J.String v) e.removed_direct_tool_namespaces_header);
       ("deferred_tools_exec_header", J.opt (fun v -> J.String v) e.deferred_tools_exec_header);
       ("deferred_tools_search_header", J.opt (fun v -> J.String v) e.deferred_tools_search_header);
       ("namespace_instructions_prefix", J.opt (fun v -> J.String v) e.namespace_instructions_prefix);
       ("namespace_instructions_cleared", J.opt (fun v -> J.String v) e.namespace_instructions_cleared);
       ("exec_tools_update_hint", J.opt (fun v -> J.String v) e.exec_tools_update_hint);
       ("exec_tools_removed_definitions_header", J.opt (fun v -> J.String v) e.exec_tools_removed_definitions_header);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let incremental_tool_messages_of_json j : incremental_tool_messages =
  {
    tool_update_hint = (match J.find "tool_update_hint" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    removed_tools_header = (match J.find "removed_tools_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    removed_namespaces_header = (match J.find "removed_namespaces_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    added_direct_tool_namespaces_header = (match J.find "added_direct_tool_namespaces_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    removed_direct_tool_namespaces_header = (match J.find "removed_direct_tool_namespaces_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    deferred_tools_exec_header = (match J.find "deferred_tools_exec_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    deferred_tools_search_header = (match J.find "deferred_tools_search_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    namespace_instructions_prefix = (match J.find "namespace_instructions_prefix" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    namespace_instructions_cleared = (match J.find "namespace_instructions_cleared" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    exec_tools_update_hint = (match J.find "exec_tools_update_hint" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    exec_tools_removed_definitions_header = (match J.find "exec_tools_removed_definitions_header" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "tool_update_hint"; "removed_tools_header"; "removed_namespaces_header"; "added_direct_tool_namespaces_header"; "removed_direct_tool_namespaces_header"; "deferred_tools_exec_header"; "deferred_tools_search_header"; "namespace_instructions_prefix"; "namespace_instructions_cleared"; "exec_tools_update_hint"; "exec_tools_removed_definitions_header" ];
  }

(* IndirectDescriptionPrefixes (openai_models.rs) *)
type indirect_description_prefixes = {
  namespaces : (string * string) list option;
  builtin_tool_namespaces : (string * string) list option;
  mcp_servers : (string * string) list option;
  extra : (string * J.t) list;
}
let indirect_description_prefixes_to_json (e : indirect_description_prefixes) =
  J.obj
    ([
       ("namespaces", J.opt (fun v -> J.Object (List.map (fun (k,v) -> (k, J.String v)) v)) e.namespaces);
       ("builtin_tool_namespaces", J.opt (fun v -> J.Object (List.map (fun (k,v) -> (k, J.String v)) v)) e.builtin_tool_namespaces);
       ("mcp_servers", J.opt (fun v -> J.Object (List.map (fun (k,v) -> (k, J.String v)) v)) e.mcp_servers);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let indirect_description_prefixes_of_json j : indirect_description_prefixes =
  {
    namespaces = (match J.find "namespaces" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Object fs -> List.filter_map (fun (k,v) -> match v with J.String s -> Some (k,s) | _ -> None) fs | _ -> [])));
    builtin_tool_namespaces = (match J.find "builtin_tool_namespaces" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Object fs -> List.filter_map (fun (k,v) -> match v with J.String s -> Some (k,s) | _ -> None) fs | _ -> [])));
    mcp_servers = (match J.find "mcp_servers" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Object fs -> List.filter_map (fun (k,v) -> match v with J.String s -> Some (k,s) | _ -> None) fs | _ -> [])));
    extra = Proto.extra_fields j [ "namespaces"; "builtin_tool_namespaces"; "mcp_servers" ];
  }

(* MultiAgentToolMessages (openai_models.rs) *)
type multi_agent_tool_messages = {
  spawn_agent : tool_message option;
  send_message : tool_message option;
  followup_task : tool_message option;
  wait_agent : tool_message option;
  interrupt_agent : tool_message option;
  stop_agent : tool_message option;
  list_agents : tool_message option;
  create_channel : tool_message option;
  get_channels : tool_message option;
  list_threads : tool_message option;
  search_posts : tool_message option;
  read_thread : tool_message option;
  read_post : tool_message option;
  subscribe : tool_message option;
  unsubscribe : tool_message option;
  post : tool_message option;
  extra : (string * J.t) list;
}
let multi_agent_tool_messages_to_json (e : multi_agent_tool_messages) =
  J.obj
    ([
       ("spawn_agent", J.opt (fun v -> tool_message_to_json v) e.spawn_agent);
       ("send_message", J.opt (fun v -> tool_message_to_json v) e.send_message);
       ("followup_task", J.opt (fun v -> tool_message_to_json v) e.followup_task);
       ("wait_agent", J.opt (fun v -> tool_message_to_json v) e.wait_agent);
       ("interrupt_agent", J.opt (fun v -> tool_message_to_json v) e.interrupt_agent);
       ("stop_agent", J.opt (fun v -> tool_message_to_json v) e.stop_agent);
       ("list_agents", J.opt (fun v -> tool_message_to_json v) e.list_agents);
       ("create_channel", J.opt (fun v -> tool_message_to_json v) e.create_channel);
       ("get_channels", J.opt (fun v -> tool_message_to_json v) e.get_channels);
       ("list_threads", J.opt (fun v -> tool_message_to_json v) e.list_threads);
       ("search_posts", J.opt (fun v -> tool_message_to_json v) e.search_posts);
       ("read_thread", J.opt (fun v -> tool_message_to_json v) e.read_thread);
       ("read_post", J.opt (fun v -> tool_message_to_json v) e.read_post);
       ("subscribe", J.opt (fun v -> tool_message_to_json v) e.subscribe);
       ("unsubscribe", J.opt (fun v -> tool_message_to_json v) e.unsubscribe);
       ("post", J.opt (fun v -> tool_message_to_json v) e.post);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let multi_agent_tool_messages_of_json j : multi_agent_tool_messages =
  {
    spawn_agent = (match J.find "spawn_agent" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    send_message = (match J.find "send_message" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    followup_task = (match J.find "followup_task" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    wait_agent = (match J.find "wait_agent" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    interrupt_agent = (match J.find "interrupt_agent" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    stop_agent = (match J.find "stop_agent" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    list_agents = (match J.find "list_agents" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    create_channel = (match J.find "create_channel" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    get_channels = (match J.find "get_channels" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    list_threads = (match J.find "list_threads" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    search_posts = (match J.find "search_posts" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    read_thread = (match J.find "read_thread" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    read_post = (match J.find "read_post" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    subscribe = (match J.find "subscribe" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    unsubscribe = (match J.find "unsubscribe" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    post = (match J.find "post" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    extra = Proto.extra_fields j [ "spawn_agent"; "send_message"; "followup_task"; "wait_agent"; "interrupt_agent"; "stop_agent"; "list_agents"; "create_channel"; "get_channels"; "list_threads"; "search_posts"; "read_thread"; "read_post"; "subscribe"; "unsubscribe"; "post" ];
  }

(* CodeModeToolMessages (openai_models.rs) *)
type code_mode_tool_messages = {
  exec : tool_message option;
  wait : tool_message option;
  deferred_nested_tools_guidance : string option;
  mcp_typescript_preamble : string option;
  extra : (string * J.t) list;
}
let code_mode_tool_messages_to_json (e : code_mode_tool_messages) =
  J.obj
    ([
       ("exec", J.opt (fun v -> tool_message_to_json v) e.exec);
       ("wait", J.opt (fun v -> tool_message_to_json v) e.wait);
       ("deferred_nested_tools_guidance", J.opt (fun v -> J.String v) e.deferred_nested_tools_guidance);
       ("mcp_typescript_preamble", J.opt (fun v -> J.String v) e.mcp_typescript_preamble);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let code_mode_tool_messages_of_json j : code_mode_tool_messages =
  {
    exec = (match J.find "exec" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    wait = (match J.find "wait" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    deferred_nested_tools_guidance = (match J.find "deferred_nested_tools_guidance" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    mcp_typescript_preamble = (match J.find "mcp_typescript_preamble" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "exec"; "wait"; "deferred_nested_tools_guidance"; "mcp_typescript_preamble" ];
  }

(* McpResourceToolMessages (openai_models.rs) *)
type mcp_resource_tool_messages = {
  list_mcp_resources : tool_message option;
  list_mcp_resource_templates : tool_message option;
  read_mcp_resource : tool_message option;
  extra : (string * J.t) list;
}
let mcp_resource_tool_messages_to_json (e : mcp_resource_tool_messages) =
  J.obj
    ([
       ("list_mcp_resources", J.opt (fun v -> tool_message_to_json v) e.list_mcp_resources);
       ("list_mcp_resource_templates", J.opt (fun v -> tool_message_to_json v) e.list_mcp_resource_templates);
       ("read_mcp_resource", J.opt (fun v -> tool_message_to_json v) e.read_mcp_resource);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let mcp_resource_tool_messages_of_json j : mcp_resource_tool_messages =
  {
    list_mcp_resources = (match J.find "list_mcp_resources" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    list_mcp_resource_templates = (match J.find "list_mcp_resource_templates" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    read_mcp_resource = (match J.find "read_mcp_resource" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    extra = Proto.extra_fields j [ "list_mcp_resources"; "list_mcp_resource_templates"; "read_mcp_resource" ];
  }

(* ToolMessages (openai_models.rs) *)
type tool_messages = {
  history : history_tool_messages option;
  notes : notes_tool_messages option;
  context_management : context_management_tool_messages option;
  incremental_tools : incremental_tool_messages option;
  functions_namespace_functions_description_prefixes : (string * string) list option;
  description_prefix_budget_bytes : int64 option;
  indirect_description_prefixes : indirect_description_prefixes option;
  send_user_message_async : tool_message option;
  send_message_to_user_async : tool_message option;
  multi_agent : multi_agent_tool_messages option;
  code_mode : code_mode_tool_messages option;
  mcp_resources : mcp_resource_tool_messages option;
  extra : (string * J.t) list;
}
let tool_messages_to_json (e : tool_messages) =
  J.obj
    ([
       ("history", J.opt (fun v -> history_tool_messages_to_json v) e.history);
       ("notes", J.opt (fun v -> notes_tool_messages_to_json v) e.notes);
       ("context_management", J.opt (fun v -> context_management_tool_messages_to_json v) e.context_management);
       ("incremental_tools", J.opt (fun v -> incremental_tool_messages_to_json v) e.incremental_tools);
       ("functions_namespace_functions_description_prefixes", J.opt (fun v -> J.Object (List.map (fun (k,v) -> (k, J.String v)) v)) e.functions_namespace_functions_description_prefixes);
       ("description_prefix_budget_bytes", J.opt (fun v -> J.int64 v) e.description_prefix_budget_bytes);
       ("indirect_description_prefixes", J.opt (fun v -> indirect_description_prefixes_to_json v) e.indirect_description_prefixes);
       ("send_user_message_async", J.opt (fun v -> tool_message_to_json v) e.send_user_message_async);
       ("send_message_to_user_async", J.opt (fun v -> tool_message_to_json v) e.send_message_to_user_async);
       ("multi_agent", J.opt (fun v -> multi_agent_tool_messages_to_json v) e.multi_agent);
       ("code_mode", J.opt (fun v -> code_mode_tool_messages_to_json v) e.code_mode);
       ("mcp_resources", J.opt (fun v -> mcp_resource_tool_messages_to_json v) e.mcp_resources);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let tool_messages_of_json j : tool_messages =
  {
    history = (match J.find "history" j with None | Some J.Null -> None | Some v -> Some (history_tool_messages_of_json v));
    notes = (match J.find "notes" j with None | Some J.Null -> None | Some v -> Some (notes_tool_messages_of_json v));
    context_management = (match J.find "context_management" j with None | Some J.Null -> None | Some v -> Some (context_management_tool_messages_of_json v));
    incremental_tools = (match J.find "incremental_tools" j with None | Some J.Null -> None | Some v -> Some (incremental_tool_messages_of_json v));
    functions_namespace_functions_description_prefixes = (match J.find "functions_namespace_functions_description_prefixes" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Object fs -> List.filter_map (fun (k,v) -> match v with J.String s -> Some (k,s) | _ -> None) fs | _ -> [])));
    description_prefix_budget_bytes = (match J.find "description_prefix_budget_bytes" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    indirect_description_prefixes = (match J.find "indirect_description_prefixes" j with None | Some J.Null -> None | Some v -> Some (indirect_description_prefixes_of_json v));
    send_user_message_async = (match J.find "send_user_message_async" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    send_message_to_user_async = (match J.find "send_message_to_user_async" j with None | Some J.Null -> None | Some v -> Some (tool_message_of_json v));
    multi_agent = (match J.find "multi_agent" j with None | Some J.Null -> None | Some v -> Some (multi_agent_tool_messages_of_json v));
    code_mode = (match J.find "code_mode" j with None | Some J.Null -> None | Some v -> Some (code_mode_tool_messages_of_json v));
    mcp_resources = (match J.find "mcp_resources" j with None | Some J.Null -> None | Some v -> Some (mcp_resource_tool_messages_of_json v));
    extra = Proto.extra_fields j [ "history"; "notes"; "context_management"; "incremental_tools"; "functions_namespace_functions_description_prefixes"; "description_prefix_budget_bytes"; "indirect_description_prefixes"; "send_user_message_async"; "send_message_to_user_async"; "multi_agent"; "code_mode"; "mcp_resources" ];
  }

(* GranularApprovalMessages (openai_models.rs) *)
type granular_approval_messages = {
  intro : string option;
  prompted_categories : string option;
  rejected_categories : string option;
  extra : (string * J.t) list;
}
let granular_approval_messages_to_json (e : granular_approval_messages) =
  J.obj
    ([
       ("intro", J.opt (fun v -> J.String v) e.intro);
       ("prompted_categories", J.opt (fun v -> J.String v) e.prompted_categories);
       ("rejected_categories", J.opt (fun v -> J.String v) e.rejected_categories);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let granular_approval_messages_of_json j : granular_approval_messages =
  {
    intro = (match J.find "intro" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    prompted_categories = (match J.find "prompted_categories" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    rejected_categories = (match J.find "rejected_categories" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "intro"; "prompted_categories"; "rejected_categories" ];
  }

(* ApprovalMessages (openai_models.rs) *)
type approval_messages = {
  on_request : string option;
  on_request_auto_review : string option;
  never : string option;
  unless_trusted : string option;
  request_permissions : string option;
  auto_review_suffix : string option;
  granular : granular_approval_messages option;
  extra : (string * J.t) list;
}
let approval_messages_to_json (e : approval_messages) =
  J.obj
    ([
       ("on_request", J.some (null_or (fun v -> J.String v) e.on_request));
       ("on_request_auto_review", J.some (null_or (fun v -> J.String v) e.on_request_auto_review));
       ("never", J.some (null_or (fun v -> J.String v) e.never));
       ("unless_trusted", J.some (null_or (fun v -> J.String v) e.unless_trusted));
       ("request_permissions", J.opt (fun v -> J.String v) e.request_permissions);
       ("auto_review_suffix", J.opt (fun v -> J.String v) e.auto_review_suffix);
       ("granular", J.opt (fun v -> granular_approval_messages_to_json v) e.granular);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let approval_messages_of_json j : approval_messages =
  {
    on_request = (match J.find "on_request" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    on_request_auto_review = (match J.find "on_request_auto_review" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    never = (match J.find "never" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    unless_trusted = (match J.find "unless_trusted" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    request_permissions =
      (match
         (match J.find "request_permissions" j with
          | Some _ as v -> v
          | None -> J.find "request_permissions_tool" j)
       with
       | None | Some J.Null -> None
       | Some v -> Some (match v with J.String s -> s | _ -> ""));
    auto_review_suffix = (match J.find "auto_review_suffix" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    granular = (match J.find "granular" j with None | Some J.Null -> None | Some v -> Some (granular_approval_messages_of_json v));
    extra = Proto.extra_fields j [ "on_request"; "on_request_auto_review"; "never"; "unless_trusted"; "request_permissions"; "request_permissions_tool"; "auto_review_suffix"; "granular" ];
  }

(* CollaborationModeMessages (openai_models.rs) *)
type collaboration_mode_messages = {
  initial : string option;
  default : string option;
  plan : string option;
  extra : (string * J.t) list;
}
let collaboration_mode_messages_to_json (e : collaboration_mode_messages) =
  J.obj
    ([
       ("initial", J.opt (fun v -> J.String v) e.initial);
       ("default", J.some (null_or (fun v -> J.String v) e.default));
       ("plan", J.some (null_or (fun v -> J.String v) e.plan));
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let collaboration_mode_messages_of_json j : collaboration_mode_messages =
  {
    initial = (match J.find "initial" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    default = (match J.find "default" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    plan = (match J.find "plan" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "initial"; "default"; "plan" ];
  }

(* AutoReviewMessages (openai_models.rs) *)
type auto_review_messages = {
  deny_threshold_basis_points : int64 option;
  policy : string option;
  policy_template : string option;
  node_repl_policy : string option;
  rejection_instructions : string option;
  timeout_instructions : string option;
  extra : (string * J.t) list;
}
let auto_review_messages_to_json (e : auto_review_messages) =
  J.obj
    ([
       ("deny_threshold_basis_points", J.opt (fun v -> J.int64 v) e.deny_threshold_basis_points);
       ("policy", J.some (null_or (fun v -> J.String v) e.policy));
       ("policy_template", J.some (null_or (fun v -> J.String v) e.policy_template));
       ("node_repl_policy", J.opt (fun v -> J.String v) e.node_repl_policy);
       ("rejection_instructions", J.some (null_or (fun v -> J.String v) e.rejection_instructions));
       ("timeout_instructions", J.some (null_or (fun v -> J.String v) e.timeout_instructions));
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let auto_review_messages_of_json j : auto_review_messages =
  {
    deny_threshold_basis_points = (match J.find "deny_threshold_basis_points" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    policy = (match J.find "policy" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    policy_template = (match J.find "policy_template" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    node_repl_policy = (match J.find "node_repl_policy" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    rejection_instructions = (match J.find "rejection_instructions" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    timeout_instructions = (match J.find "timeout_instructions" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "deny_threshold_basis_points"; "policy"; "policy_template"; "node_repl_policy"; "rejection_instructions"; "timeout_instructions" ];
  }

(* PermissionMessages (openai_models.rs) *)
type permission_messages = {
  danger_full_access : string option;
  workspace_write : string option;
  read_only : string option;
  approved_prefixes : string option;
  approved_command_prefix_saved : string option;
  writable_root : string option;
  writable_roots : string option;
  omitted_paths : string option;
  denied_reads : string option;
  extra : (string * J.t) list;
}
let permission_messages_to_json (e : permission_messages) =
  J.obj
    ([
       ("danger_full_access", J.some (null_or (fun v -> J.String v) e.danger_full_access));
       ("workspace_write", J.some (null_or (fun v -> J.String v) e.workspace_write));
       ("read_only", J.some (null_or (fun v -> J.String v) e.read_only));
       ("approved_prefixes", J.opt (fun v -> J.String v) e.approved_prefixes);
       ("approved_command_prefix_saved", J.opt (fun v -> J.String v) e.approved_command_prefix_saved);
       ("writable_root", J.opt (fun v -> J.String v) e.writable_root);
       ("writable_roots", J.opt (fun v -> J.String v) e.writable_roots);
       ("omitted_paths", J.opt (fun v -> J.String v) e.omitted_paths);
       ("denied_reads", J.opt (fun v -> J.String v) e.denied_reads);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let permission_messages_of_json j : permission_messages =
  {
    danger_full_access = (match J.find "danger_full_access" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    workspace_write = (match J.find "workspace_write" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    read_only = (match J.find "read_only" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    approved_prefixes = (match J.find "approved_prefixes" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    approved_command_prefix_saved = (match J.find "approved_command_prefix_saved" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    writable_root = (match J.find "writable_root" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    writable_roots = (match J.find "writable_roots" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    omitted_paths = (match J.find "omitted_paths" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    denied_reads = (match J.find "denied_reads" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "danger_full_access"; "workspace_write"; "read_only"; "approved_prefixes"; "approved_command_prefix_saved"; "writable_root"; "writable_roots"; "omitted_paths"; "denied_reads" ];
  }

(* MultiAgentRoleMessages (openai_models.rs) *)
type multi_agent_role_messages = {
  root : string option;
  subagent : string option;
  extra : (string * J.t) list;
}
let multi_agent_role_messages_to_json (e : multi_agent_role_messages) =
  J.obj
    ([
       ("root", J.some (null_or (fun v -> J.String v) e.root));
       ("subagent", J.some (null_or (fun v -> J.String v) e.subagent));
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let multi_agent_role_messages_of_json j : multi_agent_role_messages =
  {
    root = (match J.find "root" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    subagent = (match J.find "subagent" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "root"; "subagent" ];
  }

(* MultiAgentModeMessages (openai_models.rs) *)
type multi_agent_mode_messages = {
  explicit : string option;
  proactive : string option;
  hint_text : string option;
  extra : (string * J.t) list;
}
let multi_agent_mode_messages_to_json (e : multi_agent_mode_messages) =
  J.obj
    ([
       ("explicit", J.some (null_or (fun v -> J.String v) e.explicit));
       ("proactive", J.some (null_or (fun v -> J.String v) e.proactive));
       ("hint_text", J.some (null_or (fun v -> J.String v) e.hint_text));
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let multi_agent_mode_messages_of_json j : multi_agent_mode_messages =
  {
    explicit = (match J.find "explicit" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    proactive = (match J.find "proactive" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    hint_text = (match J.find "hint_text" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "explicit"; "proactive"; "hint_text" ];
  }

(* MultiAgentMessages (openai_models.rs) *)
type multi_agent_messages = {
  role : multi_agent_role_messages option;
  mode : multi_agent_mode_messages option;
  extra : (string * J.t) list;
}
let multi_agent_messages_to_json (e : multi_agent_messages) =
  J.obj
    ([
       ("role", J.some (null_or multi_agent_role_messages_to_json e.role));
       ("mode", J.some (null_or multi_agent_mode_messages_to_json e.mode));
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let multi_agent_messages_of_json j : multi_agent_messages =
  {
    role = (match J.find "role" j with None | Some J.Null -> None | Some v -> Some (multi_agent_role_messages_of_json v));
    mode = (match J.find "mode" j with None | Some J.Null -> None | Some v -> Some (multi_agent_mode_messages_of_json v));
    extra = Proto.extra_fields j [ "role"; "mode" ];
  }

(* ModelTokenBudgetConfig (openai_models.rs) *)
type model_token_budget_config = {
  enabled : bool;
  use_history_notes_extension : bool;
  history_notes_tools_in_code_mode : bool;
  history_notes_api_version : string option;
  reminder_threshold_tokens : int64;
  reminder_message_template : string;
  guidance_message : string;
  auto_compact_fallback_prompt : string;
  auto_compact_fallback_buffer_tokens : int64;
  extra : (string * J.t) list;
}
let model_token_budget_config_to_json (e : model_token_budget_config) =
  J.obj
    ([
       ("enabled", J.some (J.Bool e.enabled));
       ("use_history_notes_extension", J.some (J.Bool e.use_history_notes_extension));
       ("history_notes_tools_in_code_mode", J.some (J.Bool e.history_notes_tools_in_code_mode));
       ("history_notes_api_version", J.opt (fun v -> J.String v) e.history_notes_api_version);
       ("reminder_threshold_tokens", J.some (J.int64 e.reminder_threshold_tokens));
       ("reminder_message_template", J.some (J.String e.reminder_message_template));
       ("guidance_message", J.some (J.String e.guidance_message));
       ("auto_compact_fallback_prompt", J.some (J.String e.auto_compact_fallback_prompt));
       ("auto_compact_fallback_buffer_tokens", J.some (J.int64 e.auto_compact_fallback_buffer_tokens));
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let model_token_budget_config_of_json j : model_token_budget_config =
  {
    enabled = (match (Option.value (J.find "enabled" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    use_history_notes_extension = (match (Option.value (J.find "use_history_notes_extension" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    history_notes_tools_in_code_mode = (match (Option.value (J.find "history_notes_tools_in_code_mode" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    history_notes_api_version = (match J.find "history_notes_api_version" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    reminder_threshold_tokens = (match J.as_int64 (Option.value (J.find "reminder_threshold_tokens" j) ~default:J.Null) with Some i -> i | None -> 0L);
    reminder_message_template = (match (Option.value (J.find "reminder_message_template" j) ~default:J.Null) with J.String s -> s | _ -> "");
    guidance_message = (match (Option.value (J.find "guidance_message" j) ~default:J.Null) with J.String s -> s | _ -> "");
    auto_compact_fallback_prompt = (match (Option.value (J.find "auto_compact_fallback_prompt" j) ~default:J.Null) with J.String s -> s | _ -> "");
    auto_compact_fallback_buffer_tokens = (match J.as_int64 (Option.value (J.find "auto_compact_fallback_buffer_tokens" j) ~default:J.Null) with Some i -> i | None -> 0L);
    extra = Proto.extra_fields j [ "enabled"; "use_history_notes_extension"; "history_notes_tools_in_code_mode"; "history_notes_api_version"; "reminder_threshold_tokens"; "reminder_message_template"; "guidance_message"; "auto_compact_fallback_prompt"; "auto_compact_fallback_buffer_tokens" ];
  }

(* GuardianV2TranscriptModelConfig (guardian_v2.rs) *)
type guardian_v2_transcript_model_config = {
  sources : string list option;
  include_images : bool option;
  max_message_entry_tokens : int64 option;
  max_tool_entry_tokens : int64 option;
  max_message_transcript_tokens : int64 option;
  max_tool_transcript_tokens : int64 option;
  max_recent_non_user_entries : int64 option;
  extra : (string * J.t) list;
}
let guardian_v2_transcript_model_config_to_json (e : guardian_v2_transcript_model_config) =
  J.obj
    ([
       ("sources", J.opt (fun v -> J.Array (List.map (fun v -> J.String v) v)) e.sources);
       ("include_images", J.opt (fun v -> J.Bool v) e.include_images);
       ("max_message_entry_tokens", J.opt (fun v -> J.int64 v) e.max_message_entry_tokens);
       ("max_tool_entry_tokens", J.opt (fun v -> J.int64 v) e.max_tool_entry_tokens);
       ("max_message_transcript_tokens", J.opt (fun v -> J.int64 v) e.max_message_transcript_tokens);
       ("max_tool_transcript_tokens", J.opt (fun v -> J.int64 v) e.max_tool_transcript_tokens);
       ("max_recent_non_user_entries", J.opt (fun v -> J.int64 v) e.max_recent_non_user_entries);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let guardian_v2_transcript_model_config_of_json j : guardian_v2_transcript_model_config =
  {
    sources = (match J.find "sources" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Array xs -> List.map (fun v -> (match v with J.String s -> s | _ -> "")) xs | _ -> [])));
    include_images = (match J.find "include_images" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Bool b -> b | _ -> false)));
    max_message_entry_tokens = (match J.find "max_message_entry_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    max_tool_entry_tokens = (match J.find "max_tool_entry_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    max_message_transcript_tokens = (match J.find "max_message_transcript_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    max_tool_transcript_tokens = (match J.find "max_tool_transcript_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    max_recent_non_user_entries = (match J.find "max_recent_non_user_entries" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    extra = Proto.extra_fields j [ "sources"; "include_images"; "max_message_entry_tokens"; "max_tool_entry_tokens"; "max_message_transcript_tokens"; "max_tool_transcript_tokens"; "max_recent_non_user_entries" ];
  }

(* AsyncClassifierMode (guardian_v2.rs, snake_case, default
   Conversation; legacy modes retained for config/catalog compat.
   Round 30: was an opaque J.t field). *)
type async_classifier_mode =
  | Classifier_snapshot
  | Classifier_conversation

let async_classifier_mode_default = Classifier_conversation

let async_classifier_mode_to_string = function
  | Classifier_snapshot -> "snapshot"
  | Classifier_conversation -> "conversation"

let async_classifier_mode_of_string = function
  | "snapshot" -> Ok Classifier_snapshot
  | "conversation" -> Ok Classifier_conversation
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `snapshot` or `conversation`"
           other)

(* GuardianV2ModelConfig (guardian_v2.rs) *)
type guardian_v2_model_config = {
  async_classifier_mode : async_classifier_mode option;
  async_classifier_conversation_token_limit : int64 option;
  classifier_instructions : string option;
  review_threshold_basis_points : int64 option;
  max_tool_call_lag : int64 option;
  reasoning_effort : Cfg.reasoning_effort option;
  transcript : guardian_v2_transcript_model_config option;
  max_action_tokens : int64 option;
  max_classifier_instruction_tokens : int64 option;
  reuse_parent_compaction : bool option;
  max_parent_compaction_tokens : int64 option;
  extra : (string * J.t) list;
}
let guardian_v2_model_config_to_json (e : guardian_v2_model_config) =
  J.obj
    ([
       ("async_classifier_mode", J.opt (fun v -> J.String (async_classifier_mode_to_string v)) e.async_classifier_mode);
       ("async_classifier_conversation_token_limit", J.opt (fun v -> J.int64 v) e.async_classifier_conversation_token_limit);
       ("classifier_instructions", J.opt (fun v -> J.String v) e.classifier_instructions);
       ("review_threshold_basis_points", J.opt (fun v -> J.int64 v) e.review_threshold_basis_points);
       ("max_tool_call_lag", J.opt (fun v -> J.int64 v) e.max_tool_call_lag);
       ("reasoning_effort", J.opt (fun v -> Cfg.reasoning_effort_to_json v) e.reasoning_effort);
       ("transcript", J.opt (fun v -> guardian_v2_transcript_model_config_to_json v) e.transcript);
       ("max_action_tokens", J.opt (fun v -> J.int64 v) e.max_action_tokens);
       ("max_classifier_instruction_tokens", J.opt (fun v -> J.int64 v) e.max_classifier_instruction_tokens);
       ("reuse_parent_compaction", J.opt (fun v -> J.Bool v) e.reuse_parent_compaction);
       ("max_parent_compaction_tokens", J.opt (fun v -> J.int64 v) e.max_parent_compaction_tokens);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let guardian_v2_model_config_of_json j : guardian_v2_model_config =
  {
    async_classifier_mode = (match J.find "async_classifier_mode" j with Some (J.String s) -> (match async_classifier_mode_of_string s with Ok v -> Some v | Error _ -> None) | _ -> None);
    async_classifier_conversation_token_limit = (match J.find "async_classifier_conversation_token_limit" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    classifier_instructions = (match J.find "classifier_instructions" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    review_threshold_basis_points = (match J.find "review_threshold_basis_points" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    max_tool_call_lag = (match J.find "max_tool_call_lag" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    reasoning_effort = (match J.find "reasoning_effort" j with None | Some J.Null -> None | Some v -> Some ((match Cfg.reasoning_effort_of_json v with Ok v -> v | Error _ -> Cfg.Effort_medium)));
    transcript = (match J.find "transcript" j with None | Some J.Null -> None | Some v -> Some (guardian_v2_transcript_model_config_of_json v));
    max_action_tokens = (match J.find "max_action_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    max_classifier_instruction_tokens = (match J.find "max_classifier_instruction_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    reuse_parent_compaction = (match J.find "reuse_parent_compaction" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Bool b -> b | _ -> false)));
    max_parent_compaction_tokens = (match J.find "max_parent_compaction_tokens" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    extra = Proto.extra_fields j [ "async_classifier_mode"; "async_classifier_conversation_token_limit"; "classifier_instructions"; "review_threshold_basis_points"; "max_tool_call_lag"; "reasoning_effort"; "transcript"; "max_action_tokens"; "max_classifier_instruction_tokens"; "reuse_parent_compaction"; "max_parent_compaction_tokens" ];
  }

(* ConfirmationPolicies (openai_models.rs) *)
type confirmation_policies = {
  browser_use : string option;
  computer_use : string option;
  extra : (string * J.t) list;
}
let confirmation_policies_to_json (e : confirmation_policies) =
  J.obj
    ([
       ("browser_use", J.opt (fun v -> J.String v) e.browser_use);
       ("computer_use", J.opt (fun v -> J.String v) e.computer_use);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let confirmation_policies_of_json j : confirmation_policies =
  {
    browser_use = (match J.find "browser_use" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    computer_use = (match J.find "computer_use" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = Proto.extra_fields j [ "browser_use"; "computer_use" ];
  }

(* ModelMessages (openai_models.rs) *)
type model_messages = {
  async_compaction : async_compaction_messages option;
  persistent_turn_budget : persistent_turn_budget option;
  persistent_cost_budget : persistent_cost_budget option;
  apps : apps_messages option;
  plugins : plugin_messages option;
  content_filter_guidance : string option;
  persistent_instructions : string option;
  tools : tool_messages option;
  instructions_template : string option;
  approvals : approval_messages option;
  collaboration_modes : collaboration_mode_messages option;
  auto_review : auto_review_messages option;
  permissions : permission_messages option;
  multi_agent : multi_agent_messages option;
  token_budget : model_token_budget_config option;
  guardian_v2 : guardian_v2_model_config option;
  confirmation_policies : confirmation_policies option;
  intelligent_ui_instructions : string option;
  extra : (string * J.t) list;
}
let model_messages_to_json (e : model_messages) =
  J.obj
    ([
       ("async_compaction", J.opt (fun v -> async_compaction_messages_to_json v) e.async_compaction);
       ("persistent_turn_budget", J.opt (fun v -> persistent_turn_budget_to_json v) e.persistent_turn_budget);
       ("persistent_cost_budget", J.opt (fun v -> persistent_cost_budget_to_json v) e.persistent_cost_budget);
       ("apps", J.opt (fun v -> apps_messages_to_json v) e.apps);
       ("plugins", J.opt (fun v -> plugin_messages_to_json v) e.plugins);
       ("content_filter_guidance", J.opt (fun v -> J.String v) e.content_filter_guidance);
       ("persistent_instructions", J.opt (fun v -> J.String v) e.persistent_instructions);
       ("tools", J.opt (fun v -> tool_messages_to_json v) e.tools);
       ("instructions_template", J.some (null_or (fun v -> J.String v) e.instructions_template));
       ("approvals", J.some (null_or approval_messages_to_json e.approvals));
       ("collaboration_modes", J.some (null_or collaboration_mode_messages_to_json e.collaboration_modes));
       ("auto_review", J.some (null_or auto_review_messages_to_json e.auto_review));
       ("permissions", J.some (null_or permission_messages_to_json e.permissions));
       ("multi_agent", J.some (null_or multi_agent_messages_to_json e.multi_agent));
       ("token_budget", J.opt (fun v -> model_token_budget_config_to_json v) e.token_budget);
       ("guardian_v2", J.opt (fun v -> guardian_v2_model_config_to_json v) e.guardian_v2);
       ("confirmation_policies", J.opt (fun v -> confirmation_policies_to_json v) e.confirmation_policies);
       ("intelligent_ui_instructions", J.opt (fun v -> J.String v) e.intelligent_ui_instructions);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let model_messages_of_json j : model_messages =
  {
    async_compaction = (match J.find "async_compaction" j with None | Some J.Null -> None | Some v -> Some (async_compaction_messages_of_json v));
    persistent_turn_budget = (match J.find "persistent_turn_budget" j with None | Some J.Null -> None | Some v -> Some (persistent_turn_budget_of_json v));
    persistent_cost_budget = (match J.find "persistent_cost_budget" j with None | Some J.Null -> None | Some v -> Some (persistent_cost_budget_of_json v));
    apps = (match J.find "apps" j with None | Some J.Null -> None | Some v -> Some (apps_messages_of_json v));
    plugins = (match J.find "plugins" j with None | Some J.Null -> None | Some v -> Some (plugin_messages_of_json v));
    content_filter_guidance = (match J.find "content_filter_guidance" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    persistent_instructions = (match J.find "persistent_instructions" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    tools = (match J.find "tools" j with None | Some J.Null -> None | Some v -> Some (tool_messages_of_json v));
    instructions_template = (match J.find "instructions_template" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    approvals = (match J.find "approvals" j with None | Some J.Null -> None | Some v -> Some (approval_messages_of_json v));
    collaboration_modes = (match J.find "collaboration_modes" j with None | Some J.Null -> None | Some v -> Some (collaboration_mode_messages_of_json v));
    auto_review = (match J.find "auto_review" j with None | Some J.Null -> None | Some v -> Some (auto_review_messages_of_json v));
    permissions = (match J.find "permissions" j with None | Some J.Null -> None | Some v -> Some (permission_messages_of_json v));
    multi_agent = (match J.find "multi_agent" j with None | Some J.Null -> None | Some v -> Some (multi_agent_messages_of_json v));
    token_budget = (match J.find "token_budget" j with None | Some J.Null -> None | Some v -> Some (model_token_budget_config_of_json v));
    guardian_v2 = (match J.find "guardian_v2" j with None | Some J.Null -> None | Some v -> Some (guardian_v2_model_config_of_json v));
    confirmation_policies = (match J.find "confirmation_policies" j with None | Some J.Null -> None | Some v -> Some (confirmation_policies_of_json v));
    intelligent_ui_instructions =
      (match J.find "intelligent_ui_instructions" j with
       | Some (J.String v) -> Some v
       | _ -> None);
    extra = Proto.extra_fields j [ "async_compaction"; "persistent_turn_budget"; "persistent_cost_budget"; "apps"; "plugins"; "content_filter_guidance"; "persistent_instructions"; "tools"; "instructions_template"; "approvals"; "collaboration_modes"; "auto_review"; "permissions"; "multi_agent"; "token_budget"; "guardian_v2"; "confirmation_policies"; "intelligent_ui_instructions" ];
  }

(* Direct ModelMessages deserialize (openai_models.rs +
   plugins.rs + memento_v2.rs): the strict serde shape is
   validated before the total decoder fills fields, so a
   wrong-typed or duplicated known field anywhere in the
   sparse tools/plugins tree is an error instead of silently
   cleared wording; absent/null sections stay None and
   intelligent_ui_instructions stays DefaultOnError. *)
let model_messages_of_json_result j =
  match
    Codex_model_catalog_wire_validation.model_messages_validate_r j
  with
  | Error _ as err -> err
  | Ok () -> Ok (model_messages_of_json j)

(* ModelInfoUpgrade (openai_models.rs) *)
type model_info_upgrade = {
  model : string;
  migration_markdown : string;
  retirement_at : string option;
  extra : (string * J.t) list;
}
(* DateTime::parse_from_rfc3339 acceptance shape: full date, T/t/space
   separator in chrono is T only for RFC3339, seconds required,
   optional fractional seconds, Z or numeric offset. *)
let is_rfc3339_timestamp v =
  let n = String.length v in
  let digit i = i < n && v.[i] >= '0' && v.[i] <= '9' in
  let num i len =
    let rec go k acc =
      if k = len then Some acc
      else if digit (i + k) then
        go (k + 1) ((acc * 10) + (Char.code v.[i + k] - Char.code '0'))
      else None
    in
    go 0 0
  in
  let range i len lo hi =
    match num i len with Some x -> x >= lo && x <= hi | None -> false
  in
  let leap =
    match num 0 4 with
    | Some y -> y mod 4 = 0 && (y mod 100 <> 0 || y mod 400 = 0)
    | None -> false
  in
  let month_days =
    match num 5 2 with
    | Some (1 | 3 | 5 | 7 | 8 | 10 | 12) -> 31
    | Some (4 | 6 | 9 | 11) -> 30
    | Some 2 -> if leap then 29 else 28
    | _ -> 0
  in
  n >= 20
  && range 0 4 0 9999 && v.[4] = '-' && range 5 2 1 12 && v.[7] = '-'
  && range 8 2 1 month_days
  && (v.[10] = 'T' || v.[10] = 't')
  && range 11 2 0 23 && v.[13] = ':' && range 14 2 0 59 && v.[16] = ':'
  && range 17 2 0 60
  &&
  let i = ref 19 in
  (if !i < n && v.[!i] = '.' then begin
     incr i;
     let start = !i in
     while !i < n && digit !i do
       incr i
     done;
     !i > start
   end
   else true)
  &&
  if !i < n && (v.[!i] = 'Z' || v.[!i] = 'z') then !i + 1 = n
  else
    !i + 6 = n
    && (v.[!i] = '+' || v.[!i] = '-')
    && range (!i + 1) 2 0 23 && v.[!i + 3] = ':' && range (!i + 4) 2 0 59

let model_info_upgrade_to_json (e : model_info_upgrade) =
  J.obj
    ([
       ("model", J.some (J.String e.model));
       ("migration_markdown", J.some (J.String e.migration_markdown));
       ("retirement_at", J.opt (fun v -> J.String v) e.retirement_at);
     ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
let model_info_upgrade_of_json j : model_info_upgrade =
  {
    model = (match (Option.value (J.find "model" j) ~default:J.Null) with J.String s -> s | _ -> "");
    migration_markdown = (match (Option.value (J.find "migration_markdown" j) ~default:J.Null) with J.String s -> s | _ -> "");
    retirement_at =
      (match J.find "retirement_at" j with
       | Some (J.String v) when is_rfc3339_timestamp v -> Some v
       | _ -> None);
    extra = Proto.extra_fields j [ "model"; "migration_markdown"; "retirement_at" ];
  }

(* GuardianModelPolicy (openai_models/guardian.rs) *)
type guardian_review_mode =
  | Guardian_disabled | Guardian_synchronous | Guardian_adaptive
  | Guardian_unknown

let guardian_review_mode_to_string = function
  | Guardian_disabled -> "disabled"
  | Guardian_synchronous -> "synchronous"
  | Guardian_adaptive -> "adaptive"
  | Guardian_unknown -> "unknown"

let guardian_review_mode_of_string = function
  | "disabled" -> Guardian_disabled
  | "synchronous" -> Guardian_synchronous
  | "adaptive" -> Guardian_adaptive
  | _ -> Guardian_unknown (* serde(other): sync review, no fast path *)

type guardian_unscored_action =
  | Unscored_ignore | Unscored_age_score | Unscored_invalidate_score

let guardian_unscored_to_string = function
  | Unscored_ignore -> "ignore"
  | Unscored_age_score -> "age_score"
  | Unscored_invalidate_score -> "invalidate_score"

let guardian_unscored_of_string = function
  | "ignore" -> Unscored_ignore
  | "age_score" -> Unscored_age_score
  | _ -> Unscored_invalidate_score

type guardian_model_policy = {
  gp_computer_use : guardian_review_mode option;
  gp_shell : guardian_review_mode option;
  gp_file_changes : guardian_review_mode option;
  gp_mcp : guardian_review_mode option;
  gp_network : guardian_review_mode option;
  gp_permissions : guardian_review_mode option;
  gp_other_tools : guardian_review_mode;
  gp_unscored_action : guardian_unscored_action;
  gp_initial_cua_call : bool option;
  gp_sandboxed_exec_commands : bool option;
}

let guardian_policy_default =
  { gp_computer_use = None; gp_shell = None; gp_file_changes = None;
    gp_mcp = None; gp_network = None; gp_permissions = None;
    gp_other_tools = Guardian_disabled;
    gp_unscored_action = Unscored_invalidate_score;
    gp_initial_cua_call = None; gp_sandboxed_exec_commands = None }

let guardian_policy_to_json p =
  let mode = J.opt (fun m -> J.String (guardian_review_mode_to_string m)) in
  J.obj
    [ ("computer_use", mode p.gp_computer_use);
      ("shell", mode p.gp_shell);
      ("file_changes", mode p.gp_file_changes);
      ("mcp", mode p.gp_mcp);
      ("network", mode p.gp_network);
      ("permissions", mode p.gp_permissions);
      ("other_tools",
       J.some (J.String (guardian_review_mode_to_string p.gp_other_tools)));
      ("unscored_action",
       J.some (J.String (guardian_unscored_to_string p.gp_unscored_action)));
      ("initial_cua_call", J.opt J.bool p.gp_initial_cua_call);
      ("sandboxed_exec_commands", J.opt J.bool p.gp_sandboxed_exec_commands) ]

let guardian_policy_of_json j =
  let mode k =
    Option.map guardian_review_mode_of_string (J.opt_string j k)
  in
  { gp_computer_use = mode "computer_use";
    gp_shell = mode "shell";
    gp_file_changes = mode "file_changes";
    gp_mcp = mode "mcp";
    gp_network = mode "network";
    gp_permissions = mode "permissions";
    gp_other_tools =
      Option.value (mode "other_tools") ~default:Guardian_disabled;
    gp_unscored_action =
      (match J.opt_string j "unscored_action" with
       | Some v -> guardian_unscored_of_string v
       | None -> Unscored_invalidate_score);
    gp_initial_cua_call = J.opt_bool j "initial_cua_call";
    gp_sandboxed_exec_commands = J.opt_bool j "sandboxed_exec_commands" }

type guardian_scope =
  | Scope_computer_use | Scope_shell | Scope_file_changes | Scope_mcp
  | Scope_network | Scope_permissions | Scope_native_tool

let guardian_review_mode_for_scope p = function
  | Scope_computer_use -> Option.value p.gp_computer_use ~default:Guardian_disabled
  | Scope_shell -> Option.value p.gp_shell ~default:Guardian_disabled
  | Scope_file_changes ->
      Option.value p.gp_file_changes ~default:Guardian_disabled
  | Scope_mcp -> Option.value p.gp_mcp ~default:Guardian_disabled
  | Scope_network -> Option.value p.gp_network ~default:Guardian_disabled
  | Scope_permissions ->
      Option.value p.gp_permissions ~default:Guardian_disabled
  | Scope_native_tool -> Guardian_synchronous

let guardian_scoring_enabled p =
  List.mem (Some Guardian_adaptive)
    [ p.gp_computer_use; p.gp_shell; p.gp_file_changes; p.gp_mcp;
      p.gp_network; p.gp_permissions ]

let guardian_disable_scoring p =
  let demote = function
    | Some Guardian_adaptive -> Some Guardian_synchronous
    | other -> other
  in
  { p with
    gp_computer_use = demote p.gp_computer_use;
    gp_shell = demote p.gp_shell;
    gp_file_changes = demote p.gp_file_changes;
    gp_mcp = demote p.gp_mcp;
    gp_network = demote p.gp_network;
    gp_permissions = demote p.gp_permissions;
    gp_other_tools = Guardian_synchronous }

let guardian_allows_initial_cua_call p =
  match p.gp_initial_cua_call with
  | Some b -> b
  | None -> p.gp_computer_use = Some Guardian_adaptive

(* mcp.rs is_node_repl_backed_* verbatim: server node_repl|cua_repl;
   connector codex_apps+connector_openai_browser; an explicit
   namespace wins over the flat name, mcp__ prefix and one trailing
   __ are stripped exactly once. *)
let is_node_repl_backed_server server =
  server = "node_repl" || server = "cua_repl"

let is_node_repl_backed_connector ~server ~connector_id =
  is_node_repl_backed_server server
  || (server = "codex_apps" && connector_id = Some "connector_openai_browser")

let is_node_repl_backed_tool ~name ~namespace =
  let strip_prefix prefix s =
    let n = String.length prefix in
    if String.length s >= n && String.sub s 0 n = prefix then
      String.sub s n (String.length s - n)
    else s
  in
  match namespace with
  | Some ns ->
      let ns = strip_prefix "mcp__" ns in
      let ns =
        if
          String.length ns >= 2
          && String.sub ns (String.length ns - 2) 2 = "__"
        then String.sub ns 0 (String.length ns - 2)
        else ns
      in
      is_node_repl_backed_server ns
  | None -> (
      let name = strip_prefix "mcp__" name in
      let rec find_double i =
        if i + 1 >= String.length name then None
        else if name.[i] = '_' && name.[i + 1] = '_' then Some i
        else find_double (i + 1)
      in
      match find_double 0 with
      | Some i -> is_node_repl_backed_server (String.sub name 0 i)
      | None -> false)

let guardian_scope_for_mcp_connector ~server ~connector_id =
  if is_node_repl_backed_connector ~server ~connector_id then
    Scope_computer_use
  else Scope_mcp

(* GuardianScope::for_tool / for_multi_agent_tool (guardian.rs) *)
let guardian_scope_for_tool ~namespace ~name =
  let is_default_ns =
    match namespace with None -> true | Some "functions" -> true | _ -> false
  in
  if is_node_repl_backed_tool ~name ~namespace then Some Scope_computer_use
  else if (match namespace with
           | Some ns -> String.length ns >= 5 && String.sub ns 0 5 = "mcp__"
           | None -> false)
          || (String.length name >= 5 && String.sub name 0 5 = "mcp__")
  then Some Scope_mcp
  else if name = "request_permissions"
          && (is_default_ns || namespace = Some "permissions")
  then Some Scope_permissions
  else if not is_default_ns then None
  else
    match name with
    | "shell" | "shell_command" | "exec_command" | "write_stdin" | "execve" ->
        Some Scope_shell
    | "apply_patch" -> Some Scope_file_changes
    | _ -> None

let guardian_scope_for_multi_agent_tool ~namespace ~name =
  let matches_ns =
    match namespace with
    | Some ns -> ns = "multi_agent_v1" || ns = "collaboration"
    | None -> true
  in
  if matches_ns
     && List.mem name
          [ "spawn_agent"; "send_message"; "followup_task"; "interrupt_agent";
            "stop_agent" ]
  then Some Scope_native_tool
  else None

(* ModelAccessPrograms (openai_models/access_programs.rs) *)
type daybreak_availability =
  | Daybreak_available | Daybreak_enrollment_required
  | Daybreak_unavailable_for_model | Daybreak_default

let daybreak_availability_to_string = function
  | Daybreak_available -> "available"
  | Daybreak_enrollment_required -> "enrollment_required"
  | Daybreak_unavailable_for_model -> "unavailable_for_model"
  | Daybreak_default -> "default"

let daybreak_availability_of_string = function
  | "available" -> Daybreak_available
  | "enrollment_required" -> Daybreak_enrollment_required
  | "unavailable_for_model" -> Daybreak_unavailable_for_model
  | _ -> Daybreak_default

type model_access_programs = {
  cyber_programs : Proto.cyber_access_program list;
  daybreak_availability : daybreak_availability;
  has_unknown_cyber_programs : bool; (* serde(skip), decode-derived *)
}

let model_access_programs_to_json p =
  J.obj
    [ ("cyber",
       J.some
         (J.Array
            (List.map
               (fun c -> J.String (Proto.cyber_access_program_to_string c))
               p.cyber_programs)));
      ("daybreak_availability",
       J.some (J.String (daybreak_availability_to_string p.daybreak_availability))) ]

let model_access_programs_of_json j =
  let advertised = J.string_list j "cyber" in
  let cyber_programs =
    List.filter_map
      (fun v ->
        match Proto.cyber_access_program_of_string v with
        | Ok c -> Some c | Error _ -> None)
      advertised
  in
  { cyber_programs;
    daybreak_availability =
      (match J.opt_string j "daybreak_availability" with
       | Some v -> daybreak_availability_of_string v
       | None -> Daybreak_default);
    has_unknown_cyber_programs =
      List.length cyber_programs <> List.length advertised }

(* Direct ModelAccessPrograms deserialize (access_programs.rs):
   cyber is a required Vec<String> (unknown program strings are
   filtered and only set has_unknown_cyber_programs, which is
   serde(skip) and can never be forged on the wire),
   daybreak_availability defaults when absent and degrades
   unknown strings to Default via serde(other), but a missing,
   duplicated or wrong-typed known field is a deserialize
   error, never an empty/default program set. *)
let model_access_programs_of_json_result j =
  match
    Codex_model_catalog_wire_validation.access_programs_validate_r j
  with
  | Error _ as err -> err
  | Ok () -> Ok (model_access_programs_of_json j)

(* Direct GuardianV2ModelConfig / IncrementalToolMessages
   deserialize (guardian_v2.rs / incremental_tools.rs,
   unit-test round 10): strict serde shape validated before
   the total decoders fill fields, so wrong-typed or
   duplicated known fields error instead of fabricating a
   zero limit, an empty instruction, or a cleared notice. *)
let guardian_v2_model_config_of_json_result j =
  match Codex_model_catalog_wire_validation.guardian_v2_validate_r j with
  | Error _ as err -> err
  | Ok () -> Ok (guardian_v2_model_config_of_json j)

let incremental_tool_messages_of_json_result j =
  match
    Codex_model_catalog_wire_validation
    .incremental_tool_messages_validate_r j
  with
  | Error _ as err -> err
  | Ok () -> Ok (incremental_tool_messages_of_json j)

type saved_daybreak_choice = Saved_unset | Saved_on | Saved_off

let saved_daybreak_choice_of_bool = function
  | Some true -> Saved_on | Some false -> Saved_off | None -> Saved_unset

let access_programs_daybreak p =
  List.find_opt (fun c -> List.mem c p.cyber_programs)
    [ Proto.Cyber_daybreak_blue; Proto.Cyber_daybreak_red ]

let access_programs_standard p =
  if List.mem Proto.Cyber_standard p.cyber_programs
  then Some Proto.Cyber_standard else None

let access_programs_requires_daybreak p =
  access_programs_standard p = None && access_programs_daybreak p <> None

let access_programs_select_saved p = function
  | Saved_on -> access_programs_daybreak p
  | Saved_off -> access_programs_standard p
  | Saved_unset -> None

let persistent_turn_budget_effective_refresh (b : persistent_turn_budget) =
  match b.refresh_interval_seconds with
  | Some n when n > 0L -> Some n
  | _ -> None

let multi_agent_tool_message_by_name (m : multi_agent_tool_messages) name =
  match name with
  | "spawn_agent" -> m.spawn_agent
  | "send_message" -> m.send_message
  | "followup_task" -> m.followup_task
  | "wait_agent" -> m.wait_agent
  | "interrupt_agent" -> m.interrupt_agent
  | "stop_agent" -> m.stop_agent
  | "list_agents" -> m.list_agents
  | "create_channel" -> m.create_channel
  | "get_channels" -> m.get_channels
  | "list_threads" -> m.list_threads
  | "search_posts" -> m.search_posts
  | "read_thread" -> m.read_thread
  | "read_post" -> m.read_post
  | "subscribe" -> m.subscribe
  | "unsubscribe" -> m.unsubscribe
  | "post" -> m.post
  | _ -> None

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
  upgrade : model_info_upgrade option;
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
  guardian : guardian_model_policy option;
  available_access_programs : model_access_programs option;
  model_messages : model_messages option;
  skill_catalog_layout : string option;
  defer_skill_tools : bool option;
  short_skill_tool_descriptions : bool option;
  deferred_message_user_tools : bool;
  defer_environment_context : bool;
  supports_experimental_context : bool;
  use_responses_lite : bool;
  supports_reasoning_effort_updates : bool;
  node_repl_auto_review_required : bool;
  node_repl_disabled : bool;
  auto_review_model_override : string option;
  model_specialty : string option;
  tool_mode : string option;
  multi_agent_version : Proto.multi_agent_version option;
  multi_agent_reasoning_effort : Cfg.reasoning_effort option;
  multi_agent_tools_in_code_mode : bool option;
  code_mode_all_tools_schema : bool option;
  compress_skill_paths : bool option;
  model_etag : string option;
  pathless_host_skills : bool option;
  injected_additional_context_keys : string list option;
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
    "guardian"; "available_access_programs"; "model_messages";
    "skill_catalog_layout"; "defer_skill_tools";
    "short_skill_tool_descriptions"; "deferred_message_user_tools";
    "defer_environment_context"; "supports_experimental_context";
    "use_responses_lite"; "supports_reasoning_effort_updates";
    "node_repl_auto_review_required"; "node_repl_disabled";
    "auto_review_model_override"; "model_specialty"; "tool_mode";
    "multi_agent_version"; "multi_agent_reasoning_effort";
    "multi_agent_tools_in_code_mode"; "code_mode_all_tools_schema";
    "compress_skill_paths"; "model_etag"; "pathless_host_skills";
    "injected_additional_context_keys";
    (* consumed by the ModelsResponse legacy-base wrapper, never
       retained as an unknown field *)
    "base_instructions";
  ]

(* Field order is upstream declaration order (serde byte surface):
   guardian first, available_access_programs before availability_nux,
   model_messages right after upgrade, skill/defer options before the
   include_* bools, deferred/defer skip-if-false only. *)
let model_info_to_json m =
  J.obj
    ([
       ("guardian", J.opt guardian_policy_to_json m.guardian);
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
       ( "available_access_programs",
         J.opt model_access_programs_to_json m.available_access_programs );
       ( "availability_nux",
         J.some
           (Proto.opt_or_null
              (fun msg -> J.obj [ ("message", J.some (J.String msg)) ])
              m.availability_nux) );
       ("upgrade", J.some (Proto.opt_or_null model_info_upgrade_to_json m.upgrade));
       ("model_messages", J.opt model_messages_to_json m.model_messages);
       ("skill_catalog_layout", J.opt (fun v -> J.String v) m.skill_catalog_layout);
       ("defer_skill_tools", J.opt J.bool m.defer_skill_tools);
       ( "short_skill_tool_descriptions",
         J.opt J.bool m.short_skill_tool_descriptions );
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
       ( "deferred_message_user_tools",
         if m.deferred_message_user_tools then J.some (J.Bool true) else None );
       ( "defer_environment_context",
         if m.defer_environment_context then J.some (J.Bool true) else None );
       ("supports_experimental_context", J.some (J.Bool m.supports_experimental_context));
       ("use_responses_lite", J.some (J.Bool m.use_responses_lite));
       ("supports_reasoning_effort_updates", J.some (J.Bool m.supports_reasoning_effort_updates));
       ("node_repl_auto_review_required", J.some (J.Bool m.node_repl_auto_review_required));
       ("node_repl_disabled", J.some (J.Bool m.node_repl_disabled));
       ( "auto_review_model_override",
         J.opt (fun v -> J.String v) m.auto_review_model_override );
       ("model_specialty", J.opt (fun v -> J.String v) m.model_specialty);
       ("tool_mode", J.opt (fun v -> J.String v) m.tool_mode);
       ( "multi_agent_version",
         J.opt (fun v -> J.String (Proto.multi_agent_version_to_string v))
           m.multi_agent_version );
       ( "multi_agent_reasoning_effort",
         J.opt Cfg.reasoning_effort_to_json m.multi_agent_reasoning_effort );
       ( "multi_agent_tools_in_code_mode",
         J.opt J.bool m.multi_agent_tools_in_code_mode );
       ("code_mode_all_tools_schema", J.opt J.bool m.code_mode_all_tools_schema);
       ("compress_skill_paths", J.opt J.bool m.compress_skill_paths);
       ("model_etag", J.opt (fun v -> J.String v) m.model_etag);
       ("pathless_host_skills", J.opt J.bool m.pathless_host_skills);
       ( "injected_additional_context_keys",
         J.opt (fun xs -> J.Array (List.map (fun v -> J.String v) xs))
           m.injected_additional_context_keys );
     ]
     @ List.map (fun (k, v) -> (k, J.some v)) m.extra)

(* Round 66 strict catalog validators (openai_models.rs): the
   total decoders below fill fields only after these pass, so a
   forged / corrupted catalog entry is a deserialize Error
   instead of fabricated identity, capability or limits.
   Tolerant interiors stay tolerant where upstream is: guardian
   future modes, access-program future entries, model_messages
   defaults, unknown tool_mode / multi_agent_version selectors
   and unparseable retirement_at degrade exactly as upstream. *)
let catalog_all_r checks =
  List.fold_left
    (fun acc check ->
      match acc with Error _ -> acc | Ok () -> check)
    (Ok ()) checks

let catalog_default_bool_r ctx j key =
  match J.find key j with
  | None | Some (J.Bool _) -> Ok ()
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let catalog_opt_object_r ctx j key =
  match J.find key j with
  | None | Some J.Null | Some (J.Object _) -> Ok ()
  | Some _ -> Error (Printf.sprintf "%s.%s: expected object" ctx key)

(* Strict interior validation (unit-test round 6): the
   model_messages tree, access programs and guardian policy
   are serde structs upstream, so wrong-typed/duplicated
   known fields and missing required fields error instead
   of being filled leniently by the total decoders. *)
let catalog_interior_r j key validate =
  match J.find key j with
  | None | Some J.Null -> Ok ()
  | Some (J.Object _ as v) -> validate v
  | Some _ -> Error (Printf.sprintf "model_info.%s: expected object" key)

let catalog_selector_r ctx j key =
  (* deserialize_optional_model_selector: Option<String> on the
     wire, unknown strings degrade to None, other types error *)
  match J.find key j with
  | None | Some J.Null | Some (J.String _) -> Ok ()
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let catalog_effort_r ctx j key ~required =
  match J.find key j with
  | None when not required -> Ok ()
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some J.Null when not required -> Ok ()
  | Some v -> (
      match Cfg.reasoning_effort_of_json v with
      | Ok _ -> Ok ()
      | Error e -> Error (Printf.sprintf "%s.%s: %s" ctx key e))

let catalog_modalities_r ctx j =
  match J.find "input_modalities" j with
  | None -> Ok ()
  | Some (J.Array xs) ->
      if
        List.for_all
          (function
            | J.String s -> input_modality_of_string s <> None | _ -> false)
          xs
      then Ok ()
      else
        Error (Printf.sprintf "%s.input_modalities: unknown variant" ctx)
  | Some _ -> Error (Printf.sprintf "%s.input_modalities: expected array" ctx)

let catalog_level_r j =
  catalog_all_r
    [
      Proto.no_duplicate_fields_r "reasoning_effort_preset" j
        [ "effort"; "description" ];
      catalog_effort_r "reasoning_effort_preset" j "effort" ~required:true;
      (match
         Proto.req_string_field_r "reasoning_effort_preset" j "description"
       with
       | Ok _ -> Ok ()
       | Error e -> Error e);
    ]

let catalog_tier_r j =
  catalog_all_r
    (Proto.no_duplicate_fields_r "model_service_tier" j
       [ "id"; "name"; "description" ]
     :: List.map
          (fun key ->
            match Proto.req_string_field_r "model_service_tier" j key with
            | Ok _ -> Ok ()
            | Error e -> Error e)
          [ "id"; "name"; "description" ])

let catalog_nux_r ctx j =
  match J.find "availability_nux" j with
  | None | Some J.Null -> Ok ()
  | Some (J.Object _ as nux) ->
      catalog_all_r
        [
          Proto.no_duplicate_fields_r "model_availability_nux" nux
            [ "message" ];
          (match
             Proto.req_string_field_r "model_availability_nux" nux "message"
           with
           | Ok _ -> Ok ()
           | Error e -> Error e);
        ]
  | Some _ ->
      Error (Printf.sprintf "%s.availability_nux: expected object" ctx)

let catalog_truncation_r j =
  match J.find "truncation_policy" j with
  | None -> Error "model_info: missing field `truncation_policy`"
  | Some (J.Object _ as t) ->
      catalog_all_r
        [
          Proto.no_duplicate_fields_r "truncation_policy" t
            [ "mode"; "limit" ];
          (match
             Proto.req_enum_field_r "truncation_policy" t "mode" (function
               | "bytes" -> Some Truncation_bytes
               | "tokens" -> Some Truncation_tokens
               | _ -> None)
           with
           | Ok _ -> Ok ()
           | Error e -> Error e);
          (match Proto.req_int64_field_r "truncation_policy" t "limit" with
           | Ok _ -> Ok ()
           | Error e -> Error e);
        ]
  | Some _ -> Error "model_info.truncation_policy: expected object"

let catalog_info_upgrade_r j =
  match J.find "upgrade" j with
  | None | Some J.Null -> Ok ()
  | Some (J.Object _ as u) ->
      catalog_all_r
        (Proto.no_duplicate_fields_r "model_info_upgrade" u
           [ "model"; "migration_markdown"; "retirement_at" ]
         :: List.map
              (fun key ->
                match Proto.req_string_field_r "model_info_upgrade" u key with
                | Ok _ -> Ok ()
                | Error e -> Error e)
              [ "model"; "migration_markdown" ])
  | Some _ -> Error "model_info.upgrade: expected object"

let catalog_preset_upgrade_r j =
  match J.find "upgrade" j with
  | None | Some J.Null -> Ok ()
  | Some (J.Object _ as u) ->
      catalog_all_r
        (Proto.no_duplicate_fields_r "model_upgrade" u
           [
             "id";
             "migration_config_key";
             "model_link";
             "upgrade_copy";
             "migration_markdown";
             "retirement_at";
           ]
         :: List.map
              (fun key ->
                match Proto.req_string_field_r "model_upgrade" u key with
                | Ok _ -> Ok ()
                | Error e -> Error e)
              [ "id"; "migration_config_key" ]
         @ List.map
             (fun key ->
               match
                 Proto.default_opt_string_field_r "model_upgrade" u key
               with
               | Ok _ -> Ok ()
               | Error e -> Error e)
             [ "model_link"; "upgrade_copy"; "migration_markdown" ])
  | Some _ -> Error "model_preset.upgrade: expected object"

let catalog_string_list_default_r ctx j key =
  match J.find key j with
  | None -> Ok ()
  | Some _ -> (
      match Proto.req_string_list_field_r ctx j key with
      | Ok _ -> Ok ()
      | Error e -> Error e)

let catalog_opt_string_list_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok ()
  | Some _ -> (
      match Proto.req_string_list_field_r ctx j key with
      | Ok _ -> Ok ()
      | Error e -> Error e)

let unit_of_r = function Ok _ -> Ok () | Error e -> Error e

let model_info_validate_r j =
  match j with
  | J.Object _ ->
      catalog_all_r
        [
          Proto.no_duplicate_fields_r "model_info" j
            (List.filter
               (fun k -> k <> "base_instructions")
               model_info_known_fields);
          unit_of_r (Proto.req_string_field_r "model_info" j "slug");
          unit_of_r (Proto.req_string_field_r "model_info" j "display_name");
          unit_of_r
            (Proto.default_opt_string_field_r "model_info" j "description");
          catalog_effort_r "model_info" j "default_reasoning_level"
            ~required:false;
          Proto.req_list_field_r "model_info" j "supported_reasoning_levels"
            catalog_level_r;
          unit_of_r
            (Proto.req_enum_field_r "model_info" j "shell_type" (function
              | "unified_exec" | "default" | "local" | "shell_command" ->
                  Some Shell_unified_exec
              | "disabled" -> Some Shell_disabled
              | _ -> None));
          unit_of_r
            (Proto.req_enum_field_r "model_info" j "visibility" (function
              | "list" -> Some Visibility_list
              | "hide" -> Some Visibility_hide
              | "none" -> Some Visibility_none
              | _ -> None));
          unit_of_r (Proto.req_bool_field_r "model_info" j "supported_in_api");
          (match Proto.req_int64_field_r "model_info" j "priority" with
           | Ok i when i >= -2147483648L && i <= 2147483647L -> Ok ()
           | Ok _ -> Error "model_info.priority: expected i32"
           | Error e -> Error e);
          catalog_string_list_default_r "model_info" j
            "additional_speed_tiers";
          Proto.default_list_field_r "model_info" j "service_tiers"
            catalog_tier_r;
          unit_of_r
            (Proto.default_opt_string_field_r "model_info" j
               "default_service_tier");
          catalog_interior_r j "available_access_programs"
            Codex_model_catalog_wire_validation.access_programs_validate_r;
          catalog_nux_r "model_info" j;
          catalog_info_upgrade_r j;
          catalog_interior_r j "model_messages"
            Codex_model_catalog_wire_validation.model_messages_validate_r;
          unit_of_r
            (Proto.default_opt_enum_field_r "model_info" j
               "skill_catalog_layout" (function
               | "legacy" | "descriptions" | "descriptions_and_names" as s ->
                   Some s
               | _ -> None));
          catalog_default_bool_r "model_info" j
            "include_skills_usage_instructions";
          catalog_default_bool_r "model_info" j
            "include_plugin_usage_instructions";
          catalog_default_bool_r "model_info" j
            "include_apps_usage_instructions";
          catalog_default_bool_r "model_info" j
            "supports_reasoning_summary_parameter";
          Proto.default_enum_field_r "model_info" j
            "default_reasoning_summary" (function
            | "auto" | "concise" | "detailed" | "none" as s -> Some s
            | _ -> None);
          unit_of_r
            (Proto.req_bool_field_r "model_info" j "support_verbosity");
          unit_of_r
            (Proto.default_opt_enum_field_r "model_info" j "default_verbosity"
               (function
               | "low" | "medium" | "high" as s -> Some s | _ -> None));
          unit_of_r
            (Proto.default_opt_enum_field_r "model_info" j
               "apply_patch_tool_type" (function
               | "freeform" as s -> Some s | _ -> None));
          Proto.default_enum_field_r "model_info" j "web_search_tool_type"
            (function
            | "text" | "text_and_image" as s -> Some s | _ -> None);
          catalog_truncation_r j;
          catalog_default_bool_r "model_info" j
            "supports_image_detail_original";
          unit_of_r
            (Proto.default_opt_int64_field_r "model_info" j "context_window");
          unit_of_r
            (Proto.default_opt_int64_field_r "model_info" j
               "max_context_window");
          unit_of_r
            (Proto.default_opt_int64_field_r "model_info" j
               "auto_compact_token_limit");
          unit_of_r
            (Proto.default_opt_string_field_r "model_info" j "comp_hash");
          (match J.find "effective_context_window_percent" j with
           | None -> Ok ()
           | Some _ ->
               unit_of_r
                 (Proto.req_int64_field_r "model_info" j
                    "effective_context_window_percent"));
          unit_of_r
            (Proto.req_string_list_field_r "model_info" j
               "experimental_supported_tools");
          catalog_modalities_r "model_info" j;
          catalog_default_bool_r "model_info" j "supports_search_tool";
          catalog_default_bool_r "model_info" j "deferred_message_user_tools";
          catalog_default_bool_r "model_info" j "defer_environment_context";
          catalog_default_bool_r "model_info" j
            "supports_experimental_context";
          catalog_default_bool_r "model_info" j "use_responses_lite";
          catalog_default_bool_r "model_info" j
            "supports_reasoning_effort_updates";
          catalog_default_bool_r "model_info" j
            "node_repl_auto_review_required";
          catalog_default_bool_r "model_info" j "node_repl_disabled";
          unit_of_r
            (Proto.default_opt_string_field_r "model_info" j
               "auto_review_model_override");
          unit_of_r
            (Proto.default_opt_string_field_r "model_info" j "model_specialty");
          catalog_selector_r "model_info" j "tool_mode";
          catalog_selector_r "model_info" j "multi_agent_version";
          catalog_effort_r "model_info" j "multi_agent_reasoning_effort"
            ~required:false;
          unit_of_r
            (Proto.default_opt_bool_field_r "model_info" j "defer_skill_tools");
          unit_of_r
            (Proto.default_opt_bool_field_r "model_info" j
               "short_skill_tool_descriptions");
          unit_of_r
            (Proto.default_opt_bool_field_r "model_info" j
               "multi_agent_tools_in_code_mode");
          unit_of_r
            (Proto.default_opt_bool_field_r "model_info" j
               "code_mode_all_tools_schema");
          unit_of_r
            (Proto.default_opt_bool_field_r "model_info" j
               "compress_skill_paths");
          unit_of_r
            (Proto.default_opt_string_field_r "model_info" j "model_etag");
          unit_of_r
            (Proto.default_opt_bool_field_r "model_info" j "pathless_host_skills");
          catalog_opt_string_list_r "model_info" j
            "injected_additional_context_keys";
          catalog_interior_r j "guardian"
            Codex_model_catalog_wire_validation.guardian_policy_validate_r;
        ]
  | _ -> Error "model_info: expected object"

let model_preset_validate_r j =
  match j with
  | J.Object _ ->
      catalog_all_r
        [
          Proto.no_duplicate_fields_r "model_preset" j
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
              "available_access_programs";
              "is_default";
              "upgrade";
              "show_in_picker";
              "availability_nux";
              "supported_in_api";
              "input_modalities";
            ];
          unit_of_r (Proto.req_string_field_r "model_preset" j "id");
          unit_of_r (Proto.req_string_field_r "model_preset" j "model");
          unit_of_r (Proto.req_string_field_r "model_preset" j "display_name");
          unit_of_r (Proto.req_string_field_r "model_preset" j "description");
          unit_of_r
            (Proto.default_opt_string_field_r "model_preset" j
               "model_specialty");
          catalog_effort_r "model_preset" j "default_reasoning_effort"
            ~required:true;
          Proto.req_list_field_r "model_preset" j
            "supported_reasoning_efforts" catalog_level_r;
          catalog_default_bool_r "model_preset" j "supports_personality";
          catalog_string_list_default_r "model_preset" j
            "additional_speed_tiers";
          Proto.default_list_field_r "model_preset" j "service_tiers"
            catalog_tier_r;
          unit_of_r
            (Proto.default_opt_string_field_r "model_preset" j
               "default_service_tier");
          catalog_interior_r j "available_access_programs"
            Codex_model_catalog_wire_validation.access_programs_validate_r;
          unit_of_r (Proto.req_bool_field_r "model_preset" j "is_default");
          catalog_preset_upgrade_r j;
          unit_of_r (Proto.req_bool_field_r "model_preset" j "show_in_picker");
          catalog_nux_r "model_preset" j;
          unit_of_r
            (Proto.req_bool_field_r "model_preset" j "supported_in_api");
          catalog_modalities_r "model_preset" j;
        ]
  | _ -> Error "model_preset: expected object"

let model_info_of_json j =
  match model_info_validate_r j with
  | Error _ as err -> err
  | Ok () ->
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
        (match J.find "upgrade" j with
         | Some (J.Object _ as v) -> Some (model_info_upgrade_of_json v)
         | _ -> None);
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
      guardian =
        (match J.find "guardian" j with
         | Some (J.Object _ as v) -> Some (guardian_policy_of_json v)
         | _ -> None);
      available_access_programs =
        (match J.find "available_access_programs" j with
         | Some (J.Object _ as v) -> Some (model_access_programs_of_json v)
         | _ -> None);
      model_messages =
        (match J.find "model_messages" j with
         | Some (J.Object _ as v) -> Some (model_messages_of_json v)
         | _ -> None);
      skill_catalog_layout = J.opt_string j "skill_catalog_layout";
      defer_skill_tools = J.opt_bool j "defer_skill_tools";
      short_skill_tool_descriptions =
        J.opt_bool j "short_skill_tool_descriptions";
      deferred_message_user_tools =
        J.bool_or j "deferred_message_user_tools" false;
      defer_environment_context = J.bool_or j "defer_environment_context" false;
      supports_experimental_context =
        J.bool_or j "supports_experimental_context" false;
      use_responses_lite = J.bool_or j "use_responses_lite" false;
      supports_reasoning_effort_updates =
        J.bool_or j "supports_reasoning_effort_updates" false;
      node_repl_auto_review_required =
        J.bool_or j "node_repl_auto_review_required" false;
      node_repl_disabled = J.bool_or j "node_repl_disabled" false;
      auto_review_model_override = J.opt_string j "auto_review_model_override";
      model_specialty = J.opt_string j "model_specialty";
      tool_mode =
        (match J.opt_string j "tool_mode" with
         | Some ("direct" | "code_mode" | "code_mode_only") as v -> v
         | _ -> None);
      multi_agent_version =
        (match J.opt_string j "multi_agent_version" with
         | Some v -> Proto.multi_agent_version_of_string v
         | None -> None);
      multi_agent_reasoning_effort =
        (match J.find "multi_agent_reasoning_effort" j with
         | Some v ->
             (match Cfg.reasoning_effort_of_json v with
              | Ok e -> Some e | Error _ -> None)
         | None -> None);
      multi_agent_tools_in_code_mode =
        J.opt_bool j "multi_agent_tools_in_code_mode";
      code_mode_all_tools_schema = J.opt_bool j "code_mode_all_tools_schema";
      compress_skill_paths = J.opt_bool j "compress_skill_paths";
      model_etag = J.opt_string j "model_etag";
      pathless_host_skills = J.opt_bool j "pathless_host_skills";
      injected_additional_context_keys =
        (match J.opt_array j "injected_additional_context_keys" with
         | None -> None
         | Some xs -> Some (List.filter_map J.as_string xs));
      extra = Proto.extra_fields j model_info_known_fields;
    }

(* upstream ModelInfo::resolved_context_window / usable / auto_compact *)
let model_resolved_context_window m =
  match m.context_window with Some _ as v -> v | None -> m.max_context_window

let int64_saturating_mul a b =
  if a = 0L || b = 0L then 0L
  else if a > 0L && b > 0L && a > Int64.div Int64.max_int b then Int64.max_int
  else if a < 0L && b < 0L && a < Int64.div Int64.max_int b then Int64.max_int
  else if a > 0L && b < 0L && b < Int64.div Int64.min_int a then Int64.min_int
  else if a < 0L && b > 0L && a < Int64.div Int64.min_int b then Int64.min_int
  else Int64.mul a b

(* upstream usable_context_window: saturating_mul, then /100 *)
let model_usable_context_window m =
  match model_resolved_context_window m with
  | None -> None
  | Some w ->
      Some
        (Int64.div
           (int64_saturating_mul w m.effective_context_window_percent)
           100L)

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
  (* Caller-specific explicit access programs, when discovery
     resolved them (serde default, skip_serializing_if none). *)
  available_access_programs : model_access_programs option;
  is_default : bool;
  upgrade : model_upgrade option;
  show_in_picker : bool;
  (* Multi-agent backend selected when this model starts a new
     thread (serde skip_serializing + skip_deserializing: never
     on the preset wire, carried in-process only). *)
  multi_agent_version : Proto.multi_agent_version option;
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
       ( "available_access_programs",
         J.opt model_access_programs_to_json p.available_access_programs );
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
  match model_preset_validate_r j with
  | Error _ as err -> err
  | Ok () ->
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
      available_access_programs =
        (match J.find "available_access_programs" j with
         | Some (J.Object _ as programs) ->
             Some (model_access_programs_of_json programs)
         | _ -> None);
      is_default = J.bool_or j "is_default" false;
      upgrade =
        (match J.find "upgrade" j with
         | Some (J.Object _ as u) -> Some (model_upgrade_of_json u)
         | _ -> None);
      show_in_picker = J.bool_or j "show_in_picker" false;
      (* skip_deserializing upstream: always the default *)
      multi_agent_version = None;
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
            "available_access_programs";
            "is_default";
            "upgrade";
            "show_in_picker";
            "multi_agent_version";
            "availability_nux";
            "supported_in_api";
            "input_modalities";
          ];
    }

(* ModelInfo guardian helpers (guardian.rs impl ModelInfo) *)
let model_guardian_review_mode m scope =
  Option.map (fun p -> guardian_review_mode_for_scope p scope) m.guardian

let model_computer_use_review_required m =
  match model_guardian_review_mode m Scope_computer_use with
  | Some mode -> mode <> Guardian_disabled
  | None -> m.node_repl_auto_review_required

(* ModelsResponse legacy base_instructions mirror (openai_models.rs
   serialize_model_infos_with_legacy_base): instructions_template is
   mirrored into deprecated base_instructions on serialize; on
   deserialize it is dropped when model_messages carries the template. *)
let model_info_with_legacy_base_to_json m =
  let base =
    match m.model_messages with
    | Some msgs -> msgs.instructions_template
    | None -> None
  in
  let template = Option.value base ~default:"" in
  match model_info_to_json m with
  | J.Object fields ->
      J.Object (fields @ [ ("base_instructions", J.String template) ])
  | json -> json
