(* Provider unit-test surface, round sixteen session registry
   (34 cases: oauth_session_tests.rs 21 +
   oauth_session_login_tests.rs 13).  See
   codex_provider_oauth_session_unit_harness.ml for the round
   header and harness.  Synthetic values only. *)

module Harness = Codex_provider_oauth_session_unit_harness
open Harness

let registry_count = 34
let blocked_count = 0

(* ---------- oauth_session_tests.rs ---------- *)

let probe_reloads_replaced () =
  let manager, _home, _keyring, _mock =
    client ~config:(loopback_config ()) (fun _ -> json_response 500 "{}")
  in
  save_token manager "cached-access-token" None (future ());
  let first = M.resolve_access_token manager = Ok "cached-access-token" in
  save_token manager "external-login" None (future ());
  first
  && M.refresh_access_token manager "cached-access-token"
     = Ok "external-login"

let probe_expired_refresh_once () =
  let manager, home, keyring, mock =
    client (fun req ->
        if
          param req "grant_type" = Some "refresh_token"
          && param req "refresh_token" = Some "original-refresh"
          && param req "resource" <> None
        then begin
          Unix.sleepf 0.2;
          json_response 200
            "{\"access_token\":\"refreshed-access-token\",\"token_type\":\"Bearer\"}"
        end
        else json_response 400 "{}")
  in
  save_token manager "expired-access-token" (Some "original-refresh") (past ());
  let other =
    make_manager ~config:manager.M.config ~home ~send:(send_fn mock) ~keyring
  in
  let first = spawn (fun () -> M.resolve_access_token manager) in
  let second = spawn (fun () -> M.resolve_access_token other) in
  join_spawn first = Ok "refreshed-access-token"
  && join_spawn second = Ok "refreshed-access-token"
  && request_count mock = 1
  && M.resolve_access_token manager = Ok "refreshed-access-token"
  && load manager
     = Some (stored "refreshed-access-token" (Some "original-refresh") None)

let probe_different_configurations_lock () =
  let home = temp_dir () in
  let keyring = make_keyring () in
  let lock_held_during_send = ref true in
  let mock =
    make_send (fun req ->
        (match OS.lock_credentials ~timeout_seconds:0.0 ~codex_home:home () with
         | Ok lock ->
             lock_held_during_send := false;
             OS.unlock_lock lock
         | Error _ -> ());
        match (param req "client_id", param req "refresh_token") with
        | Some "codex-test", Some "refresh-a" ->
            json_response 200
              "{\"access_token\":\"access-a\",\"refresh_token\":\"rotated-refresh-a\"}"
        | Some "other-client", Some "refresh-b" ->
            json_response 200
              "{\"access_token\":\"access-b\",\"refresh_token\":\"rotated-refresh-b\"}"
        | _ -> json_response 400 "{}")
  in
  let first =
    make_manager ~config:(base_config ()) ~home ~send:(send_fn mock) ~keyring
  in
  let second_config =
    { (base_config ()) with P.client_id = "other-client" }
  in
  let second =
    make_manager ~config:second_config ~home ~send:(send_fn mock) ~keyring
  in
  save_token first "expired-access" (Some "refresh-a") (past ());
  save_token second "expired-access" (Some "refresh-b") (past ());
  (match OS.lock_credentials ~codex_home:home () with
   | Ok lock -> OS.unlock_lock lock
   | Error _ -> failwith "store lock");
  let a = spawn (fun () -> M.resolve_access_token first) in
  let b = spawn (fun () -> M.resolve_access_token second) in
  join_spawn a = Ok "access-a"
  && join_spawn b = Ok "access-b"
  && !lock_held_during_send
  && request_count mock = 2
  && load first = Some (stored "access-a" (Some "rotated-refresh-a") None)
  && load second = Some (stored "access-b" (Some "rotated-refresh-b") None)

let probe_rejected_refresh_shared () =
  let manager, _home, _keyring, mock =
    client (fun req ->
        Unix.sleepf 0.1;
        match param req "refresh_token" with
        | Some "refresh-a" ->
            json_response 200
              "{\"access_token\":\"access-b\",\"refresh_token\":\"refresh-b\",\"expires_in\":3600}"
        | Some "refresh-b" ->
            json_response 200
              "{\"access_token\":\"access-c\",\"refresh_token\":\"refresh-c\",\"expires_in\":3600}"
        | _ -> json_response 400 "{}")
  in
  save_token manager "access-a" (Some "refresh-a") (future ());
  let initial = M.resolve_access_token manager = Ok "access-a" in
  let first = spawn (fun () -> M.refresh_access_token manager "access-a") in
  let second = spawn (fun () -> M.refresh_access_token manager "access-a") in
  initial
  && join_spawn first = Ok "access-b"
  && join_spawn second = Ok "access-b"
  && M.refresh_access_token manager "access-b" = Ok "access-c"
  && M.refresh_access_token manager "access-a" = Ok "access-c"
  && M.refresh_access_token manager "access-b" = Ok "access-c"
  && request_count mock = 2

let probe_refresh_no_reuse_persisted () =
  List.for_all
    (fun (rejected, expires_at) ->
      let manager, _home, _keyring, mock =
        client (fun req ->
            if param req "refresh_token" = Some "refresh-b" then
              json_response 200
                "{\"access_token\":\"access-c\",\"refresh_token\":\"refresh-c\"}"
            else json_response 400 "{}")
      in
      save_token manager "access-a" (Some "refresh-a") (future ());
      let cached = M.resolve_access_token manager = Ok "access-a" in
      save_token manager "access-b" (Some "refresh-b") expires_at;
      cached
      && M.refresh_access_token manager rejected = Ok "access-c"
      && request_count mock = 1
      && load manager = Some (stored "access-c" (Some "refresh-c") None))
    [ ("access-a", past ()); ("access-b", future ()) ]

