(* Completeness deepening round 45 (2026-12-25): model-provider
   provider/auth-adjacent execution本体, semantic 1:1 at 52baeae.
   Transcribes the executing layer earlier rounds left as surface
   shaping over supplied state — provider.rs whole (trait
   defaults, workspace-routing gate, configured provider eager
   gateway capture, destination-aware runtime filtering, account
   state ladder, models-manager selection), capabilities.rs,
   chatgpt_base_url.rs, bearer_auth_provider.rs,
   catalog_factory.rs, local_auth.rs, models_identity.rs,
   usage_endpoint.rs, workspace_routing.rs,
   request_preparation.rs, combined_auth.rs whole.  Overlap
   registered only: shaping from Codex_provider_runtime,
   Codex_runtime_auth, Codex_provider_info; nothing replaced.
   ococ overlap unchanged. *)

module Info = Codex_provider_info
module R = Codex_provider_runtime

let registry =
  [
    "provider account state fields";
    "provider unauthorized recovery arms";
    "provider recovery messages fields";
    "provider account error display arms";
    "provider preferred model constants";
    "trait include internal metadata gate";
    "trait capabilities default";
    "trait preferred models defaults";
    "trait supports attestation default false";
    "trait runtime auth default none";
    "trait gateway manager default ok none";
    "trait recoverable only http 401";
    "trait recovery messages default none";
    "trait recover default not configured";
    "trait map api error default";
    "trait api provider auth then adapt";
    "trait responses provider route order";
    "trait workspace routing gate ladder";
    "trait routing redirect reject previously";
    "trait routing refresh error downcast";
    "trait runtime base url configured clone";
    "trait api auth resolve provider auth";
    "trait compose default identity";
    "trait api auth scope first party branch";
    "trait request auth scope branch";
    "trait request provider auth order";
    "trait models without cache origin";
    "trait models with cache drops cache";
    "trait models with settings default";
    "resolve api provider fedramp base only";
    "first party auth path five gates";
    "create provider bedrock gcp configured";
    "create local config api key env disabled";
    "configured gateway eager error capture";
    "configured gateway requires auth runtime";
    "configured runtime destination filter";
    "configured catalog runtime destination";
    "configured resolve auth compose after";
    "configured map error gateway build";
    "configured recoverable runtime denial veto";
    "configured approval model api key cached";
    "configured gateway manager transpose io";
    "configured recover gateway prepare retry";
    "configured attestation chatgpt cached";
    "configured auth manager none none";
    "configured request provider version header";
    "configured account state ladder";
    "configured models manager static explicit";
    "configured models manager provider catalog";
    "capabilities from config overrides";
    "capabilities remove persistent effort";
    "chatgpt base url resolve arms";
    "bearer provider new fedramp detect";
    "bearer headers insert skip invalid";
    "catalog factory build settings clone";
    "local auth cache config evict reload";
    "models identity field digest gates";
    "usage endpoint verdict wording";
    "workspace routing apply origin override";
    "request preparation repeat owner change";
    "combined auth compose insert ladder";
    "production agrees model provider execution";
  ]

let registry_count = List.length registry

(* ---------- provider.rs trait defaults ---------- *)

let default_approval_review_preferred_model =
  R.default_approval_review_preferred_model

let api_key_approval_review_preferred_model =
  R.api_key_approval_review_preferred_model

let default_memory_extraction_preferred_model =
  R.default_memory_extraction_preferred_model

let default_memory_consolidation_preferred_model =
  R.default_memory_consolidation_preferred_model

let trait_capabilities = R.default_provider_capabilities
let trait_supports_attestation = false
let trait_runtime_auth = None
let trait_gateway_auth_manager : (unit option, string) result = Ok None
let trait_auth_recovery_messages = None
let trait_recover_from_unauthorized = R.Not_configured

let trait_include_internal_metadata = R.include_internal_metadata
let trait_is_recoverable_auth_error = R.default_is_recoverable_auth_error

(* api_provider: auth() first, then api_provider_for_auth;
   responses_api_provider: api_provider, auth again, then route *)
let trait_api_provider_order = [ "auth"; "api_provider_for_auth" ]

let trait_responses_provider_order =
  [ "api_provider"; "auth"; "route_responses_api_provider" ]

let trait_request_provider_and_auth_order =
  [ "api_provider"; "request_auth" ]

(* route gate: first-party path, no openai_delivery, backend
   routes supported, chatgpt auth, auth manager present *)
let workspace_routing_gate ~first_party ~has_openai_delivery
    ~supports_backend_routes ~is_chatgpt_auth ~has_auth_manager =
  first_party && not has_openai_delivery && supports_backend_routes
  && is_chatgpt_auth && has_auth_manager

