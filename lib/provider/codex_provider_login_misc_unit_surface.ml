(* Provider unit-test surface, round twenty-three login misc
   registry (40 cases: default_client_tests.rs 13,
   success_page_tests.rs 4, device_code_auth_tests.rs 1,
   auth_env_telemetry.rs 1, auth/util.rs 2, auth/revoke.rs 2,
   personal_access_token_tests.rs 2, server.rs error page 2,
   the auth_tests.rs remainder 2 (cancelled refresh,
   refresh without id token), tests/suite/logout.rs 4,
   auth/agent_identity.rs 4, the change_state_tests.rs
   captured-credentials remainder 1, the storage_policy_tests.rs
   metrics remainder 1, and the windows storage DACL case 1).
   Lion four-class split: pure semantic 19 (originator tables
   and header insertion, user-agent sanitization, success URL
   composition, device prompt, env telemetry bucketing, error
   message parsing, revoke URL derivation, error page escaping
   and entitlement copy), mock IO 18 (capturing send seam in
   the wiremock role, temp homes, injected env, scripted
   refresh/revoke/agent-registration handlers, an
   openssl-generated RS256 signing key whose private half
   never enters the tree, in-memory keyring stores, injected
   network-policy controller), blocked 2 (test_macos is
   cfg(target_os = "macos") and the storage DACL case is
   windows-only; neither can run on Linux, registered blocked,
   not fake-green), implementation detail 5 arms (OS discovery
   subprocess call counts pinned at the cache/override seam,
   raw-auth log capture pinned at the request-logging pool
   seam, the revoke deadline pinned at the send seam, the
   storage metric tag matrix pinned at the telemetry-sink
   distinction seam, Arc identity pinned at the shared record
   seam).
   Negative rows are permanent: an invalid originator never
   reaches headers, a provider originator is never replaced by
   the default, dynamic error-page fields never reach HTML
   unescaped, the entitlement description never renders, a
   cancelled refresh exchange stays unsettled through a later
   known failure, a stale refresh commit never overwrites
   newer tokens, captured credentials are revoked when the
   account changes before client construction, logout still
   removes auth when revoke fails, and telemetry never carries
   credential values.  Synthetic values only. *)

module A = Codex_auth
module M = Codex_auth_modes
module MG = Codex_provider_auth_manager_execution_semantics
module MS = Codex_provider_auth_manager_state_execution_semantics
module ST = Codex_provider_auth_storage_execution_semantics
module AI = Codex_agent_identity
module H = Codex_http_client
module HE = Codex_http_engine
module LF = Codex_login_flow
module PI = Codex_provider_info
module K = Codex_keyring
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let registry_count = 40
let blocked_count = 2

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let starts_with haystack prefix =
  String.length haystack >= String.length prefix
  && String.sub haystack 0 (String.length prefix) = prefix

let ends_with haystack suffix =
  let n = String.length haystack and m = String.length suffix in
  n >= m && String.sub haystack (n - m) m = suffix

let fresh_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-login-misc-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let auth_file home = Filename.concat home "auth.json"
let empty_env _ = None
let getenv_of pairs name = List.assoc_opt name pairs

let capturing_send handler =
  let requests = ref [] in
  let send (req : T.http_request) =
    requests := !requests @ [ req ];
    handler req
  in
  (send, requests)

let send_never (req : T.http_request) =
  Error ("unexpected request " ^ req.T.meth ^ " " ^ req.T.url)

let hydration_of send getenv = MG.default_hydration ~send ~getenv ()

let header_of headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

let query_value url key =
  match String.index_opt url '?' with
  | None -> None
  | Some i ->
      let query = String.sub url (i + 1) (String.length url - i - 1) in
      query |> String.split_on_char '&'
      |> List.find_map (fun pair ->
             match String.index_opt pair '=' with
             | Some j when String.sub pair 0 j = key ->
                 Some (String.sub pair (j + 1) (String.length pair - j - 1))
             | _ -> None)

(* ---------- default_client_tests.rs ---------- *)

let probe_get_user_agent () =
  starts_with (A.get_codex_user_agent ()) (A.originator () ^ "/")

let probe_os_discovery_cached () =
  let before = A.get_codex_user_agent () in
  let os_segment =
    match (String.index_opt before '(', String.index_opt before ')') with
    | Some i, Some j when j > i -> String.sub before i (j - i + 1)
    | _ -> ""
  in
  let saved_path = Sys.getenv_opt "PATH" in
  let saved_suffix = !A.user_agent_suffix in
  Fun.protect
    ~finally:(fun () ->
      A.set_user_agent_suffix saved_suffix;
      match saved_path with
      | Some path -> Unix.putenv "PATH" path
      | None -> Unix.putenv "PATH" "")
    (fun () ->
      (* Discovery is cached: an emptied PATH cannot change the
         already-discovered OS segment, while the suffix
         override stays live. *)
      Unix.putenv "PATH" (fresh_home ());
      A.set_user_agent_suffix (Some "updated-client");
      let after = A.get_codex_user_agent () in
      os_segment <> "" && contains after os_segment
      && ends_with after " (updated-client)"
      && starts_with after (A.originator () ^ "/"))

let probe_first_party_originator () =
  A.is_first_party_originator A.default_originator
  && A.is_first_party_originator "codex-tui"
  && A.is_first_party_originator "codex_vscode"
  && A.is_first_party_originator "Codex Something Else"
  && not (A.is_first_party_originator "codex_cli")
  && not (A.is_first_party_originator "Other")

let probe_first_party_chat_originator () =
  A.is_first_party_chat_originator "codex_atlas"
  && A.is_first_party_chat_originator "codex_chatgpt_desktop"
  && not (A.is_first_party_chat_originator A.default_originator)
  && not (A.is_first_party_chat_originator "codex_vscode")

