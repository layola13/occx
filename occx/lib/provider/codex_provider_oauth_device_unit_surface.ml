(* Provider unit-test surface, round sixteen device registry
   (18 cases: oauth_session_device_tests.rs 8,
   oauth_session_storage_tests.rs 3,
   oauth_session_request_tests.rs 2, oauth/client_tests.rs 4,
   oauth/authorization_tests.rs 1).  See
   codex_provider_oauth_session_unit_harness.ml for the round
   header and harness.  Synthetic values only. *)

module Harness = Codex_provider_oauth_session_unit_harness
open Harness

let registry_count = 18
let blocked_count = 0

(* ---------- oauth_session_device_tests.rs ---------- *)

let probe_device_presents_and_persists () =
  let manager, _home, _keyring, mock =
    client ~config:(device_config ())
      (device_handler (fun _ -> json_response 200 approved_device_body))
  in
  save manager
    (stored ~authorization_id:"previous-grant" "old-access"
       (Some "old-refresh") None);
  let shown = ref None in
  let result =
    M.login_with_device_code manager ~cancelled:(fun () -> false)
      (fun prompt ->
        shown := Some (prompt.M.verification_url, prompt.M.user_code))
  in
  let challenge_ok =
    match !(mock.requests) with
    | first :: _ ->
        param first "client_id" = Some "codex-test"
        && param first "scope" = Some "openid gateway.inference"
    | [] -> false
  in
  result = Ok ()
  && !shown = Some ("https://login.example/device", "ABCD-EFGH")
  && challenge_ok
  &&
  match load manager with
  | Some saved ->
      saved.OS.access_token = "device-access"
      && saved.OS.refresh_token = Some "device-refresh"
      &&
      (match saved.OS.authorization_id with
       | Some id -> id <> "previous-grant"
       | None -> false)
  | None -> false

let probe_rejected_refresh_external_device () =
  (* Upstream reruns itself under SSH_TTY so automatic login prefers
     the device path; here the preference hook is the seam. *)
  let manager, home, keyring, mock =
    client ~config:(device_config ()) (fun req ->
        if is_device_request req then
          json_response 200 device_challenge_body
        else
          match param req "grant_type" with
          | Some "refresh_token" ->
              json_response 400 "{\"error\":\"invalid_grant\"}"
          | Some grant
            when grant = "urn:ietf:params:oauth:grant-type:device_code" ->
              json_response 200 approved_device_body
          | _ -> json_response 400 "{}")
  in
  M.allow_automatic_login manager.M.control;
  manager.M.prefer_device_hook := (fun () -> true);
  save_token manager "expired" (Some "revoked") 0L;
  let resolve () =
    M.resolve_credentials manager M.When_expired (fun _ ->
        failwith "unexpected browser")
  in
  let device_required =
    List.for_all
      (fun _ ->
        match resolve () with
        | Error e ->
            e.M.message
            = M.oauth_session_error_message M.Device_login_required
        | Ok _ -> false)
      [ 1; 2 ]
  in
  let other =
    make_manager ~config:(device_config ()) ~home ~send:(send_fn mock)
      ~keyring
  in
  let external_login =
    M.login_with_device_code other ~cancelled:(fun () -> false) (fun _ -> ())
  in
  device_required && external_login = Ok ()
  &&
  match resolve () with
  | Ok grant -> grant.M.grant_token.OS.access_token = "device-access"
  | Error _ -> false

let device_challenge_client verification_uri user_code =
  client ~config:(device_config ()) (fun req ->
      if is_device_request req then
        json_response 200
          (J.to_string
             (J.obj
                [
                  ("device_code", J.str "secret-device-code");
                  ("user_code", J.str user_code);
                  ("verification_uri", J.str verification_uri);
                  ("expires_in", J.int 60);
                ]))
      else json_response 400 "{}")

let probe_device_rejects_insecure_link () =
  let manager, _home, _keyring, _mock =
    device_challenge_client "http://sso.example/activate" "ABCD-EFGH"
  in
  error_message
    (M.login_with_device_code manager ~cancelled:(fun () -> false)
       (fun _ -> failwith "unsafe verification link was shown"))
  = "The authorization server returned an invalid device verification URL"

