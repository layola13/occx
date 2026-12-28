(* Completeness deepening round 33 (2026-12-25): models-manager
   execution本体, semantic 1:1 at 52baeae.  Transcribes the
   executing layer earlier rounds left as refresh shaping over
   supplied state: lib.rs whole (bundled_models_response,
   client_version_to_whole), config.rs (ModelsManagerConfig),
   etag.rs (EtagHint), originator.rs whole (from_originator/
   as_str), model_presets.rs constants, catalog.rs whole
   (CatalogSelection, SelectedCatalog, CatalogState bundled/
   provider/model_origin/model_catalog), lookup.rs whole
   (CacheLayer source, Resolution selected ladder, LookupOutcome
   BUSY/record), cache.rs whole (ModelsCache trait defaults
   for_originator/load_with_source, ModelsCacheEntry is_fresh,
   ModelsCacheError, FileModelsCache load_with_source/
   for_originator/load/store/refresh_ttl, load_fresh_file,
   load_file, save_file, cache_error), model_info.rs whole
   (BASE_INSTRUCTIONS, with_config_overrides,
   strip_personality_section, is_h1_heading, model_info_from_slug,
   local_model_messages), collaboration_mode_presets.rs whole,
   manager.rs whole (ModelsEndpointClient defaults,
   ModelsEndpointResponse, RefreshStrategy as_str/Display,
   CatalogLoadMode, RefreshedModelCatalog, ModelsManager trait
   defaults list_models/raw_model_catalog/build_available_models/
   try_list_models/get_default_model, CatalogSource
   fallback_models/refresh_lock, ModelCatalogSettings disk/
   with_cache/set_api_key_model_discovery_enabled/
   api_key_model_discovery_enabled, OpenAiModelsManager new/
   new_without_cache/new_with_cache/with_settings/
   with_provider_catalog and every ModelsManager impl arm
   needs_initialization/ensure_initialized/model_catalog_updates/
   refreshed_model_catalog/confirms_access_programs/
   fresh_provider_models/refresh_originator_catalogs/
   model_catalog_with_origins/for_originator/
   set_api_key_model_discovery_enabled/refresh_after_auth_change/
   get_remote_models/try_get_remote_models/auth_manager/
   get_model_info/list_collaboration_modes/refresh_if_new_etag,
   read_snapshot, catalog_is_initialized,
   current/fresh_provider_catalog, models_for_entry,
   refresh_if_new_etag inherent, refresh_available_models,
   load_catalog, fetch_and_update_models incl. provider-catalog
   invalidation persistence, supports_api_key_discovery,
   api_key_discovery_disabled, uses_api_key_auth,
   should_refresh_models, apply_remote_models bundled merge,
   try_load_cache), StaticModelsManager whole (new and every
   impl arm), load_remote_models_from_file,
   default_model_from_available, requested_model_is_available,
   matches_access_programs, find_model_by_longest_prefix,
   find_model_by_namespaced_suffix, find_model_from_candidates,
   construct_model_info_from_candidates, construct_model_info,
   and test_support.rs whole (get_model_offline_for_tests,
   construct_model_info_offline_for_tests).  Endpoint/cache/auth
   are host records where upstream holds trait objects/Arcs;
   file cache runs over the real filesystem, the clock is
   injectable, async locks collapse to synchronous execution
   with the same ordering (try-read contention is modelled by
   the lock flag).  Overlap registered only: ModelInfo/preset
   shaping from Codex_models/Codex_models_refresh, candidate
   lookup/overrides/fallback descriptor from
   Codex_gateway_discovery; nothing replaced.  ococ overlap
   unchanged. *)

module M = Codex_models
module MR = Codex_models_refresh
module G = Codex_gateway_discovery
module J = Codex_json

let registry_count = 56
let codex_provider_models_manager_execution_registry_count = registry_count

(* ---------- lib.rs / config.rs / etag.rs / presets ---------- *)

let bundled_models_response () = M.bundled_models ()

let client_version_to_whole version = M.client_version_to_whole version

type models_manager_config = MR.models_manager_config

let default_models_manager_config : models_manager_config =
  {
    model_context_window = None;
    model_auto_compact_token_limit = None;
    tool_output_token_limit = None;
    base_instructions = None;
    personality = None;
    model_catalog = None;
  }

type etag_hint = M.etag_hint =
  | Catalog_etag of string
  | Model_etag of { slug : string; etag : string }

let hide_gpt5_1_migration_prompt_config =
  MR.hide_gpt5_1_migration_prompt_config

let hide_gpt_5_1_codex_max_migration_prompt_config =
  MR.hide_gpt_5_1_codex_max_migration_prompt_config

(* ---------- originator.rs ---------- *)

type model_catalog_originator = MR.model_catalog_originator

let originator_from_originator = MR.originator_of_string
let originator_as_str = MR.originator_to_string

(* ---------- auth mode (protocol auth.rs predicates) ---------- *)

type auth_mode =
  | Api_key
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Bedrock_api_key
  | Bedrock_access_keys

let auth_mode_has_chatgpt_account = function
  | Chatgpt | Chatgpt_auth_tokens | Personal_access_token -> true
  | Api_key | Headers | Agent_identity | Bedrock_api_key
  | Bedrock_access_keys ->
      false

let auth_mode_uses_codex_backend = function
  | Chatgpt | Chatgpt_auth_tokens | Headers | Agent_identity
  | Personal_access_token ->
      true
  | Api_key | Bedrock_api_key | Bedrock_access_keys -> false

(* ---------- catalog.rs ---------- *)

type catalog_selection =
  | Current_snapshot
  | Fallback_selection
  | Discovery_disabled_selection

type model_origin =
  | Bundled_origin
  | Provider_origin
  | Explicit_config_origin
  | Synthetic_origin

type catalog_model = { model : M.model_info; origin : model_origin }

type selected_catalog = {
  selection : catalog_selection;
  selected_models : M.model_info list;
}

