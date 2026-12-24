(* Completeness deepening round 7 (2026-12-24, tools line):
   semantic 1:1 bodies for the remaining registry-only
   codex-mcp client/catalog occurrences: rmcp_client.rs 15 +
   managed_client.rs 2, resource_client.rs 4,
   tool_catalog_cache.rs 3, connection_manager_tests.rs
   fixtures 8, connection_manager has_servers 1,
   tool_catalog tool_is_model_visible 1, resources.rs 4,
   runtime.rs resource_cache_key / prepare_call 2 (upstream
   codex 52baeae).  Root-owned async/host effects (client
   futures, pagination, credential resolution, cache clocks,
   in-process transports) are parameters; decision sequence
   and error wording are upstream-verbatim.  Credential values
   are opaque labels, never read.  ococ overlap: registered
   only, no replacement. *)

module Json = Codex_json
module C = Codex_mcp_connection_set_semantics
module S = Codex_mcp_config_server_semantics

type server_key = C.server_key

let codex_apps_mcp_server_name = S.codex_apps_mcp_server_name
let default_startup_timeout_secs = 30.0
let default_tool_timeout_secs = 300.0
let codex_apps_reconnect_initial_backoff_secs = 1.0
let codex_apps_reconnect_max_backoff_secs = 30.0
let max_plugin_provenance_bytes = 1_024
let max_mcp_catalog_items = 2_048
let tool_catalog_cache_ttl_secs = 30.0 *. 60.0

let contains_sub = S.contains_sub

(* ============ tools ============ *)

type tool_info = {
  server_key : server_key;
  tool_name : string;
  mutable callable_name : string;
  mutable callable_namespace : string;
  namespace_description : string option;
  mutable description : string option;
  mutable meta : (string * Json.t) list option;
  mutable annotations : string option;
  connector_id : string option;
  connector_name : string option;
  mutable plugin_display_names : string list;
  supports_parallel_tool_calls : bool;
  server_origin : string option;
  unavailable_error : string;
}

let make_tool_info server_key tool_name =
  {
    server_key;
    tool_name;
    callable_name = tool_name;
    callable_namespace = server_key.C.name;
    namespace_description = None;
    description = None;
    meta = None;
    annotations = None;
    connector_id = None;
    connector_name = None;
    plugin_display_names = [];
    supports_parallel_tool_calls = false;
    server_origin = None;
    unavailable_error = "";
  }

(* tool_catalog.rs tool_is_model_visible *)
let tool_is_model_visible tool =
  let visibility =
    match tool.meta with
    | None -> None
    | Some meta -> (
        match List.assoc_opt "ui" meta with
        | Some (Json.Object ui) -> (
            match List.assoc_opt "visibility" ui with
            | Some (Json.Array targets) -> Some targets
            | _ -> None)
        | _ -> None)
  in
  match visibility with
  | None -> true
  | Some targets ->
      List.exists
        (function Json.String "model" -> true | _ -> false)
        targets

(* add_plugin_provenance_to_tool (rmcp_client.rs supporting) *)
let add_plugin_provenance_to_tool tool plugin_names =
  tool.plugin_display_names <- plugin_names;
  if plugin_names <> [] then begin
    let plural = if List.length plugin_names = 1 then "" else "s" in
    let note = ref (Printf.sprintf "This tool is part of plugin%s " plural) in
    let shown = ref 0 in
    let total = List.length plugin_names in
    List.iteri
      (fun index name ->
        if !shown = index then begin
          let separator = if index = 0 then "" else ", " in
          let remaining = total - index - 1 in
          let ending =
            if remaining = 0 then "."
            else Printf.sprintf ", and %d more." remaining
          in
          (* Reserve the suffix and keep whole names. *)
          if
            String.length !note + String.length separator + String.length name
            + 2 + String.length ending
            <= max_plugin_provenance_bytes
          then begin
            note := !note ^ separator ^ "`" ^ name ^ "`";
            incr shown
          end
        end)
      plugin_names;
    let note =
      if !shown = 0 then
        Printf.sprintf "This tool is part of %d plugin%s." total plural
      else if !shown < total then
        !note ^ Printf.sprintf ", and %d more." (total - !shown)
      else !note ^ "."
    in
    let description =
      match tool.description with
      | Some description -> S.trim_ascii description
      | None -> ""
    in
    let annotated =
      if description = "" then note
      else
        let last = description.[String.length description - 1] in
        if last = '.' || last = '!' || last = '?' then
          description ^ " " ^ note
        else description ^ ". " ^ note
    in
    tool.description <- Some annotated
  end