let probe_device_rejects_terminal_controls () =
  let manager, _home, _keyring, _mock =
    device_challenge_client "https://sso.example/activate" "AB\x1b[2JCD"
  in
  error_kind
    (M.login_with_device_code manager ~cancelled:(fun () -> false)
       (fun _ -> failwith "unsafe code shown"))
  = Some "InvalidData"

let probe_browser_fallback_opt_in () =
  List.for_all
    (fun (status, code, fallback, succeeds) ->
      let manager, _home, _keyring, mock =
        client ~config:(device_config ()) (fun req ->
            if is_device_request req then
              json_response status
                (J.to_string (J.obj [ ("error", J.str code) ]))
            else if param req "grant_type" = Some "authorization_code" then
              json_response 200 approved_device_body
            else json_response 400 "{}")
      in
      match M.start_login_if_missing manager with
      | Ok (Some attempt) ->
          let result =
            M.attempt_login_with_device_code attempt
              ~cancelled:(fun () -> false)
              (fun _ -> failwith "unexpected code")
              (if fallback then Some complete_browser_authorization
               else None)
              "sign-in failed"
          in
          let code_exchanges =
            List.length
              (List.filter
                 (fun req -> param req "grant_type" = Some "authorization_code")
                 !(mock.requests))
          in
          (result = Ok ()) = succeeds
          && code_exchanges = if succeeds then 1 else 0
      | Ok None -> false
      | Error _ -> false)
    [
      (400, "unsupported_grant_type", true, true);
      (400, "unauthorized_client", true, true);
      (400, "unauthorized_client", false, false);
      (400, "access_denied", true, false);
      (503, "unsupported_grant_type", true, false);
    ]

let probe_device_network_policy_denial () =
  let config = device_config () in
  List.for_all
    (fun allowed ->
      let manager, _home, _keyring, _mock =
        client ~config
          (device_handler (fun _ -> json_response 200 approved_device_body))
      in
      manager.M.network_policy_endpoints := Some [ allowed ];
      error_message
        (M.login_with_device_code manager ~cancelled:(fun () -> false)
           (fun _ -> failwith "code shown for a blocked login"))
      = H.network_policy_denied_to_string H.Destination_denied)
    [
      config.P.token_url;
      Option.get config.P.device_authorization_url;
    ]

let probe_device_denied_or_expired () =
  List.for_all
    (fun (code, expected) ->
      let manager, _home, _keyring, _mock =
        client ~config:(device_config ())
          (device_handler (fun _ ->
               json_response 400
                 (J.to_string
                    (J.obj
                       [
                         ("error", J.str code);
                         ("error_description", J.str "secret-device-code");
                       ]))))
      in
      match
        M.login_with_device_code manager ~cancelled:(fun () -> false)
          (fun _ -> ())
      with
      | Ok () -> false
      | Error e ->
          contains e.M.message expected
          && not (contains e.M.message "secret-device-code"))
    [ ("access_denied", "denied"); ("expired_token", "expired") ]

let probe_device_cancel_while_waiting () =
  let poll_entered = ref false in
  let release_poll = ref false in
  let manager, home, keyring, mock =
    client ~config:(device_config ())
      (device_handler (fun _ ->
           poll_entered := true;
           ignore (wait_until ~timeout:30.0 (fun () -> !release_poll));
           json_response 400 "{\"error\":\"authorization_pending\"}"))
  in
  let browser =
    make_manager ~config:(base_config ()) ~home ~send:(send_fn mock) ~keyring
  in
  let cancel = ref false in
  let login =
    spawn (fun () ->
        M.login_with_device_code manager ~cancelled:(fun () -> !cancel)
          (fun _ -> ()))
  in
  let waiting = wait_until (fun () -> !poll_entered) in
  let duplicate =
    M.login_with_browser browser ~cancelled:(fun () -> false) (fun _ ->
        failwith "unexpected browser prompt")
  in
  let duplicate_ok =
    match duplicate with
    | Error e ->
        e.M.message = M.oauth_session_error_message M.Login_in_progress
    | Ok () -> false
  in
  let store_available =
    match OS.lock_credentials ~timeout_seconds:2.0 ~codex_home:home () with
    | Ok lock ->
        OS.unlock_lock lock;
        true
    | Error _ -> false
  in
  cancel := true;
  release_poll := true;
  let result = join_spawn login in
  let retry_cancel = ref false in
  let retry =
    M.login_with_browser browser ~cancelled:(fun () -> !retry_cancel)
      (fun _ -> retry_cancel := true)
  in
  waiting && duplicate_ok && store_available
  && error_kind result = Some "Interrupted"
  && error_kind retry = Some "Interrupted"

