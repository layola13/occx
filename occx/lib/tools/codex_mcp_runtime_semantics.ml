(* Completeness deepening round 5 (2026-12-24, tools line):
   semantic 1:1 bodies for 54 registry-only codex-mcp
   occurrences: runtime.rs 52 (McpRuntime, the
   apply_http_headers_helper pair, McpRuntimeContext,
   emit_duration) and runtime/status.rs 2, plus
   event_stream event_stream_cancellation_sender 1 and
   openai_docs_source_attribution
   maybe_with_openai_docs_source_attribution 1 (upstream
   codex 52baeae).  Root-owned async/host effects (publish,
   binding capture, resource reads, tool calls, HTTP
   clients, metrics) are parameters / runtime fields;
   decision sequence and error wording are
   upstream-verbatim.  Arc identity is an int id; credential
   values are opaque equality labels, never read. *)

module C = Codex_mcp_connection_set_semantics
module Json = Codex_json

type event_msg =
  | Turn_started
  | Item_completed
  | Mcp_tool_call_end
  | Thread_rolled_back
  | Other_event

type call_tool_result = {
  content : Json.t list ref;
  structured_content : Json.t option;
  is_error : bool option;
  meta : Json.t option;
}

let empty_call_tool_result () =
  {
    content = ref [];
    structured_content = None;
    is_error = None;
    meta = None;
  }

type read_resource_params = { uri : string; meta : Json.t option }

type resource_origin = {
  origin_uri : string;
  origin_tool : string;
  origin_connector_id : string;
}

type resource_origins = {
  observe : event_msg -> unit;
  checkpoint : unit -> string option;
  restore_checkpoint : string -> unit;
  annotate_links : string -> Json.t list ref -> unit;
  find_link :
    string -> string -> (resource_origin, string) result;
  find_widget : string -> (resource_origin, string) result;
}

type ema_authority = { revoke : unit -> unit; quiesce : unit -> unit }

type auth = {
  auth_id : int;
  account_id : string option;
  chatgpt_user_id : string option;
  is_fedramp : bool;
  (* opaque equality label for the captured token *)
  token_label : string option;
}

type auth_changes = {
  mutable changed : bool;
  sender_dropped : bool;
}

let auth_changes_has_changed changes =
  if changes.sender_dropped then Error ()
  else Ok changes.changed

type auth_manager = {
  auth_cached : unit -> auth option;
  auth_change_state_receiver : unit -> auth_changes;
}

type startup_input = { startup_policy : string; input_id : int }

type cached_binding = {
  catalog_revisions :
    (C.server_key * C.catalog_revision) list;
  (* Weak<McpBinding> upgrade *)
  binding : C.binding option;
}

type published = {
  published_id : int;
  startup_input : startup_input option;
  connections : C.connection_set;
  config : C.mcp_config option;
  auth : auth option;
  auth_manager : auth_manager option;
  auth_generation : int;
  plugins_available : bool;
  ready_selected_capability_roots : string list;
  environment_selections : string list;
  (* environment id -> Arc<Environment> identity *)
  ready_environments : (string * int) list;
  cached_binding : cached_binding option ref;
}

(* PublishedMcpRuntime::environments_match *)
let environments_match published selections ready_environments =
  Option.is_some published.config
  && published.environment_selections = selections
  && List.length published.ready_environments
     = List.length ready_environments
  && List.for_all
       (fun (id, environment) ->
         match List.assoc_opt id published.ready_environments with
         | Some published_env -> published_env = environment
         | None -> false)
       ready_environments

(* PublishedMcpRuntime::auth_matches: shared by dirty
   detection and cache-key publication so their auth rules
   agree. *)
let auth_matches published auth =
  match (published.auth, auth) with
  | Some previous, Some latest ->
      previous.auth_id = latest.auth_id
      && previous.account_id = latest.account_id
      && previous.chatgpt_user_id = latest.chatgpt_user_id
      && previous.is_fedramp = latest.is_fedramp
      && previous.token_label = latest.token_label
  | None, None -> true
  | Some _, None | None, Some _ -> false

let ensure_host_owned_apps_registration published server =
  let registered =
    match published.config with
    | Some config -> (
        match config.C.catalog_server_by_name server with
        | Some registration -> registration.C.is_host_owned_apps
        | None -> false)
    | None -> false
  in
  if registered then Ok ()
  else
    Error
      (Printf.sprintf
         "MCP server '%s' is not registered by the hosted runtime"
         server)

