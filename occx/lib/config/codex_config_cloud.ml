(* Cloud-delivered config: bundle model, fragments, config server,
   cache/service constants (OCCX-023 requirements/cloud layer).

   Upstream correspondence (baseline 52baeae):
   - CloudConfigBundle / CloudConfigTomlBundle /
     CloudRequirementsTomlBundle / CloudRequirementsFragment /
     CloudConfigBundleLayers::from_bundle, rbac-fast-mode fragment
     rewrite, CloudConfigBundleLoadError(+Code), loader/snapshot/policy
     shapes: config/src/cloud_config_bundle.rs
   - CloudConfigFragment / CloudConfigFragmentSource /
     CloudConfigLayerError / cloud_config_layers_from_fragments
     (highest-priority-first in, stack order out):
     config/src/cloud_config_layers.rs
   - ConfigServer / ConfigServerOAuth / OAuthDiscoveryOverrides /
     ConfigServerResolution / validated_base_url:
     config/src/config_server.rs (wording verbatim)
   - cloud-config crate: backend.rs (configured_discovery_url,
     account_check_base_url, fedramp base), bundle_loader.rs (sign-in
     messages, login failure wording), cache.rs (filename/version/TTL),
     chatgpt.rs (plan eligibility, auth recovery wording),
     config_source.rs (BundleSource trait shape), discovery.rs
     (timeout), metrics.rs (metric names), service.rs
     (timeout/attempts/refresh constants, load-failed wording),
     validation.rs (validate_bundle error wording).

   Reuse note: no ococ equivalent (ococ has no managed/cloud config);
   transport itself is sqrequest/provider-track territory, so fetch,
   OAuth login and HMAC cache signing are STUB-registered below with
   their upstream files; the domain model, ordering, validation and
   constants are transcribed. *)

module T = Codex_toml
module R = Codex_config_requirements

(* ---------- fragments & bundle ---------- *)

type cloud_config_fragment = { id : string; name : string; contents : string }

type cloud_requirements_fragment = {
  id : string;
  name : string;
  contents : string;
}

type cloud_config_bundle = {
  config_enterprise_managed : cloud_config_fragment list;
  requirements_enterprise_managed : cloud_requirements_fragment list;
}

let empty_bundle =
  { config_enterprise_managed = []; requirements_enterprise_managed = [] }

let bundle_is_empty b =
  b.config_enterprise_managed = [] && b.requirements_enterprise_managed = []

let fragment_source_to_string (f : cloud_config_fragment) =
  Printf.sprintf "%s (%s)" f.name f.id

type cloud_config_layer_error =
  | Fragment_parse of { fragment : string; message : string }
  | Fragment_invalid of { fragment : string; message : string }

let cloud_config_layer_error_to_string = function
  | Fragment_parse { fragment; message } ->
      Printf.sprintf "failed to parse cloud config fragment %s: %s" fragment
        message
  | Fragment_invalid { fragment; message } ->
      Printf.sprintf "invalid cloud config fragment %s: %s" fragment message

(* Fragments arrive highest-priority first; layers fold lowest first. *)
let cloud_config_layers_from_fragments fragments =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (fragment : cloud_config_fragment) :: rest -> (
        match T.parse fragment.contents with
        | Error e ->
            Error
              (Fragment_parse
                 {
                   fragment = fragment_source_to_string fragment;
                   message = e.message;
                 })
        | Ok value ->
            go
              ( ( Codex_config_layer.Enterprise_managed
                    { id = fragment.id; name = fragment.name },
                  value )
              :: acc )
              rest)
  in
  match go [] fragments with
  | Ok layers -> Ok (List.rev layers)
  | Error e -> Error e

(* requirements fragments -> requirements layer entries, merge order;
   rbac-fast-mode legacy rewrite preserved verbatim. *)