(* ---------- oauth_session_storage_tests.rs ---------- *)

let probe_readiness_blocked_keyring () =
  let manager, _home, keyring, _mock =
    client ~config:(loopback_config ~store:P.Keyring ())
      (fun _ -> json_response 500 "{}")
  in
  save_token manager "old" None Int64.max_int;
  let resolved = M.resolve_access_token manager = Ok "old" in
  let gate = make_gate () in
  keyring.load_gate := Some gate;
  let readiness = spawn (fun () -> M.status manager) in
  let entered = wait_until ~timeout:2.0 (fun () -> !(gate.entered)) in
  let cached_ok = M.resolve_access_token manager = Ok "old" in
  let writer =
    spawn (fun () -> save_token manager "replacement" None Int64.max_int)
  in
  join_spawn writer;
  let refreshed = M.refresh_access_token manager "old" = Ok "replacement" in
  gate.release := true;
  resolved && entered && cached_ok && refreshed
  && join_spawn readiness = Ok M.Succeeded
  && M.resolve_access_token manager = Ok "replacement"

let probe_cancel_during_keyring_read () =
  let manager, _home, keyring, _mock =
    client ~config:(loopback_config ~store:P.Keyring ())
      (fun _ -> json_response 500 "{}")
  in
  save_token manager "existing" None Int64.max_int;
  let resolved = M.resolve_access_token manager = Ok "existing" in
  let events = subscribe manager in
  let gate = make_gate () in
  keyring.load_gate := Some gate;
  let cancel = ref false in
  let login =
    spawn (fun () ->
        M.login_with_browser manager ~cancelled:(fun () -> !cancel)
          (fun _ -> failwith "unexpected browser"))
  in
  let entered = wait_until ~timeout:2.0 (fun () -> !(gate.entered)) in
  let responsive =
    match M.resolve_access_token manager with
    | Error e ->
        e.M.message = M.oauth_session_error_message M.Login_in_progress
    | Ok _ -> false
  in
  let started_ok =
    M.status manager = Ok M.Started && statuses events = [ M.Started ]
  in
  cancel := true;
  let result = join_spawn login in
  let failed_ok =
    error_kind result = Some "Interrupted"
    && statuses events = [ M.Failed "Gateway sign-in was canceled" ]
  in
  let recovered = M.resolve_access_token manager = Ok "existing" in
  let relogin =
    M.login_with_browser manager ~cancelled:(fun () -> true) (fun _ ->
        failwith "unexpected browser")
  in
  gate.release := true;
  resolved && entered && responsive && started_ok && failed_ok && recovered
  && error_kind relogin = Some "Interrupted"

let probe_cancel_saving_device_login () =
  let keyring_ref = ref None in
  let gate = make_gate () in
  let manager, _home, keyring, _mock =
    client ~config:(device_config ~store:P.Keyring ())
      (device_handler (fun _ -> json_response 200 approved_device_body))
  in
  keyring_ref := Some keyring;
  save_token manager "existing" None Int64.max_int;
  let cancel = ref false in
  let login =
    spawn (fun () ->
        M.login_with_device_code manager ~cancelled:(fun () -> !cancel)
          (fun _ ->
            (* The next keyring read happens after approval, just
               before saving the tokens. *)
            (Option.get !keyring_ref).load_gate := Some gate))
  in
  let saving = wait_until ~timeout:15.0 (fun () -> !(gate.entered)) in
  cancel := true;
  let result = join_spawn login in
  gate.release := true;
  saving
  && error_kind result = Some "Interrupted"
  && M.resolve_access_token manager = Ok "device-access"

(* ---------- oauth_session_request_tests.rs ---------- *)

