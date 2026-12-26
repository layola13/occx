(* Models catalog remote refresh execution.
   Upstream: models-manager/src/{manager,cache,catalog,config,
   etag,lookup,originator,model_presets,
   collaboration_mode_presets}.rs, codex-api/src/endpoint/
   models.rs, model-provider/src/{models_endpoint,
   models_identity,catalog_factory}.rs.
   Reuse: ococ models catalog fetch carries opencode provider
   semantics; surface re-transcribed, sending via sqrequest. *)

module M = Codex_models
module J = Codex_json
module T = Codex_transport

let models_refresh_timeout_seconds = 5
let models_endpoint_path = "/models"
let fedramp_codex_base_url = "https://gov.chatgpt.com/backend-api/codex"

(* ---------- originator.rs ---------- *)

type model_catalog_originator =
  | Work
  | Work_web
  | Work_desktop
  | Work_mobile
  | Chat
  | Orbit
  | Orbit_web
  | Orbit_desktop
  | Orbit_mobile

let originator_to_string = function
  | Work -> "codex_work_cca"
  | Work_web -> "codex_work_web"
  | Work_desktop -> "codex_work_desktop"
  | Work_mobile -> "codex_work_mobile"
  | Chat -> "chatgpt_cca"
  | Orbit -> "orbit_cca"
  | Orbit_web -> "orbit_cca_web"
  | Orbit_desktop -> "orbit_cca_desktop"
  | Orbit_mobile -> "orbit_cca_mobile"

let originator_of_string = function
  | "codex_work_cca" -> Some Work
  | "codex_work_web" -> Some Work_web
  | "codex_work_desktop" -> Some Work_desktop
  | "codex_work_mobile" -> Some Work_mobile
  | "chatgpt_cca" -> Some Chat
  | "orbit_cca" -> Some Orbit
  | "orbit_cca_web" -> Some Orbit_web
  | "orbit_cca_desktop" -> Some Orbit_desktop
  | "orbit_cca_mobile" -> Some Orbit_mobile
  | _ -> None

(* ---------- config.rs / catalog.rs ---------- *)

type models_manager_config = {
  model_context_window : int64 option;
  model_auto_compact_token_limit : int64 option;
  tool_output_token_limit : int option;
  base_instructions : string option;
  personality : string option;
  model_catalog : M.model_info list option;
}

type catalog_selection = Bundled_catalog | Provider_catalog

(* ModelOrigin (protocol openai_models.rs): Unknown_origin is
   the synthetic fallback metadata origin. *)
type model_origin =
  | Bundled_origin
  | Provider_origin
  | Explicit_config_origin
  | Unknown_origin

(* ---------- cache load/store (cache.rs, manager.rs) ---------- *)

let load_cache codex_home =
  let path = M.cache_path codex_home in
  if not (Sys.file_exists path) then Ok None
  else
    try
      let ic = open_in_bin path in
      let body = really_input_string ic (in_channel_length ic) in
      close_in ic;
      match J.of_string body with
      | Error e -> Error e
      | Ok j -> (
          match M.cache_entry_of_json j with
          | Ok entry -> Ok (Some entry)
          | Error e -> Error e)
    with Sys_error e -> Error e

(* save_file (cache.rs): create_dir_all(parent), pretty JSON
   written directly to the cache path, no trailing newline. *)
let store_cache codex_home entry =
  let rec mkdir_all path =
    if path = "" || path = "." || path = "/" || Sys.file_exists path then ()
    else begin
      mkdir_all (Filename.dirname path);
      try Unix.mkdir path 0o777
      with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  try
    let path = M.cache_path codex_home in
    mkdir_all (Filename.dirname path);
    let oc = open_out_bin path in
    output_string oc (J.to_string_pretty (M.cache_entry_to_json entry));
    close_out oc;
    Ok ()
  with
  | Sys_error e -> Error e
  | Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* ---------- endpoint fetch (codex-api endpoint/models.rs) ----
   GET {base}/models?client_version={whole}; the response ETag
   header is stored with the catalog. Upstream sends no
   If-None-Match and has no 304 path on this endpoint: etag
   revalidation happens through refresh_if_new_etag hints from
   inference responses (x-models-etag / x-model-etag), which
   renew the cache TTL on a catalog-etag match or trigger an
   Online refresh on mismatch. *)

