(* Provider unit-test surface, round twenty-six model-provider
   runtime/gateway remainder, second registry file
   (runtime_auth_tests.rs 5, shared_state_tests.rs 9,
   amazon_bedrock/credential_export_tests.rs 3,
   tests/runtime_catalog.rs 1; harness and first eighteen
   cases in codex_provider_model_provider_runtime_unit_surface).
   Synthetic values only. *)

include Codex_provider_model_provider_runtime_unit_surface

let registry_count = 18

(* ---------- runtime_auth_tests.rs ---------- *)

let probe_explicit_keys_commands_shared_runtime () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let host = api_key_host home "ambient-key" in
      let registrar = make_registrar () in
      let literal =
        {
          (Info.create_openai_provider ~version:"0.0.0" None) with
          Info.experimental_bearer_token = Some "literal-key";
          requires_openai_auth = false;
        }
      in
      let commanded =
        {
          (Info.create_openai_provider ~version:"0.0.0" None) with
          Info.auth =
            Some
              {
                Info.auth_command = "sh";
                auth_args = [ "-c"; "printf command-key" ];
                auth_timeout_ms = Some 5000L;
                auth_refresh_interval_ms = Some 300000L;
                auth_cwd = Some home;
              };
          requires_openai_auth = false;
        }
      in
      List.for_all
        (fun (info, key) ->
          let runtime_ids = ref [] in
          List.for_all
            (fun _ ->
              let provider =
                configured ~select_runtime:(select_runtime registrar mode)
                  ~runtime:(dummy_selection mode, mode) info (Some host)
              in
              match C.provider_request_auth provider None with
              | Ok resolved -> (
                  (match resolved.E.runtime with
                  | Some selected ->
                      runtime_ids := selected.E.runtime_id :: !runtime_ids;
                      token_of_m_auth selected.E.runtime_credential = Some key
                      &&
                      (match resolved.E.auth.E.apply_auth_headers [] with
                      | Ok headers -> (
                          match mode with
                          | E.Dual_header ->
                              header headers "authorization"
                              = Some ("Bearer " ^ key)
                              && header headers "x-openai-agent-assertion"
                                 <> None
                          | E.Assertion_only ->
                              (match header headers "authorization" with
                               | Some value ->
                                   contains value "AgentAssertion "
                               | None -> false)
                              && header headers "x-openai-agent-assertion"
                                 = None)
                      | Error _ -> false)
                  | None -> false))
              | Error _ -> false)
            [ 1; 2 ]
          && List.length !runtime_ids = 2
          && List.hd !runtime_ids = List.nth !runtime_ids 1)
        [ (literal, "literal-key"); (commanded, "command-key") ]
      && List.map fst !(registrar.reg_requests)
         = [ "literal-key"; "command-key" ]
      &&
      let custom =
        configured ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode)
          { literal with Info.base_url = Some "https://provider.example/v1" }
          (Some host)
      in
      (match C.provider_request_auth custom None with
       | Ok resolved ->
           resolved.E.runtime = None
           &&
           (match resolved.E.auth.E.apply_auth_headers [] with
            | Ok headers ->
                header headers "authorization" = Some "Bearer literal-key"
                && header headers "x-openai-agent-assertion" = None
            | Error _ -> false)
       | Error _ -> false)
      && List.length !(registrar.reg_requests) = 2)
    [ E.Dual_header; E.Assertion_only ]

let probe_explicit_key_project_scope () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let host = api_key_host home "ambient-key" in
      let registrar =
        make_registrar
          ~actor_headers:
            [ ("openai-organization", "org-a");
              ("openai-project", "proj-selected") ]
          ~runtime_id:"rai-selected" ()
      in
      let info =
        {
          (Info.create_openai_provider ~version:"0.0.0" None) with
          Info.experimental_bearer_token = Some "selected-key";
          http_headers = Some [ ("openai-project", "proj-selected") ];
          requires_openai_auth = false;
        }
      in
      let provider =
        configured ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode) info (Some host)
      in
      match C.provider_request_auth provider None with
      | Ok resolved -> (
          match resolved.E.runtime with
          | Some selected ->
              token_of_m_auth selected.E.runtime_credential
              = Some "selected-key"
              && header selected.E.runtime_actor_headers "openai-project"
                 = Some "proj-selected"
              && !(registrar.reg_requests)
                 = [ ("selected-key", Some "proj-selected") ]
          | None -> false)
      | Error _ -> false)
    [ E.Dual_header; E.Assertion_only ]

let probe_bedrock_independent_runtime () =
  let home = fresh_home () in
  let send _ = Error "no network" in
  let bedrock_auth =
    MG.Auth_bedrock_api_key { A.api_key = "bedrock-key"; region = "us-east-1" }
  in
  let host = host_manager (manager_for_auth home send bedrock_auth) in
  let registrar = make_registrar () in
  let bedrock_info = Info.create_amazon_bedrock_provider None in
  let bedrock =
    BG.amazon_bedrock_provider_new ~getenv:empty_env bedrock_info (Some host)
  in
  let bedrock_headers () =
    match BG.bedrock_api_auth bedrock with
    | Ok (`Bedrock provider) ->
        BG.bedrock_auth_provider_add_headers provider []
    | Ok (`Configured auth) -> auth.E.add_auth_headers []
    | Error _ -> Error (E.Auth_build "bedrock auth failed")
  in
  (match bedrock_headers () with
   | Ok headers ->
       header headers "authorization" = Some "Bearer bedrock-key"
       && header headers "x-openai-agent-assertion" = None
   | Error _ -> false)
  && !(registrar.reg_requests) = []
  &&
  let openai =
    configured ~select_runtime:(select_runtime registrar E.Dual_header)
      ~runtime:(dummy_selection E.Dual_header, E.Dual_header)
      {
        (Info.create_openai_provider ~version:"0.0.0" None) with
        Info.experimental_bearer_token = Some "openai-key";
      }
      (Some host)
  in
  (match C.provider_api_auth openai with
   | Ok auth -> (
       match auth.E.apply_auth_headers [] with
       | Ok headers ->
           header headers "authorization" = Some "Bearer openai-key"
           && header headers "x-openai-agent-assertion" <> None
       | Error _ -> false)
   | Error _ -> false)
  &&
  (match bedrock_headers () with
   | Ok headers ->
       header headers "authorization" = Some "Bearer bedrock-key"
       && header headers "x-openai-agent-assertion" = None
   | Error _ -> false)
  && List.map fst !(registrar.reg_requests) = [ "openai-key" ]