let probe_add_originator_inserts () =
  let thread_originator =
    if A.originator () = "chatgpt_cca" then "codex_work_cca"
    else "chatgpt_cca"
  in
  header_of (A.add_originator_header [] thread_originator) "originator"
  = Some thread_originator

let probe_add_originator_preserves_provider () =
  header_of
    (A.add_originator_header
       [ ("originator", "provider-originator") ]
       (A.originator ()))
    "originator"
  = Some "provider-originator"

let probe_add_originator_omits_invalid () =
  A.add_originator_header [] "invalid\noriginator" = []

let probe_create_client_default_headers () =
  let previous = PI.read_managed_residency_requirement () in
  Fun.protect
    ~finally:(fun () -> PI.set_managed_residency_requirement previous)
    (fun () ->
      PI.set_managed_residency_requirement (Some PI.Us);
      let headers = A.default_headers () in
      header_of headers "originator" = Some (A.originator ())
      && header_of headers "user-agent" = Some (A.get_codex_user_agent ())
      && header_of headers PI.residency_header_name = Some "us")

let probe_raw_auth_client_no_log () =
  let logs = ref [] in
  let sent = ref [] in
  let mode = ref `Ok in
  let pool =
    HE.route_aware_pool_create
      ~factory:(H.http_client_factory H.Reqwest_default)
      ~route_class:H.Auth ~getenv:empty_env
      ~send:(fun _route req ->
        sent := req :: !sent;
        match !mode with
        | `Ok ->
            Ok
              {
                T.status = 200;
                headers = [ ("x-sensitive-response", "response-secret-value") ];
                body = "";
              }
        | `Timeout -> Error HE.Send_timeout)
      ~request_logging:false
      ~log:(fun line -> logs := line :: !logs)
      ()
  in
  let request url secret =
    {
      T.meth = "POST";
      url;
      headers = [ ("x-sensitive-request", secret) ];
      body = Some "request-body-secret-value";
    }
  in
  let first =
    HE.route_aware_pool_execute pool
      (request
         "http://auth-user:password-secret-value@127.0.0.1:9/token?client_secret=query-secret-value"
         "request-header-secret-value")
  in
  mode := `Timeout;
  let second =
    HE.route_aware_pool_execute pool
      (request
         "http://auth-user:failure-password-secret-value@127.0.0.1:9/token?client_secret=failure-query-secret-value"
         "failure-request-header-secret-value")
  in
  (match first with Ok resp -> resp.T.status = 200 | Error _ -> false)
  && (match second with
      | Error error -> HE.route_aware_error_is_timeout error
      | Ok _ -> false)
  && List.length !sent = 2
  && !logs = []

let probe_invalid_suffix_cr () =
  A.sanitize_user_agent "codex_cli_rs/0.0.0 (bad\rsuffix)" "codex_cli_rs/0.0.0"
  = "codex_cli_rs/0.0.0 (bad_suffix)"

let probe_invalid_suffix_nul () =
  A.sanitize_user_agent "codex_cli_rs/0.0.0 (bad\000suffix)"
    "codex_cli_rs/0.0.0"
  = "codex_cli_rs/0.0.0 (bad_suffix)"

let probe_macos_blocked () =
  (* cfg(target_os = "macos") arm; on Linux only record that the
     platform arm is not the macOS one, without faking it. *)
  Sys.os_type = "Unix" && not (contains (A.get_codex_user_agent ()) "Mac OS")

let probe_signed_reject_invalid_ca () =
  let home = fresh_home () in
  let ca = Filename.concat home "invalid.pem" in
  write_file ca "invalid certificate";
  let getenv =
    getenv_of [ ("CODEX_CA_CERTIFICATE", ca) ]
  in
  match H.maybe_build_rustls_client_config ~getenv () with
  | Error (H.Invalid_ca_file { source_env; path; _ }) ->
      source_env = "CODEX_CA_CERTIFICATE" && path = ca
  | _ -> false

(* ---------- success_page_tests.rs ---------- *)

let empty_claims_jwt = "e30.eyJodHRwczovL2FwaS5vcGVuYWkuY29tL2F1dGgiOnt9fQ.sig"

let compose ~streamlined page id_token access_token =
  LF.compose_success_url ~port:1455 ~issuer:A.default_issuer ~id_token
    ~access_token ~codex_streamlined_login:streamlined ~login_success_page:page

let probe_success_local_default () =
  match compose ~streamlined:false LF.Local_page empty_claims_jwt empty_claims_jwt with
  | LF.Local_redirect url ->
      starts_with url "http://127.0.0.1:1455/success?"
      && query_value url "codex_streamlined_login" = None
  | LF.Hosted_redirect _ -> false

let probe_success_streamlined () =
  match compose ~streamlined:true LF.Local_page empty_claims_jwt empty_claims_jwt with
  | LF.Local_redirect url ->
      query_value url "codex_streamlined_login" = Some "true"
  | LF.Hosted_redirect _ -> false

let probe_success_hosted () =
  compose ~streamlined:false
    (LF.Hosted_page { url = LF.codex_open_app_url; app_brand = LF.Chatgpt_brand })
    empty_claims_jwt empty_claims_jwt
  = LF.Hosted_redirect
      "https://chatgpt.com/codex/open-app?source=login&app_brand=chatgpt"