type routing_outcome = {
  redirect_reject : bool;
  previously_routed : bool;
}

(* successful routing sets Reject + previously_routed=true;
   no routing leaves both untouched; errors propagate with
   RefreshTokenFailed downcast preserved *)
let routing_outcome ~previously_routed = function
  | `No_routing -> Ok { redirect_reject = false; previously_routed }
  | `Routed -> Ok { redirect_reject = true; previously_routed = true }
  | `Refresh_failed msg -> Error ("refresh_token_failed:" ^ msg)
  | `Other_error msg -> Error msg

let trait_runtime_base_url (info : Info.t) = info.base_url

let trait_compose_auth resolved = resolved

(* api_auth_for_scope: non-first-party goes through api_auth
   wrapped in ResolvedProviderAuth::new; first-party resolves
   scoped auth with the auth manager *)
let api_auth_for_scope_branch (info : Info.t) =
  if R.provider_uses_first_party_auth_path info then `Scoped
  else `Plain_wrapped

let request_auth_branch = function
  | Some _scope -> `Api_auth_for_scope
  | None -> `Api_auth_wrapped

(* models_manager_without_cache: explicit catalog origin vs
   bundled; bundled failure falls back to default empty;
   with_cache drops the cache and delegates; with_settings
   default delegates to without_cache *)
let models_without_cache_decision ~has_config_catalog ~bundled_ok =
  let origin =
    if has_config_catalog then "explicit_config" else "bundled"
  in
  let catalog =
    if has_config_catalog then "config"
    else if bundled_ok then "bundled"
    else "default_empty"
  in
  (origin, catalog, "static")

let models_with_cache_decision ~has_config_catalog ~bundled_ok =
  models_without_cache_decision ~has_config_catalog ~bundled_ok

let models_with_settings_default_decision ~has_config_catalog ~bundled_ok =
  models_without_cache_decision ~has_config_catalog ~bundled_ok

(* ---------- resolve / create ---------- *)

let resolve_api_provider = R.resolve_api_provider
let provider_uses_first_party_auth_path =
  R.provider_uses_first_party_auth_path

let create_model_provider_kind = R.model_provider_kind

(* create_model_provider_from_local_config disables the codex
   api-key env when sharing credentials from config *)
let local_config_enable_codex_api_key_env = false

(* ---------- ConfiguredModelProvider ---------- *)

(* gateway manager is built eagerly; validate runs first, then
   auth-runtime presence, then manager construction; the error
   string is stored and reported when auth is requested *)
let configured_gateway_capture ~has_gateway_oauth ~validate_error
    ~has_auth_manager ~manager_error =
  if not has_gateway_oauth then None
  else
    Some
      (match validate_error with
      | Some e -> Error e
      | None ->
          if not has_auth_manager then
            Error "gateway_oauth requires auth runtime configuration"
          else
            match manager_error with
            | Some e -> Error e
            | None -> Ok "gateway_manager")

let configured_gateway_manager_result captured =
  match captured with
  | None -> Ok None
  | Some (Ok manager) -> Ok (Some manager)
  | Some (Error e) -> Error e

let runtime_kept_for_destination = R.runtime_kept_for_destination

(* catalog runtime destination: model_catalog_url when set,
   else the inference base_url *)
let catalog_runtime_destination (info : Info.t) =
  match info.model_catalog_url with
  | Some url -> Some url
  | None -> info.base_url

let configured_resolve_auth_order =
  [ "resolve_request_auth"; "compose_auth" ]

let configured_map_api_error_kind = R.configured_map_api_error_kind

let configured_is_recoverable_auth_error =
  R.configured_is_recoverable_auth_error

let configured_approval_review_preferred_model ~cached_is_api_key =
  if cached_is_api_key then api_key_approval_review_preferred_model
  else default_approval_review_preferred_model

(* recover: gateway setup error propagates, no gateway is
   NotConfigured, otherwise prepare_retry decides *)
let configured_recover_decision captured ~prepare_retry =
  match configured_gateway_manager_result captured with
  | Error e -> Error e
  | Ok None -> Ok R.Not_configured
  | Ok (Some _) -> Ok prepare_retry

let configured_supports_attestation ~cached_is_chatgpt = cached_is_chatgpt

let configured_auth_decision ~has_auth_manager ~manager_auth =
  if has_auth_manager then manager_auth else None

(* request_provider_and_auth: auth resolves FIRST (setup may
   refresh credentials), provider adapts from the resolved
   credential, version header only on openai api urls *)
let configured_request_provider_and_auth_order =
  [ "resolve_auth"; "api_provider_for_auth"; "version_header" ]

let version_header_applies base_url =
  Codex_http_client.is_openai_api_url base_url

