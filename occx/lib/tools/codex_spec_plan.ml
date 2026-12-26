(* spec_plan full planning semantics (tools side).
   Upstream: core/src/tools/spec_plan.rs (build_tool_router,
   finalize_tool_router, assemble_tool_router,
   apply_mcp_tool_exposure_policy / apply_mcp_exposures,
   apply_direct_model_only_namespace_overrides,
   enforce_strict_3p_tools, build_model_visible_specs,
   spec_for_model_request, hosted_model_tool_specs,
   add_core_tool_sources and the add_* source planners,
   code_mode_tools / register_code_mode_executors,
   merge_into_namespaces, exposure_when_discoverable),
   core/src/tools/router.rs (ToolRouter views),
   tools/src/tool_executor.rs (ToolExposures bitset).
   Session/config/model objects enter as the plain [plan_input]
   record below (host injection); every ordering, gating and
   exposure decision around them is transcribed.
   ococ reuse: registry/exposure engine already transcribed in
   codex_registry.ml is reused as-is; ococ lib/agent.ml tool
   selection is opencode-shaped (different exposure semantics)
   and is not reused, per the reuse criterion. New code here is
   the codex planning layer, which has no ococ counterpart. *)

module Json = Codex_json
module Spec = Codex_tool_spec
module Registry = Codex_registry

let imagegen_tool_name = "imagegen"
let tool_search_tool_name = "tool_search"
let code_mode_public_tool_name = "exec"
let code_mode_wait_tool_name = "wait"
let codex_apps_mcp_server_name = "codex_apps"
let openai_provider_id = "openai"
let send_message_to_user_async_tool_name = "send_message_to_user_async"
let request_user_input_async_tool_name = "request_user_input_async"
let message_user_namespace = "message_user"
let multi_agent_v1_namespace = "multi_agent_v1"
let default_function_namespace = "functions"

(* ToolMode (protocol openai_models.rs) *)
type tool_mode = Direct_mode | Code_mode | Code_mode_only

let tool_mode_to_string = function
  | Direct_mode -> "direct"
  | Code_mode -> "code_mode"
  | Code_mode_only -> "code_mode_only"

(* MultiAgentVersion (protocol protocol.rs) *)
type multi_agent_version = Disabled | V1 | V2 | V3

(* ToolExposures bitset (tools/src/tool_executor.rs):
   DIRECT / DEFERRED / CODE_MODE, ALL = union. *)
type exposures = { direct : bool; deferred : bool; code_mode : bool }

let exposures_none = { direct = false; deferred = false; code_mode = false }
let exposures_all = { direct = true; deferred = true; code_mode = true }
let exposures_direct = { exposures_none with direct = true }
let exposures_deferred = { exposures_none with deferred = true }
let exposures_code_mode = { exposures_none with code_mode = true }

let exposures_union a b =
  {
    direct = a.direct || b.direct;
    deferred = a.deferred || b.deferred;
    code_mode = a.code_mode || b.code_mode;
  }

let exposures_inter a b =
  {
    direct = a.direct && b.direct;
    deferred = a.deferred && b.deferred;
    code_mode = a.code_mode && b.code_mode;
  }

let exposures_difference a b =
  {
    direct = a.direct && not b.direct;
    deferred = a.deferred && not b.deferred;
    code_mode = a.code_mode && not b.code_mode;
  }

let exposures_intersects a b =
  let i = exposures_inter a b in
  i.direct || i.deferred || i.code_mode

let exposures_of_strings names =
  List.fold_left
    (fun acc name ->
      match name with
      | "direct" -> exposures_union acc exposures_direct
      | "deferred" -> exposures_union acc exposures_deferred
      | "code_mode" -> exposures_union acc exposures_code_mode
      | _ -> acc)
    exposures_none names

(* The (direct, deferred, code_mode) -> ToolExposure table at the
   end of apply_mcp_exposures; (true,true,_) is unreachable
   upstream because direct/deferred are made mutually exclusive
   just above it. *)
let exposure_of_exposures e =
  match (e.direct, e.deferred, e.code_mode) with
  | false, false, false -> Registry.Hidden
  | false, false, true -> Registry.Code_mode_only
  | true, false, false -> Registry.Direct_model_only
  | true, false, true -> Registry.Direct
  | false, true, false -> Registry.Deferred_model_only
  | false, true, true -> Registry.Deferred
  | true, true, _ ->
      invalid_arg "direct and deferred exposure are mutually exclusive"

