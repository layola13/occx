(* Completeness deepening round 32 (appserver round 31 dispatch):
   executable semantic transcription of the decision core behind
   50 of the 58 blocked codex-mcp/src/connection_manager_tests.rs
   census entries.  The remaining 8 entries assert live
   concurrency/races (concurrent authority updates, concurrent
   catalog resolution, shared reconnect under concurrent listing,
   shutdown surviving caller abort, reconciliation notification
   interleavings, hard-refresh cache race, broadcast calls running
   across a publication) and stay blocked in the census registry.

   Upstream sources (openai/codex 52baeae):
   - codex-mcp/src/connection_manager.rs (+ status.rs,
     tool_catalog.rs, resources.rs)
   - codex-mcp/src/tool_catalog_cache.rs
   - codex-mcp/src/client_tool_catalog.rs
   - codex-mcp/src/elicitation.rs (router + authority snapshot)
   - codex-mcp/src/rmcp_client.rs (reconnect, pagination,
     prepared-call timeout, shutdown)
   - codex-mcp/src/server.rs / mcp.rs (auth provider selection,
     executor-owned authorization, host command gating)

   Host/live effects are injected: the clock is an explicit
   millisecond counter (mirroring tokio paused time), a pending
   startup completes at a stated ready-at instant with a stated
   outcome, reconnect attempts are counted against the upstream
   backoff, and catalog/cache publication goes through the same
   generation checks as upstream.  Live MCP transports, executor
   processes, OAuth stores and the shared Apps backend stay behind
   these decisions.  ococ overlap (JSON framing) is registered
   only; no ococ code is linked or copied. *)

let transcribed_modules =
  [
    "codex-mcp/src/connection_manager.rs";
    "codex-mcp/src/connection_manager/status.rs";
    "codex-mcp/src/connection_manager/tool_catalog.rs";
    "codex-mcp/src/connection_manager/resources.rs";
    "codex-mcp/src/tool_catalog_cache.rs";
    "codex-mcp/src/client_tool_catalog.rs";
    "codex-mcp/src/elicitation.rs";
    "codex-mcp/src/rmcp_client.rs";
    "codex-mcp/src/server.rs";
    "codex-mcp/src/mcp.rs";
  ]

let codex_apps_server_name = "codex_apps"
let reconnect_initial_backoff_ms = 1000
let tool_catalog_cache_ttl_ms = 30 * 60 * 1000
let tool_catalog_cache_capacity = 32
let default_optional_startup_grace_ms = 1000

(* ---------- tools ---------- *)

type tool = {
  server_name : string;
  name : string;
  callable_namespace : string;
  callable_name : string;
  connector_id : string option;
  (* None once a catalog is cached: annotations drive approval and
     parallelism, so only the live connection may supply them. *)
  read_only_hint : bool option;
  model_visible : bool;
  supports_parallel_tool_calls : bool;
  server_origin : string option;
}

let make_tool ~server_name ~name =
  {
    server_name;
    name;
    callable_namespace = server_name;
    callable_name = name;
    connector_id = None;
    read_only_hint = Some false;
    model_visible = true;
    supports_parallel_tool_calls = false;
    server_origin = None;
  }

let canonical_name tool = (tool.callable_namespace, tool.callable_name)

(* normalize_tools_for_model_with_prefix: legacy prefixing renames
   the callable namespace to mcp__<server>; without the prefix the
   canonical namespace is the server name itself. *)
let normalize_tools ~prefix tools =
  List.map
    (fun tool ->
      if prefix then
        { tool with callable_namespace = "mcp__" ^ tool.server_name }
      else { tool with callable_namespace = tool.server_name })
    tools

(* ---------- tool catalog cache (tool_catalog_cache.rs) ---------- *)

type cache_entry = {
  mutable snapshot : (tool list * int) option; (* tools, published_at ms *)
  mutable disabled_by_server : bool;
  mutable last_catalog_generation : int;
  mutable last_modern_discovery_generation : int;
  mutable next_fetch_generation : int;
  mutable optional_deadline : (int * int) option; (* grace, deadline *)
}

type cache_context = {
  entry : cache_entry;
  track_tool_list_changes : bool;
  before_stdio_discovery : bool;
  (* Revision carried by the snapshot; None = published without
     notification tracking. *)
  mutable snapshot_revision : int option;
}

let new_cache_entry () =
  {
    snapshot = None;
    disabled_by_server = false;
    last_catalog_generation = 0;
    last_modern_discovery_generation = 0;
    next_fetch_generation = 0;
    optional_deadline = None;
  }

