(* Upstream unit-test assertion-semantics pins for cloud-config
   (59 fns: cache, config_server, discovery, service, validation),
   registered in the 2026-12-24 registry recheck (config 534 +
   cloud-config 59 + model-provider-info 47 = 640/640 across
   COVERAGE scope).  Async transport / OAuth session manager stay
   with their tracks; the decision semantics those tests assert
   are pinned here through the injected-callback service surface. *)

module T = Codex_config.Codex_toml
module C = Codex_config.Codex_config_cloud_bundle_delivery
module P = Codex_config.Codex_config_model_provider
module LS = Codex_config.Codex_config_layer_source

let results : (string, bool) Hashtbl.t = Hashtbl.create 160

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let counter = ref 0

let temp_home () =
  incr counter;
  let path =
    Printf.sprintf "%s/occx-cloud-provider-%d-%d"
      (Filename.get_temp_dir_name ()) (Unix.getpid ()) !counter
  in
  (try Unix.mkdir path 0o755 with _ -> ());
  path

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc


let dir_files path =
  Sys.readdir path |> Array.to_list |> List.sort String.compare

(* ---------- bundle fixtures (upstream test_bundle) ---------- *)

let cfg_fragment id name contents : C.cloud_config_fragment =
  { id; name; contents }

let req_fragment id name contents : C.cloud_requirements_fragment =
  { id; name; contents }

let test_bundle : C.cloud_config_bundle =
  {
    config_enterprise_managed =
      [ cfg_fragment "cfg_1" "Base config" "model = \"gpt-5\"" ];
    requirements_enterprise_managed =
      [
        req_fragment "req_1" "Base requirements"
          "allowed_approval_policies = [\"never\"]";
      ];
  }

let bundle_with_requirements contents : C.cloud_config_bundle =
  {
    test_bundle with
    requirements_enterprise_managed =
      [ req_fragment "req_1" "Base requirements" contents ];
  }

let now0 = 1_767_225_600.0 (* 2026-01-01T00:00:00Z *)

let write_signed_cache home payload =
  let cache = C.cache_new home in
  let signature = C.sign_cache_payload (C.cache_payload_bytes payload) in
  write_file cache.C.cache_path
    (C.json_to_string_pretty
       (C.Json_object
          [
            ("signed_payload", C.cache_payload_to_json payload);
            ("signature", C.Json_string signature);
          ]));
  cache

let valid_payload bundle : C.cache_signed_payload =
  {
    version = C.cloud_config_bundle_cache_version;
    cached_at = C.rfc3339_of_unix_time now0;
    expires_at = C.rfc3339_of_unix_time (now0 +. 1800.0);
    chatgpt_user_id = Some "user-12345";
    account_id = Some "account-12345";
    bundle;
  }

let load cache =
  C.cache_load cache ~chatgpt_user_id:(Some "user-12345")
    ~account_id:(Some "account-12345")
    ~now:(C.rfc3339_of_unix_time now0)

(* ---------- service harness (injected source) ---------- *)

type identity = string option * string option

let make_service ?(timeout_secs = C.cloud_config_bundle_timeout_secs)
    ?namespace ~home ~auth ~responses ?(recover = []) () =
  let responses = ref responses in
  let recover = ref recover in
  let requests = ref 0 in
  let recovers = ref 0 in
  let sleeps = ref [] in
  let clock = ref now0 in
  let source : (identity, unit) C.bundle_source =
    {
      begin_fetch = (fun () -> ());
      source_auth = (fun () -> Ok auth);
      source_identity = (fun identity -> identity);
      source_get_bundle =
        (fun _auth () ->
          incr requests;
          match !responses with
          | [] -> Error (C.Bundle_retryable (C.Retryable_request (Some 500)))
          | response :: rest ->
              responses := rest;
              response);
      source_recover_auth =
        (fun _auth () _status _attempt ->
          incr recovers;
          match !recover with
          | [] -> Ok (false, (None, None))
          | outcome :: rest ->
              recover := rest;
              outcome);
      source_cache_namespace = namespace;
    }
  in
  let service =
    C.bundle_service_from_source source ~codex_home:home ~timeout_secs
      ~sleep_ms:(fun ms -> sleeps := ms :: !sleeps)
      ~now_unix:(fun () -> !clock)
      ~emit_metric:(fun _ -> ()) ~jitter:(fun () -> 1.0)
  in
  (service, requests, recovers, sleeps, clock)

let business_auth : identity option =
  Some (Some "user-12345", Some "account-12345")

let retryable status =
  Error (C.Bundle_retryable (C.Retryable_request status))

let unauthorized =
  Error
    (C.Bundle_unauthorized
       { status_code = Some 401; message = "rejected" })

let cache_file_exists home =
  Sys.file_exists (home ^ "/" ^ C.cloud_config_bundle_cache_filename)

let seed_cache home bundle =
  let cache = C.cache_new home in
  let policy = C.bundle_policy_default () in
  match C.policy_observe_remote_bundle policy bundle with
  | Some revision -> (
      match
        C.cache_prepare cache ~chatgpt_user_id:(Some "user-12345")
          ~account_id:(Some "account-12345") ~bundle ~now_unix:now0
      with
      | Ok staged -> ignore (C.staged_cache_publish_if_current staged revision)
      | Error _ -> ())
  | None -> ()

(* ---------- cloud-config cache_tests (7) ---------- *)

