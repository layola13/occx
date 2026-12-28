(* Completeness deepening round 30 (2026-12-25): model-provider
   configured-provider execution本体, semantic 1:1 at 52baeae.
   Transcribes provider.rs whole (ModelProvider trait defaults,
   ConfiguredModelProvider construction with eager gateway
   manager + destination-filtered runtime auth for inference
   and catalog separately, account_state, approval/attestation
   predicates, recover_from_unauthorized, request_provider_and_auth
   version header, models_manager{,_with_settings,_without_cache,
   _with_cache} selection, create_model_provider dispatch,
   resolve_api_provider, provider_uses_first_party_auth_path),
   request_setup.rs whole (resolve_request_auth runtime/bearer/
   scoped ladders, request_auth_owner, ResolvedProviderRequest
   redirect/transport shaping, resolve_request with preparation
   owner check + workspace routing + gateway redirect policy),
   local_auth.rs whole (config-keyed credential/runtime cache),
   usage_endpoint.rs whole (5s timeout, first-party vs command
   ladders, query-param splice, compose, reject redirects,
   404 -> None, verbatim error collapsing), lib.rs re-export
   surface.  Bedrock/GCP providers and the models endpoint keep
   their owner modules; dispatch and manager selection execute
   here over host records.  Overlap registered only: auth
   composition from the round-30 auth module, catalog refresh
   from Codex_models_refresh/Codex_gateway_discovery, usage
   decode from the round-29 endpoint module; nothing replaced. *)

module Info = Codex_provider_info
module M = Codex_auth_modes
module H = Codex_http_client
module RA = Codex_runtime_auth
module E = Codex_provider_auth_request_execution_semantics

let registry_count = 52
let codex_provider_configured_provider_execution_registry_count =
  registry_count

(* ---------- provider.rs constants / account types ---------- *)

let default_approval_review_preferred_model = "codex-auto-review"
let api_key_approval_review_preferred_model = "gpt-5.6-luna"
let fedramp_api_base_url = "https://gov.api.openai.com/v1"
let default_memory_extraction_preferred_model = "gpt-6-luna"
let default_memory_consolidation_preferred_model = "gpt-6.1-terra"

type provider_account =
  | Account_api_key
  | Account_chatgpt of { email : string option; plan_type : string }

type provider_account_state = {
  account : provider_account option;
  requires_openai_auth : bool;
}

type provider_account_error =
  | Missing_chatgpt_account_details
  | Unsupported_bedrock_api_key_auth

let provider_account_error_to_string = function
  | Missing_chatgpt_account_details ->
      "plan type is required for chatgpt authentication"
  | Unsupported_bedrock_api_key_auth -> E.bedrock_unsupported_message

type provider_auth_recovery_messages = { started : string; succeeded : string }

(* provider_uses_first_party_auth_path: command auth excluded. *)
let provider_uses_first_party_auth_path (info : Info.t) =
  info.requires_openai_auth && info.env_key = None
  && info.experimental_bearer_token = None && info.auth = None
  && info.auth = None && info.aws = None

(* resolve_api_provider *)
let resolve_api_provider (info : Info.t) auth =
  match E.uses_fedramp_api_key auth info with
  | Error e -> Error e
  | Ok fedramp ->
      let provider =
        Info.to_api_provider info
          ~auth_mode:(Option.map M.codex_auth_mode auth)
      in
      if info.base_url = None && fedramp then
        Ok { provider with Codex_retry.base_url = fedramp_api_base_url }
      else Ok provider

(* ---------- capabilities (capabilities.rs from_config) ---------- *)

type provider_capabilities = {
  reasoning_summaries : bool;
  image_generation : bool;
  web_search : bool;
  external_web_access : bool;
  remote_compaction : Info.remote_compaction_support;
}

let default_provider_capabilities =
  {
    reasoning_summaries = true;
    image_generation = true;
    web_search = true;
    external_web_access = true;
    remote_compaction = Info.Unsupported;
  }