(* prepare_codex_apps_tools_for_model *)
let prepare_codex_apps_tools_for_model ~prepare_file_params tools context =
  let tools =
    List.filter
      (fun tool -> S.allows_connector_id context tool.connector_id)
      tools
  in
  List.iter
    (fun tool ->
      prepare_file_params tool;
      let plugin_names =
        match tool.connector_id with
        | Some connector_id ->
            S.plugin_display_names_for_connector_id context connector_id
        | None -> S.plugin_display_names_for_server context tool.server_key
      in
      add_plugin_provenance_to_tool tool plugin_names)
    tools;
  tools

(* prepare_regular_mcp_tools_for_model *)
let prepare_regular_mcp_tools_for_model tools context =
  List.iter
    (fun tool ->
      let plugin_names =
        S.plugin_display_names_for_server context tool.server_key
      in
      add_plugin_provenance_to_tool tool plugin_names)
    tools;
  tools

(* discovery_tags *)
let discovery_tags default_mode (server : S.server_config) =
  let enabled =
    match default_mode with
    | S.V20260728 -> "true"
    | S.Legacy | S.Discover_local_stdio -> "false"
  in
  let transport =
    match server.transport with
    | S.Streamable_http _ -> "http"
    | S.Stdio _ -> "stdio"
  in
  [ ("protocol_flag_enabled", enabled); ("transport", transport) ]

(* list_tools_for_client_uncached: pagination, the two list
   transports and duration emission are host effects; the
   codex_apps model-metadata injection, first-page meta capture
   and trigger tagging are upstream. *)
let list_tools_for_client_uncached ~collect_paginated ~list_apps_tools
    ~list_regular_tools ~emit_duration ~now_ms server_name model
    codex_apps_refresh_trigger timeout catalog_item_limit =
  let is_codex_apps = server_name = codex_apps_mcp_server_name in
  let meta = ref None in
  let fetch_start = now_ms () in
  let fetch params =
    let first_page =
      match params with
      | None -> true
      | Some (_, cursor) -> Option.is_none cursor
    in
    let result =
      if is_codex_apps then begin
        let params =
          match model with
          | None -> params
          | Some model ->
              let meta_fields, cursor =
                match params with
                | Some (meta_fields, cursor) -> (meta_fields, cursor)
                | None -> ([], None)
              in
              let turn_metadata =
                Json.Object [ ("model", Json.String model) ]
              in
              Some
                ( ("x-codex-turn-metadata", turn_metadata)
                  :: List.remove_assoc "x-codex-turn-metadata" meta_fields,
                  cursor )
        in
        list_apps_tools params timeout
      end
      else list_regular_tools params timeout
    in
    match result with
    | Error error -> Error error
    | Ok (tools, next_cursor, response_meta) ->
        if first_page then meta := response_meta;
        Ok (tools, next_cursor)
  in
  match
    collect_paginated "tools/list" timeout catalog_item_limit fetch
  with
  | Error error -> Error error
  | Ok tools ->
      if is_codex_apps then
        emit_duration "codex.mcp.tools.fetch_uncached.duration_ms"
          (now_ms () - fetch_start)
          [ ("trigger", codex_apps_refresh_trigger) ]
      else
        emit_duration "codex.mcp.tools.fetch_uncached.duration_ms"
          (now_ms () - fetch_start) [];
      Ok (tools, !meta)

(* ============ startup outcome / reconnect ============ *)

type startup_error =
  | Startup_cancelled
  | Startup_failed of {
      error : string;
      http_status : int option;
      retryable_since_ms : int option;
      is_authentication_required : bool;
      is_ema_authentication_required : bool;
      shutdown : (unit -> (unit, string) result) option;
    }

let startup_error_display = function
  | Startup_cancelled -> "MCP startup cancelled"
  | Startup_failed { error; _ } -> "MCP startup failed: " ^ error

(* StartupOutcomeError::wait_for_shutdown *)
let wait_for_shutdown ~warn error =
  match error with
  | Startup_failed { shutdown = Some shutdown; _ } -> (
      match shutdown () with
      | Ok () -> ()
      | Error error ->
          warn
            (Printf.sprintf
               "failed to stop MCP server after startup failed: %s" error))
  | _ -> ()

type startup_status =
  | Status_starting
  | Status_ready
  | Status_failed
  | Status_cancelled

type startup_measurement = { duration_ms : int; succeeded : bool }

(* StartupMeasurement::duration_ms_for *)
let duration_ms_for measurement status =
  (* Apps recovery or a legacy fallback may have supplied a
     working client after the attempt we timed failed. *)
  match status with
  | Status_ready ->
      if measurement.succeeded then Some measurement.duration_ms else None
  | Status_failed ->
      if not measurement.succeeded then Some measurement.duration_ms else None
  | Status_starting | Status_cancelled -> None