type catalog_state = {
  mutable entry : M.models_cache_entry;
  mutable provider_model_ids : string list;
  mutable initialized : bool;
  mutable generation : int64;
}

let catalog_state_bundled entry =
  { entry; provider_model_ids = []; initialized = false; generation = 0L }

let catalog_state_provider entry =
  {
    entry;
    provider_model_ids = List.map (fun m -> m.M.slug) entry.M.models;
    initialized = true;
    generation = 0L;
  }

let catalog_state_model_origin state selected slug =
  if
    selected.selection = Current_snapshot
    && List.mem slug state.provider_model_ids
  then Provider_origin
  else Bundled_origin

let catalog_state_model_catalog state selected =
  List.map
    (fun model ->
      { model; origin = catalog_state_model_origin state selected model.M.slug })
    selected.selected_models

(* ---------- lookup.rs ---------- *)

type cache_layer = Startup_memory | Shared_layer | Disk_layer | Other_layer

let cache_layer_source = function
  | Startup_memory -> "startup_memory"
  | Shared_layer -> "shared_cache"
  | Disk_layer -> "disk"
  | Other_layer -> "other_cache"

type resolution =
  | Resolution_snapshot
  | Resolution_cached of cache_layer * int64
  | Resolution_fetched of int64 option
  | Resolution_disabled
  | Resolution_failed

(* LookupOutcome(result, source) as upstream label pairs. *)
type lookup_outcome = { lookup_result : string; lookup_source : string }

let invalidated_fetched_at = MR.invalidated_fetched_at

let resolution_selected resolution state selection =
  let usable =
    selection = Current_snapshot && state.initialized
    && state.entry.M.fetched_at <> invalidated_fetched_at
  in
  let source = if usable then "core_memory" else "fallback" in
  match resolution with
  | Resolution_disabled -> { lookup_result = "bypass"; lookup_source = source }
  | Resolution_snapshot when selection = Discovery_disabled_selection ->
      { lookup_result = "bypass"; lookup_source = source }
  | Resolution_failed -> { lookup_result = "error"; lookup_source = source }
  | Resolution_fetched generation ->
      if usable && generation = Some state.generation then
        { lookup_result = "miss"; lookup_source = "endpoint" }
      else { lookup_result = "miss"; lookup_source = source }
  | Resolution_cached (layer, generation)
    when usable && generation = state.generation ->
      { lookup_result = "hit"; lookup_source = cache_layer_source layer }
  | Resolution_snapshot | Resolution_cached _ ->
      if usable then { lookup_result = "hit"; lookup_source = source }
      else { lookup_result = "fallback"; lookup_source = source }

let lookup_outcome_busy = { lookup_result = "error"; lookup_source = "none" }

(* Purpose is task-local upstream; here an explicit cell the
   host scopes around a call, defaulting like the otel default. *)
let current_lookup_purpose = ref "default"
let recorded_lookups : (string * string * string) list ref = ref []

let lookup_outcome_record outcome =
  recorded_lookups :=
    (!current_lookup_purpose, outcome.lookup_result, outcome.lookup_source)
    :: !recorded_lookups

let with_lookup_purpose purpose f =
  let previous = !current_lookup_purpose in
  current_lookup_purpose := purpose;
  match f () with
  | result ->
      current_lookup_purpose := previous;
      result
  | exception exn ->
      current_lookup_purpose := previous;
      raise exn

(* ---------- cache.rs ---------- *)

let model_cache_file = M.model_cache_file
let default_model_cache_ttl_seconds = float_of_int M.default_model_cache_ttl_seconds

type models_cache_error = string

let models_cache_error_new message = message
let models_cache_error_display error = error

(* ModelsCacheEntry::is_fresh: zero TTL never fresh; age (which
   may be negative for a future fetched_at) must not exceed TTL. *)
let cache_entry_is_fresh_at ~now ~ttl_seconds entry =
  if ttl_seconds = 0.0 then false
  else now -. entry.M.fetched_at <= ttl_seconds

type models_cache = {
  cache_for_originator :
    model_catalog_originator -> models_cache option;
  cache_load :
    string -> (M.models_cache_entry option, models_cache_error) result;
  cache_load_with_source :
    string ->
    ((M.models_cache_entry * cache_layer) option, models_cache_error) result;
  cache_store : M.models_cache_entry -> (unit, models_cache_error) result;
  cache_refresh_ttl :
    client_version:string ->
    identity:string ->
    etag:string ->
    (unit, models_cache_error) result;
}

(* Trait defaults: no originator partition; sourced load tags
   the plain load's entry as Other. *)
let models_cache_with_defaults ~load ~store ~refresh_ttl =
  {
    cache_for_originator = (fun _ -> None);
    cache_load = load;
    cache_load_with_source =
      (fun client_version ->
        match load client_version with
        | Ok (Some entry) -> Ok (Some (entry, Other_layer))
        | Ok None -> Ok None
        | Error _ as error -> error);
    cache_store = store;
    cache_refresh_ttl = refresh_ttl;
  }

let rec mkdir_all path =
  if path = "" || path = "." || path = "/" then Ok ()
  else if Sys.file_exists path then Ok ()
  else
    match mkdir_all (Filename.dirname path) with
    | Error _ as error -> error
    | Ok () -> (
        try
          Unix.mkdir path 0o777;
          Ok ()
        with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
          | Unix.Unix_error (error, _, _) ->
              Error (Unix.error_message error))

let read_whole_file path =
  let ic = open_in_bin path in
  let body =
    try really_input_string ic (in_channel_length ic)
    with exn ->
      close_in_noerr ic;
      raise exn
  in
  close_in ic;
  body

(* load_file: NotFound is a miss; invalid JSON is InvalidData
   carrying the serde message; other IO errors propagate. *)
let load_cache_file path =
  try
    let contents = read_whole_file path in
    match J.of_string contents with
    | Error message -> Error message
    | Ok json -> (
        match M.cache_entry_of_json json with
        | Ok entry -> Ok (Some entry)
        | Error message -> Error message)
  with
  | Sys_error _ when not (Sys.file_exists path) -> Ok None
  | Sys_error message -> Error message

(* save_file: create_dir_all(parent), pretty JSON written
   directly to the cache path (no temp file, no trailing
   newline upstream). *)
let save_cache_file path entry =
  let parent = Filename.dirname path in
  match mkdir_all parent with
  | Error _ as error -> error
  | Ok () -> (
      try
        let oc = open_out_bin path in
        output_string oc (J.to_string_pretty (M.cache_entry_to_json entry));
        close_out oc;
        Ok ()
      with Sys_error message -> Error message)

(* load_fresh_file: version mismatch or stale is a miss. *)
let load_fresh_cache_file ~now ~ttl_seconds path expected_version =
  match load_cache_file path with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some cache) ->
      if cache.M.client_version <> Some expected_version then Ok None
      else if not (cache_entry_is_fresh_at ~now ~ttl_seconds cache) then
        Ok None
      else Ok (Some cache)

