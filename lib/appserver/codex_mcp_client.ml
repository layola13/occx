(* MCP client (T8 second pass), transcribed from upstream
   codex-mcp/src/{rmcp_client.rs,connection_manager.rs,pagination.rs,
   elicitation.rs,client_capabilities.rs,binding.rs,tools.rs,
   mcp/mod.rs} + config/src/mcp_types.rs (types in codex_mcp.ml).
   Wire: MCP JSON-RPC 2.0 over stdio NDJSON (initialize ->
   notifications/initialized -> tools/list|call, resources/list|read,
   prompts/list|get, ping); server->client elicitation/create,
   sampling/createMessage, roots/list, ping.
   Reuse note: framing shape adapted from ococ lib/mcp.ml +
   lib/acp.ml JSON-RPC builders (read-only reference, CONTRACT
   section 6: no dune dep on ococ main lib; opencode server names
   dropped, codex-mcp semantics transcribed).  Streamable-HTTP
   transport would reuse sqrequest WebSocket/HTTP in integration.
   Streamable HTTP + OAuth semantics in codex_appserver_permissions_history_account_semantics
   Mcp_http_oauth (wire/status/discovery/PKCE); live HTTP
   execution + catalog cache
   persistence (tool_catalog_cache.rs), connection pool sharing
   (connection_pool.rs), Apps/host-owned server special cases. *)

module J = Codex_json
module Mcp = Codex_mcp

let protocol_version = "2025-06-18" (* rmcp_client.rs V_2025_06_18 *)
let max_catalog_pages = 100 (* pagination.rs MAX_MCP_CATALOG_PAGES *)
let max_catalog_items = 2048 (* MAX_MCP_CATALOG_ITEMS *)
let max_cursor_bytes = 64 * 1024

type elicitation_action = Accept | Decline | Cancel

let elicitation_action_string = function
  | Accept -> "accept"
  | Decline -> "decline"
  | Cancel -> "cancel"

(* elicitation.rs STRICT_AUTO_REVIEW_DECLINE_MESSAGE, verbatim *)
let strict_auto_review_decline_message =
  "Automated review of this operation failed. Do not proceed without \
   asking the user for explicit approval."

type elicitation_policy = Block_tool_results | Keep_turn_open_on_steer

(* Handler returns (action, content option).  Default upstream
   policy when no reviewer is wired: decline. *)
type handlers = {
  on_elicitation : J.t -> elicitation_action * J.t option;
  on_sampling : J.t -> (J.t, string) result;
  roots : unit -> J.t list;
  on_notification : string -> J.t option -> unit;
}

let default_handlers =
  {
    on_elicitation = (fun _ -> (Decline, None));
    on_sampling =
      (fun _ -> Error "sampling/createMessage is not supported");
    roots = (fun () -> []);
    on_notification = (fun _ _ -> ());
  }

type client = {
  name : string;
  pid : int;
  ic : in_channel;
  oc : out_channel;
  mutable next_id : int;
  mutable server_info : J.t option;
  mutable server_capabilities : J.t option;
  mutable negotiated_protocol : string option;
  handlers : handlers;
  mutable closed : bool;
}

type error = { code : int; message : string; data : J.t option }

let error_string e = Printf.sprintf "%s (code %d)" e.message e.code

let send_json client json =
  output_string client.oc (J.to_string json);
  output_char client.oc '\n';
  flush client.oc

let send_result client id result =
  send_json client
    (J.Object
       [ ("jsonrpc", J.String "2.0"); ("id", id); ("result", result) ])

let send_error client id code message =
  send_json client
    (J.Object
       [
         ("jsonrpc", J.String "2.0");
         ("id", id);
         ( "error",
           J.Object
             [ ("code", J.int code); ("message", J.String message) ] );
       ])

(* Server->client request dispatch (elicitation.rs router surface). *)
let handle_server_request client id method_ params =
  let params = Option.value params ~default:(J.Object []) in
  match method_ with
  | "elicitation/create" ->
      let action, content = client.handlers.on_elicitation params in
      let fields =
        [ ("action", J.String (elicitation_action_string action)) ]
      in
      let fields =
        match content with
        | Some c -> fields @ [ ("content", c) ]
        | None -> fields
      in
      send_result client id (J.Object fields)
  | "sampling/createMessage" -> (
      match client.handlers.on_sampling params with
      | Ok result -> send_result client id result
      | Error message -> send_error client id (-32601) message)
  | "roots/list" ->
      send_result client id
        (J.Object [ ("roots", J.Array (client.handlers.roots ())) ])
  | "ping" -> send_result client id (J.Object [])
  | other ->
      send_error client id (-32601)
        (Printf.sprintf "method not found: %s" other)