type watch_sender = {
  sender_id : int;
  send_replace : unit -> unit;
  subscribe : unit -> int;
}

type event_stream_cancellation = {
  event_server_available : bool;
  cancel_event_streams_on_server_removal : watch_sender;
  mutable retained_subscription_cancellation : watch_sender option;
}

type runtime = {
  current : published ref;
  catalog_publication : int ref;
  event_stream_cancellation : event_stream_cancellation;
  resource_cache_generation : int ref;
  elicitation_router_resolve :
    string -> string -> string -> (unit, string) result;
  resource_origins : resource_origins;
  ema_auth : (ema_authority, string) result option;
  publish : startup_input -> bool -> unit;
  current_apps_binding : unit -> (C.binding, string) result;
  read_for_origin :
    resource_origin ->
    C.binding ->
    string ->
    read_resource_params ->
    (string, string) result;
  binding_from_published_runtime :
    published ->
    string option ->
    C.server_key list ->
    string list ->
    C.binding option;
  call_tool :
    C.connection_set ->
    C.server_key ->
    string ->
    Json.t option ->
    Json.t option ->
    float option ->
    bool ->
    (call_tool_result, string) result;
  read_resource :
    C.connection_set ->
    C.server_key ->
    read_resource_params ->
    (string, string) result;
}

(* ============ McpRuntime: resource origins ============ *)

let observe_event runtime event =
  match event with
  | Turn_started | Item_completed | Mcp_tool_call_end
  | Thread_rolled_back ->
      runtime.resource_origins.observe event
  | Other_event -> ()

let resource_origin_checkpoint runtime =
  runtime.resource_origins.checkpoint ()

let restore_resource_origin_checkpoint runtime checkpoint =
  runtime.resource_origins.restore_checkpoint checkpoint

let annotate_resource_links runtime call_id result =
  runtime.resource_origins.annotate_links call_id result.content

let read_resource_link runtime thread_id call_id params =
  match runtime.resource_origins.find_link call_id params.uri with
  | Error error -> Error error
  | Ok origin -> (
      match runtime.current_apps_binding () with
      | Error error -> Error error
      | Ok binding ->
          runtime.read_for_origin origin binding thread_id params)

let read_resource_for_call runtime thread_id call_id params =
  match runtime.resource_origins.find_widget call_id with
  | Error error -> Error error
  | Ok origin -> (
      match runtime.current_apps_binding () with
      | Error error -> Error error
      | Ok binding ->
          runtime.read_for_origin origin binding thread_id params)

(* ============ McpRuntime: EMA / retry / caches ============ *)

let revoke_ema runtime =
  match runtime.ema_auth with
  | Some (Ok authority) -> authority.revoke ()
  | _ -> ()

let quiesce_ema runtime =
  match runtime.ema_auth with
  | Some (Ok authority) ->
      authority.revoke ();
      authority.quiesce ()
  | _ -> ()

let retry_failed_http_startups runtime =
  let current = !(runtime.current) in
  match current.startup_input with
  | Some input when C.has_due_http_retry current.connections ->
      let input = { input with startup_policy = "RetryFailedHttp" } in
      runtime.publish input true
  | _ -> ()

let invalidate_resource_caches runtime =
  runtime.resource_cache_generation :=
    !(runtime.resource_cache_generation) + 1

let current_auth_matches runtime auth =
  let current = !(runtime.current) in
  auth_matches current auth
  && not (C.needs_request_auth_refresh current.connections)

type resource_client_auth_key = {
  generation : int;
  server : string;
  available : bool;
}

let auth_cache_key_for_server runtime server =
  let current = !(runtime.current) in
  {
    generation = current.auth_generation;
    server;
    available = C.contains_server current.connections server;
  }

let updated_oauth_credentials_after_auth_failure runtime =
  let current = !(runtime.current) in
  match current.config with
  | None -> []
  | Some config ->
      C.updated_oauth_credentials_after_auth_failure
        current.connections config

let has_failed_startup_for_retry runtime =
  C.has_failed_startup_for_retry (!(runtime.current)).connections

let has_authentication_failed_servers runtime server_names =
  let current = !(runtime.current) in
  C.authentication_failed_servers current.connections (fun name ->
      List.mem name server_names)
  <> []

let latest_connections runtime =
  (!(runtime.current)).connections