let probe_logout_invalidates_queued () =
  let home = temp_dir () in
  let keyring = make_keyring () in
  let mock = make_send (fun _ -> json_response 500 "{}") in
  let gateway =
    make_manager ~config:(base_config ()) ~home ~send:(send_fn mock) ~keyring
  in
  let upstream =
    make_manager
      ~config:{ (base_config ()) with P.client_id = "other-client" }
      ~home ~send:(send_fn mock) ~keyring
  in
  List.for_all
    (fun signing_out ->
      save_token gateway "company" None Int64.max_int;
      save_token upstream "model" None Int64.max_int;
      match
        ( M.resolve_bound_access_token gateway,
          M.resolve_bound_access_token upstream )
      with
      | Ok (_, company), Ok (_, inference) ->
          let current () =
            M.binding_is_current company && M.binding_is_current inference
          in
          let queued_current = current () in
          let logged_out = M.logout signing_out = Ok true in
          M.binding_changed ~timeout_seconds:2.0 company;
          M.binding_changed ~timeout_seconds:2.0 inference;
          queued_current && logged_out && not (current ())
      | _ -> false)
    [ gateway; upstream ]

let probe_request_refresh_keeps_sign_in () =
  let attempts = ref 0 in
  let manager, _home, _keyring, _mock =
    client (fun req ->
        if param req "refresh_token" = Some "refresh" then begin
          incr attempts;
          if !attempts = 1 then json_response 503 "{}"
          else
            json_response 200
              "{\"access_token\":\"replacement\",\"token_type\":\"Bearer\",\"expires_in\":3600}"
        end
        else json_response 400 "{}")
  in
  save manager
    (stored ~authorization_id:"grant" "rejected" (Some "refresh")
       (Some (future ())));
  let request = M.begin_request manager in
  let first_ok =
    match M.request_credentials request with
    | Ok credentials ->
        credentials.M.credentials_access_token = "rejected"
    | Error _ -> false
  in
  let queued = M.binding_of manager in
  let rejected = M.request_reject_credentials request in
  let failed = is_error (M.request_credentials request) in
  let recovered =
    match M.request_credentials request with
    | Ok credentials ->
        credentials.M.credentials_access_token = "replacement"
        && credentials.M.credentials_authorization_id = Some "grant"
    | Error _ -> false
  in
  first_ok && rejected && failed && recovered
  && M.authorization_id manager = Ok "grant"
  && M.binding_is_current queued
  &&
  match M.request_credentials request with
  | Ok credentials ->
      credentials.M.credentials_access_token = "replacement"
      && !attempts = 2
  | Error _ -> false

(* ---------- oauth/client_tests.rs ---------- *)

