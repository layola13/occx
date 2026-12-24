(* Completeness deepening round 27 (appserver round 26 dispatch):
   executable semantic transcription of the plugin catalog listing
   decision core behind plugin/list and plugin/installed.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/plugins.rs
     (plugin_list_response, plugin_installed_response,
     remote_installed_plugin_visible_marketplaces,
     filter_openai_curated_installed_conflicts,
     convert_configured_marketplace_plugin_to_plugin_summary,
     share_context_for_source, remote_marketplace_to_info,
     remote_plugin_summary_to_info)
   - app-server/src/request_processors/plugins/local.rs
     (load_catalog_config, load_marketplace_context)
   - app-server-protocol/src/protocol/v2/plugin.rs
     (PluginListParams, PluginListMarketplaceKind wire names)
   - core-plugins/src/provider/{mod,local,remote,composite}.rs
     (MarketplaceQuery, MarketplaceSources, remote is_active,
     shadows_installed, curated_sync)
   - core-plugins/src/marketplace_context.rs (scope aggregation,
     first-scope precedence, merged plugin states)
   - core-plugins/src/manager.rs (marketplace_sources,
     target_curated_marketplace, marketplace_roots sort/dedup,
     configured_plugin_states, featured ids cache)
   - core-plugins/src/remote.rs (fetch_remote_marketplaces source
     handling, build_remote_marketplace, shared-with-me split)
   - core-plugins/src/remote/catalog_cache.rs (disk cache TTL,
     freshness, cache key scope rule)
   - core-plugins/src/marketplace.rs (manifest relative paths)
   - core-plugins/src/marketplace_policy.rs (reserved names)
   - plugin-materialization/src/remote.rs (marketplace names,
     RemotePluginScope, canonical name, ensure_chatgpt_auth)
   - protocol/src/auth.rs (AuthMode::uses_codex_backend)
   - config/src/types.rs (PluginsConfigToml::allows_plugin)

   Live remote catalog fetches, bundle download/sync, hook-trust
   persistence and filesystem discovery stay behind these decisions;
   every function here is the pure decision the live path makes. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/plugins.rs";
    "app-server/src/request_processors/plugins/local.rs";
    "app-server-protocol/src/protocol/v2/plugin.rs";
    "core-plugins/src/provider/mod.rs";
    "core-plugins/src/provider/local.rs";
    "core-plugins/src/provider/remote.rs";
    "core-plugins/src/provider/composite.rs";
    "core-plugins/src/marketplace_context.rs";
    "core-plugins/src/manager.rs";
    "core-plugins/src/remote.rs";
    "core-plugins/src/remote/catalog_cache.rs";
    "core-plugins/src/marketplace.rs";
    "core-plugins/src/marketplace_policy.rs";
    "plugin-materialization/src/remote.rs";
    "protocol/src/auth.rs";
    "config/src/types.rs";
  ]

(* ---- marketplace names (verbatim constants) ----------------------- *)

let openai_curated_marketplace_name = "openai-curated"
let openai_api_curated_marketplace_name = "openai-api-curated"
let openai_bundled_marketplace_name = "openai-bundled"
let openai_bundled_alpha_marketplace_name = "openai-bundled-alpha"
let openai_primary_runtime_marketplace_name = "openai-primary-runtime"
let remote_global_marketplace_name = "openai-curated-remote"
let remote_created_by_me_marketplace_name = "created-by-me-remote"
let remote_workspace_marketplace_name = "workspace-directory"

let remote_workspace_shared_with_me_marketplace_name =
  "workspace-shared-with-me"

let remote_workspace_shared_with_me_private_marketplace_name =
  "workspace-shared-with-me-private"

let remote_workspace_shared_with_me_unlisted_marketplace_name =
  "workspace-shared-with-me-unlisted"

let remote_global_marketplace_display_name = "OpenAI Curated Remote"
let remote_created_by_me_marketplace_display_name = "Created by me"
let remote_workspace_marketplace_display_name = "Workspace Directory"

let remote_workspace_shared_with_me_private_marketplace_display_name =
  "Shared with me"

let remote_workspace_shared_with_me_unlisted_marketplace_display_name =
  "Shared with me (unlisted)"

(* REMOTE_INSTALLED_MARKETPLACE_DISPLAY_ORDER *)
let remote_installed_marketplace_display_order =
  [
    (remote_global_marketplace_name, remote_global_marketplace_display_name);
    ( remote_created_by_me_marketplace_name,
      remote_created_by_me_marketplace_display_name );
    ( remote_workspace_marketplace_name,
      remote_workspace_marketplace_display_name );
    ( remote_workspace_shared_with_me_marketplace_name,
      remote_workspace_shared_with_me_private_marketplace_display_name );
    ( remote_workspace_shared_with_me_private_marketplace_name,
      remote_workspace_shared_with_me_private_marketplace_display_name );
    ( remote_workspace_shared_with_me_unlisted_marketplace_name,
      remote_workspace_shared_with_me_unlisted_marketplace_display_name );
  ]