let cache_context entry =
  {
    entry;
    track_tool_list_changes = false;
    before_stdio_discovery = false;
    snapshot_revision = None;
  }

(* ToolCatalogIdentity::new exclusions, in upstream order: an HTTP
   headers helper is a dynamic credential identity; OAuth/scopes/
   resource and ChatGPT auth without explicit authorization cannot
   be represented; unmarked DiscoverLocalStdio helpers and
   remote-sourced env vars bypass the stdio cache. *)
type cache_config = {
  is_http : bool;
  http_headers_helper : bool;
  has_oauth : bool;
  has_scopes : bool;
  has_oauth_resource : bool;
  auth_chatgpt : bool;
  explicit_authorization : bool;
  oauth_credentials_present : bool;
  discover_local_stdio : bool;
  remote_sourced_env_var : bool;
}

let cache_context_allowed config =
  if config.is_http then
    (not config.http_headers_helper)
    && (not config.has_oauth)
    && (not config.has_scopes)
    && (not config.has_oauth_resource)
    && not (config.auth_chatgpt && not config.explicit_authorization)
    && not
         ((not config.explicit_authorization)
         && config.oauth_credentials_present)
  else
    (not config.discover_local_stdio) && not config.remote_sourced_env_var

let begin_fetch context =
  context.entry.next_fetch_generation <-
    context.entry.next_fetch_generation + 1;
  context.entry.next_fetch_generation

let accepts_snapshot context =
  if
    context.before_stdio_discovery
    && context.entry.last_modern_discovery_generation
       > context.entry.last_catalog_generation
  then false
  else
    match context.snapshot_revision with
    | None -> not context.track_tool_list_changes
    | Some revision -> revision = 0

let publish_if_newest context ~now ~generation tools =
  let entry = context.entry in
  if entry.disabled_by_server || generation <= entry.last_catalog_generation
  then ()
  else begin
    entry.last_catalog_generation <- generation;
    entry.optional_deadline <- None;
    let sanitized =
      List.map (fun tool -> { tool with read_only_hint = None }) tools
    in
    entry.snapshot <- Some (sanitized, now)
  end

let disable_cache context =
  context.entry.disabled_by_server <- true;
  context.entry.snapshot <- None

let record_modern_stdio_discovery context ~generation =
  let entry = context.entry in
  if
    generation
    > max entry.last_catalog_generation
        entry.last_modern_discovery_generation
  then begin
    entry.last_modern_discovery_generation <- generation;
    entry.optional_deadline <- None
  end

(* current_catalog_or: opt-out (disabled, or a snapshot this context
   cannot accept) drops even the capture fallback; expiry retains
   the fallback captured before the wait. *)
let current_tools_or context ~now ~fallback =
  let entry = context.entry in
  if entry.disabled_by_server then None
  else
    match entry.snapshot with
    | Some _ when not (accepts_snapshot context) -> None
    | Some (tools, published_at)
      when now - published_at <= tool_catalog_cache_ttl_ms ->
        Some tools
    | _ -> fallback

let cache_has_tools context ~now =
  match current_tools_or context ~now ~fallback:None with
  | Some (_ :: _) -> true
  | _ -> false

let cache_current_revision context ~now ~accepts =
  let entry = context.entry in
  match entry.snapshot with
  | Some (tools, published_at)
    when (not entry.disabled_by_server)
         && accepts_snapshot context
         && tools <> []
         && now - published_at <= tool_catalog_cache_ttl_ms
         && accepts tools ->
      Some entry.last_catalog_generation
  | _ -> None

(* optional_startup_deadline: a shared deadline survives across
   connection sets for the same grace; a changed grace installs a
   fresh deadline; a usable snapshot (or opt-out) never installs
   one, so publishing must not resurrect a stale deadline. *)
let cache_optional_deadline context ~now ~default_deadline ~grace =
  let entry = context.entry in
  let usable_snapshot =
    match entry.snapshot with
    | Some (_, published_at) ->
        accepts_snapshot context
        && now - published_at <= tool_catalog_cache_ttl_ms
    | None -> false
  in
  if entry.disabled_by_server || usable_snapshot then default_deadline
  else
    match entry.optional_deadline with
    | Some (stored_grace, deadline) when stored_grace = grace -> deadline
    | _ ->
        entry.optional_deadline <- Some (grace, default_deadline);
        default_deadline

(* ---------- shared Apps snapshot ---------- *)

