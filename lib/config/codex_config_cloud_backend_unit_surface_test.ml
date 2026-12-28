(* Upstream unit-test assertion-semantics pins for the
   backend-client + cloud-client config slice claimed by this
   partition (bodies in codex_config_cloud_backend /
   codex_config_cloud_backend_execution; the rest of both
   crates stays with their owning tracks):
   backend-client client.rs workspace-messages / user-settings
   (4 fns), types.rs workspace-messages decode (1),
   client_request_tests.rs fedramp / factory-policy /
   bootstrap GETs / identity headers (9), cloud-client
   client_tests.rs prewarm / environment file / saved
   environment catalog / origin guard / loopback policy /
   model-catalog currency (7): 21 cases, a separate series
   beside the earlier unit series, same convention.
   Input -> output/state/error semantics only; no upstream
   test code is transcribed.

   Lion four-class split of the 21:
   - pure semantic (A): endpoint paths per path style,
     user-settings/workspace-message decode defaults and
     unknown-type arm, fedramp claim validation scope,
     prewarm wire bytes and deferred-environment arm, cloud
     origin guard, credential redaction;
   - mock IO (B): user-settings GET over injected transport
     (path + cache-control revalidation header), bootstrap
     GET execution over injected route outcomes (fallback
     destination per endpoint, header preservation, retry
     counts), catalog pagination and file preview over
     injected REST transport, policy acquire verdicts;
   - blocked (C): sub-arms only -- real wiremock/proxy
     discovery and subprocess env isolation for the bootstrap
     GETs, the real stalled-body socket timing, prewarm
     response settings decode (activation wire, owning
     track), real TLS/gRPC transport; the verdicts those
     feed (retry decision, request bytes, policy denial
     before any request) are pinned here;
   - implementation detail (D): header list order beyond the
     asserted pairs, error message layout beyond the typed
     variant and status.

   Negative probes ride inside the checks, fail-open first:
   a policy denial sends nothing on either route, a status
   response never proxy-retries, a disabled fallback never
   retries, an invalid account header is dropped, ill-typed
   user settings error instead of defaulting, a repeated
   catalog cursor is unavailable rather than a silent stop,
   a file-preview failure never surfaces the response body,
   unsafe origins and newline credentials are rejected, a
   revoked catalog policy stays stale after republish. *)

module B = Codex_config.Codex_config_cloud_backend
module E = Codex_config.Codex_config_cloud_backend_execution
module C = Codex_config.Codex_config_cloud_bundle_delivery

let total = ref 0
let failures = ref 0

let check name ok =
  incr total;
  if not ok then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub haystack i m = needle then true
    else go (i + 1)
  in
  m = 0 || go 0

let json_of text =
  match C.json_parse text with
  | Ok value -> value
  | Error e -> failwith ("json fixture: " ^ e)

let auth_headers = [ ("authorization", "Bearer bootstrap-token") ]

let fallback_client base_url =
  let client =
    B.backend_client_new_with_factory base_url
      ~outbound_proxy_policy:"ReqwestDefault"
      ~allows_system_proxy_fallback:true ~network_policy_acquire:None
  in
  let client = B.backend_client_with_chatgpt_account_id client "workspace-123" in
  B.backend_client_with_user_agent client "bootstrap-test"

let headers_preserved headers =
  List.assoc_opt "authorization" headers = Some "Bearer bootstrap-token"
  && List.assoc_opt "chatgpt-account-id" headers = Some "workspace-123"
  && List.assoc_opt "user-agent" headers = Some "bootstrap-test"

(* ---------- backend-client client.rs (4) ---------- *)

let () =
  let codex =
    B.backend_client_with_path_style
      (B.backend_client_new "https://example.test") B.Codex_api
  in
  let chatgpt =
    B.backend_client_with_path_style
      (B.backend_client_new "https://chatgpt.com/backend-api")
      B.Chatgpt_api
  in
  check "workspace_messages_uses_expected_paths"
    (B.workspace_messages_url codex
     = "https://example.test/api/codex/workspace-messages"
     && B.workspace_messages_url chatgpt
        = "https://chatgpt.com/backend-api/wham/workspace-messages")