let read_line_timeout client timeout_seconds =
  let fd = Unix.descr_of_in_channel client.ic in
  match Unix.select [ fd ] [] [] timeout_seconds with
  | [], _, _ -> Error "timeout"
  | _ -> (
      try Ok (input_line client.ic)
      with End_of_file -> Error "mcp server closed stdout")

(* One request/response round; interleaved server requests and
   notifications are dispatched while waiting (rmcp_client shape).
   Timeout wording: "timed out awaiting {method} after {n}s"
   (connection_manager.rs / binding.rs request_timeout_error). *)
let request ?(timeout_seconds = 30.0) client method_ params =
  client.next_id <- client.next_id + 1;
  let id = client.next_id in
  send_json client (Mcp.mcp_request ~id ~method_ ~params);
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  let rec loop () =
    let remaining = deadline -. Unix.gettimeofday () in
    if remaining <= 0.0 then
      Error
        {
          code = -32001;
          message =
            Printf.sprintf "timed out awaiting %s after %gs" method_
              timeout_seconds;
          data = None;
        }
    else
      match read_line_timeout client remaining with
      | Error "timeout" -> loop ()
      | Error message -> Error { code = -32603; message; data = None }
      | Ok line -> (
          match J.parse line with
          | Error _ -> loop () (* drop undecodable, log upstream *)
          | Ok json -> (
              match
                ( J.find "id" json,
                  J.string_field "method" json,
                  J.find "result" json,
                  J.find "error" json )
              with
              | Some (J.Number n), None, Some result, _
                when int_of_string_opt n = Some id ->
                  Ok result
              | Some (J.Number n), None, _, Some err
                when int_of_string_opt n = Some id ->
                  Error
                    {
                      code =
                        (match J.find "code" err with
                        | Some (J.Number c) ->
                            Option.value (int_of_string_opt c) ~default:(-32603)
                        | _ -> -32603);
                      message =
                        Option.value (J.string_field "message" err)
                          ~default:"mcp error";
                      data = J.find "data" err;
                    }
              | Some req_id, Some server_method, _, _ ->
                  handle_server_request client req_id server_method
                    (J.find "params" json);
                  loop ()
              | None, Some notif, _, _ ->
                  client.handlers.on_notification notif
                    (J.find "params" json);
                  loop ()
              | _ -> loop ()))
  in
  loop ()

let notify client method_ params =
  send_json client (Mcp.mcp_notification ~method_ ~params)

(* Client capabilities: elicitation form+url, roots, sampling
   (client_capabilities.rs surface; privileged extensions omitted). *)
let client_capabilities =
  J.Object
    [
      ( "elicitation",
        J.Object [ ("form", J.Object []); ("url", J.Object []) ] );
      ("roots", J.Object [ ("listChanged", J.Bool true) ]);
      ("sampling", J.Object []);
    ]

let initialize ?(client_name = "codex") ?(client_version = "0.0.0-p0")
    client =
  let params =
    J.Object
      [
        ("protocolVersion", J.String protocol_version);
        ("capabilities", client_capabilities);
        ( "clientInfo",
          J.Object
            [
              ("name", J.String client_name);
              ("version", J.String client_version);
            ] );
      ]
  in
  match request client "initialize" params with
  | Error _ as e -> e
  | Ok result ->
      client.server_info <- J.find "serverInfo" result;
      client.server_capabilities <- J.find "capabilities" result;
      client.negotiated_protocol <- J.string_field "protocolVersion" result;
      notify client "notifications/initialized" (J.Object []);
      Ok result

(* Spawn stdio server: command + args + env overrides + cwd
   (McpServerTransportConfig::Stdio).  stderr inherited. *)
let spawn_stdio ~name ~command ~args ~env ~cwd ~handlers =
  let in_read, in_write = Unix.pipe () in
  let out_read, out_write = Unix.pipe () in
  List.iter Unix.set_close_on_exec [ in_read; in_write; out_read; out_write ];
  let saved_cwd = Sys.getcwd () in
  (match cwd with Some dir -> Sys.chdir dir | None -> ());
  let pid =
    try
      Unix.create_process_env command (Array.of_list (command :: args))
        (Array.of_list env) in_read out_write Unix.stderr
    with exn ->
      Sys.chdir saved_cwd;
      raise exn
  in
  Sys.chdir saved_cwd;
  Unix.close in_read;
  Unix.close out_write;
  {
    name;
    pid;
    ic = Unix.in_channel_of_descr out_read;
    oc = Unix.out_channel_of_descr in_write;
    next_id = 0;
    server_info = None;
    server_capabilities = None;
    negotiated_protocol = None;
    handlers;
    closed = false;
  }