(* ConnectorRuntimeManager::context is None without a shared
   snapshot; list_all_tools only exposes the shared write tool
   when discovery is writable (not read-only) and shared. *)
let shared_snapshot_tools ~shared ~read_only ~cached =
  if shared && not read_only then cached else []

(* An ordinary extension named codex_apps never receives the
   host-owned Apps cache context, and uses its own protocol mode
   (or Legacy), never the hosted default. *)
type protocol_mode = Legacy | V20260728 | Discover_local_stdio

type server_source = Hosted_apps | Extension | Config | Plugin

let protocol_mode_for ~source ~generic_mode ~hosted_mode ~extension_mode =
  match source with
  | Hosted_apps -> hosted_mode
  | Extension -> Option.value extension_mode ~default:Legacy
  | Config | Plugin -> generic_mode

let receives_host_apps_cache ~source ~server_name =
  source = Hosted_apps && server_name = codex_apps_server_name

(* Resource-template listings skip only hosted Apps; an extension
   with the same name still lists its templates. *)
let resource_templates_for ~source ~templates =
  match source with Hosted_apps -> [] | _ -> templates

(* ---------- connection set ---------- *)

type startup_outcome =
  | Ready of tool list
  | Failed of { error : string; auth_required : bool }
  | Cancelled

type server_state =
  | Dormant
  | Pending of { ready_at : int option; outcome : startup_outcome }
  | Settled of startup_outcome

type server = {
  name : string;
  environment_id : string;
  source : server_source;
  mutable state : server_state;
  mutable startup_complete : bool;
  mutable cancelled : bool;
  is_apps : bool;
  required : bool;
  readiness_catalog : bool;
  mutable cache : cache_context option;
  (* Shared Apps cache tools, when this client holds the context. *)
  mutable apps_cache : tool list option;
  mutable apps_cache_empty_shared : bool;
  mutable warning_emitted : bool;
  mutable view_deadline : int option;
  mutable startup_retries : int;
  plugin_id : string option;
  selected_plugin : bool;
  has_permission : bool;
  supports_parallel : bool;
  origin : string option;
  mutable cached_server_info : string option;
  mutable reconnect_attempts : int;
  mutable next_reconnect_at : int;
  mutable reconnect_outcome : startup_outcome;
  has_reconnect : bool;
  mutable protocol_mode : protocol_mode;
  is_stdio : bool;
  is_local_environment : bool;
  has_connection_slot : bool;
  mutable startup_triggered : bool;
  fixed_status_credentials : bool;
}

let make_server ~name =
  {
    name;
    environment_id = "local";
    source = Config;
    state = Dormant;
    startup_complete = false;
    cancelled = false;
    is_apps = name = codex_apps_server_name;
    required = false;
    readiness_catalog = false;
    cache = None;
    apps_cache = None;
    apps_cache_empty_shared = false;
    warning_emitted = false;
    view_deadline = None;
    startup_retries = 0;
    plugin_id = None;
    selected_plugin = false;
    has_permission = true;
    supports_parallel = false;
    origin = None;
    cached_server_info = None;
    reconnect_attempts = 0;
    next_reconnect_at = 0;
    reconnect_outcome = Cancelled;
    has_reconnect = false;
    protocol_mode = Legacy;
    is_stdio = false;
    is_local_environment = true;
    has_connection_slot = false;
    startup_triggered = false;
    fixed_status_credentials = false;
  }

type manager = {
  servers : server list;
  disabled : string list;
  prefix : bool;
  grace_ms : int;
  clock : int ref;
}

let make_manager ~prefix ~grace_ms servers =
  { servers; disabled = []; prefix; grace_ms; clock = ref 0 }

let now manager = !(manager.clock)
let advance manager ms = manager.clock := !(manager.clock) + ms

let ready_client_tools server =
  match server.state with
  | Settled (Ready tools) -> Some tools
  | _ -> None

let startup_is_dormant server =
  match server.state with Dormant -> not server.startup_triggered | _ -> false

let allows_cached_startup server =
  server.readiness_catalog || startup_is_dormant server

let accepts_cached_tools server tools =
  server.is_apps
  || if server.readiness_catalog then
       List.exists
         (fun tool -> startup_is_dormant server || tool.model_visible)
         tools
     else tools <> []

(* cached_startup_tools: Apps cache first, then the tool catalog
   cache with the capture fallback; filtered by accepts_cached. *)