(* Path::with_extension("{originator}.json") replaces the
   existing extension: models_cache.json becomes
   models_cache.<originator>.json. *)
let cache_path_for_originator path originator =
  let dir = Filename.dirname path in
  let base = Filename.basename path in
  let stem =
    match String.rindex_opt base '.' with
    | Some index when index > 0 -> String.sub base 0 index
    | _ -> base
  in
  Filename.concat dir
    (Printf.sprintf "%s.%s.json" stem (originator_as_str originator))

let rec file_models_cache ~now ~cache_path ~cache_ttl_seconds =
  let load client_version =
    load_fresh_cache_file ~now:(now ()) ~ttl_seconds:cache_ttl_seconds
      cache_path client_version
  in
  {
    cache_for_originator =
      (fun originator ->
        Some
          (file_models_cache ~now
             ~cache_path:(cache_path_for_originator cache_path originator)
             ~cache_ttl_seconds));
    cache_load = load;
    cache_load_with_source =
      (fun client_version ->
        match load client_version with
        | Ok (Some entry) -> Ok (Some (entry, Disk_layer))
        | Ok None -> Ok None
        | Error _ as error -> error);
    cache_store = (fun entry -> save_cache_file cache_path entry);
    cache_refresh_ttl =
      (fun ~client_version ~identity ~etag ->
        match load_cache_file cache_path with
        | Error _ as error -> error
        | Ok None -> Error "cache not found"
        | Ok (Some entry) ->
            if
              entry.M.client_version <> Some client_version
              || entry.M.identity <> Some identity
              || entry.M.etag <> Some etag
              || cache_entry_is_fresh_at ~now:(now ())
                   ~ttl_seconds:(cache_ttl_seconds /. 2.0) entry
            then Ok ()
            else
              save_cache_file cache_path
                { entry with M.fetched_at = now () });
  }

(* ---------- model_info.rs / collaboration presets ---------- *)

let base_instructions = Codex_base_instructions_data.base_instructions
let personality_section_header = "# Personality"
let with_config_overrides = G.with_config_overrides
let strip_personality_section = G.strip_personality_section

let is_h1_heading line =
  String.length line >= 1 && line.[0] = '#'
  && (String.length line = 1 || line.[1] = ' ' || line.[1] = '\t')

let model_info_from_slug = G.model_info_from_slug_bundled
let local_model_messages_template = base_instructions

let builtin_collaboration_mode_presets ~plan_instructions
    ~default_instructions =
  G.builtin_collaboration_mode_presets ~plan_instructions ~default_instructions

(* ---------- manager.rs: endpoint client ---------- *)

type fetch_error = {
  fetch_status : int option;
  fetch_credentials_rejected : bool;
  fetch_message : string;
}

type models_endpoint_response = {
  response_models : M.model_info list;
  response_etag : string option;
  response_identity : string;
}

type models_endpoint_client = {
  endpoint_for_originator :
    model_catalog_originator -> models_endpoint_client option;
  endpoint_identity : unit -> string option;
  (* Dynamic upstream: auth_requires_resolution and
     supports_tool_search_fallback read the current credential
     on every call, so they are functions, not snapshots. *)
  endpoint_auth_requires_resolution : unit -> bool;
  endpoint_has_command_auth : bool;
  endpoint_uses_codex_backend : unit -> bool;
  endpoint_bundled_model_auth : unit -> auth_mode option;
  endpoint_supports_tool_search_fallback : unit -> bool;
  endpoint_supports_api_key_models : bool;
  endpoint_has_provider_api_key : bool;
  endpoint_supports_gateway_catalog : bool;
  endpoint_uses_api_key_auth : auth_mode option -> bool;
  endpoint_list_models :
    string -> (models_endpoint_response, fetch_error) result;
}

(* Trait defaults: no originator endpoint, auth resolution
   required, no bundled auth, no tool-search fallback, no
   api-key/gateway catalog; uses_api_key_auth derives from the
   provider key or an ApiKey login. *)
let make_endpoint_client ~identity ~has_command_auth ~uses_codex_backend
    ~list_models ?for_originator
    ?(auth_requires_resolution = fun () -> true)
    ?(bundled_model_auth = fun () -> None)
    ?(supports_tool_search_fallback = fun () -> false)
    ?(supports_api_key_models = false) ?(has_provider_api_key = false)
    ?(supports_gateway_catalog = false) ?uses_api_key_auth () =
  {
    endpoint_for_originator =
      Option.value for_originator ~default:(fun _ -> None);
    endpoint_identity = identity;
    endpoint_auth_requires_resolution = auth_requires_resolution;
    endpoint_has_command_auth = has_command_auth;
    endpoint_uses_codex_backend = uses_codex_backend;
    endpoint_bundled_model_auth = bundled_model_auth;
    endpoint_supports_tool_search_fallback = supports_tool_search_fallback;
    endpoint_supports_api_key_models = supports_api_key_models;
    endpoint_has_provider_api_key = has_provider_api_key;
    endpoint_supports_gateway_catalog = supports_gateway_catalog;
    endpoint_uses_api_key_auth =
      Option.value uses_api_key_auth
        ~default:(fun login ->
          has_provider_api_key || login = Some Api_key);
    endpoint_list_models = list_models;
  }