let () =
  let seen = ref [] in
  let transport _method url headers =
    seen := (url, headers) :: !seen;
    if contains url "/api/codex/" then
      Ok ("{\"commit_attribution_enabled\":true}", "application/json")
    else
      Ok ("{\"commit_attribution_enabled\":false}", "application/json")
  in
  let codex = B.backend_client_new "https://example.test" in
  let first =
    B.get_user_settings codex ~transport ~auth_headers:[]
  in
  let chatgpt =
    B.backend_client_new "https://example.test/backend-api"
  in
  let second =
    B.get_user_settings chatgpt ~transport ~auth_headers:[]
  in
  let requests = List.rev !seen in
  check "user_settings_request_uses_expected_paths_and_revalidates_cached_responses"
    (first = Ok { B.commit_attribution_enabled = true }
     && second = Ok { B.commit_attribution_enabled = false }
     && List.map fst requests
        = [
            "https://example.test/api/codex/settings/user";
            "https://example.test/backend-api/wham/settings/user";
          ]
     && List.for_all
          (fun (_, headers) ->
            List.assoc_opt "cache-control" headers
            = Some "no-cache, no-store")
          requests)

let () =
  check "user_settings_missing_attribution_policy_defaults_to_disabled"
    (B.codex_user_settings_of_json (json_of "{}")
     = Ok { B.commit_attribution_enabled = false }
     && (match
           B.codex_user_settings_of_json
             (json_of "{\"commit_attribution_enabled\":\"yes\"}")
         with
         | Error _ -> true
         | Ok _ -> false))

let () =
  let client =
    B.backend_client_from_auth ~user_agent:"codex-cli"
      "https://chatgpt.com/backend-api"
  in
  let client =
    B.backend_client_with_chatgpt_account_id client "workspace-123"
  in
  let headers =
    B.backend_client_headers client
      ~auth_headers:[ ("authorization", "Bearer external-token") ]
  in
  let bad =
    B.backend_client_with_chatgpt_account_id client "bad\nworkspace"
  in
  let bad_headers =
    B.backend_client_headers bad ~auth_headers:[]
  in
  check "authenticated_user_settings_client_uses_active_workspace_headers"
    (List.assoc_opt "authorization" headers
     = Some "Bearer external-token"
     && List.assoc_opt "chatgpt-account-id" headers
        = Some "workspace-123"
     && List.assoc_opt "chatgpt-account-id" bad_headers = None)

(* ---------- backend-client types.rs (1) ---------- *)

let () =
  let decoded =
    B.workspace_messages_of_json
      (json_of
         "{\"messages\":[\
          {\"message_id\":\"headline-id\",\"message_type\":\"headline\",\
          \"message_body\":\"Headline body\",\
          \"created_at\":\"2026-06-14T00:00:00Z\",\"archived_at\":null},\
          {\"message_id\":\"announcement-id\",\
          \"message_type\":\"announcement\",\
          \"message_body\":\"Announcement body\",\
          \"created_at\":\"2026-06-14T01:00:00Z\",\"archived_at\":null},\
          {\"message_id\":\"unknown-id\",\"message_type\":\"unknown\",\
          \"message_body\":\"Unknown body\"}]}")
  in
  let expected : B.codex_workspace_messages_response =
    {
      B.workspace_messages =
        [
          {
            B.message_id = "headline-id";
            message_type = B.Message_headline;
            message_body = "Headline body";
            message_created_at = Some "2026-06-14T00:00:00Z";
            message_archived_at = None;
          };
          {
            B.message_id = "announcement-id";
            message_type = B.Message_announcement;
            message_body = "Announcement body";
            message_created_at = Some "2026-06-14T01:00:00Z";
            message_archived_at = None;
          };
          {
            B.message_id = "unknown-id";
            message_type = B.Message_unknown;
            message_body = "Unknown body";
            message_created_at = None;
            message_archived_at = None;
          };
        ];
    }
  in
  check "workspace_messages_response_deserializes_messages"
    (decoded = Ok expected)