let cached_startup_tools manager server ~fallback =
  let from_cache =
    match server.cache with
    | Some context ->
        current_tools_or context ~now:(now manager) ~fallback
    | None -> fallback
  in
  let tools =
    match server.apps_cache with
    | Some (_ :: _ as cached) -> Some cached
    | _ -> from_cache
  in
  match tools with
  | Some tools when accepts_cached_tools server tools -> Some tools
  | _ -> None

let has_cached_tools manager server =
  (match server.apps_cache with Some (_ :: _) -> true | _ -> false)
  ||
  match server.cache with
  | Some context -> cache_has_tools context ~now:(now manager)
  | None -> false

(* optional_startup_deadline (view): dormant servers get a fresh
   now+grace; otherwise the first deadline sticks, and a cache
   context shares it across connection sets until a retry. *)
let optional_deadline manager server =
  let grace = manager.grace_ms in
  let deadline =
    if startup_is_dormant server then now manager + grace
    else
      match server.view_deadline with
      | Some deadline -> deadline
      | None ->
          let deadline = now manager + grace in
          server.view_deadline <- Some deadline;
          deadline
  in
  match server.cache with
  | Some context when server.startup_retries = 0 ->
      cache_optional_deadline context ~now:(now manager)
        ~default_deadline:deadline ~grace
  | _ -> deadline

(* Completing a pending startup is the injected host effect: it
   settles at its ready_at instant with its stated outcome. *)
let settle_pending manager server =
  match server.state with
  | Pending { ready_at; outcome } ->
      (match ready_at with
      | Some at when at > now manager -> manager.clock := at
      | _ -> ());
      server.state <- Settled outcome;
      server.startup_complete <- true;
      outcome
  | Settled outcome -> outcome
  | Dormant ->
      server.startup_triggered <- true;
      Cancelled

(* wait_for_binding_startup, upstream order: already-complete
   returns at once; cached tools that satisfy the wait are kept
   even if they expire during another server's wait; optional
   pending servers are omitted after the shared grace; a disabled
   (zero) grace keeps waiting; required/explicit/plugin/Apps
   without cache must wait. *)
type wait_outcome =
  | Already_complete
  | Cached
  | Timeout_omitted
  | Ready_outcome
  | Error_outcome
  | Cancelled_outcome

let wait_for_binding_startup manager server ~required_servers
    ~required_plugins =
  if server.startup_complete then (Already_complete, None)
  else
    let cached_tools = cached_startup_tools manager server ~fallback:None in
    let has_cached = cached_tools <> None in
    let explicitly_required = List.mem server.name required_servers in
    let plugin_required =
      server.selected_plugin
      &&
      match server.plugin_id with
      | Some plugin -> List.mem plugin required_plugins
      | None -> false
    in
    let must_wait =
      (server.required && ((not (allows_cached_startup server)) || not has_cached))
      || explicitly_required || plugin_required
      || (server.is_apps && not has_cached)
    in
    if (not must_wait) && has_cached then (Cached, cached_tools)
    else if (not must_wait) && manager.grace_ms <> 0 then begin
      let deadline = optional_deadline manager server in
      match server.state with
      | Pending { ready_at = Some at; _ } when at <= deadline ->
          ignore (settle_pending manager server);
          (Ready_outcome, cached_tools)
      | Pending _ ->
          if deadline > now manager then manager.clock := deadline;
          (Timeout_omitted, cached_tools)
      | _ -> (Timeout_omitted, cached_tools)
    end
    else begin
      if not must_wait then begin
        (* Zero grace: record the deadline, then wait anyway. *)
        (match server.cache with
        | Some context ->
            ignore
              (cache_optional_deadline context ~now:(now manager)
                 ~default_deadline:(now manager) ~grace:0)
        | None -> ());
        ignore (settle_pending manager server)
      end;
      match settle_pending manager server with
      | Ready _ -> (Ready_outcome, cached_tools)
      | Failed _ -> (Error_outcome, cached_tools)
      | Cancelled -> (Cancelled_outcome, cached_tools)
    end

(* begin_apps_inventory_wait: optional servers' grace starts
   alongside the first Apps inventory, so inventory time counts
   toward the grace instead of restarting it. *)
let begin_apps_inventory_wait manager =
  match List.find_opt (fun s -> s.is_apps) manager.servers with
  | None -> false
  | Some apps ->
      if startup_is_dormant apps || has_cached_tools manager apps then false
      else begin
        if manager.grace_ms <> 0 then
          List.iter
            (fun server ->
              if
                (not server.is_apps)
                && (not server.startup_complete)
                && (not (startup_is_dormant server))
                && (not server.required)
                && cached_startup_tools manager server ~fallback:None = None
              then ignore (optional_deadline manager server))
            manager.servers;
        true
      end