let capabilities_from_config (info : Info.t) =
  let defaults =
    {
      default_provider_capabilities with
      remote_compaction =
        (if
           Info.is_openai info
           || Codex_provider_runtime.is_azure_responses_provider
                ~name:info.name ~base_url:info.base_url
         then Info.V2
         else Info.Unsupported);
    }
  in
  let overrides =
    Option.value info.capabilities ~default:Info.default_capabilities
  in
  {
    defaults with
    external_web_access =
      Option.value overrides.external_web_access
        ~default:defaults.external_web_access;
    remote_compaction =
      Option.value overrides.remote_compaction
        ~default:defaults.remote_compaction;
  }

(* include_internal_metadata trait default *)
let include_internal_metadata (info : Info.t) base_url =
  info.include_internal_metadata
  ||
  match H.parse_url base_url with
  | Some url ->
      url.H.scheme = "https"
      &&
      (match url.H.host with
      | Some host -> host = "api.openai.com" || H.is_allowed_chatgpt_host host
      | None -> false)
  | None -> false

(* ---------- ModelProvider record (trait vtable) ---------- *)

type models_manager_kind =
  | Static_manager of { origin : string; catalog : string }
  | Endpoint_manager of {
      provider_catalog : bool;
      settings : string;
      catalog_runtime_auth : bool;
    }

type model_provider = {
  info : Info.t;
  kind : string;
  auth_manager : E.auth_manager option;
  runtime_auth : (E.runtime_selection * E.runtime_auth_mode) option;
  catalog_runtime_auth : (E.runtime_selection * E.runtime_auth_mode) option;
  gateway_manager : (E.gateway_auth_manager, string) result option;
  capabilities : provider_capabilities;
  approval_review_preferred_model : unit -> string;
  supports_attestation : unit -> bool;
  auth : unit -> M.codex_auth option;
  account_state : unit -> (provider_account_state, provider_account_error) result;
  is_recoverable_auth_error : int option -> string option -> string option -> bool;
  auth_recovery_messages : provider_auth_recovery_messages option;
  recover_from_unauthorized :
    unit -> (E.provider_unauthorized_recovery, string) result;
  map_api_error : string -> string;
  compose_auth :
    E.resolved_provider_auth -> (E.resolved_provider_auth, string) result;
  resolve_auth :
    E.provider_auth_scope option ->
    (E.resolved_provider_auth, string) result;
  models_manager_with_settings : string option -> string -> models_manager_kind;
  workspace_routing :
    M.codex_auth ->
    provider_base_url:string ->
    chatgpt_base_url:string ->
    previously_routed:bool ->
    session:string option ->
    (E.workspace_routing option, string) result;
}

let provider_info provider = provider.info
let provider_capabilities provider = provider.capabilities
let provider_auth_manager provider = provider.auth_manager
let provider_runtime_auth provider = provider.runtime_auth

let provider_gateway_auth_manager provider =
  match provider.gateway_manager with
  | None -> Ok None
  | Some (Ok manager) -> Ok (Some manager)
  | Some (Error e) -> Error e

let provider_memory_extraction_preferred_model _provider =
  default_memory_extraction_preferred_model

let provider_memory_consolidation_preferred_model _provider =
  default_memory_consolidation_preferred_model

let provider_api_provider provider =
  resolve_api_provider provider.info (provider.auth ())

let provider_api_provider_for_auth provider auth =
  resolve_api_provider provider.info auth

let provider_runtime_base_url provider = Ok provider.info.base_url

let provider_api_auth provider =
  match provider.resolve_auth None with
  | Ok resolved -> Ok resolved.E.auth
  | Error e -> Error e

let provider_api_auth_for_scope provider scope =
  provider.resolve_auth (Some scope)

let provider_request_auth provider scope = provider.resolve_auth scope

(* request_provider_and_auth: auth first, then provider from the
   resolved credential, version header on OpenAI API URLs. *)
let provider_request_provider_and_auth provider scope ~version =
  match provider.resolve_auth scope with
  | Error e -> Error e
  | Ok resolved -> (
      match provider_api_provider_for_auth provider resolved.E.credential with
      | Error e -> Error e
      | Ok api_provider ->
          let headers =
            if H.is_openai_api_url api_provider.Codex_retry.base_url then
              E.headers_insert api_provider.Codex_retry.headers "version"
                version
            else api_provider.Codex_retry.headers
          in
          Ok ({ api_provider with Codex_retry.headers }, resolved))

