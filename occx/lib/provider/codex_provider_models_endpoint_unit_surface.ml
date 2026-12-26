(* Provider unit-test surface, models-endpoint cluster
   registry.  Semantic 1:1 pins beyond the 597 cases
   registered in UNIT-TEST-VERDICT.md (denominator 1,254):
   models_endpoint_tests.rs remainder (10 of 13; tool-search
   and command-auth reporting were registered in round
   eight), models_endpoint_timeout_tests.rs (1) and
   models_originator_tests.rs (2).  Lion four-class split:
   pure semantic 2 (cold-resume dispatch-target matching),
   mock IO 11 (injected transport/builder driving the
   production endpoint, manager, originator and disk-cache
   entries; the wiremock role upstream), blocked 0,
   implementation detail 1 arm (the redirect error's Debug
   rendering has no occx counterpart; its Display redaction
   pins here).  Negative rows are permanent: a provider
   catalog redirect is rejected without forwarding
   credentials or echoing secrets, ambiguous slugs reject,
   managed residency overrides provider headers without
   mutating them, another originator's catalog is never
   served, and discovery opt-out hides fetched catalogs.
   Synthetic values only. *)

module Info = Codex_provider_info
module M = Codex_auth_modes
module A = Codex_auth
module E = Codex_provider_auth_request_execution_semantics
module C = Codex_provider_configured_provider_execution_semantics
module EP = Codex_provider_models_endpoint_execution_semantics
module MM = Codex_provider_models_manager_execution_semantics
module Models = Codex_models
module AEP = Codex_provider_api_endpoint_execution_semantics
module R = Codex_retry
module J = Codex_json

let registry_count = 13

let safe probe = try probe () with _ -> false

let contains text sub =
  let n = String.length text and m = String.length sub in
  let rec go i = i + m <= n && (String.sub text i m = sub || go (i + 1)) in
  m = 0 || go 0

let header_last headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    (List.rev headers)

let header_count headers name =
  List.length
    (List.filter
       (fun (k, _) -> String.lowercase_ascii k = String.lowercase_ascii name)
       headers)

(* Synthetic fedramp-shaped keys, as in the expansion
   registry; placeholders are substituted from that fixture. *)
let fedramp_project_key = "sk-proj-fedramp-fake"
let fedramp_service_key = "sk-svcacct-fedramp-fake"

let openai_info base_url =
  {
    (Info.create_openai_provider ~version:"1.2.3" base_url) with
    Info.env_http_headers = None;
  }

let chatgpt_dummy () =
  M.Chatgpt_auth
    {
      A.id_token =
        {
          A.email = None;
          chatgpt_plan_type = None;
          chatgpt_user_id = None;
          chatgpt_account_id = Some "account_id";
          chatgpt_account_is_fedramp = false;
          raw_jwt = "header.payload.signature";
        };
      access_token = "dummy-access-token";
      refresh_token = "dummy-refresh-token";
      oauth_provenance = None;
      login_owner_id = None;
      account_id = Some "account_id";
    }

let static_manager auth =
  let cached = ref auth in
  E.make_auth_manager ~auth_cached:(fun () -> !cached)
    ~auth:(fun () -> !cached) ()

(* External rotating auth: every auth() resolution mints the
   next token and caches it, as upstream RotatingAuth does. *)
type rotating = {
  rotating_manager : E.auth_manager;
  rotating_set_external : int -> unit;
  rotating_auth : unit -> M.codex_auth option;
}

let rotating_manager initial =
  let cached = ref (Some initial) in
  let generation = ref None in
  let resolve () =
    match !generation with
    | None -> !cached
    | Some gen ->
        generation := Some (gen + 1);
        cached :=
          Some
            (M.api_key_auth_of_key (Printf.sprintf "token-%d" gen));
        !cached
  in
  let manager =
    E.make_auth_manager ~auth_cached:(fun () -> !cached) ~auth:resolve
      ~has_external_auth:true ()
  in
  {
    rotating_manager = manager;
    rotating_set_external =
      (fun start ->
        generation := Some start;
        ignore (resolve ()));
    rotating_auth = resolve;
  }