(* reconnect_failed_startup: only a settled failure with a
   reconnect factory retries, in the background, at most once per
   backoff window; cached tools keep serving meanwhile. *)
let reconnect_failed_startup manager server =
  if
    server.has_reconnect && server.startup_complete
    && now manager >= server.next_reconnect_at
  then
    match server.state with
    | Settled (Failed _) ->
        server.reconnect_attempts <- server.reconnect_attempts + 1;
        server.startup_retries <- server.startup_retries + 1;
        server.next_reconnect_at <-
          now manager + reconnect_initial_backoff_ms;
        server.state <- Settled server.reconnect_outcome;
        true
    | _ -> false
  else false

type binding = {
  tools : tool list;
  cacheable : bool;
  (* (server, tool name) pairs a prepared call may dispatch: only
     live-client tools with permission, never cached-only or
     hidden-collision tools. *)
  callable : (string * string) list;
  warnings : string list;
}

let prepare_tools server tools =
  List.map
    (fun tool ->
      {
        tool with
        supports_parallel_tool_calls = server.supports_parallel;
        server_origin = server.origin;
      })
    tools

(* capture_binding_for_model: wait phase, then catalog phase.
   Cached catalogs clear read_only_hint; a pending non-Apps server
   that is not catalog-required is omitted with a once-only
   warning; a failed Apps search-model switch keeps the current
   tools and marks the binding non-cacheable. *)
let capture_binding manager ~required_servers ~required_plugins
    ~search_switch_fails =
  let snapshots =
    List.map
      (fun server ->
        let _, cached =
          wait_for_binding_startup manager server ~required_servers
            ~required_plugins
        in
        (server, cached))
      manager.servers
  in
  let warnings = ref [] in
  let cacheable = ref true in
  let collected = ref [] in
  List.iter
    (fun (server, wait_cached) ->
      let startup_pending = not server.startup_complete in
      ignore (reconnect_failed_startup manager server);
      let accepts_cached =
        server.readiness_catalog || (server.is_apps && not server.cancelled)
      in
      let cached_tools =
        if
          startup_pending
          || (accepts_cached && ready_client_tools server = None)
        then cached_startup_tools manager server ~fallback:wait_cached
        else None
      in
      match cached_tools with
      | Some tools ->
          if server.is_apps && search_switch_fails then cacheable := false;
          let tools =
            List.map (fun t -> { t with read_only_hint = None }) tools
          in
          collected := (server, prepare_tools server tools, false) :: !collected
      | None ->
          if
            startup_pending && (not server.is_apps)
            && not (accepts_cached && server.required)
          then begin
            if not server.warning_emitted then begin
              server.warning_emitted <- true;
              warnings := server.name :: !warnings
            end
          end
          else
            match ready_client_tools server with
            | Some tools ->
                if server.is_apps && search_switch_fails then
                  cacheable := false;
                collected :=
                  (server, prepare_tools server tools, true) :: !collected
            | None -> ())
    snapshots;
  let collected = List.rev !collected in
  let all_tools =
    normalize_tools ~prefix:manager.prefix
      (List.concat_map (fun (_, tools, _) -> tools) collected)
  in
  let live_keys =
    List.concat_map
      (fun (server, tools, live) ->
        if live && server.has_permission then
          List.filter_map
            (fun tool ->
              if tool.model_visible then Some (server.name, tool.name)
              else None)
            tools
        else [])
      collected
  in
  {
    tools = List.filter (fun tool -> tool.model_visible) all_tools;
    cacheable = !cacheable;
    callable = live_keys;
    warnings = List.rev !warnings;
  }

let binding_prepare_call binding ~server ~tool =
  List.mem (server, tool) binding.callable

(* list_all_tools / listed_catalog: reconnect first; a ready
   client lists live; otherwise the shared Apps cache (even
   empty) or tool cache answers without blocking; a pending
   client with no cache blocks; a failed client with cache keeps
   serving the cache. *)
type listing = Listed of tool list | Blocks