(* ---- plan input (host injection surface) ---- *)

type plan_input = {
  tool_mode : tool_mode;
  features : string list;
  model_supports_search : bool;
  model_use_responses_lite : bool;
  model_input_modalities : string list;
  provider_id : string;
  provider_image_generation : bool;
  session_source_is_basic_guardian : bool;
  multi_agent_version : multi_agent_version;
  multi_agent_v2_disable_direct_message : bool;
  multi_agent_v2_wait_agent_enabled : bool;
  use_search_mcp : bool option;
  apps_enabled : bool;
  direct_only_tool_namespaces : string list;
  excluded_from_code_mode : Spec.tool_name list;
  environment_count : int;
  environment_platform_os : string option;
  image_generation_setting_enabled : bool;
  web_search_mode : string;
  dynamic_tools_only : bool;
  session_dynamic_tools_only : bool;
}

let feature_enabled input name = List.mem name input.features

let default_plan_input =
  {
    tool_mode = Direct_mode;
    features = [];
    model_supports_search = false;
    model_use_responses_lite = false;
    model_input_modalities = [ "text" ];
    provider_id = openai_provider_id;
    provider_image_generation = false;
    session_source_is_basic_guardian = false;
    multi_agent_version = V1;
    multi_agent_v2_disable_direct_message = false;
    multi_agent_v2_wait_agent_enabled = true;
    use_search_mcp = None;
    apps_enabled = false;
    direct_only_tool_namespaces = [];
    excluded_from_code_mode = [];
    environment_count = 1;
    environment_platform_os = None;
    image_generation_setting_enabled = false;
    web_search_mode = "cached";
    dynamic_tools_only = false;
    session_dynamic_tools_only = false;
  }

(* ---- small predicates, in upstream order ---- *)

let code_mode_only_strict_3p_tools input =
  input.tool_mode = Code_mode_only
  && feature_enabled input "code_mode_only_strict_third_party_tools"

let exec_enabled mode registry =
  (mode = Code_mode || mode = Code_mode_only)
  && Registry.exposes_tool registry (Spec.plain code_mode_public_tool_name)

(* tool_search_enabled: model advertises search support and no
   client tool already owns the tool_search name. *)
let tool_search_enabled input registry =
  input.model_supports_search
  && not
       (Registry.exposes_tool registry (Spec.plain tool_search_tool_name))

let is_excluded_from_code_mode input name =
  List.mem name input.excluded_from_code_mode
  || List.mem (Spec.plain name.Spec.name) input.excluded_from_code_mode

(* CoreToolPlanContext::exposure_when_discoverable *)
let exposure_when_discoverable input ~can_defer_tools registry name =
  if exec_enabled input.tool_mode registry
     && not (is_excluded_from_code_mode input name)
  then Registry.Deferred
  else if input.tool_mode <> Code_mode_only && can_defer_tools then
    Registry.Deferred_model_only
  else Registry.Direct_model_only

(* executor_environment_id_description: per-environment context
   feature wins; otherwise the legacy description is kept only
   for multiple environments (existing context windows). *)
let environment_id_description =
  "ID from <environment_context>. Required when more than one environment \
   is attached."

let legacy_environment_id_description =
  "Environment id from <environment_context>. Omit to use the primary \
   environment."

type tool_environment_mode = No_environment | Single | Multiple

let tool_environment_mode input =
  match input.environment_count with
  | 0 -> No_environment
  | 1 -> Single
  | _ -> Multiple

let executor_environment_id_description input =
  if feature_enabled input "per_environment_context" then
    Some environment_id_description
  else if tool_environment_mode input = Multiple then
    Some legacy_environment_id_description
  else None

let should_include_windows_shell_guidance input =
  match input.environment_platform_os with
  | Some os -> String.lowercase_ascii os = "windows"
  | None -> false

let tool_suggest_enabled input =
  feature_enabled input "tool_suggest"
  && feature_enabled input "apps"
  && feature_enabled input "plugins"

let multi_agent_v2_enabled input =
  input.multi_agent_version = V2 || input.multi_agent_version = V3

let model_allows_delegation input =
  not (feature_enabled input "disable_delegation")

let collab_tools_enabled input =
  match input.multi_agent_version with
  | Disabled -> false
  | V1 | V2 | V3 -> model_allows_delegation input

(* v3_report_tool: direct messaging disabled reroutes the report
   through the followup task tool. *)
let v3_report_tool input =
  if input.multi_agent_v2_disable_direct_message then "followup_task"
  else "send_message"