let endpoint_uses_api_key_auth client login =
  client.endpoint_uses_api_key_auth login

type refresh_strategy = M.refresh_strategy =
  | In_memory
  | Online
  | Offline
  | Online_if_uncached

let refresh_strategy_as_str = M.refresh_strategy_to_string
let refresh_strategy_display = refresh_strategy_as_str

type catalog_load_mode = Initialize | Refresh of refresh_strategy

type refreshed_model_catalog = {
  refreshed_identity : string;
  refreshed_models : M.model_info list;
  refreshed_fetched_at : float;
}

type catalog_source = Default_source | Explicit_provider_source

let bundled_models_list () =
  match bundled_models_response () with Ok models -> models | Error _ -> []

let catalog_source_fallback_models = function
  | Default_source -> Some (bundled_models_list ())
  | Explicit_provider_source -> None

(* ---------- ModelCatalogSettings ---------- *)

type model_catalog_settings = {
  mutable settings_cache : models_cache option;
  settings_api_key_model_discovery_default : bool;
  settings_skip_bundled_seed : bool;
  settings_live_discovery : bool option ref;
}

let settings_with_cache cache =
  {
    settings_cache = Some cache;
    settings_api_key_model_discovery_default = false;
    settings_skip_bundled_seed = false;
    settings_live_discovery = ref None;
  }

let settings_default () =
  {
    settings_cache = None;
    settings_api_key_model_discovery_default = false;
    settings_skip_bundled_seed = false;
    settings_live_discovery = ref None;
  }

let settings_disk ~now codex_home =
  settings_with_cache
    (file_models_cache ~now
       ~cache_path:(Filename.concat codex_home model_cache_file)
       ~cache_ttl_seconds:default_model_cache_ttl_seconds)

(* Clone shares the cache and the live-discovery cell. *)
let settings_clone settings = { settings with settings_cache = settings.settings_cache }

let settings_set_api_key_model_discovery_enabled settings enabled =
  settings.settings_live_discovery := Some enabled

let settings_api_key_model_discovery_enabled settings =
  Option.value !(settings.settings_live_discovery)
    ~default:settings.settings_api_key_model_discovery_default

(* ---------- OpenAiModelsManager ---------- *)

type openai_models_manager = {
  originator_managers :
    (model_catalog_originator, openai_models_manager) Hashtbl.t;
  state : catalog_state ref;
  catalog_updates : refreshed_model_catalog option ref;
  update_subscribers : (refreshed_model_catalog option -> unit) list ref;
  settings : model_catalog_settings;
  endpoint_client : models_endpoint_client;
  mutable catalog_source : catalog_source;
  auth_mode : unit -> auth_mode option;
  auth_uses_codex_backend : unit -> bool;
  client_version : string;
  now : unit -> float;
  collaboration_plan_instructions : string;
  collaboration_default_instructions : string;
  etag_hint_metrics : string list ref;
  error_log : string list ref;
  read_lock_contended : bool ref;
}

let manager_log_error manager message =
  manager.error_log := message :: !(manager.error_log)

let publish_catalog_update manager update =
  manager.catalog_updates := update;
  List.iter (fun subscriber -> subscriber update) !(manager.update_subscribers)

let with_settings ~now ~client_version settings endpoint_client
    ?(auth_mode = fun () -> None) ?auth_uses_codex_backend
    ?(collaboration_plan_instructions = "")
    ?(collaboration_default_instructions = "") () =
  {
    originator_managers = Hashtbl.create 4;
    catalog_updates = ref None;
    update_subscribers = ref [];
    state =
      ref
        (catalog_state_bundled
           {
             M.fetched_at = now ();
             etag = None;
             client_version = Some (client_version_to_whole client_version);
             identity = endpoint_client.endpoint_identity ();
             models =
               (if settings.settings_skip_bundled_seed then []
                else bundled_models_list ());
           });
    settings;
    endpoint_client;
    catalog_source = Default_source;
    auth_mode;
    auth_uses_codex_backend =
      Option.value auth_uses_codex_backend
        ~default:(fun () ->
          match auth_mode () with
          | Some mode -> auth_mode_uses_codex_backend mode
          | None -> false);
    client_version = client_version_to_whole client_version;
    now;
    collaboration_plan_instructions;
    collaboration_default_instructions;
    etag_hint_metrics = ref [];
    error_log = ref [];
    read_lock_contended = ref false;
  }

let manager_new ~now ~client_version codex_home endpoint_client ?auth_mode
    ?auth_uses_codex_backend ?collaboration_plan_instructions
    ?collaboration_default_instructions () =
  with_settings ~now ~client_version (settings_disk ~now codex_home)
    endpoint_client ?auth_mode ?auth_uses_codex_backend
    ?collaboration_plan_instructions ?collaboration_default_instructions ()

let manager_new_without_cache ~now ~client_version endpoint_client ?auth_mode
    ?auth_uses_codex_backend ?collaboration_plan_instructions
    ?collaboration_default_instructions () =
  with_settings ~now ~client_version (settings_default ()) endpoint_client
    ?auth_mode ?auth_uses_codex_backend ?collaboration_plan_instructions
    ?collaboration_default_instructions ()

let manager_new_with_cache ~now ~client_version cache endpoint_client
    ?auth_mode ?auth_uses_codex_backend ?collaboration_plan_instructions
    ?collaboration_default_instructions () =
  with_settings ~now ~client_version (settings_with_cache cache)
    endpoint_client ?auth_mode ?auth_uses_codex_backend
    ?collaboration_plan_instructions ?collaboration_default_instructions ()

