(* Host supply constructors (fix round 12 / pass 13,
   tools partition): the session-shaped values the root
   runtime must hand the assembly host record, built here
   so root wiring is one record update per surface
   instead of re-deriving upstream shapes root-side.

   Upstream, by section:
   1. core/src/config/mod.rs sqlite_home resolution
      (cfg.sqlite_home > CODEX_SQLITE_HOME env, trimmed,
      resolved against cwd > codex_home) +
      state/src/lib.rs SQLITE_HOME_ENV.
   2. ext/goal tools host supply: persistent thread id +
      sqlite home (goals_1.sqlite under it, executed by
      Codex_goals_sqlite_effect since round 11).
   3. core/src/mcp_tool_call.rs
      build_mcp_tool_call_request_meta +
      build_confirmation_policies_request_meta +
      with_mcp_tool_call_ids_meta: callId first, then
      x-codex-turn-metadata (service_tier inserted when
      the request tier resolves, removed otherwise;
      product_sku removed, then re-inserted bounded for
      node-repl-backed connectors only), then the
      codex_apps _codex_apps object (call_id, root_turn_id
      only for the host-owned registration), plugin_id,
      openai/confirmation_policies for node-repl-backed
      non-guardian calls, then threadId / sessionId /
      windowId / itemId overwriting any stale entries.
      The assembly callback now carries server + tool
      (fix round 13), so the full builder below is the
      one-call supply; the session-only constructor
      remains for plain servers.
   4. Responses function_call_output item shape
      (protocol ResponseInputItem::FunctionCallOutput):
      {type, call_id, output} where output is the
      content-item array or plain string from
      dispatch_model_call_output_json.

   ococ overlap: none (ococ has no goals/MCP _meta
   supply); registered in the verdict file. *)

module Json = Codex_json
module Assembly = Codex_tool_registry_assembly

(* ---- 1. sqlite home resolution ---- *)

let sqlite_home_env_var = "CODEX_SQLITE_HOME"

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

(* AbsolutePathBuf::resolve_path_against_base lexical
   core: absolute stays, relative joins the base;
   "." components drop, ".." pops when possible. *)
let resolve_against_base ~base path =
  if is_absolute_path path then path
  else
    let joined = base ^ "/" ^ path in
    let parts = String.split_on_char '/' joined in
    let rec go acc = function
      | [] -> List.rev acc
      | "" :: rest | "." :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with
          | [] -> go [] rest
          | _ :: tail -> go tail rest)
      | part :: rest -> go (part :: acc) rest
    in
    "/" ^ String.concat "/" (go [] parts)

let resolve_sqlite_home_env ~cwd =
  match Sys.getenv_opt sqlite_home_env_var with
  | None -> None
  | Some raw ->
      let trimmed = String.trim raw in
      if trimmed = "" then None
      else Some (resolve_against_base ~base:cwd trimmed)

(* cfg.sqlite_home (already absolute upstream) wins over
   the env override, which wins over codex_home. *)
let resolve_sqlite_home ~cwd ~codex_home ~configured =
  match configured with
  | Some home -> home
  | None -> (
      match resolve_sqlite_home_env ~cwd with
      | Some home -> home
      | None -> codex_home)

(* ---- 2. goal host supply ---- *)

(* One record update root-side: persistent thread id +
   the resolved sqlite home.  An empty thread id keeps
   the ephemeral refusal; sqlite_home None keeps the
   in-memory store (tests). *)
let with_goal_host (host : Assembly.host) ~thread_id ~sqlite_home =
  { host with
    Assembly.goal_thread_id = thread_id;
    goal_sqlite_home = sqlite_home
  }

let with_goal_host_of_config host ~cwd ~codex_home ~configured
    ~thread_id =
  with_goal_host host ~thread_id
    ~sqlite_home:
      (Some (resolve_sqlite_home ~cwd ~codex_home ~configured))

(* ---- 3. MCP tools/call _meta supply ---- *)

let turn_metadata_header = "x-codex-turn-metadata"

let replace_field fields key value =
  let rec go = function
    | [] -> [ (key, value) ]
    | (k, _) :: rest when k = key -> (key, value) :: rest
    | field :: rest -> field :: go rest
  in
  go fields

let remove_field fields key =
  List.filter (fun (k, _) -> k <> key) fields

(* build_mcp_tool_call_request_meta core (callId +
   turn metadata) followed by with_mcp_tool_call_ids_meta
   (thread/session/window/item overwrites), as the
   host.mcp_call_meta callback.  turn_metadata is the
   current_meta_value_for_mcp_request object when the
   root has one; a non-object turn metadata is dropped
   exactly as upstream's Object pattern.  window_id is
   ToolCallOrigin.window_id ("<thread>:<n>"); item_id
   arrives per call from dispatch. *)