let required_child_management_tool_names input =
  if not (collab_tools_enabled input) then []
  else
    let namespace, names =
      match input.multi_agent_version with
      | Disabled -> (multi_agent_v1_namespace, [])
      | V1 ->
          ( multi_agent_v1_namespace,
            [ "spawn_agent"; "send_input"; "resume_agent"; "wait_agent";
              "close_agent" ] )
      | V2 | V3 ->
          let base =
            [ "spawn_agent"; "list_agents"; "interrupt_agent" ]
          in
          let base =
            if input.multi_agent_v2_disable_direct_message then
              base @ [ "followup_task" ]
            else base @ [ "send_message"; "followup_task" ]
          in
          (default_function_namespace, base)
    in
    let names =
      if multi_agent_v2_enabled input
         && input.multi_agent_v2_wait_agent_enabled
         && not (List.mem "wait_agent" names)
      then names @ [ "wait_agent" ]
      else names
    in
    List.map (fun name -> Spec.namespaced namespace name) names

let image_generation_available input =
  feature_enabled input "image_generation"
  && input.image_generation_setting_enabled
  && input.provider_image_generation
  && List.mem "image" input.model_input_modalities
  && not input.model_use_responses_lite

(* wait_agent_timeout_options: v2 tightens the default; bounds
   are multi_agents_common MIN/DEFAULT/MAX_WAIT_TIMEOUT_MS. *)
let min_wait_timeout_ms = 10_000
let default_wait_timeout_ms = 30_000
let max_wait_timeout_ms = 3_600_000

type wait_agent_timeout_options = {
  default_ms : int;
  min_ms : int;
  max_ms : int;
}

let wait_agent_timeout_options input =
  if multi_agent_v2_enabled input then
    { default_ms = default_wait_timeout_ms; min_ms = min_wait_timeout_ms;
      max_ms = max_wait_timeout_ms }
  else
    { default_ms = default_wait_timeout_ms; min_ms = min_wait_timeout_ms;
      max_ms = max_wait_timeout_ms }

let agent_type_description ~default description =
  if description = "" then default else description

let is_hidden_by_code_mode_only input exposure =
  input.tool_mode = Code_mode_only
  && Registry.exposure_is_available_in_code_mode exposure

let is_directly_visible input exposure =
  Registry.exposure_is_direct exposure
  && not (is_hidden_by_code_mode_only input exposure)

(* ---- MCP exposure policy ---- *)

type mcp_tool_plan = {
  tool_name : Spec.tool_name;
  server_name : string;
  connector_id : string option;
  encrypted_arguments : bool;
  server_known : bool;
  server_is_host_owned_apps : bool;
  omit_tools_from : string list;
  connector_omit_tools_from : string list;
  is_search_web_run : bool;
  connector_supports_encrypted : bool;
}

type mcp_exposure_decision =
  | Keep_exposure
  | Remove_tool
  | Set_exposure of Registry.tool_exposure
  | Warn_ignore_omit of string

(* apply_mcp_tool_exposure_policy, per-tool omitted set:
   server omit list chained with connector omissions (apps
   server only), plus the use_search_mcp deferred omission for
   the search web-run tool when direct is not already omitted. *)
let omitted_exposures input tool =
  let connector_omissions =
    if tool.server_name = codex_apps_mcp_server_name then
      tool.connector_omit_tools_from
    else []
  in
  let omitted =
    exposures_of_strings (tool.omit_tools_from @ connector_omissions)
  in
  if (not (code_mode_only_strict_3p_tools input))
     && input.use_search_mcp = Some true
     && tool.is_search_web_run
     && not omitted.direct
  then exposures_union omitted exposures_deferred
  else omitted

let can_call_encrypted_tools input =
  input.provider_id = openai_provider_id
  && not (code_mode_only_strict_3p_tools input)
  && not input.session_source_is_basic_guardian

(* Encrypted-argument gate: unknown server or unsupported
   connector or direct omitted removes the tool; supported
   encrypted tools are forced direct-only by omitting code-mode
   and deferred. *)
let encrypted_gate input tool omitted =
  if not tool.encrypted_arguments then `Omitted omitted
  else if not tool.server_known then `Remove
  else
    let supported =
      tool.server_is_host_owned_apps && tool.connector_supports_encrypted
    in
    let direct_allowed = not omitted.direct in
    if can_call_encrypted_tools input && supported && direct_allowed then
      `Omitted
        (exposures_union omitted
           (exposures_union exposures_code_mode exposures_deferred))
    else `Remove