(* ---------- backend-client client_request_tests.rs (9) ---------- *)

let () =
  let chatgpt = B.backend_client_new "https://chatgpt.com" in
  let custom =
    B.backend_client_for_config_endpoint "https://config.example.com"
  in
  check "only_chatgpt_requests_validate_fedramp_claims"
    (B.with_bearer_token_decision chatgpt ~token_present:true
       ~claims:B.Claims_json_data_error
     = B.Bearer_rejected "Invalid ChatGPT access token claims"
     && B.with_bearer_token_decision custom ~token_present:true
          ~claims:B.Claims_json_data_error
        = B.Bearer_accepted false
     && B.with_bearer_token_decision chatgpt ~token_present:true
          ~claims:(B.Claims_ok true)
        = B.Bearer_accepted true
     && B.with_bearer_token_decision chatgpt ~token_present:true
          ~claims:B.Claims_opaque
        = B.Bearer_accepted false)

let () =
  let transport_calls = ref 0 in
  let client =
    B.backend_client_new_with_factory "https://example.test"
      ~outbound_proxy_policy:"RespectSystemProxy"
      ~allows_system_proxy_fallback:false
      ~network_policy_acquire:(Some (fun _ -> false))
  in
  let denied =
    B.get_config_bundle client
      ~transport:(fun _ _ _ ->
        incr transport_calls;
        Ok ("{}", "application/json"))
      ~auth_headers
  in
  check "client_preserves_supplied_factory_and_typed_policy_denial"
    (client.B.client_outbound_proxy_policy = "RespectSystemProxy"
     && (match denied with
         | Error (B.Request_policy_denied _) -> true
         | _ -> false)
     && !transport_calls = 0)

let () =
  let retry_seen = ref [] in
  let first_calls = ref 0 in
  let first _url _headers =
    incr first_calls;
    B.Bootstrap_route_error `Connect
  in
  let retry url headers =
    retry_seen := (url, headers) :: !retry_seen;
    Ok ("{}", "application/json")
  in
  let run base_url =
    let client = fallback_client base_url in
    let bundle =
      E.get_config_bundle_bootstrap client ~auth_headers ~first ~retry
    in
    let accounts =
      E.get_accounts_check_bootstrap client ~auth_headers ~first ~retry
    in
    (bundle, accounts)
  in
  let codex_bundle, codex_accounts = run "http://127.0.0.1:0" in
  let chatgpt_bundle, chatgpt_accounts =
    run "http://127.0.0.1:0/backend-api"
  in
  let retries = List.rev !retry_seen in
  check "bootstrap_gets_resolve_each_fallback_destination_and_preserve_headers"
    (Result.is_ok codex_bundle && Result.is_ok codex_accounts
     && Result.is_ok chatgpt_bundle && Result.is_ok chatgpt_accounts
     && !first_calls = 4
     && List.map fst retries
        = [
            "http://127.0.0.1:0/api/codex/config/bundle";
            "http://127.0.0.1:0/api/codex/accounts/check";
            "http://127.0.0.1:0/backend-api/wham/config/bundle";
            "http://127.0.0.1:0/backend-api/wham/accounts/check";
          ]
     && List.for_all (fun (_, headers) -> headers_preserved headers)
          retries)

let () =
  let retry_calls = ref 0 in
  let retry _url _headers =
    incr retry_calls;
    Ok ("{}", "application/json")
  in
  let run_status status =
    let first _url _headers =
      if status = 200 then
        B.Bootstrap_response (Ok ("{}", "application/json"))
      else
        B.Bootstrap_response
          (Error
             ((B.Request_unexpected_status
                {
                  method_ = "GET";
                  url = "https://example.test";
                  status;
                  content_type = "application/json";
                  body = "{}";
                  identity_error_code = None;
                }) : B.request_error))
    in
    let client = fallback_client "https://example.test" in
    let bundle =
      E.get_config_bundle_bootstrap client ~auth_headers ~first ~retry
    in
    let accounts =
      E.get_accounts_check_bootstrap client ~auth_headers ~first ~retry
    in
    if status = 200 then Result.is_ok bundle && Result.is_ok accounts
    else
      let status_of = function
        | Error e -> B.request_error_status e
        | Ok _ -> None
      in
      status_of bundle = Some status
      && status_of accounts = Some status
  in
  let results =
    List.map run_status [ 200; 401; 403; 407; 429; 503 ]
  in
  check "bootstrap_gets_keep_default_responses_without_proxy_retry"
    (List.for_all Fun.id results && !retry_calls = 0)

let () =
  let retry_calls = ref 0 in
  let first _url _headers = B.Bootstrap_route_error `Connect in
  let retry _url _headers =
    incr retry_calls;
    Ok ("{}", "application/json")
  in
  let client = B.backend_client_new "http://127.0.0.1:0" in
  let bundle =
    E.get_config_bundle_bootstrap client ~auth_headers ~first ~retry
  in
  let accounts =
    E.get_accounts_check_bootstrap client ~auth_headers ~first ~retry
  in
  check "bootstrap_gets_honor_disabled_fallback"
    (Result.is_error bundle && Result.is_error accounts
     && !retry_calls = 0)