(* route_responses_api_provider trait default *)
let provider_route_responses_api_provider provider api_provider auth context =
  let open Codex_retry in
  let gate =
    provider_uses_first_party_auth_path provider.info
    && (match provider.info.gateway_oauth with
       | None -> true
       | Some config -> Info.gateway_config_openai_delivery config = None)
    && Info.supports_codex_backend_routes provider.info
  in
  if not gate then
    Ok
      {
        E.responses_base_url = api_provider.base_url;
        responses_headers = api_provider.headers;
        responses_redirect_policy = E.Default_redirect;
      }
  else
    match (auth, provider.auth_manager) with
    | Some auth, Some _manager when E.auth_is_chatgpt auth ->
        Mutex.lock context.E.routing_mutex;
        let previously = !(context.E.routing_previously_routed) in
        let result =
          provider.workspace_routing auth
            ~provider_base_url:api_provider.base_url
            ~chatgpt_base_url:context.E.routing_chatgpt_base_url
            ~previously_routed:previously
            ~session:context.E.routing_session
        in
        let finish result =
          Mutex.unlock context.E.routing_mutex;
          result
        in
        (match result with
        | Error e -> finish (Error e)
        | Ok None ->
            finish
              (Ok
                 {
                   E.responses_base_url = api_provider.base_url;
                   responses_headers = api_provider.headers;
                   responses_redirect_policy = E.Default_redirect;
                 })
        | Ok (Some routing) -> (
            (* AuthManager::workspace_routing post-discovery
               validation: routing for another workspace fails
               closed instead of rerouting credentials. *)
            if M.codex_auth_account_id auth <> Some routing.E.chatgpt_account_id
            then
              finish
                (Error "account changed during workspace routing discovery")
            else
              (match
                 E.apply_workspace_routing ~base_url:api_provider.base_url
                   ~headers:api_provider.headers routing
               with
            | Error e -> finish (Error e)
            | Ok (base_url, headers) ->
                context.E.routing_previously_routed := true;
                finish
                  (Ok
                     {
                       E.responses_base_url = base_url;
                       responses_headers = headers;
                       responses_redirect_policy = E.Reject_redirect;
                     }))))
    | _ ->
        Ok
          {
            E.responses_base_url = api_provider.base_url;
            responses_headers = api_provider.headers;
            responses_redirect_policy = E.Default_redirect;
          }

let provider_responses_api_provider provider context =
  match provider_api_provider provider with
  | Error e -> Error e
  | Ok api_provider ->
      provider_route_responses_api_provider provider api_provider
        (provider.auth ()) context

let provider_models_manager provider codex_home config_catalog =
  provider.models_manager_with_settings config_catalog
    ("disk:" ^ codex_home)

let provider_models_manager_without_cache provider config_catalog =
  provider.models_manager_with_settings config_catalog "default"

let provider_models_manager_with_cache provider config_catalog cache_id =
  provider.models_manager_with_settings config_catalog ("cache:" ^ cache_id)

(* Trait-default models manager (static/bundled). *)
let default_models_manager auth_manager_present config_catalog ~bundled =
  ignore auth_manager_present;
  match config_catalog with
  | Some catalog ->
      Static_manager { origin = "ExplicitConfig"; catalog }
  | None ->
      Static_manager
        { origin = "Bundled"; catalog = Option.value bundled ~default:"" }

(* ---------- ConfiguredModelProvider::new ---------- *)

(* runtime_for_destination: Supported keeps runtime, Other
   drops it, Unsupported drops it only for a valid configured
   gateway origin (https, port 443, dotted host labels). *)
let runtime_for_destination runtime gateway_ok destination =
  match runtime with
  | None -> None
  | Some _ as runtime -> (
      match destination with
      | None -> runtime
      | Some destination -> (
          match H.classify_openai_api_url destination with
          | H.Supported -> runtime
          | H.Other -> None
          | H.Unsupported ->
              let gateway_origin =
                gateway_ok
                &&
                match H.validate_https_endpoint_url destination
                        "model provider destination"
                with
                | Ok url ->
                    Option.value url.H.port ~default:443 = 443
                    &&
                    (match url.H.host with
                    | Some host ->
                        List.for_all
                          (fun label -> label <> "")
                          (String.split_on_char '.' host)
                    | None -> false)
                | Error _ -> false
              in
              if gateway_origin then None else runtime))