(* apply_mcp_exposures for one registered tool. *)
let apply_mcp_exposure input ~search_enabled ~can_exec ~current (tool_name : Spec.tool_name)
    omitted =
  let native_only = current = Registry.Deferred_model_only in
  if native_only
     && (input.tool_mode = Code_mode_only || not search_enabled)
  then Set_exposure Registry.Hidden
  else if code_mode_only_strict_3p_tools input then
    if exposures_intersects omitted
         (exposures_union exposures_deferred exposures_code_mode)
    then
      Warn_ignore_omit
        (Printf.sprintf
           "Ignoring MCP/app omit_tools_from because \
            code_mode_only_strict_3p_tools is enabled (%s)"
           tool_name.Spec.name)
    else Keep_exposure
  else
    let exposures = exposures_difference exposures_all omitted in
    let exposures =
      match tool_name.Spec.namespace with
      | Some namespace
        when List.mem namespace input.direct_only_tool_namespaces ->
          exposures_difference exposures
            (exposures_union exposures_deferred exposures_code_mode)
      | _ -> exposures
    in
    let exposures =
      if native_only then exposures_inter exposures exposures_deferred
      else exposures
    in
    let is_default_namespace =
      match tool_name.Spec.namespace with
      | None | Some "" -> true
      | Some ns -> ns = default_function_namespace
    in
    let needs_direct_hint =
      is_default_namespace
      && ((not can_exec)
          || not exposures.code_mode
          || is_excluded_from_code_mode input tool_name)
    in
    let prefer_direct =
      exposures.direct
      && ((not (Registry.exposure_is_deferred current))
          || needs_direct_hint)
    in
    let exposures =
      if search_enabled && not prefer_direct && exposures.deferred
         && (input.tool_mode <> Code_mode_only || exposures.code_mode)
      then exposures_difference exposures exposures_direct
      else exposures_difference exposures exposures_deferred
    in
    Set_exposure (exposure_of_exposures exposures)

(* ---- finalize_tool_router decisions ---- *)

(* Dynamic-only tool selection must be established at startup:
   removing a built-in at runtime could expose a previously
   shadowed client handler. *)
let dynamic_only_gate input =
  if input.dynamic_tools_only && not input.session_dynamic_tools_only then
    Error "dynamic-only tool selection must be established at startup"
  else Ok ()

(* can_defer_tools: search enabled and no dynamic tool already
   owns the tool_search name (function or namespace). *)
let can_defer_tools input registry dynamic_tool_names =
  tool_search_enabled input registry
  && not (List.mem tool_search_tool_name dynamic_tool_names)

(* Code-mode reserved names: in code modes, pre-existing exec /
   wait registrations are removed and recorded as collisions. *)
let code_mode_reserved_names input =
  if input.tool_mode = Code_mode || input.tool_mode = Code_mode_only then
    [ code_mode_public_tool_name; code_mode_wait_tool_name ]
  else []

type search_exposure_plan =
  | No_search_tool
  | Search_tool of Registry.tool_exposure

(* search_exposure: only when search is enabled and some other
   deferred tool with search info exists (request/resource
   tools do not count when a client already owns search). *)
let search_exposure_plan _input ~search_enabled ~has_deferred_searchable
    ~search_owned =
  if search_enabled && has_deferred_searchable then
    let _ = search_owned in
    Search_tool Registry.Direct
  else No_search_tool

(* When search is client-owned and no search tool is added,
   trusted request/resource tools are promoted out of deferred
   so they stay reachable. *)
let promote_request_resource_exposure ~tool_name exposure =
  match exposure with
  | Registry.Deferred_model_only -> Registry.Direct_model_only
  | Registry.Deferred
    when tool_name = send_message_to_user_async_tool_name ->
      Registry.Direct
  | other -> other

(* tool_exposure_with_namespace_override: direct-only namespaces
   demote Direct -> DirectModelOnly and Deferred ->
   DeferredModelOnly. *)
let tool_exposure_with_namespace_override input name exposure =
  match name.Spec.namespace with
  | Some namespace
    when List.mem namespace input.direct_only_tool_namespaces -> (
      match exposure with
      | Registry.Direct -> Registry.Direct_model_only
      | Registry.Deferred -> Registry.Deferred_model_only
      | other -> other)
  | _ -> exposure

(* enforce_strict_3p_tools: in strict code-mode-only, third-party
   (non-trusted) tools that are not code-mode-available are
   hidden rather than model-visible. *)