(* reconnect_backoff *)
let reconnect_backoff consecutive_failures =
  let exponent = min 5 (max 0 (consecutive_failures - 1)) in
  min codex_apps_reconnect_max_backoff_secs
    (codex_apps_reconnect_initial_backoff_secs
    *. float_of_int (1 lsl exponent))

type 'client reconnect_state = {
  mutable current_client : 'client option;
  mutable last_error : startup_error option;
  mutable reconnect_in_flight : bool;
  mutable consecutive_failures : int;
  mutable retry_not_before_ms : int option;
}

let empty_reconnect_state () =
  {
    current_client = None;
    last_error = None;
    reconnect_in_flight = false;
    consecutive_failures = 0;
    retry_not_before_ms = None;
  }

(* CodexAppsStartupReconnect::reconnect_in_background: the factory
   future, spawn and ready-event send are host effects; the
   in-flight/current/backoff gating and state transitions are
   upstream.  Returns the shared attempt outcome when one is
   running or started. *)
let reconnect_in_background ~factory ~spawn ~now_ms ~send_ready state =
  if state.reconnect_in_flight then Some `In_flight
  else if
    Option.is_some state.current_client
    || (match state.retry_not_before_ms with
        | Some retry_not_before -> now_ms () < retry_not_before
        | None -> false)
  then None
  else begin
    state.reconnect_in_flight <- true;
    let attempt () =
      let started_at = now_ms () in
      let result = factory () in
      let duration_ms = now_ms () - started_at in
      state.reconnect_in_flight <- false;
      let recovered =
        match result with
        | Ok client ->
            state.current_client <- Some client;
            state.last_error <- None;
            state.consecutive_failures <- 0;
            state.retry_not_before_ms <- None;
            true
        | Error error ->
            state.last_error <- Some error;
            state.consecutive_failures <- state.consecutive_failures + 1;
            let retry_after = reconnect_backoff state.consecutive_failures in
            state.retry_not_before_ms <-
              Some (now_ms () + int_of_float (retry_after *. 1000.0));
            false
      in
      if recovered then send_ready duration_ms;
      result
    in
    (* Keep recovery running if the waiting invocation is cancelled. *)
    spawn attempt;
    Some `Started
  end

(* ============ tool catalog cache context ============ *)

type catalog_snapshot = {
  snapshot_tools : tool_info list;
  snapshot_meta : Json.t option;
  published_at_ms : int;
  tool_list_revision_current : int option;
}

type catalog_cache_state = {
  mutable snapshot : catalog_snapshot option;
  mutable last_catalog_generation : int;
  mutable last_modern_discovery_generation : int;
  mutable disabled_by_server : bool;
}

type catalog_cache_context = {
  track_tool_list_changes : bool;
  before_stdio_discovery : bool;
  cache_state : catalog_cache_state;
}

(* McpToolCatalogCacheContext::accepts_snapshot *)
let accepts_snapshot context state snapshot =
  if
    context.before_stdio_discovery
    && state.last_modern_discovery_generation > state.last_catalog_generation
  then false
  else
    (* Enabling refresh must not reuse a catalog published without
       notification tracking. *)
    match snapshot.tool_list_revision_current with
    | None -> not context.track_tool_list_changes
    | Some current -> current = 0

(* McpToolCatalogCacheContext::current_catalog_or (supporting) *)
let current_catalog_or ~now_ms context fallback =
  let state = context.cache_state in
  if
    state.disabled_by_server
    || (match state.snapshot with
        | Some snapshot -> not (accepts_snapshot context state snapshot)
        | None -> false)
  then None
  else
    match state.snapshot with
    | Some snapshot
      when float_of_int (now_ms () - snapshot.published_at_ms) /. 1000.0
           <= tool_catalog_cache_ttl_secs ->
        Some (snapshot.snapshot_tools, snapshot.snapshot_meta)
    | _ -> fallback

(* McpToolCatalogCacheContext::current_tools_or *)
let current_tools_or ~now_ms context fallback =
  match
    current_catalog_or ~now_ms context
      (Option.map (fun tools -> (tools, None)) fallback)
  with
  | Some (tools, _) -> Some tools
  | None -> None

(* McpToolCatalogCacheContext::current_tools *)
let current_tools ~now_ms context = current_tools_or ~now_ms context None

(* McpToolCatalogCacheContext::record_modern_stdio_discovery *)
let record_modern_stdio_discovery context ticket_generation =
  let state = context.cache_state in
  if
    ticket_generation
    > max state.last_catalog_generation state.last_modern_discovery_generation
  then begin
    state.last_modern_discovery_generation <- ticket_generation;
    (* optional_startup_deadline cleared upstream *)
    ()
  end