let mcp_call_meta_of_session ~thread_id ~session_id ~window_id
    ~turn_metadata ~service_tier ~call_id ~item_id =
  let fields = [ ("callId", Json.String call_id) ] in
  let fields =
    match turn_metadata with
    | Some (Json.Object turn_fields) ->
        let turn_fields =
          match service_tier with
          | Some tier ->
              replace_field turn_fields "service_tier"
                (Json.String tier)
          | None -> remove_field turn_fields "service_tier"
        in
        let turn_fields = remove_field turn_fields "product_sku" in
        fields
        @ [ (turn_metadata_header, Json.Object turn_fields) ]
    | _ -> fields
  in
  let fields =
    replace_field fields "threadId" (Json.String thread_id)
  in
  let fields =
    replace_field fields "sessionId" (Json.String session_id)
  in
  let fields =
    match window_id with
    | Some window_id ->
        replace_field fields "windowId" (Json.String window_id)
    | None -> fields
  in
  let fields =
    if item_id = "" then fields
    else replace_field fields "itemId" (Json.String item_id)
  in
  Some (Json.Object fields)

let with_mcp_call_meta (host : Assembly.host) ~thread_id ~session_id ~window_id
    ~turn_metadata ~service_tier =
  { host with
    Assembly.mcp_call_meta =
      (fun ~server:_ ~tool:_ ~call_id ~item_id ->
        mcp_call_meta_of_session ~thread_id ~session_id ~window_id
          ~turn_metadata ~service_tier ~call_id ~item_id)
  }

(* protocol/src/mcp.rs node-repl recognition: server
   node_repl / cua_repl, or codex_apps with the browser
   connector id from registered tool metadata. *)
let is_node_repl_backed_server server =
  server = "node_repl" || server = "cua_repl"

let is_node_repl_backed_connector ~server ~connector_id =
  is_node_repl_backed_server server
  || (server = "codex_apps"
      && connector_id = Some "connector_openai_browser")

(* otel bounded_product_sku: known SKUs pass through,
   any other non-empty value collapses to "other". *)
let bounded_product_sku = function
  | None | Some "" -> None
  | Some "codex" -> Some "codex"
  | Some _ -> Some "other"

let codex_apps_server_name = "codex_apps"
let codex_apps_meta_key = "_codex_apps"
let confirmation_policies_meta_key = "openai/confirmation_policies"

(* Approval metadata the root captured for the tool
   (McpToolApprovalMetadata): connector and plugin ids
   plus the codex-apps meta object. *)
type mcp_tool_metadata = {
  connector_id : string option;
  plugin_id : string option;
  codex_apps_meta : Json.t option;
}

let no_mcp_tool_metadata =
  { connector_id = None; plugin_id = None; codex_apps_meta = None }

(* build_mcp_tool_call_request_meta +
   with_mcp_tool_call_ids_meta, whole shape.  Field
   order is upstream insertion order (serde_json
   preserve_order): replacing an existing key keeps its
   position, remove-then-insert appends. *)