let list_server_tools manager server =
  ignore (reconnect_failed_startup manager server);
  match ready_client_tools server with
  | Some tools -> Listed (prepare_tools server tools)
  | None -> (
      match cached_startup_tools manager server ~fallback:None with
      | Some tools -> Listed (prepare_tools server tools)
      | None ->
          if server.apps_cache_empty_shared then Listed []
          else
            match server.state with
            | Pending _ -> Blocks
            | Settled (Failed _) -> Listed []
            | Settled Cancelled -> Listed []
            | _ -> Blocks)

let list_all_tools manager =
  let rec go acc = function
    | [] -> Listed (normalize_tools ~prefix:manager.prefix (List.rev acc))
    | server :: rest -> (
        match list_server_tools manager server with
        | Blocks -> Blocks
        | Listed tools -> go (List.rev_append tools acc) rest)
  in
  go [] manager.servers

(* stable_catalog_revisions: pending servers need an accepted
   cached revision unless explicitly required; terminal optional
   failures are ignored; required failures void stability. *)
type revision = Ready_revision of int | Cached_revision of int

let stable_catalog_revisions manager ~required_servers ~required_plugins =
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | server :: rest ->
        let explicitly_required =
          List.mem server.name required_servers
          || (server.selected_plugin
             &&
             match server.plugin_id with
             | Some plugin -> List.mem plugin required_plugins
             | None -> false)
        in
        if not server.startup_complete then
          if
            (not (allows_cached_startup server))
            || server.cancelled || explicitly_required
          then None
          else
            match server.cache with
            | Some context -> (
                match
                  cache_current_revision context ~now:(now manager)
                    ~accepts:(accepts_cached_tools server)
                with
                | Some revision ->
                    go ((server.name, Cached_revision revision) :: acc) rest
                | None -> None)
            | None -> (
                match server.apps_cache with
                | Some (_ :: _) ->
                    go ((server.name, Cached_revision 0) :: acc) rest
                | _ -> None)
        else
          match ready_client_tools server with
          | Some _ -> go ((server.name, Ready_revision 0) :: acc) rest
          | None ->
              if (not server.is_apps) && not server.required then
                go acc rest
              else None
  in
  go [] manager.servers

(* ---------- status (status.rs) ---------- *)

type connection_status =
  | Not_started
  | Starting
  | Connected
  | Authentication_required
  | Failed_status
  | Cancelled_status
  | Disabled_status

let status_wire = function
  | Not_started -> "notStarted"
  | Starting -> "starting"
  | Connected -> "connected"
  | Authentication_required -> "authenticationRequired"
  | Failed_status -> "failed"
  | Cancelled_status -> "cancelled"
  | Disabled_status -> "disabled"

(* Observing never starts a server: dormant and not cancelled is
   NotStarted without touching the startup trigger; a flattened
   auth error still reads AuthenticationRequired. *)
let server_status server =
  if startup_is_dormant server && not server.cancelled then Not_started
  else if server.cancelled then Cancelled_status
  else
    match server.state with
    | Dormant -> Not_started
    | Pending _ -> Starting
    | Settled (Ready _) -> Connected
    | Settled (Failed { auth_required = true; _ }) ->
        Authentication_required
    | Settled (Failed { error; _ })
      when String.length error >= 13
           && String.sub error 0 13 = "Auth required" ->
        Authentication_required
    | Settled (Failed _) -> Failed_status
    | Settled Cancelled -> Cancelled_status

let connection_statuses manager =
  List.map (fun name -> (name, Disabled_status)) manager.disabled
  @ List.map (fun server -> (server.name, server_status server)) manager.servers

(* has_reusable_status_catalog: only a startup the thread already
   requested (Starting) or a Connected client, with fixed status
   credentials, may be awaited by the snapshot reader. *)
let has_reusable_status_catalog manager ~name =
  match List.find_opt (fun s -> s.name = name) manager.servers with
  | None -> false
  | Some server ->
      server.fixed_status_credentials
      &&
      match server_status server with
      | Connected | Starting -> true
      | _ -> false

(* is_dormant_private_stdio: dormant, private (no connection slot,
   not cancelled), legacy, configured source, local stdio. *)
let is_dormant_private_stdio server =
  startup_is_dormant server
  && (not server.cancelled)
  && (not server.has_connection_slot)
  && server.protocol_mode = Legacy
  && server.source = Config
  && server.is_local_environment
  && server.is_stdio

(* list_available_server_infos: cached info answers while startup
   is pending and after a failed startup; never blocks on it. *)
let server_info server =
  if (not server.startup_complete) && server.cached_server_info <> None then
    server.cached_server_info
  else
    match server.state with
    | Settled (Ready _) -> (
        match server.cached_server_info with
        | Some _ as info -> info
        | None -> Some server.name)
    | Settled (Failed _) -> server.cached_server_info
    | _ -> server.cached_server_info

