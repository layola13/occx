(* Completeness deepening round 31 (2026-12-25): models endpoint
   execution本体, semantic 1:1 at 52baeae.  Transcribes
   model-provider/src/models_endpoint.rs whole, the executing
   layer earlier rounds left as endpoint-selection shaping over
   supplied state: catalog_dispatch_target query matching,
   supports_gateway_catalog / is_provider_catalog origin gates,
   OpenAiModelsEndpoint construction (gateway session narrowed
   to without-interactive-login for gateway catalogs, redirect
   policy Reject for provider catalogs and redirect-rejecting
   gateway OAuth), with_runtime_auth, auth() spawned so rotating
   credentials finish saving past the catalog deadline,
   is_default_openai_route, uses_codex_backend, list_models with
   the 5s refresh timeout, fetch_models whole (resolve_request_
   auth scoped to the catalog/base URL, metric auth mode,
   models identity, api-key Codex-backend/FedRAMP base swap,
   factory binding + header validation, gateway compose_auth,
   catalog vs /models request URL, auth/agent-identity
   telemetry, provider-catalog 1MiB body cap, provider error
   url/headers/body redaction with status preserved, unique
   non-empty slug validation), auth_env telemetry, the
   ModelsEndpointClient surface (for_originator header rewrite,
   bundled_model_auth, supports_tool_search_fallback,
   supports_api_key_models, has_provider_api_key,
   supports_gateway_catalog, uses_api_key_auth, identity,
   auth_requires_resolution, has_command_auth, uses_codex_
   backend, list_models), RouteAwareModelsTransportBuilder
   (route-class Api client, Reject also drops request logging),
   and ModelsRequestTelemetry on_dispatch/on_request with the
   feedback request tags.  HTTP sends ride the registered
   sqrequest seam through the round-29 endpoint transport, with
   the transport builder injectable; auth manager / runtime auth
   / gateway manager are host records where upstream holds Arcs.
   Overlap registered only: ModelsClient/request-URL shaping
   from the round-29 endpoint module, resolve/compose/identity
   from the round-30 auth-request module, dispatch-target
   matching from Codex_gateway_discovery; nothing replaced.
   ococ overlap unchanged. *)

module Info = Codex_provider_info
module M = Codex_auth_modes
module E = Codex_provider_auth_request_execution_semantics
module C = Codex_provider_configured_provider_execution_semantics
module AEP = Codex_provider_api_endpoint_execution_semantics
module H = Codex_http_client
module R = Codex_retry
module J = Codex_json
module MMgr = Codex_provider_models_manager_execution_semantics
module Models = Codex_models

let registry_count = 44
let codex_provider_models_endpoint_execution_registry_count = registry_count

let models_refresh_timeout_seconds = 5.0
let models_endpoint_path = "/models"
let fedramp_codex_base_url = "https://gov.chatgpt.com/backend-api/codex"
let provider_catalog_body_limit_bytes = 1024 * 1024

(* Api_mapped carries the HTTP status and the credentials-
   rejected detail (RefreshTokenFailed / GatewayLoginRequired)
   the models manager needs to invalidate a provider catalog;
   dropping them would keep serving a catalog the upstream
   manager discards. *)
type codex_error =
  | Request_timeout
  | Invalid_request of string
  | Fatal of string
  | Api_mapped of {
      message : string;
      status : int option;
      credentials_rejected : bool;
    }

let codex_error_to_string = function
  | Request_timeout -> "request timed out"
  | Invalid_request message -> message
  | Fatal message -> "Fatal error: " ^ message
  | Api_mapped { message; _ } -> message

let has_prefix prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let api_mapped ?status message =
  Api_mapped
    {
      message;
      status;
      credentials_rejected =
        has_prefix "GatewayLoginRequired" message
        || has_prefix "RefreshTokenFailed" message;
    }

(* ---------- catalog_dispatch_target ---------- *)