let probe_runtime_denial_scoped_openai () =
  let home = fresh_home () in
  let host = api_key_host home "actor-key" in
  let registrar = make_registrar () in
  List.for_all
    (fun (url, has_runtime) ->
      let provider =
        configured ~select_runtime:(select_runtime registrar E.Assertion_only)
          ~runtime:(dummy_selection E.Assertion_only, E.Assertion_only)
          (Info.create_openai_provider ~version:"0.0.0" (Some url))
          (Some host)
      in
      List.for_all
        (fun code ->
          let body =
            J.to_string
              (J.obj [ ("error", J.obj [ ("code", J.str code) ]) ])
          in
          provider.C.is_recoverable_auth_error (Some 401) (Some body) None
          = ((not has_runtime) || code = "token_expired"))
        [ "invalid_agent_instance_assertion"; "token_expired" ])
    [ ("https://api.openai.com/v1", true); ("https://provider.example/v1", false) ]

let probe_permanent_runtime_refresh_sign_in () =
  List.for_all
    (fun mode ->
      List.for_all
        (fun last_refresh ->
          let home = fresh_home () in
          let token = chatgpt_jwt "user-a" "workspace-a" in
          let provenance =
            Some
              {
                A.issuer = "https://issuer.example";
                client_id = "runtime-refresh-test";
              }
          in
          let initial =
            make_tokens ~id_jwt:token ~account:(Some "workspace-a") ~provenance
              "initial-token" "revoked-refresh-token"
          in
          let oauth_requests = ref 0 in
          let send, _ =
            capturing_send (fun _ ->
                incr oauth_requests;
                json_response 400
                  "{\"error\":{\"code\":\"refresh_token_invalidated\"}}")
          in
          let getenv name =
            if name = A.refresh_token_url_override_env_var then
              Some "https://issuer.example/oauth/token"
            else None
          in
          let ms = manager_of home send getenv in
          save_doc home (doc_of ~last_refresh:(Some last_refresh) initial)
          = Ok ()
          && (ignore (MS.reload ms); true)
          &&
          let original = MS.auth_cached ms in
          let host = host_manager ms in
          (* Registration with the initial credential is denied;
             recovery refreshes and the permanent failure surfaces
             as the sign-in error, cached for later requests. *)
          let select info manager destination =
            match select_runtime (make_registrar ()) mode info manager destination with
            | Error _ as e -> e
            | Ok _ -> (
                match MS.refresh_token_from_authority ms with
                | Ok () -> Error "registration should be denied"
                | Error (MG.Refresh_permanent failure) ->
                    Error ("RefreshTokenFailed: " ^ failure.A.message)
                | Error _ -> Error "transient refresh failure")
          in
          let provider =
            configured ~select_runtime:select
              ~runtime:(dummy_selection mode, mode)
              (Info.create_openai_provider ~version:"0.0.0" None)
              (Some host)
          in
          List.for_all
            (fun _ ->
              match C.provider_request_auth provider None with
              | Error message -> contains message "RefreshTokenFailed"
              | Ok _ -> false)
            [ 1; 2 ]
          && !oauth_requests = 1
          &&
          match original with
          | Some auth -> (
              match MS.refresh_failure_for_auth ms auth with
              | Some failure -> failure.A.reason = A.Revoked
              | None -> false)
          | None -> false)
        [ now -. (365.0 *. day); now +. (365.0 *. day) ])
    [ E.Dual_header; E.Assertion_only ]

(* ---------- shared_state_tests.rs ---------- *)