let configured_account_state (info : Info.t) manager =
  if not info.requires_openai_auth then
    Ok { account = None; requires_openai_auth = false }
  else
    let auth =
      match manager with
      | None -> None
      | Some manager -> (
          match manager.E.auth_cached () with
          | None -> None
          | Some auth ->
              if manager.E.refresh_failure_for_auth auth then None
              else
                (match auth with
                | M.Headers_auth _ -> None
                | _ -> Some auth))
    in
    match auth with
    | None -> Ok { account = None; requires_openai_auth = true }
    | Some (M.Api_key_auth _) ->
        Ok { account = Some Account_api_key; requires_openai_auth = true }
    | Some (M.Bedrock_api_key_auth _ | M.Bedrock_access_keys_auth _) ->
        Error Unsupported_bedrock_api_key_auth
    | Some auth -> (
        match E.auth_account_plan_type auth with
        | Some plan_type ->
            Ok
              {
                account =
                  Some
                    (Account_chatgpt
                       { email = E.auth_account_email auth; plan_type });
                requires_openai_auth = true;
              }
        | None -> Error Missing_chatgpt_account_details)

let is_runtime_auth_denial status body auth_error_code =
  (* protocol is_runtime_auth_denial: 401/403 with a terminal
     runtime-auth denial code, from the identity error code or
     the structured /error/code body field only; a substring
     elsewhere in the body is not terminal. *)
  (status = 401 || status = 403)
  &&
  let is_terminal = function
    | Some
        ( "runtime_assertion_invalid" | "runtime_instance_paused"
        | "runtime_instance_revoked" | "invalid_agent_instance_assertion" ) ->
        true
    | _ -> false
  in
  is_terminal auth_error_code
  ||
  match Codex_json.of_string body with
  | Ok json -> (
      match Codex_json.get "error" json with
      | Some error -> is_terminal (Codex_json.get_string "code" error)
      | None -> false)
  | Error _ -> false

