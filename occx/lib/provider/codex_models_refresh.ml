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

type model_origin = Bundled_origin | Provider_origin | Unknown_origin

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

let store_cache codex_home entry =
  try
    if not (Sys.file_exists codex_home) then Unix.mkdir codex_home 0o700;
    let path = M.cache_path codex_home in
    let tmp = path ^ ".tmp" in
    let oc = open_out_bin tmp in
    output_string oc (J.to_string_pretty (M.cache_entry_to_json entry));
    output_string oc "\n";
    close_out oc;
    Unix.rename tmp path;
    Ok ()
  with Sys_error e -> Error e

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

type fetch_error = { status : int option; message : string }

let header_get headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

let fetch_models_with ~send ~base_url ~client_version ~headers ~identity =
  let url = M.models_request_url ~base_url ~client_version in
  match send { T.meth = "GET"; url; headers; body = None } with
  | Error msg -> Error { status = None; message = msg }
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
              }
        | Ok j -> (
            match M.models_response_of_json j with
            | Error e -> Error { status = Some resp.T.status; message = e }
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
          }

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

type manager = {
  codex_home : string;
  source : catalog_source;
  supports_gateway : bool;
  remote_only_auth : bool;
  identity : unit -> string option;
  mutable entry : M.models_cache_entry;
  mutable initialized : bool;
  mutable provider_model_ids : string list;
}

let create_manager ~codex_home ~source ~supports_gateway ~remote_only_auth
    ~identity =
  {
    codex_home;
    source;
    supports_gateway;
    remote_only_auth;
    identity;
    entry =
      {
        M.fetched_at = 0.0;
        etag = None;
        client_version = None;
        identity = None;
        models = [];
      };
    initialized = false;
    provider_model_ids = [];
  }

let fallback_models manager =
  match manager.source with
  | Default_catalog -> (
      match M.bundled_models () with Ok models -> models | Error _ -> [])
  | Explicit_provider_catalog -> []

(* models_for_entry: the snapshot is only served under its own
   identity; otherwise the bundled fallback (or empty for an
   explicit provider catalog). *)
let snapshot_models manager =
  match (manager.entry.M.identity, manager.identity ()) with
  | Some id, Some current when id = current -> manager.entry.M.models
  | _ -> fallback_models manager

let apply_remote_models manager entry =
  if entry.M.identity <> manager.identity () then false
  else begin
    let remote_only =
      List.exists (fun m -> m.M.visibility = M.List) entry.M.models
      && manager.remote_only_auth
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
    true
  end

(* try_load_cache: fresh + version + identity, or nothing. An
   invalidated snapshot for this identity blocks stale cache
   resurrection. *)
let try_load_cache manager ~client_version =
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

let invalidate_provider_catalog manager ~request_identity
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
  (* persist the invalidation so a restart also misses *)
  match request_identity with
  | Some identity -> (
      match load_cache manager.codex_home with
      | Ok (Some entry)
        when entry.M.identity = Some identity ->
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
  source : [ `Cache | `Remote | `Bundled | `In_memory ];
  etag : string option;
}

let outcome manager source =
  {
    models = snapshot_models manager;
    source;
    etag = manager.entry.M.etag;
  }

let fetch_and_update manager ~send ~base_url ~client_version ~headers =
  let request_identity = manager.identity () in
  let identity = Option.value request_identity ~default:"" in
  match
    fetch_models_with ~send ~base_url ~client_version ~headers ~identity
  with
  | Ok resp ->
      if request_identity <> manager.identity () then
        Ok (outcome manager `In_memory)
      else
        let entry =
          {
            M.fetched_at = Unix.gettimeofday ();
            etag = resp.etag;
            client_version =
              Some (M.client_version_to_whole client_version);
            identity = request_identity;
            models = resp.models;
          }
        in
        (match request_identity with
        | Some _ -> ignore (store_cache manager.codex_home entry)
        | None -> ());
        if apply_remote_models manager entry then
          Ok (outcome manager `Remote)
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
      if is_provider_catalog && access_denied then begin
        if request_identity = manager.identity () then
          invalidate_provider_catalog manager ~request_identity
            ~credentials_rejected:false;
        if implicit_gateway then Ok (outcome manager `Bundled)
        else Error fetch_error.message
      end
      else if implicit_gateway then Ok (outcome manager `Bundled)
      else Error fetch_error.message

(* refresh_available_models (manager.rs load_catalog). *)
let refresh_available_models_with manager ~send ~strategy ~base_url
    ~client_version ~headers =
  match strategy with
  | M.In_memory -> Ok (outcome manager `In_memory)
  | M.Offline ->
      if try_load_cache manager ~client_version then
        Ok (outcome manager `Cache)
      else Ok (outcome manager `In_memory)
  | M.Online_if_uncached ->
      if try_load_cache manager ~client_version then
        Ok (outcome manager `Cache)
      else fetch_and_update manager ~send ~base_url ~client_version ~headers
  | M.Online ->
      fetch_and_update manager ~send ~base_url ~client_version ~headers

let refresh_available_models manager ~strategy ~base_url ~client_version
    ~headers =
  refresh_available_models_with manager ~send:T.Sqrequest_transport.send
    ~strategy ~base_url ~client_version ~headers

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
      then ()
      else
        let cached =
          match
            List.find_opt (fun m -> m.M.slug = slug) manager.entry.M.models
          with
          | Some model -> model.M.model_etag
          | None -> None
        in
        if cached = Some etag then () else online ()
  | M.Catalog_etag etag -> (
      match (identity, manager.entry.M.etag) with
      | Some id, Some cached when cached = etag ->
          refresh_cache_ttl ~codex_home:manager.codex_home
            ~client_version:(M.client_version_to_whole client_version)
            ~identity:id ~etag
      | _ -> online ())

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