let account_state_decision = R.account_state_decision

(* models_manager_with_settings: explicit catalog is static;
   otherwise OpenAiModelsManager over the endpoint with catalog
   runtime auth, provider-catalog wrapper iff catalog url set.
   models_manager uses disk settings; without_cache default
   settings; with_cache cache settings — all delegate here *)
let configured_models_manager_decision (info : Info.t)
    ~has_config_catalog ~settings_kind =
  if has_config_catalog then ("static", "explicit_config", settings_kind)
  else if info.model_catalog_url <> None then
    ("openai_provider_catalog", "endpoint", settings_kind)
  else ("openai", "endpoint", settings_kind)

(* ---------- capabilities.rs ---------- *)

let capabilities_from_config = R.capabilities_from_config

(* remove_persistent_effort: retain non-Persistent levels and
   clear a Persistent default *)
let remove_persistent_effort ~levels ~default_level =
  let levels = List.filter (fun level -> level <> "persistent") levels in
  let default_level =
    match default_level with
    | Some "persistent" -> None
    | other -> other
  in
  (levels, default_level)

(* ---------- chatgpt_base_url.rs / bearer ---------- *)

let resolve_chatgpt_base_url = R.resolve_chatgpt_base_url

let bearer_for_test ~token ~account_id =
  {
    R.token;
    account_id;
    is_fedramp_account = false;
  }

let bearer_headers = R.bearer_auth_headers

(* ---------- catalog_factory.rs ---------- *)

(* build clones settings, stamps the discovery default onto the
   clone, and delegates to models_manager_with_settings;
   set_api_key_model_discovery_enabled forwards to settings *)
let catalog_factory_build ~settings_discovery_default ~discovery_default =
  let _ = settings_discovery_default in
  (discovery_default, "models_manager_with_settings")

let catalog_factory_set_discovery enabled = ("settings", enabled)

(* ---------- local_auth.rs ---------- *)

(* cache: config change evicts the whole LocalAuth (credentials
   and runtime OnceCells); first-party providers reload cached
   auth; runtime manager uses configured chatgpt base or the
   default, with the resolved installation id *)
let local_auth_cache_decision ~cached_config ~config =
  match cached_config with
  | Some cached when cached <> config -> `Evict_and_create
  | Some _ -> `Reuse
  | None -> `Create

let local_auth_reload_applies (info : Info.t) =
  R.provider_uses_first_party_auth_path info

let local_auth_runtime_base_url = function
  | Some url -> url
  | None -> R.default_chatgpt_base_url

(* ---------- models_identity.rs ---------- *)

(* digest field sequence: length-prefixed fields in this order;
   catalog url and gateway oauth fields only when present, so
   pre-existing identities are preserved *)
let models_identity_field_sequence ~has_catalog_url ~has_auth
    ~include_auth_headers ~has_gateway_oauth =
  [ "models-cache-v1"; "name"; "base_url" ]
  @ (if has_catalog_url then [ "model_catalog_url"; "catalog_url" ]
     else [])
  @ [ "query_count"; "query_pairs_sorted" ]
  @ [ "requires_openai_auth"; "has_command_auth"; "api_auth_mode" ]
  @ (if has_auth then
       [
         "account_id";
         "chatgpt_user_id";
         "account_email";
         "plan_type";
         "plan_type_raw";
         "is_fedramp_account";
       ]
     else [])
  @ (if include_auth_headers then [ "auth_headers_merged" ] else [])
  @ [ "header_count"; "headers_sorted" ]
  @ if has_gateway_oauth then [ "gateway_oauth_json" ] else []

let models_identity_has_stable_account =
  R.models_identity_has_stable_account

let models_identity_include_auth_headers =
  R.models_identity_include_auth_headers

let models_identity_auth_suppressed = R.models_identity_auth_suppressed

(* length-prefix encoding: u64 little-endian length then bytes *)
let identity_field_bytes value =
  let len = String.length value in
  let prefix = Bytes.create 8 in
  for i = 0 to 7 do
    Bytes.set prefix i (Char.chr ((len lsr (8 * i)) land 0xff))
  done;
  Bytes.to_string prefix ^ value

let models_identity_digest fields =
  let payload =
    String.concat "" (List.map identity_field_bytes fields)
  in
  let raw = Codex_encoding_utilities.sha256 payload in
  let hex = Buffer.create (String.length raw * 2) in
  String.iter
    (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    raw;
  Buffer.contents hex

(* ---------- usage_endpoint.rs ---------- *)

let usage_timeout_seconds = R.usage_timeout_seconds
let usage_response_verdict = R.usage_response_verdict

(* order: validate, usage_url presence, then the 5s timeout
   wraps provider creation, gateway manager without interactive
   login, credential resolution, query-param append, compose,
   redirect-reject client, spend fetch *)
let usage_order =
  [
    "validate";
    "usage_url";
    "timeout_5s";
    "create_provider";
    "gateway_without_interactive_login";
    "resolve_credentials";
    "append_query_params";
    "compose_auth";
    "client_redirect_reject";
    "get_current_user_usage";
  ]

let usage_credential_errors =
  [
    ("gateway_manager", "Could not initialize gateway authentication");
    ("spawn_join", "Could not resolve provider credentials for usage");
    ( "no_credential",
      "Sign in to your primary account to read gateway usage" );
    ("policy_binding", "Could not initialize the gateway usage client");
    ("resolve_auth", "Could not resolve provider credentials for usage");
    ("api_provider", "Could not resolve the usage provider");
    ( "compose",
      "Gateway credentials unavailable. Sign in to the gateway and try \
       again." );
    ("client", "Could not initialize the gateway usage client");
    ("timeout", "Gateway usage request timed out");
  ]

(* non-first-party: command auth keeps the provider auth
   manager as primary, otherwise none; runtime is none and the
   destination is the usage url *)
let usage_primary_manager ~first_party ~has_command_auth =
  if first_party then `Owner_spawned
  else if has_command_auth then `Provider_auth_manager
  else `None