let probe_gateway_credentials_accompany () =
  let home = fresh_home () in
  List.for_all
    (fun delivery ->
      let settings = gateway_settings ~delivery () in
      let info =
        gateway_info ~delivery "https://gateway.example.test"
      in
      let fixture =
        gateway_fixture ~home ~settings (fun _ -> Error "no token request")
      in
      seed_gateway fixture "gateway-token" (Some "refresh-secret")
        (Some far_future);
      let primary =
        let send _ = Error "no network" in
        host_manager
          (manager_for_auth home send
             (MG.Auth_headers
                [
                  ("authorization", "Bearer primary-token");
                  ("chatgpt-account-id", "account");
                ]))
      in
      (* Shared session: the same session object serves inference
         and catalog through the weak shared cache. *)
      let shared = E.shared_state_new () in
      let session_for _settings _owner =
        Ok
          (E.shared_gateway_oauth_session shared
             ~config_key:fixture.gw_session.E.session_id
             ~runtime_key:home (fun () -> fixture.gw_session))
      in
      let provider =
        configured ~gateway_session_for:session_for info (Some primary)
      in
      (match C.provider_gateway_auth_manager provider with
       | Ok (Some gateway) -> (
           match E.gateway_oauth_sessions gateway with
           | [ session ] -> session == fixture.gw_session
           | _ -> false)
       | _ -> false)
      &&
      let name, value =
        match delivery with
        | Info.Header _ -> ("x-gateway-auth", "Bearer gateway-token")
        | Info.Cookie _ -> ("cookie", "gateway_session=gateway-token")
      in
      let expected_ok headers =
        header headers "authorization" = Some "Bearer primary-token"
        && header headers "chatgpt-account-id" = Some "account"
        && header headers name = Some value
        && List.length headers = 3
      in
      (match C.provider_request_provider_and_auth provider None ~version:"0.0.0" with
       | Ok (_api, resolved) ->
           (match E.to_auth_headers resolved.E.auth with
            | Ok headers -> expected_ok headers
            | Error _ -> false)
           &&
           (match resolved.E.auth.E.apply_auth_headers [] with
            | Ok headers -> expected_ok headers
            | Error _ -> false)
       | Error _ -> false)
      &&
      let scope =
        {
          E.agent_identity_policy = M.Jwt_only;
          session_source = "cli";
          agent_identity_session_fallback = E.fallback_new ();
        }
      in
      (match C.provider_api_auth_for_scope provider scope with
       | Ok resolved -> (
           match resolved.E.auth.E.apply_auth_headers [] with
           | Ok headers -> expected_ok headers
           | Error _ -> false)
       | Error _ -> false)
      &&
      (* Models and responses requests carry both credentials. *)
      let transport, captured =
        catalog_transport (fun req ->
            if contains req.AEP.url "/models" then
              Ok { AEP.status = 200; headers = []; body = models_body [] }
            else
              Ok
                {
                  AEP.status = 200;
                  headers = [ ("content-type", "text/event-stream") ];
                  body =
                    "data: {\"type\":\"response.completed\",\"response\":{\"id\":\"r\"}}\n\n";
                })
      in
      let endpoint =
        endpoint_for ~transport
          ~gateway:
            (match C.provider_gateway_auth_manager provider with
             | Ok (Some gateway) -> Some (Ok gateway)
             | _ -> None)
          info (Some primary)
      in
      (match EP.list_models endpoint "test" "factory" with
       | Ok _ -> true
       | Error _ -> false)
      &&
      (match C.provider_api_auth provider with
       | Ok auth -> (
           match auth.E.apply_auth_headers [] with
           | Ok headers ->
               let req : AEP.request =
                 {
                   AEP.meth = "POST";
                   url = "https://gateway.example.test/responses";
                   headers;
                   body = None;
                   compression = AEP.Compression_none;
                   timeout_ms = None;
                   response_body_limit_bytes = None;
                 }
               in
               (match transport.AEP.execute req with
                | Ok resp -> resp.AEP.status = 200
                | Error _ -> false)
           | Error _ -> false)
       | Error _ -> false)
      && List.length !captured = 2
      && List.for_all
           (fun req ->
             header req.cat_headers "authorization"
             = Some "Bearer primary-token"
             && header req.cat_headers name = Some value)
           !captured)
    [
      Info.Header { name = "x-gateway-auth"; scheme = "Bearer" };
      Info.Cookie { name = "gateway_session" };
    ]

let probe_gateway_preserves_runtime_collisions () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let settings = gateway_settings () in
      let info = gateway_info "https://api.openai.com/v1" in
      let fixture =
        gateway_fixture ~home ~settings (fun _ -> Error "no token request")
      in
      seed_gateway fixture "gateway-token" None (Some far_future);
      let primary = api_key_host home "primary-token" in
      let registrar = make_registrar () in
      let provider =
        configured ~gateway_session_for:(gateway_session_for fixture)
          ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode) info (Some primary)
      in
      match C.provider_api_auth provider with
      | Error _ -> false
      | Ok auth ->
          let stale =
            [
              ("authorization", "Bearer stale");
              ("x-openai-agent-assertion", "stale");
              ("chatgpt-account-id", "stale");
              ("x-caller", "retained");
            ]
          in
          (match auth.E.apply_auth_headers stale with
           | Ok headers ->
               header headers "x-gateway-auth" = Some "Bearer gateway-token"
               && header headers "x-caller" = Some "retained"
               && header headers "chatgpt-account-id" = None
               &&
               (match mode with
                | E.Dual_header ->
                    header headers "authorization"
                    = Some "Bearer primary-token"
                    && header headers "x-openai-agent-assertion" <> Some "stale"
                | E.Assertion_only ->
                    header headers "x-openai-agent-assertion" = None
                    &&
                    (match header headers "authorization" with
                     | Some value -> contains value "AgentAssertion 1."
                     | None -> false))
           | Error _ -> false)
          &&
          (* A fresh proof is minted per apply. *)
          (match
             ( auth.E.apply_auth_headers stale,
               auth.E.apply_auth_headers stale )
           with
           | Ok first, Ok second ->
               let proof headers =
                 match mode with
                 | E.Dual_header ->
                     header headers "x-openai-agent-assertion"
                 | E.Assertion_only -> header headers "authorization"
               in
               proof first <> proof second
           | _ -> false)
          &&
          let collision = ("x-gateway-auth", "caller-token") :: stale in
          (match auth.E.apply_auth_headers collision with
           | Error _ -> true
           | Ok _ -> false)
          && List.length !(registrar.reg_requests) = 1)
    [ E.Dual_header; E.Assertion_only ]

let probe_gateway_refresh_preserves_primary () =
  List.for_all
    (fun succeeds ->
      let home = fresh_home () in
      let token_url =
        "https://gateway.example.test/token?credential=query-secret"
      in
      let settings = gateway_settings ~token_url ~client_id:"client" () in
      let info =
        gateway_info ~token_url ~client_id:"client"
          "https://gateway.example.test"
      in
      let fixture =
        gateway_fixture ~home ~settings (fun _req ->
            if succeeds then
              json_response 200
                "{\"access_token\":\"rotated-token\",\"expires_in\":3600}"
            else
              json_response 500
                (J.to_string
                   (J.obj
                      [
                        ("error", J.str "server_error");
                        ( "error_description",
                          J.str
                            ("query-secret "
                            ^ String.concat ""
                                (List.init 4000 (fun _ -> "sensitive "))) );
                      ])))
      in
      seed_gateway fixture "expired" (Some "refresh-secret") (Some 0L);
      let primary = api_key_host home "primary-token" in
      let provider =
        configured ~gateway_session_for:(gateway_session_for fixture) info
          (Some primary)
      in
      let result = C.provider_api_auth provider in
      (if succeeds then
         match result with
         | Ok auth -> (
             match auth.E.apply_auth_headers [] with
             | Ok headers ->
                 header headers "authorization" = Some "Bearer primary-token"
                 && header headers "x-gateway-auth"
                    = Some "Bearer rotated-token"
                 && List.length headers = 2
             | Error _ -> false)
         | Error _ -> false
       else
         match result with
         | Error message ->
             message
             = "Gateway OAuth authentication failed; check the gateway \
                configuration and credential store."
             && not (contains message "query-secret")
         | Ok _ -> false)
      &&
      (match (primary : E.auth_manager).E.auth_cached () with
       | Some auth -> token_of_m_auth auth = Some "primary-token"
       | None -> false)
      &&
      match !(fixture.gw_requests) with
      | [ req ] ->
          header req.cap_headers "authorization" = None
          && header req.cap_headers "x-gateway-auth" = None
          &&
          let params =
            U.decode_query (Option.value req.cap_body ~default:"")
            |> List.sort compare
          in
          params
          = [
              ("client_id", "client");
              ("grant_type", "refresh_token");
              ("refresh_token", "refresh-secret");
            ]
      | _ -> false)
    [ true; false ]