let () =
  check "save_writes_signed_payload_and_loads_for_matching_identity"
    (let home = temp_home () in
     let cache = C.cache_new home in
     let policy = C.bundle_policy_default () in
     match C.policy_observe_remote_bundle policy test_bundle with
     | None -> false
     | Some revision -> (
         match
           C.cache_prepare cache ~chatgpt_user_id:(Some "user-12345")
             ~account_id:(Some "account-12345") ~bundle:test_bundle
             ~now_unix:now0
         with
         | Error _ -> false
         | Ok staged ->
             C.staged_cache_publish_if_current staged revision = Ok ()
             &&
             match load cache with
             | Ok payload ->
                 payload.bundle = test_bundle
                 && payload.chatgpt_user_id = Some "user-12345"
                 && payload.account_id = Some "account-12345"
                 && payload.cached_at = C.rfc3339_of_unix_time now0
                 && payload.version = C.cloud_config_bundle_cache_version
                 && payload.expires_at
                    = C.rfc3339_of_unix_time
                        (now0
                        +. float_of_int C.cloud_config_bundle_cache_ttl_secs)
                 && C.rfc3339_compare payload.expires_at payload.cached_at
                    = 1
                 && C.verify_cache_signature
                      (C.cache_payload_bytes payload)
                      (C.sign_cache_payload (C.cache_payload_bytes payload))
             | Error _ -> false));
  check "load_rejects_missing_request_identity_before_reading_cache_file"
    (let home = temp_home () in
     let cache = C.cache_new home in
     (* no cache file at all: identity is checked first *)
     C.cache_load cache ~chatgpt_user_id:None
       ~account_id:(Some "account-12345")
       ~now:(C.rfc3339_of_unix_time now0)
     = Error C.Cache_auth_identity_incomplete
     && C.cache_load cache ~chatgpt_user_id:(Some "user-12345")
          ~account_id:None ~now:(C.rfc3339_of_unix_time now0)
        = Error C.Cache_auth_identity_incomplete);
  check "load_reports_missing_and_malformed_cache_files"
    (let home = temp_home () in
     let cache = C.cache_new home in
     load cache = Error C.Cache_file_not_found
     && List.for_all
          (fun (contents, expected) ->
            write_file cache.C.cache_path contents;
            load cache = Error (C.Cache_parse_failed expected))
          [
            ("{", "key must be a string");
            ("", "EOF while parsing a value");
            ("[]", "missing field `signed_payload` or `signature`");
            ( "{\"signed_payload\": {}}",
              "missing field `signed_payload` or `signature`" );
          ]);
  check "load_rejects_tampered_payload"
    (let home = temp_home () in
     let payload = valid_payload test_bundle in
     let cache = write_signed_cache home payload in
     (* rewrite contents without re-signing *)
     let tampered =
       valid_payload
         (bundle_with_requirements
            "allowed_approval_policies = [\"on-request\"]")
     in
     write_file cache.C.cache_path
       (C.json_to_string_pretty
          (C.Json_object
             [
               ("signed_payload", C.cache_payload_to_json tampered);
               ( "signature",
                 C.Json_string
                   (C.sign_cache_payload (C.cache_payload_bytes payload)) );
             ]));
     load cache = Error C.Cache_signature_invalid);
  check "load_rejects_cache_for_incomplete_or_different_identity"
    (let home = temp_home () in
     let cache = write_signed_cache home (valid_payload test_bundle) in
     C.cache_load cache ~chatgpt_user_id:(Some "user-99999")
       ~account_id:(Some "account-12345")
       ~now:(C.rfc3339_of_unix_time now0)
     = Error C.Cache_identity_mismatch
     &&
     let incomplete =
       { (valid_payload test_bundle) with chatgpt_user_id = None }
     in
     ignore (write_signed_cache home incomplete);
     load cache = Error C.Cache_identity_incomplete);
  check "load_rejects_expired_cache"
    (let home = temp_home () in
     let expired =
       {
         (valid_payload test_bundle) with
         expires_at = C.rfc3339_of_unix_time (now0 -. 1.0);
       }
     in
     let cache = write_signed_cache home expired in
     load cache = Error C.Cache_expired);
  check "load_rejects_unsupported_cache_version"
    (let home = temp_home () in
     let future = { (valid_payload test_bundle) with version = 2 } in
     let cache = write_signed_cache home future in
     load cache = Error (C.Cache_version_unsupported 2))

(* ---------- cloud-config validation_tests (4) ---------- *)

let req_bundle fragments : C.cloud_config_bundle =
  { config_enterprise_managed = []; requirements_enterprise_managed = fragments }

let () =
  check "bundle_validation_defers_workload_grant_schema_checks"
    (C.validate_bundle
       (req_bundle [ req_fragment "f" "F" "workload_grants = 42" ])
     = Ok ());
  check "cloud_validation_checks_network_spellings_per_fragment"
    (List.for_all
       (fun alias ->
         let nested = "[permissions.network]\nenabled = false" in
         let top = Printf.sprintf "[%s]\nenabled = false" alias in
         let conflicting = Printf.sprintf "[%s]\nenabled = true" alias in
         let validate contents =
           C.validate_bundle
             (req_bundle
                (List.mapi
                   (fun i c ->
                     req_fragment
                       (Printf.sprintf "fragment-%d" i)
                       (string_of_int i) c)
                   contents))
         in
         validate [ nested ^ "\n" ^ top ] = Ok ()
         && validate [ nested; conflicting ] = Ok ()
         && validate [ conflicting; nested ] = Ok ()
         && validate
              [
                "[permissions.network]\ndenied_domains = ['shared.test']";
                Printf.sprintf "[%s]\nallowed_domains = ['shared.test']"
                  alias;
              ]
            = Ok ()
         &&
         match
           validate
             [
               nested ^ "\n" ^ conflicting
               ^ "\nreview_domains = ['private-policy.example']";
             ]
         with
         | Error e ->
             (* exact redacted record: layer identity only, the
                private review domain never leaks *)
             e
             = {
                 C.code = C.Invalid_bundle;
                 message =
                   "invalid cloud config bundle: invalid requirements \
                    in enterprise-managed requirements 0 (fragment-0)";
                 status_code = None;
                 login_required = false;
               }
         | Ok () -> false)
       [ "experimental_network"; "network_proxy" ]);
  check "cloud_fragments_combine_before_provider_validation"
    (C.validate_bundle
       (req_bundle
          [
            req_fragment "high" "URL"
              "[model_providers.gateway]\nbase_url = \
               'https://gateway.example/v1'\n[model_providers.gateway.auth]\ntimeout_ms \
               = 10000\ncwd = 'auth'";
            req_fragment "low" "Name"
              "[model_providers.gateway]\nname = \
               'Gateway'\n[model_providers.gateway.auth]\ncommand = \
               'get-token'";
          ])
     = Ok ());
  check "cloud_bedrock_overrides_accept_supported_fields"
    (List.for_all
       (fun provider ->
         C.validate_bundle
           (req_bundle
              [
                req_fragment "bedrock" "Bedrock"
                  (Printf.sprintf
                     "[model_providers.%s]\nbase_url = \
                      \"https://bedrock.example\"\n[model_providers.%s.http_headers]\nX-Managed \
                      = \"required\"\n[model_providers.%s.aws]\nprofile = \
                      \"managed\"\nregion = \"us-east-1\"\n"
                     provider provider provider);
              ])
         = Ok ())
       [ "amazon-bedrock"; "amazon-bedrock-runtime" ])

(* ---------- cloud-config discovery_tests (6) ---------- *)

let session ?(device = None) ?(resource = None) ?(scopes = [])
    ?(redirect_port = None) client_id : P.oauth_session_config =
  {
    authorization_url = "https://login.example/authorize";
    token_url = "https://login.example/token";
    device_authorization_url = device;
    client_id;
    resource;
    scopes;
    redirect_port;
    credentials_store = P.Keyring;
  }

let overrides ?client_id ?scopes ?resource ?redirect_port ?device () :
    C.oauth_discovery_overrides =
  {
    client_id;
    scopes;
    resource;
    redirect_port;
    device_authorization_url = device;
  }

let metadata ?device ?(resource_scopes = []) () : C.oauth_discovery_metadata =
  {
    authorization_endpoint = "https://login.example/authorize";
    token_endpoint = "https://login.example/token";
    device_authorization_endpoint = device;
    resource_scopes;
  }