type models_endpoint_response = {
  models : M.model_info list;
  etag : string option;
  identity : string;
}

(* credentials_rejected: RefreshTokenFailed /
   GatewayLoginRequired error details upstream. *)
type fetch_error = {
  status : int option;
  message : string;
  credentials_rejected : bool;
}

let header_get headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

(* Typed sender seam: the endpoint/auth layer reports
   RefreshTokenFailed / GatewayLoginRequired as a typed
   fetch_error (credentials_rejected), exactly as upstream
   list_models returns CodexErr details; a plain transport
   string error is never a credential rejection. *)
let fetch_models_with_typed ~send ~base_url ~client_version ~headers ~identity
    =
  let url = M.models_request_url ~base_url ~client_version in
  match send { T.meth = "GET"; url; headers; body = None } with
  | Error fetch_error -> Error fetch_error
  | Ok resp ->
      if resp.T.status >= 200 && resp.T.status < 300 then
        match J.of_string resp.T.body with
        | Error e ->
            Error
              {
                status = Some resp.T.status;
                message =
                  Printf.sprintf
                    "failed to decode models response: %s (body: %d bytes)"
                    e (String.length resp.T.body);
                credentials_rejected = false;
              }
        | Ok j -> (
            match M.models_response_of_json j with
            | Error e -> Error
                  {
                    status = Some resp.T.status;
                    message = e;
                    credentials_rejected = false;
                  }
            | Ok models ->
                Ok
                  {
                    models;
                    etag = header_get resp.T.headers "etag";
                    identity;
                  })
      else
        Error
          {
            status = Some resp.T.status;
            message =
              Printf.sprintf "models endpoint request failed with status %d"
                resp.T.status;
            credentials_rejected = false;
          }

let fetch_models_with ~send ~base_url ~client_version ~headers ~identity =
  fetch_models_with_typed
    ~send:(fun request ->
      Result.map_error
        (fun message ->
          { status = None; message; credentials_rejected = false })
        (send request))
    ~base_url ~client_version ~headers ~identity

let fetch_models ~base_url ~client_version ~headers ~identity =
  fetch_models_with ~send:T.Sqrequest_transport.send ~base_url ~client_version
    ~headers ~identity

(* ---------- manager state (models-manager manager.rs) ----------
   In-memory snapshot + disk cache + endpoint, with upstream
   refresh semantics:
   - InMemory: current snapshot only, no cache, no network.
   - Offline: fresh identity-matching cache, else snapshot.
   - OnlineIfUncached: fresh cache, else fetch.
   - Online: always fetch.
   Cache reuse requires TTL freshness (300s), matching
   client_version and matching provider/auth identity; legacy
   entries without identity are misses. A failed fetch surfaces
   an error (the last snapshot is kept, not silently served as
   fresh), except an implicit gateway catalog, which is
   optional and falls back to the bundled models. A 401/403
   against a provider catalog invalidates snapshot and cache
   (fetched_at = MIN_UTC sentinel, models cleared). Remote
   models merge over the bundled catalog by slug unless the
   catalog is remote-only (visible remote models under API-key
   discovery or a ChatGPT account) or a gateway catalog. *)

type catalog_source = Default_catalog | Explicit_provider_catalog

(* DateTime::<Utc>::MIN_UTC as epoch seconds: the invalidated
   sentinel, rejected even by native-TTL backends upstream. *)
let invalidated_fetched_at = -62167219200.0

type refreshed_catalog = {
  refreshed_identity : string;
  refreshed_models : M.model_info list;
  refreshed_fetched_at : float;
}

type manager = {
  codex_home : string;
  source : catalog_source;
  supports_gateway : bool;
  remote_only_auth : bool;
  identity : unit -> string option;
  (* ModelsEndpointClient predicates (manager.rs): *)
  supports_api_key_models : bool;
  has_command_auth : bool;
  uses_api_key_auth : unit -> bool;
  uses_codex_backend : unit -> bool;
  has_chatgpt_account : unit -> bool;
  cache_enabled : bool;
  skip_bundled_seed : bool;
  (* bundled_model_auth: (uses_codex_backend, has_chatgpt_account)
     of the auth that may recover bundled metadata, if any. *)
  bundled_model_auth : unit -> (bool * bool) option;
  supports_tool_search_fallback : bool;
  mutable api_key_discovery_enabled : bool;
  mutable entry : M.models_cache_entry;
  mutable initialized : bool;
  mutable provider_model_ids : string list;
  mutable generation : int64;
  mutable catalog_updates : refreshed_catalog option;
}