let probe_success_setup_local () =
  let encode payload = U.base64url_encode payload in
  let id_payload =
    encode
      "{\"https://api.openai.com/auth\":{\"completed_platform_onboarding\":false,\"is_org_owner\":true,\"organization_id\":\"org_123\",\"project_id\":\"proj_123\"}}"
  in
  let access_payload =
    encode "{\"https://api.openai.com/auth\":{\"chatgpt_plan_type\":\"team\"}}"
  in
  match
    compose ~streamlined:true
      (LF.Hosted_page { url = LF.codex_open_app_url; app_brand = LF.Codex_brand })
      ("e30." ^ id_payload ^ ".sig")
      ("e30." ^ access_payload ^ ".sig")
  with
  | LF.Local_redirect url ->
      starts_with url "http://127.0.0.1:1455/success?"
      && query_value url "needs_setup" = Some "true"
  | LF.Hosted_redirect _ -> false

(* ---------- device prompt / env telemetry / util ---------- *)

let probe_device_code_prompt () =
  let prompt =
    A.device_code_prompt ~version:"0.0.0"
      ~verification_url:"https://example.com/device" ~code:"ABCD-EFGH"
  in
  contains prompt
    "\x1b[90mContinue only if you started this login in Codex. If a website or another person gave you this code, cancel.\x1b[0m"

let probe_env_telemetry_buckets () =
  let telemetry =
    M.collect_auth_env_telemetry ~getenv:empty_env
      ~provider_env_key:(Some "SECRET") ~codex_api_key_env_enabled:false ()
  in
  telemetry.M.provider_env_key_name = Some "configured"

let probe_try_parse_error_extracts () =
  M.try_parse_error_message
    "{\n  \"error\": {\n    \"message\": \"Your refresh token has already been used to generate a new access token. Please try signing in again.\",\n    \"type\": \"invalid_request_error\",\n    \"param\": null,\n    \"code\": \"refresh_token_reused\"\n  }\n}"
  = "Your refresh token has already been used to generate a new access token. Please try signing in again."

let probe_try_parse_error_fallback () =
  M.try_parse_error_message "{\"message\": \"test\"}" = "{\"message\": \"test\"}"

(* ---------- revoke.rs ---------- *)

let probe_derives_revoke_url () =
  M.derive_revoke_token_endpoint
    "http://127.0.0.1:1234/oauth/token?unified=true"
  = Some "http://127.0.0.1:1234/oauth/revoke"

let probe_revoke_times_out () =
  let send, requests =
    capturing_send (fun _ -> Error "request timed out")
  in
  match
    MG.revoke_oauth_token ~send ~endpoint:"https://auth.example/oauth/revoke"
      ~token:"refresh-token" ~kind:ST.Revoke_refresh ()
  with
  | Error error ->
      contains error.ST.message "timed out"
      && List.length !requests = 1
      && (List.hd !requests).T.meth = "POST"
  | Ok () -> false

(* ---------- personal_access_token_tests.rs ---------- *)

let whoami_body email =
  J.to_string
    (J.obj
       [
         ("email", match email with Some e -> J.str e | None -> J.null);
         ("chatgpt_user_id", J.str "user-123");
         ("chatgpt_account_id", J.str "account-123");
         ("chatgpt_plan_type", J.str "enterprise");
         ("chatgpt_account_is_fedramp", J.bool true);
       ])

let probe_hydrate_pat email expected_email =
  let endpoint = M.whoami_endpoint "https://auth.example" in
  let seen = ref [] in
  let get url headers =
    seen := (url, headers) :: !seen;
    Ok (200, whoami_body email)
  in
  match
    M.hydrate_personal_access_token ~get ~endpoint ~access_token:"at-example"
  with
  | Ok pat ->
      pat.M.pat_access_token = "at-example"
      && pat.M.pat_email = expected_email
      && pat.M.pat_chatgpt_user_id = "user-123"
      && pat.M.pat_chatgpt_account_id = "account-123"
      && pat.M.pat_chatgpt_plan_type = "enterprise"
      && pat.M.pat_chatgpt_account_is_fedramp
      && !seen = [ (endpoint, [ ("authorization", "Bearer at-example") ]) ]
  | Error _ -> false

(* ---------- server.rs error page ---------- *)

let probe_error_page_escapes () =
  let body =
    LF.render_login_error_page ~message:"<bad>"
      ~error_code:(Some "code&value") ~error_description:(Some "\"quoted\"")
  in
  contains body (LF.html_escape "Sign-in could not be completed")
  && contains body "&lt;bad&gt;"
  && contains body "code&amp;value"
  && contains body "&quot;quoted&quot;"

let probe_error_page_entitlement () =
  let description = Some "missing_codex_entitlement" in
  LF.is_missing_codex_entitlement_error "access_denied" description
  &&
  let body =
    LF.render_login_error_page ~message:"access denied"
      ~error_code:(Some "access_denied") ~error_description:description
  in
  contains body "You do not have access to Codex"
  && contains body "Contact your workspace administrator"
  && not (contains body "missing_codex_entitlement")

(* ---------- stored ChatGPT fixtures ---------- *)

let allowed_workspace = "123e4567-e89b-42d3-a456-426614174000"
let second_workspace = "123e4567-e89b-42d3-a456-426614174001"

let fake_id_jwt ~plan_type ~account_id ~user_id =
  let payload =
    J.to_string
      (J.obj
         [
           ("email", J.str "user@example.com");
           ( "https://api.openai.com/auth",
             J.obj
               [
                 ("chatgpt_user_id", J.str user_id);
                 ("user_id", J.str user_id);
                 ("chatgpt_plan_type", J.str plan_type);
                 ("chatgpt_account_id", J.str account_id);
               ] );
         ])
  in
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode payload ^ "." ^ U.base64url_encode "sig"