let catalog_cache_has_tools ~now_ms context =
  let state = context.cache_state in
  match state.snapshot with
  | Some snapshot ->
      (not state.disabled_by_server)
      && accepts_snapshot context state snapshot
      && snapshot.snapshot_tools <> []
      && float_of_int (now_ms () - snapshot.published_at_ms) /. 1000.0
         <= tool_catalog_cache_ttl_secs
  | None -> false

(* ============ managed / async managed client ============ *)

type connection_sharing =
  | Sharing_private
  | Sharing_negotiated
  | Sharing_owned of int
  | Sharing_shared of { lease_id : int; lease_cancelled : bool ref }

type managed_client = {
  client_id : int;
  sharing : connection_sharing;
  server_info : string;
  catalog_revision : int;
  catalog_tools : tool_info list;
  catalog_meta : Json.t option;
  mutable tool_timeout_secs : float option;
  server_instructions : string option;
  supports_sandbox_state_meta : bool;
  supports_network_policy_meta : bool;
  (* published apps catalog snapshot, when a cache context exists *)
  apps_published_catalog : (tool_info list * Json.t option) option;
  has_apps_cache_context : bool;
}

(* ManagedClient::with_active_shared_lease: biased select, the
   lease cancellation wins over the operation. *)
let with_active_shared_lease client operation =
  match client.sharing with
  | Sharing_shared { lease_cancelled; _ } ->
      if !lease_cancelled then
        Error "MCP connection lease has been released"
      else Ok (operation ())
  | Sharing_private | Sharing_negotiated | Sharing_owned _ ->
      Ok (operation ())

(* ManagedClient::listed_catalog *)
let managed_listed_catalog ~emit_duration ~now_ms client =
  let total_start = now_ms () in
  if client.catalog_revision = 0 && client.has_apps_cache_context then begin
    emit_duration "codex.mcp.tools.list.duration_ms"
      (now_ms () - total_start)
      [
        ( "cache",
          if Option.is_some client.apps_published_catalog then "hit"
          else "miss" );
      ];
    match client.apps_published_catalog with
    | Some (tools, meta) -> (tools, meta)
    | None -> (client.catalog_tools, client.catalog_meta)
  end
  else (client.catalog_tools, client.catalog_meta)

type async_managed_client = {
  mutable client_future : unit -> (managed_client, startup_error) result;
  mutable client_peek : (managed_client, startup_error) result option;
  reconnect : managed_client reconnect_state option;
  is_codex_apps_mcp_server : bool;
  cached_server_info : string option;
  has_apps_tools_cache : bool;
  apps_has_current_tools : unit -> bool;
  tool_catalog_cache_context : catalog_cache_context option;
  startup_complete : bool ref;
}

(* AsyncManagedClient::ready_client *)
let ready_client client =
  let from_reconnect =
    match client.reconnect with
    | Some state -> state.current_client
    | None -> None
  in
  match from_reconnect with
  | Some _ as ready -> ready
  | None -> (
      match client.client_peek with
      | Some (Ok managed) -> Some managed
      | _ -> None)

(* AsyncManagedClient::ready_transport *)
let ready_transport client =
  Option.map (fun managed -> managed.client_id) (ready_client client)

let async_client_result client =
  match client.reconnect with
  | Some { current_client = Some managed; _ } -> Ok managed
  | _ -> client.client_future ()

(* AsyncManagedClient::wait_for_failed_predecessor *)
let wait_for_failed_predecessor ~warn client previous =
  match previous.client_peek with
  | Some
      (Error
         (Startup_failed { shutdown = Some shutdown; _ } as error)) ->
      let original = client.client_future in
      client.client_future <-
        (fun () ->
          match shutdown () with
          | Error stop_error ->
              warn
                (Printf.sprintf
                   "cannot restart MCP server after failed cleanup: %s"
                   stop_error);
              client.startup_complete := true;
              Error error
          | Ok () -> original ())
  | _ -> ()

(* AsyncManagedClient::reconnect_failed_startup *)
let reconnect_failed_startup ~reconnect_in_background client =
  match client.reconnect with
  | None -> ()
  | Some _ ->
      if not !(client.startup_complete) then ()
      else
        (match async_client_result client with
         | Error (Startup_failed _) -> reconnect_in_background ()
         | _ -> ())

(* AsyncManagedClient::has_cached_tools *)
let has_cached_tools ~now_ms client =
  (client.has_apps_tools_cache && client.apps_has_current_tools ())
  || (match client.tool_catalog_cache_context with
      | Some context -> catalog_cache_has_tools ~now_ms context
      | None -> false)

(* AsyncManagedClient::cached_tools_or: the apps startup snapshot
   race (load vs client completion vs cancellation) is the host
   effect; fallback goes to the catalog cache. *)