let configured_provider info manager =
  C.create_configured_provider info manager None
    ~gateway_session_for:(fun _ _ -> Error "gateway session unavailable")
    ~workspace_routing:(fun _ ~provider_base_url:_ ~chatgpt_base_url:_
                           ~previously_routed:_ ~session:_ -> Ok None)
    ~select_runtime:(fun _ _ _ -> Error "runtime auth unavailable")

let inference_base info manager =
  match C.provider_api_provider (configured_provider info manager) with
  | Ok provider -> Some provider.R.base_url
  | Error _ -> None

let temp_counter = ref 0

let temp_home () =
  incr temp_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut12-provider-%d-%d" (Unix.getpid ())
         !temp_counter)
  in
  (try Unix.mkdir dir 0o700 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  dir

let slug_model slug = MM.model_info_from_slug slug

let listed_model slug =
  {
    (slug_model slug) with
    Models.visibility = Models.List;
    supported_in_api = true;
  }

let models_body models = J.to_string (Models.models_response_to_json models)

let bundled () = MM.bundled_models_list ()

type recorded = { meth : string; url : string; headers : AEP.headers }

(* Mock transport with sqrequest semantics: non-2xx surfaces
   as an HTTP transport error carrying status and body. *)
let recording_transport handler =
  let requests = ref [] in
  let transport =
    {
      AEP.execute =
        (fun req ->
          requests :=
            !requests
            @ [ { meth = req.AEP.meth; url = req.url; headers = req.headers } ];
          match handler req with
          | Ok resp when resp.AEP.status >= 200 && resp.AEP.status < 300 ->
              Ok resp
          | Ok resp -> Error (AEP.http_error_of_response req resp)
          | Error error -> Error error);
      stream =
        (fun _ ~deadline_ms:_ -> Error (AEP.Network_error "stream unused"));
      without_request_logging = false;
    }
  in
  (requests, transport)

let respond ?(headers = []) status body : AEP.response =
  { AEP.status; headers; body }

let builder_of transport : EP.models_transport_builder =
  {
    EP.builder_redirect_policy = EP.Default_redirect;
    builder_build =
      (fun ~factory:_ ~request_url:_ ~redirect_policy:_ -> Ok transport);
  }

let endpoint_with info manager transport =
  EP.openai_models_endpoint_new ~transport_builder:(builder_of transport)
    info manager None

let manager_without_cache endpoint =
  EP.models_manager_new_without_cache ~now:Unix.gettimeofday
    ~client_version:"0.0.0" endpoint

let manager_with_home home endpoint =
  EP.models_manager_new ~now:Unix.gettimeofday ~client_version:"0.0.0" home
    endpoint

let query_params url =
  match String.index_opt url '?' with
  | None -> []
  | Some i ->
      let query = String.sub url (i + 1) (String.length url - i - 1) in
      List.filter_map
        (fun pair ->
          match String.index_opt pair '=' with
          | Some j ->
              Some
                ( String.sub pair 0 j,
                  String.sub pair (j + 1) (String.length pair - j - 1) )
          | None -> Some (pair, ""))
        (String.split_on_char '&' query)

let url_path url =
  match String.index_opt url '?' with
  | Some i -> String.sub url 0 i
  | None -> url

(* ---------- models_endpoint_tests.rs remainder ---------- *)

let dispatch_probes =
  [
    ( "cold_resume_dispatch_target_honors_the_configured_route",
      safe (fun () ->
          let endpoint = "https://provider.test/api/models" in
          EP.catalog_dispatch_target ~expected:None endpoint
          = "unclassified"
          && List.for_all
               (fun (expected_query, request_url, target) ->
                 EP.catalog_dispatch_target
                   ~expected:(Some (endpoint ^ expected_query))
                   request_url
                 = target)
               [
                 ("", "https://provider.test/api/models?client_version=1",
                  "configured");
                 ("", "https://other.test/api/models", "other");
                 ("", "https://provider.test/models", "other");
                 ( "?deployment=team%20one",
                   "https://provider.test/api/models?client_version=1&deployment=team+one&api-version=2",
                   "configured" );
                 ("?deployment=one",
                  "https://provider.test/api/models?client_version=1", "other");
                 ( "?deployment=one",
                   "https://provider.test/api/models?deployment=two", "other" );
                 ( "?deployment=one",
                   "https://provider.test/api/models?deployment=one&deployment=two",
                   "other" );
                 ( "?route=a&route=b",
                   "https://provider.test/api/models?route=a&client_version=1&route=b",
                   "configured" );
                 ( "?route=a&route=b",
                   "https://provider.test/api/models?route=b&route=a", "other" );
                 ( "?route=a&route=b",
                   "https://provider.test/api/models?route=a&route=b&route=b",
                   "other" );
               ]) );
    ( "cold_resume_dispatch_target_handles_builder_appended_values",
      safe (fun () ->
          let info =
            {
              (openai_info (Some "https://provider.test/api")) with
              Info.query_params = Some [ ("deployment", "one") ];
            }
          in
          match C.resolve_api_provider info None with
          | Error _ -> false
          | Ok provider ->
              List.for_all
                (fun (query, expected_target) ->
                  let endpoint =
                    "https://provider.test/api/models?" ^ query
                  in
                  match
                    AEP.models_catalog_request_url provider endpoint "1"
                  with
                  | Error _ -> false
                  | Ok request_url ->
                      EP.catalog_dispatch_target ~expected:(Some endpoint)
                        request_url
                      = expected_target)
                [
                  ("deployment=one", "configured");
                  ("deployment=two", "other");
                  ("client_version=1", "configured");
                  ("client_version=2", "other");
                ]) );
  ]

let capture_builder () =
  let captured = ref None in
  let builder : EP.models_transport_builder =
    {
      EP.builder_redirect_policy = EP.Default_redirect;
      builder_build =
        (fun ~factory:_ ~request_url ~redirect_policy:_ ->
          captured := Some request_url;
          Error "transport intentionally unavailable");
    }
  in
  (captured, builder)

let routing_probes =
  [
    ( "api_key_discovery_respects_provider_routing",
      safe (fun () ->
          List.for_all
            (fun (api_key, name, base_url, models_url, inference_url) ->
              let captured, builder = capture_builder () in
              let info = { (openai_info base_url) with Info.name } in
              let manager =
                static_manager (Some (M.api_key_auth_of_key api_key))
              in
              let endpoint =
                EP.openai_models_endpoint_new ~transport_builder:builder info
                  (Some manager) None
              in
              let models_manager = manager_without_cache endpoint in
              MM.set_api_key_model_discovery_enabled models_manager true;
              ignore (MM.raw_model_catalog models_manager MM.Online);
              !captured
              = Option.map
                  (fun url -> url ^ "?client_version=0.0.0")
                  models_url
              && inference_base info (Some manager) = Some inference_url)
            [
              ( "test-api-key", "OpenAI", None,
                Some "https://chatgpt.com/backend-api/codex/models",
                "https://api.openai.com/v1" );
              ( "test-api-key", "OpenAI", Some "https://example.com/codex",
                None, "https://example.com/codex" );
              ( "test-api-key", "Azure",
                Some "https://example.openai.azure.com/openai/v1",
                Some "https://example.openai.azure.com/openai/v1/models",
                "https://example.openai.azure.com/openai/v1" );
              ( fedramp_project_key, "OpenAI", None,
                Some "https://gov.chatgpt.com/backend-api/codex/models",
                "https://gov.api.openai.com/v1" );
              ( fedramp_service_key, "OpenAI", None,
                Some "https://gov.chatgpt.com/backend-api/codex/models",
                "https://gov.api.openai.com/v1" );
              ( fedramp_project_key, "OpenAI",
                Some "https://example.com/codex", None,
                "https://example.com/codex" );
              ( fedramp_project_key, "Azure", None, None,
                "https://api.openai.com/v1" );
            ]) );
    ( "provider_api_key_without_endpoint_overrides_uses_codex_backend",
      safe (fun () ->
          List.for_all
            (fun (bearer, auth, models_base_url, inference_url) ->
              let captured, builder = capture_builder () in
              let info =
                {
                  (openai_info None) with
                  Info.experimental_bearer_token = Some bearer;
                }
              in
              let manager = Option.map (fun a -> static_manager (Some a)) auth in
              let endpoint =
                EP.openai_models_endpoint_new ~transport_builder:builder info
                  manager None
              in
              let models_manager = manager_without_cache endpoint in
              MM.set_api_key_model_discovery_enabled models_manager true;
              ignore (MM.raw_model_catalog models_manager MM.Online);
              !captured
              = Some (models_base_url ^ "/models?client_version=0.0.0")
              && inference_base info manager = Some inference_url)
            [
              ( "provider-key", None, Info.chatgpt_codex_base_url,
                "https://api.openai.com/v1" );
              ( "provider-key", Some (chatgpt_dummy ()),
                Info.chatgpt_codex_base_url, Info.chatgpt_codex_base_url );
              ( "provider-key",
                Some (M.api_key_auth_of_key fedramp_project_key),
                Info.chatgpt_codex_base_url, "https://api.openai.com/v1" );
              ( fedramp_project_key, None,
                "https://gov.chatgpt.com/backend-api/codex",
                "https://gov.api.openai.com/v1" );
              ( fedramp_project_key,
                Some (M.api_key_auth_of_key "legacy-ambient-key"),
                "https://gov.chatgpt.com/backend-api/codex",
                "https://gov.api.openai.com/v1" );
              ( fedramp_project_key, Some (chatgpt_dummy ()),
                "https://gov.chatgpt.com/backend-api/codex",
                "https://gov.api.openai.com/v1" );
            ]) );
  ]

let request_probes =
  [
    ( "model_request_uses_request_time_proxy_policy_and_exact_url",
      safe (fun () ->
          let requests, transport =
            recording_transport (fun _ -> Ok (respond 200 (models_body [])))
          in
          let observed = ref None in
          let builder : EP.models_transport_builder =
            {
              EP.builder_redirect_policy = EP.Default_redirect;
              builder_build =
                (fun ~factory ~request_url ~redirect_policy:_ ->
                  observed := Some (factory, request_url);
                  Ok transport);
            }
          in
          let endpoint =
            EP.openai_models_endpoint_new ~transport_builder:builder
              (openai_info (Some "https://provider.test"))
              None None
          in
          match
            EP.list_models endpoint "0.0.0" "RespectSystemProxy"
          with
          | Error _ -> false
          | Ok response ->
              response.EP.response_models = []
              && !observed
                 = Some
                     ( "RespectSystemProxy",
                       "https://provider.test/models?client_version=0.0.0" )
              && List.map (fun r -> (r.meth, r.url)) !requests
                 = [ ( "GET",
                       "https://provider.test/models?client_version=0.0.0" ) ])
    );
    ( "model_discovery_enforces_managed_residency_over_provider_headers",
      safe (fun () ->
          let requests, transport =
            recording_transport (fun _ -> Ok (respond 200 (models_body [])))
          in
          let info =
            {
              (openai_info (Some "https://provider.test")) with
              Info.http_headers =
                Some [ (Info.residency_header_name, "eu") ];
            }
          in
          let endpoint = endpoint_with info None transport in
          let result =
            Fun.protect
              ~finally:(fun () ->
                Info.set_managed_residency_requirement None)
              (fun () ->
                Info.set_managed_residency_requirement (Some Info.Us);
                EP.list_models endpoint "0.0.0" "ReqwestDefault")
          in
          match result with
          | Error _ -> false
          | Ok _ -> (
              match !requests with
              | [ request ] ->
                  header_last request.headers Info.residency_header_name
                  = Some "us"
                  && header_count request.headers Info.residency_header_name
                     = 1
                  && info.http_headers
                     = Some [ (Info.residency_header_name, "eu") ]
              | _ -> false)) );
  ]

let command_auth_info () =
  {
    (openai_info (Some "https://provider.test")) with
    Info.auth =
      Some
        {
          Info.auth_command = "print-token";
          auth_args = [];
          auth_timeout_ms = Some 5000L;
          auth_refresh_interval_ms = Some 300000L;
          auth_cwd = None;
        };
    requires_openai_auth = false;
    http_headers = Some [ (Info.residency_header_name, "us") ];
  }

let command_auth_probes =
  [
    ( "command_auth_refresh_fetches_a_catalog_for_the_current_credentials",
      safe (fun () ->
          let model = slug_model "command-auth-model" in
          let requests, transport =
            recording_transport (fun _ ->
                Ok (respond 200 (models_body [ model ])))
          in
          let rotating =
            rotating_manager (M.api_key_auth_of_key "initial")
          in
          rotating.rotating_set_external 0;
          let endpoint =
            endpoint_with (command_auth_info ())
              (Some rotating.rotating_manager) transport
          in
          let manager = manager_without_cache endpoint in
          let catalog = MM.raw_model_catalog manager MM.Online_if_uncached in
          let found =
            List.find_opt
              (fun candidate -> candidate.Models.slug = model.slug)
              catalog
          in
          let needs = MM.needs_initialization manager in
          MM.refresh_after_auth_change manager;
          let after_refresh = MM.get_remote_models manager in
          ignore (rotating.rotating_auth ());
          let after_rotation = MM.get_remote_models manager in
          let try_after_rotation = MM.try_get_remote_models manager in
          let info =
            MM.get_model_info manager model.slug
              MM.default_models_manager_config
          in
          let offline = MM.raw_model_catalog manager MM.Offline in
          let online = MM.raw_model_catalog manager MM.Online_if_uncached in
          found = Some model && needs && after_refresh = catalog
          && after_rotation = bundled ()
          && try_after_rotation = Ok (bundled ())
          && info
             = {
                 MM.model = MM.model_info_from_slug model.slug;
                 origin = MM.Synthetic_origin;
               }
          && offline = bundled () && online = catalog
          && List.map
               (fun r -> header_last r.headers "authorization")
               !requests
             = [
                 Some "Bearer token-2";
                 Some "Bearer token-5";
                 Some "Bearer token-9";
               ]) );
  ]

let explicit_catalog_probes =
  [
    ( "explicit_catalog_reuses_auth_headers_and_query_parameters",
      safe (fun () ->
          let model = listed_model "provider-model" in
          List.for_all
            (fun (auth, token, use_external) ->
              let requests, transport =
                recording_transport (fun _ ->
                    Ok (respond 200 (models_body [ model ])))
              in
              let rotating = rotating_manager auth in
              let info =
                {
                  (openai_info (Some "https://provider.test/v1")) with
                  Info.model_catalog_url =
                    Some "https://provider.test/codex/models?deployment=one";
                  query_params = Some [ ("api-version", "2026-09") ];
                  http_headers =
                    Some
                      [
                        ("x-provider-header", "preserved");
                        (Info.residency_header_name, "us");
                      ];
                }
              in
              let endpoint =
                endpoint_with info (Some rotating.rotating_manager) transport
              in
              let manager =
                MM.with_provider_catalog
                  (manager_with_home (temp_home ()) endpoint)
              in
              MM.set_api_key_model_discovery_enabled manager
                (match auth with M.Api_key_auth _ -> true | _ -> false);
              let first =
                MM.raw_model_catalog manager MM.Online_if_uncached
              in
              let second =
                MM.raw_model_catalog manager MM.Online_if_uncached
              in
              let request_ok =
                match !requests with
                | [ request ] ->
                    request.meth = "GET"
                    && url_path request.url
                       = "https://provider.test/codex/models"
                    && header_last request.headers "authorization"
                       = Some ("Bearer " ^ token)
                    && header_last request.headers "x-provider-header"
                       = Some "preserved"
                    && List.mem ("deployment", "one")
                         (query_params request.url)
                    && List.mem ("api-version", "2026-09")
                         (query_params request.url)
                | _ -> false
              in
              let external_ok =
                if not use_external then true
                else
                  let before = MM.needs_initialization manager in
                  rotating.rotating_set_external 100;
                  (not before) && MM.needs_initialization manager
              in
              first = [ model ] && second = [ model ] && request_ok
              && external_ok)
            [
              (chatgpt_dummy (), "dummy-access-token", false);
              (M.api_key_auth_of_key "test-key", "test-key", true);
              ( M.api_key_auth_of_key fedramp_project_key,
                fedramp_project_key, false );
              ( M.api_key_auth_of_key fedramp_service_key,
                fedramp_service_key, false );
            ]) );
    ( "explicit_catalog_requires_unique_nonempty_slugs",
      safe (fun () ->
          List.for_all
            (fun slugs ->
              let requests, transport =
                recording_transport (fun _ ->
                    Ok
                      (respond 200
                         (models_body (List.map slug_model slugs))))
              in
              let info =
                {
                  Info.default with
                  Info.model_catalog_url =
                    Some "https://provider.test/codex/models";
                }
              in
              let endpoint = endpoint_with info None transport in
              match EP.list_models endpoint "1.2.3" "ReqwestDefault" with
              | Ok _ -> false
              | Error error ->
                  EP.codex_error_to_string error
                  = "model catalog must contain unique, non-empty model slugs"
                  && List.length !requests = 1)
            [ [ " \t" ]; [ "private-model"; "private-model" ] ]) );
    ( "explicit_catalog_rejects_redirects_without_forwarding_provider_credentials",
      safe (fun () ->
          let destination_requests = ref 0 in
          let policy_seen = ref None in
          let requests, transport =
            recording_transport (fun _ ->
                match !policy_seen with
                | Some EP.Reject_redirect ->
                    Ok
                      (respond
                         ~headers:
                           [ ("location", "https://destination.test/codex/models") ]
                         302 "catalog-secret")
                | _ ->
                    (* A redirect-following transport would carry
                       the provider credential to the destination. *)
                    incr destination_requests;
                    Ok (respond 200 (models_body [])))
          in
          let builder : EP.models_transport_builder =
            {
              EP.builder_redirect_policy = EP.Default_redirect;
              builder_build =
                (fun ~factory:_ ~request_url:_ ~redirect_policy ->
                  policy_seen := Some redirect_policy;
                  Ok transport);
            }
          in
          let info =
            {
              Info.default with
              Info.base_url = Some "https://provider.test";
              model_catalog_url =
                Some "https://provider.test/codex/models?token=query-secret";
              experimental_bearer_token = Some "provider-secret";
            }
          in
          let endpoint =
            EP.openai_models_endpoint_new ~transport_builder:builder info
              None None
          in
          match EP.list_models endpoint "1.2.3" "ReqwestDefault" with
          | Ok _ -> false
          | Error error ->
              let message = EP.codex_error_to_string error in
              !policy_seen = Some EP.Reject_redirect
              && !destination_requests = 0
              && List.length !requests = 1
              && not (contains message "catalog-secret")
              && not (contains message "query-secret")
              && not (contains message "provider-secret")) );
  ]

let timeout_probes =
  [
    ( "catalog_deadline_returns_request_timeout",
      safe (fun () ->
          let requests, transport =
            recording_transport (fun _ ->
                Unix.sleepf 0.3;
                Ok (respond 200 (models_body [])))
          in
          let endpoint =
            endpoint_with
              (openai_info (Some "https://provider.test"))
              None transport
          in
          EP.models_refresh_timeout_seconds = 5.0
          &&
          match
            EP.list_models ~timeout_seconds:0.05 endpoint "0.0.0"
              "ReqwestDefault"
          with
          | Error EP.Request_timeout -> List.length !requests = 1
          | _ -> false) );
  ]

let originator_probes =
  [
    ( "originator_managers_share_api_key_discovery_policy",
      safe (fun () ->
          let model = listed_model "gpt-5.5" in
          let requests, transport =
            recording_transport (fun req ->
                match header_last req.AEP.headers "originator" with
                | Some ("codex_work_cca" | "chatgpt_cca") ->
                    Ok (respond 200 (models_body [ model ]))
                | _ -> Ok (respond 404 ""))
          in
          let info =
            {
              (openai_info (Some "https://provider.test")) with
              Info.model_catalog_url = Some "https://provider.test/models";
              http_headers = Some [ (Info.residency_header_name, "us") ];
            }
          in
          let manager_auth =
            static_manager (Some (M.api_key_auth_of_key "test-key"))
          in
          let endpoint = endpoint_with info (Some manager_auth) transport in
          let manager = manager_with_home (temp_home ()) endpoint in
          match MM.for_originator manager "codex_work_cca" with
          | None -> false
          | Some work ->
              let before = MM.raw_model_catalog work MM.Online in
              let no_requests = !requests = [] in
              MM.set_api_key_model_discovery_enabled manager true;
              (match MM.for_originator manager "chatgpt_cca" with
              | None -> false
              | Some chat ->
                  let children = [ work; chat ] in
                  let fetched =
                    List.map
                      (fun child ->
                        MM.raw_model_catalog child MM.Online_if_uncached)
                      children
                  in
                  MM.set_api_key_model_discovery_enabled manager false;
                  let disabled =
                    List.map
                      (fun child -> MM.raw_model_catalog child MM.Online)
                      children
                  in
                  let disabled_snapshots =
                    List.map MM.try_get_remote_models children
                  in
                  MM.set_api_key_model_discovery_enabled manager true;
                  let refetched =
                    List.map
                      (fun child ->
                        MM.raw_model_catalog child MM.Online_if_uncached)
                      children
                  in
                  before = bundled () && no_requests
                  && fetched = [ [ model ]; [ model ] ]
                  && disabled = [ bundled (); bundled () ]
                  && disabled_snapshots
                     = [ Ok (bundled ()); Ok (bundled ()) ]
                  && refetched = [ [ model ]; [ model ] ]
                  && List.map
                       (fun r -> header_last r.headers "originator")
                       !requests
                     = [ Some "codex_work_cca"; Some "chatgpt_cca" ])) );
    ( "originator_catalogs_are_isolated_and_reused_from_disk",
      safe (fun () ->
          let originators =
            [
              "provider-default";
              "codex_work_cca";
              "chatgpt_cca";
              "codex_work_web";
              "codex_work_desktop";
              "codex_work_mobile";
              "orbit_cca";
              "orbit_cca_web";
              "orbit_cca_desktop";
              "orbit_cca_mobile";
            ]
          in
          let catalog_of originator =
            [
              {
                (listed_model "gpt-5.5") with
                Models.description = Some originator;
              };
            ]
          in
          let requests, transport =
            recording_transport (fun req ->
                match header_last req.AEP.headers "originator" with
                | Some originator when List.mem originator originators ->
                    Ok
                      (respond
                         ~headers:[ ("etag", "\"" ^ originator ^ "\"") ]
                         200
                         (models_body (catalog_of originator)))
                | _ -> Ok (respond 404 ""))
          in
          let info =
            {
              (openai_info (Some "https://provider.test")) with
              Info.http_headers =
                Some
                  [
                    ("Originator", "provider-default");
                    (Info.residency_header_name, "us");
                  ];
            }
          in
          let home = temp_home () in
          let iteration () =
            let manager_auth = static_manager (Some (chatgpt_dummy ())) in
            let endpoint = endpoint_with info (Some manager_auth) transport in
            let manager = manager_with_home home endpoint in
            match
              ( MM.for_originator manager "codex_work_cca",
                MM.for_originator manager "chatgpt_cca" )
            with
            | Some work, Some chat ->
                let same_managers =
                  List.for_all
                    (fun (originator, scoped) ->
                      match MM.for_originator manager originator with
                      | Some again -> again == scoped
                      | None -> false)
                    [ ("codex_work_cca", work); ("chatgpt_cca", chat) ]
                in
                let actual =
                  [
                    MM.raw_model_catalog manager MM.Online_if_uncached;
                    MM.raw_model_catalog work MM.Online_if_uncached;
                    MM.raw_model_catalog chat MM.Online_if_uncached;
                  ]
                in
                let surface =
                  List.map
                    (fun originator ->
                      match MM.for_originator manager originator with
                      | None -> []
                      | Some scoped ->
                          let catalog =
                            MM.raw_model_catalog scoped MM.Online_if_uncached
                          in
                          MM.refresh_if_new_etag scoped
                            (MM.Catalog_etag ("\"" ^ originator ^ "\""));
                          catalog)
                    [
                      "codex_work_web";
                      "codex_work_desktop";
                      "codex_work_mobile";
                      "orbit_cca";
                      "orbit_cca_web";
                      "orbit_cca_desktop";
                      "orbit_cca_mobile";
                    ]
                in
                let unknown_rejected =
                  List.for_all
                    (fun originator ->
                      MM.for_originator manager originator = None)
                    [
                      "";
                      "unknown";
                      "codex_cli_rs";
                      "codex_vscode";
                      "chatgpt_cca_local_dev";
                    ]
                in
                same_managers && unknown_rejected
                && actual @ surface = List.map catalog_of originators
            | _ -> false
          in
          let first = iteration () in
          let second = iteration () in
          let requested_originators =
            List.filter_map
              (fun r -> header_last r.headers "originator")
              !requests
          in
          first && second
          && List.sort compare requested_originators
             = List.sort compare originators
          && Sys.file_exists (Filename.concat home "models_cache.json")
          && Sys.file_exists
               (Filename.concat home "models_cache.codex_work_cca.json")
          && Sys.file_exists
               (Filename.concat home "models_cache.chatgpt_cca.json")) );
  ]

(* Extra permanent negative probes, not counted in the
   upstream registry: access-denied invalidation must reach
   the manager through the endpoint adapter, and a missing
   env_key must fail closed instead of using the literal
   experimental bearer token. *)
let extra_probes =
  [
    ( "extra_provider_catalog_access_denied_invalidates_snapshot",
      safe (fun () ->
          let model = listed_model "provider-model" in
          let calls = ref 0 in
          let _requests, transport =
            recording_transport (fun _ ->
                incr calls;
                if !calls = 1 then Ok (respond 200 (models_body [ model ]))
                else Ok (respond 401 "catalog-secret"))
          in
          let info =
            {
              (openai_info (Some "https://provider.test/v1")) with
              Info.model_catalog_url =
                Some "https://provider.test/codex/models";
              http_headers = Some [ (Info.residency_header_name, "us") ];
            }
          in
          let manager_auth =
            static_manager (Some (M.api_key_auth_of_key "test-key"))
          in
          let endpoint = endpoint_with info (Some manager_auth) transport in
          let manager =
            MM.with_provider_catalog
              (manager_with_home (temp_home ()) endpoint)
          in
          MM.set_api_key_model_discovery_enabled manager true;
          let first = MM.raw_model_catalog manager MM.Online_if_uncached in
          let denied = MM.raw_model_catalog manager MM.Online in
          let status_preserved =
            match EP.list_models endpoint "0.0.0" "ReqwestDefault" with
            | Error (EP.Api_mapped { status = Some 401; message; _ }) ->
                not (contains message "catalog-secret")
            | _ -> false
          in
          first = [ model ] && denied = [] && status_preserved) );
    ( "extra_missing_env_key_fails_closed_without_literal_token",
      safe (fun () ->
          Sys.getenv_opt "OCCX_UT12_MISSING_ENV_KEY" = None
          &&
          let requests, transport =
            recording_transport (fun _ -> Ok (respond 200 (models_body [])))
          in
          let info =
            {
              (openai_info (Some "https://provider.test")) with
              Info.env_key = Some "OCCX_UT12_MISSING_ENV_KEY";
              experimental_bearer_token = Some "literal-secret";
            }
          in
          let endpoint = endpoint_with info None transport in
          match EP.list_models endpoint "0.0.0" "ReqwestDefault" with
          | Ok _ -> false
          | Error error ->
              let message = EP.codex_error_to_string error in
              contains message "Missing environment variable"
              && not (contains message "literal-secret")
              && !requests = []) );
  ]

let probes =
  dispatch_probes @ routing_probes @ request_probes @ command_auth_probes
  @ explicit_catalog_probes @ timeout_probes @ originator_probes

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