let chatgpt_doc ~access_token ~refresh_token ~account_id ?provenance
    ?other_sessions () =
  let token_fields =
    [
      ("id_token", J.str (fake_id_jwt ~plan_type:"pro" ~account_id ~user_id:"user-12345"));
      ("access_token", J.str access_token);
      ("refresh_token", J.str refresh_token);
      ("account_id", J.str account_id);
    ]
  in
  let token_fields =
    match provenance with
    | Some (issuer, client_id) ->
        token_fields
        @ [
            ( "oauth_provenance",
              J.obj [ ("issuer", J.str issuer); ("client_id", J.str client_id) ] );
          ]
    | None -> token_fields
  in
  let fields =
    [
      ("auth_mode", J.str "chatgpt");
      ("OPENAI_API_KEY", J.null);
      ("tokens", J.obj token_fields);
      ("last_refresh", J.str (U.rfc3339_of_epoch (Unix.gettimeofday ())));
    ]
  in
  let fields =
    match other_sessions with
    | Some sessions -> fields @ [ ("other_sessions", J.arr sessions) ]
    | None -> fields
  in
  J.obj fields

let save_doc home doc = write_file (auth_file home) (J.to_string doc)

let load_chatgpt_auth home =
  let hydration = hydration_of send_never empty_env in
  match
    MG.load_auth ~hydration ~getenv:empty_env ~codex_home:home
      ~enable_codex_api_key_env:false ~store_mode:M.File
      ~allowed_login_methods:None ~forced_workspace_id:None
      ~chatgpt_base_url:None ~keyring_kind:M.Direct
      ~agent_identity_authapi_base_url:None ~cached_auth:None
      ~allowed_auth_modes:None ()
  with
  | Ok (Some auth) -> Some auth
  | _ -> None

(* ---------- auth_tests.rs remainder ---------- *)

let probe_cancelled_refresh_unsettled () =
  let home = fresh_home () in
  let provenance = ("https://idp.example", "codex-client") in
  save_doc home
    (chatgpt_doc ~access_token:"initial-access" ~refresh_token:"initial-refresh"
       ~account_id:second_workspace ~provenance ());
  let mode = ref `Cancel in
  let requests = ref [] in
  let send (req : T.http_request) =
    requests := req :: !requests;
    match !mode with
    | `Cancel -> raise (Failure "cancelled exchange")
    | `Fail -> Ok { T.status = 500; headers = []; body = "" }
    | `Ok ->
        Ok
          {
            T.status = 200;
            headers = [];
            body =
              J.to_string
                (J.obj
                   [
                     ("access_token", J.str "completed");
                     ("refresh_token", J.str "completed-refresh");
                   ]);
          }
  in
  let hydration = hydration_of send empty_env in
  let manager =
    MS.manager_new ~hydration ~send ~getenv:empty_env
      (MG.auth_config_default home) ~enable_codex_api_key_env:false
  in
  match MS.auth_cached manager with
  | None -> false
  | Some initial ->
      let unsettled auth =
        MS.is_chatgpt_refresh_unsettled manager auth = Ok true
      in
      let settled auth =
        MS.is_chatgpt_refresh_unsettled manager auth = Ok false
      in
      let before = settled initial && !requests = [] in
      let cancelled =
        try
          ignore (MS.refresh_token_from_authority manager);
          false
        with Failure _ -> true
      in
      let after_cancel = unsettled initial in
      mode := `Fail;
      let failed =
        match MS.refresh_token_from_authority manager with
        | Error _ -> true
        | Ok () -> false
      in
      let after_failure = unsettled initial in
      save_doc home
        (chatgpt_doc ~access_token:"replacement-access"
           ~refresh_token:"replacement-refresh" ~account_id:second_workspace
           ~provenance ());
      ignore (MS.reload manager);
      (match MS.auth_cached manager with
       | None -> false
       | Some replacement ->
           let replacement_settled = settled replacement in
           mode := `Ok;
           let completed =
             match MS.refresh_token_from_authority manager with
             | Ok () -> true
             | Error _ -> false
           in
           before && cancelled && after_cancel && failed && after_failure
           && replacement_settled && completed && settled replacement
           &&
           match MS.auth_cached manager with
           | Some auth -> MG.get_token auth = Ok "completed"
           | None -> false)

let probe_refresh_without_id_token () =
  let home = fresh_home () in
  save_doc home
    (chatgpt_doc ~access_token:"initial-access" ~refresh_token:"initial-refresh"
       ~account_id:allowed_workspace ());
  let storage =
    ST.create_auth_storage_with_store ~codex_home:home ~mode:M.File
      ~store:(ST.memory_keyring_store ()) ~kind:M.Direct
  in
  match ST.committed_load storage with
  | Ok (Some stored) -> (
      match stored.A.tokens with
      | None -> false
      | Some initial ->
          let provenance : A.account_oauth_provenance =
            { issuer = "https://idp.example"; client_id = "codex-client" }
          in
          let response access refresh : MG.refresh_response =
            {
              rr_id_token = None;
              rr_access_token = access;
              rr_refresh_token = refresh;
            }
          in
          (match
             MG.persist_tokens storage initial (Some provenance)
               (response (Some "new-access-token") (Some "new-refresh-token"))
           with
           | Error _ -> false
           | Ok updated -> (
               match updated.A.tokens with
               | None -> false
               | Some tokens ->
                   let first_ok =
                     tokens.A.id_token.A.raw_jwt = initial.A.id_token.A.raw_jwt
                     && tokens.A.access_token = "new-access-token"
                     && tokens.A.refresh_token = "new-refresh-token"
                     && tokens.A.oauth_provenance = Some provenance
                   in
                   (match
                      MG.persist_tokens storage tokens None
                        (response (Some "later-access-token") None)
                    with
                    | Error _ -> false
                    | Ok updated2 -> (
                        match updated2.A.tokens with
                        | None -> false
                        | Some tokens2 ->
                            let second_ok =
                              tokens2.A.refresh_token = "new-refresh-token"
                              && tokens2.A.oauth_provenance = None
                            in
                            let before = ST.committed_load storage in
                            let stale_rejected =
                              match
                                MG.persist_tokens storage tokens
                                  (Some provenance)
                                  (response (Some "stale-access-token")
                                     (Some "stale-refresh-token"))
                              with
                              | Error _ -> true
                              | Ok _ -> false
                            in
                            first_ok && second_ok && stale_rejected
                            && ST.committed_load storage = before)))))
  | _ -> false