let mcp_call_meta_full ~server ~thread_id ~session_id ~window_id
    ~turn_metadata ~service_tier ~apps_mcp_product_sku ~metadata
    ~is_host_owned_apps ~root_turn_id ~is_guardian_session
    ~confirmation_policies ~call_id ~item_id =
  let fields = [ ("callId", Json.String call_id) ] in
  let fields =
    match turn_metadata with
    | Some (Json.Object turn_fields) ->
        let turn_fields =
          match service_tier with
          | Some tier ->
              replace_field turn_fields "service_tier"
                (Json.String tier)
          | None -> remove_field turn_fields "service_tier"
        in
        let turn_fields = remove_field turn_fields "product_sku" in
        let turn_fields =
          if
            is_node_repl_backed_connector ~server
              ~connector_id:metadata.connector_id
          then
            match bounded_product_sku apps_mcp_product_sku with
            | Some sku ->
                turn_fields @ [ ("product_sku", Json.String sku) ]
            | None -> turn_fields
          else turn_fields
        in
        fields
        @ [ (turn_metadata_header, Json.Object turn_fields) ]
    | _ -> fields
  in
  let fields =
    if server = codex_apps_server_name then
      let apps_fields =
        match metadata.codex_apps_meta with
        | Some (Json.Object fields) -> fields
        | _ -> []
      in
      let apps_fields =
        replace_field apps_fields "call_id" (Json.String call_id)
      in
      let apps_fields = remove_field apps_fields "root_turn_id" in
      let apps_fields =
        match (is_host_owned_apps, root_turn_id) with
        | true, Some root_turn_id ->
            apps_fields
            @ [ ("root_turn_id", Json.String root_turn_id) ]
        | _ -> apps_fields
      in
      fields
      @ [ (codex_apps_meta_key, Json.Object apps_fields) ]
    else fields
  in
  let fields =
    match metadata.plugin_id with
    | Some plugin_id ->
        fields @ [ ("plugin_id", Json.String plugin_id) ]
    | None -> fields
  in
  let fields =
    if
      is_node_repl_backed_connector ~server
        ~connector_id:metadata.connector_id
      && not is_guardian_session
    then
      let policies =
        match confirmation_policies with
        | Some (browser_use, computer_use) ->
            (match browser_use with
             | Some policy -> [ ("browser_use", Json.String policy) ]
             | None -> [])
            @ (match computer_use with
               | Some policy ->
                   [ ("computer_use", Json.String policy) ]
               | None -> [])
        | None -> []
      in
      fields
      @ [ (confirmation_policies_meta_key, Json.Object policies) ]
    else fields
  in
  let fields =
    replace_field fields "threadId" (Json.String thread_id)
  in
  let fields =
    replace_field fields "sessionId" (Json.String session_id)
  in
  let fields =
    match window_id with
    | Some window_id ->
        replace_field fields "windowId" (Json.String window_id)
    | None -> fields
  in
  let fields =
    if item_id = "" then fields
    else replace_field fields "itemId" (Json.String item_id)
  in
  Some (Json.Object fields)

(* One record update root-side: session ids + turn
   metadata + a metadata lookup keyed by server/tool. *)
let with_mcp_call_meta_full (host : Assembly.host) ~thread_id ~session_id ~window_id
    ~turn_metadata ~service_tier ~apps_mcp_product_sku
    ~metadata_for ~is_host_owned_apps ~root_turn_id
    ~is_guardian_session ~confirmation_policies =
  { host with
    Assembly.mcp_call_meta =
      (fun ~server ~tool ~call_id ~item_id ->
        mcp_call_meta_full ~server ~thread_id ~session_id
          ~window_id ~turn_metadata ~service_tier
          ~apps_mcp_product_sku
          ~metadata:(metadata_for ~server ~tool)
          ~is_host_owned_apps ~root_turn_id ~is_guardian_session
          ~confirmation_policies ~call_id ~item_id)
  }

(* ---- 4. function_call_output supply ---- *)

let function_call_output_json ~call_id output =
  Json.Object
    [ ("type", Json.String "function_call_output");
      ("call_id", Json.String call_id);
      ("output", output) ]

(* The whole root dispatch in one call: item id in,
   function_call_output item out. *)
let dispatch_function_call_output assembly ~item_id
    (call : Assembly.model_call) =
  let output =
    Assembly.dispatch_model_call_output_json_with_item_id assembly
      ~item_id call
  in
  function_call_output_json ~call_id:call.call_id output

(* ---- 5. unified root supply (fix round 14) ----

   Root consumption contract, single entry point.
   Consumers (complete list, grep-verified 2026-12-24):
   - occx/lib/codex_tools_runtime.ml [create]: builds
     the host record and Assembly.build; today it sets
     request_user_input_enabled = interactive (390:
     exec then hides the tool instead of returning the
     unavailable-in-Default wording) and supplies no
     goal thread/sqlite home (391), no mcp_call_meta
     (394), no multi-agent host (18), no web_search
     config (51).  Replace its host record update with
     [apply_root_supply host supply].
   - occx/lib/codex_tools_runtime.ml [dispatch]: today
     Assembly.dispatch_model_call text (15/388);
     replace with [dispatch_function_call_output]
     above, item_id from the turn item.
   - CLI partition `execpolicy check` dispatch (174):
     one call to
     Codex_starlark_policy_evaluator.exec_policy_check_files
     with the parsed command record; Error text is
     already the anyhow rendering, print to stderr
     with a trailing newline, exit 1.
   No other partition consumes Assembly host/dispatch
   or the execpolicy supply (appserver/tui reach tools
   only through codex_tools_runtime).

   [apply_root_supply] sets, in one record update:
   goal thread id + resolved sqlite home (391), the
   full MCP _meta callback (394), request_user_input
   registration gate (390: enabled stays true;
   availability is modes + in_plan_mode, the callback
   itself stays root-owned and None in exec),
   multi-agent enable/host (18/50/51) and hosted
   web_search config (51).  Fields the root does not
   have yet keep the zero-config defaults from
   [default_root_supply]. *)