let cached_tools_or ~now_ms ~apps_startup_snapshot client fallback =
  match apps_startup_snapshot client with
  | Some tools -> Some tools
  | None -> (
      match client.tool_catalog_cache_context with
      | Some context -> current_tools_or ~now_ms context fallback
      | None -> None)

let cached_catalog ~now_ms ~apps_startup_catalog client =
  match apps_startup_catalog client with
  | Some _ as catalog -> catalog
  | None -> (
      match client.tool_catalog_cache_context with
      | Some context -> current_catalog_or ~now_ms context None
      | None -> None)

(* AsyncManagedClient::listed_catalog *)
let async_listed_catalog ~now_ms ~apps_startup_catalog ~emit_duration client =
  if not !(client.startup_complete) then
    match cached_catalog ~now_ms ~apps_startup_catalog client with
    | Some catalog -> Ok catalog
    | None -> (
        match async_client_result client with
        | Ok managed ->
            Ok (managed_listed_catalog ~emit_duration ~now_ms managed)
        | Error error ->
            if client.is_codex_apps_mcp_server then
              match cached_catalog ~now_ms ~apps_startup_catalog client with
              | Some catalog -> Ok catalog
              | None -> Error error
            else Error error)
  else
    match async_client_result client with
    | Ok managed -> Ok (managed_listed_catalog ~emit_duration ~now_ms managed)
    | Error error ->
        if client.is_codex_apps_mcp_server then
          match cached_catalog ~now_ms ~apps_startup_catalog client with
          | Some catalog -> Ok catalog
          | None -> Error error
        else Error error

(* ============ make_rmcp_client ============ *)

(* resolve_bearer_token: env read is the host effect; the value is
   an opaque label. *)
let resolve_bearer_token ~env_var server_name bearer_token_env_var
    credential_policy =
  match bearer_token_env_var with
  | None -> Ok None
  | Some env_name ->
      if credential_policy = S.Executor_only then
        Error
          (Printf.sprintf
             "MCP server '%s' requires executor-side environment credential \
              resolution; update the executor to a version that supports it \
              (host fallback is disabled)"
             server_name)
      else
        (match env_var env_name with
         | Ok value ->
             if value = "" then
               Error
                 (Printf.sprintf
                    "Environment variable %s for MCP server '%s' is empty"
                    env_name server_name)
             else Ok (Some value)
         | Error `Not_present ->
             Error
               (Printf.sprintf
                  "Environment variable %s for MCP server '%s' is not set"
                  env_name server_name)
         | Error `Not_unicode ->
             Error
               (Printf.sprintf
                  "Environment variable %s for MCP server '%s' contains \
                   invalid Unicode"
                  env_name server_name))

type redirect_mode = Redirect_disabled | Redirect_agent_plugin | Redirect_legacy

(* make_rmcp_client: transport construction (parent socket, stdio
   launchers, HTTP clients, EMA connect, desktop socket) is the
   host effect family; every admission gate and its wording, in
   upstream order, is here. *)
