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
      with_mcp_tool_call_ids_meta: callId first, then
      x-codex-turn-metadata (service_tier inserted when
      the request tier resolves, removed otherwise;
      product_sku always removed on this path -- the
      node-repl connector exception needs the server
      name, which the host callback does not carry, and
      stays a registered residual), then threadId /
      sessionId / windowId / itemId overwriting any
      stale entries.  The codex-apps _codex_apps object
      and confirmation policies need approval metadata
      the callback does not carry; registered residual.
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
let with_goal_host host ~thread_id ~sqlite_home =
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

let with_mcp_call_meta host ~thread_id ~session_id ~window_id
    ~turn_metadata ~service_tier =
  { host with
    Assembly.mcp_call_meta =
      mcp_call_meta_of_session ~thread_id ~session_id ~window_id
        ~turn_metadata ~service_tier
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