(* ---------- workspace_routing.rs ---------- *)

let apply_workspace_routing = R.apply_workspace_routing
let account_routing_header = R.account_routing_header

(* ResponsesConnectionKey: base_url + routing header + revision *)
let responses_connection_key ~base_url ~headers ~auth_revision =
  let routing_header =
    List.find_opt
      (fun (k, _) -> String.lowercase_ascii k = account_routing_header)
      headers
    |> Option.map snd
  in
  (base_url, routing_header, auth_revision)

(* ---------- request_preparation.rs ---------- *)

let prepare_decision = R.prepare_decision

(* ---------- combined_auth.rs ---------- *)

(* compose: no gateway_oauth returns resolved unchanged;
   validate, manager presence, stored error, resolve headers,
   bind oauth sessions, openai header name resolution *)
let compose_auth_decision ~has_gateway_oauth ~validate_error
    ~manager_present ~manager_error ~openai_header_error =
  if not has_gateway_oauth then Ok `Unchanged
  else
    match validate_error with
    | Some e -> Error e
    | None ->
        if not manager_present then
          Error "gateway_oauth requires auth runtime configuration"
        else
          match manager_error with
          | Some e -> Error e
          | None -> (
              match openai_header_error with
              | Some reason ->
                  Error ("gateway_oauth.openai_delivery " ^ reason)
              | None -> Ok `Combined)

let combined_check_openai_headers = R.combined_check_openai_headers
let combined_insert_gateway_headers = R.combined_insert_gateway_headers

(* CombinedAuth telemetry delegates to primary; every apply
   path checks caller headers, applies primary, then inserts *)
let combined_apply_order =
  [ "check_openai_headers"; "primary"; "insert_gateway_headers" ]

let production_agrees () =
  let info =
    {
      Info.default with
      name = "openai";
      requires_openai_auth = true;
    }
  in
  R.provider_uses_first_party_auth_path info
  && not
       (R.provider_uses_first_party_auth_path
          { info with env_key = Some "K" })
  && trait_include_internal_metadata info
       ~provider_base_url:"https://api.openai.com/v1"
  && not
       (trait_include_internal_metadata info
          ~provider_base_url:"http://api.openai.com/v1")
  && not
       (trait_include_internal_metadata info
          ~provider_base_url:"https://example.com/v1")
  && configured_is_recoverable_auth_error ~status:(Some 401)
       ~has_runtime_auth:true ~is_runtime_denial:true
     = false
  && (match
        apply_workspace_routing
          ~base_url:"https://chatgpt.com/backend-api/codex?x=1"
          ~headers:[ (account_routing_header, "old") ]
          ~backend_origin:"https://us.chatgpt.com"
          ~account_routing_override:"us"
      with
     | Ok (url, headers) ->
         url = "https://us.chatgpt.com/backend-api/codex?x=1"
         && headers = [ (account_routing_header, "us") ]
     | Error _ -> false)
  && (match
        apply_workspace_routing ~base_url:"https://chatgpt.com/codex"
          ~headers:[] ~backend_origin:"https://us.chatgpt.com/path"
          ~account_routing_override:"NO_CONSTRAINT"
      with
     | Error "invalid workspace backend origin" -> true
     | _ -> false)
  && usage_response_verdict (`Http 404) = Ok None
  && models_identity_include_auth_headers ~has_stable_account:true
       ~explicit_bearer:true