let make_rmcp_client ~ema_connect ~parent_socket_client ~stdio_client
    ~http_client ~env_var ~executor_http_header_env_vars
    ~executor_resolves_bearer server_name (server : S.effective_server)
    ema_auth resolved_environment runtime_auth_provider_present
    resolved_environment_is_remote protocol_mode =
  let config = server.config in
  let startup_error message =
    Startup_failed
      {
        error = message;
        http_status = None;
        retryable_since_ms = None;
        is_authentication_required = false;
        is_ema_authentication_required = false;
        shutdown = None;
      }
  in
  let gate_error message = Error (startup_error message) in
  if server.credential_policy = S.Executor_only then begin
    let valid_transport =
      match config.transport with
      | S.Streamable_http
          {
            env_http_headers;
            http_headers_helper = None;
            http_headers_helper_env_vars = None;
            _;
          } ->
          (match env_http_headers with
           | None -> true
           | Some headers -> headers = [])
      | _ -> false
    in
    if S.is_local_environment config || not valid_transport then
      gate_error
        (Printf.sprintf
           "executor-discovered MCP server '%s' requires a remote HTTP \
            transport without host environment headers or helpers"
           server_name)
    else Ok ()
  end
  else Ok ()
  |> (function
       | Error _ as error -> error
       | Ok () ->
           let has_hook = Option.is_some server.request_hook in
           if
             has_hook
             && ((match config.transport with
                  | S.Streamable_http _ -> false
                  | S.Stdio _ -> true)
                || not (S.is_local_environment config)
                || resolved_environment_is_remote)
           then gate_error "MCP request preparation requires host-local HTTP"
           else Ok ())
  |> (function
       | Error _ as error -> error
       | Ok () ->
           let has_provider = Option.is_some server.request_auth_provider in
           if has_provider then begin
             let authorized_transport =
               match config.transport with
               | S.Streamable_http
                   {
                     bearer_token_env_var = None;
                     http_headers;
                     env_http_headers;
                     http_headers_helper = None;
                     _;
                   } ->
                   List.for_all
                     (fun headers ->
                       match headers with
                       | None -> true
                       | Some headers ->
                           not
                             (List.exists
                                (fun (name, _) ->
                                  S.eq_ignore_case name "authorization")
                                headers))
                     [ http_headers; env_http_headers ]
               | _ -> false
             in
             if
               (not authorized_transport)
               || not (S.is_local_environment config)
               || resolved_environment_is_remote
               || config.auth <> S.OAuth
               || Option.is_some config.oauth
               || not runtime_auth_provider_present
             then
               gate_error
                 (Printf.sprintf
                    "in-process authentication for MCP server `%s` requires \
                     host-local HTTP and no other credentials"
                    server_name)
             else Ok ()
           end
           else Ok ())
  |> (function
       | Error _ as error -> error
       | Ok () -> (
           if config.auth = S.Ema_auth then
             match ema_auth with
             | None ->
                 gate_error
                   "enterprise MCP requires a thread with an account owner"
             | Some (Error error) -> Error error
             | Some (Ok auth_label) ->
                 ema_connect auth_label server_name server protocol_mode
           else if
             config.auth = S.Chat_gpt
             && not (S.is_local_environment config)
             && not (S.has_explicit_http_authorization config)
           then
             gate_error
               (Printf.sprintf
                  "executor-owned MCP server `%s` cannot use hosted ChatGPT \
                   authentication; configure executor-owned credentials \
                   instead"
                  server_name)
           else
             match resolved_environment with
             | Error error -> gate_error error
             | Ok resolved_environment -> (
                 let is_local = S.is_local_environment config in
                 match config.transport with
                 | S.Stdio _ -> (
                     match server.parent_socket with
                     | Some socket -> (
                         match S.stdio_protocol_mode server protocol_mode with
                         | None ->
                             gate_error "invalid parent socket protocol mode"
                         | Some mode -> parent_socket_client socket mode)
                     | None ->
                         stdio_client ~is_local config.transport protocol_mode)
                 | S.Streamable_http { url; bearer_token_env_var; _ } -> (
                     let http = config.transport in
                     let desktop_id =
                       if S.starts_with url "codex-desktop://" then
                         Some
                           (String.sub url
                              (String.length "codex-desktop://")
                              (String.length url
                              - String.length "codex-desktop://"))
                       else None
                     in
                     match desktop_id with
                     | Some id ->
                         if
                           server_name <> "codex_app" || not is_local
                           || not (S.has_explicit_http_authorization config)
                         then
                           gate_error
                             "Desktop MCP requires a local, authenticated \
                              codex_app server"
                         else
                           http_client ~url:"http://127.0.0.1:0/mcp"
                             ~desktop_id:(Some id) ~bearer:None
                             ~redirect_mode:
                               (if
                                  Option.is_some server.request_auth_provider
                                  || Option.is_some server.request_hook
                                then Redirect_disabled
                                else if server.agent_plugin then
                                  Redirect_agent_plugin
                                else Redirect_legacy)
                             http
                     | None -> (
                         let executor_resolves =
                           executor_resolves_bearer
                           && Option.is_some bearer_token_env_var
                         in
                         let executor_resolves =
                           if executor_resolves then
                             match resolved_environment with
                             | None ->
                                 Error
                                   (startup_error
                                      (Printf.sprintf
                                         "non-local HTTP MCP server `%s` did \
                                          not resolve an execution \
                                          environment"
                                         server_name))
                             | Some environment ->
                                 Ok
                                   (executor_http_header_env_vars environment)
                           else Ok false
                         in
                         match executor_resolves with
                         | Error _ as error -> error
                         | Ok executor_resolves -> (
                             let bearer =
                               if
                                 executor_resolves
                                 && Option.is_some bearer_token_env_var
                               then Ok (Some `Provided_by_http_client)
                               else
                                 match
                                   resolve_bearer_token ~env_var server_name
                                     bearer_token_env_var
                                     server.credential_policy
                                 with
                                 | Ok (Some label) -> Ok (Some (`Resolved label))
                                 | Ok None -> Ok None
                                 | Error message -> gate_error message
                             in
                             match bearer with
                             | Error _ as error -> error
                             | Ok bearer ->
                                 http_client ~url ~desktop_id:None ~bearer
                                   ~redirect_mode:
                                     (if
                                        Option.is_some
                                          server.request_auth_provider
                                        || Option.is_some server.request_hook
                                      then Redirect_disabled
                                      else if server.agent_plugin then
                                        Redirect_agent_plugin
                                      else Redirect_legacy)
                                   http))))))