let enforce_strict_3p_exposure input ~is_trusted exposure =
  if code_mode_only_strict_3p_tools input && not is_trusted
     && not (Registry.exposure_is_available_in_code_mode exposure)
  then Registry.Hidden
  else exposure

(* ---- hosted specs ---- *)

let suppress_native_search input =
  input.use_search_mcp = Some true && input.apps_enabled
  && feature_enabled input "standalone_web_search"

let standalone_web_search_enabled input =
  feature_enabled input "standalone_web_search"
  && not input.model_use_responses_lite

(* hosted_model_tool_specs: responses-lite gets none; standalone
   web search replaces the hosted one when web.run registered. *)
type hosted_plan = {
  hosted_web_search : bool;
  hosted_image_generation : bool;
  standalone_web_search : bool;
}

let hosted_model_tool_specs input ~registered_extension_names
    ~suppress_native =
  if input.model_use_responses_lite then
    { hosted_web_search = false; hosted_image_generation = false;
      standalone_web_search = false }
  else
    let standalone_available =
      standalone_web_search_enabled input
      && List.mem (Spec.namespaced "web" "run") registered_extension_names
    in
    {
      hosted_web_search =
        (not suppress_native) && not standalone_available
        && input.web_search_mode <> "disabled";
      hosted_image_generation = image_generation_available input;
      standalone_web_search = standalone_available;
    }

(* ---- core source planning (add_core_tool_sources order) ---- *)

(* The ordered source list mirrors add_core_tool_sources ->
   add_shell_tools / add_mcp_resource_tools /
   add_core_utility_tools / add_collaboration_tools, then MCP,
   extension, dynamic, hosted in build_tool_router. Each entry
   carries its gate so the integrator registers in this order. *)
type planned_source = {
  source : string;
  tool_names : string list;
  exposure : Registry.tool_exposure;
}

let shell_source input =
  if not (feature_enabled input "shell_tool") then []
  else if feature_enabled input "unified_exec" then
    [ { source = "shell"; tool_names = [ "exec_command"; "write_stdin" ];
        exposure = Registry.Direct } ]
  else
    [ { source = "shell"; tool_names = [ "shell_command" ];
        exposure = Registry.Direct } ]

let mcp_resource_source input ~has_mcp_servers ~can_defer =
  if has_mcp_servers || input.tool_mode = Code_mode_only then
    let exposure =
      if can_defer then Registry.Deferred else Registry.Direct
    in
    [ { source = "mcp_resources";
        tool_names =
          [ "list_mcp_resources"; "list_mcp_resource_templates";
            "read_mcp_resource" ];
        exposure } ]
  else []

let utility_source input =
  let base =
    [ "update_plan"; "request_user_input"; "view_image";
      "get_context_remaining"; "new_context_window"; "current_time";
      "sleep"; "environment_info"; "get_additional_context";
      "request_permissions"; "apply_patch" ]
  in
  let base =
    if feature_enabled input "config_tools" then
      base @ [ "codex_settings_list"; "codex_settings_update" ]
    else base
  in
  let base =
    if tool_suggest_enabled input then
      base
      @ [ "list_available_plugins_to_install"; "request_plugin_install" ]
    else base
  in
  [ { source = "core_utility"; tool_names = base;
      exposure = Registry.Direct } ]

let collaboration_source input =
  if not (collab_tools_enabled input) then []
  else
    let names =
      List.map
        (fun (n : Spec.tool_name) -> n.Spec.name)
        (required_child_management_tool_names input)
    in
    [ { source = "collaboration"; tool_names = names;
        exposure = Registry.Direct } ]

let plan_core_sources input ~has_mcp_servers ~can_defer =
  shell_source input
  @ mcp_resource_source input ~has_mcp_servers ~can_defer
  @ utility_source input @ collaboration_source input

(* build_tool_router source order after core sources. *)
let router_source_order =
  [ "core"; "mcp"; "mcp_exposure_policy"; "extension"; "dynamic";
    "hosted"; "finalize" ]

(* ---- model-visible specs / code-mode tools ---- *)

type planned_tool = {
  name : Spec.tool_name;
  exposure : Registry.tool_exposure;
  is_trusted : bool;
  has_search_info : bool;
  code_mode_name : string;
  namespace_description : string;
}

(* build_model_visible_specs filter: directly visible tools,
   plus the required model search tool even when not direct. *)