let () =
  let first_calls = ref 0 in
  let retry_calls = ref 0 in
  let first _url _headers =
    incr first_calls;
    B.Bootstrap_route_error `Connect
  in
  let retry _url _headers =
    incr retry_calls;
    Ok ("{}", "application/json")
  in
  let client =
    B.backend_client_new_with_factory "https://example.test"
      ~outbound_proxy_policy:"ReqwestDefault"
      ~allows_system_proxy_fallback:true
      ~network_policy_acquire:(Some (fun _ -> false))
  in
  let bundle =
    E.get_config_bundle_bootstrap client ~auth_headers ~first ~retry
  in
  let accounts =
    E.get_accounts_check_bootstrap client ~auth_headers ~first ~retry
  in
  let is_policy = function
    | Error (B.Request_policy_denied _) -> true
    | _ -> false
  in
  check "bootstrap_gets_preserve_network_policy_with_fallback_enabled"
    (is_policy bundle && is_policy accounts && !first_calls = 0
     && !retry_calls = 0)

let () =
  let retry_seen = ref [] in
  let first _url _headers = B.Bootstrap_route_error `Request in
  let retry url headers =
    retry_seen := (url, headers) :: !retry_seen;
    Ok ("{}", "application/json")
  in
  let client = fallback_client "http://127.0.0.1:9" in
  let accounts =
    E.exec_bootstrap_get client
      ~url:"http://127.0.0.1:9/api/codex/accounts/check"
      ~auth_headers ~first ~retry
  in
  let bundle =
    E.exec_bootstrap_get client
      ~url:"http://127.0.0.1:9/api/codex/config/bundle"
      ~auth_headers ~first ~retry
  in
  check "bootstrap_gets_retry_post_connect_failure_with_system_proxy"
    (accounts = Ok ("{}", "application/json")
     && bundle = Ok ("{}", "application/json")
     && List.for_all
          (fun (_, headers) -> headers_preserved headers)
          !retry_seen)

let () =
  let retry_calls = ref 0 in
  let first _url _headers = B.Bootstrap_timed_out in
  let retry _url _headers =
    incr retry_calls;
    Ok ("{}", "application/json")
  in
  let client = fallback_client "http://127.0.0.1:9" in
  let bundle =
    E.get_config_bundle_bootstrap client ~auth_headers ~first ~retry
  in
  check "bootstrap_get_recovers_from_stalled_body_before_cloud_startup_timeout"
    (Result.is_ok bundle && !retry_calls = 1
     && B.bootstrap_get_timeout_secs = 5)