(* with_provider_catalog: explicit source, bundled seed cleared,
   auth identity retained. *)
let with_provider_catalog manager =
  manager.catalog_source <- Explicit_provider_source;
  !(manager.state).entry <-
    { !(manager.state).entry with M.models = [] };
  manager

(* ---------- predicates ---------- *)

let manager_uses_api_key_auth manager =
  endpoint_uses_api_key_auth manager.endpoint_client (manager.auth_mode ())

let supports_api_key_discovery manager =
  manager.endpoint_client.endpoint_supports_api_key_models
  && not manager.endpoint_client.endpoint_has_command_auth
  && manager_uses_api_key_auth manager

let api_key_discovery_disabled manager =
  manager_uses_api_key_auth manager
  && not manager.endpoint_client.endpoint_has_command_auth
  && ((not manager.endpoint_client.endpoint_supports_api_key_models)
     || not (settings_api_key_model_discovery_enabled manager.settings))

let should_refresh_models manager =
  manager.endpoint_client.endpoint_supports_gateway_catalog
  || manager.endpoint_client.endpoint_uses_codex_backend ()
  || manager.endpoint_client.endpoint_has_command_auth
  || supports_api_key_discovery manager

let catalog_is_initialized manager state =
  state.initialized && state.entry.M.identity <> None
  && state.entry.M.identity = manager.endpoint_client.endpoint_identity ()

let models_for_entry manager entry =
  let selection =
    if api_key_discovery_disabled manager then Discovery_disabled_selection
    else if
      entry.M.identity <> None
      && entry.M.identity = manager.endpoint_client.endpoint_identity ()
    then Current_snapshot
    else Fallback_selection
  in
  let models =
    match selection with
    | Current_snapshot -> entry.M.models
    | Discovery_disabled_selection | Fallback_selection ->
        Option.value (catalog_source_fallback_models manager.catalog_source)
          ~default:[]
  in
  { selection; selected_models = models }

let read_snapshot manager =
  let state = !(manager.state) in
  let selected = models_for_entry manager state.entry in
  let outcome =
    resolution_selected Resolution_snapshot state selected.selection
  in
  lookup_outcome_record outcome;
  selected.selected_models

let get_remote_models manager = read_snapshot manager

let try_get_remote_models manager =
  if !(manager.read_lock_contended) then begin
    lookup_outcome_record lookup_outcome_busy;
    Error "try_lock"
  end
  else Ok (read_snapshot manager)

let current_provider_catalog manager =
  match !(manager.catalog_updates) with
  | None -> None
  | Some catalog ->
      if
        api_key_discovery_disabled manager
        || manager.endpoint_client.endpoint_identity ()
           <> Some catalog.refreshed_identity
      then None
      else Some catalog

(* fresh: age must convert to a non-negative duration within
   TTL; a future fetched_at is not fresh upstream. *)
let fresh_provider_catalog manager =
  match current_provider_catalog manager with
  | None -> None
  | Some catalog ->
      let age = manager.now () -. catalog.refreshed_fetched_at in
      if age < 0.0 || age > default_model_cache_ttl_seconds then None
      else Some catalog

let refreshed_model_catalog manager =
  Option.map
    (fun catalog -> catalog.refreshed_models)
    (current_provider_catalog manager)

let model_catalog_updates_subscribe manager subscriber =
  manager.update_subscribers := subscriber :: !(manager.update_subscribers);
  !(manager.catalog_updates)

(* ---------- candidate lookup / construct ---------- *)

let find_model_by_longest_prefix = G.find_model_by_longest_prefix
let find_model_by_namespaced_suffix = G.find_model_by_namespaced_suffix
let find_model_from_candidates = G.find_model_from_candidates
let matches_access_programs = G.matches_access_programs

let construct_model_info model remote config =
  let resolved =
    match remote with
    | Some found -> found
    | None -> { model = model_info_from_slug model; origin = Synthetic_origin }
  in
  {
    resolved with
    model =
      with_config_overrides { resolved.model with M.slug = model } config;
  }

let construct_model_info_from_candidates model candidates origin config =
  let remote =
    Option.map
      (fun found -> { model = found; origin })
      (find_model_from_candidates model candidates)
  in
  construct_model_info model remote config

let confirms_access_programs manager model =
  match fresh_provider_catalog manager with
  | Some catalog -> matches_access_programs catalog.refreshed_models model
  | None -> false

let fresh_provider_models manager =
  Option.map
    (fun catalog -> catalog.refreshed_models)
    (fresh_provider_catalog manager)

(* ---------- apply / cache / fetch / load ---------- *)

let apply_remote_models manager mode entry =
  let current = !(manager.state) in
  if
    entry.M.identity <> manager.endpoint_client.endpoint_identity ()
    || (mode = Initialize && catalog_is_initialized manager current)
  then false
  else begin
    let catalog = catalog_state_provider entry in
    let remote_only =
      List.exists (fun m -> m.M.visibility = M.List) entry.M.models
      && (supports_api_key_discovery manager
         || (match manager.auth_mode () with
            | Some mode -> auth_mode_has_chatgpt_account mode
            | None -> false))
    in
    let models =
      if
        (not remote_only)
        && not manager.endpoint_client.endpoint_supports_gateway_catalog
      then
        match catalog_source_fallback_models manager.catalog_source with
        | None -> entry.M.models
        | Some bundled ->
            let merged = ref bundled in
            List.iter
              (fun model ->
                if List.exists (fun m -> m.M.slug = model.M.slug) !merged
                then
                  merged :=
                    List.map
                      (fun m -> if m.M.slug = model.M.slug then model else m)
                      !merged
                else merged := !merged @ [ model ])
              entry.M.models;
            !merged
      else entry.M.models
    in
    catalog.entry <- { entry with M.models };
    catalog.generation <- Int64.add current.generation 1L;
    manager.state := catalog;
    true
  end

