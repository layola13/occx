(* Models catalog remote refresh execution, second-pass.
   Replaces the first-pass STUB in codex_models.ml /
   codex_transport.ml (refresh_models_stub).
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

(* ---------- endpoint fetch with etag revalidation ---------- *)

type models_endpoint_response = {
  models : M.model_info list;
  etag : string option;
  identity : string;
  not_modified : bool;
}

let header_get headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = name then Some v else None)
    headers

(* GET {base}/models?client_version={whole}; If-None-Match when a
   cached etag exists; 304 -> not_modified with cached models.
   Auth headers are supplied by the caller (runtime auth). *)
let fetch_models ~base_url ~client_version ~headers ~cached =
  let url = M.models_request_url ~base_url ~client_version in
  let headers =
    match cached with
    | Some entry -> (
        match entry.M.etag with
        | Some etag -> ("if-none-match", etag) :: headers
        | None -> headers)
    | None -> headers
  in
  match
    T.Sqrequest_transport.send
      { T.meth = "GET"; url; headers; body = None }
  with
  | Error msg -> Error msg
  | Ok resp ->
      if resp.T.status = 304 then
        match cached with
        | Some entry ->
            Ok
              {
                models = entry.M.models;
                etag = entry.M.etag;
                identity = Option.value entry.M.identity ~default:"";
                not_modified = true;
              }
        | None -> Error "models endpoint returned 304 without a cache"
      else if resp.T.status >= 200 && resp.T.status < 300 then
        match J.of_string resp.T.body with
        | Error e -> Error e
        | Ok j -> (
            match M.models_response_of_json j with
            | Error e -> Error e
            | Ok models ->
                Ok
                  {
                    models;
                    etag = header_get resp.T.headers "etag";
                    identity = "";
                    not_modified = false;
                  })
      else
        Error
          (Printf.sprintf "models endpoint request failed with status %d"
             resp.T.status)

(* refresh_available_models decision + execution:
   strategy gates fetching; fresh cache short-circuits
   Online_if_uncached; fetch failure falls back to cache, then
   bundled catalog (manager.rs behaviour). *)
type refresh_outcome = {
  models : M.model_info list;
  source : [ `Cache | `Remote | `Bundled ];
  etag : string option;
}

let refresh_available_models ~codex_home ~strategy ~base_url ~client_version
    ~headers ~identity =
  let now = Unix.gettimeofday () in
  let cached =
    match load_cache codex_home with Ok c -> c | Error _ -> None
  in
  let cache_fresh =
    match cached with
    | Some entry ->
        M.cache_entry_is_fresh ~now
          ~ttl_seconds:M.default_model_cache_ttl_seconds entry
        && entry.M.client_version
           = Some (M.client_version_to_whole client_version)
    | None -> false
  in
  if not (M.should_fetch ~strategy ~cache_fresh) then
    match cached with
    | Some entry ->
        Ok { models = entry.M.models; source = `Cache; etag = entry.M.etag }
    | None -> (
        match M.bundled_models () with
        | Ok models -> Ok { models; source = `Bundled; etag = None }
        | Error e -> Error e)
  else
    match fetch_models ~base_url ~client_version ~headers ~cached with
    | Ok resp ->
        let entry =
          {
            M.fetched_at = now;
            etag = resp.etag;
            client_version = Some (M.client_version_to_whole client_version);
            identity = Some identity;
            models = resp.models;
          }
        in
        ignore (store_cache codex_home entry);
        Ok
          {
            models = resp.models;
            source = (if resp.not_modified then `Cache else `Remote);
            etag = resp.etag;
          }
    | Error fetch_error -> (
        match cached with
        | Some entry ->
            Ok
              {
                models = entry.M.models;
                source = `Cache;
                etag = entry.M.etag;
              }
        | None -> (
            match M.bundled_models () with
            | Ok models -> Ok { models; source = `Bundled; etag = None }
            | Error _ -> Error fetch_error))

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