let () =
  let run code =
    let transport _method _url _headers =
      Error
        ((B.Request_unexpected_status
           {
             method_ = "GET";
             url = "https://example.test/api/codex/accounts/check";
             status = 401;
             content_type = "application/json";
             body = "{\"detail\":\"Unauthorized\"}";
             identity_error_code = Some code;
           }) : B.request_error)
    in
    let client = B.backend_client_new "https://example.test" in
    match B.get_accounts_check client ~transport ~auth_headers with
    | Error e ->
        (B.request_error_status e, B.request_error_is_unauthorized e)
    | Ok _ -> (None, false)
  in
  check "identity_header_errors_preserve_credential_recovery"
    (run "invalid_agent_instance_assertion" = (Some 401, false)
     && run "token_expired" = (Some 401, true))

(* ---------- cloud-client client_tests.rs (7) ---------- *)

let credentials =
  match
    B.cloud_credentials_new ~bearer_token:"synthetic-token"
      ~account_id:"synthetic-account"
  with
  | Ok credentials -> credentials
  | Error _ -> failwith "credentials fixture"

let cloud_client ?(catalog_acquire = fun () -> true) () =
  match
    E.cloud_client_new ~policy_managed:false
      ~policy_acquire_unsupported_ok:true ~catalog_acquire
      "https://example.com" credentials
  with
  | Ok client -> client
  | Error _ -> failwith "cloud client fixture"

let prewarm_bytes ~model ~model_provider ~environment ~service_name
    ~effort =
  E.prewarm_request_bytes
    (B.prewarm_request_of ~model ~model_provider ~environment
       ~service_name ~effort)

let () =
  let service_name = Some "codex_cloud" in
  let none_bytes =
    prewarm_bytes ~model:None ~model_provider:None ~environment:None
      ~service_name ~effort:(Some "high")
  in
  let project : B.project_environment =
    {
      B.project_name = "App";
      origin_urls =
        [
          "git@github.com:acme/app.git";
          "https://github.com/acme/lib.git";
        ];
      project_cwd = Some "/workspace/acme/app";
    }
  in
  let project_bytes =
    prewarm_bytes ~model:None ~model_provider:None
      ~environment:(Some (B.Selection_project project)) ~service_name
      ~effort:None
  in
  let saved_bytes =
    prewarm_bytes ~model:None ~model_provider:None
      ~environment:(Some (B.Selection_saved "ws~asenvcfg_saved"))
      ~service_name ~effort:None
  in
  let plugins = "\xe2\x01\x07\x0a\x05codex" in
  let service = "\xc2\x01\x0bcodex_cloud" in
  check "prewarm_defers_readiness_for_explicit_environments"
    (none_bytes
     = "\x2a\x06\x52\x04high" ^ "\x52\x04\x0a\x02\x0a\x00" ^ service
       ^ plugins
     && project_bytes
        = "\x52\x73\x0a\x71\x0a\x6f\x0a\x0d" ^ "asenvcfg_base"
          ^ "\x12\x13/workspace/acme/app"
          ^ "\x1a\x49\x0a\x42\x0a\x1d\x2a\x1b"
          ^ "git@github.com:acme/app.git"
          ^ "\x0a\x21\x2a\x1f" ^ "https://github.com/acme/lib.git"
          ^ "\x12\x03App" ^ service ^ plugins ^ "\xe8\x01\x01"
     && saved_bytes
        = "\x52\x17\x0a\x15\x0a\x13\x0a\x11ws~asenvcfg_saved" ^ service
          ^ plugins ^ "\xe8\x01\x01")