let probe_authorization_code_pkce_policy () =
  let requests = ref [] in
  let send (req : T.http_request) =
    requests := req :: !requests;
    json_response 200 "{\"access_token\":\"access\"}"
  in
  let endpoint =
    {
      (L.gateway_oauth_endpoint ~url:"https://issuer.example.test/token"
         ~client_id:"client id")
      with
      L.endpoint_error_body_limit = L.Unlimited;
    }
  in
  let pkce = A.generate_pkce () in
  let state = A.generate_state () in
  let resource = "https://gateway.example.test/a?b=c&d=e" in
  let redirect_uri = "http://127.0.0.1:1234/callback" in
  let session =
    L.oauth_session_create
      {
        (base_config ()) with
        P.authorization_url = "https://issuer.example.test/authorize?tenant=existing";
        client_id = "client id";
        resource = Some resource;
        scopes = [ "openid"; "gateway.inference" ];
      }
  in
  let authorization_url =
    L.oauth_session_authorize_url session ~redirect_uri ~pkce ~state
    ^ "&prompt=login"
  in
  let decode body =
    match J.of_string body with
    | Ok json -> Ok json
    | Error _ -> Error `Invalid
  in
  let result =
    L.oauth_exchange_code ~send ~endpoint
      ~code:"code+with&reserved=characters" ~redirect_uri ~pkce
      ~resource:(Some resource) ~decode
  in
  let sorted_params params =
    List.sort (fun (a, _) (b, _) -> String.compare a b) params
  in
  match (!requests, result) with
  | [ req ], Ok tokens ->
      J.to_string tokens = "{\"access_token\":\"access\"}"
      && List.assoc_opt "content-type" req.T.headers
         = Some "application/x-www-form-urlencoded"
      && sorted_params (form_params req)
         = sorted_params
             [
               ("grant_type", "authorization_code");
               ("client_id", "client id");
               ("code", "code+with&reserved=characters");
               ("redirect_uri", redirect_uri);
               ("code_verifier", pkce.A.code_verifier);
               ("resource", resource);
             ]
      &&
      let challenge =
        U.base64url_encode (U.sha256 pkce.A.code_verifier)
      in
      sorted_params (query_of_url authorization_url)
      = sorted_params
          [
            ("response_type", "code");
            ("client_id", "client id");
            ("redirect_uri", redirect_uri);
            ("scope", "openid gateway.inference");
            ("resource", resource);
            ("state", state);
            ("code_challenge", challenge);
            ("code_challenge_method", "S256");
            ("tenant", "existing");
            ("prompt", "login");
          ]
  | _ -> false

let probe_rejection_oversized_diagnostics () =
  let refresh_secret = "secret-refresh-token+with/special=chars" in
  let form_encoded = U.percent_encode refresh_secret in
  let body_limit = 8192 in
  let long_body = String.make (body_limit - 2) 'x' ^ form_encoded in
  let redacted_long =
    String.make (body_limit - 2) 'x' ^ "[REDACTED]"
  in
  let top_level =
    J.to_string
      (J.obj
         [
           ("code", J.str "configuration_error");
           ("message", J.str ("Unknown tenant: " ^ form_encoded));
         ])
  in
  let redacted_top =
    J.to_string
      (J.obj
         [
           ("code", J.str "configuration_error");
           ("message", J.str "Unknown tenant: [REDACTED]");
         ])
  in
  List.for_all
    (fun (limit, body, expected_display) ->
      let send (req : T.http_request) =
        if
          List.sort (fun (a, _) (b, _) -> String.compare a b)
            (form_params req)
          = [
              ("client_id", "client id");
              ("grant_type", "refresh_token");
              ("refresh_token", refresh_secret);
              ("resource", "urn:gateway");
            ]
        then
          Ok
            {
              T.status = 401;
              headers = [ ("x-request-id", "request-" ^ form_encoded) ];
              body;
            }
        else json_response 400 "{}"
      in
      let endpoint =
        {
          (L.gateway_oauth_endpoint ~url:"https://issuer.example.test/token"
             ~client_id:"client id")
          with
          L.endpoint_error_body_limit = limit;
        }
      in
      let decode body =
        match J.of_string body with
        | Ok json -> Ok json
        | Error _ -> Error `Invalid
      in
      match
        L.oauth_refresh ~send ~endpoint ~refresh_token:refresh_secret
          ~resource:(Some "urn:gateway") ~refresh_reason:None ~decode
      with
      | Error (L.Exchange_rejected rejection) ->
          rejection.L.rejection_status = 401
          && rejection.L.rejection_request_id = Some "request-[REDACTED]"
          && L.token_error_detail_display rejection.L.rejection_detail
             = expected_display
          && rejection.L.rejection_body_read_error = None
      | _ -> false)
    [
      ( L.Bytes body_limit,
        J.to_string
          (J.obj
             [
               ("error", J.str "invalid_grant");
               ("error_description", J.str form_encoded);
             ]),
        "[REDACTED]" );
      (L.Unlimited, top_level, redacted_top);
      (L.Bytes body_limit, long_body, "unknown error");
      (L.Unlimited, long_body, redacted_long);
    ]

let probe_rejection_body_read_failure () =
  (* The transport supplies the body-read failure at this seam; the
     status and the read error must both survive. *)
  let rejection =
    L.token_rejection_of_response ~secrets:[ "refresh" ]
      ~limit:L.Unlimited ~status:401 ~headers:[]
      (Error ("connection closed while reading body", false))
  in
  rejection.L.rejection_status = 401
  && rejection.L.rejection_body_read_error <> None