let close client =
  if not client.closed then begin
    client.closed <- true;
    (try close_out client.oc with _ -> ());
    (try close_in client.ic with _ -> ());
    (try ignore (Unix.waitpid [] client.pid) with _ -> ())
  end

(* collect_paginated (pagination.rs), wording verbatim. *)
let collect_paginated client method_ items_key =
  let rec go cursor seen pages acc =
    if pages >= max_catalog_pages then
      Error
        {
          code = -32603;
          message =
            Printf.sprintf
              "%s exceeded the pagination limit of %d pages" method_
              max_catalog_pages;
          data = None;
        }
    else
      let params =
        match cursor with
        | None -> J.Object []
        | Some c -> J.Object [ ("cursor", J.String c) ]
      in
      match request client method_ params with
      | Error _ as e -> e
      | Ok result ->
          let items =
            match J.find items_key result with
            | Some (J.Array xs) -> xs
            | _ -> []
          in
          if List.length acc + List.length items > max_catalog_items then
            Error
              {
                code = -32603;
                message =
                  Printf.sprintf
                    "%s exceeded the catalog limit of %d items" method_
                    max_catalog_items;
                data = None;
              }
          else
            let acc = acc @ items in
            (match J.string_field "nextCursor" result with
            | None -> Ok acc
            | Some next ->
                if String.length next > max_cursor_bytes then
                  Error
                    {
                      code = -32603;
                      message =
                        Printf.sprintf
                          "%s returned a pagination cursor exceeding %d \
                           bytes"
                          method_ max_cursor_bytes;
                      data = None;
                    }
                else if List.mem next seen then
                  Error
                    {
                      code = -32603;
                      message =
                        Printf.sprintf
                          "%s returned a repeated pagination cursor"
                          method_;
                      data = None;
                    }
                else go (Some next) (next :: seen) (pages + 1) acc)
  in
  go None [] 0 []

let list_tools client =
  match collect_paginated client "tools/list" "tools" with
  | Error _ as e -> e
  | Ok items -> Ok (List.filter_map Mcp.mcp_tool_of_json items)

let call_tool ?timeout_seconds client ~name ~arguments ~meta =
  match
    request ?timeout_seconds client "tools/call"
      (Mcp.tools_call_params ~name ~arguments ~meta)
  with
  | Error _ as e -> e
  | Ok result -> Ok (Mcp.tool_call_result_of_json result)

let list_resources client = collect_paginated client "resources/list" "resources"
let list_resource_templates client =
  collect_paginated client "resources/templates/list" "resourceTemplates"
let list_prompts client = collect_paginated client "prompts/list" "prompts"

let read_resource client ~uri =
  request client "resources/read" (Mcp.resources_read_params ~uri)

let get_prompt client ~name ~arguments =
  let fields = [ ("name", J.String name) ] in
  let fields =
    match arguments with
    | Some a -> fields @ [ ("arguments", a) ]
    | None -> fields
  in
  request client "prompts/get" (J.Object fields)

let ping client = request client "ping" (J.Object [])

let cancel client ~request_id ~reason =
  let fields = [ ("requestId", J.int request_id) ] in
  let fields =
    match reason with
    | Some r -> fields @ [ ("reason", J.String r) ]
    | None -> fields
  in
  notify client "notifications/cancelled" (J.Object fields)

(* ---------- tool approval (mcp/mod.rs + mcp_types.rs) ---------- *)

(* mcp_permission_prompt_is_auto_approved, logic verbatim:
   Approve mode always; else only AskForApproval::Never with full
   access (disabled/external profile or full-disk-write sandbox). *)
let permission_prompt_is_auto_approved ~approval_policy ~full_access
    ~tool_approval_mode =
  if tool_approval_mode = Some Mcp.Approve then true
  else if approval_policy <> "never" then false
  else full_access

let tool_read_only (tool : Mcp.mcp_tool) =
  match tool.Mcp.annotations with
  | Some annotations -> J.bool_field "readOnlyHint" annotations = Some true
  | None -> false