let create_manager ~codex_home ~source ~supports_gateway ~remote_only_auth
    ~identity ?(supports_api_key_models = false) ?(has_command_auth = false)
    ?(uses_api_key_auth = fun () -> false)
    ?(uses_codex_backend = fun () -> true) ?has_chatgpt_account
    ?(cache_enabled = true) ?(api_key_discovery_enabled = true)
    ?(skip_bundled_seed = false) ?(bundled_model_auth = fun () -> None)
    ?(supports_tool_search_fallback = false) () =
  {
    codex_home;
    source;
    supports_gateway;
    remote_only_auth;
    identity;
    supports_api_key_models;
    has_command_auth;
    uses_api_key_auth;
    uses_codex_backend;
    has_chatgpt_account =
      (match has_chatgpt_account with
      | Some f -> f
      | None -> fun () -> remote_only_auth);
    cache_enabled;
    skip_bundled_seed;
    bundled_model_auth;
    supports_tool_search_fallback;
    api_key_discovery_enabled;
    (* Bundled seed (with_settings): the initial entry carries
       the endpoint identity and the bundled catalog (cleared
       for an explicit provider catalog or skip_bundled_seed),
       so etag baselines and snapshot selection see the same
       identity upstream does before any refresh. *)
    entry =
      {
        M.fetched_at = Unix.gettimeofday ();
        etag = None;
        client_version = None;
        identity = identity ();
        models =
          (match source with
          | Explicit_provider_catalog -> []
          | Default_catalog ->
              if skip_bundled_seed then []
              else
                match M.bundled_models () with
                | Ok models -> models
                | Error _ -> []);
      };
    initialized = false;
    provider_model_ids = [];
    generation = 0L;
    catalog_updates = None;
  }

let set_api_key_model_discovery_enabled manager enabled =
  manager.api_key_discovery_enabled <- enabled

(* supports_api_key_discovery / api_key_discovery_disabled /
   should_refresh_models (manager.rs), verbatim. Command-auth
   providers retain their existing discovery behaviour. *)
let supports_api_key_discovery manager =
  manager.supports_api_key_models && not manager.has_command_auth
  && manager.uses_api_key_auth ()

let api_key_discovery_disabled manager =
  manager.uses_api_key_auth () && not manager.has_command_auth
  && ((not manager.supports_api_key_models)
     || not manager.api_key_discovery_enabled)

let should_refresh_models manager =
  manager.supports_gateway || manager.uses_codex_backend ()
  || manager.has_command_auth || supports_api_key_discovery manager

let catalog_is_initialized manager =
  manager.initialized && manager.entry.M.identity <> None
  && manager.entry.M.identity = manager.identity ()

let fallback_models manager =
  match manager.source with
  | Default_catalog -> (
      match M.bundled_models () with Ok models -> models | Error _ -> [])
  | Explicit_provider_catalog -> []

(* models_for_entry: the snapshot is only served under its own
   identity; otherwise the bundled fallback (or empty for an
   explicit provider catalog). *)
(* models_for_entry: discovery-disabled hides even a matching
   snapshot; a runtime opt-out must hide catalogs fetched
   before the flag was disabled, too. *)
let snapshot_models manager =
  if api_key_discovery_disabled manager then fallback_models manager
  else
    match (manager.entry.M.identity, manager.identity ()) with
    | Some id, Some current when id = current -> manager.entry.M.models
    | _ -> fallback_models manager

(* current/fresh_provider_catalog: identity must still match,
   discovery must be enabled, freshness is a non-negative age
   within TTL (upstream (now - fetched_at).to_std() fails for
   a future fetched_at, yielding None). *)
let current_provider_catalog manager =
  match manager.catalog_updates with
  | None -> None
  | Some catalog ->
      if
        api_key_discovery_disabled manager
        || manager.identity () <> Some catalog.refreshed_identity
      then None
      else Some catalog