let is_openai_curated_marketplace_name name =
  name = openai_curated_marketplace_name
  || name = openai_api_curated_marketplace_name

(* ---- auth mode ----------------------------------------------------- *)

type auth_mode =
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Api_key
  | Bedrock_api_key
  | Bedrock_access_keys

(* AuthMode::uses_codex_backend *)
let uses_codex_backend = function
  | Chatgpt | Chatgpt_auth_tokens | Headers | Agent_identity
  | Personal_access_token ->
      true
  | Api_key | Bedrock_api_key | Bedrock_access_keys -> false

type catalog_auth_error = Auth_required | Unsupported_auth_mode

(* ensure_chatgpt_auth: absent auth is AuthRequired, a present auth
   that does not use the Codex backend is UnsupportedAuthMode. *)
let ensure_chatgpt_auth = function
  | None -> Error Auth_required
  | Some mode ->
      if uses_codex_backend mode then Ok mode
      else Error Unsupported_auth_mode

(* ---- remote scope --------------------------------------------------- *)

type remote_scope = Global | User | Workspace

let scope_api_value = function
  | Global -> "GLOBAL"
  | User -> "USER"
  | Workspace -> "WORKSPACE"

let scope_telemetry_label = function
  | Global -> "marketplace"
  | Workspace -> "workspace"
  | User -> "user"

let scope_marketplace_name = function
  | Global -> remote_global_marketplace_name
  | User -> remote_created_by_me_marketplace_name
  | Workspace -> remote_workspace_marketplace_name

let scope_marketplace_display_name = function
  | Global -> remote_global_marketplace_display_name
  | User -> remote_created_by_me_marketplace_display_name
  | Workspace -> remote_workspace_marketplace_display_name

let scope_of_marketplace_name name =
  if name = remote_global_marketplace_name then Some Global
  else if name = remote_created_by_me_marketplace_name then Some User
  else if
    name = remote_workspace_marketplace_name
    || name = remote_workspace_shared_with_me_marketplace_name
    || name = remote_workspace_shared_with_me_private_marketplace_name
    || name = remote_workspace_shared_with_me_unlisted_marketplace_name
  then Some Workspace
  else None

type discoverability = Listed | Unlisted | Private

(* workspace_plugin_discoverability: a workspace plugin without a
   discoverability value is an unexpected-response error naming the
   plugin id. *)
let workspace_discoverability ~plugin_id = function
  | Some d -> Ok d
  | None ->
      Error
        (Printf.sprintf
           "workspace plugin `%s` did not include discoverability" plugin_id)

(* remote_plugin_canonical_marketplace_name *)
let canonical_marketplace_name ~scope ~plugin_id ~discoverability =
  match scope with
  | Global -> Ok remote_global_marketplace_name
  | User -> Ok remote_created_by_me_marketplace_name
  | Workspace -> (
      match workspace_discoverability ~plugin_id discoverability with
      | Error e -> Error e
      | Ok Listed -> Ok remote_workspace_marketplace_name
      | Ok (Private | Unlisted) ->
          Ok remote_workspace_shared_with_me_marketplace_name)

(* ---- marketplace sources (provider layer) --------------------------- *)

type marketplace_sources = { local : bool; remote : bool }

(* RemoteMarketplaceProvider::is_active *)
let remote_provider_active ~remote_plugin_enabled ~auth_mode =
  remote_plugin_enabled
  &&
  match auth_mode with
  | Some mode -> uses_codex_backend mode
  | None -> false

(* CompositePluginProvider::local_and_remote: the local layer always
   contributes, the remote layer only while active; layers merge with
   first-present wins per slot. *)
let marketplace_sources ~remote_plugin_enabled ~auth_mode =
  {
    local = true;
    remote = remote_provider_active ~remote_plugin_enabled ~auth_mode;
  }