let probe_models_cache_gateway_config () =
  let home = fresh_home () in
  let primary = api_key_host home "primary-token" in
  let fetches = ref [] in
  List.for_all
    (fun resource ->
      let settings =
        gateway_settings ~resource:("https://gateway.example.test/" ^ resource)
          ~client_id:"client" ()
      in
      let info =
        {
          (gateway_info ~resource:("https://gateway.example.test/" ^ resource)
             ~client_id:"client"
             ~catalog:"https://gateway.example.test/models"
             "https://gateway.example.test")
          with
          Info.http_headers = Some [ ("x-residency", "us") ];
        }
      in
      let fixture =
        gateway_fixture ~home ~settings (fun _ -> Error "no token request")
      in
      seed_gateway fixture resource (Some "refresh-secret") (Some far_future);
      let slug = "catalog-" ^ resource in
      let transport, _captured =
        catalog_transport (fun req ->
            fetches := header req.AEP.headers "x-gateway-auth" :: !fetches;
            Ok
              {
                AEP.status = 200;
                headers = [];
                body = models_body [ slug ];
              })
      in
      (* Recreate provider and manager: first call fetches, the
         second reuses the shared disk cache for this config. *)
      List.for_all
        (fun _ ->
          let provider =
            configured ~gateway_session_for:(gateway_session_for fixture) info
              (Some primary)
          in
          let endpoint =
            endpoint_for ~transport
              ~gateway:
                (match C.provider_gateway_auth_manager provider with
                 | Ok (Some gateway) -> Some (Ok gateway)
                 | _ -> None)
              info (Some primary)
          in
          let manager =
            EP.models_manager_new ~now:(fun () -> now) ~client_version:"test"
              home endpoint
          in
          MMgr.set_api_key_model_discovery_enabled manager true;
          slugs_of_models
            (MMgr.raw_model_catalog manager Models.Online_if_uncached)
          = [ slug ])
        [ 1; 2 ]
      && List.length (List.filter (fun h -> h = Some ("Bearer " ^ resource)) !fetches)
         = 1)
    [ "first"; "second" ]

let check_models_observe_rotation separate =
  let home = fresh_home () in
  let settings = gateway_settings ~client_id:"client" () in
  let info =
    gateway_info ~client_id:"client"
      ~catalog:"https://gateway.example.test/models"
      "https://gateway.example.test"
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _req ->
        json_response 200 "{\"access_token\":\"second\",\"expires_in\":3600}")
  in
  seed_gateway fixture "first" (Some "refresh-secret") (Some far_future);
  let primary = api_key_host home "primary-token" in
  let make_provider () =
    configured ~gateway_session_for:(gateway_session_for fixture) info
      (Some primary)
  in
  let provider = make_provider () in
  let requests_provider = if separate then make_provider () else provider in
  let transport, _ =
    catalog_transport (fun req ->
        let slug =
          if header req.AEP.headers "x-gateway-auth" = Some "Bearer second"
          then "catalog-second"
          else "catalog-first"
        in
        Ok { AEP.status = 200; headers = []; body = models_body [ slug ] })
  in
  let endpoint =
    endpoint_for ~transport
      ~gateway:
        (match C.provider_gateway_auth_manager provider with
         | Ok (Some gateway) -> Some (Ok gateway)
         | _ -> None)
      info (Some primary)
  in
  let manager =
    EP.models_manager_new_without_cache ~now:(fun () -> now)
      ~client_version:"test" endpoint
  in
  MMgr.set_api_key_model_discovery_enabled manager true;
  let auth_headers token =
    match C.provider_api_auth requests_provider with
    | Ok auth -> (
        match auth.E.apply_auth_headers [] with
        | Ok headers ->
            header headers "authorization" = Some "Bearer primary-token"
            && header headers "x-gateway-auth" = Some ("Bearer " ^ token)
        | Error _ -> false)
    | Error _ -> false
  in
  auth_headers "first"
  && (ignore (MMgr.raw_model_catalog manager Models.Online); true)
  && slugs_of_models (MMgr.get_remote_models manager) = [ "catalog-first" ]
  &&
  (match GM.refresh_access_token fixture.gw_manager "first" with
   | Ok "second" -> true
   | _ -> false)
  && auth_headers "second"
  && (ignore (MMgr.raw_model_catalog manager Models.Online); true)
  && slugs_of_models (MMgr.get_remote_models manager) = [ "catalog-second" ]

let probe_models_rotation_same () = check_models_observe_rotation false
let probe_models_rotation_separate () = check_models_observe_rotation true