let model_visible input tools =
  List.filter
    (fun tool ->
      is_directly_visible input tool.exposure
      || tool.name.Spec.name = tool_search_tool_name)
    tools

(* spec_for_model_request: in code modes, code-mode-available
   function specs are rewritten to their nested form; direct
   specs pass through unchanged. *)
let spec_for_model_request input tool =
  if (input.tool_mode = Code_mode || input.tool_mode = Code_mode_only)
     && Registry.exposure_is_available_in_code_mode tool.exposure
  then `Nested tool.code_mode_name
  else `Direct tool.name

(* code_mode_tools: exec enabled, exposure available in code
   mode, not excluded, nested-tool name valid, first wins on
   duplicate code-mode names. *)
let code_mode_tools input ~exec_is_enabled tools =
  if not exec_is_enabled then []
  else
    let seen = ref [] in
    List.filter
      (fun tool ->
        if not (Registry.exposure_is_available_in_code_mode tool.exposure)
        then false
        else if is_excluded_from_code_mode input tool.name then false
        else if tool.code_mode_name = "" then false
        else if List.mem tool.code_mode_name !seen then false
        else begin
          seen := tool.code_mode_name :: !seen;
          true
        end)
      tools

(* compare_code_mode_tools: namespace tools sort before plain
   tools, then by code-mode name. *)
let compare_code_mode_tools a b =
  let rank tool =
    match tool.name.Spec.namespace with Some _ -> 0 | None -> 1
  in
  let by_rank = compare (rank a) (rank b) in
  if by_rank <> 0 then by_rank
  else compare a.code_mode_name b.code_mode_name

(* merge_into_namespaces: same-namespace specs merge into the
   first occurrence, keeping the first non-empty description;
   MCP namespaces keep their position, others sort by name. *)
type namespace_spec = {
  ns_name : string;
  ns_description : string;
  ns_tools : string list;
}

let merge_into_namespaces specs =
  let merged = ref [] in
  List.iter
    (fun spec ->
      match List.find_opt (fun s -> s.ns_name = spec.ns_name) !merged with
      | Some existing ->
          merged :=
            List.map
              (fun s ->
                if s.ns_name = spec.ns_name then
                  {
                    s with
                    ns_description =
                      (if String.trim s.ns_description = "" then
                         spec.ns_description
                       else s.ns_description);
                    ns_tools = s.ns_tools @ spec.ns_tools;
                  }
                else s)
              !merged;
          ignore existing
      | None -> merged := !merged @ [ spec ])
    specs;
  !merged

(* code_mode_namespace_descriptions: fill empty descriptions
   from the namespace table, never overwrite non-empty ones. *)
let fill_namespace_descriptions table specs =
  List.map
    (fun spec ->
      if String.trim spec.ns_description <> "" then spec
      else
        match List.assoc_opt spec.ns_name table with
        | Some description -> { spec with ns_description = description }
        | None -> spec)
    specs

(* register_code_mode_executors gates: only in code modes;
   deferred discovery exists iff some nested spec is Deferred;
   incremental exec needs responses-lite + both incremental
   features + code-mode-only. *)
type code_mode_executor_plan = {
  register_exec : bool;
  register_wait : bool;
  deferred_discovery : bool;
  incremental_exec : bool;
  catalog_all_tools_schema : bool;
}

let code_mode_executor_plan input tools =
  let in_code_mode =
    input.tool_mode = Code_mode || input.tool_mode = Code_mode_only
  in
  {
    register_exec = in_code_mode;
    register_wait = in_code_mode;
    deferred_discovery =
      in_code_mode
      && List.exists
           (fun t -> t.exposure = Registry.Deferred)
           tools;
    incremental_exec =
      input.model_use_responses_lite
      && feature_enabled input "incremental_tools"
      && feature_enabled input "incremental_exec_tools"
      && input.tool_mode = Code_mode_only;
    catalog_all_tools_schema =
      feature_enabled input "code_mode_all_tools_schema";
  }

(* assemble_tool_router: hosted specs are policy-filtered,
   namespace overrides and strict-3p enforcement run before
   code-mode reserved-name eviction and search insertion. *)
let finalize_order =
  [ "validate_description_prefix_budget"; "filter_hosted_by_policy";
    "direct_model_only_namespace_overrides"; "enforce_strict_3p_tools";
    "evict_code_mode_reserved_names"; "search_exposure";
    "functions_namespace_prefixes"; "append_tool_search";
    "register_code_mode_executors"; "build_model_visible_specs" ]