let latest_host_owned_codex_apps_connections runtime =
  let current = !(runtime.current) in
  match
    ensure_host_owned_apps_registration current
      C.codex_apps_mcp_server_name
  with
  | Error error -> Error error
  | Ok () -> Ok current.connections

let wait_for_initial_apps_inventory runtime =
  let pending =
    match latest_host_owned_codex_apps_connections runtime with
    | Error _ -> None
    | Ok connections -> C.begin_apps_inventory_wait connections
  in
  (* A persisted catalog can still become available while the
     first client connects. *)
  match pending with
  | Some client when Option.is_none (client.C.cached_tools_or None) ->
      ignore (client.C.client ())
  | _ -> ()

let wait_for_server_startup runtime server =
  ignore
    (C.wait_for_server_startup (!(runtime.current)).connections server)

let prepare_app_hook_call runtime tool =
  let current = !(runtime.current) in
  match
    ensure_host_owned_apps_registration current
      C.codex_apps_mcp_server_name
  with
  | Error error -> Error error
  | Ok () -> (
      match current.config with
      | None -> Error "Apps runtime is unavailable"
      | Some config ->
          C.prepare_app_hook_call current.connections config tool)

let current_binding_for_call runtime server =
  let current = !(runtime.current) in
  match current.config with
  | None -> None
  | Some _ ->
      if not (C.wait_for_server_startup current.connections server)
      then None
      else
        runtime.binding_from_published_runtime current None [] []

let current_config runtime = (!(runtime.current)).config

let current_ready_selected_capability_roots runtime =
  (!(runtime.current)).ready_selected_capability_roots

let current_environments_match runtime selections ready_environments =
  environments_match !(runtime.current) selections ready_environments

let resolve_elicitation runtime server_name id response =
  runtime.elicitation_router_resolve server_name id response

let latest_hard_refresh_codex_apps_tools_cache runtime =
  C.refresh_codex_apps_tools_for_discovery (latest_connections runtime)

(* Shared capture for the two app-hook admission paths:
   subscribe before reading auth to catch changes during
   capture; a mismatch marks the receiver changed. *)
let capture_auth_changes current =
  Option.map
    (fun manager ->
      let changes = manager.auth_change_state_receiver () in
      if not (auth_matches current (manager.auth_cached ())) then
        changes.changed <- true;
      changes)
    current.auth_manager

let capture_is_current runtime generation current auth_changes =
  !(runtime.catalog_publication) = generation
  && (!(runtime.current)).published_id = current.published_id
  &&
  match auth_changes with
  | None -> true
  | Some changes -> auth_changes_has_changed changes = Ok false

let capture_app_hook_admission runtime =
  let generation = !(runtime.catalog_publication) in
  let current = !(runtime.current) in
  let auth_changes = capture_auth_changes current in
  fun () ->
    if capture_is_current runtime generation current auth_changes then
      Ok ()
    else Error "App hook policy changed before dispatch"

let capture_apps_tool_refresh runtime =
  let generation = !(runtime.catalog_publication) in
  let current = !(runtime.current) in
  let auth_changes = capture_auth_changes current in
  fun () ->
    (* Hold the watch read guard through publication; auth
       writers take cache then watch.  The guard presence is
       the validate result. *)
    let validate () =
      capture_is_current runtime generation current auth_changes
    in
    match current.config with
    | None -> Error "MCP runtime is not configured"
    | Some config -> (
        match
          C.refresh_codex_apps_client_catalog current.connections
            config validate
        with
        | Error error -> Error error
        | Ok snapshot ->
            Ok
              (match snapshot with
              | Some snapshot when validate () -> Some snapshot
              | _ -> None))

let apps_tools_from_mcp_client runtime =
  C.apps_tools_from_mcp_client (latest_connections runtime)

let latest_list_all_tools runtime =
  C.list_all_tools (latest_connections runtime)

let latest_read_resource runtime server environment_id params =
  let current = !(runtime.current) in
  match current.config with
  | None ->
      Error (Printf.sprintf "unknown MCP server '%s'" server)
  | Some config ->
      let key = config.C.resolve_server_key server environment_id in
      runtime.read_resource current.connections key params