let probe_gateway_setup_errors () =
  let home = fresh_home () in
  let settings = gateway_settings ~client_id:"client" () in
  let info = gateway_info ~client_id:"client" "https://gateway.example.test" in
  let fixture =
    gateway_fixture ~home ~settings (fun _ -> Error "no token request")
  in
  let provider =
    configured ~gateway_session_for:(gateway_session_for fixture) info None
  in
  (match C.provider_gateway_auth_manager provider with
   | Error message ->
       message = "gateway_oauth requires auth runtime configuration"
   | Ok _ -> false)
  &&
  (match C.provider_api_auth provider with
   | Error message ->
       message = "gateway_oauth requires auth runtime configuration"
   | Ok _ -> false)
  &&
  let primary = api_key_host home "primary" in
  let transport, _ =
    catalog_transport (fun _ ->
        Ok { AEP.status = 200; headers = []; body = models_body [] })
  in
  let endpoint =
    endpoint_for ~transport
      ~gateway:(Some (Error "failed to create provider OAuth HTTP client"))
      info (Some primary)
  in
  (match EP.list_models endpoint "test" "factory" with
   | Error error ->
       EP.codex_error_to_string error
       = "failed to create provider OAuth HTTP client"
   | Ok _ -> false)
  &&
  let info =
    gateway_info ~client_id:"" "https://gateway.example.test"
  in
  let provider =
    configured ~gateway_session_for:(gateway_session_for fixture) info
      (Some primary)
  in
  (match C.provider_api_auth provider with
   | Error _ -> true
   | Ok _ -> false)
  && !(fixture.gw_requests) = []

let probe_gateway_login_required_invalidates () =
  let home = fresh_home () in
  let settings =
    gateway_settings ~client_id:"client"
      ~delivery:Info.default_gateway_delivery ()
  in
  let info =
    {
      (gateway_info ~client_id:"client"
         ~delivery:Info.default_gateway_delivery
         ~catalog:"https://gateway.example.test/catalog"
         "https://gateway.example.test")
      with
      Info.name = "Gateway";
      requires_openai_auth = false;
    }
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _req ->
        json_response 400 "{\"error\":\"invalid_grant\"}")
  in
  seed_gateway fixture "first" (Some "revoked") (Some far_future);
  let primary = api_key_host home "primary-token" in
  let provider =
    configured ~gateway_session_for:(gateway_session_for fixture) info
      (Some primary)
  in
  let bundled_slugs =
    match Models.bundled_models () with
    | Ok models -> slugs_of_models models
    | Error _ -> []
  in
  let transport, _ =
    catalog_transport (fun req ->
        if header req.AEP.headers "authorization" = Some "Bearer first" then
          Ok
            {
              AEP.status = 200;
              headers = [];
              body = models_body bundled_slugs;
            }
        else
          Error
            (AEP.Http_error
               {
                 status = 401;
                 url = Some req.AEP.url;
                 headers = Some [];
                 body = Some "";
                 retry_after_ms = None;
               }))
  in
  let make_manager () =
    let endpoint =
      endpoint_for ~transport
        ~gateway:
          (match C.provider_gateway_auth_manager provider with
           | Ok (Some gateway) -> Some (Ok gateway)
           | _ -> None)
        info (Some primary)
    in
    let manager =
      EP.models_manager_new ~now:(fun () -> now) ~client_version:"test" home
        endpoint
    in
    (* Provider factory: an explicit catalog URL is an explicit
       provider catalog with no bundled fallback. *)
    let manager =
      if info.Info.model_catalog_url <> None then
        MMgr.with_provider_catalog manager
      else manager
    in
    MMgr.set_api_key_model_discovery_enabled manager false;
    manager
  in
  let manager = make_manager () in
  slugs_of_models (MMgr.raw_model_catalog manager Models.Online)
  = bundled_slugs
  &&
  (match GM.refresh_access_token fixture.gw_manager "first" with
   | Error e -> GM.is_login_required e
   | Ok _ -> false)
  && MMgr.raw_model_catalog manager Models.Online = []
  &&
  let restarted = make_manager () in
  MMgr.raw_model_catalog restarted Models.Offline = []

let probe_gateway_login_states_stop_retries () =
  let home = fresh_home () in
  let settings = gateway_settings ~client_id:"client" () in
  let info =
    gateway_info ~client_id:"client" "https://gateway.example.test"
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _ -> Error "no token request")
  in
  let primary = api_key_host home "primary-token" in
  let provider =
    configured ~gateway_session_for:(gateway_session_for fixture) info
      (Some primary)
  in
  (match C.provider_api_auth provider with
   | Error message ->
       contains message "GatewayLoginRequired"
       && contains message "Gateway sign-in required"
   | Ok _ -> false)
  &&
  (* A browser login in progress reports login-in-progress and
     stops retries; cancelling it is Interrupted. *)
  let url_seen = ref false in
  let cancelled = ref false in
  let login =
    spawn (fun () ->
        GM.login_with_browser fixture.gw_manager
          ~cancelled:(fun () -> !cancelled)
          (fun _url -> url_seen := true))
  in
  let started = wait_until (fun () -> !url_seen) in
  let in_progress =
    match C.provider_api_auth provider with
    | Error message -> contains message "in progress"
    | Ok _ -> false
  in
  cancelled := true;
  started && in_progress
  &&
  (match join_spawn login with
   | Some (Error e) -> e.GM.kind = "Interrupted"
   | _ -> false)
  && !(fixture.gw_requests) = []

(* ---------- amazon_bedrock/credential_export_tests.rs ---------- *)

let credential_secret = "credential-export-secret"

let valid_export_output =
  "{\"AccessKeyId\":\"exported\",\"SecretAccessKey\":\"credential-export-secret\",\"SessionToken\":\"credential-export-secret\"}"

let exporter_fixture output mode =
  let dir = fresh_home () in
  let output_path = Filename.concat dir "output.json" in
  write_file output_path output;
  let script = Filename.concat dir "export.sh" in
  write_file script
    "printf 'invoked\\n' >> \"$1\"\nprintf '%s\\n' \"$4\" >&2\ncat \"$2\"\ncase \"$3\" in\n  fail) exit 7 ;;\n  wait) while :; do :; done ;;\nesac\n";
  let config : Info.credential_export_config =
    {
      Info.command = "sh";
      args =
        [
          script;
          Filename.concat dir "invocations";
          output_path;
          mode;
          credential_secret;
        ];
      timeout_ms = 5000L;
    }
  in
  (dir, BG.aws_credential_export_new config)