let try_load_cache manager mode =
  match manager.settings.settings_cache with
  | None -> None
  | Some cache -> (
      match manager.endpoint_client.endpoint_identity () with
      | None -> None
      | Some identity ->
          let current = !(manager.state) in
          if
            current.entry.M.fetched_at = invalidated_fetched_at
            && current.entry.M.identity = Some identity
          then None
          else
            match cache.cache_load_with_source manager.client_version with
            | Error message ->
                manager_log_error manager
                  (Printf.sprintf "failed to load models cache: %s" message);
                None
            | Ok None -> None
            | Ok (Some (cache_entry, layer)) ->
                if cache_entry.M.fetched_at = invalidated_fetched_at then None
                else if cache_entry.M.client_version <> Some manager.client_version
                then None
                else if
                  cache_entry.M.identity <> Some identity
                  || manager.endpoint_client.endpoint_identity ()
                     <> Some identity
                then None
                else if
                  mode = Initialize
                  && catalog_is_initialized manager !(manager.state)
                then Some Resolution_snapshot
                else if apply_remote_models manager mode cache_entry then
                  Some
                    (Resolution_cached (layer, !(manager.state).generation))
                else None)

let fetch_and_update_models manager mode =
  let client_version = manager.client_version in
  let request_identity = manager.endpoint_client.endpoint_identity () in
  match manager.endpoint_client.endpoint_list_models client_version with
  | Error error ->
      let implicit_gateway =
        manager.catalog_source = Default_source
        && manager.endpoint_client.endpoint_supports_gateway_catalog
      in
      let is_provider_catalog =
        implicit_gateway || manager.catalog_source = Explicit_provider_source
      in
      let access_denied =
        match error.fetch_status with Some (401 | 403) -> true | _ -> false
      in
      let credentials_rejected = error.fetch_credentials_rejected in
      let invalidated = ref false in
      if is_provider_catalog && (access_denied || credentials_rejected) then begin
        if request_identity <> manager.endpoint_client.endpoint_identity ()
        then invalidated := false
        else begin
          let current = !(manager.state) in
          current.entry <-
            {
              current.entry with
              M.fetched_at = invalidated_fetched_at;
              models = [];
              etag = None;
              identity =
                (if implicit_gateway && not credentials_rejected then None
                 else request_identity);
            };
          current.provider_model_ids <- [];
          current.initialized <- true;
          publish_catalog_update manager None;
          invalidated := true;
          (match (request_identity, manager.settings.settings_cache) with
          | Some identity, Some cache -> (
              let persist () =
                match cache.cache_load client_version with
                | Error message -> Error message
                | Ok (Some entry)
                  when entry.M.identity = Some identity
                       && entry.M.client_version = Some client_version ->
                    cache.cache_store
                      {
                        entry with
                        M.fetched_at = invalidated_fetched_at;
                        etag = None;
                        models = [];
                      }
                | Ok _ -> Ok ()
              in
              match persist () with
              | Ok () -> ()
              | Error message ->
                  manager_log_error manager
                    (Printf.sprintf "failed to invalidate models cache: %s"
                       message))
          | _ -> ())
        end
      end;
      if
        is_provider_catalog && (access_denied || credentials_rejected)
        && request_identity <> manager.endpoint_client.endpoint_identity ()
      then Error error
      else if implicit_gateway && not credentials_rejected then
        Ok Resolution_failed
      else Error error
  | Ok response ->
      let identity = response.response_identity in
      if
        Some identity <> manager.endpoint_client.endpoint_identity ()
        || (mode = Initialize
           && catalog_is_initialized manager !(manager.state))
      then Ok (Resolution_fetched None)
      else begin
        let fetched_at = manager.now () in
        let refreshed =
          {
            refreshed_identity = identity;
            refreshed_models = response.response_models;
            refreshed_fetched_at = fetched_at;
          }
        in
        let entry =
          {
            M.fetched_at;
            etag = response.response_etag;
            client_version = Some client_version;
            identity = Some identity;
            models = response.response_models;
          }
        in
        (match manager.settings.settings_cache with
        | Some cache -> (
            match cache.cache_store entry with
            | Ok () -> ()
            | Error message ->
                manager_log_error manager
                  (Printf.sprintf "failed to write models cache: %s" message))
        | None -> ());
        if apply_remote_models manager mode entry then begin
          publish_catalog_update manager (Some refreshed);
          Ok (Resolution_fetched (Some !(manager.state).generation))
        end
        else Ok (Resolution_fetched None)
      end

let load_catalog manager mode =
  if api_key_discovery_disabled manager then Ok Resolution_disabled
  else begin
    let should_refresh = should_refresh_models manager in
    if mode = Initialize && catalog_is_initialized manager !(manager.state)
    then Ok Resolution_snapshot
    else if not should_refresh then
      match mode with
      | Initialize | Refresh (Offline | Online_if_uncached) ->
          Ok (Option.value (try_load_cache manager mode) ~default:Resolution_snapshot)
      | Refresh (In_memory | Online) -> Ok Resolution_snapshot
    else
      match mode with
      | Refresh In_memory -> Ok Resolution_snapshot
      | Refresh Offline ->
          Ok (Option.value (try_load_cache manager mode) ~default:Resolution_snapshot)
      | Initialize | Refresh Online_if_uncached -> (
          match try_load_cache manager mode with
          | Some resolution -> Ok resolution
          | None -> fetch_and_update_models manager mode)
      | Refresh Online -> fetch_and_update_models manager mode
  end

let refresh_available_models manager strategy =
  with_lookup_purpose "maintenance" (fun () ->
      match load_catalog manager (Refresh strategy) with
      | Ok _ -> Ok ()
      | Error error -> Error error)

let needs_initialization manager =
  if manager.endpoint_client.endpoint_auth_requires_resolution () then true
  else if api_key_discovery_disabled manager then false
  else if !(manager.read_lock_contended) then true
  else not (catalog_is_initialized manager !(manager.state))