let create_configured_provider (info : Info.t) manager runtime
    ~gateway_session_for ~workspace_routing ~select_runtime =
  (* Eager gateway manager; setup failures reported on use. *)
  let gateway_manager =
    match info.gateway_oauth with
    | None -> None
    | Some config ->
        Some
          (match Info.validate info with
          | Error e -> Error e
          | Ok () -> (
              match manager with
              | None ->
                  Error "gateway_oauth requires auth runtime configuration"
              | Some owner -> (
                  match config with
                  | Info.Gateway_export { credential_export; delivery; _ } ->
                      let export =
                        E.shared_gateway_export E.process_shared_state
                          ~owner_id:owner.E.manager_id
                          ~provider_key:info.name (fun () ->
                            E.gateway_export_new credential_export)
                      in
                      Ok
                        {
                          E.gateway_source =
                            E.Gateway_export_source (export, delivery);
                          gateway_allow_interactive = true;
                        }
                  | Info.Gateway_oauth settings -> (
                      match gateway_session_for settings owner with
                      | Error _ ->
                          Error "failed to create provider OAuth HTTP client"
                      | Ok session ->
                          Ok
                            {
                              E.gateway_source =
                                E.Gateway_oauth_source
                                  [
                                    {
                                      E.sign_in_session = session;
                                      sign_in_deliveries =
                                        [ settings.gw_delivery ];
                                    };
                                  ];
                              gateway_allow_interactive = true;
                            }))))
  in
  let gateway_ok =
    match gateway_manager with Some (Ok _) -> true | _ -> false
  in
  let inference_runtime =
    runtime_for_destination runtime gateway_ok info.base_url
  in
  let catalog_runtime =
    runtime_for_destination runtime gateway_ok
      (match info.model_catalog_url with
      | Some _ as url -> url
      | None -> info.base_url)
  in
  let manager =
    E.auth_manager_for_provider manager info ~shared:E.process_shared_state
      ~create_command:(fun info _owner ->
               (* Command auth resolves through the bearer refresher
                  (cached per refresh interval), so the selected
                  credential is the command output, never ambient. *)
               match info.auth with
               | None -> E.make_auth_manager ~has_external_auth:true ()
               | Some config ->
                   let refresher = M.bearer_refresher_create config in
                   let resolve () =
                     match M.bearer_refresher_resolve_auth refresher with
                     | Ok auth -> Some auth
                     | Error _ -> None
                   in
                   E.make_auth_manager ~auth_cached:resolve ~auth:resolve
                     ~has_external_auth:true ())
      ~create_gcp:(fun _info -> E.make_auth_manager ())
  in
  let rec provider =
    {
      info;
      kind = "configured";
      auth_manager = manager;
      runtime_auth = inference_runtime;
      catalog_runtime_auth = catalog_runtime;
      gateway_manager;
      capabilities = capabilities_from_config info;
      approval_review_preferred_model =
        (fun () ->
          match manager with
          | Some manager -> (
              match manager.E.auth_cached () with
              | Some auth when E.auth_is_api_key auth ->
                  api_key_approval_review_preferred_model
              | _ -> default_approval_review_preferred_model)
          | None -> default_approval_review_preferred_model);
      supports_attestation =
        (fun () ->
          match manager with
          | Some manager -> (
              match manager.E.auth_cached () with
              | Some auth -> E.auth_is_chatgpt auth
              | None -> false)
          | None -> false);
      auth =
        (fun () ->
          match manager with
          | Some manager -> manager.E.auth ()
          | None -> None);
      account_state = (fun () -> configured_account_state info manager);
      is_recoverable_auth_error =
        (fun status body auth_error_code ->
          status = Some 401
          && (inference_runtime = None
             || not
                  (is_runtime_auth_denial 401
                     (Option.value body ~default:"")
                     auth_error_code)));
      auth_recovery_messages = None;
      recover_from_unauthorized =
        (fun () ->
          match provider_gateway_auth_manager provider with
          | Error e -> Error e
          | Ok None -> Ok E.Not_configured
          | Ok (Some gateway) -> Ok (E.gateway_prepare_retry gateway));
      map_api_error =
        (fun message ->
          (* gateway openai_delivery Build errors become
             InvalidRequest; other mapping is codex-api's. *)
          match info.gateway_oauth with
          | Some config
            when Info.gateway_config_openai_delivery config <> None
                 && String.length message >= 6
                 && String.sub message 0 6 = "Build:" ->
              "InvalidRequest: "
              ^ String.sub message 6 (String.length message - 6)
          | _ -> message);
      compose_auth =
        (fun resolved -> E.compose_auth info gateway_manager resolved);
      resolve_auth =
        (fun scope ->
          match
            resolve_request_auth info manager inference_runtime scope
              info.base_url ~select_runtime
          with
          | Error e -> Error e
          | Ok resolved -> E.compose_auth info gateway_manager resolved);
      models_manager_with_settings =
        (fun config_catalog settings ->
          match config_catalog with
          | Some catalog ->
              Static_manager { origin = "ExplicitConfig"; catalog }
          | None ->
              Endpoint_manager
                {
                  provider_catalog = info.model_catalog_url <> None;
                  settings;
                  catalog_runtime_auth = catalog_runtime <> None;
                });
      workspace_routing;
    }
  and resolve_request_auth info manager runtime scope destination
      ~select_runtime =
    (* request_setup::resolve_request_auth *)
    E.observe_auth_selection
      (Option.map snd runtime)
      "model"
      (fun () ->
        match runtime with
        | Some (_selection, _mode) -> (
            match RA.validate_runtime_destination destination with
            | Error e -> Error e
            | Ok () -> (
                match select_runtime info manager destination with
                | Error e -> Error e
                | Ok selected ->
                    let hdrs = Info.build_header_map info in
                    let resolved = E.resolved_for_runtime selected in
                    (match E.resolved_validate_headers resolved hdrs with
                    | Error e -> Error e
                    | Ok () -> Ok resolved)))
        | None -> (
            match E.bearer_auth_for_provider info with
            | Error e -> Error e
            | Ok (Some bearer) ->
                Ok
                  {
                    (E.resolved_new (E.bearer_auth_provider bearer)) with
                    E.credential =
                      Option.map
                        (fun token -> M.api_key_auth_of_key token)
                        bearer.E.bearer_token;
                  }
            | Ok None ->
                let credential =
                  match manager with
                  | Some manager -> manager.E.auth ()
                  | None -> None
                in
                let resolved =
                  match scope with
                  | Some scope
                    when provider_uses_first_party_auth_path info ->
                      E.resolve_provider_auth_for_scope manager credential
                        info scope
                  | _ ->
                      Result.map E.resolved_new
                        (E.resolve_provider_auth credential info)
                in
                Result.map
                  (fun resolved ->
                    { resolved with E.credential = credential })
                  resolved))
  in
  provider

(* create_model_provider dispatch *)
let create_model_provider (info : Info.t) manager ~gateway_session_for
    ~workspace_routing ~select_runtime ~bedrock_provider ~gcp_provider =
  if Info.is_amazon_bedrock info then bedrock_provider info manager
  else if Info.is_gcp info then gcp_provider info manager
  else
    create_configured_provider info manager None ~gateway_session_for
      ~workspace_routing ~select_runtime

let create_model_provider_with_runtime (info : Info.t) manager runtime
    ~gateway_session_for ~workspace_routing ~select_runtime ~bedrock_provider
    ~gcp_provider =
  if Info.is_amazon_bedrock info then bedrock_provider info manager
  else if Info.is_gcp info then gcp_provider info manager
  else
    create_configured_provider info manager runtime ~gateway_session_for
      ~workspace_routing ~select_runtime

(* ---------- request_setup.rs resolve_request ---------- *)

type resolved_provider_request = {
  request_auth : M.codex_auth option;
  request_auth_owner : E.auth_owner option;
  request_auth_revision : int64 option;
  request_api_provider : Codex_retry.api_provider;
  request_redirect_policy : E.redirect_policy;
  request_api_auth : E.auth_provider;
  request_agent_identity_telemetry : E.agent_identity_telemetry option;
  request_runtime_id : string option;
  request_http_client_factory : string;
}

let request_http_redirect_policy request =
  if
    E.headers_contains request.request_api_provider.Codex_retry.headers
      E.account_routing_header
  then E.Reject_redirect
  else request.request_redirect_policy

let request_http_transport_url request endpoint =
  Codex_retry.url_for_path request.request_api_provider endpoint

let request_auth_owner provider =
  let owner =
    match provider.runtime_auth with
    | Some (selected, _) -> Some selected.E.runtime_owner
    | None -> (
        match provider.auth_manager with
        | Some manager -> Some (manager.E.auth_owner ())
        | None -> None)
  in
  match owner with
  | None -> None
  | Some owner -> (
      match provider_gateway_auth_manager provider with
      | Ok (Some gateway) ->
          let bindings =
            List.map
              (fun session -> session.E.session_binding ())
              (E.gateway_oauth_sessions gateway)
          in
          Some (E.auth_owner_with_oauth owner bindings)
      | _ -> Some owner)

let resolve_request provider scope routing factory ~version =
  let check_auth =
    provider.runtime_auth = None
    && provider_uses_first_party_auth_path provider.info
  in
  let auth_state () =
    match provider.auth_manager with
    | Some manager -> (
        match manager.E.auth_change_state () with
        | Some (owner_generation, generation) ->
            Some { E.owner_generation; generation }
        | None -> None)
    | None -> None
  in
  E.prepare_provider_request ~check_auth ~auth_state ~prepare:(fun state ->
      let owner =
        match (state, provider.auth_manager) with
        | Some _, Some manager -> Some (manager.E.auth_owner ())
        | _ -> None
      in
      match provider_request_provider_and_auth provider scope ~version with
      | Error e -> Error e
      | Ok (api_provider, resolved) ->
          let auth =
            match resolved.E.credential with
            | Some _ as credential -> credential
            | None -> provider.auth ()
          in
          let routed =
            match routing with
            | Some context ->
                provider_route_responses_api_provider provider api_provider
                  auth context
            | None ->
                Ok
                  {
                    E.responses_base_url = api_provider.Codex_retry.base_url;
                    responses_headers = api_provider.Codex_retry.headers;
                    responses_redirect_policy = E.Default_redirect;
                  }
          in
          (match routed with
          | Error e -> Error e
          | Ok routed -> (
              match E.resolved_validate_headers resolved routed.E.responses_headers with
              | Error e -> Error e
              | Ok () -> (
                  match E.resolved_bind_http_client_factory resolved factory with
                  | Error e -> Error (provider.map_api_error (E.auth_error_message e))
                  | Ok factory ->
                      let api_provider =
                        {
                          api_provider with
                          Codex_retry.base_url = routed.E.responses_base_url;
                          headers = routed.E.responses_headers;
                        }
                      in
                      Ok
                        {
                          request_auth = auth;
                          request_auth_owner =
                            E.resolved_auth_owner resolved owner;
                          request_auth_revision =
                            (match resolved.E.runtime with
                            | Some selected ->
                                Some selected.E.runtime_generation
                            | None ->
                                Option.map
                                  (fun s -> s.E.generation)
                                  state);
                          request_api_provider = api_provider;
                          request_redirect_policy =
                            (match provider.info.gateway_oauth with
                            | Some config
                              when Info.gateway_rejects_redirects config ->
                                E.Reject_redirect
                            | _ -> routed.E.responses_redirect_policy);
                          request_api_auth = resolved.E.auth;
                          request_agent_identity_telemetry =
                            resolved.E.agent_identity_telemetry;
                          request_runtime_id =
                            Option.map
                              (fun s -> s.E.runtime_id)
                              resolved.E.runtime;
                          request_http_client_factory = factory;
                        }))))

(* ---------- local_auth.rs ---------- *)

type local_provider_auth = {
  mutable local_cached :
    (string * E.auth_manager option ref * string option ref) option;
  local_mutex : Mutex.t;
}

let local_provider_auth_new () =
  { local_cached = None; local_mutex = Mutex.create () }

(* model_provider: reuse credentials/runtime while the login
   configuration key is unchanged; first-party providers reload
   cached auth on every call. *)
let local_model_provider local (info : Info.t) ~config_key ~runtime_mode
    ~create_credentials ~create_runtime ~gateway_session_for
    ~workspace_routing ~select_runtime ~bedrock_provider ~gcp_provider =
  Mutex.lock local.local_mutex;
  (match local.local_cached with
  | Some (key, _, _) when key <> config_key -> local.local_cached <- None
  | _ -> ());
  let entry =
    match local.local_cached with
    | Some entry -> entry
    | None ->
        let entry = (config_key, ref None, ref None) in
        local.local_cached <- Some entry;
        entry
  in
  Mutex.unlock local.local_mutex;
  let _, credentials_cell, runtime_cell = entry in
  let credentials =
    match !credentials_cell with
    | Some manager -> Ok manager
    | None -> (
        match create_credentials config_key with
        | Ok manager ->
            credentials_cell := Some manager;
            Ok manager
        | Error e -> Error e)
  in
  match credentials with
  | Error e -> Error e
  | Ok credentials -> (
      let reload =
        if provider_uses_first_party_auth_path info then
          credentials.E.reload_with_cached_auth ()
        else Ok ()
      in
      match reload with
      | Error e -> Error e
      | Ok () -> (
          let runtime =
            match runtime_mode with
            | None -> Ok None
            | Some mode -> (
                match !runtime_cell with
                | Some runtime_id ->
                    Ok (Some (runtime_id, mode))
                | None -> (
                    match create_runtime credentials with
                    | Ok runtime_id ->
                        runtime_cell := Some runtime_id;
                        Ok (Some (runtime_id, mode))
                    | Error e -> Error e))
          in
          match runtime with
          | Error e -> Error e
          | Ok _runtime ->
              Ok
                (create_model_provider info (Some credentials)
                   ~gateway_session_for ~workspace_routing ~select_runtime
                   ~bedrock_provider ~gcp_provider)))

(* ---------- usage_endpoint.rs ---------- *)

let usage_timeout_seconds = 5

type usage_send_result =
  | Usage_ok of string
  | Usage_http of int
  | Usage_invalid_request
  | Usage_other_error

(* read_provider_usage over an injectable send; timeout thread
   collapses to the verbatim timeout wording. *)
let read_provider_usage (info : Info.t) owner ~send ~decode
    ~gateway_session_for ~workspace_routing ~select_runtime ~bedrock_provider
    ~gcp_provider =
  match Info.validate info with
  | Error e -> Error e
  | Ok () -> (
      match info.usage_url with
      | None -> Error "missing usage_url"
      | Some url ->
          let rec work () =
            let provider =
              create_model_provider info (Some owner) ~gateway_session_for
                ~workspace_routing ~select_runtime ~bedrock_provider
                ~gcp_provider
            in
            let gateway =
              match provider_gateway_auth_manager provider with
              | Error _ ->
                  Error "Could not initialize gateway authentication"
              | Ok None -> Ok None
              | Ok (Some manager) ->
                  Ok (Some (Ok (E.gateway_without_interactive_login manager)))
            in
            match gateway with
            | Error e -> Error e
            | Ok gateway -> (
                let resolved =
                  if provider_uses_first_party_auth_path info then
                    match owner.E.auth () with
                    | None ->
                        Error
                          "Sign in to your primary account to read gateway \
                           usage"
                    | Some credential -> (
                        match E.resolve_provider_auth (Some credential) info with
                        | Error _ ->
                            Error
                              "Could not resolve provider credentials for usage"
                        | Ok auth ->
                            Ok
                              {
                                (E.resolved_new auth) with
                                E.credential = Some credential;
                              })
                  else
                    let primary =
                      if Info.has_command_auth info then provider.auth_manager
                      else None
                    in
                    (* resolve_request_auth via the provider record *)
                    (match
                       E.bearer_auth_for_provider info
                     with
                    | Error _ ->
                        Error "Could not resolve provider credentials for usage"
                    | Ok (Some bearer) ->
                        Ok
                          {
                            (E.resolved_new (E.bearer_auth_provider bearer))
                            with
                            E.credential =
                              Option.map
                                (fun t -> M.api_key_auth_of_key t)
                                bearer.E.bearer_token;
                          }
                    | Ok None ->
                        let credential =
                          match primary with
                          | Some manager -> manager.E.auth ()
                          | None -> None
                        in
                        (match E.resolve_provider_auth credential info with
                        | Error _ ->
                            Error
                              "Could not resolve provider credentials for usage"
                        | Ok auth ->
                            Ok
                              {
                                (E.resolved_new auth) with
                                E.credential = credential;
                              }))
                in
                match resolved with
                | Error e -> Error e
                | Ok resolved -> (
                    match resolve_api_provider info resolved.E.credential with
                    | Error _ -> Error "Could not resolve the usage provider"
                    | Ok api_provider -> (
                        match H.validate_endpoint_url url "usage_url" with
                        | Error e -> Error e
                        | Ok _ ->
                            let request_url =
                              match api_provider.Codex_retry.query_params with
                              | Some ((_ :: _) as params) ->
                                  let sep =
                                    if String.contains url '?' then "&"
                                    else "?"
                                  in
                                  url ^ sep
                                  ^ String.concat "&"
                                      (List.map
                                         (fun (k, v) -> k ^ "=" ^ v)
                                         params)
                              | _ -> url
                            in
                            (match E.compose_auth info gateway resolved with
                            | Error _ ->
                                Error
                                  "Gateway credentials unavailable. Sign in \
                                   to the gateway and try again."
                            | Ok resolved -> (
                                match
                                  to_auth_headers' resolved request_url
                                    api_provider send
                                with
                                | Usage_ok body -> (
                                    match decode body with
                                    | Ok spend -> Ok (Some spend)
                                    | Error _ ->
                                        Error
                                          "Invalid monthly usage response \
                                           from the gateway")
                                | Usage_http 404 -> Ok None
                                | Usage_http status ->
                                    Error
                                      (Printf.sprintf
                                         "Gateway usage request failed (HTTP \
                                          %d)"
                                         status)
                                | Usage_invalid_request ->
                                    Error
                                      "Invalid monthly usage response from \
                                       the gateway"
                                | Usage_other_error ->
                                    Error "Could not fetch gateway usage")))))
          and to_auth_headers' resolved request_url api_provider send =
            match E.to_auth_headers resolved.E.auth with
            | Error _ -> Usage_other_error
            | Ok auth_headers ->
                send ~url:request_url
                  ~headers:
                    (E.headers_extend api_provider.Codex_retry.headers
                       auth_headers)
                  ~redirect_policy:E.Reject_redirect
          in
          let result = ref None in
          let worker =
            Thread.create (fun () -> result := Some (work ())) ()
          in
          let deadline =
            Unix.gettimeofday () +. float_of_int usage_timeout_seconds
          in
          while !result = None && Unix.gettimeofday () < deadline do
            Unix.sleepf 0.005
          done;
          match !result with
          | Some result ->
              Thread.join worker;
              result
          | None -> Error "Gateway usage request timed out")