let sources_remote_source sources =
  if sources.remote then Some `Global else None

let sources_remote_marketplace sources =
  if sources.remote then Some remote_global_marketplace_name else None

(* MarketplaceSources::shadows_installed: with a remote catalog the
   local curated names are shadowed; without one, the remote global
   name is (so stale remote entries lose to local curated). *)
let shadows_installed sources name =
  if sources.remote then is_openai_curated_marketplace_name name
  else name = remote_global_marketplace_name

(* curated_sync: local curated repo sync only while no remote catalog
   replaces it. *)
let curated_sync sources = sources.local && not sources.remote

(* LocalMarketplaceProvider::list_marketplaces passes
   include_openai_curated = sources.remote.is_none();
   list_installed_plugins always includes curated so the host can
   resolve cross-source conflicts. *)
let list_include_openai_curated sources = not sources.remote
let installed_include_openai_curated = true

(* target_curated_marketplace: backend auth targets the ChatGPT
   curated repo (with remote), everything else the API curated
   marketplace file. *)
type target_curated = Open_ai | Open_ai_with_remote | Open_ai_api

let target_curated_marketplace = function
  | Some mode when uses_codex_backend mode -> Open_ai_with_remote
  | _ -> Open_ai_api

let target_curated_marketplace_name = function
  | Open_ai | Open_ai_with_remote -> openai_curated_marketplace_name
  | Open_ai_api -> openai_api_curated_marketplace_name

(* marketplace_roots: additional roots, then installed-marketplace
   roots, then the curated root when included and present on disk;
   the whole list is sorted and deduplicated. *)
let marketplace_roots ~additional ~installed ~curated =
  let roots =
    additional @ installed
    @ (match curated with Some path -> [ path ] | None -> [])
  in
  let sorted = List.sort compare roots in
  let rec dedup = function
    | a :: (b :: _ as rest) when a = b -> dedup rest
    | a :: rest -> a :: dedup rest
    | [] -> []
  in
  dedup sorted

(* ---- plugin/list request plan --------------------------------------- *)

type marketplace_kind =
  | Local
  | Vertical
  | Workspace_directory
  | Shared_with_me
  | Created_by_me_remote

(* PluginListMarketplaceKind wire names (serde rename, verbatim). *)
let marketplace_kind_wire = function
  | Local -> "local"
  | Vertical -> "vertical"
  | Workspace_directory -> "workspace-directory"
  | Shared_with_me -> "shared-with-me"
  | Created_by_me_remote -> "created-by-me-remote"

let marketplace_kind_of_wire = function
  | "local" -> Some Local
  | "vertical" -> Some Vertical
  | "workspace-directory" -> Some Workspace_directory
  | "shared-with-me" -> Some Shared_with_me
  | "created-by-me-remote" -> Some Created_by_me_remote
  | _ -> None

let all_marketplace_kinds =
  [ Local; Vertical; Workspace_directory; Shared_with_me; Created_by_me_remote ]

type remote_source =
  | Source_global
  | Source_created_by_me
  | Source_workspace_directory
  | Source_shared_with_me

let remote_source_scope = function
  | Source_global -> Global
  | Source_created_by_me -> User
  | Source_workspace_directory | Source_shared_with_me -> Workspace

(* include_installed_only per source in fetch_remote_marketplaces:
   global keeps installed-only entries, created-by-me and workspace
   directory do not; shared-with-me is split (below). *)
let source_include_installed_only = function
  | Source_global -> true
  | Source_created_by_me | Source_workspace_directory
  | Source_shared_with_me ->
      false

type cache_mode = Prefer_cache | Prefer_fresh_cache | Force_refetch

let cache_mode_of_force_refetch force_refetch =
  if force_refetch then Force_refetch else Prefer_cache

type list_plan = {
  roots : string list;
  explicit_kinds : bool;
  kinds : marketplace_kind list;
  include_local : bool;
  include_vertical : bool;
  include_shared_with_me : bool;
  include_created_by_me_remote : bool;
  include_workspace_directory : bool;
  include_global_remote : bool;
  remote_sources : remote_source list;
  vertical_collection_fetch : bool;
  cache_mode : cache_mode;
  short_circuit_empty : bool;
  background_tasks : bool;
}

(* plugin_list_response decision core.  [plugins_enabled] is the
   context-wide gate (any scope), [global_plugins_enabled] and
   [remote_plugins_enabled] are the global-config gates the source
   selection actually reads; [catalog_remote] is
   marketplace_sources(include_global_remote, auth_mode).remote. *)
let list_plan ~cwds ~marketplace_kinds ~force_refetch ~plugins_enabled
    ~global_plugins_enabled ~remote_plugins_enabled ~load_error_count
    ~remote_plugin_feature ~plugin_sharing_feature ~catalog_remote
    ~cache_refresh_scopes_nonempty =
  let roots = match cwds with Some roots -> roots | None -> [] in
  let explicit_kinds = marketplace_kinds <> None in
  let kinds =
    match marketplace_kinds with Some kinds -> kinds | None -> [ Local ]
  in
  let has kind = List.mem kind kinds in
  let include_local = has Local in
  let include_vertical = global_plugins_enabled && has Vertical in
  let include_shared_with_me = global_plugins_enabled && has Shared_with_me in
  let include_created_by_me_remote =
    remote_plugins_enabled && has Created_by_me_remote
  in
  let include_workspace_directory =
    global_plugins_enabled && has Workspace_directory
  in
  let include_global_remote = remote_plugins_enabled && not explicit_kinds in
  let remote_sources =
    (if catalog_remote then [ Source_global ] else [])
    @ (if include_created_by_me_remote then [ Source_created_by_me ] else [])
    @ (if include_workspace_directory then [ Source_workspace_directory ]
       else [])
    @
    if include_shared_with_me && plugin_sharing_feature then
      [ Source_shared_with_me ]
    else []
  in
  {
    roots;
    explicit_kinds;
    kinds;
    include_local;
    include_vertical;
    include_shared_with_me;
    include_created_by_me_remote;
    include_workspace_directory;
    include_global_remote;
    remote_sources;
    (* The vertical collection is fetched directly only while the
       RemotePlugin feature is still off. *)
    vertical_collection_fetch = include_vertical && not remote_plugin_feature;
    cache_mode = cache_mode_of_force_refetch force_refetch;
    short_circuit_empty = (not plugins_enabled) && load_error_count = 0;
    background_tasks =
      include_local || include_created_by_me_remote || include_shared_with_me
      || include_global_remote || cache_refresh_scopes_nonempty;
  }

(* forceRefetch refreshes the non-curated local cache only for local
   listings; only a true refresh fires the effective-change hook. *)
type force_refetch_outcome =
  | No_refresh
  | Refresh_without_change_hook
  | Refresh_with_change_hook

let force_refetch_outcome ~include_local ~force_refetch ~refreshed =
  if include_local && force_refetch then
    if refreshed then Refresh_with_change_hook
    else Refresh_without_change_hook
  else No_refresh

(* Remote fetch error handling.  The vertical collection and the
   remote-sources fetch differ on UnsupportedAuthMode: vertical
   always swallows it, remote sources propagate it when kinds were
   explicit.  AuthRequired and other errors propagate only for
   explicit kinds; otherwise the local marketplaces are returned. *)
type fetch_error =
  | Fetch_auth_required
  | Fetch_unsupported_auth_mode
  | Fetch_other of string

type fetch_error_outcome = Propagate of string | Swallow_local_only

let vertical_fetch_error_outcome ~explicit_kinds = function
  | Fetch_unsupported_auth_mode -> Swallow_local_only
  | Fetch_auth_required ->
      if explicit_kinds then
        Propagate "list OpenAI Curated remote plugin catalog"
      else Swallow_local_only
  | Fetch_other _ ->
      if explicit_kinds then
        Propagate "list OpenAI Curated remote plugin catalog"
      else Swallow_local_only

let remote_fetch_error_outcome ~explicit_kinds = function
  | Fetch_auth_required | Fetch_unsupported_auth_mode | Fetch_other _ ->
      if explicit_kinds then Propagate "list remote plugin catalog"
      else Swallow_local_only

(* Featured ids are only awaited when a curated or remote-global
   marketplace is present in the response; a fetch error yields the
   empty list. *)
let featured_plugin_ids ~marketplace_names ~fetch_result =
  if
    List.exists
      (fun name ->
        name = openai_curated_marketplace_name
        || name = remote_global_marketplace_name)
      marketplace_names
  then match fetch_result with Ok ids -> ids | Error _ -> []
  else []

(* ---- catalog config / marketplace context --------------------------- *)

(* load_catalog_config: no cwds reads the non-project config (server
   project config excluded); any cwd reads the latest config. *)
type catalog_config_source = Non_project_config | Latest_config

let catalog_config_source = function
  | [] -> Non_project_config
  | _ :: _ -> Latest_config

let config_load_concurrency = 5

type scope_config = {
  cwd : string option;
  plugins_enabled : bool;
  remote_plugin_enabled : bool;
}

(* load_marketplace_context: empty cwds yields one cwd-less scope over
   the global config; otherwise one scope per successfully loaded cwd
   (input order preserved) and one load error per failure, worded
   "failed to reload config: {err}". *)
let context_scopes ~global ~cwd_outcomes =
  match cwd_outcomes with
  | [] -> ([ { global with cwd = None } ], [])
  | outcomes ->
      let scopes, errors =
        List.fold_left
          (fun (scopes, errors) -> function
            | Ok scope -> (scope :: scopes, errors)
            | Error (cwd, err) ->
                ( scopes,
                  (cwd, "failed to reload config: " ^ err) :: errors ))
          ([], []) outcomes
      in
      (List.rev scopes, List.rev errors)

(* PluginMarketplaceContext gates: plugins_enabled is any-scope,
   remote_plugins_enabled is global-config only. *)
let context_plugins_enabled ~global scopes =
  global.plugins_enabled
  || List.exists (fun scope -> scope.plugins_enabled) scopes

let context_remote_plugins_enabled ~global =
  global.plugins_enabled && global.remote_plugin_enabled

(* Merged configured plugin states across enabled scopes: installed
   and enabled are plain unions, so a plugin enabled in any scope
   stays enabled even if a later scope disables it. *)
type plugin_states = { installed : string list; enabled : string list }

let merge_plugin_states scoped_states =
  let union lists =
    List.fold_left
      (fun acc ids ->
        List.fold_left
          (fun acc id -> if List.mem id acc then acc else acc @ [ id ])
          acc ids)
      [] lists
  in
  {
    installed = union (List.map (fun s -> s.installed) scoped_states);
    enabled = union (List.map (fun s -> s.enabled) scoped_states);
  }

(* configured_plugin_states: installed = configured keys that parse
   as plugin ids and are present in the store; enabled = configured
   entries whose enabled flag (default true) holds and that the
   plugin policy allows. *)
let configured_plugin_states ~configured ~store_installed ~allows =
  {
    installed =
      List.filter_map
        (fun (key, _enabled) ->
          if store_installed key then Some key else None)
        configured;
    enabled =
      List.filter_map
        (fun (key, enabled) ->
          let enabled = match enabled with Some e -> e | None -> true in
          if enabled && allows key then Some key else None)
        configured;
  }

(* PluginsConfigToml::allows_plugin: explicit per-plugin enabled,
   else the _default enabled, else true.  An approval-only entry has
   no enabled flag and inherits the default. *)
let allows_plugin ~explicit_enabled ~default_enabled =
  match explicit_enabled with
  | Some enabled -> enabled
  | None -> ( match default_enabled with Some d -> d | None -> true)

(* MarketplaceSelection: earlier scopes claim marketplace paths and
   plugin ids; later scopes cannot re-claim them (first-scope
   precedence for sources, while state above merges). *)
type selection = { claimed_paths : string list; claimed_plugin_ids : string list }

let empty_selection = { claimed_paths = []; claimed_plugin_ids = [] }

let claim_marketplace selection ~path ~plugin_ids =
  if List.mem path selection.claimed_paths then (selection, [])
  else
    let fresh =
      List.filter
        (fun id -> not (List.mem id selection.claimed_plugin_ids))
        plugin_ids
    in
    ( {
        claimed_paths = selection.claimed_paths @ [ path ];
        claimed_plugin_ids = selection.claimed_plugin_ids @ fresh;
      },
      fresh )

(* Load errors are deduplicated by path across scopes, keeping the
   first message. *)
let dedupe_load_errors errors =
  let rec go seen = function
    | [] -> []
    | (path, message) :: rest ->
        if List.mem path seen then go seen rest
        else (path, message) :: go (path :: seen) rest
  in
  go [] errors

(* ---- remote catalog disk cache -------------------------------------- *)

let catalog_cache_schema_version = 1
let catalog_cache_dir = "cache/remote_plugin_catalog"
let catalog_cache_ttl_seconds = 60 * 60 * 3
let featured_cache_ttl_seconds = 60 * 60 * 3
let openai_curated_remote_collection_key = "vertical"

(* is_fresh: fetched_at present and 0 <= age <= TTL (both bounds
   inclusive; a future fetched_at is stale). *)
let cache_is_fresh ~fetched_at ~now =
  match fetched_at with
  | None -> false
  | Some fetched_at ->
      let age = now - fetched_at in
      age >= 0 && age <= catalog_cache_ttl_seconds

type cache_load =
  | Cache_hit_fresh
  | Cache_hit_stale_refresh_needed
  | Cache_miss

(* load_cached_directory_plugins decision: ForceRefetch never reads;
   a schema mismatch discards; PreferFreshCache rejects stale;
   PreferCache serves stale and flags a background refresh. *)
let cache_load_decision ~mode ~schema_version ~fetched_at ~now =
  if mode = Force_refetch then Cache_miss
  else if schema_version <> catalog_cache_schema_version then Cache_miss
  else if cache_is_fresh ~fetched_at ~now then Cache_hit_fresh
  else
    match mode with
    | Prefer_fresh_cache -> Cache_miss
    | Prefer_cache -> Cache_hit_stale_refresh_needed
    | Force_refetch -> Cache_miss

(* Cache key: the scope is omitted for Global (legacy filenames);
   non-global catalogs are never cached when the auth cannot identify
   an owner (no account id and no chatgpt user id). *)
let cache_key_scope = function Global -> None | scope -> Some scope

let cache_key_available ~scope ~account_id ~chatgpt_user_id =
  scope = Global || account_id <> None || chatgpt_user_id <> None

(* Invalidating the global scope also invalidates the vertical
   collection entry. *)
let cache_invalidation_collections = function
  | Global -> [ None; Some openai_curated_remote_collection_key ]
  | User | Workspace -> [ None ]

(* ---- featured plugin ids cache --------------------------------------- *)

(* plugin_service_cache_key: product sku defaults to "codex"; scope is
   the trimmed base url plus account identity. *)
let codex_product_sku = "codex"
let oai_product_sku_header = "OAI-Product-Sku"

let trim_trailing_slashes s =
  let n = String.length s in
  let rec go i = if i > 0 && s.[i - 1] = '/' then go (i - 1) else i in
  String.sub s 0 (go n)

type featured_cache_key = {
  product_sku : string;
  base_url : string;
  account_id : string option;
  chatgpt_user_id : string option;
  is_workspace_account : bool;
}

let featured_cache_key ~product_sku ~base_url ~account_id ~chatgpt_user_id
    ~is_workspace_account =
  {
    product_sku =
      (match product_sku with Some sku -> sku | None -> codex_product_sku);
    base_url = trim_trailing_slashes base_url;
    account_id;
    chatgpt_user_id;
    is_workspace_account;
  }

type featured_decision = Featured_disabled_empty | Featured_cached | Featured_fetch

(* featured_plugin_ids_for_config: disabled plugins short-circuit to
   empty; a same-key unexpired entry is served; otherwise fetch and
   store with a 3h expiry.  Expiry is strict: now < expires_at. *)
let featured_decision ~plugins_enabled ~cached_key ~cached_expires_at ~key ~now
    =
  if not plugins_enabled then Featured_disabled_empty
  else
    match (cached_key, cached_expires_at) with
    | Some cached_key, Some expires_at
      when cached_key = key && now < expires_at ->
        Featured_cached
    | _ -> Featured_fetch

let featured_expiry ~now = now + featured_cache_ttl_seconds

(* ---- remote marketplace construction --------------------------------- *)

type remote_plugin = {
  id : string;
  name : string;
  installed : bool;
  enabled : bool;
  discoverability : discoverability option;
}

type remote_marketplace = {
  marketplace_name : string;
  display_name : string;
  plugins : remote_plugin list;
}

(* build_remote_marketplace: directory order is preserved, installed
   entries merge into their directory slot (marked installed with the
   installed enabled flag); leftover installed entries append in id
   order only when include_installed_only; an empty result is None. *)
let build_remote_marketplace ~name ~display_name ~directory ~installed
    ~include_installed_only =
  let installed_by_id = ref installed in
  let take_installed id =
    match List.find_opt (fun p -> p.id = id) !installed_by_id with
    | None -> None
    | Some found ->
        installed_by_id :=
          List.filter (fun p -> p.id <> id) !installed_by_id;
        Some found
  in
  let plugins =
    List.map
      (fun plugin ->
        match take_installed plugin.id with
        | None -> { plugin with installed = false }
        | Some installed_entry ->
            {
              plugin with
              installed = true;
              enabled = installed_entry.enabled;
            })
      directory
  in
  let plugins =
    if include_installed_only then
      plugins
      @ List.sort
          (fun a b -> compare a.id b.id)
          (List.map (fun p -> { p with installed = true }) !installed_by_id)
    else plugins
  in
  if plugins = [] then None
  else Some { marketplace_name = name; display_name; plugins }

(* SharedWithMe split: directly shared private/unlisted plugins form
   the private marketplace (listed ones are excluded, they belong to
   the workspace directory); installed unlisted plugins not returned
   by the shared endpoint form the unlisted marketplace as
   installed-only entries.  Missing discoverability errors. *)
let split_shared_with_me ~shared ~workspace_installed =
  let rec partition acc = function
    | [] -> Ok (List.rev acc)
    | plugin :: rest -> (
        match
          workspace_discoverability ~plugin_id:plugin.id
            plugin.discoverability
        with
        | Error e -> Error e
        | Ok Listed -> partition acc rest
        | Ok (Private | Unlisted) -> partition (plugin :: acc) rest)
  in
  match partition [] shared with
  | Error e -> Error e
  | Ok directly_shared ->
      let shared_ids = List.map (fun p -> p.id) shared in
      let rec unlisted acc = function
        | [] -> Ok (List.rev acc)
        | plugin :: rest -> (
            match
              workspace_discoverability ~plugin_id:plugin.id
                plugin.discoverability
            with
            | Error e -> Error e
            | Ok Unlisted when not (List.mem plugin.id shared_ids) ->
                unlisted (plugin :: acc) rest
            | Ok _ -> unlisted acc rest)
      in
      (match unlisted [] workspace_installed with
      | Error e -> Error e
      | Ok unlisted_installed ->
          Ok
            ( build_remote_marketplace
                ~name:remote_workspace_shared_with_me_private_marketplace_name
                ~display_name:
                  remote_workspace_shared_with_me_private_marketplace_display_name
                ~directory:directly_shared ~installed:workspace_installed
                ~include_installed_only:false,
              build_remote_marketplace
                ~name:remote_workspace_shared_with_me_unlisted_marketplace_name
                ~display_name:
                  remote_workspace_shared_with_me_unlisted_marketplace_display_name
                ~directory:[] ~installed:unlisted_installed
                ~include_installed_only:true ))

(* ---- plugin/installed ------------------------------------------------ *)

(* remote_installed_plugin_visible_marketplaces: catalog remote
   global first, created-by-me only with the RemotePlugin feature,
   workspace directory always, shared-with-me trio only with the
   PluginSharing feature. *)
let installed_visible_marketplaces ~catalog_remote ~remote_plugin_feature
    ~plugin_sharing_feature =
  (if catalog_remote then [ remote_global_marketplace_name ] else [])
  @ (if remote_plugin_feature then [ remote_created_by_me_marketplace_name ]
     else [])
  @ [ remote_workspace_marketplace_name ]
  @
  if plugin_sharing_feature then
    [
      remote_workspace_shared_with_me_marketplace_name;
      remote_workspace_shared_with_me_private_marketplace_name;
      remote_workspace_shared_with_me_unlisted_marketplace_name;
    ]
  else []

type summary_plugin = {
  summary_id : string;
  summary_name : string;
  summary_installed : bool;
  summary_enabled : bool;
}

type summary_marketplace = {
  summary_marketplace_name : string;
  summary_plugins : summary_plugin list;
}

(* load_local_installed_and_suggested_plugins: keep installed plugins
   plus explicitly suggested names; drop marketplaces left empty. *)
let filter_installed_and_suggested ~suggestion_names marketplaces =
  List.filter_map
    (fun marketplace ->
      let plugins =
        List.filter
          (fun plugin ->
            plugin.summary_installed
            || List.mem plugin.summary_name suggestion_names)
          marketplace.summary_plugins
      in
      if plugins = [] then None
      else Some { marketplace with summary_plugins = plugins })
    marketplaces

(* load_remote_installed_plugins: cache hit wins; a fetch error of
   any class degrades to local marketplaces only. *)
type remote_installed_outcome =
  | Remote_installed_from_cache
  | Remote_installed_fetched
  | Remote_installed_local_only

let remote_installed_outcome ~cache_hit ~fetch_ok =
  if cache_hit then Remote_installed_from_cache
  else if fetch_ok then Remote_installed_fetched
  else Remote_installed_local_only

(* filter_openai_curated_installed_conflicts: names installed in both
   a local curated marketplace and the remote global marketplace are
   removed (installed entries only) from whichever side the catalog
   shadows; marketplaces left empty drop out.  No conflict, no
   change. *)
let filter_curated_installed_conflicts ~sources marketplaces =
  let installed_names marketplace =
    List.filter_map
      (fun plugin ->
        if plugin.summary_installed then Some plugin.summary_name else None)
      marketplace.summary_plugins
  in
  let local_names =
    List.concat_map
      (fun marketplace ->
        if is_openai_curated_marketplace_name marketplace.summary_marketplace_name
        then installed_names marketplace
        else [])
      marketplaces
  in
  let remote_names =
    match
      List.find_opt
        (fun marketplace ->
          marketplace.summary_marketplace_name
          = remote_global_marketplace_name)
        marketplaces
    with
    | Some marketplace -> installed_names marketplace
    | None -> []
  in
  let conflicts =
    List.filter (fun name -> List.mem name remote_names) local_names
  in
  if conflicts = [] then marketplaces
  else
    List.filter_map
      (fun marketplace ->
        let plugins =
          if shadows_installed sources marketplace.summary_marketplace_name
          then
            List.filter
              (fun plugin ->
                (not plugin.summary_installed)
                || not (List.mem plugin.summary_name conflicts))
              marketplace.summary_plugins
          else marketplace.summary_plugins
        in
        if plugins = [] then None
        else Some { marketplace with summary_plugins = plugins })
      marketplaces

(* plugin_installed_response gates: the same empty short-circuit as
   list; remote installed marketplaces load only while global plugins
   are enabled; a bundle sync starts unconditionally before loading. *)
let installed_remote_load ~global_plugins_enabled = global_plugins_enabled

(* ---- summary conversion ---------------------------------------------- *)

(* convert_configured_marketplace_plugin_to_plugin_summary fixed
   fields: no remote id/version, no installed_at, no policy source or
   interstitial, availability Available, no disabled reason or plan
   restriction. *)
let configured_summary_fixed_fields =
  [
    ("remotePluginId", "null");
    ("version", "null");
    ("installedAt", "null");
    ("installPolicySource", "null");
    ("mustShowInstallationInterstitial", "null");
    ("availability", "AVAILABLE");
    ("disabledReason", "null");
    ("eligiblePlanTypes", "null");
  ]

type plugin_source_kind = Source_local of string | Source_git | Source_npm

(* share_context_for_source: only a local source with a recorded
   share mapping carries a share context, with every other field
   initially null. *)
let share_context_remote_id ~source ~shared_ids_by_local_path =
  match source with
  | Source_local path -> List.assoc_opt path shared_ids_by_local_path
  | Source_git | Source_npm -> None

let share_context_initial_null_fields =
  [
    "remoteVersion";
    "discoverability";
    "shareUrl";
    "creatorAccountUserId";
    "creatorName";
    "sharePrincipals";
    "canPublishToWorkspace";
  ]

(* remote_marketplace_to_info: remote entries have no path and an
   interface carrying only the display name. *)
let remote_entry_path = None
let remote_entry_interface_fields = [ "displayName" ]

(* remote_plugin_summary_to_info: enabled is the summary flag AND the
   config policy; source is Remote; local_version resolves only for
   installed plugins; plan-ineligible metadata (availability,
   disabled_reason, eligible_plan_types) passes through verbatim. *)
let remote_summary_enabled ~summary_enabled ~policy_allows =
  summary_enabled && policy_allows

let remote_summary_local_version ~installed ~resolved =
  if installed then resolved else None

let remote_summary_source = "remote"

(* ---- manifest discovery and interface assets ------------------------- *)

(* MARKETPLACE_MANIFEST_RELATIVE_PATHS, in probe order. *)
let marketplace_manifest_relative_paths =
  [
    ".agents/plugins/marketplace.json";
    ".agents/plugins/api_marketplace.json";
    ".claude-plugin/marketplace.json";
    ".cursor-plugin/marketplace.json";
  ]

let alternate_marketplace_relative_path = ".claude-plugin/marketplace.json"
let alternate_plugin_manifest_relative_path = ".claude-plugin/plugin.json"
let primary_plugin_manifest_relative_path = ".codex-plugin/plugin.json"

(* A marketplace entry whose plugin root has no discoverable manifest
   is kept in the listing (undiscoverable plugins are not dropped);
   only its interface is absent. *)
let listing_keeps_undiscoverable ~manifest_found:_ = true

let listing_interface_present ~manifest_found = manifest_found

(* Interface asset paths are absolutized against the plugin root;
   already-absolute paths pass through. *)
let absolutize_asset_path ~plugin_root path =
  if String.length path > 0 && path.[0] = '/' then path
  else
    let rel =
      if String.length path >= 2 && String.sub path 0 2 = "./" then
        String.sub path 2 (String.length path - 2)
      else path
    in
    let root =
      if
        String.length plugin_root > 1
        && plugin_root.[String.length plugin_root - 1] = '/'
      then String.sub plugin_root 0 (String.length plugin_root - 1)
      else plugin_root
    in
    root ^ "/" ^ rel

(* Installed git-source plugins surface their interface from the
   cached manifest fallback when the source is install-materialized;
   the fallback only counts when it carries metadata. *)
let git_source_interface_source ~installed ~materialized
    ~fallback_has_metadata =
  if installed && materialized && fallback_has_metadata then
    `Cached_manifest_fallback
  else if installed then `Installed_manifest
  else `Marketplace_manifest

(* ---- reserved marketplace names (spoofing guard) --------------------- *)

(* is_reserved_marketplace_name *)
let is_reserved_marketplace_name name =
  List.mem name
    [
      openai_curated_marketplace_name;
      openai_api_curated_marketplace_name;
      openai_bundled_marketplace_name;
      openai_bundled_alpha_marketplace_name;
      openai_primary_runtime_marketplace_name;
    ]
  || scope_of_marketplace_name name <> None

(* A repository marketplace claiming a reserved name is not loaded
   from that source; install from it errors with the reserved
   wording and writes nothing. *)
let reserved_load_error name =
  Printf.sprintf
    "marketplace `%s` is reserved and cannot be loaded from this source" name

let reserved_add_error name =
  Printf.sprintf
    "marketplace `%s` is reserved and cannot be added from this source" name

let marketplace_loadable_from_source ~name ~managed_name =
  match managed_name with
  | Some managed -> name = managed
  | None -> not (is_reserved_marketplace_name name)

let expected_marketplace_name_error ~expected ~actual =
  Printf.sprintf
    "marketplace manifest name `%s` does not match managed marketplace `%s`"
    actual expected