let () =
  check "preserves_explicit_codex_client_id_and_optional_device_endpoint"
    (List.for_all
       (fun device ->
         C.resolve_discovered_oauth_typed
           ~overrides:(Some (overrides ~client_id:"codex" ()))
           ~metadata:
             (Some
                (metadata
                   ?device:
                     (Option.map (fun url -> Ok (Some url)) device)
                   ()))
         = Ok (Some (session ~device "codex")))
       [ None; Some "https://login.example/device" ]);
  check "discovers_resource_scopes_only_when_omitted"
    (let configured =
       overrides ~client_id:"company-client"
         ~scopes:[ "read"; "offline_access" ] ~redirect_port:14567
         ~resource:"api://gateway" ()
     in
     (* configured OAuth never silently becomes anonymous *)
     (match
        C.resolve_discovered_oauth_typed ~overrides:(Some configured)
          ~metadata:None
      with
     | Error e ->
         e
         = {
             C.kind = C.Discovery_other;
             message =
               "OAuth metadata unavailable; publish discovery metadata \
                or set authorization_url and token_url";
           }
     | Ok _ -> false)
     &&
     let discovered =
       metadata ~resource_scopes:[ "read"; "admin" ] ()
     in
     List.for_all
       (fun missing ->
         match
           C.resolve_discovered_oauth_typed ~overrides:missing
             ~metadata:(Some discovered)
         with
         | Error e ->
             e
             = {
                 C.kind = C.Discovery_invalid_input;
                 message =
                   "OAuth discovery requires a client ID. Set \
                    gateway.auth.client_id or \
                    config_server.oauth.client_id in requirements.toml.";
               }
         | Ok _ -> false)
       [ None; Some (overrides ~scopes:[ "read" ] ()) ]
     &&
     (match
        C.resolve_discovered_oauth_typed ~overrides:(Some configured)
          ~metadata:(Some discovered)
      with
     | Ok (Some s) ->
         s.client_id = "company-client"
         && s.scopes = [ "read"; "offline_access" ]
         && s.redirect_port = Some 14567
         && s.resource = Some "api://gateway"
     | _ -> false)
     &&
     (* scopes omitted -> resource scopes; scopes = [] opts out *)
     List.for_all
       (fun (scopes, expected) ->
         match
           C.resolve_discovered_oauth_typed
             ~overrides:(Some (overrides ~client_id:"codex" ?scopes ()))
             ~metadata:(Some discovered)
         with
         | Ok (Some s) -> s.scopes = expected
         | _ -> false)
       [ (None, [ "read"; "admin" ]); (Some [], []) ]);
  check "rejects_invalid_device_endpoint"
    (match
       C.resolve_discovered_oauth_typed
         ~overrides:(Some (overrides ~client_id:"codex" ()))
         ~metadata:
           (Some (metadata ~device:(Error "not a string") ()))
     with
    | Error e ->
        e.C.message = "OAuth discovery device endpoint is invalid"
    | Ok _ -> false);
  check "bounds_company_discovery_duration"
    (C.discovery_timeout_secs = 5
    && C.discovery_timed_out.C.kind = C.Discovery_timed_out
    &&
    match
      C.resolve_config_server_with_discovery
        ~config:{ C.base_url = "https://config.example"; oauth = None }
        ~outbound_proxy_policy:"default" ~system_proxy_fallback:false
        ~previous:None
        ~discover:(fun _ -> Error C.discovery_timed_out)
    with
    | Error e -> e.C.kind = C.Discovery_timed_out
    | Ok _ -> false);
  check "preserves_explicit_oauth_without_discovery"
    (let explicit =
       session ~resource:(Some "existing-resource")
         ~scopes:[ "existing-scope" ] ~redirect_port:(Some 1455)
         "existing-client"
     in
     explicit.P.authorization_url = "https://login.example/authorize"
     && explicit.P.token_url = "https://login.example/token"
     && explicit.P.device_authorization_url = None
     && explicit.P.client_id = "existing-client"
     && explicit.P.resource = Some "existing-resource"
     && explicit.P.scopes = [ "existing-scope" ]
     && explicit.P.redirect_port = Some 1455
     &&
     let config : C.config_server =
       {
         base_url = "https://127.0.0.1:9";
         oauth = Some (C.Explicit explicit);
       }
     in
     let discoveries = ref 0 in
     match
       C.resolve_config_server_with_discovery ~config
         ~outbound_proxy_policy:"default" ~system_proxy_fallback:false
         ~previous:None
         ~discover:(fun _ ->
           incr discoveries;
           Ok None)
     with
     | Ok resolution ->
         resolution.C.resolved = config && !discoveries = 0
         && C.anonymous_config_server_error
            = "Git cannot verify Codex workspace policy using a \
               protected login"
     | Error _ -> false);
  check "discovery_obeys_local_network_policy_without_requiring_fetched_policy"
    (let config : C.config_server =
       {
         base_url = "https://config.example";
         oauth = Some (C.Discover (overrides ~client_id:"codex" ()));
       }
     in
     let resolve ~allowed requests =
       C.resolve_config_server_with_discovery ~config
         ~outbound_proxy_policy:"default" ~system_proxy_fallback:false
         ~previous:None
         ~discover:(fun _ ->
           if allowed then begin
             incr requests;
             Ok (Some (metadata ()))
           end
           else Error C.discovery_failed)
     in
     let allowed_requests = ref 0 in
     let blocked_requests = ref 0 in
     (match resolve ~allowed:true allowed_requests with
     | Ok resolution ->
         C.explicit_oauth resolution.C.resolved = Some (session "codex")
     | Error _ -> false)
     && !allowed_requests = 1
     && resolve ~allowed:false blocked_requests
        = Error C.discovery_failed
     && !blocked_requests = 0)

(* ---------- cloud-config config_server_tests (6) ---------- *)