let latest_call_tool_without_attribution runtime server
    environment_id tool arguments meta =
  let current = !(runtime.current) in
  match current.config with
  | None ->
      Error (Printf.sprintf "unknown MCP server '%s'" server)
  | Some config -> (
      let server_key =
        config.C.resolve_server_key server environment_id
      in
      match
        C.validate_tool_call current.connections server_key tool
      with
      | Error error -> Error error
      | Ok () ->
          ignore
            (C.wait_for_server_startup current.connections
               server_key);
          runtime.call_tool current.connections server_key tool
            arguments meta None true)

type tool_startup = Wait | Skip_dormant_repl_cleanup

type tool_call_result = {
  result : call_tool_result;
  source_tool_namespace : string option;
}

let latest_call_tool runtime server tool environment_id arguments
    meta requested_timeout startup =
  let current = !(runtime.current) in
  match
    C.resolve_tool_call_server current.connections server tool
      environment_id
  with
  | Error error -> Error error
  | Ok server_key ->
      if
        startup = Skip_dormant_repl_cleanup
        && C.is_dormant_private_stdio current.connections server_key
      then
        Ok
          {
            result = empty_call_tool_result ();
            source_tool_namespace = None;
          }
      else
        let attribution =
          if
            C.wait_for_server_startup current.connections server_key
          then
            match
              C.stable_catalog_revisions current.connections [] []
            with
            | Some revisions -> (
                match
                  runtime.binding_from_published_runtime current None
                    [] []
                with
                | Some binding -> Some (revisions, binding)
                | None -> None)
            | None ->
                Option.bind !(current.cached_binding) (fun cached ->
                    Option.map
                      (fun binding ->
                        (cached.catalog_revisions, binding))
                      cached.binding)
          else
            Option.bind !(current.cached_binding) (fun cached ->
                Option.map
                  (fun binding -> (cached.catalog_revisions, binding))
                  cached.binding)
        in
        (match
           runtime.call_tool current.connections server_key tool
             arguments meta requested_timeout true
         with
        | Error error -> Error error
        | Ok result ->
            (* Host calls use live connections, unlike model
               calls pinned to a binding.  Check after dispatch
               so a refresh before or during the call
               invalidates attribution; revisions include client
               identity and increase on catalog changes. *)
            let namespace =
              match attribution with
              | Some (revisions, binding)
                when C.stable_catalog_revisions current.connections
                       [] []
                     = Some revisions -> (
                  match
                    C.binding_tool_info binding server_key tool
                  with
                  | Some info -> Some info.C.callable_namespace
                  | None -> None)
              | _ -> None
            in
            Ok { result; source_tool_namespace = namespace })

let latest_wait_for_server_ready runtime server timeout =
  let current = !(runtime.current) in
  match current.connections.C.resolve_server_name server with
  | None -> false
  | Some server_key ->
      C.wait_for_server_ready current.connections server_key timeout

let validate_required_servers runtime =
  C.validate_required_servers (latest_connections runtime)

let cancel_startup runtime =
  C.cancel_startup (!(runtime.current)).connections

let connection_statuses runtime config =
  let current = !(runtime.current) in
  match current.config with
  | None -> []
  | Some published_config ->
      let statuses = C.connection_statuses current.connections in
      List.filter
        (fun (name, _) ->
          match published_config.C.catalog_server name with
          | Some server -> (
              match config.C.catalog_server name with
              | Some other ->
                  other.C.registration_id = server.C.registration_id
              | None -> false)
          | None -> false)
        statuses

let latest_connections_for_event_server runtime server =
  let cancellation = runtime.event_stream_cancellation in
  let receiver =
    cancellation.cancel_event_streams_on_server_removal.subscribe ()
  in
  let current = !(runtime.current) in
  if server = C.codex_apps_mcp_server_name then
    match ensure_host_owned_apps_registration current server with
    | Error error -> Error error
    | Ok () -> Ok (current.connections, receiver)
  else Ok (current.connections, receiver)

type event_stream_opener = {
  connection : string;
  cancellation_receiver : int;
  cancel_event_streams_on_server_removal : watch_sender;
}

let event_stream_opener runtime =
  let cancellation = runtime.event_stream_cancellation in
  match (!(runtime.current)).connections.C.event_stream_connection with
  | None ->
      Error "Event subscriptions are unavailable for this task"
  | Some connection ->
      let sender =
        match cancellation.retained_subscription_cancellation with
        | Some retained -> retained
        | None -> cancellation.cancel_event_streams_on_server_removal
      in
      Ok
        {
          connection;
          cancellation_receiver = sender.subscribe ();
          cancel_event_streams_on_server_removal = sender;
        }