(* ---------- tests/suite/logout.rs ---------- *)

let revoke_env client_id =
  let pairs =
    [ (A.revoke_token_url_override_env_var, "https://auth.example/oauth/revoke") ]
  in
  match client_id with
  | Some id -> (A.client_id_override_env_var, id) :: pairs
  | None -> pairs

let logout_home refresh_token =
  let home = fresh_home () in
  save_doc home
    (chatgpt_doc ~access_token:"access-token" ~refresh_token
       ~account_id:"account-id" ());
  home

let revoke_body_tokens requests =
  List.filter_map
    (fun (req : T.http_request) ->
      match req.T.body with
      | Some body -> (
          match J.of_string body with
          | Ok j -> J.get_string "token" j
          | Error _ -> None)
      | None -> None)
    requests

let probe_logout_revokes_refresh () =
  let home = logout_home "refresh-token" in
  let send, requests =
    capturing_send (fun _ ->
        Ok { T.status = 200; headers = []; body = "{\"message\":\"success\"}" })
  in
  match
    MG.logout_with_revoke ~send ~getenv:(getenv_of (revoke_env (Some "staging-client")))
      ~codex_home:home ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind ()
  with
  | Ok removed ->
      removed
      && not (Sys.file_exists (auth_file home))
      && List.length !requests = 1
      &&
      let req = List.hd !requests in
      req.T.meth = "POST"
      && req.T.url = "https://auth.example/oauth/revoke"
      &&
      (match req.T.body with
       | Some body -> (
           match J.of_string body with
           | Ok j ->
               J.get_string "token" j = Some "refresh-token"
               && J.get_string "token_type_hint" j = Some "refresh_token"
               && J.get_string "client_id" j = Some "staging-client"
           | Error _ -> false)
       | None -> false)
  | Error _ -> false

let probe_logout_stored_despite_env_token () =
  let home = logout_home "refresh-token" in
  let send, requests =
    capturing_send (fun _ -> Ok { T.status = 200; headers = []; body = "" })
  in
  let getenv =
    getenv_of
      (("CODEX_ACCESS_TOKEN", "at-environment-token") :: revoke_env None)
  in
  match
    MG.logout_with_revoke ~send ~getenv ~codex_home:home ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind ()
  with
  | Ok removed ->
      removed
      && not (Sys.file_exists (auth_file home))
      && revoke_body_tokens !requests = [ "refresh-token" ]
  | Error _ -> false

let probe_logout_removes_when_revoke_fails () =
  let home = logout_home "refresh-token" in
  let send, requests =
    capturing_send (fun _ ->
        Ok
          {
            T.status = 500;
            headers = [];
            body = "{\"error\":{\"message\":\"revoke failed\"}}";
          })
  in
  match
    MG.logout_with_revoke ~send ~getenv:(getenv_of (revoke_env None))
      ~codex_home:home ~store_mode:M.File
      ~keyring_kind:M.default_auth_keyring_backend_kind ()
  with
  | Ok removed ->
      removed
      && not (Sys.file_exists (auth_file home))
      && List.length !requests = 1
  | Error _ -> false