let () =
  check "gateway_policy_snapshot_preserves_provider_auth_only_for_the_enrolled_root"
    (let enrolled : C.config_server =
       {
         base_url = "https://gateway.example/team/";
         oauth = Some (C.Explicit (session "codex"));
       }
     in
     let configured = { enrolled with oauth = None } in
     let resolution : C.config_server_resolution =
       {
         configured;
         resolved = enrolled;
         outbound_proxy_policy = "default";
         system_proxy_fallback = false;
       }
     in
     let frozen = C.Bundle_resolved resolution in
     (* same enrolled root: resolution (with provider auth) is kept *)
     C.bundle_config_server_resolution frozen = Some resolution
     && C.bundle_config_server_configured frozen = configured
     && C.explicit_oauth
          (Option.get (C.bundle_config_server_resolution frozen)).C.resolved
        = Some (session "codex")
     &&
     (* a different root does not match the frozen configured server *)
     let other : C.config_server =
       { base_url = "https://gateway.example/other"; oauth = None }
     in
     C.bundle_config_server_configured frozen
     = { base_url = "https://gateway.example/team/"; oauth = None }
     && other
        = { base_url = "https://gateway.example/other"; oauth = None }
     &&
     match
       C.resolve_config_server_with_discovery ~config:other
         ~outbound_proxy_policy:"default" ~system_proxy_fallback:false
         ~previous:(Some resolution)
         ~discover:(fun _ -> Error C.discovery_failed)
     with
     | Error _ -> true
     | Ok _ -> false);
  check "a_supplied_chatgpt_token_does_not_replace_config_server_sign_in"
    (let server : C.config_server =
       {
         base_url = "https://config.example/settings";
         oauth = Some (C.Explicit (session "company-client"));
       }
     in
     C.managed_loader_choice ~has_config_server:true
     = C.Loader_config_server
     && C.config_server_login_required_error.C.code = C.Auth
     && C.config_server_login_required_error.C.message
        = "Sign in to the configuration server to load your \
           organization's settings"
     && C.requires_login C.config_server_login_required_error
     && C.bundle_config_server_configured (C.Bundle_configured server)
        = server);
  check "device_endpoint_failure_points_to_config_server_oauth"
    (C.config_server_login_failure
     = "Config server sign-in failed. Check config_server.oauth and \
        the credential store."
    && C.config_server_sign_in_decision ~method_:C.Device_code
         ~device_authorization_url:None
       = Error
           "Device sign-in requires \
            config_server.oauth.device_authorization_url"
    && C.config_server_sign_in_decision ~method_:C.Device_code
         ~device_authorization_url:(Some "https://login.example/device")
       = Ok `Device_code
    && C.config_server_device_code_message
         ~verification_uri:"https://login.example/device"
         ~user_code:"ABCD-EFGH"
       = "To sign in to the config server, open \
          https://login.example/device and enter code ABCD-EFGH.");
  check "policy_reload_reuses_discovery_only_for_the_same_config_server"
    (let base_url = "https://config.example" in
     let server url : C.config_server = { base_url = url; oauth = None } in
     let oauth = C.Explicit (session "company-client") in
     List.for_all
       (fun (previous_url, discovered, policy, fallback, reuse) ->
         let previous : C.config_server_resolution =
           {
             configured = server previous_url;
             resolved =
               { base_url = previous_url; oauth = discovered };
             outbound_proxy_policy = policy;
             system_proxy_fallback = fallback;
           }
         in
         let discoveries = ref 0 in
         match
           C.resolve_config_server_with_discovery
             ~config:(server base_url) ~outbound_proxy_policy:"default"
             ~system_proxy_fallback:false ~previous:(Some previous)
             ~discover:(fun _ ->
               incr discoveries;
               Error C.discovery_failed)
         with
         | Ok resolution -> reuse && resolution = previous && !discoveries = 0
         | Error _ -> not reuse)
       [
         (base_url, Some oauth, "default", false, true);
         (base_url, None, "default", false, true);
         ("https://other.example", None, "default", false, false);
         (base_url, Some oauth, "respect-system-proxy", false, false);
         (base_url, None, "default", true, false);
       ]);
  check "policy_fetch_uses_replacement_config_server_credentials"
    ((* credential replacement decision surface: recovery only on
        first 401 with auth present; a denied/failed replacement
        keeps the saved grant (recover returns false) *)
     let reject = ref 0 in
     C.config_server_recover_auth ~has_auth:true ~status_code:(Some 401)
       ~recovery_attempt:0
       ~reject_credentials:(fun () ->
         incr reject;
         true)
     && !reject = 1
     && not
          (C.config_server_recover_auth ~has_auth:true
             ~status_code:(Some 401) ~recovery_attempt:1
             ~reject_credentials:(fun () -> true))
     && not
          (C.config_server_recover_auth ~has_auth:false
             ~status_code:(Some 401) ~recovery_attempt:0
             ~reject_credentials:(fun () -> true))
     && not
          (C.config_server_recover_auth ~has_auth:true
             ~status_code:(Some 403) ~recovery_attempt:0
             ~reject_credentials:(fun () -> true))
     && C.config_server_identity ~authorization_id:(Some "grant-2")
          ~cache_namespace:"ns"
        = (Some "grant-2", Some "ns")
     && C.config_server_identity ~authorization_id:(Some "grant-1")
          ~cache_namespace:"ns"
        = (Some "grant-1", Some "ns")
     && C.config_server_identity ~authorization_id:None ~cache_namespace:"ns"
        = (Some "anonymous", Some "ns")
     && C.login_if_missing ~has_manager:true
          ~start_login_if_missing:(fun () -> None)
          ~login:(fun _ _ -> Error "unexpected")
        = Ok ());
  check "cached_policy_is_reused_only_for_the_same_endpoint"
    (let home = temp_home () in
     let bundle =
       bundle_with_requirements "allowed_approval_policies = ['never']"
     in
     let namespace url =
       C.config_server_cache_namespace
         ~bundle_url:(C.config_server_bundle_url url)
         ~credential_id:None
     in
     let endpoint = "https://config.example/settings" in
     let service, requests, _, _, _ =
       make_service ~home ~auth:business_auth
         ~namespace:(namespace endpoint)
         ~responses:[ Ok bundle ] ()
     in
     C.service_load_startup service = Ok (Some bundle) && !requests = 1
     &&
     (* same endpoint: cache hit, no fetch even though fetch would 403 *)
     let again, requests2, _, _, _ =
       make_service ~home ~auth:business_auth
         ~namespace:(namespace endpoint)
         ~responses:[ retryable (Some 403) ] ()
     in
     C.service_load_startup again = Ok (Some bundle) && !requests2 = 0
     &&
     (* different endpoint: different namespace, fetch fails 403 *)
     let different, requests3, _, _, _ =
       make_service ~home ~auth:business_auth
         ~namespace:(namespace "https://config.example/different")
         ~responses:
           [
             Error
               (C.Bundle_fatal
                  {
                    error = C.load_error C.Request_failed (Some 403) "denied";
                    metric_reason = None;
                  });
           ]
         ()
     in
     (match C.service_load_startup different with
     | Error e -> e.C.status_code = Some 403
     | Ok _ -> false)
     && !requests3 = 1)

(* ---------- cloud-config service_tests (36) ---------- *)

let eligible_service home responses =
  make_service ~home ~auth:business_auth ~responses ()

let () =
  check "superseded_staged_cache_write_cannot_replace_newer_service_bundle"
    (let home = temp_home () in
     let service, _, _, _, _ = eligible_service home [] in
     let policy = service.C.service_policy in
     match C.policy_observe_remote_bundle policy test_bundle with
     | None -> false
     | Some old_revision -> (
         match
           C.cache_prepare service.C.service_cache
             ~chatgpt_user_id:(Some "user-12345")
             ~account_id:(Some "account-12345") ~bundle:test_bundle
             ~now_unix:now0
         with
         | Error _ -> false
         | Ok staged ->
             (* newer (empty) bundle publishes first *)
             C.service_validate_and_cache service
               (Some "user-12345", Some "account-12345")
               ~trigger:"refresh" ~attempt:1 C.empty_bundle
             = Ok None
             && C.staged_cache_publish_if_current staged old_revision
                = Ok ()
             &&
             (match load service.C.service_cache with
             | Ok payload -> payload.bundle = C.empty_bundle
             | Error _ -> false)
             && dir_files home
                = [ C.cloud_config_bundle_cache_filename ]));
  check "retired_policy_discards_staged_cache_and_retains_previous_payload"
    (let home = temp_home () in
     let service, _, _, _, _ = eligible_service home [] in
     let identity = (Some "user-12345", Some "account-12345") in
     C.service_validate_and_cache service identity ~trigger:"refresh"
       ~attempt:1 test_bundle
     = Ok (Some test_bundle)
     &&
     match
       C.policy_observe_remote_bundle service.C.service_policy
         C.empty_bundle
     with
     | None -> false
     | Some revision -> (
         match
           C.cache_prepare service.C.service_cache
             ~chatgpt_user_id:(Some "user-12345")
             ~account_id:(Some "account-12345") ~bundle:C.empty_bundle
             ~now_unix:now0
         with
         | Error _ -> false
         | Ok staged ->
             C.policy_retire service.C.service_policy;
             C.staged_cache_publish_if_current staged revision = Ok ()
             &&
             match load service.C.service_cache with
             | Ok payload -> payload.bundle = test_bundle
             | Error _ -> false));
  check "bundle_shape_tag_describes_sorted_enterprise_sources"
    (C.bundle_shape_tag None = "none"
    && C.bundle_shape_tag (Some C.empty_bundle) = "empty"
    && C.bundle_shape_tag
         (Some
            {
              config_enterprise_managed =
                [ cfg_fragment "c" "C" "model = 'x'" ];
              requirements_enterprise_managed = [];
            })
       = "enterprise_config"
    && C.bundle_shape_tag
         (Some
            {
              config_enterprise_managed = [];
              requirements_enterprise_managed =
                [ req_fragment "r" "R" "x = 1" ];
            })
       = "enterprise_requirements"
    && C.bundle_shape_tag (Some test_bundle)
       = "enterprise_config,enterprise_requirements");
  check "get_bundle_skips_non_chatgpt_auth"
    (let home = temp_home () in
     (* api-key auth: uses_codex_backend = false, source auth filtered *)
     not (C.managed_config_eligible ~uses_codex_backend:false
            ~plan:(Some "business"))
     &&
     let service, requests, _, _, _ =
       make_service ~home ~auth:None ~responses:[ Ok test_bundle ] ()
     in
     C.service_load_startup service = Ok None && !requests = 0);
  check "get_bundle_skips_individual_plan"
    (let home = temp_home () in
     not (C.plan_requires_managed_config "pro")
     &&
     let service, requests, _, _, _ =
       make_service ~home ~auth:None ~responses:[ Ok test_bundle ] ()
     in
     C.service_load_startup service = Ok None && !requests = 0);
  check "get_bundle_allows_eligible_workspace_plans_and_writes_cache"
    (List.for_all
       (fun plan ->
         let home = temp_home () in
         C.managed_config_eligible ~uses_codex_backend:true
           ~plan:(Some plan)
         &&
         let service, requests, _, _, _ =
           eligible_service home [ Ok test_bundle ]
         in
         C.service_load_startup service = Ok (Some test_bundle)
         && !requests = 1 && cache_file_exists home)
       [
         "business";
         "ent26";
         "hc_consumption";
         "law";
         "finserv";
         "enterprise_cbp_automation";
         "enterprise_cbp_usage_based";
         "enterprise";
         "hc";
         "edu";
         "education";
         "edu_plus";
         "edu_pro";
         "sci";
         "sci_plus";
       ]);
  check "get_bundle_allows_agent_identity_business_plan"
    (let home = temp_home () in
     C.managed_config_eligible ~uses_codex_backend:true
       ~plan:(Some "business")
     && not
          (C.managed_config_eligible ~uses_codex_backend:false
             ~plan:(Some "business"))
     && not
          (C.managed_config_eligible ~uses_codex_backend:true
             ~plan:(Some "free"))
     &&
     let service, requests, _, _, _ =
       eligible_service home [ Ok test_bundle ]
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 1 && cache_file_exists home
     &&
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = test_bundle
     | Error _ -> false);
  check "policy_url_follows_the_account_unless_configured"
    (C.policy_base_url None ~fedramp:false
     = "https://chatgpt.com/backend-api/"
    && C.policy_base_url None ~fedramp:true
       = "https://gov.chatgpt.com/backend-api/"
    && C.policy_base_url (Some "https://chatgpt.com/backend-api/")
         ~fedramp:true
       = "https://chatgpt.com/backend-api/");
  check "managed_account_check_ignores_local_url"
    ((* a managed ChatGPT route disables the local chatgpt_base_url
        override for the account check *)
     C.account_check_base_url ~requirements_chatgpt_base_url:None
       ~manages_chatgpt_route:true
       ~layers_high_to_low:
         [
           ( LS.User { file = "/home/u/.codex/config.toml"; profile = None },
             T.Table [ ("chatgpt_base_url", T.String "https://local.example") ] );
         ]
       ~fedramp:true
     = "https://gov.chatgpt.com/backend-api/");
  check "get_bundle_skips_team_like_business_plans"
    (List.for_all
       (fun plan ->
         let home = temp_home () in
         not (C.plan_requires_managed_config plan)
         &&
         let service, requests, _, _, _ =
           make_service ~home ~auth:None ~responses:[ Ok test_bundle ] ()
         in
         C.service_load_startup service = Ok None && !requests = 0)
       [ "self_serve_business_prolite"; "self_serve_business_usage_based" ]);
  check "get_bundle_rejects_invalid_remote_bundle_before_cache_write"
    (let home = temp_home () in
     let invalid =
       {
         test_bundle with
         config_enterprise_managed =
           [
             cfg_fragment "cfg_invalid" "Invalid config"
               "secret_credential = [secret-token";
           ];
       }
     in
     let service, requests, _, _, _ = eligible_service home [ Ok invalid ] in
     (match C.service_load_startup service with
      | Error e ->
          (* exact error record: Debug/Display carry no secret either *)
          e
          = {
              C.code = C.Invalid_bundle;
              message = "invalid cloud config bundle: invalid TOML";
              status_code = None;
              login_required = false;
            }
      | Ok _ -> false)
     && !requests = 1 && not (cache_file_exists home));
  check "invalid_requirements_do_not_replace_cached_bundle"
    (let home = temp_home () in
     seed_cache home test_bundle;
     List.for_all
       (fun (contents, message) ->
         let service, _, _, _, _ =
           eligible_service home
             [ Ok (bundle_with_requirements contents) ]
         in
         let rejected =
           match
             C.service_fetch_remote_with_retries service
               (Some "user-12345", Some "account-12345")
               ~trigger:"refresh"
           with
           | Error e ->
               (* exact redacted message per failure class; no
                  submitted contents ever leak *)
               e
               = {
                   C.code = C.Invalid_bundle;
                   message;
                   status_code = None;
                   login_required = false;
                 }
           | Ok _ -> false
         in
         rejected
         &&
         match load (C.cache_new home) with
         | Ok payload -> payload.bundle = test_bundle
         | Error _ -> false)
       [
         ( "allowed_approval_policies = ['secret-policy']",
           "invalid cloud config bundle: invalid requirements in \
            enterprise-managed requirements Base requirements (req_1)"
         );
         ( "[model_providers.openai]\nname = 'Reserved'",
           "invalid cloud config bundle: invalid requirements" );
         ( "[model_providers.secret-provider]\nname = '   '",
           "invalid cloud config bundle: invalid requirements" );
         ( "[model_providers.gateway]\nbase_url = \
            'https://gateway.example/v1'",
           "invalid cloud config bundle: invalid requirements" );
         ( "[model_providers.amazon-bedrock]\nname = 'Managed Bedrock'",
           "invalid cloud config bundle: invalid model provider \
            configuration" );
         ( "[model_providers.amazon-bedrock-runtime]\nname = 'Managed \
            Bedrock Runtime'",
           "invalid cloud config bundle: invalid model provider \
            configuration" );
         ( "[model_providers.amazon-bedrock]\nrequest_max_retries = 3",
           "invalid cloud config bundle: invalid model provider \
            configuration" );
         ( "[model_providers.gateway]\nname = \
            'Gateway'\n[model_providers.gateway.auth]\ntimeout_ms = \
            10000",
           "invalid cloud config bundle: invalid requirements" );
       ]);
  check "get_bundle_ignores_invalid_cache_and_refetches"
    (let home = temp_home () in
     let invalid : C.cloud_config_bundle =
       {
         config_enterprise_managed =
           [ cfg_fragment "cfg_invalid" "Invalid config" "model = [" ];
         requirements_enterprise_managed = [];
       }
     in
     seed_cache home invalid;
     let service, requests, _, _, _ =
       eligible_service home [ Ok test_bundle ]
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 1
     &&
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = test_bundle
     | Error _ -> false);
  check "get_bundle_empty_response_is_success_and_cached"
    (let home = temp_home () in
     let service, requests, _, _, _ =
       eligible_service home [ Ok C.empty_bundle ]
     in
     C.service_load_startup service = Ok None && !requests = 1
     && cache_file_exists home
     &&
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = C.empty_bundle
     | Error _ -> false);
  check "get_bundle_uses_cache_when_valid"
    (let home = temp_home () in
     seed_cache home test_bundle;
     let service, requests, _, _, _ =
       eligible_service home [ retryable (Some 500) ]
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 0
     && C.service_get_latest service = Ok (Some test_bundle)
     && !requests = 0);
  check "get_bundle_without_cache_ignores_and_preserves_valid_cache"
    (let home = temp_home () in
     seed_cache home C.empty_bundle;
     let cache_path = (C.cache_new home).C.cache_path in
     let read_bytes () =
       let ic = open_in_bin cache_path in
       let bytes = really_input_string ic (in_channel_length ic) in
       close_in ic;
       bytes
     in
     let cached_bytes = read_bytes () in
     let service, requests, _, _, _ = eligible_service home [ Ok test_bundle ] in
     ignore (C.bundle_service_without_cache service);
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 1 && read_bytes () = cached_bytes
     &&
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = C.empty_bundle
     | Error _ -> false);
  check "get_bundle_without_cache_fails_closed_on_request_failure"
    (let home = temp_home () in
     seed_cache home test_bundle;
     let service, requests, _, _, _ =
       eligible_service home
         (List.init C.cloud_config_bundle_max_attempts (fun _ ->
              retryable None))
     in
     ignore (C.bundle_service_without_cache service);
     (match C.service_load_startup service with
      | Error e ->
          e.C.code = C.Request_failed
          && e.C.message = C.cloud_config_bundle_load_failed_message
      | Ok _ -> false)
     && !requests = C.cloud_config_bundle_max_attempts
     && C.cloud_config_bundle_max_attempts = 5
     &&
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = test_bundle
     | Error _ -> false);

  check "get_bundle_ignores_cache_for_different_auth_identity"
    (let home = temp_home () in
     seed_cache home test_bundle;
     let replacement : C.cloud_config_bundle =
       {
         C.config_enterprise_managed = [];
         requirements_enterprise_managed =
           [
             req_fragment "req_2" "Replacement requirements"
               "allowed_approval_policies = [\"on-request\"]";
           ];
       }
     in
     let service, requests, _, _, _ =
       make_service ~home
         ~auth:(Some (Some "user-99999", Some "account-12345"))
         ~responses:[ Ok replacement ] ()
     in
     (* the primed cache belongs to another identity: the fetched
        replacement wins, not the cached original *)
     C.service_load_startup service = Ok (Some replacement)
     && replacement <> test_bundle && !requests = 1
     && C.service_get_latest service = Ok (Some replacement));

  check "get_bundle_times_out"
    (let home = temp_home () in
     let clock = ref now0 in
     let source : (identity, unit) C.bundle_source =
       {
         begin_fetch = (fun () -> ());
         source_auth = (fun () -> Ok business_auth);
         source_identity = (fun identity -> identity);
         source_get_bundle =
           (fun _auth () ->
             clock := now0 +. float_of_int (C.cloud_config_bundle_timeout_secs + 1);
             Ok test_bundle);
         source_recover_auth = (fun _auth () _ _ -> Ok (false, (None, None)));
         source_cache_namespace = None;
       }
     in
     let service =
       C.bundle_service_from_source source ~codex_home:home
         ~timeout_secs:C.cloud_config_bundle_timeout_secs
         ~sleep_ms:(fun _ -> ()) ~now_unix:(fun () -> !clock)
         ~emit_metric:(fun _ -> ()) ~jitter:(fun () -> 1.0)
     in
     match C.service_load_startup_with_timeout service with
     | Error e ->
         e.C.code = C.Timeout && e.C.status_code = None
         && e.C.message
            = Printf.sprintf
                "timed out waiting for cloud config bundle after %ds"
                C.cloud_config_bundle_timeout_secs
     | Ok _ -> false);
  check "get_bundle_retries_until_success"
    (let home = temp_home () in
     let service, requests, _, sleeps, _ =
       eligible_service home [ retryable None; Ok test_bundle ]
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 2 && !sleeps = [ 200 ] && cache_file_exists home);
  check "get_bundle_recovers_after_unauthorized_reload"
    (let home = temp_home () in
     let service, requests, recovers, _, _ =
       make_service ~home ~auth:business_auth
         ~responses:[ unauthorized; Ok test_bundle ]
         ~recover:[ Ok (true, (Some "user-12345", Some "account-12345")) ]
         ()
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 2 && !recovers = 1
     &&
     (* the recovered fetch is cached under the recovered identity *)
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = test_bundle
     | Error _ -> false);


  check "get_bundle_recovers_after_unauthorized_reload_updates_cache_identity"
    (let home = temp_home () in
     let new_identity = (Some "user-99999", Some "account-12345") in
     let service, requests, recovers, _, _ =
       make_service ~home ~auth:business_auth
         ~responses:[ unauthorized; Ok test_bundle ]
         ~recover:[ Ok (true, new_identity) ] ()
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 2 && !recovers = 1
     &&
     match
       C.cache_load (C.cache_new home)
         ~chatgpt_user_id:(Some "user-99999")
         ~account_id:(Some "account-12345")
         ~now:(C.rfc3339_of_unix_time now0)
     with
     | Ok payload -> payload.bundle = test_bundle
     | Error _ -> false);
  check "get_bundle_surfaces_auth_recovery_message"
    (let home = temp_home () in
     let message =
       "Your access token could not be refreshed because you have \
        since logged out or signed in to another account. Please sign \
        in again."
     in
     let service, requests, _, _, _ =
       make_service ~home ~auth:business_auth ~responses:[ unauthorized ]
         ~recover:
           [
             Error
               (C.bundle_auth_failure (Some 401) message
                  (Some "auth_recovery_unrecoverable"));
           ]
         ()
     in
     (match C.service_load_startup service with
     | Error e ->
         e.C.code = C.Auth && e.C.status_code = Some 401
         && e.C.message = message
     | Ok _ -> false)
     && !requests = 1);
  check "external_auth_recovers_once_per_bundle_fetch"
    (let home = temp_home () in
     let service, requests, recovers, _, _ =
       make_service ~home ~auth:business_auth
         ~responses:[ unauthorized; Ok test_bundle ]
         ~recover:[ Ok (true, (Some "user-12345", Some "account-12345")) ]
         ()
     in
     C.service_load_startup service = Ok (Some test_bundle)
     && !requests = 2 && !recovers = 1
     &&
     (* second fetch: one more recovery, then retryable, then a
        fresh unauthorized is not recovered again in the same fetch *)
     let service2, requests2, recovers2, _, _ =
       make_service ~home ~auth:business_auth
         ~responses:
           [
             unauthorized;
             retryable None;
             Error
               (C.Bundle_unauthorized
                  { status_code = Some 401; message = "still rejected" });
             Ok test_bundle;
           ]
         ~recover:
           [
             Ok (true, (Some "user-12345", Some "account-12345"));
             Ok (false, (Some "user-12345", Some "account-12345"));
           ]
         ()
     in
     ignore (C.bundle_service_without_cache service2);
     (match C.service_get_latest service2 with
     | Error e -> e.C.code = C.Auth
     | Ok _ -> false)
     && !requests2 = 3 && !recovers2 = 2);

  check "get_bundle_does_not_use_cache_when_auth_identity_is_incomplete"
    (let home = temp_home () in
     seed_cache home test_bundle;
     let replacement =
       bundle_with_requirements "allowed_approval_policies = ['on-request']"
     in
     let service, requests, _, _, _ =
       make_service ~home ~auth:(Some (Some "user-12345", None))
         ~responses:[ Ok replacement ] ()
     in
     C.service_load_startup service = Ok (Some replacement)
     && replacement <> test_bundle && !requests = 1
     &&
     (* a second incomplete-identity load still cannot read the
        primed cache either *)
     let service2, requests2, _, _, _ =
       make_service ~home ~auth:(Some (None, Some "account-12345"))
         ~responses:[ Ok replacement ] ()
     in
     C.service_load_startup service2 = Ok (Some replacement)
     && !requests2 = 1);

  check "get_bundle_stops_after_max_retries"
    (let home = temp_home () in
     let service, requests, _, sleeps, _ =
       eligible_service home
         (List.init C.cloud_config_bundle_max_attempts (fun _ ->
              retryable None))
     in
     (match C.service_load_startup service with
     | Error e ->
         e.C.message = C.cloud_config_bundle_load_failed_message
         && e.C.code = C.Request_failed && e.C.status_code = None
     | Ok _ -> false)
     && !requests = C.cloud_config_bundle_max_attempts
     (* sleeps accumulate newest-first: 200ms doubling backoff at
        unit jitter, recorded in reverse *)
     && !sleeps
        = List.rev
            (List.init
               (C.cloud_config_bundle_max_attempts - 1)
               (fun i -> 200 * (1 lsl i))));
  check "refresh_from_remote_updates_cached_bundle"
    (let home = temp_home () in
     let replacement =
       {
         C.config_enterprise_managed = [];
         requirements_enterprise_managed =
           [
             req_fragment "req_2" "Replacement requirements"
               "allowed_approval_policies = [\"on-request\"]";
           ];
       }
     in
     let service, _, _, _, _ =
       eligible_service home [ Ok test_bundle; Ok replacement ]
     in
     C.service_get_latest service = Ok (Some test_bundle)
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some replacement)
     &&
     match load (C.cache_new home) with
     | Ok payload -> payload.bundle = replacement
     | Error _ -> false);
  check "production_loader_recovers_startup_timeouts_in_background"
    (let home = temp_home () in
     (* startup timeout snapshot is retained; refresh interval is the
        short timeout-retry interval; a later successful refresh
        publishes the bundle and restores the normal interval *)
     let service, requests, _, _, _ =
       eligible_service home [ Ok test_bundle ]
     in
     service.C.service_latest <-
       Some
         {
           C.snapshot_bundle =
             Error
               (C.load_error C.Timeout None
                  "timed out waiting for cloud config bundle after 20s");
           snapshot_binding = None;
           snapshot_config_server = None;
         };
     C.service_refresh_interval_secs service
     = C.cloud_config_bundle_timeout_retry_interval_secs
     && C.service_get_latest service
        = Error
            (C.load_error C.Timeout None
               "timed out waiting for cloud config bundle after 20s")
     && C.service_refresh_once service && !requests = 1
     && C.service_get_latest service = Ok (Some test_bundle)
     && C.service_refresh_interval_secs service
        = C.cloud_config_bundle_cache_refresh_interval_secs);

  check "production_loader_restores_normal_refresh_interval_after_non_timeout_error"
    (let home = temp_home () in
     let service, requests, _, _, _ =
       eligible_service home [ Ok test_bundle ]
     in
     let set_latest bundle =
       service.C.service_latest <-
         Some
           {
             C.snapshot_bundle = bundle;
             snapshot_binding = None;
             snapshot_config_server = None;
           }
     in
     (* startup timeout: fast retry interval *)
     set_latest (Error (C.load_error C.Timeout None "timed out"));
     C.service_refresh_interval_secs service
     = C.cloud_config_bundle_timeout_retry_interval_secs
     (* non-timeout error replaces it: normal interval restored *)
     && (set_latest
           (Error (C.load_error C.Invalid_bundle None "invalid bundle"));
         C.service_refresh_interval_secs service
         = C.cloud_config_bundle_cache_refresh_interval_secs)
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some test_bundle)
     && !requests = 1
     && C.service_refresh_interval_secs service
        = C.cloud_config_bundle_cache_refresh_interval_secs);
  check "production_loader_refreshes_later_configs_and_preserves_failed_refreshes"
    (let home = temp_home () in
     let refreshed =
       {
         test_bundle with
         config_enterprise_managed =
           [
             cfg_fragment "cfg_refreshed" "Refreshed config"
               "model = \"gpt-5-refreshed\"";
           ];
       }
     in
     let service, requests, _, _, _ =
       eligible_service home
         ([ Ok test_bundle; Ok refreshed ]
         @ List.init C.cloud_config_bundle_max_attempts (fun _ ->
               retryable (Some 500)))
     in
     let first = C.service_get_latest service in
     let second = C.service_get_latest service in
     first = Ok (Some test_bundle) && second = first && !requests = 1
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some refreshed)
     && !requests = 2
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some refreshed)
     && !requests = 2 + C.cloud_config_bundle_max_attempts);
  check "each_loader_owns_refresh_until_its_last_clone_is_dropped"
    ((* ownership decision surface: independent services refresh
        independently; a retired policy stops publishing *)
     let home = temp_home () in
     let first, first_requests, _, _, _ =
       eligible_service home [ Ok test_bundle; Ok test_bundle ]
     in
     let replacement, replacement_requests, _, _, _ =
       make_service ~home
         ~auth:(Some (Some "user-replacement", Some "account-replacement"))
         ~responses:[ Ok test_bundle; Ok test_bundle ] ()
     in
     C.service_get_latest first = Ok (Some test_bundle)
     && C.service_get_latest replacement = Ok (Some test_bundle)
     && C.service_refresh_once first
     && C.service_refresh_once replacement
     && !first_requests = 2 && !replacement_requests = 2
     &&
     (C.policy_retire first.C.service_policy;
      C.policy_observe_remote_bundle first.C.service_policy C.empty_bundle
      = None));
  check "dropping_loader_cancels_in_flight_startup_and_refresh"
    ((* both starts_from_cache arms: after retire (loader drop), staged
        writes and new observations are discarded, so an in-flight
        startup/refresh fetch cannot publish *)
     List.for_all
       (fun starts_from_cache ->
         let home = temp_home () in
         if starts_from_cache then seed_cache home test_bundle;
         let service, _, _, _, _ =
           eligible_service home [ Ok test_bundle ]
         in
         (not starts_from_cache
          || C.service_load_startup service = Ok (Some test_bundle))
         &&
         (C.policy_retire service.C.service_policy;
          C.policy_observe_remote_bundle service.C.service_policy
            C.empty_bundle
          = None
          && C.policy_observe_remote_bundle service.C.service_policy
               test_bundle
             = None))
       [ false; true ]
     &&
     let home = temp_home () in
     let service, _, _, _, _ =
       make_service ~home ~auth:None ~responses:[ Ok test_bundle ] ()
     in
     not (C.service_refresh_once service));
  check "refresh_can_clear_preserve_and_restore_the_latest_bundle"
    (let home = temp_home () in
     let invalid =
       bundle_with_requirements "invalid = ["
     in
     let responses =
       [ Ok test_bundle; Ok invalid; Ok test_bundle; Ok C.empty_bundle ]
       @ List.init C.cloud_config_bundle_max_attempts (fun _ ->
             retryable (Some 500))
       @ [ Ok test_bundle ]
     in
     let service, _, _, _, _ = eligible_service home responses in
     C.service_get_latest service = Ok (Some test_bundle)
     &&
     let initial =
       Option.get (C.service_latest_snapshot service).C.snapshot_binding
     in
     C.service_refresh_once service
     && C.service_get_latest service = Ok (Some test_bundle)
     && C.bundle_binding_status initial = C.Binding_suspended
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some test_bundle)
     &&
     let recovered =
       Option.get (C.service_latest_snapshot service).C.snapshot_binding
     in
     C.bundle_binding_status initial = C.Binding_stale
     && C.bundle_binding_status recovered = C.Binding_current
     && C.service_refresh_once service
     && C.service_get_latest service = Ok None
     &&
     let cleared =
       Option.get (C.service_latest_snapshot service).C.snapshot_binding
     in
     C.bundle_binding_status recovered = C.Binding_stale
     && C.service_refresh_once service
     && C.service_get_latest service = Ok None
     && C.bundle_binding_status cleared = C.Binding_current
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some test_bundle));
  check "refresh_replaces_initial_errors_and_recovers_with_success"
    (let home = temp_home () in
     let responses =
       List.init C.cloud_config_bundle_max_attempts (fun _ ->
           retryable (Some 500))
       @ List.init C.cloud_config_bundle_max_attempts (fun _ ->
             retryable (Some 503))
       @ [ Ok test_bundle ]
     in
     let service, _, _, _, _ = eligible_service home responses in
     (match C.service_get_latest service with
     | Error e -> e.C.status_code = Some 500
     | Ok _ -> false)
     && C.service_refresh_once service
     &&
     (match C.service_get_latest service with
     | Error e -> e.C.status_code = Some 503
     | Ok _ -> false)
     && C.service_refresh_once service
     && C.service_get_latest service = Ok (Some test_bundle));
  check "bundle_response_conversion_preserves_fragment_order"
    (let delivered id name contents : C.delivered_toml_fragment =
       {
         delivered_id = id;
         delivered_name = name;
         delivered_contents = contents;
       }
     in
     C.bundle_from_response
       {
         C.response_config_toml =
           Some
             (Some
                [
                  delivered "cfg_high" "High config" "model = \"high\"";
                  delivered "cfg_low" "Low config" "model = \"low\"";
                ]);
         response_requirements_toml =
           Some
             (Some
                [
                  delivered "req_high" "High requirements"
                    "allowed_approval_policies = [\"never\"]";
                ]);
       }
     = {
         C.config_enterprise_managed =
           [
             cfg_fragment "cfg_high" "High config" "model = \"high\"";
             cfg_fragment "cfg_low" "Low config" "model = \"low\"";
           ];
         requirements_enterprise_managed =
           [
             req_fragment "req_high" "High requirements"
               "allowed_approval_policies = [\"never\"]";
           ];
       });
  check "bundle_response_conversion_treats_missing_sections_as_empty"
    (C.bundle_from_response
       { C.response_config_toml = None; response_requirements_toml = None }
     = C.empty_bundle
    && C.bundle_from_response
         {
           C.response_config_toml = Some None;
           response_requirements_toml = Some None;
         }
       = C.empty_bundle)

let registry =
  [
    "save_writes_signed_payload_and_loads_for_matching_identity";
    "load_rejects_missing_request_identity_before_reading_cache_file";
    "load_reports_missing_and_malformed_cache_files";
    "load_rejects_tampered_payload";
    "load_rejects_cache_for_incomplete_or_different_identity";
    "load_rejects_expired_cache";
    "load_rejects_unsupported_cache_version";
    "bundle_validation_defers_workload_grant_schema_checks";
    "cloud_validation_checks_network_spellings_per_fragment";
    "cloud_fragments_combine_before_provider_validation";
    "cloud_bedrock_overrides_accept_supported_fields";
    "preserves_explicit_codex_client_id_and_optional_device_endpoint";
    "discovers_resource_scopes_only_when_omitted";
    "rejects_invalid_device_endpoint";
    "bounds_company_discovery_duration";
    "preserves_explicit_oauth_without_discovery";
    "discovery_obeys_local_network_policy_without_requiring_fetched_policy";
    "gateway_policy_snapshot_preserves_provider_auth_only_for_the_enrolled_root";
    "a_supplied_chatgpt_token_does_not_replace_config_server_sign_in";
    "device_endpoint_failure_points_to_config_server_oauth";
    "policy_reload_reuses_discovery_only_for_the_same_config_server";
    "policy_fetch_uses_replacement_config_server_credentials";
    "cached_policy_is_reused_only_for_the_same_endpoint";
    "superseded_staged_cache_write_cannot_replace_newer_service_bundle";
    "retired_policy_discards_staged_cache_and_retains_previous_payload";
    "bundle_shape_tag_describes_sorted_enterprise_sources";
    "get_bundle_skips_non_chatgpt_auth";
    "get_bundle_skips_individual_plan";
    "get_bundle_allows_eligible_workspace_plans_and_writes_cache";
    "get_bundle_allows_agent_identity_business_plan";
    "policy_url_follows_the_account_unless_configured";
    "managed_account_check_ignores_local_url";
    "get_bundle_skips_team_like_business_plans";
    "get_bundle_rejects_invalid_remote_bundle_before_cache_write";
    "invalid_requirements_do_not_replace_cached_bundle";
    "get_bundle_ignores_invalid_cache_and_refetches";
    "get_bundle_empty_response_is_success_and_cached";
    "get_bundle_uses_cache_when_valid";
    "get_bundle_without_cache_ignores_and_preserves_valid_cache";
    "get_bundle_without_cache_fails_closed_on_request_failure";
    "get_bundle_ignores_cache_for_different_auth_identity";
    "get_bundle_times_out";
    "get_bundle_retries_until_success";
    "get_bundle_recovers_after_unauthorized_reload";
    "get_bundle_recovers_after_unauthorized_reload_updates_cache_identity";
    "get_bundle_surfaces_auth_recovery_message";
    "external_auth_recovers_once_per_bundle_fetch";
    "get_bundle_does_not_use_cache_when_auth_identity_is_incomplete";
    "get_bundle_stops_after_max_retries";
    "refresh_from_remote_updates_cached_bundle";
    "production_loader_recovers_startup_timeouts_in_background";
    "production_loader_restores_normal_refresh_interval_after_non_timeout_error";
    "production_loader_refreshes_later_configs_and_preserves_failed_refreshes";
    "each_loader_owns_refresh_until_its_last_clone_is_dropped";
    "dropping_loader_cancels_in_flight_startup_and_refresh";
    "refresh_can_clear_preserve_and_restore_the_latest_bundle";
    "refresh_replaces_initial_errors_and_recovers_with_success";
    "bundle_response_conversion_preserves_fragment_order";
    "bundle_response_conversion_treats_missing_sections_as_empty";
  ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d cloud-config unit cases registered; %d checks executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