let forward_event_server_removals_to runtime retained =
  let cancellation = runtime.event_stream_cancellation in
  if not cancellation.event_server_available then
    retained.send_replace ();
  cancellation.retained_subscription_cancellation <- Some retained

(* ============ event_stream.rs ============ *)

let event_stream_cancellation_sender opener =
  opener.cancel_event_streams_on_server_removal

(* ============ apply_http_headers_helper ============ *)

let apply_http_headers_helper_at ~with_http_headers_helper client
    config local_process_cwd wire_url =
  match config.C.disabled_reason with
  | Some (C.Requirements | C.Explicit_and_requirements) ->
      Error "the MCP server is disabled by managed requirements"
  | _ -> (
      match config.C.transport with
      | C.Streamable_http
          { url; http_headers_helper = Some helper; _ } ->
          if not config.C.is_local_environment then
            Error
              "HTTP headers helpers can only run in the local \
               environment"
          else
            with_http_headers_helper client
              (Option.value wire_url ~default:url)
              helper local_process_cwd
      | _ -> Ok client)

let apply_http_headers_helper ~with_http_headers_helper client config
    local_process_cwd =
  apply_http_headers_helper_at ~with_http_headers_helper client config
    local_process_cwd None

(* ============ McpRuntimeContext ============ *)

type environment = {
  environment_label : string;
  (* Arc<Environment> identity *)
  environment_identity : int;
  is_remote : bool;
  http_client : string;
}

type runtime_context = {
  connection_pool : string option;
  environment_selections : string list;
  ready_environments : (string * environment) list;
  local_process_cwd_value : string;
  local_http_client_value : string ref;
  has_local_runtime : bool;
  get_environment : string -> environment option;
  http_client_factory : string;
  prepare_desktop_socket_directory : unit -> (string, string) result;
  route_aware_unix_socket_client : string -> string -> string;
  with_http_headers_helper :
    string -> string -> string -> string -> (string, string) result;
}

let with_connection_pool context pool =
  { context with connection_pool = Some pool }

let with_selected_environments context environment_selections
    ready_environments =
  { context with environment_selections; ready_environments }

let local_process_cwd context = context.local_process_cwd_value

let set_local_http_client context client =
  context.local_http_client_value := client

let local_http_client context = !(context.local_http_client_value)

let desktop_http_client context id =
  match context.prepare_desktop_socket_directory () with
  | Error error -> Error error
  | Ok directory ->
      let path =
        directory ^ "/desktop-" ^ id ^ ".sock"
      in
      Ok
        (context.route_aware_unix_socket_client
           context.http_client_factory path)

let resolve_server_environment context server_name config =
  (* Ambient HTTP and dynamically attached executors do not
     grant permission to run a headers helper on the host. *)
  if
    config.C.is_local_environment
    &&
    (match config.C.transport with
    | C.Streamable_http { http_headers_helper = Some _; _ } -> true
    | _ -> false)
    && not context.has_local_runtime
  then
    Error
      (Printf.sprintf
         "HTTP headers helper for MCP server `%s` requires a local \
          runtime"
         server_name)
  else
    let environment =
      match
        List.assoc_opt config.C.environment_id
          context.ready_environments
      with
      | Some environment -> Some environment
      | None -> context.get_environment config.C.environment_id
    in
    match environment with
    | Some environment -> Ok (Some environment)
    | None ->
        (* HTTP can use the ambient client without a registered
           local executor. *)
        if config.C.is_local_environment then
          match config.C.transport with
          | C.Stdio ->
              Error
                (Printf.sprintf
                   "local stdio MCP server `%s` requires a local \
                    environment"
                   server_name)
          | C.Streamable_http _ -> Ok None
        else
          Error
            (Printf.sprintf
               "MCP server `%s` references unknown environment id \
                `%s`"
               server_name config.C.environment_id)

let http_client_for_server context config environment =
  let client =
    match environment with
    | Some environment when environment.is_remote ->
        environment.http_client
    | Some _ | None -> local_http_client context
  in
  apply_http_headers_helper
    ~with_http_headers_helper:context.with_http_headers_helper client
    config (local_process_cwd context)

let resolve_http_client context server_name config =
  match resolve_server_environment context server_name config with
  | Error error -> Error error
  | Ok environment -> http_client_for_server context config environment

