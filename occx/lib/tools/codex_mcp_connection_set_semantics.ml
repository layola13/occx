(* Completeness deepening round 5 (2026-12-24, tools line):
   semantic 1:1 bodies for 49 registry-only codex-mcp
   occurrences: connection_manager 17, its tool_catalog 13,
   startup 5, resources 4, status 3, network_policy 1,
   required 1, client_tool_catalog block_catalog_reads 1,
   connection_pool 2, plus the two http-client helpers
   event_stream cancellation sender is in the runtime file;
   openai_docs attribution is there too (upstream codex
   52baeae).  Root-owned async/host effects (clients,
   credential stores, clocks, tracing) are parameters /
   view fields; decision sequence and error wording are
   upstream-verbatim.  Opaque host handles (server info,
   permission profiles, auth providers) are string labels;
   identity comparisons upstream Arc::ptr_eq are int ids. *)

module Json = Codex_json

let codex_apps_mcp_server_name = "codex_apps"
let default_codex_apps_mcp_product_sku = "codex"
let codex_apps_refresh_duration_metric = "codex.apps.refresh.duration_ms"
let mcp_network_policy_meta_capability = "codex/network-policy-meta"
let default_startup_timeout_secs = 30.0

let contains_sub s needle =
  let n = String.length s and m = String.length needle in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = needle || go (i + 1))
    in
    go 0

(* ============ server_key.rs (identity used throughout) ============ *)

type server_key = {
  name : string;
  scoped_environment_id : string option;
}

let unscoped name = { name; scoped_environment_id = None }

let in_environment environment name =
  { name; scoped_environment_id = Some environment }

(* Display: diagnostics only, not serialization or lookup. *)
let display_key key =
  match key.scoped_environment_id with
  | Some environment ->
      Printf.sprintf "%s (environment %s)" key.name environment
  | None -> key.name

(* ============ rmcp_client.rs StartupOutcomeError ============ *)

type startup_error =
  | Cancelled
  | Failed of {
      error : string;
      authentication_required : bool;
      ema_authentication_required : bool;
    }

let startup_error_is_authentication_required = function
  | Cancelled -> false
  | Failed { error; authentication_required; _ } ->
      authentication_required || contains_sub error "Auth required"