let invocations dir =
  let path = Filename.concat dir "invocations" in
  if Sys.file_exists path then
    String.split_on_char '\n' (read_file path)
    |> List.filter (fun line -> line <> "")
  else []

let probe_credential_output_formats () =
  let epoch = 1700000000.0 in
  let cases =
    [
      (J.obj [], 3600.0, None);
      ( J.obj [ ("SessionToken", J.Null); ("Expiration", J.Null) ],
        3600.0, None );
      ( J.obj
          [
            ("SessionToken", J.str credential_secret);
            ("Expiration", J.str "2023-11-14T23:13:20+00:00");
          ],
        3300.0, Some credential_secret );
      ( J.obj
          [
            ("SessionToken", J.str credential_secret);
            ("Expiration", J.str "2023-11-14T22:18:20Z");
          ],
        0.0, Some credential_secret );
      ( J.obj [ ("Expiration", J.str "2023-11-14T22:15:20Z") ], 0.0, None );
    ]
  in
  List.for_all
    (fun (optional, refresh_after, session_token) ->
      let credentials =
        J.obj
          ([
             ("AccessKeyId", J.str "exported");
             ("SecretAccessKey", J.str credential_secret);
           ]
          @ (match optional with J.Obj pairs -> pairs | _ -> []))
      in
      let process_output =
        match credentials with
        | J.Obj pairs -> J.obj (pairs @ [ ("Version", J.int 1) ])
        | _ -> credentials
      in
      List.for_all
        (fun output ->
          match
            BG.cached_credentials_from_output ~now:epoch (J.to_string output)
          with
          | Ok cached ->
              cached.BG.cached_keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id
              = "exported"
              && cached.BG.cached_keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_secret_access_key
                 = credential_secret
              && cached.BG.cached_keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_session_token
                 = session_token
              && cached.BG.cached_refresh_at = epoch +. refresh_after
          | Error _ -> false)
        [
          process_output;
          J.obj
            [
              ("Credentials", credentials);
              ("AssumedRoleUser", J.obj [ ("Arn", J.str "test-role") ]);
            ];
        ])
    cases
  &&
  let invalid =
    ref
      [
        ( "{\"SecretAccessKey\":\"" ^ credential_secret ^ "\"",
          "InvalidData" );
      ]
  in
  List.iter
    (fun (field, value) ->
      let base =
        [
          ("AccessKeyId", J.str "exported");
          ("SecretAccessKey", J.str credential_secret);
          ("SessionToken", J.str credential_secret);
        ]
      in
      let credentials =
        J.obj
          (match value with
           | None -> List.remove_assoc field base
           | Some value -> (field, value) :: List.remove_assoc field base)
      in
      List.iter
        (fun output -> invalid := (output, "InvalidData") :: !invalid)
        [
          J.to_string credentials;
          J.to_string (J.obj [ ("Credentials", credentials) ]);
        ])
    [
      ("AccessKeyId", None);
      ("SecretAccessKey", None);
      ("AccessKeyId", Some (J.str " "));
      ("SecretAccessKey", Some (J.str " "));
      ("AccessKeyId", Some (J.arr [ J.str credential_secret ]));
      ("SecretAccessKey", Some (J.arr [ J.str credential_secret ]));
      ("SessionToken", Some (J.arr [ J.str credential_secret ]));
      ("Expiration", Some (J.arr [ J.str credential_secret ]));
      ("Expiration", Some (J.str credential_secret));
    ];
  List.iter
    (fun expiration ->
      let credentials =
        J.obj
          [
            ("AccessKeyId", J.str "exported");
            ("SecretAccessKey", J.str credential_secret);
            ("Expiration", J.str expiration);
          ]
      in
      List.iter
        (fun output -> invalid := (output, "Other") :: !invalid)
        [
          J.to_string credentials;
          J.to_string (J.obj [ ("Credentials", credentials) ]);
        ])
    [ "2023-11-14T22:13:20Z"; "2023-11-14T22:00:00Z" ];
  List.for_all
    (fun (output, expected_kind) ->
      match BG.cached_credentials_from_output ~now:epoch output with
      | Error error ->
          error.BG.io_kind = expected_kind
          && not (contains error.BG.io_message credential_secret)
      | Ok _ -> false)
    !invalid

let probe_credential_export_process_errors () =
  let oversized =
    credential_secret ^ String.make (64 * 1024) 'x'
  in
  List.for_all
    (fun (mode, output, timeout_ms, expected_kind) ->
      let dir, exporter = exporter_fixture output mode in
      let config =
        { exporter.BG.export_config with Info.timeout_ms = timeout_ms }
      in
      let config =
        match mode with
        | "missing" ->
            { config with Info.command = Filename.concat dir "missing" }
        | "relative" ->
            { config with Info.command = "./export-credentials" }
        | "normalized-relative" ->
            { config with Info.command = "scripts/." }
        | _ -> config
      in
      let exporter = BG.aws_credential_export_new config in
      match BG.credential_export_credentials exporter with
      | Error error ->
          error.BG.io_kind = expected_kind
          && not (contains error.BG.io_message credential_secret)
          && !(exporter.BG.export_cached) = None
      | Ok _ -> false)
    [
      ("missing", valid_export_output, 5000L, "NotFound");
      ("relative", valid_export_output, 5000L, "InvalidInput");
      ("normalized-relative", valid_export_output, 5000L, "InvalidInput");
      ("fail", valid_export_output, 5000L, "Other");
      ("wait", valid_export_output, 100L, "TimedOut");
      ("wait", oversized, 5000L, "InvalidData");
    ]