module Extra = Codex_plan_view_image_context_tools
module Multi_agent_handlers = Codex_multi_agent_handlers
module Spec = Codex_tool_spec

type root_supply = {
  (* goals (391) *)
  supply_thread_id : string;
  supply_cwd : string;
  supply_codex_home : string;
  supply_configured_sqlite_home : string option;
  (* MCP _meta (394) *)
  supply_session_id : string;
  supply_window_id : string option;
  supply_turn_metadata : Json.t option;
  supply_service_tier : string option;
  supply_apps_mcp_product_sku : string option;
  supply_metadata_for :
    server:string -> tool:string -> mcp_tool_metadata;
  supply_is_host_owned_apps : bool;
  supply_root_turn_id : string option;
  supply_is_guardian_session : bool;
  supply_confirmation_policies :
    (string option * string option) option;
  (* request_user_input gate (390) *)
  supply_in_plan_mode : bool;
  supply_default_mode_request_user_input : bool;
  (* multi-agent (18/50/51) *)
  supply_multi_agent_enabled : bool;
  supply_multi_agent_host : Multi_agent_handlers.host option;
  (* hosted web_search (51) *)
  supply_web_search_mode :
    [ `Cached | `Indexed | `Live | `Disabled ] option;
  supply_web_search_text_and_image : bool;
  supply_web_search_filters : Spec.web_search_filters option;
  supply_web_search_user_location :
    Spec.web_search_user_location option;
  supply_web_search_context_size : string option;
}

let default_root_supply ~cwd ~codex_home ~thread_id ~session_id =
  {
    supply_thread_id = thread_id;
    supply_cwd = cwd;
    supply_codex_home = codex_home;
    supply_configured_sqlite_home = None;
    supply_session_id = session_id;
    supply_window_id = None;
    supply_turn_metadata = None;
    supply_service_tier = None;
    supply_apps_mcp_product_sku = None;
    supply_metadata_for =
      (fun ~server:_ ~tool:_ -> no_mcp_tool_metadata);
    supply_is_host_owned_apps = false;
    supply_root_turn_id = None;
    supply_is_guardian_session = false;
    supply_confirmation_policies = None;
    supply_in_plan_mode = false;
    supply_default_mode_request_user_input = false;
    supply_multi_agent_enabled = true;
    supply_multi_agent_host = None;
    supply_web_search_mode = Some `Cached;
    supply_web_search_text_and_image = false;
    supply_web_search_filters = None;
    supply_web_search_user_location = None;
    supply_web_search_context_size = None;
  }

let apply_root_supply (host : Assembly.host) supply =
  let host =
    with_goal_host_of_config host ~cwd:supply.supply_cwd
      ~codex_home:supply.supply_codex_home
      ~configured:supply.supply_configured_sqlite_home
      ~thread_id:supply.supply_thread_id
  in
  let host =
    with_mcp_call_meta_full host
      ~thread_id:supply.supply_thread_id
      ~session_id:supply.supply_session_id
      ~window_id:supply.supply_window_id
      ~turn_metadata:supply.supply_turn_metadata
      ~service_tier:supply.supply_service_tier
      ~apps_mcp_product_sku:supply.supply_apps_mcp_product_sku
      ~metadata_for:supply.supply_metadata_for
      ~is_host_owned_apps:supply.supply_is_host_owned_apps
      ~root_turn_id:supply.supply_root_turn_id
      ~is_guardian_session:supply.supply_is_guardian_session
      ~confirmation_policies:supply.supply_confirmation_policies
  in
  {
    host with
    Assembly.request_user_input_enabled = true;
    request_user_input_available_modes =
      (if supply.supply_default_mode_request_user_input then
         [ Extra.Plan_mode; Extra.Default_mode ]
       else [ Extra.Plan_mode ]);
    in_plan_mode = supply.supply_in_plan_mode;
    multi_agent_enabled = supply.supply_multi_agent_enabled;
    multi_agent_host = supply.supply_multi_agent_host;
    web_search_mode = supply.supply_web_search_mode;
    web_search_text_and_image =
      supply.supply_web_search_text_and_image;
    web_search_filters = supply.supply_web_search_filters;
    web_search_user_location =
      supply.supply_web_search_user_location;
    web_search_context_size = supply.supply_web_search_context_size;
  }