(* thiserror Display; anyhow {:#} renders the same chain head. *)
let startup_error_display = function
  | Cancelled -> "MCP startup cancelled"
  | Failed { error; _ } -> "MCP startup failed: " ^ error

(* ============ config shapes (codex-config / catalog) ============ *)

type auth_kind = Chat_gpt | Ema_auth | Other_auth

type transport =
  | Stdio
  | Streamable_http of {
      url : string;
      bearer_token_env_var : string option;
      http_headers : (string * string) list option;
      http_headers_helper : string option;
    }

type disabled_reason =
  | Requirements
  | Explicit_and_requirements
  | Other_disabled_reason

type server_config = {
  auth : auth_kind;
  is_local_environment : bool;
  transport : transport;
  startup_timeout_sec : float option;
  environment_id : string;
  disabled_reason : disabled_reason option;
}

type catalog_server = {
  raw_name : string;
  source_is_config : bool;
  is_host_owned_apps : bool;
  config : server_config;
  (* registration equality for status filtering *)
  registration_id : int;
}

type mcp_config = {
  config_id : int;
  apps_mcp_product_sku : string option;
  optional_mcp_startup_grace : float;
  exposure : string;
  catalog_server : server_key -> catalog_server option;
  catalog_server_by_name : string -> catalog_server option;
  resolve_server_key : string -> string option -> server_key;
  permission_profile_for_server : server_key -> string option;
  permission_source_for_server : server_key -> string option;
  apps_early_resource_discovery : bool;
  xaa_enabled : bool;
  client_label : string;
  host_cwd : string;
  environment_use_mxc : bool;
  environment_cwds : (string * string) list;
  requirements_toml : string option;
  mcp_oauth_credentials_store_mode : string;
}

(* ============ tools / clients / binding ============ *)

type tool_info = {
  server_key : server_key;
  tool_name : string;
  connector_id : string option;
  mutable callable_namespace : string;
  mutable callable_name : string;
  mutable read_only_hint : bool option;
  model_visible : bool;
  unavailable_error : string;
}

type catalog_snapshot = { revision : int; tools : tool_info list }

type managed_client = {
  catalog_id : int;
  mutable tool_timeout : float option;
  snapshot : catalog_snapshot;
  is_closed : unit -> bool;
  (* tool_list_revision().current() at read time *)
  tool_list_epoch : unit -> int;
  notifications_current : unit -> bool;
  server_info : string;
  client_supports_network_policy_meta_capability : bool;
}

type prepared_call = {
  prepared_tool : tool_info;
  prepared_client : managed_client;
  prepared_config : mcp_config;
  prepared_snapshot : catalog_snapshot;
}

type prepared_tool_info =
  | Binding_catalog of int
  | Owned of tool_info

type binding_catalog = {
  tools : tool_info list;
  calls : (server_key * (string * prepared_tool_info) list) list;
}

let prepared_tool_info_get catalog = function
  | Binding_catalog index -> List.nth catalog.tools index
  | Owned tool -> tool

type binding = {
  binding_id : int;
  catalog : binding_catalog;
  clients : (server_key * (managed_client * catalog_snapshot)) list;
  binding_config : mcp_config;
  plugins_available : bool;
}

let binding_tool_info binding key tool =
  List.find_opt
    (fun info -> info.server_key = key && info.tool_name = tool)
    binding.catalog.tools

type catalog_revision =
  | Cached of int
  | Ready of { catalog_id : int; revision : int }

type connection_status =
  | Not_started
  | Starting
  | Connected
  | Authentication_required
  | Failed_status
  | Cancelled_status
  | Disabled

type protocol_mode = Legacy | V20260728 | Discover_local_stdio
type startup_readiness = Connection | Catalog

type identity = {
  needs_request_auth_refresh : bool;
  has_fixed_status_credentials : string -> bool;
  oauth_credentials_changed : string -> server_config -> bool;
}

type connection_slot = { retire : unit -> unit }

type server_view = {
  key : server_key;
  metadata_environment_id : string;
  protocol_mode : protocol_mode;
  startup_readiness : startup_readiness;
  tool_filter_allows : string -> bool;
  tool_timeout : float option;
  connection_id : int;
  identity : identity option;
  retry_due : bool;
  mutable startup_complete : bool;
  mutable cancel_cancelled : bool;
  startup_dormant : bool;
  dormant_and_private : bool;
  connection_slot : connection_slot option;
  client : unit -> (managed_client, startup_error) result;
  client_for_call : unit -> (managed_client, startup_error) result;
  (* client() bounded by the caller's timeout: None = elapsed *)
  client_within_timeout :
    float -> (managed_client, startup_error) result option;
  ready_client : unit -> managed_client option;
  ready_transport_present : unit -> bool;
  peek : unit -> (managed_client, startup_error) result option;
  is_codex_apps_mcp_server : bool;
  cached_server_info : string option;
  server_capabilities : Json.t option;
  (* retained_legacy() capabilities when a legacy connection
     is retained, replacing this connection's own *)
  retained_legacy_capabilities : Json.t option option;
  plugin_id : string option;
  selected_plugin : bool;
  cached_tool_revision : unit -> int option;
  allows_cached_startup : bool;
  cached_startup_tools : tool_info list option -> tool_info list option;
  cached_tools_or : tool_info list option -> tool_info list option;
  wait_for_binding_startup :
    server_key list -> string list -> float -> tool_info list option;
  reconnect_failed_startup : unit -> unit;
  has_cached_tools : unit -> bool;
  listed_catalog :
    string -> string -> (tool_info list * Json.t option, string) result;
  prepare_tools_for_model : tool_info list -> string -> tool_info list;
  select_search_tools :
    string -> tool_info list -> (tool_info list, string) result;
  refresh_notified_catalog : string -> managed_client -> unit;
  tracks_tool_list_changes : bool;
  has_pending_tool_list_change : managed_client -> bool;
  optional_startup_deadline : float -> unit;
  startup_reconnect_present : bool;
  startup_warning_emitted : bool ref option;
  shutdown_connection : unit -> unit;
  cancel_startup_effect : unit -> unit;
  connection_status : unit -> connection_status;
  initialized_apps_present : bool;
  (* shares_account_snapshot of the apps cache context, when
     a context exists *)
  apps_cache_shares_account_snapshot : bool option;
}

(* McpServerConnection::status (status.rs): observing a
   dormant server must not start it. *)
let view_status view =
  if view.startup_dormant && not view.cancel_cancelled then
    Not_started
  else view.connection_status ()

type network_policy_metadata = {
  enabled : bool;
  mode : string;
  allowed_domains : string list;
  denied_domains : string list;
  hard_deny_allowlist_misses : bool;
}

let network_policy_metadata_to_json metadata =
  Json.Object
    [
      ("enabled", Json.Bool metadata.enabled);
      ("mode", Json.String metadata.mode);
      ( "allowedDomains",
        Json.Array
          (List.map (fun d -> Json.String d) metadata.allowed_domains) );
      ( "deniedDomains",
        Json.Array
          (List.map (fun d -> Json.String d) metadata.denied_domains) );
      ( "hardDenyAllowlistMisses",
        Json.Bool metadata.hard_deny_allowlist_misses );
    ]

type connection_set = {
  servers : (server_key * server_view) list;
  required_servers : server_key list;
  disabled_servers : server_key list;
  prefix_mcp_tool_names : bool;
  non_prefixed_mcp_tool_servers : string list;
  config : mcp_config option;
  allows_connector_id : string option -> bool;
  normalize_tools :
    tool_info list -> bool -> string list -> string -> tool_info list;
  bind_catalog :
    binding_catalog ->
    (server_key * (managed_client * catalog_snapshot)) list ->
    mcp_config ->
    bool ->
    binding;
  prepare_call :
    tool_info ->
    managed_client ->
    mcp_config ->
    catalog_snapshot ->
    prepared_call option;
  (* validate guard presence is the bool; the guard value
     itself is root-owned *)
  refresh_codex_apps_tool_catalog :
    (unit -> bool) ->
    ((tool_info list * tool_info list) option, string) result;
  network_policy_metadata :
    (string -> string -> (network_policy_metadata, string) result)
    option;
  resolve_server_name : string -> server_key option;
  server_by_name : string -> server_view option;
  event_stream_connection : string option;
  bounded_product_sku : string option -> string option;
  info_enabled : bool;
  catalog_log_enabled : bool;
  trace_event : string -> (string * string) list -> unit;
  emit_duration : string -> float -> (string * string) list -> unit;
  now : unit -> float;
}

let next_binding_id = ref 0

let default_bind_catalog catalog clients config plugins_available =
  incr next_binding_id;
  {
    binding_id = !next_binding_id;
    catalog;
    clients;
    binding_config = config;
    plugins_available;
  }

let default_prepare_call tool client config snapshot =
  Some
    {
      prepared_tool = tool;
      prepared_client = client;
      prepared_config = config;
      prepared_snapshot = snapshot;
    }

let make_connection_set ~servers ?(required_servers = [])
    ?(disabled_servers = []) ?(prefix_mcp_tool_names = false)
    ?(non_prefixed_mcp_tool_servers = []) ?config
    ?(allows_connector_id = fun _ -> true)
    ?(normalize_tools = fun tools _ _ _ -> tools)
    ?(bind_catalog = default_bind_catalog)
    ?(prepare_call = default_prepare_call)
    ?(refresh_codex_apps_tool_catalog = fun _ -> Ok None)
    ?network_policy_metadata ?resolve_server_name ?server_by_name
    ?event_stream_connection
    ?(bounded_product_sku = fun sku -> sku)
    ?(info_enabled = false) ?(catalog_log_enabled = false)
    ?(trace_event = fun _ _ -> ())
    ?(emit_duration = fun _ _ _ -> ()) ?(now = fun () -> 0.0) () =
  let resolve_server_name =
    match resolve_server_name with
    | Some resolve -> resolve
    | None ->
        fun name ->
          (* Name-only callers select the catalog's legacy
             winner; the host supplies that choice, defaulting
             to the unscoped registration, else first match. *)
          if List.mem_assoc (unscoped name) servers then
            Some (unscoped name)
          else
            List.find_map
              (fun (key, _) ->
                if key.name = name then Some key else None)
              servers
  in
  let server_by_name =
    match server_by_name with
    | Some lookup -> lookup
    | None ->
        fun name ->
          Option.bind (resolve_server_name name) (fun key ->
              List.assoc_opt key servers)
  in
  {
    servers;
    required_servers;
    disabled_servers;
    prefix_mcp_tool_names;
    non_prefixed_mcp_tool_servers;
    config;
    allows_connector_id;
    normalize_tools;
    bind_catalog;
    prepare_call;
    refresh_codex_apps_tool_catalog;
    network_policy_metadata;
    resolve_server_name;
    server_by_name;
    event_stream_connection;
    bounded_product_sku;
    info_enabled;
    catalog_log_enabled;
    trace_event;
    emit_duration;
    now;
  }

let server set key = List.assoc_opt key set.servers

let is_selected_plugin_server set key =
  match server set key with
  | Some view -> view.selected_plugin
  | None -> false

(* required_servers is sorted upstream; binary_search. *)
let is_required set key = List.mem key set.required_servers

(* ============ connection_manager.rs ============ *)

let has_due_http_retry set =
  List.exists (fun (_, view) -> view.retry_due) set.servers

let needs_request_auth_refresh set =
  List.exists
    (fun (_, view) ->
      match view.identity with
      | Some identity -> identity.needs_request_auth_refresh
      | None -> false)
    set.servers

let contains_server set server_name =
  Option.is_some (set.server_by_name server_name)

let shares_server_connection set other key =
  match (server set key, server other key) with
  | Some left, Some right -> left.connection_id = right.connection_id
  | _ -> false

let authentication_failed_servers set include_server =
  List.filter_map
    (fun (key, view) ->
      if
        include_server key && view.startup_complete
        &&
        match view.client () with
        | Error error -> startup_error_is_authentication_required error
        | Ok _ -> false
      then Some key
      else None)
    set.servers

let updated_oauth_credentials_after_auth_failure set
    ?(spawn_blocking = fun work -> Ok (work ())) config =
  let candidates =
    List.filter_map
      (fun key ->
        match server set key with
        | Some view -> (
            match (view.identity, config.catalog_server key) with
            | Some identity, Some registration ->
                Some
                  ( key,
                    registration.raw_name,
                    identity,
                    registration.config )
            | _ -> None)
        | None -> None)
      (authentication_failed_servers set (fun _ -> true))
  in
  if candidates = [] then []
  else
    match
      spawn_blocking (fun () ->
          List.filter_map
            (fun (key, server_name, identity, server_config) ->
              if
                identity.oauth_credentials_changed server_name
                  server_config
              then Some key
              else None)
            candidates)
    with
    | Ok recovered -> recovered
    | Error error ->
        set.trace_event "warn"
          [
            ("error", error);
            ( "message",
              "failed to inspect stored MCP OAuth credentials" );
          ];
        []

let wait_for_server_startup set key =
  match server set key with
  | None -> false
  | Some view ->
      view.ready_transport_present ()
      || Result.is_ok (view.client_for_call ())

(* shutdown_connections: cleanup is spawned so an interrupt
   cancelling the refresh cannot cancel it; a failed shutdown
   task only warns.  The spawn is the host effect. *)
let shutdown_connections set ?(spawn = fun work -> work ()) connections =
  match
    spawn (fun () ->
        List.iter (fun view -> view.shutdown_connection ()) connections)
  with
  | () -> ()
  | exception Failure error ->
      set.trace_event "warn"
        [
          ( "message",
            "MCP client shutdown task failed: " ^ error );
        ]

let shutdown_shared_connections set =
  let connections =
    List.filter_map
      (fun (_, view) ->
        if Option.is_some view.connection_slot then Some view
        else None)
      set.servers
  in
  shutdown_connections set connections

let cancel_startup set =
  List.iter
    (fun (_, view) -> view.cancel_startup_effect ())
    set.servers

let retire_shared_connections set =
  List.iter
    (fun (_, view) ->
      match view.connection_slot with
      | Some slot -> slot.retire ()
      | None -> ())
    set.servers

let plugin_id_for_server set key =
  match server set key with
  | Some view -> view.plugin_id
  | None -> None

let wait_for_server_ready set key timeout =
  match server set key with
  | None -> false
  | Some view -> (
      match view.client_within_timeout timeout with
      | Some (Ok _) -> true
      | Some (Error _) | None -> false)

let validate_tool_call set key tool =
  match server set key with
  | None ->
      Error
        (Printf.sprintf "unknown MCP server '%s'" (display_key key))
  | Some view ->
      if not (view.tool_filter_allows tool) then
        Error
          (Printf.sprintf "tool '%s' is disabled for MCP server '%s'"
             tool (display_key key))
      else Ok ()

let resolve_tool_call_server set server_name tool environment_id =
  let found =
    match environment_id with
    | Some id ->
        (* Hooks name their environment; a thread-wide
           registration is the only fallback. *)
        let scoped = in_environment id server_name in
        if List.mem_assoc scoped set.servers then Some scoped
        else if List.mem_assoc (unscoped server_name) set.servers then
          Some (unscoped server_name)
        else None
    | None ->
        (* Name-only callers still select the catalog's legacy
           winner. *)
        Option.bind (set.resolve_server_name server_name) (fun key ->
            if List.mem_assoc key set.servers then Some key else None)
  in
  match found with
  | None -> Error (Printf.sprintf "unknown MCP server '%s'" server_name)
  | Some key -> (
      let view = List.assoc key set.servers in
      match environment_id with
      | Some expected
        when view.metadata_environment_id <> expected ->
          Error
            (Printf.sprintf
               "MCP server `%s` is running in environment `%s`, \
                expected `%s`"
               server_name view.metadata_environment_id expected)
      | _ -> (
          match validate_tool_call set key tool with
          | Ok () -> Ok key
          | Error error -> Error error))

let is_dormant_private_stdio set key =
  (* Upstream indexes servers[key]: a missing key panics. *)
  let view = List.assoc key set.servers in
  if
    (not view.dormant_and_private) || view.protocol_mode <> Legacy
  then false
  else
    match set.config with
    | None -> false
    | Some config -> (
        match config.catalog_server key with
        | Some registration ->
            registration.source_is_config
            && registration.config.is_local_environment
            && registration.config.transport = Stdio
        | None -> false)

let list_available_server_capabilities set include_server =
  List.filter_map
    (fun (key, view) ->
      if not (include_server key) then None
      else
        let capabilities =
          match view.retained_legacy_capabilities with
          | Some retained -> retained
          | None -> view.server_capabilities
        in
        Option.map (fun caps -> (key, caps)) capabilities)
    set.servers

let list_available_server_infos set include_server =
  List.filter_map
    (fun (key, view) ->
      if not (include_server key) then None
      else if
        (not view.startup_complete)
        && Option.is_some view.cached_server_info
      then Option.map (fun info -> (key, info)) view.cached_server_info
      else
        match view.client () with
        | Ok managed -> Some (key, managed.server_info)
        | Error _ ->
            Option.map
              (fun info -> (key, info))
              view.cached_server_info)
    set.servers

(* ============ connection_manager/tool_catalog.rs ============ *)

let explicitly_required set key required_servers required_plugins =
  List.mem key required_servers
  || (is_selected_plugin_server set key
      &&
      match plugin_id_for_server set key with
      | Some plugin_id -> List.mem plugin_id required_plugins
      | None -> false)

let record_startup_readiness set phase required_servers
    required_plugins =
  if not set.info_enabled then ()
  else
    List.iter
      (fun (key, view) ->
        if view.startup_readiness <> Catalog then ()
        else
          let startup_pending = not view.startup_complete in
          let cache_eligible =
            startup_pending
            && Option.is_some (view.cached_tool_revision ())
          in
          set.trace_event "mcp.startup_readiness"
            [
              ("server_name", display_key key);
              ("phase", phase);
              ("startup_pending", string_of_bool startup_pending);
              ("startup_readiness", "catalog");
              ("cache_eligible", string_of_bool cache_eligible);
              ("required", string_of_bool (is_required set key));
              ( "explicitly_required",
                string_of_bool
                  (explicitly_required set key required_servers
                     required_plugins) );
              ("message", "MCP startup readiness observed");
            ])
      set.servers

let stable_catalog_revisions set required_servers required_plugins =
  let notifications = ref [] in
  let rec go = function
    | [] ->
        (* Earlier servers can notify while we await later
           reads.  Check the original epochs without yielding,
           even if another step already consumed the change. *)
        if
          List.exists
            (fun (epoch, current) -> current () <> epoch)
            !notifications
        then None
        else Some []
    | (key, view) :: rest ->
        let startup_complete = view.startup_complete in
        if
          (not startup_complete)
          || (view.startup_readiness = Catalog
              && Option.is_none (view.ready_client ()))
        then
          (* Explicit requirements still wait for a live
             connection during capture. *)
          if
            (not view.allows_cached_startup)
            || view.cancel_cancelled
            || explicitly_required set key required_servers
                 required_plugins
          then None
          else
            match view.cached_tool_revision () with
            | None -> None
            | Some revision ->
                Option.map
                  (fun tail -> (key, Cached revision) :: tail)
                  (go rest)
        else
          match view.ready_client () with
          | None ->
              if
                (not view.is_codex_apps_mcp_server)
                && (not (is_required set key))
                &&
                match view.peek () with
                | Some (Error _) -> true
                | _ -> false
              then go rest
              else None
          | Some client ->
              if client.is_closed () then None
              else if
                view.tracks_tool_list_changes
                && not (client.notifications_current ())
              then None
              else begin
                if view.tracks_tool_list_changes then
                  notifications :=
                    (client.tool_list_epoch (), client.tool_list_epoch)
                    :: !notifications;
                Option.map
                  (fun tail ->
                    ( key,
                      Ready
                        {
                          catalog_id = client.catalog_id;
                          revision = client.snapshot.revision;
                        } )
                    :: tail)
                  (go rest)
              end
  in
  go set.servers

let list_catalogs_with_errors set include_server =
  let exposure =
    match set.config with
    | Some config -> config.exposure
    | None -> ""
  in
  let metadata = ref [] in
  let tools = ref [] in
  let errors = ref [] in
  let available = ref 0 in
  let unavailable = ref 0 in
  List.iter
    (fun (key, view) ->
      if include_server key then begin
        view.reconnect_failed_startup ();
        match view.listed_catalog key.name exposure with
        | Ok (server_tools, meta) ->
            (match meta with
            | Some meta -> metadata := (key, meta) :: !metadata
            | None -> ());
            incr available;
            tools := !tools @ server_tools
        | Error error ->
            incr unavailable;
            errors := (key, error) :: !errors
      end)
    set.servers;
  let tools =
    set.normalize_tools !tools set.prefix_mcp_tool_names
      set.non_prefixed_mcp_tool_servers exposure
  in
  set.trace_event "built MCP tool list"
    [
      ("available_server_count", string_of_int !available);
      ("unavailable_server_count", string_of_int !unavailable);
      ("tool_count", string_of_int (List.length tools));
    ];
  (tools, List.rev !errors, List.rev !metadata)

let list_tools_with_errors set include_server =
  let tools, errors, _ = list_catalogs_with_errors set include_server in
  (tools, errors)

let list_all_tools set = fst (list_tools_with_errors set (fun _ -> true))

(* early_apps_discovery is defined with resources below; the
   inventory wait needs it, so it is forward-declared through
   this reference-free duplicate of its decision. *)
let early_apps_discovery_view set =
  match set.config with
  | Some config when config.apps_early_resource_discovery -> (
      match server set (unscoped codex_apps_mcp_server_name) with
      | Some view
        when view.initialized_apps_present
             && not view.startup_complete ->
          Some view
      | _ -> None)
  | _ -> None

let begin_apps_inventory_wait set =
  match early_apps_discovery_view set with
  | None -> None
  | Some connection ->
      if
        connection.startup_dormant
        || connection.has_cached_tools ()
      then None
      else
        match set.config with
        | None -> None
        | Some config ->
            (* Binding normally waits for all servers
               concurrently. *)
            let grace = config.optional_mcp_startup_grace in
            if grace <> 0.0 then
              List.iter
                (fun (key, view) ->
                  if
                    key.name <> codex_apps_mcp_server_name
                    && (not view.startup_complete)
                    && (not view.startup_dormant)
                    && (not (is_required set key))
                    && Option.is_none (view.cached_tool_revision ())
                  then view.optional_startup_deadline grace)
                set.servers;
            Some connection

let capture_binding_for_model set model config plugins_available
    required_servers required_plugins =
  let catalog_log_enabled = set.catalog_log_enabled in
  let product_sku =
    match
      set.bounded_product_sku
        (Some
           (Option.value config.apps_mcp_product_sku
              ~default:default_codex_apps_mcp_product_sku))
    with
    | Some sku -> sku
    | None -> "unknown"
  in
  let grace = config.optional_mcp_startup_grace in
  let server_snapshots =
    List.map
      (fun (key, view) ->
        ( key,
          view,
          view.wait_for_binding_startup required_servers
            required_plugins grace ))
      set.servers
  in
  let server_results =
    List.filter_map
      (fun (key, view, cached_tools) ->
        let startup_pending = not view.startup_complete in
        (* A transient Apps startup failure must not remove
           functions already discovered by the model. *)
        view.reconnect_failed_startup ();
        let accepts_cached_catalog =
          view.startup_readiness = Catalog
          || (view.is_codex_apps_mcp_server
              && not view.cancel_cancelled)
        in
        let cached_tools =
          if
            startup_pending
            || (accepts_cached_catalog
                && Option.is_none (view.ready_client ()))
          then view.cached_startup_tools cached_tools
          else None
        in
        let outcome =
          match cached_tools with
          | Some tools -> Some (None, tools, "cached")
          | None ->
              if
                startup_pending
                && key.name <> codex_apps_mcp_server_name
                && not
                     (accepts_cached_catalog && is_required set key)
              then begin
                (match view.startup_warning_emitted with
                | Some emitted when not !emitted ->
                    emitted := true;
                    (* warn!(target: "codex_mcp_startup",
                       server_name = ?name, reason = ...,
                       "MCP server unavailable"), once only *)
                    set.trace_event "warn"
                      [
                        ("target", "codex_mcp_startup");
                        ("server_name", key.name);
                        ( "reason",
                          "startup still pending; omitted from this \
                           turn" );
                        ("message", "MCP server unavailable");
                      ]
                | _ -> ());
                None
              end
              else
                match view.client () with
                | Error _ ->
                    (* trace!(server_name = %server_name,
                       "omitting MCP server ...") *)
                    set.trace_event "trace"
                      [
                        ("server_name", display_key key);
                        ( "message",
                          "omitting MCP server without an exact \
                           ready client" );
                      ];
                    None
                | Ok client ->
                    let raw_name =
                      match config.catalog_server key with
                      | Some registration -> registration.raw_name
                      | None -> key.name
                    in
                    view.refresh_notified_catalog raw_name client;
                    client.tool_timeout <- view.tool_timeout;
                    Some
                      ( Some (client, client.snapshot),
                        client.snapshot.tools,
                        "live" )
        in
        match outcome with
        | None -> None
        | Some (client, server_tools, catalog_source) ->
            (* Keep the original definition on a transient
               failure; don't memoize that fallback as a
               successful model switch. *)
            let cacheable = ref true in
            let server_tools =
              match model with
              | Some model
                when key.name = codex_apps_mcp_server_name -> (
                  match view.select_search_tools model server_tools with
                  | Ok tools -> tools
                  | Error error ->
                      set.trace_event "warn"
                        [
                          ( "message",
                            "keeping current Search tools after \
                             discovery failure: " ^ error );
                        ];
                      cacheable := false;
                      server_tools)
              | _ -> server_tools
            in
            if Option.is_none client then
              List.iter
                (fun tool -> tool.read_only_hint <- None)
                server_tools;
            if catalog_log_enabled then begin
              let plugin_id = plugin_id_for_server set key in
              let server_kind =
                if key.name = codex_apps_mcp_server_name then
                  "codex_apps"
                else if Option.is_some plugin_id then "plugin"
                else "configured"
              in
              set.trace_event "mcp.binding_catalog"
                [
                  ("product_sku", product_sku);
                  ("server_kind", server_kind);
                  ("plugin_id", Option.value plugin_id ~default:"");
                  ("catalog_source", catalog_source);
                  ( "tool_count",
                    string_of_int (List.length server_tools) );
                  ( "message",
                    "MCP binding catalog materialized" );
                ]
            end;
            let server_tools =
              view.prepare_tools_for_model server_tools config.exposure
            in
            Some (key, client, server_tools, !cacheable))
      server_snapshots
  in
  let cacheable = ref true in
  let clients = ref [] in
  let listed_tools = ref [] in
  List.iter
    (fun (key, client, server_tools, server_cacheable) ->
      cacheable := !cacheable && server_cacheable;
      (match client with
      | Some pair -> clients := (key, pair) :: !clients
      | None -> ());
      listed_tools := !listed_tools @ server_tools)
    server_results;
  let listed_tools =
    set.normalize_tools !listed_tools set.prefix_mcp_tool_names
      set.non_prefixed_mcp_tool_servers config.exposure
  in
  let tools = ref [] in
  let pending_calls = ref [] in
  List.iter
    (fun tool ->
      let model_visible = tool.model_visible in
      if not (List.mem_assoc tool.server_key !clients) then begin
        if model_visible then tools := !tools @ [ tool ]
      end
      else if
        Option.is_none
          (config.permission_profile_for_server tool.server_key)
      then
        set.trace_event
          "omitting MCP tool without an exact ready client"
          [
            ("server_name", tool.server_key.name);
            ("tool_name", tool.tool_name);
          ]
      else begin
        let pending =
          if model_visible then begin
            let index = List.length !tools in
            tools := !tools @ [ tool ];
            Binding_catalog index
          end
          else Owned tool
        in
        pending_calls := !pending_calls @ [ pending ]
      end)
    listed_tools;
  let catalog = { tools = !tools; calls = [] } in
  let calls = ref [] in
  List.iter
    (fun pending ->
      let tool = prepared_tool_info_get catalog pending in
      let key = tool.server_key in
      if Option.is_some (config.permission_source_for_server key) then begin
        let existing =
          Option.value (List.assoc_opt key !calls) ~default:[]
        in
        calls :=
          (key, existing @ [ (tool.tool_name, pending) ])
          :: List.remove_assoc key !calls
      end)
    !pending_calls;
  let catalog = { catalog with calls = !calls } in
  ( set.bind_catalog catalog !clients config plugins_available,
    !cacheable )

let rebind_catalog set catalog revisions config plugins_available
    required_servers required_plugins =
  let rec collect clients = function
    | [] -> Some clients
    | (key, revision) :: rest -> (
        match revision with
        | Cached _ -> collect clients rest
        | Ready ready -> (
            match server set key with
            | None -> None
            | Some view -> (
                match view.ready_client () with
                | None -> None
                | Some client ->
                    if client.catalog_id <> ready.catalog_id then None
                    else
                      let snapshot = client.snapshot in
                      (* A notification invalidates the listing
                         before a refresh advances its revision. *)
                      if
                        snapshot.revision <> ready.revision
                        || view.has_pending_tool_list_change client
                      then None
                      else begin
                        client.tool_timeout <- view.tool_timeout;
                        collect
                          ((key, (client, snapshot)) :: clients)
                          rest
                      end)))
  in
  match collect [] revisions with
  | None -> None
  | Some clients ->
      if
        List.exists
          (fun (key, _) ->
            (not (List.mem_assoc key clients))
            || Option.is_none
                 (config.permission_source_for_server key))
          catalog.calls
      then None
      else
        let binding =
          set.bind_catalog catalog clients config plugins_available
        in
        (* A pending list change leaves the raw revision
           untouched until discovery; also recheck servers
           that only had cached declarations. *)
        match
          stable_catalog_revisions set required_servers
            required_plugins
        with
        | Some current when current = revisions -> Some binding
        | _ -> None

let prepare_call_for_tool set config advertised_tool =
  let server_name = advertised_tool.server_key.name in
  let unavailable = advertised_tool.unavailable_error in
  match server set advertised_tool.server_key with
  | None -> Error unavailable
  | Some view ->
      if not (view.tool_filter_allows advertised_tool.tool_name) then
        Error unavailable
      else
        (* Recovery belongs to readiness, before the caller
           acquires the tool execution lock. *)
        match view.client () with
        | Error _ ->
            (* tracing::error!(server = %server_key,
               tool = ?tool, "MCP tool call failed during
               startup") *)
            set.trace_event "error"
              [
                ("server", server_name);
                ("tool", advertised_tool.tool_name);
                ("message", "MCP tool call failed during startup");
              ];
            Error
              (Printf.sprintf "Could not start MCP server `%s`"
                 server_name)
        | Ok client ->
            client.tool_timeout <- view.tool_timeout;
            let snapshot = client.snapshot in
            match
              List.find_opt
                (fun tool ->
                  tool.server_key.name = server_name
                  && tool.tool_name = advertised_tool.tool_name
                  && tool.connector_id = advertised_tool.connector_id)
                snapshot.tools
            with
            | None -> Error unavailable
            | Some current_tool -> (
                let prepared =
                  view.prepare_tools_for_model [ current_tool ]
                    config.exposure
                in
                match prepared with
                | [ tool_info ] when tool_info.model_visible ->
                    (* Preserve the globally normalized identity
                       advertised to the model, while taking
                       schema/annotations/approval metadata from
                       the current catalog. *)
                    tool_info.callable_namespace <-
                      advertised_tool.callable_namespace;
                    tool_info.callable_name <-
                      advertised_tool.callable_name;
                    (match
                       set.prepare_call tool_info client config
                         snapshot
                     with
                    | Some call -> Ok call
                    | None -> Error unavailable)
                | _ -> Error unavailable)

let prepare_app_hook_call set config tool =
  let key = unscoped codex_apps_mcp_server_name in
  match validate_tool_call set key tool with
  | Error error -> Error error
  | Ok () -> (
      match server set key with
      | None -> Error "Apps runtime is unavailable"
      | Some view -> (
          match view.client () with
          | Error _ -> Error "Could not start Apps server"
          | Ok client ->
              view.refresh_notified_catalog
                codex_apps_mcp_server_name client;
              client.tool_timeout <- view.tool_timeout;
              let snapshot = client.snapshot in
              let matches =
                List.filter
                  (fun info -> info.tool_name = tool)
                  snapshot.tools
              in
              match matches with
              | [] -> Error "App hook tool is unavailable"
              | _ :: _ :: _ -> Error "App hook tool name is ambiguous"
              | [ info ] -> (
                  let tools =
                    view.prepare_tools_for_model [ info ]
                      config.exposure
                  in
                  let tools =
                    set.normalize_tools tools
                      set.prefix_mcp_tool_names
                      set.non_prefixed_mcp_tool_servers config.exposure
                  in
                  match List.rev tools with
                  | [] -> Error "App hook tool is unavailable"
                  | info :: _ -> (
                      match
                        set.prepare_call info client config snapshot
                      with
                      | Some call -> Ok call
                      | None -> Error "App hook tool is unavailable"))))

type apps_tool_snapshot = {
  snapshot_tools : tool_info list;
  model_visible_tool_names : string list;
}

let refresh_codex_apps_client_catalog set config validate =
  let refresh_start = set.now () in
  let key = unscoped codex_apps_mcp_server_name in
  match server set key with
  | None ->
      Error
        (Printf.sprintf "unknown MCP server '%s'"
           codex_apps_mcp_server_name)
  | Some view -> (
      match set.refresh_codex_apps_tool_catalog validate with
      | Error error -> Error error
      | Ok None -> Ok None
      | Ok (Some (tools, _)) ->
          let server_has_permission =
            Option.is_some (config.permission_profile_for_server key)
          in
          let model_visible_tool_names =
            List.filter_map
              (fun tool ->
                if
                  server_has_permission
                  && view.tool_filter_allows tool.tool_name
                  && set.allows_connector_id tool.connector_id
                  && tool.model_visible
                then Some tool.tool_name
                else None)
              tools
          in
          set.emit_duration codex_apps_refresh_duration_metric
            (set.now () -. refresh_start)
            [ ("path", "legacy"); ("trigger", "explicit") ];
          Ok
            (Some
               { snapshot_tools = tools; model_visible_tool_names }))

let refresh_codex_apps_tools_for_discovery set =
  let refresh_start = set.now () in
  let key = unscoped codex_apps_mcp_server_name in
  match server set key with
  | None ->
      Error
        (Printf.sprintf "unknown MCP server '%s'"
           codex_apps_mcp_server_name)
  | Some view -> (
      match
        set.refresh_codex_apps_tool_catalog (fun () -> true)
      with
      | Error error -> Error error
      | Ok None -> Error "Apps discovery refresh skipped publication"
      | Ok (Some (_, tools)) ->
          let exposure =
            match set.config with
            | Some config -> config.exposure
            | None -> ""
          in
          let tools = view.prepare_tools_for_model tools exposure in
          let tools =
            set.normalize_tools tools set.prefix_mcp_tool_names
              set.non_prefixed_mcp_tool_servers exposure
          in
          set.emit_duration codex_apps_refresh_duration_metric
            (set.now () -. refresh_start)
            [ ("path", "legacy"); ("trigger", "explicit") ];
          Ok tools)

let apps_tools_from_mcp_client set =
  let key = unscoped codex_apps_mcp_server_name in
  match server set key with
  | Some view
    when (match view.apps_cache_shares_account_snapshot with
         | None -> true
         | Some shares -> not shares) -> (
      match view.ready_client () with
      | Some client -> client.snapshot.tools
      | None -> [])
  | _ -> []

(* ============ connection_manager/startup.rs ============ *)

(* Makes ChatGPT authentication available to servers that
   explicitly opt in. *)
let chatgpt_auth_provider_for_server config chatgpt_auth_provider =
  if config.auth <> Chat_gpt || not config.is_local_environment then
    None
  else chatgpt_auth_provider

let should_share_codex_apps_tools_cache server_name
    uses_env_bearer_token =
  server_name = codex_apps_mcp_server_name
  && not uses_env_bearer_token

type startup_update_event = { event_id : string; update : string }

let emit_update submit_id send update =
  match send { event_id = submit_id; update } with
  | Ok () -> Ok ()
  | Error error -> Error error

type login_requirement = Login | Reauthentication

type auth_state =
  | Logged_out of login_requirement
  | OAuth
  | Unsupported
  | Unknown
  | Bearer_token

type startup_failure_reason = Reauthentication_required

let mcp_startup_failure_reason auth_state error =
  if not (startup_error_is_authentication_required error) then None
  else
    match error with
    | Failed { ema_authentication_required = true; _ } ->
        Some Reauthentication_required
    | _ -> (
        match auth_state with
        | Some (Logged_out Reauthentication) | Some OAuth ->
            Some Reauthentication_required
        | Some
            ( Unsupported | Unknown | Logged_out Login
            | Bearer_token )
        | None ->
            None)

let mcp_init_error_display server_name config error reason =
  let server_key =
    if
      server_name <> ""
      && String.for_all
           (fun c ->
             (c >= 'a' && c <= 'z')
             || (c >= 'A' && c <= 'Z')
             || (c >= '0' && c <= '9')
             || c = '_' || c = '-')
           server_name
    then server_name
    else Json.to_string (Json.String server_name)
  in
  let github_pat_case =
    match config with
    | Some config -> (
        match config.transport with
        | Streamable_http { url; bearer_token_env_var; http_headers; _ }
          ->
            url = "https://api.githubcopilot.com/mcp/"
            && Option.is_none bearer_token_env_var
            && (match http_headers with
               | None -> true
               | Some headers -> headers = [])
        | Stdio -> false)
    | None -> false
  in
  if github_pat_case then
    Printf.sprintf
      "GitHub MCP does not support OAuth. Log in by adding a \
       personal access token \
       (https://github.com/settings/personal-access-tokens) to your \
       environment and config.toml:\n\
       [mcp_servers.%s]\n\
       bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
      server_key
  else if startup_error_is_authentication_required error then
    let recovery_hint =
      match config with
      | Some config when config.auth = Ema_auth ->
          "Sign in to your enterprise provider in Codex, then start \
           a new thread."
      | Some config when not config.is_local_environment ->
          "Use your client's MCP OAuth sign-in flow."
      | _ -> Printf.sprintf "Run `codex mcp login %s`." server_name
    in
    let auth_status =
      match reason with
      | Some Reauthentication_required ->
          "requires OAuth reauthentication"
      | None -> "is not logged in"
    in
    Printf.sprintf "The %s MCP server %s. %s" server_name auth_status
      recovery_hint
  else if
    match error with
    | Failed { error = message; _ } ->
        contains_sub message "request timed out"
        || contains_sub message "timed out handshaking with MCP server"
        || contains_sub message "MCP client startup timed out"
    | Cancelled -> false
  then
    let startup_timeout_secs =
      match config with
      | Some config ->
          Option.value config.startup_timeout_sec
            ~default:default_startup_timeout_secs
      | None -> default_startup_timeout_secs
    in
    Printf.sprintf
      "MCP client for `%s` timed out after %d seconds. Add or \
       adjust `startup_timeout_sec` in your config.toml:\n\
       [mcp_servers.%s]\n\
       startup_timeout_sec = XX"
      server_name
      (int_of_float startup_timeout_secs)
      server_key
  else
    Printf.sprintf "MCP client for `%s` failed to start: %s"
      server_name (startup_error_display error)

(* ============ connection_manager/resources.rs ============ *)

let early_apps_discovery set =
  Option.map
    (fun view -> (view, view.tool_timeout))
    (early_apps_discovery_view set)

let client_for_key set key =
  match server set key with
  | None ->
      Error
        (Printf.sprintf "unknown MCP server '%s'" (display_key key))
  | Some view -> (
      match view.client () with
      | Ok client -> Ok (client, view.tool_timeout)
      | Error _ ->
          (* tracing::error!(server = %key, "MCP resource
             operation failed during startup") *)
          set.trace_event "error"
            [
              ("server", display_key key);
              ( "message",
                "MCP resource operation failed during startup" );
            ];
          Error "failed to get client")

let client_by_name set name =
  match set.resolve_server_name name with
  | None -> Error (Printf.sprintf "unknown MCP server '%s'" name)
  | Some key -> client_for_key set key

(* The initialized-client wait: biased select, the ready
   client arm wins when both are complete; otherwise the
   initialized transport; the startup timeout bounds both. *)
let initialized_apps_client view ~ready_outcome ~initialized_client =
  if not view.initialized_apps_present then
    Error "Apps discovery is disabled"
  else
    match ready_outcome () with
    | Some (Ok client_id) -> Ok client_id
    | Some (Error error) -> Error (startup_error_display error)
    | None -> (
        match initialized_client () with
        | Some client_id -> Ok client_id
        | None ->
            Error "timed out waiting for the initialized Apps client")

(* Borrows the authenticated transport while startup owns its
   inventory.  Discard the page if startup fails or the
   runtime replaces its connection, auth scope, or resource
   generation.  Keys are opaque equality tokens supplied by
   the runtime; connection identity is the int id. *)
let with_early_apps_client view ~auth_cache_key ~resource_cache_key
    ~initialized_client ~cancelled ~client_outcome ~request timeout =
  let auth = auth_cache_key () in
  match resource_cache_key () with
  | None -> Error "Apps registration was removed"
  | Some key ->
      if fst key <> view.connection_id then
        Error "Apps connection was replaced"
      else
        match initialized_client () with
        | Error error -> Error error
        | Ok client_id ->
            (* biased select: cancellation, then a startup
               failure, then the request *)
            let outcome =
              if cancelled () then Error "Apps startup cancelled"
              else
                match client_outcome () with
                | Some (Error error) ->
                    Error (startup_error_display error)
                | _ -> request client_id timeout
            in
            (match outcome with
            | Error error -> Error error
            | Ok response ->
                if
                  resource_cache_key () = Some key
                  && auth_cache_key () = auth
                then Ok response
                else
                  Error
                    "Apps connection changed during catalog \
                     discovery")

(* ============ connection_manager/status.rs ============ *)

let has_failed_startup_for_retry set =
  List.exists
    (fun (_, view) ->
      (* Apps manages its own reconnects.  Leave pending
         handshakes alone. *)
      (not view.startup_reconnect_present)
      && (not view.cancel_cancelled)
      &&
      match view.peek () with
      | Some (Error (Failed _ as error)) ->
          not (startup_error_is_authentication_required error)
      | _ -> false)
    set.servers

(* The snapshot reader can await a startup the thread already
   requested.  Leave deferred clients that haven't been
   requested alone. *)
let has_reusable_status_catalog set key requested_store =
  match server set key with
  | None -> false
  | Some view ->
      (match view.identity with
      | Some identity ->
          identity.has_fixed_status_credentials requested_store
      | None -> false)
      &&
      match view_status view with
      | Connected | Starting -> true
      | _ -> false

let connection_statuses set =
  let statuses =
    List.map (fun key -> (key, Disabled)) set.disabled_servers
  in
  List.fold_left
    (fun statuses (key, view) ->
      (key, view_status view) :: List.remove_assoc key statuses)
    statuses set.servers

(* ============ connection_manager/network_policy.rs ============ *)

(* Adds negotiated policy metadata using the same publication
   as the MCP call.  Mutable grants are captured once, when
   an attempt first needs them, and the snapshot (or its
   error) is kept through recovery. *)
let network_policy_meta_for_call set client permission_profile
    environment_id meta =
  let meta =
    match meta with
    | Some (Json.Object fields) ->
        Some
          (Json.Object
             (List.remove_assoc mcp_network_policy_meta_capability
                fields))
    | other -> other
  in
  let policy = ref None in
  fun experimental_keys ->
    if
      client.client_supports_network_policy_meta_capability
      && List.mem mcp_network_policy_meta_capability experimental_keys
    then
      let policy =
        match !policy with
        | Some cached -> cached
        | None ->
            let computed =
              match set.network_policy_metadata with
              | None ->
                  Error
                    "MCP network policy metadata source is \
                     unavailable"
              | Some provider -> (
                  match permission_profile with
                  | None ->
                      Error
                        "MCP server has no captured permission \
                         authority"
                  | Some profile -> (
                      match provider profile environment_id with
                      | Ok metadata ->
                          Ok
                            (network_policy_metadata_to_json
                               metadata)
                      | Error error -> Error error))
            in
            policy := Some computed;
            computed
      in
      match policy with
      | Error error -> Error error
      | Ok policy -> (
          match meta with
          | None ->
              Ok
                (Some
                   (Json.Object
                      [ (mcp_network_policy_meta_capability, policy) ]))
          | Some (Json.Object fields) ->
              Ok
                (Some
                   (Json.Object
                      ((mcp_network_policy_meta_capability, policy)
                      :: List.remove_assoc
                           mcp_network_policy_meta_capability fields)))
          | Some _ ->
              Error "MCP request metadata must be an object")
    else Ok meta

(* ============ connection_manager/required.rs ============ *)

let startup_outcome_error_message = function
  | Cancelled -> "MCP startup cancelled"
  | Failed { error; _ } -> error

(* Waits for required servers unless their readiness policy
   accepts a cached catalog. *)
let validate_required_servers set =
  record_startup_readiness set "required_startup" [] [];
  let failures =
    List.filter_map
      (fun key ->
        match server set key with
        | None ->
            Some
              ( key.name,
                Printf.sprintf
                  "required MCP server `%s` was not initialized"
                  (display_key key) )
        | Some view ->
            if
              view.allows_cached_startup
              && Option.is_some (view.cached_startup_tools None)
            then None
            else
              match view.client () with
              | Ok _ -> None
              | Error error ->
                  Some
                    (key.name, startup_outcome_error_message error))
      set.required_servers
  in
  if failures = [] then Ok ()
  else
    let details =
      String.concat "; "
        (List.map
           (fun (server_name, error) ->
             Printf.sprintf "%s: %s" server_name error)
           failures)
    in
    Error
      (Printf.sprintf "required MCP servers failed to initialize: %s"
         details)

(* ============ client_tool_catalog.rs ============ *)

type client_tool_catalog = {
  (* current.write().await; the returned function is the
     Drop guard releasing the write lock *)
  acquire_write : unit -> unit -> unit;
}

let block_catalog_reads catalog = catalog.acquire_write ()

(* ============ connection_pool.rs ============ *)

type shutdown_tasks = { close : unit -> unit; wait : unit -> unit }

type connection_slot_handle = {
  shutdown_tasks : shutdown_tasks option;
}

let wait_for_shutdown slot =
  match slot.shutdown_tasks with
  | Some tasks ->
      tasks.close ();
      tasks.wait ()
  | None -> ()

type server_lease = { lease_id : string }

type connection_sharing =
  | Shared of server_lease option
  | Private_sharing

let server_lease = function
  | Shared lease -> lease
  | Private_sharing -> None
