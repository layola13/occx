(* Provider unit-test surface, round ten registry.  Semantic
   1:1 pins beyond the 547 cases registered in
   UNIT-TEST-VERDICT.md (denominator 1,254):
   backend-client client_request_tests.rs (12),
   client/runtime_auth_tests.rs (7) and chatgpt crate (7:
   connectors.rs merge/batch (5) +
   chatgpt_client_runtime_auth_tests.rs (2)).  This closes the
   backend-client (57) and chatgpt (7) crates.
   Lion four-class split: pure semantic 6 (fedramp claim
   gating, connector merge/batch shaping), mock IO 20
   (injected transport + registration seams driving the
   production request/runtime/helper entries, the wiremock
   role upstream), blocked 0, implementation detail 0.  The
   upstream stalled-body and post-connect proxy tests are
   pinned at the transport-classification seam (Body_timeout
   / Route_error connect), not with real sockets or timers.
   Negative rows are permanent: credentials never cross a
   redirect origin, a switched session or workspace never
   signs, invalid selectors never fall back, policy denial
   never retries, non-204 never acknowledges a delete, and
   unsupported destinations reject before registration.
   Synthetic values only. *)

module Q = Codex_backend_request_runtime
module K = Codex_connectors
module J = Codex_json
module E = Codex_encoding_utilities
module RC = Codex_remote_control

let registry_count = 26

let safe probe = try probe () with _ -> false

let header headers name =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else None)
    headers

let contains text sub =
  let n = String.length text and m = String.length sub in
  let rec go i = i + m <= n && (String.sub text i m = sub || go (i + 1)) in
  go 0

let ends_with text suffix =
  let n = String.length text and m = String.length suffix in
  n >= m && String.sub text (n - m) m = suffix

let resp ?(headers = []) status body =
  {
    Q.status;
    resp_headers = headers;
    content_type = "application/json";
    body;
  }

let mock handler =
  let requests = ref [] in
  let send request =
    requests := !requests @ [ request ];
    handler request
  in
  (requests, send)

let ok body = Ok (resp 200 body)

let jwt claims = "e30." ^ E.base64url_encode claims ^ ".sig"

let fedramp_token =
  jwt {|{"https://api.openai.com/auth":{"chatgpt_account_is_fedramp":true}}|}

let credential ?session_id ?account_id token =
  { Q.token; session_id; account_id }

(* Registration seam: platform actor for the requested org
   (default org-a), chatgpt actor when account-bound. *)
let platform_manager ?(deny_default = false) () =
  let registrations = ref [] in
  let counter = ref 0 in
  let manager =
    Q.make_runtime_manager
      ~register:(fun ~organization_id ~project_id:_ ->
        registrations := !registrations @ [ organization_id ];
        if deny_default && organization_id <> Some "org-b" then
          Error "registration denied"
        else
          let org = Option.value organization_id ~default:"org-a" in
          Ok
            {
              Q.runtime_id = "runtime-" ^ org;
              actor =
                Codex_runtime_auth.Platform_actor
                  { organization_id = org; project_id = None };
            })
      ~sign:(fun ~runtime_id credential ->
        incr counter;
        Printf.sprintf "proof-%s-%d-%s" runtime_id !counter credential.Q.token)
  in
  (manager, registrations)

let chatgpt_manager () =
  let registrations = ref 0 in
  let counter = ref 0 in
  let manager =
    Q.make_runtime_manager
      ~register:(fun ~organization_id:_ ~project_id:_ ->
        incr registrations;
        Ok
          {
            Q.runtime_id = "runtime-chatgpt";
            actor =
              Codex_runtime_auth.Chatgpt_actor
                { account_id = "workspace-a"; user_id = Some "user-a" };
          })
      ~sign:(fun ~runtime_id _credential ->
        incr counter;
        Printf.sprintf "proof-%s-%d" runtime_id !counter)
  in
  (manager, registrations)

let selected_client ~base_url ~factory ~send ~manager ~mode cred =
  Q.from_auth_with_selected_runtime ~base_url ~factory ~send ~manager ~mode
    ~credential_source:(fun () -> cred) ~initial_credential:cred
    ~selector_headers:[]