let probe_endpoint_failures_redact () =
  let refresh_secret = "secret-refresh-token+with/special=chars" in
  let form_encoded = U.percent_encode refresh_secret in
  let description = String.make 500 'x' ^ ": " ^ form_encoded in
  let manager, _home, _keyring, _mock =
    client (fun _ ->
        Ok
          {
            T.status = 503;
            headers = [ ("x-request-id", "request-123") ];
            body =
              J.to_string
                (J.obj
                   [
                     ("error", J.str "temporarily_unavailable");
                     ("error_description", J.str description);
                   ]);
          })
  in
  save_token manager "expired-access-token" (Some refresh_secret) (past ());
  match M.resolve_access_token manager with
  | Ok _ -> false
  | Error e ->
      contains e.M.message
        "https://issuer.example.test/token returned HTTP 503"
      && contains e.M.message "[REDACTED]"
      && contains e.M.message "request id: request-123"
      && not (contains e.M.message "secret-")

let probe_query_credentials_omitted () =
  let secret = String.concat "" (List.init 16 (fun _ -> "query-secret-")) in
  List.for_all
    (fun location ->
      let config = base_config () in
      let config =
        match location with
        | `Authorization ->
            {
              config with
              P.authorization_url =
                config.P.authorization_url ^ "?custom_key=" ^ secret;
            }
        | `Token ->
            { config with P.token_url = config.P.token_url ^ "?custom_key=" ^ secret }
        | `Resource ->
            {
              config with
              P.resource =
                Some ("https://gateway.example.test/codex?custom_key=" ^ secret);
            }
      in
      let manager, _home, _keyring, mock =
        client ~config (fun _ ->
            Ok
              {
                T.status = 503;
                headers = [ ("x-request-id", secret) ];
                body =
                  J.to_string
                    (J.obj
                       [
                         ( "error_description",
                           J.str ("Unknown input: " ^ secret) );
                       ]);
              })
      in
      save_token manager "old-access" (Some "old-refresh") (past ());
      let refresh_ok =
        match M.resolve_access_token manager with
        | Ok _ -> false
        | Error e ->
            contains e.M.message "returned HTTP 503"
            && contains e.M.message "provider response details omitted"
            && not (contains e.M.message "query-secret")
      in
      if location <> `Authorization then
        refresh_ok && request_count mock = 1
      else begin
        let events = subscribe manager in
        let result =
          M.login_with_browser manager ~cancelled:(fun () -> false)
            complete_browser_authorization
        in
        let message = M.gateway_login_failure in
        refresh_ok
        && result = Error { M.kind = "Other"; message }
        && M.status manager = Ok (M.Failed message)
        && statuses events = [ M.Started; M.Failed message ]
        && request_count mock = 2
        && not (contains (error_message result) "query-secret")
      end)
    [ `Authorization; `Token; `Resource ]

let probe_gateway_encrypted_file () =
  let home = temp_dir () in
  let keyring = make_keyring () in
  let mock = make_send (fun _ -> json_response 500 "{}") in
  let config = loopback_config ~store:P.Keyring () in
  let manager =
    make_manager ~config ~home ~send:(send_fn mock) ~keyring
  in
  let access = String.make 100000 'a' in
  save manager (stored access (Some (String.make 100000 'r')) None);
  let dedicated =
    keyring_saved_value keyring (M.credential_id manager) = None
    && Sys.file_exists
         (Filename.concat home "secrets/gateway_oauth.age")
    && not (Sys.file_exists (Filename.concat home "secrets/codex_auth.age"))
  in
  let reloaded =
    make_manager ~config ~home ~send:(send_fn mock) ~keyring
  in
  dedicated && M.resolve_access_token reloaded = Ok access

let probe_browser_exchanges_under_lock () =
  let config =
    {
      (base_config ()) with
      P.authorization_url = "https://issuer.example.test/authorize?prompt=login";
    }
  in
  let home_ref = ref "" in
  let manager, home, _keyring, mock =
    client ~config (fun req ->
        let lock_held =
          match
            OS.lock_credentials ~timeout_seconds:0.0 ~codex_home:!home_ref ()
          with
          | Ok lock ->
              OS.unlock_lock lock;
              false
          | Error _ -> true
        in
        if
          lock_held
          && param req "grant_type" = Some "authorization_code"
          && param req "client_id" = Some "codex-test"
          && param req "code" = Some "browser-authorization-code"
          && param req "code_verifier" <> None
          && param req "redirect_uri" <> None
        then
          json_response 200
            "{\"access_token\":\"browser-access-token\",\"refresh_token\":\"browser-refresh-token\",\"token_type\":\"Bearer\"}"
        else json_response 400 "{}")
  in
  home_ref := home;
  (match OS.lock_credentials ~codex_home:home () with
   | Ok lock -> OS.unlock_lock lock
   | Error _ -> failwith "store lock");
  Mutex.lock manager.M.session.M.cache_mutex;
  let cache = manager.M.session.M.cached in
  let seen = ref [] in
  let result =
    M.authorize_with_browser manager cache ~cancelled:(fun () -> false)
      (fun url ->
        seen := query_of_url url;
        complete_browser_authorization url)
  in
  let cached_token = cache.M.token in
  Mutex.unlock manager.M.session.M.cache_mutex;
  match result with
  | Error _ -> false
  | Ok token ->
      token.OS.access_token = "browser-access-token"
      && List.assoc_opt "prompt" !seen = Some "login"
      && List.assoc_opt "scope" !seen = Some "openid gateway.inference"
      && request_count mock = 1
      &&
      (match cached_token with
       | Some cached ->
           cached.OS.authorization_id <> None
           && cached = token
           && load manager = Some token
       | None -> false)

let probe_token_grants_reject_redirects () =
  List.for_all
    (fun (status, grant) ->
      let manager, _home, _keyring, mock =
        client (fun req ->
            let expected =
              match grant with
              | `Refresh -> "refresh_token"
              | `Code -> "authorization_code"
            in
            if param req "grant_type" = Some expected then
              Ok
                {
                  T.status;
                  headers =
                    [ ("Location", "https://target.example.test/redirected") ];
                  body = "";
                }
            else json_response 400 "{}")
      in
      let result =
        match grant with
        | `Refresh ->
            save_token manager "original-access" (Some "original-refresh")
              (past ());
            M.refresh_access_token manager "original-access"
        | `Code ->
            Mutex.lock manager.M.session.M.cache_mutex;
            let cache = manager.M.session.M.cached in
            let outcome =
              M.authorize_with_browser manager cache
                ~cancelled:(fun () -> false) complete_browser_authorization
            in
            Mutex.unlock manager.M.session.M.cache_mutex;
            (match outcome with
             | Ok token -> Ok token.OS.access_token
             | Error e -> Error e)
      in
      is_error result
      && contains (error_message result)
           (Printf.sprintf "returned HTTP %d" status)
      && request_count mock = 1)
    [ (307, `Refresh); (308, `Code) ]

let probe_ignores_mismatched_callback () =
  match M.callback_listener_create None "expected-state" with
  | Error _ -> false
  | Ok listener ->
      let redirect = listener.M.redirect_uri in
      let rejected =
        List.for_all
          (fun callback ->
            fst (http_get (redirect ^ callback)) = 400)
          [
            "?error=access_denied&state=wrong-state";
            "?code=untrusted-code&state=wrong-state";
            "?code=untrusted-code&state=expected-state.continue-with-chatgpt";
          ]
      in
      let accepted =
        fst (http_get (redirect ^ "?code=trusted-code&state=expected-state"))
        = 200
      in
      let waited = M.callback_wait listener = Ok "trusted-code" in
      M.callback_close listener;
      rejected && accepted && waited

let probe_rejects_insecure_endpoints () =
  let invalid_authorization, _h, _k, _m =
    client
      ~config:
        {
          (loopback_config ()) with
          P.authorization_url = "http://issuer.example.test/authorize";
        }
      (fun _ -> json_response 500 "{}")
  in
  let invalid_token, _h2, _k2, _m2 =
    client
      ~config:
        {
          (loopback_config ()) with
          P.token_url = "https://user:secret@issuer.example.test/token";
        }
      (fun _ -> json_response 500 "{}")
  in
  is_error (M.resolve_access_token invalid_authorization)
  && is_error (M.resolve_access_token invalid_token)

let probe_accepts_loopback_endpoints () =
  List.for_all
    (fun endpoint ->
      match
        H.validate_endpoint_url endpoint "provider OAuth token endpoint"
      with
      | Ok _ -> true
      | Error _ -> false)
    [
      "http://127.0.0.1/token";
      "http://127.42.0.1/token";
      "http://[::1]/token";
      "http://localhost/token";
    ]
  && is_error
       (H.validate_endpoint_url "http://[::2]/token"
          "provider OAuth token endpoint")

let probe_cancelled_refresh_records () =
  List.for_all
    (fun rejected ->
      let entered = ref false in
      let release = ref false in
      let manager, _home, _keyring, _mock =
        client (fun _ ->
            entered := true;
            ignore (wait_until ~timeout:30.0 (fun () -> !release));
            if rejected then
              json_response 400 "{\"error\":\"invalid_grant\"}"
            else
              json_response 200
                "{\"access_token\":\"new-access\",\"refresh_token\":\"new-refresh\"}")
      in
      save_token manager "old-access" (Some "old-refresh") (future ());
      let caller =
        spawn (fun () -> M.refresh_access_token manager "old-access")
      in
      let accepted = wait_until (fun () -> !entered) in
      (* The caller is abandoned here; releasing the response lets the
         detached refresh finish persisting under the cache lock. *)
      release := true;
      let _caller_result = join_spawn caller in
      Mutex.lock manager.M.session.M.cache_mutex;
      let cached = manager.M.session.M.cached.M.token in
      Mutex.unlock manager.M.session.M.cache_mutex;
      accepted
      &&
      if rejected then
        M.status manager = Ok M.Not_ready
        && error_kind (M.resolve_access_token manager)
           = Some "PermissionDenied"
      else
        cached = Some (stored "new-access" (Some "new-refresh") None)
        && load manager = cached
        && M.status manager = Ok M.Succeeded)
    [ false; true ]

let probe_only_explicit_rejections () =
  List.for_all
    (fun (status, code) ->
      let body =
        match code with
        | Some code ->
            J.to_string (J.obj [ ("error", J.str code) ])
        | None -> "{\"error\":null}"
      in
      let manager, _home, _keyring, _mock =
        client (fun req ->
            if
              param req "grant_type" = Some "refresh_token"
              && param req "refresh_token" = Some "old-refresh"
            then json_response status body
            else json_response 400 "{}")
      in
      save_token manager "old-access" (Some "old-refresh") (past ());
      Mutex.lock manager.M.session.M.cache_mutex;
      let cache = manager.M.session.M.cached in
      (* Seed the cache the way resolve would before refreshing. *)
      cache.M.token <- load manager;
      let result = M.refresh manager cache M.When_expired in
      Mutex.unlock manager.M.session.M.cache_mutex;
      match (status, code) with
      | 400, Some ("invalid_grant" | "unauthorized_client" | "unsupported_grant_type") ->
          result = Ok M.Login_required_outcome
      | _ -> (
          match result with
          | Ok _ -> false
          | Error e ->
              e.M.kind
              = (if status >= 500 || status = 429 then "Other"
                 else "PermissionDenied")
              && contains e.M.message
                   (Printf.sprintf "returned HTTP %d" status)
              &&
              (match code with
               | Some code -> contains e.M.message code
               | None -> true)))
    [
      (400, Some "invalid_grant");
      (400, Some "unauthorized_client");
      (400, Some "unsupported_grant_type");
      (400, Some "invalid_request");
      (400, None);
      (401, Some "unauthorized_client");
      (429, Some "temporarily_unavailable");
      (503, Some "unsupported_grant_type");
    ]

let probe_invalid_grant_recovers_external () =
  List.for_all
    (fun retry_status ->
      let manager_ref = ref None in
      let manager, _home, _keyring, _mock =
        client (fun req ->
            match param req "refresh_token" with
            | Some "old-refresh" ->
                let manager = Option.get !manager_ref in
                save manager
                  (stored "external-access" (Some "external-refresh")
                     (Option.map (fun _ -> past ()) retry_status));
                json_response 400 "{\"error\":\"invalid_grant\"}"
            | Some "external-refresh" -> (
                match retry_status with
                | Some 200 ->
                    json_response 200
                      "{\"access_token\":\"retried-access\",\"refresh_token\":\"retried-refresh\"}"
                | Some status ->
                    json_response status "{\"error\":\"invalid_grant\"}"
                | None -> json_response 400 "{}")
            | _ -> json_response 400 "{}")
      in
      manager_ref := Some manager;
      save_token manager "old-access" (Some "old-refresh") (past ());
      match M.start_reauth_if_required manager with
      | Error _ -> false
      | Ok attempt ->
          let attempt_ok = (attempt <> None) = (retry_status = Some 400) in
          (match attempt with
           | Some attempt -> M.release_attempt attempt
           | None -> ());
          attempt_ok
          &&
          if retry_status = Some 400 then true
          else
            M.resolve_access_token manager
            = Ok
                (if retry_status = Some 200 then "retried-access"
                 else "external-access"))
    [ None; Some 200; Some 400 ]

let probe_rejects_reserved_parameters () =
  List.for_all
    (fun name ->
      let config =
        {
          (loopback_config ()) with
          P.authorization_url =
            "http://127.0.0.1:18080/authorize?" ^ name ^ "=configured-value";
        }
      in
      let manager, _home, _keyring, _mock =
        client ~config (fun _ -> json_response 500 "{}")
      in
      error_message (M.resolve_access_token manager)
      = "provider OAuth authorization endpoint cannot include OAuth request \
         parameters")
    [
      "response_type";
      "client_id";
      "redirect_uri";
      "state";
      "scope";
      "resource";
      "code_challenge";
      "code_challenge_method";
    ]

let probe_debug_redacts_url_credentials () =
  let config =
    {
      (loopback_config ()) with
      P.authorization_url =
        "http://127.0.0.1:18080/authorize?issuer_credential=authorization-secret";
      token_url = "http://127.0.0.1:18080/token?token=endpoint-secret";
      resource = Some "https://gateway.test/?custom_key=resource-secret";
    }
  in
  let manager, _home, _keyring, _mock =
    client ~config (fun _ -> json_response 500 "{}")
  in
  List.for_all
    (fun diagnostic ->
      List.for_all
        (fun secret -> not (contains diagnostic secret))
        [ "authorization-secret"; "endpoint-secret"; "resource-secret" ])
    [ M.oauth_session_config_debug config; M.manager_debug manager ]

let probe_malformed_response_keeps_credentials () =
  let manager, _home, _keyring, _mock =
    client (fun _ ->
        json_response 200
          "{\"access_token\":\"response-secret\",\"expires_in\":\"response-secret\"}")
  in
  save_token manager "old-access" (Some "old-refresh") (past ());
  let before = load manager in
  match M.resolve_access_token manager with
  | Ok _ -> false
  | Error e ->
      e.M.message = "provider OAuth token response is invalid"
      && not (contains e.M.message "response-secret")
      && load manager = before

let probe_failed_first_login_no_restore () =
  let home_ref = ref "" in
  let manager, home, _keyring, _mock =
    client ~store:P.Keyring (fun req ->
        if param req "grant_type" = Some "authorization_code" then begin
          let path =
            Filename.concat !home_ref "secrets/gateway_oauth.age"
          in
          mkdir_p (Filename.dirname path);
          (try Unix.mkdir path 0o700 with Unix.Unix_error _ -> ());
          json_response 200 "{\"access_token\":\"approved\"}"
        end
        else json_response 400 "{}")
  in
  home_ref := home;
  let login =
    M.login_with_browser manager ~cancelled:(fun () -> false)
      complete_browser_authorization
  in
  let pending = manager.M.session.M.cached.M.pending <> None in
  let path = Filename.concat home "secrets/gateway_oauth.age" in
  (try Unix.rmdir path with Unix.Unix_error _ -> ());
  let result =
    M.resolve_access_token (M.without_interactive_login manager)
  in
  is_error login && pending
  && (match result with
      | Error e -> M.is_login_required e
      | Ok _ -> false)
  && load manager = None

let probe_failed_save_retains_rotation () =
  List.for_all
    (fun recovery ->
      let home_ref = ref "" in
      let manager, home, _keyring, mock =
        client ~store:P.Keyring (fun req ->
            match param req "grant_type" with
            | Some "refresh_token" -> (
                match param req "refresh_token" with
                | Some "old-refresh" ->
                    let path =
                      Filename.concat !home_ref "secrets/gateway_oauth.age"
                    in
                    Unix.rename path (path ^ ".backup");
                    Unix.mkdir path 0o700;
                    json_response 200
                      "{\"access_token\":\"rotated-access\",\"refresh_token\":\"rotated-refresh\"}"
                | Some "rotated-refresh" ->
                    json_response 200
                      "{\"access_token\":\"renewed-access\",\"refresh_token\":\"renewed-refresh\"}"
                | _ -> json_response 400 "{}")
            | Some "authorization_code" ->
                json_response 400 "{\"error\":\"invalid_grant\"}"
            | _ -> json_response 400 "{}")
      in
      home_ref := home;
      save_token manager "old-access" (Some "old-refresh") (past ());
      let before = load manager in
      let first =
        if recovery = `Retry_save then
          match M.start_reauth_if_required manager with
          | Ok (Some attempt) ->
              M.release_attempt attempt;
              false
          | Ok None -> false
          | Error _ -> true
        else is_error (M.resolve_access_token manager)
      in
      let path = Filename.concat home "secrets/gateway_oauth.age" in
      Unix.rmdir path;
      Unix.rename (path ^ ".backup") path;
      let unchanged = load manager = before in
      if recovery = `External_login then
        save manager (stored "external-access" (Some "external-refresh") None);
      Mutex.lock manager.M.session.M.cache_mutex;
      let cache = manager.M.session.M.cached in
      let failed_login =
        M.authorize_with_browser manager cache ~cancelled:(fun () -> false)
          complete_browser_authorization
      in
      Mutex.unlock manager.M.session.M.cache_mutex;
      if recovery = `Expired then
        (match manager.M.session.M.cached.M.pending with
         | Some pending ->
             manager.M.session.M.cached.M.pending <-
               Some { pending with OS.expires_at = Some (past ()) }
         | None -> ());
      let expected =
        match recovery with
        | `External_login ->
            stored "external-access" (Some "external-refresh") None
        | `Expired -> stored "renewed-access" (Some "renewed-refresh") None
        | `Retry_save ->
            stored "rotated-access" (Some "rotated-refresh") None
      in
      let recovered =
        if recovery = `Retry_save then
          M.refresh_access_token manager "old-access"
        else M.resolve_access_token manager
      in
      ignore mock;
      first && unchanged && is_error failed_login
      && recovered = Ok expected.OS.access_token
      && load manager = Some expected)
    [ `Retry_save; `Expired; `External_login ]

(* ---------- oauth_session_login_tests.rs ---------- *)

let probe_startup_only_prompts () =
  List.for_all
    (fun (status, body, prompt) ->
      let manager, _home, _keyring, _mock =
        client (fun req ->
            if param req "grant_type" = Some "refresh_token" then
              json_response status body
            else json_response 400 "{}")
      in
      save manager
        (stored ~authorization_id:"grant" "expired" (Some "refresh")
           (Some 0L));
      let missing_ok =
        match M.start_login_if_missing manager with
        | Ok None -> true
        | Ok (Some attempt) ->
            M.release_attempt attempt;
            false
        | Error _ -> false
      in
      match M.start_reauth_if_required manager with
      | Error _ -> false
      | Ok attempt ->
          let attempt_ok = (attempt <> None) = prompt in
          (match attempt with
           | Some attempt -> M.release_attempt attempt
           | None -> ());
          missing_ok && attempt_ok
          &&
          match load manager with
          | Some saved ->
              saved.OS.access_token
              = (if status = 200 then "renewed" else "expired")
          | None -> false)
    [
      (200, "{\"access_token\":\"renewed\",\"expires_in\":3600}", false);
      (400, "{\"error\":\"invalid_grant\"}", true);
      (503, "{\"error\":\"temporarily_unavailable\"}", false);
    ]

let probe_startup_retries_save () =
  let keyring_ref = ref None in
  let home_ref = ref "" in
  let manager, home, keyring, mock =
    client ~store:P.Keyring (fun _ ->
        let keyring = Option.get !keyring_ref in
        let account =
          S.compute_keyring_account ~codex_home:!home_ref S.Gateway_oauth
        in
        keyring.fail_load_once := Some account;
        json_response 200
          "{\"access_token\":\"short\",\"refresh_token\":\"rotated\",\"expires_in\":1}")
  in
  keyring_ref := Some keyring;
  home_ref := home;
  save_token manager "old" (Some "refresh") 0L;
  match M.start_reauth_if_required manager with
  | Ok None ->
      request_count mock = 1
      &&
      (match load manager with
       | Some saved -> saved.OS.refresh_token = Some "rotated"
       | None -> false)
  | Ok (Some attempt) ->
      M.release_attempt attempt;
      false
  | Error _ -> false

let probe_logout_removes_credentials () =
  let manager, home, keyring, mock =
    client ~store:P.Keyring (fun _ -> json_response 500 "{}")
  in
  let manager = M.without_interactive_login manager in
  let other =
    M.without_interactive_login
      (make_manager
         ~config:
           {
             (base_config ~store:P.Keyring ()) with
             P.redirect_port = Some 1456;
           }
         ~home ~send:(send_fn mock) ~keyring)
  in
  save_token manager "access" (Some "refresh") (future ());
  let resolved =
    M.resolve_access_token manager = Ok "access"
    && M.resolve_access_token other = Ok "access"
    && M.status manager = Ok M.Succeeded
  in
  let events = subscribe manager in
  let logged_out = M.logout manager = Ok true in
  let changes = drain events in
  let event_ok =
    match changes with
    | [ (config, M.Not_ready) ] ->
        M.shares_credentials_with other config
        && not
             (M.shares_credentials_with other
                { config with P.credentials_store = P.File })
    | _ -> false
  in
  let other_resolve = M.resolve_access_token other in
  let loaded = load manager in
  let status = M.status manager in
  let manager_resolve = M.resolve_access_token manager in
  let second_logout = M.logout manager in
  resolved && logged_out && event_ok
  && (match other_resolve with
      | Error e -> M.is_login_required e
      | Ok _ -> false)
  && loaded = None
  && status = Ok M.Not_ready
  && error_kind manager_resolve = Some "PermissionDenied"
  && second_logout = Ok false
  && request_count mock = 0

let probe_external_logout_observed () =
  let manager, _home, _keyring, _mock =
    client
      ~config:{ (loopback_config ()) with P.credentials_store = P.File }
      (fun _ -> json_response 500 "{}")
  in
  save_token manager "cached" (Some "refresh") Int64.max_int;
  match M.resolve_bound_access_token manager with
  | Error _ -> false
  | Ok (token, binding) ->
      let deleted =
        OS.storage_delete manager.M.storage (M.credential_id manager)
        = Ok true
      in
      deleted
      && M.resolve_access_token manager = Ok token
      && M.binding_is_current binding
      && (match M.refresh_access_token manager token with
          | Error e -> M.is_login_required e
          | Ok _ -> false)
      && not (M.binding_is_current binding)
      && load manager = None

let probe_status_subscriptions_isolated () =
  let home = temp_dir () in
  let control = M.control_for_runtime home "ut16" in
  let collected = ref [] in
  let _unsubscribe =
    M.subscribe_status control (fun change ->
        collected := !collected @ [ change ])
  in
  M.require_explicit_login control;
  let keyring = make_keyring () in
  let mock = make_send (fun _ -> json_response 500 "{}") in
  let other_home = temp_dir () in
  let other_manager =
    make_manager ~config:(base_config ()) ~home:other_home
      ~send:(send_fn mock) ~keyring
  in
  let isolated =
    is_error (M.resolve_access_token other_manager) && !collected = []
  in
  let gateways_ok =
    List.for_all
      (fun client_id ->
        let config = { (base_config ()) with P.client_id = client_id } in
        let manager =
          make_manager ~config ~home ~send:(send_fn mock) ~keyring
        in
        let resolved = is_error (M.resolve_access_token manager) in
        let event_ok =
          match !collected with
          | [ change ] ->
              change.M.change_config = config
              && change.M.change_status = M.Not_ready
          | _ -> false
        in
        collected := [];
        resolved && event_ok)
      [ "first-gateway"; "replacement-gateway" ]
  in
  isolated && gateways_ok && request_count mock = 0

let probe_cancel_releases_callback () =
  let manager, _home, _keyring, _mock =
    client (fun _ -> json_response 500 "{}")
  in
  let events = subscribe manager in
  let cancel = ref false in
  let callback_port = ref 0 in
  let login =
    spawn (fun () ->
        M.login_with_browser manager ~cancelled:(fun () -> !cancel)
          (fun url ->
            let redirect = List.assoc "redirect_uri" (query_of_url url) in
            let authority =
              String.sub redirect 7 (String.length redirect - 7)
            in
            (match String.split_on_char '/' authority with
             | host_port :: _ -> (
                 match String.split_on_char ':' host_port with
                 | [ _; port ] -> callback_port := int_of_string port
                 | _ -> ())
             | [] -> ())))
  in
  let started =
    wait_until (fun () ->
        !callback_port <> 0 && M.status manager = Ok M.Started)
  in
  let responsive =
    error_kind (M.resolve_access_token manager) = Some "WouldBlock"
  in
  cancel := true;
  let result = join_spawn login in
  let failed = M.Failed "Gateway sign-in was canceled" in
  let rebound =
    wait_until ~timeout:2.0 (fun () ->
        try
          let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
          Unix.setsockopt fd Unix.SO_REUSEADDR true;
          Unix.bind fd
            (Unix.ADDR_INET (Unix.inet_addr_loopback, !callback_port));
          Unix.close fd;
          true
        with Unix.Unix_error _ -> false)
  in
  started && responsive
  && error_kind result = Some "Interrupted"
  && M.status manager = Ok failed
  && statuses events = [ M.Started; failed ]
  && rebound

let probe_credential_read_failure_status () =
  let manager, home, _keyring, _mock =
    client ~store:P.Keyring (fun _ -> json_response 500 "{}")
  in
  let path = Filename.concat home "secrets/gateway_oauth.age" in
  mkdir_p path;
  let events = subscribe manager in
  let result =
    M.login_with_browser manager ~cancelled:(fun () -> false) (fun _ ->
        failwith "unexpected browser")
  in
  let message = M.gateway_login_failure in
  let failed = M.Failed message in
  let first_ok =
    error_message result = message
    && statuses events = [ M.Started; failed ]
  in
  Unix.rmdir path;
  let status_before_second = M.status manager in
  let cancel = ref false in
  let second =
    M.login_with_browser manager ~cancelled:(fun () -> !cancel) (fun _ ->
        cancel := true)
  in
  first_ok
  && status_before_second = Ok failed
  && error_kind second = Some "Interrupted"

let probe_rejected_stays_not_ready () =
  let manager, _home, _keyring, mock =
    client (fun req ->
        match param req "grant_type" with
        | Some "refresh_token" ->
            json_response 400 "{\"error\":\"invalid_grant\"}"
        | Some "authorization_code" ->
            json_response 200
              "{\"access_token\":\"signed-in\",\"expires_in\":3600}"
        | _ -> json_response 400 "{}")
  in
  let events = subscribe manager in
  save_token manager "rejected" (Some "revoked-refresh") (future ());
  let rejected_ok =
    error_kind (M.refresh_access_token manager "rejected")
    = Some "PermissionDenied"
    && M.status manager = Ok M.Not_ready
    && statuses events = [ M.Not_ready ]
  in
  let repeats_ok =
    List.for_all
      (fun _ ->
        error_kind (M.resolve_access_token manager)
        = Some "PermissionDenied"
        && statuses events = [ M.Not_ready ]
        && M.status manager = Ok M.Not_ready
        && drain events = [])
      [ 1; 2 ]
  in
  let cancel_login_ok =
    is_error
      (M.login_with_browser manager ~cancelled:(fun () -> true) (fun _ ->
           failwith "unexpected browser"))
    && error_kind (M.resolve_access_token manager)
       = Some "PermissionDenied"
  in
  save_token manager "replacement" (Some "new-refresh") (future ());
  let replacement_ok =
    M.status manager = Ok M.Succeeded
    && M.resolve_access_token manager = Ok "replacement"
  in
  save_token manager "no-refresh" None (future ());
  let no_refresh_ok =
    error_kind (M.refresh_access_token manager "no-refresh")
    = Some "PermissionDenied"
    && error_kind (M.resolve_access_token manager)
       = Some "PermissionDenied"
  in
  let login_ok =
    M.login_with_browser manager ~cancelled:(fun () -> false)
      complete_browser_authorization
    = Ok ()
  in
  Mutex.lock manager.M.session.M.cache_mutex;
  let busy_status = M.status manager in
  Mutex.unlock manager.M.session.M.cache_mutex;
  ignore mock;
  rejected_ok && repeats_ok && cancel_login_ok && replacement_ok
  && no_refresh_ok && login_ok
  && busy_status = Ok M.Succeeded
  && M.resolve_access_token manager = Ok "signed-in"

let probe_dropping_login_clears_status () =
  let manager, _home, _keyring, _mock =
    client (fun _ -> json_response 500 "{}")
  in
  let cancel = ref false in
  let started = ref false in
  let login =
    spawn (fun () ->
        M.login_with_browser manager ~cancelled:(fun () -> !cancel)
          (fun _ -> started := true))
  in
  let was_started =
    wait_until (fun () -> !started)
    && M.status manager = Ok M.Started
  in
  cancel := true;
  let _result = join_spawn login in
  was_started
  && M.status manager
     = Ok (M.Failed "Gateway sign-in was canceled")

let probe_expired_readiness_blocked_refresh () =
  List.for_all
    (fun read_before_refresh ->
      let manager, home, _keyring, mock =
        client (fun req ->
            if param req "grant_type" = Some "refresh_token" then
              json_response 200
                "{\"access_token\":\"renewed\",\"expires_in\":3600}"
            else json_response 400 "{}")
      in
      let expired = stored "expired" (Some "refresh") (Some (past ())) in
      save manager expired;
      ignore (M.publish_status manager M.Succeeded (Some expired));
      let events = subscribe manager in
      let read_ok =
        (not read_before_refresh)
        || M.status manager = Ok M.Not_ready
      in
      if read_before_refresh then ignore (drain events);
      let store_lock =
        match OS.lock_credentials ~codex_home:home () with
        | Ok lock -> lock
        | Error _ -> failwith "store lock"
      in
      let refresh = spawn (fun () -> M.resolve_access_token manager) in
      let cache_held =
        wait_until ~timeout:5.0 (fun () ->
            if Mutex.try_lock manager.M.session.M.cache_mutex then begin
              Mutex.unlock manager.M.session.M.cache_mutex;
              false
            end
            else true)
      in
      let status_ok =
        M.status manager = Ok M.Not_ready
        && M.status manager = Ok M.Not_ready
        && statuses events
           = (if read_before_refresh then [] else [ M.Not_ready ])
        && drain events = []
        && request_count mock = 0
      in
      OS.unlock_lock store_lock;
      let refreshed = join_spawn refresh = Ok "renewed" in
      Mutex.lock manager.M.session.M.cache_mutex;
      let busy_status = M.status manager in
      Mutex.unlock manager.M.session.M.cache_mutex;
      read_ok && cache_held && status_ok && refreshed
      && busy_status = Ok M.Succeeded
      && statuses events = [ M.Succeeded ]
      && M.status manager = Ok M.Succeeded)
    [ false; true ]

let probe_external_recover_readiness () =
  List.for_all
    (fun failed_login ->
      let manager, _home, _keyring, mock =
        client (fun _ -> json_response 500 "{}")
      in
      let expected =
        if failed_login then begin
          save_token manager "old" None (future ());
          ignore (M.resolve_access_token manager);
          save_token manager "baseline" None (future ());
          let cancel = ref false in
          ignore
            (M.login_with_browser manager ~cancelled:(fun () -> !cancel)
               (fun _ -> cancel := true));
          M.Failed "Gateway sign-in was canceled"
        end
        else begin
          ignore (M.resolve_access_token manager);
          M.Not_ready
        end
      in
      let initial_ok = M.status manager = Ok expected in
      let baseline_ok =
        (not failed_login)
        || (M.resolve_access_token manager = Ok "baseline"
            && M.status manager = Ok expected)
      in
      save_token manager "expired" None (past ());
      let expired_ok = M.status manager = Ok expected in
      save_token manager "replacement" None (future ());
      let request_ok =
        failed_login
        || M.resolve_access_token manager = Ok "replacement"
      in
      initial_ok && baseline_ok && expired_ok && request_ok
      && M.status manager = Ok M.Succeeded
      && M.resolve_access_token manager = Ok "replacement"
      && request_count mock = 0)
    [ false; true ]

let probe_login_waits_queued () =
  let manager, _home, _keyring, mock =
    client (fun _ -> json_response 500 "{}")
  in
  List.for_all
    (fun cancel_while_queued ->
      Mutex.lock manager.M.session.M.cache_mutex;
      let cancel = ref false in
      let browser_opened = ref false in
      let login =
        spawn (fun () ->
            M.login_with_browser manager ~cancelled:(fun () -> !cancel)
              (fun _ -> browser_opened := true))
      in
      Unix.sleepf 0.2;
      let queued = not !browser_opened in
      let duplicate =
        M.login_with_browser manager ~cancelled:(fun () -> false) (fun _ ->
            failwith "duplicate browser")
      in
      let duplicate_ok =
        match duplicate with
        | Error e ->
            e.M.message = M.oauth_session_error_message M.Login_in_progress
        | Ok () -> false
      in
      let outcome_ok =
        if cancel_while_queued then begin
          cancel := true;
          let result = join_spawn login in
          Mutex.unlock manager.M.session.M.cache_mutex;
          error_kind result = Some "Interrupted"
          && M.status manager = Ok M.Not_ready
        end
        else begin
          Mutex.unlock manager.M.session.M.cache_mutex;
          let started =
            wait_until (fun () ->
                !browser_opened && M.status manager = Ok M.Started)
          in
          cancel := true;
          started && error_kind (join_spawn login) = Some "Interrupted"
        end
      in
      queued && duplicate_ok && outcome_ok)
    [ true; false ]
  && request_count mock = 0

let probe_legacy_policy_authorizes () =
  List.for_all
    (fun reauthorize ->
      let manager, _home, _keyring, _mock =
        client (fun req ->
            match param req "grant_type" with
            | Some "refresh_token" ->
                json_response 400 "{\"error\":\"invalid_grant\"}"
            | Some "authorization_code" ->
                json_response 200 "{\"access_token\":\"signed-in\"}"
            | _ -> json_response 400 "{}")
      in
      if reauthorize then
        save_token manager "rejected" (Some "revoked") (past ());
      let explicit_ok =
        error_kind
          (M.resolve_credentials manager M.When_expired (fun _ ->
               failwith "explicit mode opened browser"))
        = Some "PermissionDenied"
      in
      M.allow_automatic_login manager.M.control;
      let background_ok =
        error_kind
          (M.resolve_credentials
             (M.without_interactive_login manager)
             M.When_expired (fun _ ->
               failwith "background mode opened browser"))
        = Some "PermissionDenied"
      in
      let automatic_ok =
        match
          M.resolve_credentials manager M.When_expired
            complete_browser_authorization
        with
        | Ok grant -> grant.M.grant_token.OS.access_token = "signed-in"
        | Error _ -> false
      in
      explicit_ok && background_ok && automatic_ok
      && M.status manager = Ok M.Succeeded)
    [ false; true ]

let probes =
  [
    ("reloads_replaced_credentials_without_a_cached_refresh_token", safe probe_reloads_replaced);
    ("expired_tokens_refresh_once_when_the_response_omits_rotation_and_expiry", safe probe_expired_refresh_once);
    ("different_configurations_refresh_under_the_same_store_lock", safe probe_different_configurations_lock);
    ("rejected_token_refresh_is_shared_and_late_rejections_reuse_the_latest_token", safe probe_rejected_refresh_shared);
    ("refresh_does_not_reuse_expired_or_rejected_persisted_replacements", safe probe_refresh_no_reuse_persisted);
    ("token_endpoint_failures_do_not_expose_refresh_tokens", safe probe_endpoint_failures_redact);
    ("query_credentials_are_not_exposed_by_echoed_errors_or_truncated_request_ids", safe probe_query_credentials_omitted);
    ("gateway_credentials_use_a_dedicated_encrypted_file_and_reload_large_tokens", safe probe_gateway_encrypted_file);
    ("browser_authorization_exchanges_and_persists_under_the_store_lock", safe probe_browser_exchanges_under_lock);
    ("token_grants_reject_redirects_without_sending_credentials_to_the_target", safe probe_token_grants_reject_redirects);
    ("ignores_mismatched_callback_state_even_for_provider_errors", safe probe_ignores_mismatched_callback);
    ("rejects_insecure_or_credentialed_endpoints", safe probe_rejects_insecure_endpoints);
    ("accepts_ipv4_and_ipv6_loopback_endpoints", safe probe_accepts_loopback_endpoints);
    ("cancelled_refresh_still_records_rotated_or_rejected_credentials", safe probe_cancelled_refresh_records);
    ("only_explicit_refresh_grant_rejections_request_reauthorization", safe probe_only_explicit_rejections);
    ("invalid_grant_recovers_external_credentials_with_a_bounded_retry", safe probe_invalid_grant_recovers_external);
    ("rejects_reserved_authorization_parameters_before_starting_login", safe probe_rejects_reserved_parameters);
    ("debug_output_does_not_expose_configured_url_credentials", safe probe_debug_redacts_url_credentials);
    ("malformed_token_response_keeps_credentials_and_omits_decoder_secrets", safe probe_malformed_response_keeps_credentials);
    ("a_failed_first_login_cannot_restore_an_empty_store_on_retry", safe probe_failed_first_login_no_restore);
    ("failed_save_retains_rotation_without_overwriting_a_new_external_login", safe probe_failed_save_retains_rotation);
    ("startup_only_prompts_when_refresh_requires_login", safe probe_startup_only_prompts);
    ("startup_retries_saving_a_short_lived_token_without_refreshing_twice", safe probe_startup_retries_save);
    ("logout_removes_saved_and_cached_credentials", safe probe_logout_removes_credentials);
    ("external_logout_is_observed_on_refresh", safe probe_external_logout_observed);
    ("status_subscriptions_survive_gateway_changes_and_are_isolated_by_home", safe probe_status_subscriptions_isolated);
    ("cancel_releases_callback_while_reads_and_requests_stay_responsive", safe probe_cancel_releases_callback);
    ("credential_read_failure_finishes_login_status", safe probe_credential_read_failure_status);
    ("rejected_credentials_stay_not_ready_until_replaced", safe probe_rejected_stays_not_ready);
    ("dropping_login_clears_in_progress_status", safe probe_dropping_login_clears_status);
    ("expired_readiness_stays_not_ready_while_refresh_is_blocked", safe probe_expired_readiness_blocked_refresh);
    ("external_credentials_recover_missing_and_failed_readiness", safe probe_external_recover_readiness);
    ("login_waits_for_background_credentials_and_can_cancel_while_queued", safe probe_login_waits_queued);
    ("legacy_policy_authorizes_missing_and_rejected_credentials", safe probe_legacy_policy_authorizes);
  ]

let extra_probes =
  [
    ( "extra_logout_never_revives_rejected_credential",
      safe (fun () ->
          let manager, _home, _keyring, _mock =
            client (fun _ ->
                json_response 400 "{\"error\":\"invalid_grant\"}")
          in
          save_token manager "rejected" (Some "revoked") (future ());
          ignore (M.refresh_access_token manager "rejected");
          ignore (M.logout manager);
          error_kind (M.resolve_access_token manager)
          = Some "PermissionDenied"
          && load manager = None) );
  ]


let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