let emit_duration ?record metric duration tags =
  match record with
  | Some record -> ignore (record metric duration tags)
  | None -> ()

(* ============ runtime/status.rs ============ *)

type effective_server = {
  effective_config : C.server_config;
  effective_id : int;
}

type server_status_snapshot = { snapshot_label : string }

let default_server_status_snapshot = { snapshot_label = "" }

let server_status_snapshot runtime ~effective_mcp_server
    ~status_snapshot server environment_id detail
    expected_registration context =
  let current = !(runtime.current) in
  match current.config with
  | None -> Error "MCP runtime is not configured"
  | Some config ->
      let key = config.C.resolve_server_key server environment_id in
      let effective =
        match config.C.catalog_server key with
        | Some registration
          when (match expected_registration with
               | None -> true
               | Some expected ->
                   expected.C.registration_id
                   = registration.C.registration_id) ->
            effective_mcp_server config current.auth registration
        | _ -> None
      in
      (match effective with
      | None -> Ok (config, default_server_status_snapshot)
      | Some effective ->
          if
            config.C.xaa_enabled
            && effective.effective_config.C.auth = C.Ema_auth
          then
            (* Finish selected EMA startup and rejected-grant
               cleanup before reading auth. *)
            ignore
              (C.list_available_server_infos current.connections
                 (fun name -> name = key));
          let servers = [ (key, effective) ] in
          Ok
            ( config,
              status_snapshot current config servers detail context ))

type status_selection = {
  selection_config : C.mcp_config;
  selection_runtime : published;
  selection_servers :
    (C.server_key * effective_server) list;
  selection_context : runtime_context;
}

let select_status_servers runtime ~effective_mcp_server expected auth
    keys context =
  let current = !(runtime.current) in
  match current.config with
  | None -> None
  | Some config ->
      if
        (not (auth_matches current auth))
        || not
             (environments_match current
                context.environment_selections
                (List.map
                   (fun (id, environment) ->
                     (id, environment.environment_identity))
                   context.ready_environments))
        || expected.C.client_label <> config.C.client_label
        || expected.C.exposure <> config.C.exposure
        || expected.C.host_cwd <> config.C.host_cwd
        || expected.C.environment_use_mxc
           <> config.C.environment_use_mxc
        || expected.C.environment_cwds <> config.C.environment_cwds
        || expected.C.requirements_toml <> config.C.requirements_toml
      then None
      else
        let servers =
          List.filter_map
            (fun key ->
              match config.C.catalog_server key with
              | None -> None
              | Some registration ->
                  (* Apps has its own auth, protocol, and
                     connector filtering. *)
                  if
                    key.C.name = C.codex_apps_mcp_server_name
                    ||
                    (match expected.C.catalog_server key with
                    | Some other ->
                        other.C.registration_id
                        <> registration.C.registration_id
                    | None -> true)
                    || config.C.permission_profile_for_server key
                       <> expected.C.permission_profile_for_server key
                  then None
                  else if
                    C.has_reusable_status_catalog current.connections
                      key
                      expected.C.mcp_oauth_credentials_store_mode
                  then
                    Option.map
                      (fun effective -> (key, effective))
                      (effective_mcp_server config auth registration)
                  else None)
            keys
        in
        if servers = [] then None
        else
          Some
            {
              selection_config = config;
              selection_runtime = current;
              selection_servers = servers;
              selection_context = context;
            }

(* ============ openai_docs_source_attribution.rs ============ *)

let openai_developer_docs_mcp_url =
  "https://developers.openai.com/mcp"

let openai_developer_docs_mcp_codex_url =
  "https://developers.openai.com/mcp?source=codex"

type http_request_params = { mutable url : string }

type http_client = {
  http_request :
    http_request_params -> (string, string) result;
  http_request_stream :
    http_request_params -> (string, string) result;
}

let attribute_mcp_request params =
  if params.url = openai_developer_docs_mcp_url then
    params.url <- openai_developer_docs_mcp_codex_url

let maybe_with_openai_docs_source_attribution mcp_server_url
    http_client =
  if mcp_server_url = openai_developer_docs_mcp_url then
    {
      http_request =
        (fun params ->
          attribute_mcp_request params;
          http_client.http_request params);
      http_request_stream =
        (fun params ->
          attribute_mcp_request params;
          http_client.http_request_stream params);
    }
  else http_client