let fresh_provider_catalog manager =
  match current_provider_catalog manager with
  | None -> None
  | Some catalog ->
      let age = Unix.gettimeofday () -. catalog.refreshed_fetched_at in
      if age < 0.0 || age > float_of_int M.default_model_cache_ttl_seconds
      then None
      else Some catalog

let fresh_provider_models manager =
  Option.map
    (fun catalog -> catalog.refreshed_models)
    (fresh_provider_catalog manager)

(* refreshed_model_catalog: the current provider response, if
   its identity is still current; a disk-cache reload is not a
   fresh provider response and never populates this. *)
let refreshed_model_catalog manager =
  Option.map
    (fun catalog -> catalog.refreshed_models)
    (current_provider_catalog manager)

let apply_remote_models manager entry =
  if entry.M.identity <> manager.identity () then false
  else begin
    let remote_only =
      List.exists (fun m -> m.M.visibility = M.List) entry.M.models
      && (supports_api_key_discovery manager
         || manager.has_chatgpt_account ())
    in
    let models =
      if (not remote_only) && not manager.supports_gateway then
        match manager.source with
        | Explicit_provider_catalog -> entry.M.models
        | Default_catalog ->
            let merged = ref (fallback_models manager) in
            List.iter
              (fun model ->
                if
                  List.exists (fun m -> m.M.slug = model.M.slug) !merged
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
    manager.provider_model_ids <-
      List.map (fun m -> m.M.slug) entry.M.models;
    manager.entry <- { entry with M.models };
    manager.initialized <- true;
    manager.generation <- Int64.add manager.generation 1L;
    true
  end

(* try_load_cache: fresh + version + identity, or nothing. An
   invalidated snapshot for this identity blocks stale cache
   resurrection. *)
let try_load_cache manager ~client_version =
  if not manager.cache_enabled then false
  else
  let whole = M.client_version_to_whole client_version in
  match manager.identity () with
  | None -> false
  | Some identity ->
      if
        manager.entry.M.fetched_at = invalidated_fetched_at
        && manager.entry.M.identity = Some identity
      then false
      else
        match load_cache manager.codex_home with
        | Error _ | Ok None -> false
        | Ok (Some entry) ->
            entry.M.fetched_at <> invalidated_fetched_at
            && entry.M.client_version = Some whole
            && entry.M.identity = Some identity
            && M.cache_entry_is_fresh ~now:(Unix.gettimeofday ())
                 ~ttl_seconds:M.default_model_cache_ttl_seconds entry
            && apply_remote_models manager entry

let invalidate_provider_catalog manager ~request_identity ~client_version
    ~credentials_rejected =
  let implicit_gateway =
    manager.source = Default_catalog && manager.supports_gateway
  in
  manager.entry <-
    {
      M.fetched_at = invalidated_fetched_at;
      etag = None;
      client_version = manager.entry.M.client_version;
      identity =
        (if implicit_gateway && not credentials_rejected then None
         else request_identity);
      models = [];
    };
  manager.provider_model_ids <- [];
  manager.initialized <- true;
  manager.catalog_updates <- None;
  (* persist the invalidation so a restart also misses; only
     an entry for the same identity AND client version is
     rewritten (backend lookup keys preserved) *)
  match request_identity with
  | Some identity -> (
      match load_cache manager.codex_home with
      | Ok (Some entry)
        when entry.M.identity = Some identity
             && entry.M.client_version
                = Some (M.client_version_to_whole client_version) ->
          ignore
            (store_cache manager.codex_home
               {
                 entry with
                 M.fetched_at = invalidated_fetched_at;
                 etag = None;
                 models = [];
               })
      | _ -> ())
  | None -> ()

type refresh_outcome = {
  models : M.model_info list;
  source : [ `Cache | `Remote | `Bundled | `In_memory | `Disabled ];
  etag : string option;
}

let outcome manager source =
  {
    models = snapshot_models manager;
    source;
    etag = manager.entry.M.etag;
  }

(* fetch_and_update_models: a failed fetch keeps the last
   snapshot unless access was explicitly rejected (401/403 or
   credentials-rejected details) against a provider catalog;
   an implicit gateway catalog is optional and falls back to
   bundled unless credentials were rejected. Success carries
   the endpoint-reported identity: a mismatch with the current
   identity discards the result without storing or applying. *)
let fetch_and_update_typed manager ~send ~base_url ~client_version ~headers =
  let request_identity = manager.identity () in
  let identity = Option.value request_identity ~default:"" in
  match
    fetch_models_with_typed ~send ~base_url ~client_version ~headers ~identity
  with
  | Ok resp ->
      if Some resp.identity <> manager.identity () then
        Ok (outcome manager `In_memory)
      else
        let entry =
          {
            M.fetched_at = Unix.gettimeofday ();
            etag = resp.etag;
            client_version =
              Some (M.client_version_to_whole client_version);
            identity = Some resp.identity;
            models = resp.models;
          }
        in
        if manager.cache_enabled then
          ignore (store_cache manager.codex_home entry);
        if apply_remote_models manager entry then begin
          manager.catalog_updates <-
            Some
              {
                refreshed_identity = resp.identity;
                refreshed_models = resp.models;
                refreshed_fetched_at = entry.M.fetched_at;
              };
          Ok (outcome manager `Remote)
        end
        else Ok (outcome manager `In_memory)
  | Error fetch_error ->
      let implicit_gateway =
        manager.source = Default_catalog && manager.supports_gateway
      in
      let is_provider_catalog =
        implicit_gateway || manager.source = Explicit_provider_catalog
      in
      let access_denied =
        match fetch_error.status with Some (401 | 403) -> true | _ -> false
      in
      if
        is_provider_catalog
        && (access_denied || fetch_error.credentials_rejected)
      then begin
        if request_identity <> manager.identity () then
          Error fetch_error.message
        else begin
          invalidate_provider_catalog manager ~request_identity
            ~client_version
            ~credentials_rejected:fetch_error.credentials_rejected;
          if implicit_gateway && not fetch_error.credentials_rejected then
            Ok (outcome manager `Bundled)
          else Error fetch_error.message
        end
      end
      else if implicit_gateway && not fetch_error.credentials_rejected then
        Ok (outcome manager `Bundled)
      else Error fetch_error.message

(* load_catalog (manager.rs): discovery-disabled short-circuits
   before cache or network; Initialize is a no-op once
   initialized under the current identity; when refresh is not
   supported for this provider/auth, Online serves the
   snapshot and the cache-aware modes only try the cache. *)
let fetch_and_update manager ~send ~base_url ~client_version ~headers =
  fetch_and_update_typed manager
    ~send:(fun request ->
      Result.map_error
        (fun message ->
          { status = None; message; credentials_rejected = false })
        (send request))
    ~base_url ~client_version ~headers

type catalog_load_mode = Initialize | Refresh of M.refresh_strategy

let load_catalog_with_typed manager ~send ~mode ~base_url ~client_version
    ~headers =
  if api_key_discovery_disabled manager then Ok (outcome manager `Disabled)
  else if mode = Initialize && catalog_is_initialized manager then
    Ok (outcome manager `In_memory)
  else if not (should_refresh_models manager) then
    match mode with
    | Initialize | Refresh (M.Offline | M.Online_if_uncached) ->
        if try_load_cache manager ~client_version then
          Ok (outcome manager `Cache)
        else Ok (outcome manager `In_memory)
    | Refresh (M.In_memory | M.Online) -> Ok (outcome manager `In_memory)
  else
    match mode with
    | Refresh M.In_memory -> Ok (outcome manager `In_memory)
    | Refresh M.Offline ->
        if try_load_cache manager ~client_version then
          Ok (outcome manager `Cache)
        else Ok (outcome manager `In_memory)
    | Initialize | Refresh M.Online_if_uncached ->
        if try_load_cache manager ~client_version then
          Ok (outcome manager `Cache)
        else
          fetch_and_update_typed manager ~send ~base_url ~client_version
            ~headers
    | Refresh M.Online ->
        fetch_and_update_typed manager ~send ~base_url ~client_version ~headers

let typed_send send request =
  Result.map_error
    (fun message -> { status = None; message; credentials_rejected = false })
    (send request)

let load_catalog_with manager ~send ~mode ~base_url ~client_version ~headers =
  load_catalog_with_typed manager ~send:(typed_send send) ~mode ~base_url
    ~client_version ~headers

let refresh_available_models_with_typed manager ~send ~strategy ~base_url
    ~client_version ~headers =
  load_catalog_with_typed manager ~send ~mode:(Refresh strategy) ~base_url
    ~client_version ~headers

let refresh_available_models_with manager ~send ~strategy ~base_url
    ~client_version ~headers =
  load_catalog_with manager ~send ~mode:(Refresh strategy) ~base_url
    ~client_version ~headers

let refresh_available_models manager ~strategy ~base_url ~client_version
    ~headers =
  refresh_available_models_with manager ~send:T.Sqrequest_transport.send
    ~strategy ~base_url ~client_version ~headers

let initialize_catalog_with manager ~send ~base_url ~client_version ~headers =
  load_catalog_with manager ~send ~mode:Initialize ~base_url ~client_version
    ~headers

let initialize_catalog_with_typed manager ~send ~base_url ~client_version
    ~headers =
  load_catalog_with_typed manager ~send ~mode:Initialize ~base_url
    ~client_version ~headers

(* refresh_ttl (cache.rs FileModelsCache): renew freshness only
   when version, identity and etag all match the stored entry,
   and only once it is past half its TTL. *)
let refresh_cache_ttl ~codex_home ~client_version ~identity ~etag =
  match load_cache codex_home with
  | Ok (Some entry)
    when entry.M.client_version = Some client_version
         && entry.M.identity = Some identity
         && entry.M.etag = Some etag
         && not
              (M.cache_entry_is_fresh ~now:(Unix.gettimeofday ())
                 ~ttl_seconds:(M.default_model_cache_ttl_seconds / 2)
                 entry) ->
      ignore
        (store_cache codex_home
           { entry with M.fetched_at = Unix.gettimeofday () })
  | _ -> ()

(* refresh_if_new_etag: a catalog-etag hint matching the cached
   etag renews the TTL and stops; a model-etag hint matching
   that model's etag stops; anything else triggers an Online
   refresh. Model hints only apply to exact provider rows. *)
(* Returns the etag-hint metric classification for catalog
   hints ("match" / "mismatch" / "no_baseline"), None for
   model hints, mirroring codex.remote_models.etag_hint. *)
let refresh_if_new_etag manager ~send ~hint ~base_url ~client_version
    ~headers =
  let identity =
    match manager.entry.M.identity with
    | Some id when manager.identity () = Some id -> Some id
    | _ -> None
  in
  let online () =
    ignore
      (refresh_available_models_with manager ~send ~strategy:M.Online
         ~base_url ~client_version ~headers)
  in
  match hint with
  | M.Model_etag { slug; etag } ->
      if identity = None || not (List.mem slug manager.provider_model_ids)
      then None
      else
        let cached =
          match
            List.find_opt (fun m -> m.M.slug = slug) manager.entry.M.models
          with
          | Some model -> model.M.model_etag
          | None -> None
        in
        if cached = Some etag then None
        else begin
          online ();
          None
        end
  | M.Catalog_etag etag -> (
      match (identity, manager.entry.M.etag) with
      | Some id, Some cached when cached = etag ->
          refresh_cache_ttl ~codex_home:manager.codex_home
            ~client_version:(M.client_version_to_whole client_version)
            ~identity:id ~etag;
          Some "match"
      | Some _, Some _ ->
          online ();
          Some "mismatch"
      | _ ->
          online ();
          Some "no_baseline")

(* supports_gateway_catalog / is_provider_catalog
   (models_endpoint.rs): gateway catalog only on same origin. *)
let origin_of_url url =
  match Codex_http_client.parse_url url with
  | Some u -> (
      match u.host with
      | Some host ->
          Some
            (Printf.sprintf "%s://%s%s" u.scheme host
               (match u.port with
               | Some p -> Printf.sprintf ":%d" p
               | None -> ""))
      | None -> None)
  | None -> None

let supports_gateway_catalog (info : Codex_provider_info.t) =
  if Codex_provider_info.is_openai info then false
  else
    match info.base_url with
    | None -> false
    | Some base -> (
        match Codex_http_client.validate_endpoint_url base "base_url" with
        | Error _ -> false
        | Ok base_url -> (
            match info.model_catalog_url with
            | Some url -> (
                match
                  Codex_http_client.validate_endpoint_url url
                    "model_catalog_url"
                with
                | Ok _ -> origin_of_url url = origin_of_url base
                | Error _ -> false)
            | None -> base_url.scheme = "https" && base_url.query = None))

let is_provider_catalog info =
  info.Codex_provider_info.model_catalog_url <> None
  || supports_gateway_catalog info

(* catalog_factory.rs: which catalog implementation a provider
   gets. *)
type catalog_kind = Openai_catalog | Bedrock_catalog | Gcp_catalog | Custom_catalog

let catalog_kind_of_provider info =
  if Codex_provider_info.is_amazon_bedrock info then Bedrock_catalog
  else if Codex_provider_info.is_gcp info then Gcp_catalog
  else if Codex_provider_info.is_openai info then Openai_catalog
  else Custom_catalog

(* ---------- model_presets.rs + ModelPreset (openai_models) ---------- *)

(* Legacy notice keys kept for config compatibility. *)
let hide_gpt5_1_migration_prompt_config = "hide_gpt5_1_migration_prompt"

let hide_gpt_5_1_codex_max_migration_prompt_config =
  "hide_gpt-5.1-codex-max_migration_prompt"

type model_preset = {
  preset_id : string;
  preset_model : string;
  preset_display_name : string;
  preset_description : string;
  preset_model_specialty : string option;
  preset_default_reasoning_effort : M.reasoning_effort;
  preset_supported_reasoning_efforts : M.reasoning_effort_preset list;
  (* compatibility only; always false from a catalog model *)
  preset_supports_personality : bool;
  preset_additional_speed_tiers : string list;
  preset_service_tiers : M.model_service_tier list;
  preset_default_service_tier : string option;
  preset_available_access_programs : J.t option;
  mutable preset_is_default : bool;
  preset_upgrade_model : string option;
  preset_show_in_picker : bool;
  preset_availability_nux : M.model_availability_nux option;
  preset_supported_in_api : bool;
  preset_input_modalities : M.input_modality list;
}

let model_preset_of_model_info (info : M.model_info) =
  {
    preset_id = info.slug;
    preset_model = info.slug;
    preset_display_name = info.display_name;
    preset_description = Option.value info.description ~default:"";
    preset_model_specialty = info.model_specialty;
    preset_default_reasoning_effort =
      Option.value info.default_reasoning_level ~default:M.Effort_none;
    preset_supported_reasoning_efforts = info.supported_reasoning_levels;
    preset_supports_personality = false;
    preset_additional_speed_tiers = info.additional_speed_tiers;
    preset_service_tiers = info.service_tiers;
    preset_default_service_tier = info.default_service_tier;
    preset_available_access_programs = info.available_access_programs;
    preset_is_default = false;
    preset_upgrade_model =
      Option.map
        (fun (upgrade : M.model_info_upgrade) -> upgrade.model)
        info.upgrade;
    preset_show_in_picker = info.visibility = M.List;
    preset_availability_nux = info.availability_nux;
    preset_supported_in_api = info.supported_in_api;
    preset_input_modalities = info.input_modalities;
  }

let preset_supports_fast_mode preset =
  List.exists
    (fun (tier : M.model_service_tier) -> tier.id = "priority")
    preset.preset_service_tiers
  || List.exists
       (fun tier -> tier = M.speed_tier_fast)
       preset.preset_additional_speed_tiers

(* ChatGPT mode shows every model; otherwise API-supported only. *)
let filter_presets_by_auth presets ~chatgpt_mode =
  List.filter
    (fun preset -> chatgpt_mode || preset.preset_supported_in_api)
    presets

(* First picker-visible preset wins; else the first preset. *)
let mark_default_by_picker_visibility presets =
  List.iter (fun preset -> preset.preset_is_default <- false) presets;
  match
    List.find_opt (fun preset -> preset.preset_show_in_picker) presets
  with
  | Some preset -> preset.preset_is_default <- true
  | None -> (
      match presets with
      | preset :: _ -> preset.preset_is_default <- true
      | [] -> ())

(* ModelPreset derivation, full upgrade record (protocol
   openai_models.rs ModelUpgrade): id = upgrade model,
   migration_config_key = the preset's own slug, model_link
   and upgrade_copy are None from a catalog model,
   migration_markdown/retirement_at carry over. *)
type model_upgrade = {
  upgrade_id : string;
  upgrade_migration_config_key : string;
  upgrade_model_link : string option;
  upgrade_copy : string option;
  upgrade_migration_markdown : string option;
  upgrade_retirement_at : string option;
}

let model_upgrade_of_model_info (info : M.model_info) =
  Option.map
    (fun (upgrade : M.model_info_upgrade) ->
      {
        upgrade_id = upgrade.model;
        upgrade_migration_config_key = info.slug;
        upgrade_model_link = None;
        upgrade_copy = None;
        upgrade_migration_markdown = Some upgrade.migration_markdown;
        upgrade_retirement_at = upgrade.retirement_at;
      })
    info.upgrade

let model_upgrade_to_json upgrade =
  let opt_str = function Some v -> J.str v | None -> J.null in
  let fields =
    [
      ("id", J.str upgrade.upgrade_id);
      ("migration_config_key", J.str upgrade.upgrade_migration_config_key);
      ("model_link", opt_str upgrade.upgrade_model_link);
      ("upgrade_copy", opt_str upgrade.upgrade_copy);
      ("migration_markdown", opt_str upgrade.upgrade_migration_markdown);
    ]
  in
  J.obj
    (match upgrade.upgrade_retirement_at with
     | Some at -> fields @ [ ("retirement_at", J.str at) ]
     | None -> fields)

(* ModelPreset serde shape: declaration order; model_specialty,
   default_service_tier and available_access_programs skipped
   when None; multi_agent_version never serialized;
   supports_personality/additional_speed_tiers/service_tiers
   always present; upgrade/availability_nux as null. *)
let model_preset_to_json (info : M.model_info) preset =
  let fields =
    [
      ("id", J.str preset.preset_id);
      ("model", J.str preset.preset_model);
      ("display_name", J.str preset.preset_display_name);
      ("description", J.str preset.preset_description);
    ]
  in
  let fields =
    match preset.preset_model_specialty with
    | Some specialty -> fields @ [ ("model_specialty", J.str specialty) ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        ( "default_reasoning_effort",
          J.str (M.reasoning_effort_to_string preset.preset_default_reasoning_effort) );
        ( "supported_reasoning_efforts",
          J.arr
            (List.map
               (fun (level : M.reasoning_effort_preset) ->
                 J.obj
                   [
                     ("effort", J.str (M.reasoning_effort_to_string level.effort));
                     ("description", J.str level.description);
                   ])
               preset.preset_supported_reasoning_efforts) );
        ("supports_personality", J.bool preset.preset_supports_personality);
        ( "additional_speed_tiers",
          J.arr (List.map J.str preset.preset_additional_speed_tiers) );
        ( "service_tiers",
          J.arr
            (List.map
               (fun (tier : M.model_service_tier) ->
                 J.obj
                   [
                     ("id", J.str tier.id);
                     ("name", J.str tier.name);
                     ("description", J.str tier.description);
                   ])
               preset.preset_service_tiers) );
      ]
  in
  let fields =
    match preset.preset_default_service_tier with
    | Some tier -> fields @ [ ("default_service_tier", J.str tier) ]
    | None -> fields
  in
  let fields =
    match preset.preset_available_access_programs with
    | Some programs -> fields @ [ ("available_access_programs", programs) ]
    | None -> fields
  in
  J.obj
    (fields
    @ [
        ("is_default", J.bool preset.preset_is_default);
        ( "upgrade",
          match model_upgrade_of_model_info info with
          | Some upgrade -> model_upgrade_to_json upgrade
          | None -> J.null );
        ("show_in_picker", J.bool preset.preset_show_in_picker);
        ( "availability_nux",
          match preset.preset_availability_nux with
          | Some nux -> J.obj [ ("message", J.str nux.M.message) ]
          | None -> J.null );
        ("supported_in_api", J.bool preset.preset_supported_in_api);
        ( "input_modalities",
          J.arr
            (List.map
               (fun modality -> J.str (M.input_modality_to_string modality))
               preset.preset_input_modalities) );
      ])

(* multi_agent_version rides on the preset in memory only
   (skip_serializing/skip_deserializing upstream). *)
let preset_multi_agent_version (info : M.model_info) = info.multi_agent_version