(* ============ connection set: resources ============ *)

type server_view = {
  view_connection_id : int;
  view_client : unit -> (managed_client, startup_error) result;
  view_tool_timeout_secs : float option;
  view_metadata_key : server_key;
  view_is_host_owned_apps : bool;
}

type connection_set = {
  mutable servers : (server_key * server_view) list;
  set_config : S.mcp_config option;
}

(* McpConnectionSet::has_servers *)
let has_servers set = set.servers <> []

let server_by_name set name =
  List.find_opt (fun (key, _) -> key.C.name = name) set.servers

type resource_server_cache_key = { connection_id : int; generation : int }

(* McpConnectionSet::resource_cache_key *)
let connection_set_resource_cache_key set server generation =
  Option.map
    (fun (_, view) ->
      { connection_id = view.view_connection_id; generation })
    (server_by_name set server)

(* McpConnectionSet::skips_resource_template_listing: hosted Apps
   always returns an empty list. *)
let skips_resource_template_listing set server =
  List.mem_assoc server set.servers
  &&
  match set.set_config with
  | None -> false
  | Some config -> (
      match S.catalog_server config server with
      | None -> false
      | Some registration ->
          S.source_is_host_owned_apps registration.reg_source server.C.name
            registration.reg_config)

(* McpConnectionSet::list_all_resources: per-server pagination and
   the join set are host effects; failed clients are skipped,
   list errors and task panics warn and drop that server. *)
let list_all_resources ~collect_paginated ~warn set include_server =
  List.filter_map
    (fun (server_name, view) ->
      if not (include_server server_name) then None
      else
        match view.view_client () with
        | Error _ -> None
        | Ok client -> (
            match
              collect_paginated "resources/list" view.view_tool_timeout_secs
                client
            with
            | Ok resources -> Some (server_name, resources)
            | Error `List_error error ->
                warn
                  (Printf.sprintf
                     "Failed to list resources for MCP server '%s': %s"
                     (C.display_key server_name) error);
                None
            | Error `Task_panic error ->
                warn
                  (Printf.sprintf
                     "Task panic when listing resources for MCP server: %s"
                     error);
                None))
    set.servers

(* McpConnectionSet::list_all_resource_templates *)
let list_all_resource_templates ~collect_paginated ~warn set include_server =
  List.filter_map
    (fun (server_name, view) ->
      if
        (not (include_server server_name))
        || skips_resource_template_listing set view.view_metadata_key
      then None
      else
        match view.view_client () with
        | Error _ -> None
        | Ok client -> (
            match
              collect_paginated "resources/templates/list"
                view.view_tool_timeout_secs client
            with
            | Ok templates -> Some (server_name, templates)
            | Error `List_error error ->
                warn
                  (Printf.sprintf
                     "Failed to list resource templates for MCP server \
                      '%s': %s"
                     (C.display_key server_name) error);
                None
            | Error `Task_panic error ->
                warn
                  (Printf.sprintf
                     "Task panic when listing resource templates for MCP \
                      server: %s"
                     error);
                None))
    set.servers

(* ============ runtime / resource client delegation ============ *)

type runtime_view = {
  resource_cache_generation : int ref;
  latest_connections : unit -> connection_set;
  runtime_config : S.mcp_config option;
  auth_cache_key_for_server_effect : string -> string;
  event_stream_opener_effect : unit -> (string, string) result;
  forward_event_server_removals_effect : string -> unit;
  prepare_call_for_tool_effect :
    S.mcp_config -> tool_info -> (string, string) result;
}

(* McpRuntime::resource_cache_key *)
let runtime_resource_cache_key runtime server =
  let generation = !(runtime.resource_cache_generation) in
  connection_set_resource_cache_key (runtime.latest_connections ()) server
    generation

(* McpRuntime::prepare_call *)
let runtime_prepare_call runtime advertised_tool =
  match runtime.runtime_config with
  | None -> Error advertised_tool.unavailable_error
  | Some config -> runtime.prepare_call_for_tool_effect config advertised_tool

type resource_client = { client_runtime : runtime_view }

(* McpResourceClient::auth_cache_key_for_server *)
let resource_client_auth_cache_key_for_server client server =
  client.client_runtime.auth_cache_key_for_server_effect server

(* McpResourceClient::has_server *)
let resource_client_has_server client server =
  Option.is_some
    (server_by_name (client.client_runtime.latest_connections ()) server)

(* McpResourceClient::event_stream_opener *)
let resource_client_event_stream_opener client =
  client.client_runtime.event_stream_opener_effect ()

(* McpResourceClient::forward_event_server_removals_to *)
let resource_client_forward_event_server_removals_to client cancellation =
  client.client_runtime.forward_event_server_removals_effect cancellation

(* ============ connection_manager_tests.rs fixtures ============ *)