let probe_success_body_revocation () =
  (* A policy denial while decoding a success body stays a transport
     error carrying the revocation wording, never InvalidResponse. *)
  let send (_req : T.http_request) =
    json_response 200 "{\"access_token\":"
  in
  let endpoint =
    {
      (L.gateway_oauth_endpoint ~url:"https://issuer.example.test/token"
         ~client_id:"client id")
      with
      L.endpoint_error_body_limit = L.Unlimited;
    }
  in
  let decode _body =
    Error
      (`Policy
        (H.network_policy_denied_to_string H.Revoked))
  in
  match
    L.oauth_refresh ~send ~endpoint ~refresh_token:"refresh" ~resource:None
      ~refresh_reason:None ~decode
  with
  | Error (L.Exchange_transport message) ->
      message = H.network_policy_denied_to_string H.Revoked
  | _ -> false

(* ---------- oauth/authorization_tests.rs ---------- *)

let probe_callback_state_before_code () =
  List.for_all
    (fun (query, expected) ->
      let params = U.decode_query query in
      let actual =
        match A.validate_callback ~expected_state:"expected" params with
        | Ok code -> Ok code
        | Error A.State_mismatch -> Error "state"
        | Error (A.Provider_error _) -> Error "provider"
        | Error A.Missing_code -> Error "code"
      in
      actual = expected)
    [
      ("state=expected&code=trusted-code", Ok "trusted-code");
      ("code=untrusted", Error "state");
      ("state=wrong&code=untrusted&error=access_denied", Error "state");
      ("state=expected.extra&code=untrusted", Error "state");
      ("state=expected&code=ignored&error=access_denied", Error "provider");
      ("state=expected&code=", Error "code");
    ]

let probes =
  [
    ("device_login_presents_prompt_and_persists_grant", safe probe_device_presents_and_persists);
    ("rejected_refresh_recovers_after_external_device_login", safe probe_rejected_refresh_external_device);
    ("device_login_rejects_an_insecure_verification_link_before_showing_the_code", safe probe_device_rejects_insecure_link);
    ("device_login_rejects_terminal_controls_before_showing_the_code", safe probe_device_rejects_terminal_controls);
    ("browser_fallback_requires_an_opt_in_and_an_unsupported_device_grant", safe probe_browser_fallback_opt_in);
    ("device_login_reports_network_policy_denial_for_either_endpoint", safe probe_device_network_policy_denial);
    ("denied_or_expired_codes_explain_why_sign_in_stopped", safe probe_device_denied_or_expired);
    ("device_login_can_be_canceled_while_waiting_for_approval", safe probe_device_cancel_while_waiting);
    ("readiness_does_not_block_cached_requests_or_overwrite_newer_credentials", safe probe_readiness_blocked_keyring);
    ("cancel_during_keyring_read_releases_login_and_cached_credentials", safe probe_cancel_during_keyring_read);
    ("canceling_while_saving_an_approved_device_login_keeps_it_for_the_next_request", safe probe_cancel_saving_device_login);
    ("logout_of_either_gateway_invalidates_queued_work", safe probe_logout_invalidates_queued);
    ("request_refresh_retry_keeps_the_same_sign_in", safe probe_request_refresh_keeps_sign_in);
    ("authorization_code_preserves_pkce_and_http_policy", safe probe_authorization_code_pkce_policy);
    ("rejection_preserves_status_and_omits_oversized_diagnostics", safe probe_rejection_oversized_diagnostics);
    ("rejection_keeps_status_when_reading_the_body_fails", safe probe_rejection_body_read_failure);
    ("success_body_revocation_preserves_the_policy_error", safe probe_success_body_revocation);
    ("callback_validation_checks_state_before_code_or_provider_errors", safe probe_callback_state_before_code);
  ]

let extra_probes =
  [
    ( "extra_device_poll_never_shows_secret_on_denial",
      safe (fun () ->
          let manager, _home, _keyring, _mock =
            client ~config:(device_config ())
              (device_handler (fun _ ->
                   json_response 400
                     "{\"error\":\"access_denied\",\"error_description\":\"secret-device-code\"}"))
          in
          match
            M.login_with_device_code manager ~cancelled:(fun () -> false)
              (fun _ -> ())
          with
          | Error e -> not (contains e.M.message "secret-device-code")
          | Ok () -> false) );
  ]


let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