(* initialized_apps_client: borrowing the early Apps client
   expires at the configured startup timeout while publication is
   still pending. *)
let initialized_apps_client ~now_ms ~started_at ~timeout_ms ~published =
  match published with
  | Some client -> Ok client
  | None ->
      if now_ms - started_at >= timeout_ms then
        Error "timed out waiting for the initialized Apps client"
      else Error "pending"

(* cancel_startup never disables a ready client. *)
let cancel_startup server =
  match server.state with
  | Settled (Ready _) -> ()
  | Dormant -> ()
  | _ ->
      server.cancelled <- true;
      server.state <- Settled Cancelled;
      server.startup_complete <- true

(* shutdown cancels a pending speculative tool listing (empty
   result, no panic) and every client exactly once. *)
let shutdown manager =
  List.iter
    (fun server ->
      server.cancelled <- true;
      match server.state with
      | Pending _ ->
          server.state <- Settled Cancelled;
          server.startup_complete <- true
      | _ -> ())
    manager.servers;
  []

(* ---------- pagination + prepared call (rmcp_client.rs) ---------- *)

(* list_tools_for_client_uncached pagination: a repeated cursor
   fails discovery after the page that repeats it. *)
let collect_paginated ~fetch =
  let rec go cursor seen requests acc =
    let items, next_cursor = fetch cursor in
    let requests = requests + 1 in
    let acc = acc @ items in
    match next_cursor with
    | None -> Ok (acc, requests)
    | Some next ->
        if List.mem next seen then
          Error ("tools/list returned a repeated pagination cursor", requests)
        else go (Some next) (next :: seen) requests acc
  in
  go None [] 0 []

(* PreparedMcpCall::call: the trusted-access lookup consumes the
   same timeout budget as tools/call itself. *)
let prepared_call ~timeout_ms ~lookup_ms ~call_ms =
  if lookup_ms + call_ms > timeout_ms then
    Error
      ( timeout_ms,
        Printf.sprintf "timed out awaiting tools/call after %ds"
          (timeout_ms / 1000),
        "request_timeout" )
  else Ok (lookup_ms + call_ms)

(* ---------- elicitation router + authority ---------- *)

(* The authority snapshot swaps as one record: approval policy and
   permission profile can never be observed mixed, so an empty
   form is auto-accepted only under the consistent disabled
   snapshot, never under Never+default or OnRequest+disabled. *)
type authority = { approval_never : bool; permissions_disabled : bool }

let elicitation_decision authority ~requested_fields =
  if authority.permissions_disabled && requested_fields = 0 then `Accept
  else `Decline

type elicitation_router = {
  mutable pending : (string * string * string) list;
  (* (server, codex request id, runtime tag) *)
  mutable next_id : int;
  mutable outstanding : int;
}

let make_router () = { pending = []; next_id = 0; outstanding = 0 }

(* Each runtime gets a distinct Codex-owned string id even for the
   same server and numeric id; resolving targets exactly one. *)
let router_register router ~server ~runtime =
  router.next_id <- router.next_id + 1;
  router.outstanding <- router.outstanding + 1;
  let id = Printf.sprintf "elicitation-%d" router.next_id in
  router.pending <- (server, id, runtime) :: router.pending;
  id

let router_resolve router ~server ~id =
  match
    List.find_opt (fun (s, i, _) -> s = server && i = id) router.pending
  with
  | None -> Error "elicitation request not found"
  | Some (_, _, runtime) ->
      router.pending <-
        List.filter (fun (s, i, _) -> not (s = server && i = id)) router.pending;
      router.outstanding <- router.outstanding - 1;
      Ok runtime

(* Cancelling one pending request removes only it. *)
let router_cancel router ~server ~id =
  match router_resolve router ~server ~id with
  | Ok _ -> true
  | Error _ -> false

(* ---------- client catalog broadcast ---------- *)

(* ClientToolCatalog: an unchanged broadcast keeps revision 0 so
   prepared calls survive; a changed catalog bumps the revision
   and stale preparations are rejected, while equivalent catalogs
   restore them; an older local refresh never overwrites a newer
   broadcast; idle clients retain no replaced tools. *)
type broadcast_catalog = {
  mutable tools : tool list;
  mutable revision : int;
  mutable last_refresh_revision : int;
  mutable broadcast_version : int;
}