let requirements_fragments_to_layers fragments =
  List.rev fragments
  |> List.map (fun (fragment : cloud_requirements_fragment) ->
         let contents =
           if fragment.id = "rbac-fast-mode" then
             match T.parse fragment.contents with
             | Ok (T.Table entries as doc) -> (
                 match T.get "features" doc with
                 | Some (T.Table features)
                   when List.assoc_opt "fast_mode" features
                        = Some (T.Boolean false) ->
                     let features =
                       ("ultrafast_mode", T.Boolean false)
                       :: List.filter
                            (fun (k, _) -> k <> "ultrafast_mode")
                            features
                     in
                     T.to_string
                       (T.Table
                          (("features", T.Table features)
                          :: List.filter (fun (k, _) -> k <> "features")
                               entries))
                 | _ -> fragment.contents)
             | _ -> fragment.contents
           else fragment.contents
         in
         {
           R.source =
             R.Enterprise_managed { id = fragment.id; name = fragment.name };
           contents;
           base_dir = None;
         })

type cloud_config_bundle_layers = {
  enterprise_managed_config :
    (Codex_config_layer.config_layer_source * T.value) list;
  enterprise_managed_requirements : R.requirements_layer_entry list;
}

let bundle_layers_from_bundle bundle =
  match cloud_config_layers_from_fragments bundle.config_enterprise_managed with
  | Error e -> Error e
  | Ok config ->
      Ok
        {
          enterprise_managed_config = config;
          enterprise_managed_requirements =
            requirements_fragments_to_layers
              bundle.requirements_enterprise_managed;
        }

(* ---------- load error ---------- *)

type cloud_config_bundle_load_error_code =
  | Auth
  | Timeout
  | Request_failed
  | Invalid_bundle
  | Internal

type cloud_config_bundle_load_error = {
  code : cloud_config_bundle_load_error_code;
  message : string;
  status_code : int option;
  login_required : bool;
}

let load_error code status_code message =
  { code; message; status_code; login_required = false }

let login_required_error message =
  { code = Auth; message; status_code = None; login_required = true }

let requires_login e =
  e.login_required || (e.code = Auth && e.status_code = Some 401)

(* validation.rs *)
let validate_bundle bundle =
  match bundle_layers_from_bundle bundle with
  | Error _ ->
      Error
        (load_error Invalid_bundle None
           "invalid cloud config bundle: invalid TOML")
  | Ok layers -> (
      match
        R.compose_requirements ~hostname:None
          layers.enterprise_managed_requirements
      with
      | Error e ->
          (* composition errors surface as InvalidBundle upstream *)
          Error
            (load_error Invalid_bundle None
               (Printf.sprintf "invalid cloud config bundle: %s"
                  (match e with
                  | R.Parse_error { layer_source; _ } ->
                      Printf.sprintf "invalid requirements in %s"
                        (R.requirement_source_to_string layer_source)
                  | R.Conflict_error
                      { existing_source; incoming_source; _ } ->
                      Printf.sprintf
                        "conflicting requirements from %s and %s"
                        (R.requirement_source_to_string existing_source)
                        (R.requirement_source_to_string incoming_source)
                  | R.Composed_parse_error _ -> "invalid requirements")))
      | Ok None -> Ok ()
      | Ok (Some req) -> (
          match T.get "model_providers" req.raw with
          | Some (T.Table providers) -> (
              match
                Codex_config_model_provider.validate_model_providers providers
              with
              | Ok () -> Ok ()
              | Error _ ->
                  Error
                    (load_error Invalid_bundle None
                       "invalid cloud config bundle: invalid model \
                        provider configuration"))
          | _ -> Ok ()))

(* ---------- config server (config_server.rs) ---------- *)

type oauth_discovery_overrides = {
  client_id : string option;
  scopes : string list option; (* None discover, Some [] opt out *)
  resource : string option;
  redirect_port : int option;
  device_authorization_url : string option;
}

type config_server_oauth =
  | Explicit of Codex_config_model_provider.oauth_session_config
  | Discover of oauth_discovery_overrides

let config_server_oauth_expecting =
  "OAuth settings with both authorization_url and token_url (and \
   client_id), or neither endpoint for discovery"

type config_server = {
  base_url : string;
  oauth : config_server_oauth option;
}

type config_server_resolution = {
  configured : config_server;
  resolved : config_server;
  system_proxy_fallback : bool;
}

let explicit_oauth server =
  match server.oauth with Some (Explicit oauth) -> Some oauth | _ -> None

let is_https_url value =
  let prefix = "https://" in
  String.length value > String.length prefix
  && String.sub value 0 (String.length prefix) = prefix
  &&
  let authority =
    let rest =
      String.sub value (String.length prefix)
        (String.length value - String.length prefix)
    in
    match String.index_opt rest '/' with
    | Some i -> String.sub rest 0 i
    | None -> rest
  in
  authority <> "" && (not (String.contains authority '@'))
  && not (String.contains value '#')