let () =
  let responses =
    ref
      [
        Ok (200, "data");
        Ok (200, "large");
        Ok (403, "private error");
      ]
  in
  let seen = ref [] in
  let transport url headers =
    seen := (url, headers) :: !seen;
    match !responses with
    | response :: rest ->
        responses := rest;
        response
    | [] -> Error "no fixture response"
  in
  let client = cloud_client () in
  let read () =
    E.read_environment_file client ~transport
      ~environment_id:"vm/A" ~root:"file:///workspace"
      ~path:"file:///workspace/test%20%23%3F.md" ~max_bytes:4
  in
  let first = read () in
  let second = read () in
  let third = read () in
  let guarded_calls = List.length !seen in
  let guarded =
    E.read_environment_file client ~transport ~environment_id:".."
      ~root:"file:///workspace" ~path:"file:///workspace/x"
      ~max_bytes:4
  in
  let url, headers = List.hd (List.rev !seen) in
  check "environment_file_preview_bounds_the_download_and_keeps_failures_private"
    (first = Ok "data"
     && second = Error B.Cloud_file_preview_too_large
     && third = Error B.Cloud_file_preview_unavailable
     && guarded = Error B.Cloud_file_preview_unavailable
     && List.length !seen = guarded_calls
     && url
        = "https://example.com/v1/environments/vm%2FA/file\
           ?root=file%3A%2F%2F%2Fworkspace\
           &path=file%3A%2F%2F%2Fworkspace%2Ftest%2520%2523%253F.md"
     && List.assoc_opt "chatgpt-account-id" headers
        = Some "synthetic-account"
     && List.assoc_opt "authorization" headers
        = Some "Bearer synthetic-token"
     && List.assoc_opt "x-openai-product-sku" headers = Some "codex"
     && not
          (contains
             (B.cloud_error_to_string B.Cloud_file_preview_unavailable)
             "private"))

let () =
  let pages =
    ref
      [
        "{\"data\":[{\"id\":\"asenvcfg_base\",\"name\":\"Default\",\
         \"status\":\"ready\"}],\"nextCursor\":\"a+b\"}";
        "{\"data\":[\
         {\"id\":\"asenvcfg_setup\",\"name\":\"Setup Rust\",\
         \"status\":\"ready\",\"latestReadyVersionId\":\"v1\",\
         \"versionRevision\":1},\
         {\"id\":\"asenvcfg_personal\",\"name\":\"Personal Rust\",\
         \"status\":\"ready\",\"latestReadyVersionId\":\"v1\",\
         \"versionRevision\":2},\
         {\"id\":\"draft\",\"name\":\"Draft\",\"status\":\"draft\"},\
         {\"id\":\"archived\",\"name\":\"Archived\",\
         \"status\":\"archived\",\"latestReadyVersionId\":\"old\"},\
         {\"id\":\"unready\",\"name\":\"Unready\",\"status\":\"ready\"}],\
         \"nextCursor\":null}";
        "{\"data\":[\
         {\"id\":\"asenvcfg_personal\",\"name\":\"Personal Rust\",\
         \"status\":\"ready\",\"latestReadyVersionId\":\"v1\",\
         \"versionRevision\":2},\
         {\"id\":\"ws~asenvcfg_saved\",\"name\":\"Team Rust\",\
         \"status\":\"pending\",\"latestReadyVersionId\":\"v1\",\
         \"versionRevision\":2}],\"nextCursor\":null}";
      ]
  in
  let seen = ref [] in
  let transport url headers =
    seen := (url, headers) :: !seen;
    match !pages with
    | page :: rest ->
        pages := rest;
        Ok (200, page)
    | [] -> Error "no fixture page"
  in
  let client = cloud_client () in
  let listed = E.list_saved_environments client ~transport in
  let requests = List.rev !seen in
  let repeated =
    E.list_saved_environments client
      ~transport:(fun _ _ ->
        Ok
          ( 200,
            "{\"data\":[],\"nextCursor\":\"same\"}" ))
  in
  check "saved_environment_catalog_follows_each_scope_cursor"
    (listed
     = Ok
         [
           {
             B.environment_id = "asenvcfg_personal";
             environment_name = "Personal Rust";
             workspace_shared = false;
           };
           {
             B.environment_id = "ws~asenvcfg_saved";
             environment_name = "Team Rust";
             workspace_shared = true;
           };
         ]
     && List.map fst requests
        = [
            "https://example.com/v2/environment-configs\
             ?scope=user&limit=100&omitDraft=true";
            "https://example.com/v2/environment-configs\
             ?scope=user&limit=100&omitDraft=true&cursor=a%2Bb";
            "https://example.com/v2/environment-configs\
             ?scope=workspace&limit=100&omitDraft=true";
          ]
     && List.for_all
          (fun (_, headers) ->
            List.assoc_opt "chatgpt-account-id" headers
            = Some "synthetic-account"
            && List.assoc_opt "x-openai-product-sku" headers
               = Some "codex")
          requests
     && repeated = Error B.Cloud_environment_catalog_unavailable)