let ensure_initialized manager =
  ignore (should_refresh_models manager);
  let state = !(manager.state) in
  if catalog_is_initialized manager state then begin
    let selection =
      if api_key_discovery_disabled manager then Discovery_disabled_selection
      else Current_snapshot
    in
    lookup_outcome_record
      (resolution_selected Resolution_snapshot state selection)
  end
  else begin
    let resolution =
      match load_catalog manager Initialize with
      | Ok resolution -> resolution
      | Error error ->
          manager_log_error manager
            (Printf.sprintf "failed to initialize model catalog: %s"
               error.fetch_message);
          Resolution_failed
    in
    let state = !(manager.state) in
    let selected = models_for_entry manager state.entry in
    lookup_outcome_record
      (resolution_selected resolution state selected.selection)
  end

let model_catalog_with_origins manager strategy =
  let resolution =
    if strategy = In_memory then Resolution_snapshot
    else
      match load_catalog manager (Refresh strategy) with
      | Ok resolution -> resolution
      | Error error ->
          manager_log_error manager
            (Printf.sprintf "failed to refresh available models: %s"
               error.fetch_message);
          Resolution_failed
  in
  let state = !(manager.state) in
  let selected = models_for_entry manager state.entry in
  let outcome = resolution_selected resolution state selected.selection in
  let catalog = catalog_state_model_catalog state selected in
  lookup_outcome_record outcome;
  catalog

let raw_model_catalog manager strategy =
  List.map
    (fun entry -> entry.model)
    (model_catalog_with_origins manager strategy)

(* ---------- presets / defaults ---------- *)

let build_available_models manager remote_models =
  G.build_available_models remote_models
    ~uses_codex_backend:(manager.auth_uses_codex_backend ())

let list_models manager strategy =
  build_available_models manager (raw_model_catalog manager strategy)

let try_list_models manager =
  match try_get_remote_models manager with
  | Ok models -> Ok (build_available_models manager models)
  | Error _ as error -> error

let default_model_from_available = G.default_model_from_available
let requested_model_is_available = G.requested_model_is_available

let get_default_model manager model _allow_provider_model_fallback strategy =
  match model with
  | Some model -> model
  | None -> default_model_from_available (list_models manager strategy)

let list_collaboration_modes manager =
  builtin_collaboration_mode_presets
    ~plan_instructions:manager.collaboration_plan_instructions
    ~default_instructions:manager.collaboration_default_instructions

(* ---------- get_model_info ---------- *)

let get_model_info manager model config =
  let state = !(manager.state) in
  let selected = models_for_entry manager state.entry in
  let remote =
    let found =
      match manager.catalog_source with
      | Default_source -> find_model_from_candidates model selected.selected_models
      | Explicit_provider_source ->
          List.find_opt (fun c -> c.M.slug = model) selected.selected_models
    in
    Option.map
      (fun found ->
        {
          model = found;
          origin = catalog_state_model_origin state selected found.M.slug;
        })
      found
  in
  let remote =
    match remote with
    | Some _ as found -> found
    | None ->
        if config.MR.model_catalog <> None
           || manager.settings.settings_skip_bundled_seed
        then None
        else
          match catalog_source_fallback_models manager.catalog_source with
          | None -> None
          | Some bundled -> (
              match manager.endpoint_client.endpoint_bundled_model_auth () with
              | None -> None
              | Some auth -> (
                  match List.find_opt (fun e -> e.M.slug = model) bundled with
                  | None ->
                      if not (auth_mode_has_chatgpt_account auth) then None
                      else
                        let listed =
                          List.filter
                            (fun e -> e.M.visibility = M.List)
                            bundled
                        in
                        (match
                           List.fold_left
                             (fun best entry ->
                               match best with
                               | None -> Some entry
                               | Some current ->
                                   if entry.M.priority < current.M.priority
                                   then Some entry
                                   else best)
                             None listed
                         with
                        | None -> None
                        | Some default ->
                            Some
                              {
                                model =
                                  { default with M.display_name = model };
                                origin = Synthetic_origin;
                              })
                  | Some entry ->
                      if auth_mode_uses_codex_backend auth || entry.M.supported_in_api
                      then Some { model = entry; origin = Bundled_origin }
                      else None))
  in
  let resolved = construct_model_info model remote config in
  if
    resolved.origin = Synthetic_origin && config.MR.model_catalog = None
    && manager.endpoint_client.endpoint_supports_tool_search_fallback ()
  then { resolved with model = { resolved.model with M.supports_search_tool = true } }
  else resolved

(* ---------- etag refresh ---------- *)

let refresh_if_new_etag manager hint =
  let state = !(manager.state) in
  let entry = state.entry in
  let identity =
    match entry.M.identity with
    | Some id
      when manager.endpoint_client.endpoint_identity () = Some id ->
        Some id
    | _ -> None
  in
  let cached_and_return =
    match hint with
    | Catalog_etag _ -> Some entry.M.etag
    | Model_etag { slug; _ } ->
        if identity = None || not (List.mem slug state.provider_model_ids)
        then None
        else
          Some
            (match List.find_opt (fun m -> m.M.slug = slug) entry.M.models with
            | Some model -> model.M.model_etag
            | None -> None)
  in
  match cached_and_return with
  | None -> ()
  | Some cached -> (
      let refresh_online () =
        match refresh_available_models manager Online with
        | Ok () -> ()
        | Error error ->
            manager_log_error manager
              (Printf.sprintf "failed to refresh available models: %s"
                 error.fetch_message)
      in
      match hint with
      | Model_etag { etag; _ } ->
          if cached = Some etag then () else refresh_online ()
      | Catalog_etag etag -> (
          let result, matched_identity =
            match (identity, cached) with
            | Some id, Some cached_etag when cached_etag = etag ->
                ("match", Some id)
            | Some _, Some _ -> ("mismatch", None)
            | _ -> ("no_baseline", None)
          in
          manager.etag_hint_metrics := result :: !(manager.etag_hint_metrics);
          match matched_identity with
          | Some matched_id -> (
              match manager.settings.settings_cache with
              | Some cache -> (
                  match
                    cache.cache_refresh_ttl
                      ~client_version:manager.client_version
                      ~identity:matched_id ~etag
                  with
                  | Ok () -> ()
                  | Error message ->
                      manager_log_error manager
                        (Printf.sprintf "failed to renew cache TTL: %s" message))
              | None -> ())
          | None -> refresh_online ()))