let validated_base_url server =
  if not (is_https_url server.base_url) then
    Error "config_server URLs must use HTTPS without userinfo or fragments"
  else if String.contains server.base_url '?' then
    Error "config_server.base_url must not contain a query"
  else
    let oauth_check =
      match server.oauth with
      | None -> Ok ()
      | Some (Explicit oauth) ->
          if
            (not (is_https_url oauth.authorization_url))
            || not (is_https_url oauth.token_url)
            || (match oauth.device_authorization_url with
              | Some url -> not (is_https_url url)
              | None -> false)
          then
            Error
              "config_server URLs must use HTTPS without userinfo or \
               fragments"
          else if
            String.trim oauth.client_id = ""
            || oauth.redirect_port = Some 0
          then
            Error
              "config_server OAuth requires a client ID and a nonzero \
               redirect port when specified"
          else Ok ()
      | Some (Discover overrides) ->
          if
            (match overrides.device_authorization_url with
            | Some url -> not (is_https_url url)
            | None -> false)
          then
            Error
              "config_server URLs must use HTTPS without userinfo or \
               fragments"
          else if
            (match overrides.client_id with
            | Some id -> String.trim id = ""
            | None -> false)
            || overrides.redirect_port = Some 0
          then
            Error
              "config_server OAuth requires a client ID and a nonzero \
               redirect port when specified"
          else Ok ()
    in
    match oauth_check with
    | Ok () -> Ok server.base_url
    | Error e -> Error e

(* ---------- cloud-config crate constants & wording ---------- *)

let cloud_config_bundle_cache_version = 1
let cloud_config_bundle_cache_filename = "cloud-config-bundle-cache.json"
let cloud_config_bundle_cache_ttl_secs = 60 * 60
let cloud_config_bundle_timeout_secs = 20
let cloud_config_bundle_max_attempts = 5
let cloud_config_bundle_cache_refresh_interval_secs = 15 * 60
let cloud_config_bundle_timeout_retry_interval_secs = 5
let discovery_timeout_secs = 5

let cloud_config_bundle_load_failed_message =
  "Failed to load cloud config bundle (workspace-managed policies)."

let cloud_config_bundle_auth_recovery_failed_message =
  "Your authentication session could not be refreshed automatically. \
   Please log out and sign in again."

let config_server_login_failure =
  "Config server sign-in failed. Check config_server.oauth and the \
   credential store."

let config_server_sign_in_message url =
  Printf.sprintf "To sign in to the config server, open %s" url

let config_server_device_code_message ~verification_uri ~user_code =
  Printf.sprintf "%s and enter code %s."
    (config_server_sign_in_message verification_uri)
    user_code

let metric_fetch_attempt = "codex.cloud_config_bundle.fetch_attempt"
let metric_fetch_final = "codex.cloud_config_bundle.fetch_final"
let metric_load = "codex.cloud_config_bundle.load"

(* backend.rs *)
let policy_base_url configured ~fedramp =
  match configured with
  | Some url -> url
  | None ->
      if fedramp then "https://gov.chatgpt.com/backend-api/"
      else "https://chatgpt.com/backend-api/"

(* chatgpt.rs plan eligibility (PlanType classes) *)
let plan_requires_managed_config plan =
  List.mem plan
    [
      (* is_business_like *) "business"; "ent26"; "hc_consumption"; "law";
      "finserv"; "enterprise_cbp_automation"; "enterprise_cbp_usage_based";
      (* is_education_like *) "edu"; "edu_plus"; "edu_pro";
      "enterprise"; "sci"; "sci_plus";
    ]

type config_server_login_method = Browser | Device_code

(* STUB: bundle fetch/refresh service, OAuth login flows, discovery
   HTTP, and HMAC-signed disk cache (cloud-config/src/{service,
   bundle_loader,config_server,discovery,cache,chatgpt,backend}.rs)
   need the provider transport + auth tracks; constants, wording,
   ordering and validation above are the config-track surface. *)
let transport_stub_reason =
  "STUB: cloud bundle transport/login/cache-signing in \
   cloud-config/src/service.rs et al.; awaiting provider+auth wiring"