type test_manager = {
  mutable test_servers : (server_key * server_view) list;
  prefix_mcp_tool_names : bool;
}

(* McpConnectionSet::insert_test_client (test fixture) *)
let insert_test_client manager name client =
  let key = C.unscoped name in
  let view =
    {
      view_connection_id = 0;
      view_client =
        (fun () ->
          match ready_client client with
          | Some managed -> Ok managed
          | None -> async_client_result client);
      view_tool_timeout_secs = None;
      view_metadata_key = key;
      view_is_host_owned_apps = false;
    }
  in
  manager.test_servers <-
    (key, view) :: List.remove_assoc key manager.test_servers

(* McpConnectionSet::capture_binding_with_metadata (test fixture) *)
let capture_binding_with_metadata ~capture_binding_for_model manager config
    plugins_available required_servers required_plugins =
  let binding, _metadata =
    capture_binding_for_model manager None config plugins_available
      required_servers required_plugins
  in
  binding

(* create_test_tool (test fixture) *)
let create_test_tool server_name tool_name =
  let tool = make_tool_info (C.unscoped server_name) tool_name in
  tool.description <- Some (Printf.sprintf "Test tool: %s" tool_name);
  tool

(* shared_apps_context (test fixture): expect on the manager
   context effect. *)
let shared_apps_context ~context manager codex_home key =
  match context manager codex_home key with
  | Some context -> context
  | None -> failwith "shared account context"

(* create_test_apps_client (test fixture): in-process transport
   construction is the host effect. *)
let create_test_apps_client ~new_in_process_client tool list_started
    release_list list_requests =
  new_in_process_client tool list_started release_list list_requests

let test_managed_client tools =
  {
    client_id = 0;
    sharing = Sharing_private;
    server_info = "Ready";
    catalog_revision = 0;
    catalog_tools = tools;
    catalog_meta = None;
    tool_timeout_secs = None;
    server_instructions = None;
    supports_sandbox_state_meta = false;
    supports_network_policy_meta = false;
    apps_published_catalog = None;
    has_apps_cache_context = false;
  }

(* create_ready_async_managed_client (test fixture) *)
let create_ready_async_managed_client tools =
  let managed = test_managed_client tools in
  {
    client_future = (fun () -> Ok managed);
    client_peek = Some (Ok managed);
    reconnect = None;
    is_codex_apps_mcp_server = false;
    cached_server_info = None;
    has_apps_tools_cache = false;
    apps_has_current_tools = (fun () -> false);
    tool_catalog_cache_context = None;
    startup_complete = ref true;
  }

(* create_test_manager_with_ready_apps_client (test fixture):
   client creation + initialize are host effects; the managed
   client shape (5s tool timeout, apps cache context) and the
   uninitialized manager with prefix_mcp_tool_names are upstream. *)
let create_test_manager_with_ready_apps_client ~create_apps_client ~initialize
    cache_context tool_name list_started release_list =
  let tool = create_test_tool codex_apps_mcp_server_name tool_name in
  match create_apps_client tool list_started release_list with
  | Error _ as error -> error
  | Ok client -> (
      match initialize client with
      | Error _ as error -> error
      | Ok () ->
          let managed =
            {
              (test_managed_client [ tool ]) with
              client_id = client;
              server_info = "Codex Apps";
              tool_timeout_secs = Some 5.0;
              has_apps_cache_context = true;
              apps_published_catalog = Some ([ tool ], None);
            }
          in
          ignore cache_context;
          let manager = { test_servers = []; prefix_mcp_tool_names = true } in
          let async_client =
            {
              (create_ready_async_managed_client [ tool ]) with
              client_future = (fun () -> Ok managed);
              client_peek = Some (Ok managed);
              is_codex_apps_mcp_server = true;
              cached_server_info = Some "Codex Apps";
              has_apps_tools_cache = true;
            }
          in
          insert_test_client manager codex_apps_mcp_server_name async_client;
          Ok manager)

(* reusable_server_identity (test fixture): identity construction
   with default store/keyring/legacy refresh and no auth inputs. *)
let reusable_server_identity ~resolve_server_environment ~make_identity
    server_name config runtime_context =
  let server = S.from_host_config config in
  let resolved_environment =
    resolve_server_environment runtime_context server_name config
  in
  make_identity ~server_name ~server ~host_plugin_root:None
    ~store_mode:"default" ~keyring_backend_kind:"default"
    ~oauth_refresh_mode:"legacy" ~resolved_environment ~runtime_context
    ~runtime_auth_provider:None ~runtime_auth_mode:None ~auth:None
    ~codex_apps_cache_identity:None ~client_elicitation_capability:"default"
    ~client_mcp_extensions:"default" ~previous_identity:None