let probes =
  [
    (* ---- client_request_tests.rs (12) ---- *)
    ( "transcribe_audio_posts_multipart_file_and_returns_text",
      safe (fun () ->
          let requests, send = mock (fun _ -> ok {|{"text":"Hello there."}|}) in
          let client =
            match
              Q.with_bearer_token
                (Q.make_client ~base_url:"https://example.test/backend-api"
                   ~factory:(Q.make_factory ()) ~send ())
                "test-token"
            with
            | Ok client -> client
            | Error _ -> failwith "bearer"
          in
          let audio = "\000\xff\x80\r\n" in
          Q.transcribe_audio client ~mime:"audio/mp4" ~bytes:audio
          = Ok "Hello there."
          &&
          match !requests with
          | [ request ] ->
              request.Q.meth = "POST"
              && ends_with request.Q.url "/backend-api/transcribe"
              && header request.Q.headers "authorization"
                 = Some "Bearer test-token"
              &&
              (match header request.Q.headers "content-type" with
               | Some content_type ->
                   let prefix = "multipart/form-data; boundary=" in
                   contains content_type prefix
                   &&
                   let boundary =
                     String.sub content_type (String.length prefix)
                       (String.length content_type - String.length prefix)
                   in
                   request.Q.body
                   = Some
                       ("--" ^ boundary
                       ^ "\r\nContent-Disposition: form-data; name=\"file\"; \
                          filename=\"audio.m4a\"\r\nContent-Type: \
                          audio/mp4\r\n\r\n" ^ audio ^ "\r\n--" ^ boundary
                       ^ "--\r\n")
               | None -> false)
          | _ -> false) );
    ( "statsig_bootstrap_uses_chatgpt_auth_and_unwraps_evaluations",
      safe (fun () ->
          let requests, send =
            mock (fun _ -> ok {|{"statsigPayload":"{\"feature_gates\":{}}"}|})
          in
          let client =
            match
              Q.with_bearer_token
                (Q.make_client ~base_url:"https://example.test/backend-api"
                   ~factory:(Q.make_factory ~redirects:Q.Reject_redirects ())
                   ~send ())
                fedramp_token
            with
            | Ok client -> Q.with_chatgpt_account_id client "test-account"
            | Error _ -> failwith "bearer"
          in
          let context =
            {
              Q.target_app = "PUBLIC-EVERYTHING-LEAKS-codex-cli";
              stable_id = "test-install";
              app_version = "1.0";
              locale = Some "en-US";
              system_name = "test-os";
              system_version = "1";
              window_type = "cli";
              brand_name = "codex";
            }
          in
          Q.statsig_bootstrap client context = Ok {|{"feature_gates":{}}|}
          &&
          (match !requests with
           | [ request ] ->
               ends_with request.Q.url "/backend-api/wham/statsig/bootstrap"
               && header request.Q.headers "authorization"
                  = Some ("Bearer " ^ fedramp_token)
               && header request.Q.headers "chatgpt-account-id"
                  = Some "test-account"
               && header request.Q.headers "x-openai-fedramp" = Some "true"
               &&
               (match request.Q.body with
                | Some body ->
                    contains body {|"target_app":"PUBLIC-EVERYTHING-LEAKS-codex-cli"|}
                    && contains body {|"stable_id":"test-install"|}
                    && contains body {|"locale":"en-US"|}
                    && contains body {|"window_type":"cli"|}
                | None -> false)
           | _ -> false)
          &&
          (* a refreshed non-fedramp token drops the routing header *)
          match Q.with_bearer_token client "test-token" with
          | Ok refreshed -> (
              match Q.headers refreshed with
              | Ok headers -> header headers "x-openai-fedramp" = None
              | Error _ -> false)
          | Error _ -> false) );
    ( "only_chatgpt_requests_validate_fedramp_claims",
      safe (fun () ->
          let token =
            jwt
              {|{"https://api.openai.com/auth":{"chatgpt_account_is_fedramp":"invalid"}}|}
          in
          let chatgpt =
            Q.make_client ~base_url:"https://chatgpt.com"
              ~factory:(Q.make_factory ())
              ~send:(fun _ -> ok "{}") ()
          in
          let custom =
            Q.for_config_endpoint ~base_url:"https://config.example.com"
              ~factory:(Q.make_factory ())
              ~send:(fun _ -> ok "{}") ()
          in
          Result.is_error (Q.with_bearer_token chatgpt token)
          && Result.is_ok (Q.with_bearer_token custom token)
          (* opaque tokens pass on the chatgpt client too *)
          && Result.is_ok (Q.with_bearer_token chatgpt "opaque-token")) );
    ( "thread_delete_request_requires_explicit_acknowledgment",
      safe (fun () ->
          List.for_all
            (fun status ->
              let requests, send = mock (fun _ -> Ok (resp status "")) in
              let client =
                match
                  Q.with_bearer_token
                    (Q.make_client
                       ~base_url:"https://example.test/backend-api"
                       ~factory:
                         (Q.make_factory ~redirects:Q.Reject_redirects ())
                       ~send ())
                    "test-token"
                with
                | Ok client -> Q.with_chatgpt_account_id client "test-account"
                | Error _ -> failwith "bearer"
              in
              let result =
                Q.record_local_thread_delete_requests client
                  ~thread_ids:[ "thread-test" ] ~user_id:"user-test"
                  ~account_id:"test-account"
              in
              let expected =
                if status = 204 then Ok ()
                else Error (Q.Delete_unexpected_status status)
              in
              result = expected
              &&
              match !requests with
              | [ request ] ->
                  ends_with request.Q.url
                    "/backend-api/codex/analytics-events/events"
                  && header request.Q.headers "authorization"
                     = Some "Bearer test-token"
                  && header request.Q.headers "chatgpt-account-id"
                     = Some "test-account"
                  &&
                  (match request.Q.body with
                   | Some body ->
                       contains body "codex_local_thread_delete_event"
                       && contains body {|"thread_id":"thread-test"|}
                       && contains body {|"user_id":"user-test"|}
                       && contains body {|"account_id":"test-account"|}
                   | None -> false)
              | _ -> false)
            [ 204; 200; 307; 422; 503 ]) );
    ( "client_preserves_supplied_factory_and_typed_policy_denial",
      safe (fun () ->
          let policy = Q.make_network_policy () in
          let requests, send = mock (fun _ -> ok "{}") in
          let client =
            Q.make_client ~base_url:"https://example.test"
              ~factory:
                (Q.make_factory ~proxy_policy:"respect_system_proxy" ~policy
                   ())
              ~send ()
          in
          Q.outbound_proxy_policy client = "respect_system_proxy"
          &&
          (match Q.get_config_bundle client with
           | Error (Q.Policy _) -> true
           | _ -> false)
          && !requests = []) );
    ( "bootstrap_gets_resolve_each_fallback_destination_and_preserve_headers",
      safe (fun () ->
          List.for_all
            (fun (base_suffix, api_prefix) ->
              let requests, send =
                mock (fun request ->
                    match request.Q.route with
                    | Q.Default_route -> Error (Q.Route_error "connect")
                    | Q.System_proxy_route _ -> ok "{}")
              in
              let resolve url =
                if contains url "config/bundle" then
                  Some "https://bundle-proxy.test"
                else if contains url "accounts/check" then
                  Some "https://accounts-proxy.test"
                else None
              in
              let factory =
                Q.make_factory ~system_proxy_fallback:true
                  ~resolve_system_proxy:resolve ()
              in
              let client =
                match
                  Q.with_auth_provider
                    (Q.make_client
                       ~base_url:("http://127.0.0.1:0" ^ base_suffix)
                       ~factory ~send ())
                    (fun () ->
                      [ ("authorization", "Bearer bootstrap-token") ])
                with
                | Ok client ->
                    Q.with_user_agent
                      (Q.with_chatgpt_account_id client "workspace-123")
                      "bootstrap-test"
                | Error _ -> failwith "provider"
              in
              Result.is_ok (Q.get_config_bundle client)
              && Result.is_ok (Q.get_accounts_check client)
              &&
              let proxied =
                List.filter
                  (fun r -> r.Q.route <> Q.Default_route)
                  !requests
              in
              List.length proxied = 2
              &&
              (match proxied with
               | [ bundle; accounts ] ->
                   bundle.Q.route
                   = Q.System_proxy_route "https://bundle-proxy.test"
                   && accounts.Q.route
                      = Q.System_proxy_route "https://accounts-proxy.test"
                   && ends_with bundle.Q.url
                        (base_suffix ^ api_prefix ^ "/config/bundle")
                   && ends_with accounts.Q.url
                        (base_suffix ^ api_prefix ^ "/accounts/check")
                   && List.for_all
                        (fun r ->
                          header r.Q.headers "authorization"
                          = Some "Bearer bootstrap-token"
                          && header r.Q.headers "chatgpt-account-id"
                             = Some "workspace-123"
                          && header r.Q.headers "user-agent"
                             = Some "bootstrap-test")
                        proxied
               | _ -> false))
            [ ("", "/api/codex"); ("/backend-api", "/wham") ]) );
    ( "bootstrap_gets_keep_default_responses_without_proxy_retry",
      safe (fun () ->
          List.for_all
            (fun status ->
              let requests, send =
                mock (fun _ -> Ok (resp status "{}"))
              in
              let client =
                Q.make_client ~base_url:"https://issuer.test"
                  ~factory:
                    (Q.make_factory ~system_proxy_fallback:true
                       ~resolve_system_proxy:(fun _ ->
                         Some "https://proxy.test")
                       ())
                  ~send ()
              in
              let bundle = Q.get_config_bundle client in
              let accounts = Q.get_accounts_check client in
              let statuses_ok =
                if status = 200 then
                  Result.is_ok bundle && Result.is_ok accounts
                else
                  (match bundle with
                   | Error e -> Q.request_error_status e = Some status
                   | Ok _ -> false)
                  &&
                  match accounts with
                  | Error e -> Q.request_error_status e = Some status
                  | Ok _ -> false
              in
              statuses_ok && List.length !requests = 2
              && List.for_all
                   (fun r -> r.Q.route = Q.Default_route)
                   !requests)
            [ 200; 401; 403; 407; 429; 503 ]) );
    ( "bootstrap_gets_honor_disabled_fallback",
      safe (fun () ->
          let requests, send =
            mock (fun request ->
                match request.Q.route with
                | Q.Default_route -> Error (Q.Route_error "connect")
                | Q.System_proxy_route _ -> ok "{}")
          in
          let client =
            Q.make_client ~base_url:"http://127.0.0.1:0"
              ~factory:
                (Q.make_factory
                   ~resolve_system_proxy:(fun _ -> Some "https://proxy.test")
                   ())
              ~send ()
          in
          Result.is_error (Q.get_config_bundle client)
          && Result.is_error (Q.get_accounts_check client)
          && List.for_all (fun r -> r.Q.route = Q.Default_route) !requests) );
    ( "bootstrap_gets_preserve_network_policy_with_fallback_enabled",
      safe (fun () ->
          let policy = Q.make_network_policy () in
          let requests, send = mock (fun _ -> ok "{}") in
          let client =
            Q.make_client ~base_url:"https://issuer.test"
              ~factory:
                (Q.make_factory ~system_proxy_fallback:true ~policy
                   ~resolve_system_proxy:(fun _ -> Some "https://proxy.test")
                   ())
              ~send ()
          in
          (match Q.get_config_bundle client with
           | Error (Q.Policy _) -> true
           | _ -> false)
          &&
          (match Q.get_accounts_check client with
           | Error (Q.Policy _) -> true
           | _ -> false)
          && !requests = []) );
    ( "bootstrap_gets_retry_post_connect_failure_with_system_proxy",
      safe (fun () ->
          List.for_all
            (fun endpoint ->
              let requests, send =
                mock (fun request ->
                    match request.Q.route with
                    | Q.Default_route -> Error (Q.Route_error "connect")
                    | Q.System_proxy_route _ -> ok "{}")
              in
              let client =
                match
                  Q.with_auth_provider
                    (Q.make_client ~base_url:"https://issuer.test"
                       ~factory:
                         (Q.make_factory ~system_proxy_fallback:true
                            ~resolve_system_proxy:(fun _ ->
                              Some "https://proxy.test")
                            ())
                       ~send ())
                    (fun () ->
                      [ ("authorization", "Bearer bootstrap-token") ])
                with
                | Ok client ->
                    Q.with_user_agent
                      (Q.with_chatgpt_account_id client "workspace-123")
                      "bootstrap-test"
                | Error _ -> failwith "provider"
              in
              let url = "https://issuer.test/api/codex/" ^ endpoint in
              Q.exec_bootstrap_get client url
              = Ok ("{}", "application/json")
              &&
              match !requests with
              | [ first; second ] ->
                  first.Q.meth = "GET" && first.Q.url = url
                  && second.Q.route
                     = Q.System_proxy_route "https://proxy.test"
                  && header second.Q.headers "authorization"
                     = Some "Bearer bootstrap-token"
                  && header second.Q.headers "chatgpt-account-id"
                     = Some "workspace-123"
                  && header second.Q.headers "user-agent"
                     = Some "bootstrap-test"
              | _ -> false)
            [ "accounts/check"; "config/bundle" ]) );
    ( "bootstrap_get_recovers_from_stalled_body_before_cloud_startup_timeout",
      safe (fun () ->
          let requests, send =
            mock (fun request ->
                match request.Q.route with
                | Q.Default_route -> Error Q.Body_timeout
                | Q.System_proxy_route _ -> ok "{}")
          in
          let client =
            Q.make_client ~base_url:"https://issuer.test"
              ~factory:
                (Q.make_factory ~system_proxy_fallback:true
                   ~resolve_system_proxy:(fun _ -> Some "https://proxy.test")
                   ())
              ~send ()
          in
          Result.is_ok (Q.get_config_bundle client)
          && List.length !requests = 2
          &&
          match !requests with
          | [ _; second ] ->
              second.Q.route = Q.System_proxy_route "https://proxy.test"
          | _ -> false) );
    ( "identity_header_errors_preserve_credential_recovery",
      safe (fun () ->
          List.for_all
            (fun (code, recoverable) ->
              let encoded =
                RC.base64_encode
                  (Printf.sprintf {|{"error":{"code":"%s"}}|} code)
              in
              let _requests, send =
                mock (fun _ ->
                    Ok
                      (resp ~headers:[ ("x-error-json", encoded) ] 401
                         {|{"detail":"Unauthorized"}|}))
              in
              let client =
                Q.make_client ~base_url:"https://issuer.test"
                  ~factory:(Q.make_factory ()) ~send ()
              in
              match Q.get_accounts_check client with
              | Error error ->
                  Q.request_error_status error = Some 401
                  && Q.request_error_is_unauthorized error = recoverable
              | Ok _ -> false)
            [ ("invalid_agent_instance_assertion", false);
              ("token_expired", true) ]) );
    (* ---- runtime_auth_tests.rs (7) ---- *)
    ( "account_runtime_auth_signs_each_request_and_strips_credentials_on_redirect",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send =
                mock (fun request ->
                    if contains request.Q.url "destination.test" then
                      ok {|{"accounts":[],"account_ordering":[]}|}
                    else if ends_with request.Q.url "/turn-costs" then
                      ok {|{"turns":[]}|}
                    else
                      Ok
                        (resp
                           ~headers:
                             [ ("location", "https://destination.test/") ]
                           307 ""))
              in
              let manager, registrations = platform_manager () in
              let cred = credential "key-a" in
              match
                selected_client ~base_url:"https://backend.test"
                  ~factory:(Q.make_factory ()) ~send ~manager ~mode cred
              with
              | Error _ -> false
              | Ok client ->
                  Result.is_ok (Q.get_accounts_check client)
                  && Result.is_ok (Q.get_accounts_check client)
                  && Result.is_error
                       (Q.get_accounts_check
                          (Q.with_chatgpt_account_id client
                             "different-workspace"))
                  &&
                  let stale =
                    [
                      ("openai-organization", "org-b");
                      ("authorization", "Bearer stale");
                      ("x-openai-agent-assertion", "stale");
                    ]
                  in
                  Result.is_ok
                    (Q.query_api_key_turn_costs_at client
                       ~url:"https://backend.test/turn-costs" ~turn_ids:[]
                       ~provider_headers:stale)
                  && Result.is_error
                       (Q.query_api_key_turn_costs_at client
                          ~url:"https://destination.test/turn-costs"
                          ~turn_ids:[] ~provider_headers:stale)
                  && List.length !registrations = 2
                  &&
                  let redirected =
                    List.filter
                      (fun r -> contains r.Q.url "destination.test")
                      !requests
                  in
                  List.length redirected = 2
                  && List.for_all
                       (fun r ->
                         header r.Q.headers "authorization" = None
                         && header r.Q.headers "x-openai-agent-assertion"
                            = None)
                       redirected
                  &&
                  let signed =
                    List.filter
                      (fun r -> not (contains r.Q.url "destination.test"))
                      !requests
                  in
                  List.length signed = 3
                  &&
                  let proofs =
                    List.map
                      (fun r ->
                        match mode with
                        | Q.Dual_header ->
                            if
                              header r.Q.headers "authorization"
                              <> Some "Bearer key-a"
                            then ""
                            else
                              Option.value
                                (header r.Q.headers
                                   "x-openai-agent-assertion")
                                ~default:""
                        | Q.Assertion_only ->
                            if
                              header r.Q.headers "x-openai-agent-assertion"
                              <> None
                            then ""
                            else
                              match header r.Q.headers "authorization" with
                              | Some value
                                when contains value "AgentAssertion " ->
                                  String.sub value 15
                                    (String.length value - 15)
                              | _ -> "")
                      signed
                  in
                  (match proofs with
                   | [ a; b; c ] ->
                       a <> "" && a <> b && b <> c && c <> "stale"
                   | _ -> false)
                  &&
                  match
                    List.find_opt
                      (fun r -> ends_with r.Q.url "/turn-costs")
                      signed
                  with
                  | Some cost ->
                      header cost.Q.headers "openai-organization"
                      = Some "org-b"
                  | None -> false)
            [ Q.Dual_header; Q.Assertion_only ]) );
    ( "client_registers_in_requested_organization_when_default_is_denied",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send = mock (fun _ -> ok {|{"turns":[]}|}) in
              let manager, registrations =
                platform_manager ~deny_default:true ()
              in
              let cred = credential "key-a" in
              let selectors = [ ("openai-organization", "org-b") ] in
              let invalid_ok =
                List.for_all
                  (fun name ->
                    Result.is_error
                      (Q.from_auth_with_selected_runtime
                         ~base_url:"https://backend.test"
                         ~factory:(Q.make_factory ()) ~send ~manager ~mode
                         ~credential_source:(fun () -> cred)
                         ~initial_credential:cred
                         ~selector_headers:
                           (selectors @ [ (name, "\xff") ])))
                  [ "openai-organization"; "openai-project" ]
              in
              invalid_ok && !registrations = []
              &&
              match
                Q.from_auth_with_selected_runtime
                  ~base_url:"https://backend.test"
                  ~factory:(Q.make_factory ()) ~send ~manager ~mode
                  ~credential_source:(fun () -> cred)
                  ~initial_credential:cred ~selector_headers:selectors
              with
              | Error _ -> false
              | Ok client ->
                  Result.is_ok
                    (Q.query_api_key_turn_costs_at client
                       ~url:"https://backend.test/turn-costs" ~turn_ids:[]
                       ~provider_headers:selectors)
                  && !registrations = [ Some "org-b" ]
                  &&
                  match !requests with
                  | [ request ] ->
                      header request.Q.headers "openai-organization"
                      = Some "org-b"
                      &&
                      (match mode with
                       | Q.Dual_header ->
                           header request.Q.headers "authorization"
                           = Some "Bearer key-a"
                           && header request.Q.headers
                                "x-openai-agent-assertion"
                              <> None
                       | Q.Assertion_only ->
                           (match header request.Q.headers "authorization" with
                            | Some value ->
                                contains value "AgentAssertion "
                            | None -> false)
                           && header request.Q.headers
                                "x-openai-agent-assertion"
                              = None)
                  | _ -> false)
            [ Q.Dual_header; Q.Assertion_only ]) );
    ( "authenticated_clients_without_redirects_return_the_redirect_response",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send =
                mock (fun _ ->
                    Ok
                      (resp
                         ~headers:
                           [ ("location", "https://destination.test/") ]
                         307 ""))
              in
              let manager, registrations = platform_manager () in
              let cred = credential "key-a" in
              let custom =
                Q.from_auth_with_runtime_without_redirects
                  ~base_url:"https://backend.test"
                  ~factory:(Q.make_factory ()) ~send
                  ~runtime:(Some (manager, mode))
                  ~credential_source:(fun () -> cred)
                  ~initial_credential:cred ~selector_headers:[]
                  ~registration_url:"https://auth.openai.com/register"
              in
              let selected =
                Q.from_auth_with_selected_runtime
                  ~base_url:"https://backend.test"
                  ~factory:
                    (Q.make_factory ~redirects:Q.Reject_redirects ())
                  ~send ~manager ~mode ~credential_source:(fun () -> cred)
                  ~initial_credential:cred ~selector_headers:[]
              in
              match (custom, selected) with
              | Ok custom, Ok selected ->
                  (match Q.get_accounts_check custom with
                   | Error e -> Q.request_error_status e = Some 307
                   | Ok _ -> false)
                  &&
                  (match Q.get_accounts_check selected with
                   | Error e -> Q.request_error_status e = Some 307
                   | Ok _ -> false)
                  && List.length !requests = 2
                  && List.for_all
                       (fun r -> not (contains r.Q.url "destination.test"))
                       !requests
                  &&
                  (* custom backend kept its bearer, no assertion;
                     selected runtime signed per mode *)
                  (match !requests with
                   | [ first; second ] ->
                       header first.Q.headers "authorization"
                       = Some "Bearer key-a"
                       && header first.Q.headers "x-openai-agent-assertion"
                          = None
                       &&
                       (match mode with
                        | Q.Dual_header ->
                            header second.Q.headers "authorization"
                            = Some "Bearer key-a"
                            && header second.Q.headers
                                 "x-openai-agent-assertion"
                               <> None
                        | Q.Assertion_only ->
                            (match
                               header second.Q.headers "authorization"
                             with
                             | Some value ->
                                 contains value "AgentAssertion "
                             | None -> false)
                            && header second.Q.headers
                                 "x-openai-agent-assertion"
                               = None)
                   | _ -> false)
                  && List.length !registrations = 1
              | _ -> false)
            [ Q.Dual_header; Q.Assertion_only ]) );
    ( "unsupported_openai_backend_rejects_runtime_auth_before_registration",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send = mock (fun _ -> ok "{}") in
              let manager, registrations = platform_manager () in
              let cred = credential "key-a" in
              Result.is_error
                (Q.from_auth_with_runtime
                   ~base_url:"https://future.openai.com/backend-api"
                   ~factory:(Q.make_factory ()) ~send
                   ~runtime:(Some (manager, mode))
                   ~credential_source:(fun () -> cred)
                   ~initial_credential:cred ~selector_headers:[]
                   ~registration_url:"https://auth.openai.com/register")
              && !registrations = [] && !requests = [])
            [ Q.Dual_header; Q.Assertion_only ]) );
    ( "custom_backend_keeps_its_credential_without_registering_a_runtime",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send = mock (fun _ -> ok {|{"turns":[]}|}) in
              let manager, registrations = platform_manager () in
              let cred = credential "custom-backend-key" in
              match
                Q.from_auth_with_runtime ~base_url:"https://backend.test"
                  ~factory:(Q.make_factory ()) ~send
                  ~runtime:(Some (manager, mode))
                  ~credential_source:(fun () -> cred)
                  ~initial_credential:cred ~selector_headers:[]
                  ~registration_url:"https://auth.openai.com/register"
              with
              | Error _ -> false
              | Ok client ->
                  Result.is_ok
                    (Q.query_api_key_turn_costs_at client
                       ~url:"https://backend.test/turn-costs" ~turn_ids:[]
                       ~provider_headers:[])
                  && !registrations = []
                  &&
                  match !requests with
                  | [ request ] ->
                      header request.Q.headers "authorization"
                      = Some "Bearer custom-backend-key"
                      && header request.Q.headers "x-openai-agent-assertion"
                         = None
                  | _ -> false)
            [ Q.Dual_header; Q.Assertion_only ]) );
    ( "reusable_runtime_client_keeps_the_selected_accounts_transport_policy",
      safe (fun () ->
          let requests, send = mock (fun _ -> ok {|{"turns":[]}|}) in
          let policy = Q.make_network_policy () in
          let published =
            Q.policy_publish policy (Q.policy_revision policy) Q.Unrestricted
          in
          let manager, registrations = platform_manager () in
          let cred = credential "key-a" in
          let factory = Q.make_factory ~policy () in
          let url = "https://backend.test/turn-costs" in
          let build () =
            selected_client ~base_url:"https://backend.test" ~factory ~send
              ~manager ~mode:Q.Assertion_only cred
          in
          published
          &&
          match build () with
          | Error _ -> false
          | Ok client ->
              Result.is_ok
                (Q.query_api_key_turn_costs_at client ~url ~turn_ids:[]
                   ~provider_headers:[])
              &&
              (Q.policy_invalidate policy;
               Q.policy_publish policy (Q.policy_revision policy)
                 Q.Unrestricted)
              &&
              (match
                 Q.query_api_key_turn_costs_at client ~url ~turn_ids:[]
                   ~provider_headers:[]
               with
               | Error (Q.Policy Q.Policy_revoked) -> true
               | _ -> false)
              &&
              match build () with
              | Error _ -> false
              | Ok fresh ->
                  Result.is_ok
                    (Q.query_api_key_turn_costs_at fresh ~url ~turn_ids:[]
                       ~provider_headers:[])
                  &&
                  (Q.policy_invalidate policy;
                   Q.policy_publish policy (Q.policy_revision policy)
                     (Q.Restricted []))
                  &&
                  (match
                     Q.query_api_key_turn_costs_at fresh ~url ~turn_ids:[]
                       ~provider_headers:
                         [ ("openai-organization", "org-b") ]
                   with
                   | Error (Q.Policy Q.Policy_destination) -> true
                   | _ -> false)
                  && List.length !requests = 2
                  && List.length !registrations = 1) );
    ( "reusable_runtime_client_refreshes_credentials_without_accepting_a_new_session",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send =
                mock (fun _ ->
                    ok
                      {|{"plan_type":"plus","rate_limit":{"allowed":true,"limit_reached":false,"primary_window":{"used_percent":0,"limit_window_seconds":300,"reset_after_seconds":60,"reset_at":2000000000}}}|})
              in
              let manager, registrations = chatgpt_manager () in
              let source =
                ref
                  (credential ~session_id:"login-a"
                     ~account_id:"workspace-a" "initial-token")
              in
              let initial = !source in
              match
                Q.from_auth_with_selected_runtime
                  ~base_url:"https://backend.test"
                  ~factory:(Q.make_factory ()) ~send ~manager ~mode
                  ~credential_source:(fun () -> !source)
                  ~initial_credential:initial ~selector_headers:[]
              with
              | Error _ -> false
              | Ok client ->
                  let client =
                    Q.with_chatgpt_account_id client "workspace-a"
                  in
                  Result.is_error
                    (Q.with_bearer_token client "replacement-bearer")
                  && Result.is_error
                       (Q.with_auth_provider client (fun () ->
                            [ ("authorization", "Bearer replacement") ]))
                  && Result.is_ok (Q.get_rate_limits client)
                  &&
                  (source :=
                     credential ~session_id:"login-a"
                       ~account_id:"workspace-a" "refreshed-token";
                   Result.is_ok (Q.get_rate_limits client))
                  && !registrations = 1
                  && List.length !requests = 2
                  &&
                  let proofs =
                    List.map2
                      (fun request expected_token ->
                        match mode with
                        | Q.Dual_header ->
                            if
                              header request.Q.headers "authorization"
                              <> Some ("Bearer " ^ expected_token)
                            then ""
                            else
                              Option.value
                                (header request.Q.headers
                                   "x-openai-agent-assertion")
                                ~default:""
                        | Q.Assertion_only -> (
                            match header request.Q.headers "authorization" with
                            | Some value
                              when contains value "AgentAssertion " ->
                                String.sub value 15
                                  (String.length value - 15)
                            | _ -> ""))
                      !requests [ "initial-token"; "refreshed-token" ]
                  in
                  (match proofs with
                   | [ a; b ] ->
                       a <> "" && a <> b && contains a "runtime-chatgpt"
                   | _ -> false)
                  &&
                  (source :=
                     credential ~session_id:"another-login"
                       ~account_id:"workspace-a" "replacement-token";
                   Result.is_error (Q.get_rate_limits client))
                  && List.length !requests = 2)
            [ Q.Dual_header; Q.Assertion_only ]) );
    (* ---- chatgpt connectors.rs (5) ---- *)
    ( "batch_app_accepts_missing_optional_metadata",
      safe (fun () ->
          let json =
            match
              J.of_string
                {|{"id":"alpha","name":"Alpha","description":"Alpha description","icon_url":null,"tools":[{"name":"search","title":"Search","description":"Search Alpha"}]}|}
            with
            | Ok json -> json
            | Error _ -> J.Null
          in
          match K.batch_app_to_metadata json with
          | Some meta ->
              meta.K.meta_id = "alpha" && meta.K.meta_name = "Alpha"
              && meta.K.meta_description = Some "Alpha description"
              && meta.K.icon_url = None && meta.K.icon_url_dark = None
              && meta.K.meta_distribution_channel = None
              &&
              (match meta.K.tool_summaries with
               | Some [ tool ] ->
                   tool.K.tool_name = "search"
                   && tool.K.title = Some "Search"
                   && tool.K.tool_description = "Search Alpha"
                   && tool.K.tool_is_enabled
                   && tool.K.disabled_reason = None
                   && not tool.K.is_read_only
               | _ -> false)
          | None -> false) );
    ( "excludes_accessible_connectors_not_in_all_when_all_loaded",
      safe (fun () ->
          let app id = K.app_info_blank id in
          let merged =
            K.merge_connectors_with_accessible [ app "alpha" ]
              [ app "alpha"; app "beta" ] true
          in
          match merged with
          | [ only ] ->
              only.K.id = "alpha" && only.K.is_accessible
              && only.K.install_url
                 = Some (K.connector_install_url "alpha" "alpha")
          | _ -> false) );
    ( "keeps_accessible_connectors_not_in_all_while_all_loading",
      safe (fun () ->
          let app id = K.app_info_blank id in
          let merged =
            K.merge_connectors_with_accessible [ app "alpha" ]
              [ app "alpha"; app "beta" ] false
          in
          List.map (fun a -> (a.K.id, a.K.is_accessible)) merged
          = [ ("alpha", true); ("beta", true) ]
          && List.for_all
               (fun a ->
                 a.K.install_url
                 = Some (K.connector_install_url a.K.id a.K.id))
               merged) );
    ( "connectors_for_plugin_apps_returns_only_requested_plugin_apps",
      safe (fun () ->
          let app id = K.app_info_blank id in
          let connectors =
            K.connectors_for_plugin_apps [ app "alpha"; app "beta" ]
              [ "gmail"; "alpha"; "gmail" ]
          in
          match connectors with
          | [ gmail; alpha ] ->
              gmail.K.id = "gmail" && not gmail.K.is_accessible
              && gmail.K.install_url
                 = Some (K.connector_install_url "gmail" "gmail")
              && alpha.K.id = "alpha" && alpha.K.install_url = None
          | _ -> false) );
    ( "connectors_for_plugin_apps_preserves_formerly_disallowed_plugin_apps",
      safe (fun () ->
          let connector_id = "asdk_app_6938a94a61d881918ef32cb999ff937c" in
          match K.connectors_for_plugin_apps [] [ connector_id ] with
          | [ only ] ->
              only.K.id = connector_id && not only.K.is_accessible
              && only.K.install_url
                 = Some (K.connector_install_url connector_id connector_id)
          | _ -> false) );
    (* ---- chatgpt_client_runtime_auth_tests.rs (2) ---- *)
    ( "helpers_use_captured_auth_and_strip_cross_origin_proofs",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let requests, send =
                mock (fun request ->
                    if contains request.Q.url "redirected.test" then
                      ok {|{"ok":true}|}
                    else if ends_with request.Q.url "/redirect" then
                      Ok
                        (resp
                           ~headers:
                             [ ("location", "https://redirected.test/") ]
                           307 "")
                    else if ends_with request.Q.url "/ps/apps/batch" then
                      ok
                        {|{"apps":[{"id":"calendar","name":"Calendar","description":"Calendar metadata"}]}|}
                    else ok {|{"ok":true}|})
              in
              let manager, registrations = chatgpt_manager () in
              let cred =
                credential ~session_id:"login-a" ~account_id:"workspace-a"
                  "actor-token"
              in
              match
                Q.chatgpt_helper_client ~base_url:"https://backend.test"
                  ~factory:(Q.make_factory ()) ~send ~manager ~mode
                  ~credential:cred
              with
              | Error _ -> false
              | Ok client ->
                  let get =
                    Q.chatgpt_helper_request client ~meth:"GET" ~path:"data"
                      ~body:None
                  in
                  let post =
                    Q.chatgpt_helper_request client ~meth:"POST" ~path:"data"
                      ~body:(Some "{}")
                  in
                  (* metadata read: bearer only, no assertion *)
                  let metadata =
                    match
                      Q.connector_runtime_gate
                        ~base_url:"https://backend.test"
                        ~registration_url:"https://auth.openai.com/register"
                        ~has_runtime:true
                    with
                    | Ok false ->
                        let plain =
                          Q.make_client ~base_url:"https://backend.test"
                            ~factory:(Q.make_factory ()) ~send ()
                        in
                        (match Q.with_bearer_token plain "actor-token" with
                         | Ok plain ->
                             let plain =
                               Q.with_chatgpt_account_id plain "workspace-a"
                             in
                             Q.chatgpt_helper_request plain ~meth:"POST"
                               ~path:"ps/apps/batch"
                               ~body:(Some {|{"app_ids":["calendar"]}|})
                         | Error message -> Error message)
                    | _ -> Error "gate"
                  in
                  let redirected =
                    Q.chatgpt_helper_request client ~meth:"GET"
                      ~path:"redirect" ~body:None
                  in
                  Result.is_ok get && get = post && Result.is_ok metadata
                  && redirected = get && !registrations = 1
                  &&
                  (match metadata with
                   | Ok json -> (
                       match J.get "apps" json with
                       | Some (J.Arr [ app ]) ->
                           J.get_string "name" app = Some "Calendar"
                       | _ -> false)
                   | Error _ -> false)
                  &&
                  let forwarded =
                    List.filter
                      (fun r -> contains r.Q.url "redirected.test")
                      !requests
                  in
                  List.length forwarded = 1
                  && List.for_all
                       (fun r ->
                         header r.Q.headers "authorization" = None
                         && header r.Q.headers "x-openai-agent-assertion"
                            = None)
                       forwarded
                  &&
                  (match
                     List.find_opt
                       (fun r -> ends_with r.Q.url "/ps/apps/batch")
                       !requests
                   with
                   | Some metadata_request ->
                       header metadata_request.Q.headers "authorization"
                       = Some "Bearer actor-token"
                       && header metadata_request.Q.headers
                            "x-openai-agent-assertion"
                          = None
                   | None -> false)
                  &&
                  let signed =
                    List.filter
                      (fun r ->
                        ends_with r.Q.url "/data"
                        || ends_with r.Q.url "/redirect")
                      !requests
                  in
                  List.length signed = 3
                  && List.for_all
                       (fun r ->
                         header r.Q.headers "chatgpt-account-id"
                         = Some "workspace-a")
                       signed
                  &&
                  let proofs =
                    List.map
                      (fun r ->
                        match mode with
                        | Q.Dual_header ->
                            if
                              header r.Q.headers "authorization"
                              <> Some "Bearer actor-token"
                            then ""
                            else
                              Option.value
                                (header r.Q.headers
                                   "x-openai-agent-assertion")
                                ~default:""
                        | Q.Assertion_only -> (
                            match header r.Q.headers "authorization" with
                            | Some value
                              when contains value "AgentAssertion " ->
                                String.sub value 15
                                  (String.length value - 15)
                            | _ -> ""))
                      signed
                  in
                  List.length (List.sort_uniq String.compare proofs) = 3
                  && not (List.mem "" proofs))
            [ Q.Dual_header; Q.Assertion_only ]) );
    ( "connector_requests_reject_unsupported_openai_destinations",
      safe (fun () ->
          List.for_all
            (fun base_url ->
              Result.is_error
                (Q.connector_runtime_gate ~base_url
                   ~registration_url:"https://auth.openai.com/register"
                   ~has_runtime:true))
            [ "http://chatgpt.com"; "https://future.openai.com/backend-api" ]
          (* supported and custom destinations pass the gate *)
          && Q.connector_runtime_gate ~base_url:"https://chatgpt.com"
               ~registration_url:"https://auth.openai.com/register"
               ~has_runtime:true
             = Ok true
          && Q.connector_runtime_gate ~base_url:"https://backend.test"
               ~registration_url:"https://auth.openai.com/register"
               ~has_runtime:true
             = Ok false) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all (fun (_, ok) -> ok) probes