let () =
  let plugins = "\xe2\x01\x07\x0a\x05codex" in
  let default_bytes =
    prewarm_bytes ~model:None ~model_provider:None ~environment:None
      ~service_name:None ~effort:None
  in
  let model_bytes =
    prewarm_bytes ~model:(Some "m") ~model_provider:(Some "p")
      ~environment:None ~service_name:None ~effort:None
  in
  check "prewarm_uses_managed_defaults_and_preserves_resolved_settings"
    (default_bytes = "\x52\x04\x0a\x02\x0a\x00" ^ plugins
     && model_bytes
        = "\x52\x04\x0a\x02\x0a\x00" ^ "\x7a\x01m" ^ "\x82\x01\x01p"
          ^ plugins
     && B.prewarm_thread_bytes "thread" = "\xfa\x01\x00thread"
     && B.default_environment_config_id = "asenvcfg_base")

let () =
  let unsafe =
    [
      "http://example.com";
      "https://user:secret@example.com";
      "https://example.com?token=secret";
      "https://example.com#secret";
      "https://example.com/grpc";
    ]
  in
  let rejected endpoint =
    E.cloud_client_new ~policy_managed:false
      ~policy_acquire_unsupported_ok:true
      ~catalog_acquire:(fun () -> true) endpoint credentials
    = Error B.Cloud_invalid_endpoint
  in
  check "rejects_unsafe_origins_and_redacts_credentials"
    (List.for_all rejected unsafe
     && (match
           B.cloud_credentials_new ~bearer_token:"secret\nvalue"
             ~account_id:"account"
         with
         | Error _ -> true
         | Ok _ -> false)
     && not (contains (B.cloud_credentials_debug credentials) "synthetic")
     && Result.is_ok
          (E.cloud_client_new ~policy_managed:false
             ~policy_acquire_unsupported_ok:true
             ~catalog_acquire:(fun () -> true) "https://example.com"
             credentials)
     && Result.is_ok
          (E.cloud_client_new ~policy_managed:false
             ~policy_acquire_unsupported_ok:true
             ~catalog_acquire:(fun () -> true) "http://127.0.0.1:1234"
             credentials))

let () =
  let rejected ~policy_managed ~policy_acquire_unsupported_ok =
    E.cloud_client_new ~policy_managed
      ~policy_acquire_unsupported_ok
      ~catalog_acquire:(fun () -> true) "http://127.0.0.1:1234"
      credentials
    = Error B.Cloud_invalid_endpoint
  in
  check "loopback_http_rejects_managed_and_endpoint_restricted_policies"
    (rejected ~policy_managed:true
       ~policy_acquire_unsupported_ok:true
     && rejected ~policy_managed:false
          ~policy_acquire_unsupported_ok:false
     && Result.is_ok
          (E.cloud_client_new ~policy_managed:true
             ~policy_acquire_unsupported_ok:false
             ~catalog_acquire:(fun () -> true) "https://example.com"
             credentials))

let () =
  let current = ref true in
  let client =
    cloud_client ~catalog_acquire:(fun () -> !current) ()
  in
  let before = E.model_catalog_is_current client in
  let matches = E.cloud_client_matches_account client "synthetic-account" in
  let mismatches =
    E.cloud_client_matches_account client "different-account"
  in
  current := false;
  (* A later republish does not revive the bound catalog read. *)
  let after = E.model_catalog_is_current client in
  check "model_catalog_delivery_rejects_a_revoked_account"
    (before && matches && not mismatches && not after)

let () =
  Printf.printf "cloud-backend round15: %d/%d checks, %d failures\n%!"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