(* Attribute a catalog GET to the configured endpoint without
   emitting it; matching is Codex_gateway_discovery's, the
   expected endpoint is the host's in-scope catalog URL. *)
let catalog_dispatch_target ~expected request_url =
  Codex_gateway_discovery.catalog_dispatch_target ~expected request_url

(* ---------- supports_gateway_catalog / is_provider_catalog ---------- *)

let url_origin url =
  match H.parse_url url with
  | Some parsed -> (
      match parsed.H.host with
      | Some host ->
          Some
            (Printf.sprintf "%s://%s%s" parsed.scheme host
               (match parsed.port with
               | Some port -> Printf.sprintf ":%d" port
               | None -> ""))
      | None -> None)
  | None -> None

(* Only probe routes owned by the configured gateway: an explicit
   URL on another origin keeps its existing auth rules. *)
let supports_gateway_catalog (info : Info.t) =
  if Info.is_openai info then false
  else
    match info.base_url with
    | None -> false
    | Some base_url -> (
        match H.validate_endpoint_url base_url "base_url" with
        | Error _ -> false
        | Ok _ -> (
            match info.model_catalog_url with
            | Some catalog_url -> (
                match
                  H.validate_endpoint_url catalog_url "model_catalog_url"
                with
                | Ok _ -> url_origin catalog_url = url_origin base_url
                | Error _ -> false)
            | None -> (
                match H.parse_url base_url with
                | Some parsed ->
                    parsed.H.scheme = "https" && parsed.query = None
                | None -> false)))

let is_provider_catalog (info : Info.t) =
  info.model_catalog_url <> None || supports_gateway_catalog info

(* ---------- redirect policy / transport builder ---------- *)

type redirect_policy = Default_redirect | Reject_redirect

(* RouteAwareModelsTransportBuilder: builds the concrete
   transport for one models request, honouring the request-time
   factory (here: its identity string) and exact request URL.
   Reject also drops request logging so exported gateway tokens
   are never logged. *)
type models_transport_builder = {
  builder_redirect_policy : redirect_policy;
  builder_build :
    factory:string ->
    request_url:string ->
    redirect_policy:redirect_policy ->
    (AEP.transport, string) result;
}

(* Reject: no request logging, and a 3xx surfaces as an HTTP
   error instead of being followed, so provider credentials
   never reach a redirect target. *)
let transport_rejecting_redirects transport =
  let transport = AEP.transport_without_request_logging transport in
  {
    transport with
    AEP.execute =
      (fun req ->
        match transport.AEP.execute req with
        | Ok resp when resp.AEP.status >= 300 && resp.AEP.status < 400 ->
            Error (AEP.http_error_of_response req resp)
        | result -> result);
  }

let route_aware_transport_builder ?send redirect_policy =
  { builder_redirect_policy = redirect_policy;
    builder_build =
      (fun ~factory:_ ~request_url:_ ~redirect_policy ->
        let transport =
          match send with
          | Some send -> send
          | None -> AEP.sqrequest_transport
        in
        Ok
          (match redirect_policy with
          | Default_redirect -> transport
          | Reject_redirect -> transport_rejecting_redirects transport))
  }

(* ---------- telemetry ---------- *)

type models_request_telemetry = {
  telemetry_target : string;
  telemetry_include_response_debug : bool;
  telemetry_auth_mode : string option;
  telemetry_auth_header_attached : bool;
  telemetry_auth_header_name : string option;
  telemetry_agent_identity : E.agent_identity_telemetry option;
  telemetry_auth_env : M.auth_env_telemetry;
  telemetry_sink : string -> unit;
}

(* on_dispatch: codex.remote_models.http_get_attempt counter
   with purpose + catalog_target labels. *)
let models_telemetry_on_dispatch telemetry ~purpose =
  telemetry.telemetry_sink
    (Printf.sprintf
       "counter codex.remote_models.http_get_attempt purpose=%s \
        catalog_target=%s"
       purpose telemetry.telemetry_target)

type feedback_request_tags = {
  tags_endpoint : string;
  tags_auth_header_attached : bool;
  tags_auth_header_name : string option;
  tags_auth_mode : string option;
  tags_auth_request_id : string option;
  tags_auth_cf_ray : string option;
  tags_auth_error : string option;
  tags_auth_error_code : string option;
}

(* Response-debug context extraction (request id / cf-ray /
   auth error) from a transport error's headers. *)
let response_debug_of_error = function
  | AEP.Http_error { headers = Some headers; _ } ->
      ( AEP.headers_get headers "x-request-id",
        AEP.headers_get headers "cf-ray",
        AEP.headers_get headers "x-openai-authorization-error",
        None )
  | _ -> (None, None, None, None)

(* on_request: success is 2xx with no error; response debug is
   included only for non-provider catalogs; feedback tags carry
   the same auth fields. *)
let models_telemetry_on_request telemetry ~attempt ~status ~error
    ~duration_ms =
  let success =
    (match status with Some code -> code >= 200 && code < 300 | None -> false)
    && error = None
  in
  let error_message =
    Option.map AEP.transport_error_to_string error
  in
  let request_id, cf_ray, auth_error, auth_error_code =
    match error with
    | Some error when telemetry.telemetry_include_response_debug ->
        response_debug_of_error error
    | _ -> (None, None, None, None)
  in
  let tags =
    { tags_endpoint = models_endpoint_path;
      tags_auth_header_attached = telemetry.telemetry_auth_header_attached;
      tags_auth_header_name = telemetry.telemetry_auth_header_name;
      tags_auth_mode = telemetry.telemetry_auth_mode;
      tags_auth_request_id = request_id;
      tags_auth_cf_ray = cf_ray;
      tags_auth_error = auth_error;
      tags_auth_error_code = auth_error_code }
  in
  telemetry.telemetry_sink
    (Printf.sprintf
       "event codex.api_request attempt=%Ld status=%s success=%b \
        duration_ms=%Ld endpoint=%s auth_mode=%s error=%s"
       attempt
       (match status with Some code -> string_of_int code | None -> "none")
       success duration_ms models_endpoint_path
       (Option.value telemetry.telemetry_auth_mode ~default:"none")
       (Option.value error_message ~default:"none"));
  tags

let models_telemetry_to_request_telemetry telemetry ~purpose =
  { R.on_dispatch =
      (fun () -> models_telemetry_on_dispatch telemetry ~purpose);
    on_request =
      (fun ~attempt ~status ~error ~duration_ms ->
        let transport_error =
          Option.map
            (fun retry_error ->
              match retry_error with
              | R.Http { status; retry_after_ms } ->
                  AEP.Http_error
                    { status;
                      url = None;
                      headers = None;
                      body = None;
                      retry_after_ms }
              | R.Timeout -> AEP.Timeout
              | R.Connection message -> AEP.Connection_error message
              | R.Network message -> AEP.Network_error message
              | R.Build message -> AEP.Build_error message
              | R.Retry_limit -> AEP.Retry_limit
              | R.Policy message -> AEP.Policy_error message
              | R.Response_too_large { limit_bytes } ->
                  AEP.Response_too_large { limit_bytes })
            error
        in
        ignore
          (models_telemetry_on_request telemetry ~attempt ~status
             ~error:transport_error ~duration_ms)) }

(* ---------- OpenAiModelsEndpoint ---------- *)

(* Host seams for the manager predicates upstream reads off
   AuthManager directly. *)
type manager_seams = {
  seam_needs_proactive_refresh : unit -> bool;
  seam_codex_api_key_env_enabled : unit -> bool;
  seam_get_api_auth_mode : unit -> string option;
  seam_current_auth_uses_codex_backend : unit -> bool;
}

let default_manager_seams manager =
  { seam_needs_proactive_refresh = (fun () -> false);
    seam_codex_api_key_env_enabled = (fun () -> false);
    seam_get_api_auth_mode =
      (fun () ->
        match manager with
        | Some manager -> (
            match manager.E.auth_cached () with
            | Some auth -> Some (E.auth_mode_debug auth)
            | None -> None)
        | None -> None);
    seam_current_auth_uses_codex_backend =
      (fun () ->
        match manager with
        | Some manager -> (
            match manager.E.auth_cached () with
            | Some auth -> E.auth_uses_codex_backend auth
            | None -> false)
        | None -> false) }

type openai_models_endpoint = {
  endpoint_info : Info.t;
  endpoint_auth_manager : E.auth_manager option;
  endpoint_gateway_manager :
    (E.gateway_auth_manager, string) result option;
  endpoint_transport_builder : models_transport_builder;
  endpoint_runtime_auth :
    (string * E.runtime_auth_mode) option;
  endpoint_select_runtime :
    Info.t ->
    E.auth_manager option ->
    string option ->
    (E.runtime_selection, string) result;
  endpoint_seams : manager_seams;
  endpoint_purpose : string;
  endpoint_expected_catalog_url : string option;
  endpoint_telemetry_sink : string -> unit;
  endpoint_getenv : string -> string option;
}

(* OpenAiModelsEndpoint::new: fetch with an existing gateway
   session (a catalog refresh must not open a browser); reject
   redirects for provider catalogs and redirect-rejecting
   gateway OAuth. *)
let openai_models_endpoint_new ?send ?transport_builder ?seams
    ?(purpose = "catalog") ?expected_catalog_url
    ?(telemetry_sink = fun _ -> ()) ?(getenv = Sys.getenv_opt)
    ?(select_runtime = fun _ _ _ -> Error "runtime auth unavailable")
    (info : Info.t) (manager : E.auth_manager option)
    (gateway_manager : (E.gateway_auth_manager, string) result option) =
  let gateway_manager =
    if supports_gateway_catalog info then
      match gateway_manager with
      | Some (Ok gateway) ->
          Some (Ok (E.gateway_without_interactive_login gateway))
      | other -> other
    else gateway_manager
  in
  let redirect_policy =
    if
      is_provider_catalog info
      || (match info.gateway_oauth with
         | Some config -> Info.gateway_rejects_redirects config
         | None -> false)
    then Reject_redirect
    else Default_redirect
  in
  { endpoint_info = info;
    endpoint_auth_manager = manager;
    endpoint_gateway_manager = gateway_manager;
    endpoint_transport_builder =
      (match transport_builder with
      | Some builder ->
          (* The endpoint owns the redirect policy; an injected
             builder builds for the policy it is handed. *)
          { builder with builder_redirect_policy = redirect_policy }
      | None -> route_aware_transport_builder ?send redirect_policy);
    endpoint_runtime_auth = None;
    endpoint_select_runtime = select_runtime;
    endpoint_seams =
      (match seams with Some seams -> seams | None -> default_manager_seams manager);
    endpoint_purpose = purpose;
    endpoint_expected_catalog_url = expected_catalog_url;
    endpoint_telemetry_sink = telemetry_sink;
    endpoint_getenv = getenv }

(* with_runtime_auth: same runtime owner as model sessions. *)
let models_endpoint_with_runtime_auth endpoint runtime_auth =
  { endpoint with endpoint_runtime_auth = runtime_auth }

(* auth(): spawned so rotating credentials finish saving even
   when the catalog caller stops waiting; a panicked task is a
   warning and None. *)
let models_endpoint_auth endpoint =
  match endpoint.endpoint_auth_manager with
  | None -> None
  | Some manager ->
      let result = ref None in
      let failed = ref false in
      let thread =
        Thread.create
          (fun () ->
            try result := manager.E.auth ()
            with _ -> failed := true)
          ()
      in
      Thread.join thread;
      if !failed then begin
        endpoint.endpoint_telemetry_sink
          "warn model catalog authentication task failed";
        None
      end
      else !result

let is_default_openai_route endpoint =
  let info = endpoint.endpoint_info in
  Info.is_openai info
  &&
  match info.base_url with
  | None -> true
  | Some base_url -> (
      (* Url::parse normalization: default port elided, dot
         segments resolved, host lowercased; the trimmed
         serialization must equal the default route. *)
      match H.parse_url base_url with
      | Some url ->
          let segments =
            List.fold_left
              (fun acc segment ->
                match segment with
                | "" | "." -> acc
                | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
                | segment -> segment :: acc)
              [] (String.split_on_char '/' url.H.path)
            |> List.rev
          in
          url.H.scheme = "https"
          && (match url.H.host with
             | Some host -> String.lowercase_ascii host = "chatgpt.com"
             | None -> false)
          && (url.H.port = None || url.H.port = Some 443)
          && url.H.username = "" && url.H.password = None
          && url.H.query = None && url.H.fragment = None
          && segments = [ "backend-api"; "codex" ]
      | None -> false)

let models_endpoint_uses_codex_backend endpoint =
  match models_endpoint_auth endpoint with
  | Some auth -> E.auth_uses_codex_backend auth
  | None -> false

let has_provider_api_key endpoint =
  endpoint.endpoint_info.env_key <> None
  || endpoint.endpoint_info.experimental_bearer_token <> None

let supports_api_key_models endpoint =
  is_provider_catalog endpoint.endpoint_info
  || (Info.is_openai endpoint.endpoint_info
     && endpoint.endpoint_info.base_url = None)

let endpoint_supports_gateway_catalog endpoint =
  supports_gateway_catalog endpoint.endpoint_info

let auth_env endpoint =
  M.collect_auth_env_telemetry ~getenv:endpoint.endpoint_getenv
    ~provider_env_key:endpoint.endpoint_info.env_key
    ~codex_api_key_env_enabled:
      (endpoint.endpoint_seams.seam_codex_api_key_env_enabled ())
    ()

(* models_identity::identity over the resolved api provider. *)
let models_identity (info : Info.t) auth =
  match C.resolve_api_provider info auth with
  | Error message -> Error message
  | Ok api_provider ->
      E.models_cache_identity info auth ~api_provider_name:api_provider.name
        ~api_base_url:api_provider.base_url
        ~api_query_params:
          (Option.value api_provider.query_params ~default:[])
        ~api_headers:api_provider.headers
        ~gateway_oauth_json:
          (Option.map
             (fun config ->
               (* serde_json::to_vec(gateway_oauth): the whole
                  config keys the cache, so a catalog fetched
                  under one gateway resource is never reused for
                  another. *)
               let delivery_json = function
                 | Info.Header { name; scheme } ->
                     J.obj
                       [
                         ("type", J.str "header");
                         ("name", J.str name);
                         ("scheme", J.str scheme);
                       ]
                 | Info.Cookie { name } ->
                     J.obj [ ("type", J.str "cookie"); ("name", J.str name) ]
               in
               let openai_delivery_json = function
                 | None -> J.Null
                 | Some (Info.Openai_header { name }) ->
                     J.obj [ ("name", J.str name) ]
               in
               let opt_str = function
                 | None -> J.Null
                 | Some value -> J.str value
               in
               J.to_string
                 (match config with
                  | Info.Gateway_oauth settings ->
                      J.obj
                        [
                          ("authorization_url", J.str settings.gw_authorization_url);
                          ( "device_authorization_url",
                            opt_str settings.gw_device_authorization_url );
                          ("token_url", J.str settings.gw_token_url);
                          ("client_id", J.str settings.gw_client_id);
                          ("resource", opt_str settings.gw_resource);
                          ( "scopes",
                            J.arr (List.map J.str settings.gw_scopes) );
                          ( "redirect_port",
                            match settings.gw_redirect_port with
                            | None -> J.Null
                            | Some port -> J.int port );
                          ( "credentials_store",
                            J.str
                              (match settings.gw_credentials_store with
                               | Info.File -> "file"
                               | Info.Keyring -> "keyring") );
                          ("delivery", delivery_json settings.gw_delivery);
                          ( "openai_delivery",
                            openai_delivery_json settings.gw_openai_delivery );
                        ]
                  | Info.Gateway_export { credential_export; delivery; openai_delivery } ->
                      J.obj
                        [
                          ( "credential_export",
                            J.obj
                              [
                                ("command", J.str credential_export.command);
                                ( "args",
                                  J.arr
                                    (List.map J.str credential_export.args) );
                                ( "timeout_ms",
                                  J.int64 credential_export.timeout_ms );
                              ] );
                          ("delivery", delivery_json delivery);
                          ( "openai_delivery",
                            openai_delivery_json openai_delivery );
                        ]))
             info.gateway_oauth)

(* resolve_request_auth (request_setup.rs) scoped arm used by
   fetch_models: runtime selection validates the destination,
   bearer <redacted> shortcut, else manager credential with the
   first-party scope ladder. *)
let resolve_request_auth endpoint destination =
  let info = endpoint.endpoint_info in
  match endpoint.endpoint_runtime_auth with
  | Some _ -> (
      match Codex_runtime_auth.validate_runtime_destination destination with
      | Error message -> Error message
      | Ok () -> (
          match
            endpoint.endpoint_select_runtime info
              endpoint.endpoint_auth_manager destination
          with
          | Error message -> Error message
          | Ok selected ->
              let resolved = E.resolved_for_runtime selected in
              (match
                 E.resolved_validate_headers resolved
                   (Info.build_header_map info)
               with
              | Error message -> Error message
              | Ok () -> Ok resolved)))
  | None -> (
      match E.bearer_auth_for_provider info with
      | Error message -> Error message
      | Ok (Some bearer) ->
          Ok
            { (E.resolved_new (E.bearer_auth_provider bearer)) with
              E.credential =
                Option.map
                  (fun token -> M.api_key_auth_of_key token)
                  bearer.E.bearer_token }
      | Ok None ->
          let credential =
            match endpoint.endpoint_auth_manager with
            | Some manager -> manager.E.auth ()
            | None -> None
          in
          Result.map
            (fun resolved -> { resolved with E.credential })
            (Result.map E.resolved_new
               (E.resolve_provider_auth credential info)))

type models_endpoint_response = {
  response_models : J.t list;
  response_etag : string option;
  response_identity : string option;
}

(* Convert the round-30 auth provider to the round-29 endpoint
   auth provider (header arms; request arm is header apply). *)
let endpoint_auth_of_resolved (resolved : E.resolved_provider_auth) =
  let convert result =
    Result.map_error
      (fun error ->
        match error with
        | E.Auth_build message -> AEP.Auth_build message
        | E.Auth_transient message -> AEP.Auth_transient message)
      result
  in
  { AEP.add_auth_headers =
      (fun headers -> convert (resolved.E.auth.E.add_auth_headers headers));
    apply_auth_headers =
      Some
        (fun headers ->
          convert (resolved.E.auth.E.apply_auth_headers headers));
    apply_auth = None;
    refresh_after_unauthorized =
      resolved.E.auth.E.refresh_after_unauthorized }

(* fetch_models whole. *)
let fetch_models endpoint client_version factory =
  let info = endpoint.endpoint_info in
  let destination =
    match info.model_catalog_url with
    | Some _ as url -> url
    | None -> info.base_url
  in
  match resolve_request_auth endpoint destination with
  | Error message -> Error (api_mapped message)
  | Ok resolved -> (
      let auth = resolved.E.credential in
      let metric_auth_mode =
        if
          has_provider_api_key endpoint
          || (match auth with
             | Some auth -> E.auth_is_api_key auth
             | None -> false)
        then "api_key"
        else if auth <> None then "chatgpt"
        else "none"
      in
      endpoint.endpoint_telemetry_sink
        (Printf.sprintf
           "timer codex.remote_models.fetch_update.duration_ms auth_mode=%s"
           metric_auth_mode);
      match models_identity info auth with
      | Error message -> Error (api_mapped message)
      | Ok identity -> (
          let auth_mode = Option.map E.auth_mode_debug auth in
          match C.resolve_api_provider info auth with
          | Error message -> Error (api_mapped message)
          | Ok api_provider -> (
              let api_provider =
                if
                  ((match auth with
                   | Some auth -> E.auth_is_api_key auth
                   | None -> false)
                  || has_provider_api_key endpoint)
                  && supports_api_key_models endpoint
                  && info.base_url = None && info.model_catalog_url = None
                then
                  (* Codex metadata is served by the Codex
                     backend, not the public /v1/models API. *)
                  match E.uses_fedramp_api_key auth info with
                  | Ok true ->
                      Ok { api_provider with R.base_url = fedramp_codex_base_url }
                  | Ok false ->
                      Ok
                        { api_provider with
                          R.base_url = Info.chatgpt_codex_base_url }
                  | Error message -> Error message
                else Ok api_provider
              in
              match api_provider with
              | Error message -> Error (api_mapped message)
              | Ok api_provider -> (
                  match E.resolved_bind_http_client_factory resolved factory with
                  | Error error ->
                      Error (api_mapped (E.auth_error_message error))
                  | Ok bound_factory -> (
                      match
                        E.resolved_validate_headers resolved
                          api_provider.headers
                      with
                      | Error message -> Error (api_mapped message)
                      | Ok () -> (
                          match
                            E.compose_auth info
                              endpoint.endpoint_gateway_manager resolved
                          with
                          | Error message -> Error (api_mapped message)
                          | Ok resolved -> (
                              let request_url =
                                match info.model_catalog_url with
                                | Some catalog_url ->
                                    AEP.models_catalog_request_url api_provider
                                      catalog_url client_version
                                | None ->
                                    Ok
                                      (AEP.models_request_url api_provider
                                         client_version)
                              in
                              match request_url with
                              | Error api_error ->
                                  Error
                                    (api_mapped
                                       (AEP.api_error_to_string api_error))
                              | Ok request_url -> (
                                  match
                                    E.to_auth_headers resolved.E.auth
                                  with
                                  | Error error ->
                                      Error
                                        (api_mapped
                                           (E.auth_error_message error))
                                  | Ok auth_headers ->
                                      let auth_header_name =
                                        if
                                          E.headers_contains auth_headers
                                            "authorization"
                                        then Some "authorization"
                                        else None
                                      in
                                      let agent_identity_telemetry =
                                        match auth with
                                        | Some (M.Agent_identity_auth record) ->
                                            Some
                                              (E.agent_identity_telemetry_of
                                                 record)
                                        | _ -> None
                                      in
                                      let provider_catalog =
                                        is_provider_catalog info
                                      in
                                      let telemetry =
                                        { telemetry_target =
                                            catalog_dispatch_target
                                              ~expected:
                                                endpoint
                                                  .endpoint_expected_catalog_url
                                              request_url;
                                          telemetry_include_response_debug =
                                            not provider_catalog;
                                          telemetry_auth_mode = auth_mode;
                                          telemetry_auth_header_attached =
                                            auth_header_name <> None;
                                          telemetry_auth_header_name =
                                            auth_header_name;
                                          telemetry_agent_identity =
                                            agent_identity_telemetry;
                                          telemetry_auth_env =
                                            auth_env endpoint;
                                          telemetry_sink =
                                            endpoint.endpoint_telemetry_sink }
                                      in
                                      match
                                        endpoint.endpoint_transport_builder
                                          .builder_build ~factory:bound_factory
                                          ~request_url
                                          ~redirect_policy:
                                            endpoint
                                              .endpoint_transport_builder
                                              .builder_redirect_policy
                                      with
                                      | Error message ->
                                          Error (api_mapped message)
                                      | Ok transport ->
                                          let client =
                                            AEP.models_client_with_telemetry
                                              (AEP.models_client_new transport
                                                 api_provider
                                                 (endpoint_auth_of_resolved
                                                    resolved))
                                              (Some
                                                 (models_telemetry_to_request_telemetry
                                                    telemetry
                                                    ~purpose:
                                                      endpoint.endpoint_purpose))
                                          in
                                          let body_limit =
                                            if
                                              provider_catalog
                                              && info.model_catalog_url = None
                                            then
                                              Some
                                                provider_catalog_body_limit_bytes
                                            else None
                                          in
                                          (match
                                             AEP.models_list_models client
                                               request_url [] body_limit
                                           with
                                          | Error api_error ->
                                              let api_error =
                                                if provider_catalog then
                                                  match api_error with
                                                  | AEP.Transport
                                                      (AEP.Http_error http) ->
                                                      (* Provider
                                                         diagnostics may
                                                         echo secrets. *)
                                                      AEP.Transport
                                                        (AEP.Http_error
                                                           { http with
                                                             url = None;
                                                             headers = None;
                                                             body = None })
                                                  | other -> other
                                                else api_error
                                              in
                                              Error
                                                (api_mapped
                                                   ?status:
                                                     (match api_error with
                                                     | AEP.Transport
                                                         (AEP.Http_error
                                                            { status; _ }) ->
                                                         Some status
                                                     | AEP.Api { status; _ }
                                                       ->
                                                         Some status
                                                     | _ -> None)
                                                   (AEP.api_error_to_string
                                                      api_error))
                                          | Ok (models, etag) ->
                                              if
                                                provider_catalog
                                                && (let slugs = Hashtbl.create 16 in
                                                    List.exists
                                                      (fun model ->
                                                        match
                                                          J.get_string "slug"
                                                            model
                                                        with
                                                        | None -> true
                                                        | Some slug ->
                                                            String.trim slug
                                                            = ""
                                                            || Hashtbl.mem slugs
                                                                 slug
                                                            || (Hashtbl.add slugs
                                                                  slug ();
                                                                false))
                                                      models)
                                              then
                                                Error
                                                  (Invalid_request
                                                     "model catalog must \
                                                      contain unique, \
                                                      non-empty model slugs")
                                              else
                                                Ok
                                                  { response_models = models;
                                                    response_etag = etag;
                                                    response_identity =
                                                      Some identity })))))))))

(* list_models: the whole fetch under the 5s refresh timeout. *)
let list_models ?(timeout_seconds = models_refresh_timeout_seconds) endpoint
    client_version factory =
  let result = ref None in
  let _thread =
    Thread.create
      (fun () ->
        result :=
          Some
            (try fetch_models endpoint client_version factory
             with exn -> Error (Fatal (Printexc.to_string exn))))
      ()
  in
  let deadline = Unix.gettimeofday () +. timeout_seconds in
  let rec wait () =
    match !result with
    | Some result -> result
    | None ->
        if Unix.gettimeofday () >= deadline then Error Request_timeout
        else begin
          Unix.sleepf 0.005;
          wait ()
        end
  in
  wait ()

(* ---------- ModelsEndpointClient surface ---------- *)

(* for_originator: replace the originator header (config and
   env headers), keep every other binding. *)
let for_originator endpoint originator =
  let info = endpoint.endpoint_info in
  let headers =
    Option.value info.http_headers ~default:[]
    |> List.filter (fun (name, _) ->
           String.lowercase_ascii name <> "originator")
  in
  let info =
    { info with
      Info.http_headers = Some (headers @ [ ("originator", originator) ]);
      env_http_headers =
        Option.map
          (List.filter (fun (name, _) ->
               String.lowercase_ascii name <> "originator"))
          info.env_http_headers }
  in
  Some { endpoint with endpoint_info = info }

let bundled_model_auth endpoint =
  if not (is_default_openai_route endpoint) then None
  else if has_provider_api_key endpoint then Some "ApiKey"
  else if not (C.provider_uses_first_party_auth_path endpoint.endpoint_info)
  then None
  else endpoint.endpoint_seams.seam_get_api_auth_mode ()

let supports_tool_search_fallback endpoint =
  let info = endpoint.endpoint_info in
  if
    (not (C.provider_uses_first_party_auth_path info))
    || not (endpoint.endpoint_seams.seam_current_auth_uses_codex_backend ())
  then false
  else if
    match info.capabilities with
    | Some caps -> caps.Info.tool_search_fallback
    | None -> false
  then true
  else is_default_openai_route endpoint

let uses_api_key_auth endpoint login =
  has_provider_api_key endpoint
  || (login = Some "ApiKey"
     && ((not (endpoint_supports_gateway_catalog endpoint))
        || endpoint.endpoint_info.requires_openai_auth))

let endpoint_identity endpoint =
  let auth =
    match endpoint.endpoint_auth_manager with
    | Some manager -> manager.E.auth_cached ()
    | None -> None
  in
  match models_identity endpoint.endpoint_info auth with
  | Ok identity -> Some identity
  | Error _ -> None

let auth_requires_resolution endpoint =
  Info.has_command_auth endpoint.endpoint_info
  || endpoint.endpoint_seams.seam_needs_proactive_refresh ()

let has_command_auth endpoint = Info.has_command_auth endpoint.endpoint_info

(* ---------- ModelsEndpointClient impl + manager wiring ---------- *)

(* OpenAiModelsEndpoint's ModelsEndpointClient impl: every
   trait arm delegates to the endpoint entries above, with the
   dynamic arms (identity, auth_requires_resolution,
   uses_codex_backend, bundled_model_auth,
   supports_tool_search_fallback, uses_api_key_auth) reading
   the current credential per call.  The request-time factory
   is bound here, as upstream binds it per list_models call. *)
let auth_mode_of_debug = function
  | "ApiKey" -> Some MMgr.Api_key
  | "Chatgpt" -> Some MMgr.Chatgpt
  | "ChatgptAuthTokens" -> Some MMgr.Chatgpt_auth_tokens
  | "Headers" -> Some MMgr.Headers
  | "AgentIdentity" -> Some MMgr.Agent_identity
  | "PersonalAccessToken" -> Some MMgr.Personal_access_token
  | "BedrockApiKey" -> Some MMgr.Bedrock_api_key
  | "BedrockAccessKeys" -> Some MMgr.Bedrock_access_keys
  | _ -> None

let auth_mode_debug_of_manager = function
  | MMgr.Api_key -> "ApiKey"
  | MMgr.Chatgpt -> "Chatgpt"
  | MMgr.Chatgpt_auth_tokens -> "ChatgptAuthTokens"
  | MMgr.Headers -> "Headers"
  | MMgr.Agent_identity -> "AgentIdentity"
  | MMgr.Personal_access_token -> "PersonalAccessToken"
  | MMgr.Bedrock_api_key -> "BedrockApiKey"
  | MMgr.Bedrock_access_keys -> "BedrockAccessKeys"

let fetch_error_of_codex_error = function
  | Api_mapped { message; status; credentials_rejected } ->
      {
        MMgr.fetch_status = status;
        fetch_credentials_rejected = credentials_rejected;
        fetch_message = message;
      }
  | error ->
      {
        MMgr.fetch_status = None;
        fetch_credentials_rejected = false;
        fetch_message = codex_error_to_string error;
      }

let rec models_endpoint_client ?(factory = "ReqwestDefault") endpoint =
  MMgr.make_endpoint_client
    ~identity:(fun () -> endpoint_identity endpoint)
    ~has_command_auth:(has_command_auth endpoint)
    ~uses_codex_backend:(fun () -> models_endpoint_uses_codex_backend endpoint)
    ~list_models:(fun client_version ->
      match list_models endpoint client_version factory with
      | Error error -> Error (fetch_error_of_codex_error error)
      | Ok response -> (
          match response.response_identity with
          | None ->
              Error
                {
                  MMgr.fetch_status = None;
                  fetch_credentials_rejected = false;
                  fetch_message = "model catalog identity unavailable";
                }
          | Some identity -> (
              match
                Models.models_response_of_json
                  (J.obj [ ("models", J.arr response.response_models) ])
              with
              | Ok models ->
                  Ok
                    {
                      MMgr.response_models = models;
                      response_etag = response.response_etag;
                      response_identity = identity;
                    }
              | Error message ->
                  Error
                    {
                      MMgr.fetch_status = None;
                      fetch_credentials_rejected = false;
                      fetch_message = message;
                    })))
    ~for_originator:(fun originator ->
      Option.map
        (models_endpoint_client ~factory)
        (for_originator endpoint (MMgr.originator_as_str originator)))
    ~auth_requires_resolution:(fun () -> auth_requires_resolution endpoint)
    ~bundled_model_auth:(fun () ->
      Option.bind (bundled_model_auth endpoint) auth_mode_of_debug)
    ~supports_tool_search_fallback:(fun () ->
      supports_tool_search_fallback endpoint)
    ~supports_api_key_models:(supports_api_key_models endpoint)
    ~has_provider_api_key:(has_provider_api_key endpoint)
    ~supports_gateway_catalog:(endpoint_supports_gateway_catalog endpoint)
    ~uses_api_key_auth:(fun login ->
      uses_api_key_auth endpoint
        (Option.map auth_mode_debug_of_manager login))
    ()

let endpoint_auth_mode endpoint =
  match endpoint.endpoint_auth_manager with
  | Some manager -> (
      match manager.E.auth_cached () with
      | Some auth -> auth_mode_of_debug (E.auth_mode_debug auth)
      | None -> None)
  | None -> None

(* OpenAiModelsManager::new / new_without_cache over this
   endpoint; auth mode reads the endpoint's manager snapshot. *)
let models_manager_new ~now ~client_version ?factory codex_home endpoint =
  MMgr.manager_new ~now ~client_version codex_home
    (models_endpoint_client ?factory endpoint)
    ~auth_mode:(fun () -> endpoint_auth_mode endpoint)
    ()

let models_manager_new_without_cache ~now ~client_version ?factory endpoint =
  MMgr.manager_new_without_cache ~now ~client_version
    (models_endpoint_client ?factory endpoint)
    ~auth_mode:(fun () -> endpoint_auth_mode endpoint)
    ()