(* Whether a call must surface an approval prompt under the mode.
   Prompt: always. Approve: never. Writes: non-read-only only.
   Auto: non-read-only only (annotation-driven default).
   Auto approval decision table in codex_appserver_permissions_history_account_semantics Mcp_runtime;
   verify against binding.rs in integration pass. *)
let needs_approval mode (tool : Mcp.mcp_tool) =
  match mode with
  | Mcp.Prompt -> true
  | Mcp.Approve -> false
  | Mcp.Writes | Mcp.Auto -> not (tool_read_only tool)

(* Registry of configured servers for app-server mcp methods
   (connection_manager.rs surface, in-memory). *)
type registry = {
  configs : (string * Mcp.mcp_server_config) list;
  clients : (string, client) Hashtbl.t;
  mutable tools_cache : (string, Mcp.mcp_tool list) Hashtbl.t;
}

let create_registry configs =
  {
    configs;
    clients = Hashtbl.create 4;
    tools_cache = Hashtbl.create 4;
  }

(* Depth pass: populate the registry from decoded config
   [mcp_servers] inputs (codex_mcp.mcp_server_input, mirroring the
   config track's record).  Returns the registry plus per-entry
   validation errors (see Codex_mcp.configs_of_inputs).  Disabled
   servers stay registered (status lists them notStarted) but are
   never connected, matching connection_manager.rs enabled
   filtering. *)
let registry_of_inputs inputs =
  let configs, errors = Mcp.configs_of_inputs inputs in
  (create_registry configs, errors)

let registry_names registry = List.map fst registry.configs

(* Environment for a stdio child: inherited environment, then
   env_vars pass-through (already inherited), then explicit env
   overrides win (rmcp_client.rs stdio spawn). *)
let child_env overrides =
  let inherited =
    Array.to_list (Unix.environment ())
    |> List.filter_map (fun entry ->
           match String.index_opt entry '=' with
           | Some i ->
               Some
                 ( String.sub entry 0 i,
                   String.sub entry (i + 1)
                     (String.length entry - i - 1) )
           | None -> None)
  in
  let merged =
    List.fold_left
      (fun acc (key, value) -> (key, value) :: List.remove_assoc key acc)
      inherited overrides
  in
  List.map (fun (key, value) -> key ^ "=" ^ value) merged

(* Connect one registered server (stdio only; streamable HTTP is
   the deep-round surface above).  On success the client is stored
   and its tool catalog cached (enabled_tools/disabled_tools
   filtered), so mcpServerStatus/list and mcpServer/tool/call go
   live.  Startup timeout from config bounds initialize. *)
let connect_server ?(handlers = default_handlers) registry name =
  match List.assoc_opt name registry.configs with
  | None -> Error (Printf.sprintf "mcp server `%s` is not configured" name)
  | Some config when not config.Mcp.enabled ->
      Error (Printf.sprintf "mcp server `%s` is disabled" name)
  | Some config -> (
      match config.Mcp.transport with
      | Mcp.Streamable_http _ ->
          Error
            (Printf.sprintf
               "mcp server `%s`: streamable HTTP transport is not \
                implemented yet"
               name)
      | Mcp.Stdio { command; args; env; env_vars = _; cwd } -> (
          try
            let client =
              spawn_stdio ~name ~command ~args
                ~env:(child_env (Option.value env ~default:[]))
                ~cwd ~handlers
            in
            let timeout =
              Option.value config.Mcp.startup_timeout_sec ~default:30.0
            in
            let init =
              let params =
                J.Object
                  [
                    ("protocolVersion", J.String protocol_version);
                    ("capabilities", client_capabilities);
                    ( "clientInfo",
                      J.Object
                        [
                          ("name", J.String "codex");
                          ("version", J.String "0.0.0-p0");
                        ] );
                  ]
              in
              match
                request ~timeout_seconds:timeout client "initialize"
                  params
              with
              | Error _ as e -> e
              | Ok result ->
                  client.server_info <- J.find "serverInfo" result;
                  client.server_capabilities <-
                    J.find "capabilities" result;
                  client.negotiated_protocol <-
                    J.string_field "protocolVersion" result;
                  notify client "notifications/initialized" (J.Object []);
                  Ok result
            in
            match init with
            | Error e ->
                close client;
                Error
                  (Printf.sprintf "mcp server `%s`: %s" name
                     (error_string e))
            | Ok _ ->
                Hashtbl.replace registry.clients name client;
                (match list_tools client with
                | Ok tools ->
                    Hashtbl.replace registry.tools_cache name
                      (List.filter
                         (fun (tool : Mcp.mcp_tool) ->
                           Mcp.tool_is_enabled config tool.Mcp.name)
                         tools)
                | Error _ -> ());
                Ok client
          with exn ->
            Error
              (Printf.sprintf "mcp server `%s`: %s" name
                 (Printexc.to_string exn))))

(* Connect every enabled stdio server; failures are collected,
   not fatal, unless the server is [required] -- required
   failures are returned separately for the integrator to treat
   as fatal (connection_manager.rs required-server semantics). *)
let connect_all ?handlers registry =
  List.fold_left
    (fun (connected, failures, required_failures) (name, (config : Mcp.mcp_server_config)) ->
      if not config.Mcp.enabled then
        (connected, failures, required_failures)
      else
        match connect_server ?handlers registry name with
        | Ok _ -> (name :: connected, failures, required_failures)
        | Error message ->
            if config.Mcp.required then
              (connected, failures, message :: required_failures)
            else (connected, message :: failures, required_failures))
    ([], [], []) registry.configs
  |> fun (connected, failures, required_failures) ->
  (List.rev connected, List.rev failures, List.rev required_failures)

let close_all registry =
  Hashtbl.iter (fun _ client -> close client) registry.clients;
  Hashtbl.clear registry.clients

(* connectorId filter (mcp_processor.rs): keep only tools whose
   _meta carries the connector under connector_id or connectorId;
   an unknown connector empties the map, the row stays. *)
let tool_matches_connector connector_id (t : Mcp.mcp_tool) =
  match connector_id with
  | None -> true
  | Some connector_id -> (
      match t.Mcp.meta with
      | None -> false
      | Some meta ->
          J.string_field "connector_id" meta = Some connector_id
          || J.string_field "connectorId" meta = Some connector_id)

let http_origin_of_url url =
  match String.index_opt url '/' with
  | None -> url
  | Some first -> (
      let rest_start = first + 2 in
      if rest_start > String.length url then url
      else
        match String.index_from_opt url rest_start '/' with
        | Some slash -> String.sub url 0 slash
        | None -> url)

let status_json ?connector_id registry
    (name, (config : Mcp.mcp_server_config)) =
  let client = Hashtbl.find_opt registry.clients name in
  let tools =
    match Hashtbl.find_opt registry.tools_cache name with
    | Some tools ->
        J.Object
          (List.map
             (fun (t : Mcp.mcp_tool) ->
               ( t.Mcp.name,
                 J.Object
                   [
                     ("name", J.String t.Mcp.name);
                     ( "description",
                       J.opt_string t.Mcp.description );
                     ("inputSchema", t.Mcp.input_schema);
                   ] ))
             (List.filter (tool_matches_connector connector_id) tools))
    | None -> J.Object []
  in
  let http_url, http_origin, auth_status =
    match config.Mcp.transport with
    | Mcp.Streamable_http { url; http_headers; _ } ->
        let has_authorization =
          match http_headers with
          | Some headers ->
              List.exists
                (fun (header, _) ->
                  String.lowercase_ascii header = "authorization")
                headers
          | None -> false
        in
        ( J.String url,
          J.String (http_origin_of_url url),
          if has_authorization then "bearerToken" else "unsupported" )
    | Mcp.Stdio _ -> (J.Null, J.Null, "unsupported")
  in
  J.Object
    [
      ("name", J.String name);
      ("environmentId", J.String config.Mcp.environment_id);
      ( "runtimeStatus",
        (* McpServerConnectionStatus camelCase (v2/mcp.rs);
           disabled servers report Disabled, not NotStarted
           (connection_manager/status.rs) *)
        J.String
          (if not config.Mcp.enabled then "disabled"
           else if client = None then "notStarted"
           else "connected") );
      ("pluginId", J.Null);
      ("httpOrigin", http_origin);
      ("httpUrl", http_url);
      ( "serverInfo",
        match client with
        | Some c -> Option.value c.server_info ~default:J.Null
        | None -> J.Null );
      ( "serverCapabilities",
        match client with
        | Some c -> Option.value c.server_capabilities ~default:J.Null
        | None -> J.Null );
      ("toolListMeta", J.Null);
      ("tools", tools);
      ("toolsError", J.Null);
      ("resources", J.Array []);
      ("resourceTemplates", J.Array []);
      ("authStatus", J.String auth_status);
    ]