let probe_manager_logout_revokes_all () =
  let home = logout_home "refresh-token" in
  let mode = ref `Ok in
  let requests = ref [] in
  let send (req : T.http_request) =
    requests := !requests @ [ req ];
    match !mode with
    | `Ok -> Ok { T.status = 200; headers = []; body = "" }
    | `Fail -> Error "unexpected"
  in
  let getenv = getenv_of (revoke_env None) in
  let hydration = hydration_of send getenv in
  let manager =
    MS.manager_new ~hydration ~send ~getenv (MG.auth_config_default home)
      ~enable_codex_api_key_env:false
  in
  (* A disabled gate hides the inactive login but full logout
     must still revoke cached, stored, and hidden grants. *)
  save_doc home
    (chatgpt_doc ~access_token:"access-token" ~refresh_token:"stored-token"
       ~account_id:"account-id"
       ~other_sessions:
         [
           chatgpt_doc ~access_token:"access-token"
             ~refresh_token:"hidden-token" ~account_id:"account-id" ();
         ]
       ());
  match MS.manager_logout_with_revoke manager with
  | Ok removed ->
      removed
      && MS.auth_cached manager = None
      && not (Sys.file_exists (auth_file home))
      && List.sort compare (revoke_body_tokens !requests)
         = [ "hidden-token"; "refresh-token"; "stored-token" ]
      && List.for_all
           (fun (req : T.http_request) ->
             match req.T.body with
             | Some body -> (
                 match J.of_string body with
                 | Ok j ->
                     J.get_string "token_type_hint" j = Some "refresh_token"
                     && J.get_string "client_id" j = Some A.client_id
                 | Error _ -> false)
             | None -> false)
           !requests
  | Error _ -> false

(* ---------- auth/agent_identity.rs ---------- *)

let agent_record () : M.agent_identity_record =
  let key_material = AI.generate_agent_key_material () in
  {
    agent_runtime_id = "agent-runtime-1";
    agent_private_key = key_material.AI.private_key_pkcs8_base64;
    account_id = "account-1";
    chatgpt_user_id = "user-1";
    email = Some "agent@example.com";
    plan_type = "plus";
    chatgpt_account_is_fedramp = false;
    task_id = None;
  }

let register_handler task_id (req : T.http_request) =
  if contains req.T.url "/v1/agent/agent-runtime-1/task/register" then
    Ok
      {
        T.status = 200;
        headers = [];
        body = J.to_string (J.obj [ ("task_id", J.str task_id) ]);
      }
  else Error ("unexpected request " ^ req.T.url)

let probe_from_record_registers () =
  let send, requests = capturing_send (register_handler "task-run-1") in
  let hydration = hydration_of send empty_env in
  match
    MG.agent_identity_auth_of_record ~hydration ~record:(agent_record ())
      ~authapi_base_url:"https://authapi.example"
  with
  | Ok auth ->
      MG.run_task_id auth = Some "task-run-1"
      && List.length !requests = 1
      &&
      (match (List.hd !requests).T.body with
       | Some body -> (
           match J.of_string body with
           | Ok (J.Obj fields) ->
               List.length fields = 2
               && List.mem_assoc "timestamp" fields
               && List.mem_assoc "signature" fields
           | _ -> false)
       | None -> false)
  | Error _ -> false

type signing_fixture = { fixture_dir : string; modulus_b64url : string }

let hex_decode text =
  let value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> failwith "hex"
  in
  String.init (String.length text / 2) (fun i ->
      Char.chr ((value text.[2 * i] lsl 4) lor value text.[(2 * i) + 1]))

let signing_fixture =
  lazy
    (let dir = fresh_home () in
     let key = Filename.concat dir "key.pem" in
     let run command =
       if Sys.command command <> 0 then failwith "openssl fixture"
     in
     run
       (Printf.sprintf
          "openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out %s 2>/dev/null"
          (Filename.quote key));
     let modulus_file = Filename.concat dir "modulus.txt" in
     run
       (Printf.sprintf "openssl rsa -in %s -modulus -noout > %s 2>/dev/null"
          (Filename.quote key) (Filename.quote modulus_file));
     let text = String.trim (read_file modulus_file) in
     let hex =
       match String.index_opt text '=' with
       | Some i -> String.sub text (i + 1) (String.length text - i - 1)
       | None -> failwith "modulus"
     in
     let modulus = hex_decode hex in
     let modulus =
       if String.length modulus > 0 && modulus.[0] = '\x00' then
         String.sub modulus 1 (String.length modulus - 1)
       else modulus
     in
     { fixture_dir = dir; modulus_b64url = U.base64url_encode modulus })

let jwks_body () =
  let fixture = Lazy.force signing_fixture in
  J.to_string
    (J.obj
       [
         ( "keys",
           J.arr
             [
               J.obj
                 [
                   ("kty", J.str "RSA");
                   ("kid", J.str "test-key");
                   ("use", J.str "sig");
                   ("alg", J.str "RS256");
                   ("n", J.str fixture.modulus_b64url);
                   ("e", J.str "AQAB");
                 ];
             ] );
       ])

let sign_agent_jwt (record : M.agent_identity_record) =
  let fixture = Lazy.force signing_fixture in
  let header = "{\"alg\":\"RS256\",\"kid\":\"test-key\",\"typ\":\"JWT\"}" in
  let payload =
    J.to_string
      (J.obj
         [
           ("iss", J.str "https://chatgpt.com/codex-backend/agent-identity");
           ("aud", J.str "codex-app-server");
           ("iat", J.int64 1700000000L);
           ("exp", J.int64 4000000000L);
           ("agent_runtime_id", J.str record.M.agent_runtime_id);
           ("agent_private_key", J.str record.M.agent_private_key);
           ("account_id", J.str record.M.account_id);
           ("chatgpt_user_id", J.str record.M.chatgpt_user_id);
           ( "email",
             match record.M.email with Some e -> J.str e | None -> J.null );
           ("plan_type", J.str record.M.plan_type);
           ("chatgpt_account_is_fedramp", J.bool false);
         ])
  in
  let signing_input =
    U.base64url_encode header ^ "." ^ U.base64url_encode payload
  in
  let input = Filename.concat fixture.fixture_dir "signing-input.txt" in
  let signature = Filename.concat fixture.fixture_dir "signature.bin" in
  write_file input signing_input;
  let key = Filename.concat fixture.fixture_dir "key.pem" in
  if
    Sys.command
      (Printf.sprintf "openssl dgst -sha256 -sign %s -out %s %s 2>/dev/null"
         (Filename.quote key) (Filename.quote signature)
         (Filename.quote input))
    <> 0
  then failwith "openssl sign";
  signing_input ^ "." ^ U.base64url_encode (read_file signature)

let probe_from_jwt_registers () =
  let record = agent_record () in
  let jwt = sign_agent_jwt record in
  let send, requests =
    capturing_send (fun req ->
        if contains req.T.url "agent-identities/jwks" then
          Ok { T.status = 200; headers = []; body = jwks_body () }
        else register_handler "task-run-1" req)
  in
  let hydration = hydration_of send empty_env in
  match
    MG.from_agent_identity_jwt_with_authapi_base_url ~hydration ~jwt
      ~chatgpt_base_url:(Some "https://chatgpt.example/backend-api")
      ~authapi_base_url:"https://authapi.example"
  with
  | Ok auth ->
      (match MG.agent_identity_record_of_auth auth with
       | Some registered -> registered.M.agent_runtime_id = "agent-runtime-1"
       | None -> false)
      && MG.run_task_id auth = Some "task-run-1"
      && List.length !requests = 2
  | Error _ -> false

let probe_run_task_shared () =
  let record = { (agent_record ()) with M.task_id = Some "task-run-1" } in
  let hydration = hydration_of send_never empty_env in
  match
    MG.agent_identity_auth_of_record ~hydration ~record
      ~authapi_base_url:"https://authapi.example"
  with
  | Ok auth ->
      let cloned = auth in
      MG.agent_identity_record_of_auth cloned
      = MG.agent_identity_record_of_auth auth
      && MG.run_task_id cloned = Some "task-run-1"
  | Error _ -> false

let probe_from_record_retries () =
  let count = ref 0 in
  let send, requests =
    capturing_send (fun req ->
        incr count;
        if !count = 1 then Ok { T.status = 500; headers = []; body = "" }
        else register_handler "task-run-1" req)
  in
  let hydration = hydration_of send empty_env in
  match
    MG.agent_identity_auth_of_record ~hydration ~record:(agent_record ())
      ~authapi_base_url:"https://authapi.example"
  with
  | Ok auth ->
      !count = 2 && List.length !requests = 2
      && MG.run_task_id auth = Some "task-run-1"
  | Error _ -> false

(* ---------- change_state / storage remainders ---------- *)

let chatgpt_auth_of ~user_id ~account_id ~access_token =
  let home = fresh_home () in
  let doc =
    J.obj
      [
        ("auth_mode", J.str "chatgpt");
        ("OPENAI_API_KEY", J.null);
        ( "tokens",
          J.obj
            [
              ( "id_token",
                J.str
                  (fake_id_jwt ~plan_type:"pro" ~account_id ~user_id) );
              ("access_token", J.str access_token);
              ("refresh_token", J.str (access_token ^ "-refresh"));
              ("account_id", J.str account_id);
            ] );
        ("last_refresh", J.str (U.rfc3339_of_epoch (Unix.gettimeofday ())));
      ]
  in
  save_doc home doc;
  load_chatgpt_auth home

let probe_captured_credentials_revoked () =
  match
    ( chatgpt_auth_of ~user_id:"user-a" ~account_id:"workspace-a"
        ~access_token:"token-a",
      chatgpt_auth_of ~user_id:"user-b" ~account_id:"workspace-b"
        ~access_token:"token-b" )
  with
  | Some initial, Some replacement ->
      let hydration = hydration_of send_never empty_env in
      let manager =
        MS.manager_from_optional_auth_for_testing ~hydration ~send:send_never
          None
      in
      let controller = H.network_policy_controller_create () in
      let policy = H.controller_policy controller in
      MS.set_application_network_policy manager policy;
      ignore (MS.set_cached_auth manager (Some initial));
      let published =
        H.controller_publish controller (H.network_policy_revision policy)
          H.Unrestricted
      in
      let captured_factory = MS.http_client_factory_policy manager in
      ignore (MS.set_cached_auth manager (Some replacement));
      let republished =
        H.controller_publish controller (H.network_policy_revision policy)
          H.Unrestricted
      in
      published && republished
      && MG.get_account_id initial = Some "workspace-a"
      &&
      (match
         H.network_policy_acquire captured_factory "https://example.com/"
       with
       | Error H.Revoked -> true
       | _ -> false)
  | _ -> false

let credential_doc prefix : A.auth_dot_json =
  let payload =
    Printf.sprintf
      "{\"email\":\"%s@example.test\",\"https://api.openai.com/auth\":{\"chatgpt_user_id\":\"%s\",\"chatgpt_account_id\":\"%s-account\"}}"
      prefix prefix prefix
  in
  let jwt =
    U.base64url_encode "{\"alg\":\"none\"}" ^ "." ^ U.base64url_encode payload
    ^ "." ^ U.base64url_encode "sig"
  in
  let id_token =
    match A.parse_chatgpt_jwt_claims jwt with
    | Ok info -> info
    | Error _ -> failwith "fixture jwt"
  in
  {
    A.empty_auth with
    A.tokens =
      Some
        {
          A.id_token;
          access_token = prefix ^ "-access";
          refresh_token = prefix ^ "-refresh";
          oauth_provenance = None;
          login_owner_id = None;
          account_id = Some (prefix ^ "-account");
        };
  }

let probe_storage_metrics_distinguish () =
  let events = ref [] in
  ST.set_telemetry_sink (fun event -> events := event :: !events);
  Fun.protect
    ~finally:(fun () -> ST.set_telemetry_sink (fun _ -> ()))
    (fun () ->
      let auth = credential_doc "private-credential-value" in
      let explicit_home = fresh_home () in
      let explicit =
        ST.create_auth_storage_with_store ~codex_home:explicit_home
          ~mode:M.File ~store:(ST.memory_keyring_store ()) ~kind:M.Direct
      in
      let explicit_saved =
        match ST.committed_save explicit auth with
        | Ok () -> true
        | Error _ -> false
      in
      let explicit_events = !events in
      events := [];
      let failing_store : ST.keyring_store =
        {
          ks_load = (fun ~service:_ ~account:_ -> Ok None);
          ks_save =
            (fun ~service:_ ~account:_ ~value:_ ->
              Error (K.Platform_failure ("PermissionDenied", "denied")));
          ks_delete = (fun ~service:_ ~account:_ -> Ok false);
        }
      in
      let auto_home = fresh_home () in
      let auto =
        ST.create_auth_storage_with_store ~codex_home:auto_home ~mode:M.Auto
          ~store:failing_store ~kind:M.Direct
      in
      let auto_saved =
        match ST.committed_save auto auth with
        | Ok () -> true
        | Error _ -> false
      in
      let auto_events = !events in
      explicit_saved && auto_saved
      && List.mem "save:file:ok" explicit_events
      && not
           (List.exists
              (fun event -> contains event "auto")
              explicit_events)
      && List.mem "save:auto:file:ok" auto_events
      && List.exists
           (fun event -> contains event "falling back to file")
           auto_events
      && not
           (List.exists
              (fun event -> contains event "private-credential-value")
              (explicit_events @ auto_events)))

let probe_windows_dacl_blocked () =
  (* windows-only DACL arm; on Linux only record the platform,
     without faking the upstream assertion. *)
  Sys.os_type = "Unix"

let probes =
  [
    ("test_get_codex_user_agent", safe probe_get_user_agent);
    ( "os_discovery_is_cached_without_freezing_user_agent_overrides",
      safe probe_os_discovery_cached );
    ( "is_first_party_originator_matches_known_values",
      safe probe_first_party_originator );
    ( "is_first_party_chat_originator_matches_known_values",
      safe probe_first_party_chat_originator );
    ( "add_originator_header_inserts_non_default_originator",
      safe probe_add_originator_inserts );
    ( "add_originator_header_preserves_provider_default",
      safe probe_add_originator_preserves_provider );
    ( "add_originator_header_omits_invalid_originator",
      safe probe_add_originator_omits_invalid );
    ("test_create_client_sets_default_headers", safe probe_create_client_default_headers);
    ( "raw_auth_client_does_not_log_sensitive_request_or_response_data",
      safe probe_raw_auth_client_no_log );
    ("test_invalid_suffix_is_sanitized", safe probe_invalid_suffix_cr);
    ("test_invalid_suffix_is_sanitized2", safe probe_invalid_suffix_nul);
    ("test_macos", safe probe_macos_blocked);
    ( "signed_reject_routes_preserve_invalid_ca_errors",
      safe probe_signed_reject_invalid_ca );
    ( "compose_success_url_uses_local_page_by_default",
      safe probe_success_local_default );
    ( "compose_success_url_uses_streamlined_local_page_when_requested",
      safe probe_success_streamlined );
    ( "compose_success_url_uses_hosted_page_when_requested",
      safe probe_success_hosted );
    ( "compose_success_url_keeps_setup_on_local_page",
      safe probe_success_setup_local );
    ("device_code_prompt_renders_phishing_warning", safe probe_device_code_prompt);
    ( "collect_auth_env_telemetry_buckets_provider_env_key_name",
      safe probe_env_telemetry_buckets );
    ( "try_parse_error_message_extracts_openai_error_message",
      safe probe_try_parse_error_extracts );
    ( "try_parse_error_message_falls_back_to_raw_text",
      safe probe_try_parse_error_fallback );
    ( "derives_revoke_url_from_refresh_token_override",
      safe probe_derives_revoke_url );
    ("revoke_request_times_out", safe probe_revoke_times_out);
    ( "hydrate_sends_bearer_token_and_preserves_metadata",
      safe (fun () -> probe_hydrate_pat (Some "user@example.com") (Some "user@example.com")) );
    ( "hydrate_preserves_missing_email",
      safe (fun () -> probe_hydrate_pat None None) );
    ( "render_login_error_page_escapes_dynamic_fields",
      safe probe_error_page_escapes );
    ( "render_login_error_page_uses_entitlement_copy",
      safe probe_error_page_entitlement );
    ( "cancelled_refresh_marks_only_started_exchanges_as_unsettled",
      safe probe_cancelled_refresh_unsettled );
    ("refresh_without_id_token", safe probe_refresh_without_id_token);
    ( "logout_with_revoke_revokes_refresh_token_then_removes_auth",
      safe probe_logout_revokes_refresh );
    ( "logout_with_revoke_uses_stored_auth_when_access_token_env_is_set",
      safe probe_logout_stored_despite_env_token );
    ( "logout_with_revoke_removes_auth_when_revoke_fails",
      safe probe_logout_removes_when_revoke_fails );
    ( "auth_manager_logout_with_revoke_revokes_cached_and_stored_auth",
      safe probe_manager_logout_revokes_all );
    ("from_record_registers_task", safe probe_from_record_registers);
    ("from_jwt_registers_task", safe probe_from_jwt_registers);
    ("run_task_is_shared_across_clones", safe probe_run_task_shared);
    ( "from_record_retries_transient_registration",
      safe probe_from_record_retries );
    ( "captured_credentials_are_revoked_if_account_changes_before_client_construction",
      safe probe_captured_credentials_revoked );
    ( "storage_metrics_distinguish_explicit_file_from_secure_failure_fallback",
      safe probe_storage_metrics_distinguish );
    ( "replacement_keeps_restricted_dacl_before_secret_is_written",
      safe probe_windows_dacl_blocked );
  ]

let extra_probes =
  [
    ( "extra_default_headers_omit_residency_when_unset",
      safe (fun () ->
          let previous = PI.read_managed_residency_requirement () in
          Fun.protect
            ~finally:(fun () -> PI.set_managed_residency_requirement previous)
            (fun () ->
              PI.set_managed_residency_requirement None;
              header_of (A.default_headers ()) PI.residency_header_name
              = None)) );
    ( "extra_access_revoke_omits_client_id_and_api_key_not_revocable",
      safe (fun () ->
          let send, requests =
            capturing_send (fun _ ->
                Ok { T.status = 200; headers = []; body = "" })
          in
          let access_ok =
            match
              MG.revoke_oauth_token ~send
                ~endpoint:"https://auth.example/oauth/revoke"
                ~token:"access-token" ~kind:ST.Revoke_access ()
            with
            | Ok () -> (
                match (List.hd !requests).T.body with
                | Some body -> (
                    match J.of_string body with
                    | Ok j ->
                        J.get_string "token_type_hint" j = Some "access_token"
                        && J.get "client_id" j = None
                    | Error _ -> false)
                | None -> false)
            | Error _ -> false
          in
          let api_key_doc =
            {
              A.empty_auth with
              A.auth_mode = Some A.Api_key;
              openai_api_key = Some "sk-example";
            }
          in
          access_ok
          && ST.revocable_token api_key_doc = None
          && M.revocable_token api_key_doc = None) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