let probe_credential_export_cache_coalesce () =
  let output =
    valid_export_output
    ^ String.make (64 * 1024 - String.length valid_export_output) ' '
  in
  let dir, exporter = exporter_fixture output "success" in
  let first = spawn (fun () -> BG.credential_export_credentials exporter) in
  let second = spawn (fun () -> BG.credential_export_credentials exporter) in
  let keys_ok result access =
    match result with
    | Some (Ok keys) ->
        keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id = access
        && keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_secret_access_key = credential_secret
        && keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_session_token = Some credential_secret
    | _ -> false
  in
  keys_ok (join_spawn first) "exported"
  && keys_ok (join_spawn second) "exported"
  &&
  (write_file (Filename.concat dir "output.json")
     "{\"AccessKeyId\":\"rotated\",\"SecretAccessKey\":\"credential-export-secret\"}";
   true)
  && keys_ok (Some (BG.credential_export_credentials exporter)) "exported"
  &&
  (match !(exporter.BG.export_cached) with
   | Some cached ->
       exporter.BG.export_cached :=
         Some { cached with BG.cached_refresh_at = 0.0 };
       true
   | None -> false)
  &&
  (match BG.credential_export_credentials exporter with
   | Ok keys ->
       keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id = "rotated"
       && keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_session_token = None
   | Error _ -> false)
  &&
  (* Recovery under a restricted network policy never launches
     the exporter; unrestricted concurrent recoveries coalesce. *)
  let aws : Info.model_provider_aws_auth_info =
    {
      Info.profile = None;
      region = Some "us-west-2";
      credential_export = Some exporter.BG.export_config;
      auth_refresh = None;
    }
  in
  let info =
    {
      (Info.create_amazon_bedrock_provider (Some aws)) with
      Info.aws = Some aws;
    }
  in
  let controller =
    Codex_provider_http_root_tls_execution_semantics.network_policy_controller_new
      ()
  in
  let restricted =
    Codex_provider_http_root_tls_execution_semantics.controller_policy
      controller
  in
  ignore
    (Codex_provider_http_root_tls_execution_semantics.controller_publish
       controller 0L
       (Codex_provider_http_root_tls_execution_semantics.Destination_restricted
          []));
  let provider =
    {
      (BG.amazon_bedrock_provider_new ~getenv:empty_env ~policy:restricted
         info None)
      with
      BG.bedrock_credential_export = Some exporter;
    }
  in
  (match BG.bedrock_recover_from_unauthorized provider with
   | Error error ->
       BG.codex_error_to_string error
       = "Fatal error: this SDK transport is disabled by application \
          network restrictions"
   | Ok _ -> false)
  && invocations dir = [ "invoked"; "invoked" ]
  &&
  let provider =
    { provider with BG.bedrock_policy = Codex_provider_http_root_tls_execution_semantics.network_policy_unmanaged }
  in
  let first =
    spawn (fun () -> BG.bedrock_recover_from_unauthorized provider)
  in
  let second =
    spawn (fun () -> BG.bedrock_recover_from_unauthorized provider)
  in
  (match (join_spawn first, join_spawn second) with
   | Some (Ok BG.Recovered), Some (Ok BG.Recovered) -> true
   | _ -> false)
  &&
  (match BG.credential_export_credentials exporter with
   | Ok keys -> keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id = "rotated"
   | Error _ -> false)
  && invocations dir = [ "invoked"; "invoked"; "invoked" ]
  &&
  (* A queued login recovery still runs after a normal export;
     its failure leaves the cache empty. *)
  let provider =
    {
      provider with
      BG.bedrock_auth_recovery =
        Some
          (BG.aws_auth_recovery_new
             {
               Info.refresh_command = "not-aws";
               refresh_args = [];
               refresh_timeout_ms = 5000L;
             });
    }
  in
  (match !(exporter.BG.export_cached) with
   | Some cached ->
       exporter.BG.export_cached :=
         Some { cached with BG.cached_refresh_at = 0.0 }
   | None -> ());
  Mutex.lock exporter.BG.export_mutex;
  let credentials =
    spawn (fun () -> BG.credential_export_credentials exporter)
  in
  Unix.sleepf 0.05;
  let refresh =
    spawn (fun () -> BG.bedrock_recover_from_unauthorized provider)
  in
  Unix.sleepf 0.05;
  Mutex.unlock exporter.BG.export_mutex;
  (match join_spawn credentials with
   | Some (Ok keys) -> keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id = "rotated"
   | _ -> false)
  &&
  (match join_spawn refresh with
   | Some (Error _) -> true
   | _ -> false)
  && !(exporter.BG.export_cached) = None
  &&
  (* Cancellation of a refresh guard leaves the cache empty and
     releases the guard for the next caller. *)
  (match BG.credential_export_credentials exporter with
   | Ok _ -> true
   | Error _ -> false)
  &&
  match BG.credential_export_begin_refresh exporter with
  | None -> false
  | Some guard ->
      let credentials =
        spawn (fun () -> BG.credential_export_credentials exporter)
      in
      Unix.sleepf 0.05;
      BG.credential_export_refresh_drop guard;
      match join_spawn credentials with
      | Some (Ok keys) ->
          keys.Codex_provider_aws_keyring_websocket_execution_semantics.keys_access_key_id = "rotated"
      | _ -> false

(* ---------- tests/runtime_catalog.rs ---------- *)