(* ---------- originators / auth change ---------- *)

let for_originator manager originator_name =
  match originator_from_originator originator_name with
  | None -> None
  | Some originator -> (
      match Hashtbl.find_opt manager.originator_managers originator with
      | Some existing -> Some existing
      | None -> (
          match manager.endpoint_client.endpoint_for_originator originator with
          | None -> None
          | Some endpoint ->
              let settings = settings_clone manager.settings in
              settings.settings_cache <-
                (match settings.settings_cache with
                | None -> None
                | Some cache -> cache.cache_for_originator originator);
              let derived =
                with_settings ~now:manager.now
                  ~client_version:manager.client_version settings endpoint
                  ~auth_mode:manager.auth_mode
                  ~auth_uses_codex_backend:manager.auth_uses_codex_backend
                  ~collaboration_plan_instructions:
                    manager.collaboration_plan_instructions
                  ~collaboration_default_instructions:
                    manager.collaboration_default_instructions ()
              in
              let derived =
                if manager.catalog_source = Explicit_provider_source then
                  with_provider_catalog derived
                else derived
              in
              Hashtbl.replace manager.originator_managers originator derived;
              Some derived))

let refresh_originator_catalogs manager =
  let managers =
    Hashtbl.fold (fun _ manager acc -> manager :: acc)
      manager.originator_managers []
  in
  List.iter
    (fun derived ->
      ignore
        (with_lookup_purpose "maintenance" (fun () ->
             list_models derived Online)))
    managers

let set_api_key_model_discovery_enabled manager enabled =
  settings_set_api_key_model_discovery_enabled manager.settings enabled

let refresh_after_auth_change manager =
  let started = manager.now () in
  let result =
    if not (should_refresh_models manager) then Ok ()
    else
      let identity = manager.endpoint_client.endpoint_identity () in
      if identity <> None && !(manager.state).entry.M.identity = identity
      then Ok ()
      else refresh_available_models manager Online_if_uncached
  in
  let elapsed = manager.now () -. started in
  if elapsed > 5.0 || result <> Ok () then
    manager_log_error manager
      "model catalog refresh after auth change failed or timed out"

let manager_auth_mode manager = manager.auth_mode ()

(* ---------- StaticModelsManager ---------- *)

type static_models_manager = {
  static_models : M.model_info list;
  static_auth_mode : unit -> auth_mode option;
  static_auth_uses_codex_backend : unit -> bool;
  static_origin : model_origin;
  static_plan_instructions : string;
  static_default_instructions : string;
}

let static_new ?(auth_mode = fun () -> None) ?auth_uses_codex_backend
    ?(plan_instructions = "") ?(default_instructions = "") models origin =
  {
    static_models = models;
    static_auth_mode = auth_mode;
    static_auth_uses_codex_backend =
      Option.value auth_uses_codex_backend
        ~default:(fun () ->
          match auth_mode () with
          | Some mode -> auth_mode_uses_codex_backend mode
          | None -> false);
    static_origin = origin;
    static_plan_instructions = plan_instructions;
    static_default_instructions = default_instructions;
  }

let static_needs_initialization _ = false
let static_ensure_initialized _ = ()
let static_model_catalog_updates _ = None
let static_refreshed_model_catalog _ = None
let static_fresh_provider_models _ = None
let static_for_originator _ _ = None
let static_set_api_key_model_discovery_enabled _ _ = ()
let static_refresh_after_auth_change _ = ()
let static_refresh_if_new_etag _ _ = ()

let static_confirms_access_programs manager model =
  matches_access_programs manager.static_models model

let static_model_catalog_with_origins manager =
  List.map
    (fun model -> { model; origin = manager.static_origin })
    manager.static_models

let static_raw_model_catalog manager = manager.static_models

let static_build_available_models manager models =
  G.build_available_models models
    ~uses_codex_backend:(manager.static_auth_uses_codex_backend ())

let static_list_models manager =
  static_build_available_models manager manager.static_models

let static_try_list_models manager = Ok (static_list_models manager)
let static_get_remote_models manager = manager.static_models
let static_try_get_remote_models manager = Ok manager.static_models
let static_auth_mode_of manager = manager.static_auth_mode ()

let static_get_model_info manager model config =
  construct_model_info_from_candidates model manager.static_models
    manager.static_origin config

let static_get_default_model manager model allow_provider_model_fallback =
  let available = static_list_models manager in
  if allow_provider_model_fallback then
    if requested_model_is_available model available then
      Option.value model ~default:""
    else default_model_from_available available
  else
    match model with
    | Some model -> model
    | None -> default_model_from_available available

let static_list_collaboration_modes manager =
  builtin_collaboration_mode_presets
    ~plan_instructions:manager.static_plan_instructions
    ~default_instructions:manager.static_default_instructions

(* ---------- test_support.rs ---------- *)

let get_model_offline_for_tests model =
  match model with
  | Some model -> model
  | None ->
      let models =
        List.stable_sort
          (fun a b -> compare a.M.priority b.M.priority)
          (bundled_models_list ())
      in
      let presets = List.map MR.model_preset_of_model_info models in
      (match
         List.find_opt (fun p -> p.MR.preset_show_in_picker) presets
       with
      | Some preset -> preset.MR.preset_model
      | None -> (
          match presets with
          | preset :: _ -> preset.MR.preset_model
          | [] -> ""))

let construct_model_info_offline_for_tests model config =
  let candidates =
    Option.value config.MR.model_catalog ~default:[]
  in
  construct_model_info_from_candidates model candidates
    Explicit_config_origin config