let make_broadcast tools =
  { tools; revision = 0; last_refresh_revision = 0; broadcast_version = 0 }

let catalogs_match (left : tool list) (right : tool list) =
  List.length left = List.length right
  && List.for_all2
       (fun (a : tool) (b : tool) -> a.name = b.name && a.connector_id = b.connector_id)
       left right

let broadcast_publish catalog ~version tools =
  if version <= catalog.broadcast_version then ()
  else begin
    catalog.broadcast_version <- version;
    if not (catalogs_match catalog.tools tools) then begin
      catalog.tools <- tools;
      catalog.revision <- catalog.revision + 1
    end
  end

let broadcast_local_refresh catalog ~ticket_version tools =
  if ticket_version < catalog.broadcast_version then catalog.tools
  else begin
    catalog.tools <- tools;
    catalog.revision <- catalog.revision + 1;
    catalog.last_refresh_revision <- catalog.revision;
    catalog.tools
  end

(* run_with_snapshot: a hard refresh since the snapshot rejects
   even equivalent tools; a broadcast change rejects only
   non-equivalent ones. *)
let run_with_snapshot catalog ~expected_revision ~expected_tools =
  if catalog.last_refresh_revision > expected_revision then None
  else if
    catalog.revision <> expected_revision
    && not (catalogs_match catalog.tools expected_tools)
  then None
  else Some ()

let late_client_adopts (catalog : broadcast_catalog) = catalog.tools
let idle_client_retains_replaced_tools = false

(* A refreshed catalog follows the reused client for new
   bindings; old bindings keep their frozen tools and their
   prepared calls fail with "catalog changed", while unrelated
   clients' calls are untouched. *)
let old_binding_call_error ~same_client ~catalog_changed =
  if same_client && catalog_changed then Some "catalog changed" else None

(* Hard refresh: the shared-cache winner is what discovery sees,
   but each client's own catalog stays local when it loses. *)
let hard_refresh_outcome ~client_tools ~shared_winner =
  (client_tools, shared_winner)

(* ---------- metadata + auth ---------- *)

type server_metadata = {
  environment_id : string;
  default_approval : string;
  tool_approvals : (string * string) list;
}

let metadata_tool_approval metadata tool =
  match List.assoc_opt tool metadata.tool_approvals with
  | Some mode -> mode
  | None -> metadata.default_approval

(* chatgpt_auth_provider_for_server: hosted actor credentials go
   only to host-owned (local environment) ChatGPT servers; a
   customer executor never receives them, and a custom OAuth
   server keeps its own auth. *)
let chatgpt_provider_for_server ~auth_chatgpt ~environment_id
    ~provider_present =
  auth_chatgpt && environment_id = "local" && provider_present

(* Executor-owned ChatGPT MCP accepts only a safe explicit static
   Authorization header: missing/empty/whitespace/control-bearing
   values and env-sourced credentials are rejected before the
   executor is contacted; a mixed-case static header is safe. *)
let safe_explicit_authorization ~static_header ~bearer_env_var ~env_header =
  match (static_header, bearer_env_var, env_header) with
  | Some (name, value), None, None ->
      String.lowercase_ascii name = "authorization"
      && String.trim value <> ""
      && String.for_all
           (fun c -> c >= ' ' && c <> '\x7f')
           value
  | _ -> false

let executor_auth_state ~safe =
  if safe then "bearerToken" else "unsupported"

let executor_auth_error ~server ~safe =
  if safe then None
  else
    Some
      (Printf.sprintf
         "executor-owned MCP server `%s` cannot use hosted ChatGPT \
          authentication; configure executor-owned credentials instead"
         server)

(* Without a local runtime, host MCP commands are blocked even
   when executors are attached (laptop or cloud): the headers
   helper and local stdio fail verbatim, plain HTTP stays. *)
let host_command_outcome ~has_local_runtime ~kind ~name =
  if has_local_runtime then Ok ()
  else
    match kind with
    | `Http -> Ok ()
    | `Headers_helper ->
        Error
          (Printf.sprintf
             "HTTP headers helper for MCP server `%s` requires a local \
              runtime"
             name)
    | `Stdio ->
        Error
          (Printf.sprintf
             "local stdio MCP server `%s` requires a local environment"
             name)

(* Legacy Apps catalog listing during failed startup: the legacy
   tools are preserved with no errors and no metadata, and no
   snapshot is published. *)
let legacy_listing_during_failed_startup ~legacy_tools =
  (legacy_tools, [], [], None)