let probe_production_catalog_runtime_isolation () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let host = api_key_host home "catalog-key" in
      let registrar = make_registrar () in
      let info = Info.create_openai_provider ~version:"0.0.0" None in
      let provider =
        configured ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode) info (Some host)
      in
      (match C.provider_request_auth provider None with
       | Ok resolved -> (
           match resolved.E.runtime with
           | Some selected -> selected.E.runtime_id = "runtime-a"
           | None -> false)
       | Error _ -> false)
      &&
      let transport, captured =
        catalog_transport (fun _ ->
            Ok
              {
                AEP.status = 200;
                headers = [];
                body = models_body [ "runtime-catalog-marker" ];
              })
      in
      let endpoint =
        endpoint_for ~transport ~runtime_auth:("runtime-a", mode)
          ~select_runtime:(select_runtime registrar mode) info (Some host)
      in
      let manager =
        EP.models_manager_new_without_cache ~now:(fun () -> now)
          ~client_version:"test" endpoint
      in
      MMgr.set_api_key_model_discovery_enabled manager true;
      let work = MMgr.for_originator manager "codex_work_cca" in
      List.for_all
        (fun manager ->
          List.mem "runtime-catalog-marker"
            (slugs_of_models (MMgr.raw_model_catalog manager Models.Online)))
        (manager :: (match work with Some work -> [ work ] | None -> []))
      && work <> None
      &&
      let other_info =
        {
          (Info.create_openai_provider ~version:"0.0.0"
             (Some "https://provider.example.test"))
          with
          Info.model_catalog_url =
            Some "https://provider.example.test/models";
        }
      in
      let other_endpoint =
        (* The provider factory drops runtime auth for a
           non-OpenAI destination: plain bearer catalog. *)
        endpoint_for ~transport other_info (Some host)
      in
      let other_manager =
        EP.models_manager_new_without_cache ~now:(fun () -> now)
          ~client_version:"test" other_endpoint
      in
      MMgr.set_api_key_model_discovery_enabled other_manager true;
      List.mem "runtime-catalog-marker"
        (slugs_of_models
           (MMgr.raw_model_catalog other_manager Models.Online))
      &&
      (* Runtime catalog requests carry a fresh proof each; the
         other provider's catalog is plain bearer. *)
      let runtime_reqs =
        List.filter
          (fun req -> contains req.cat_url "/backend-api/codex/models")
          !captured
      in
      let other_reqs =
        List.filter
          (fun req ->
            contains req.cat_url "provider.example.test/models")
          !captured
      in
      List.length runtime_reqs = 2
      && List.length other_reqs = 1
      && List.for_all
           (fun req ->
             match mode with
             | E.Dual_header ->
                 header req.cat_headers "authorization"
                 = Some "Bearer catalog-key"
                 && header req.cat_headers "x-openai-agent-assertion" <> None
             | E.Assertion_only ->
                 (match header req.cat_headers "authorization" with
                  | Some value -> contains value "AgentAssertion "
                  | None -> false))
           runtime_reqs
      &&
      (match (runtime_reqs, mode) with
       | [ first; second ], E.Dual_header ->
           header first.cat_headers "x-openai-agent-assertion"
           <> header second.cat_headers "x-openai-agent-assertion"
       | [ first; second ], E.Assertion_only ->
           header first.cat_headers "authorization"
           <> header second.cat_headers "authorization"
       | _ -> false)
      && List.exists
           (fun req -> header req.cat_headers "originator" = Some "codex_work_cca")
           runtime_reqs
      && List.for_all
           (fun req ->
             header req.cat_headers "authorization"
             = Some "Bearer catalog-key"
             && header req.cat_headers "x-openai-agent-assertion" = None)
           other_reqs)
    [ E.Dual_header; E.Assertion_only ]

let probes =
  [
    ("explicit_keys_and_commands_use_their_own_shared_runtime",
     safe probe_explicit_keys_commands_shared_runtime);
    ("explicit_provider_key_keeps_the_requested_project_scope",
     safe probe_explicit_key_project_scope);
    ("bedrock_auth_stays_independent_when_openai_runtime_auth_is_enabled",
     safe probe_bedrock_independent_runtime);
    ("runtime_denial_recovery_is_scoped_to_openai",
     safe probe_runtime_denial_scoped_openai);
    ("permanent_runtime_refresh_failure_preserves_sign_in_error",
     safe probe_permanent_runtime_refresh_sign_in);
    ("gateway_credentials_accompany_primary_auth_in_models_and_responses",
     safe probe_gateway_credentials_accompany);
    ("gateway_preserves_runtime_auth_and_rejects_header_collisions",
     safe probe_gateway_preserves_runtime_collisions);
    ("gateway_refresh_preserves_primary_auth_and_hides_issuer_errors",
     safe probe_gateway_refresh_preserves_primary);
    ("models_cache_is_reused_only_for_matching_gateway_configuration",
     safe probe_models_cache_gateway_config);
    ("models_observe_gateway_rotation_from_the_same_provider_instance",
     safe probe_models_rotation_same);
    ("models_observe_gateway_rotation_from_a_separate_provider_instance",
     safe probe_models_rotation_separate);
    ("gateway_setup_errors_are_reported_when_authentication_is_requested",
     safe probe_gateway_setup_errors);
    ("gateway_login_required_invalidates_the_last_successful_catalog",
     safe probe_gateway_login_required_invalidates);
    ("gateway_login_states_stop_request_retries",
     safe probe_gateway_login_states_stop_retries);
    ("credential_output_formats_expiration_and_sanitized_errors",
     safe probe_credential_output_formats);
    ("credential_export_process_errors_are_bounded_and_sanitized",
     safe probe_credential_export_process_errors);
    ("credential_export_reuses_cache_and_coalesces_refreshes",
     safe probe_credential_export_cache_coalesce);
    ("production_catalog_uses_runtime_auth_and_preserves_provider_isolation",
     safe probe_production_catalog_runtime_isolation);
  ]

let extra_probes =
  [
    ( "extra_gateway_login_required_never_reaches_catalog",
      safe (fun () ->
          contains
            (E.gateway_auth_error
               "Gateway sign-in required. Choose Sign in or Reconnect, then \
                retry your request")
            "GatewayLoginRequired") );
    ( "extra_runtime_denial_body_substring_is_not_terminal",
      safe (fun () ->
          not
            (C.is_runtime_auth_denial 401
               "{\"error\":{\"code\":\"token_expired\",\"message\":\"invalid_agent_instance_assertion\"}}"
               None)) );
  ]

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
  && List.for_all snd extra_probes
